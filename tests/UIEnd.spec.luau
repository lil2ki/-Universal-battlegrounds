--!strict
-- T-012 priorité 3 (E-12 cérémonie MVP, E-13 fin de partie ; FON-MVP-002, FON-NAV-009, CA-MVP-002-2, CA-NAV-009-2,
-- RG-MVP-01, RG-MVP-05, RG-MVP-06, RG-NAV-12, PO-03) : logique pure de UB_EndGui
-- (src/client/Controllers/UI/EndModel.luau). Les évènements viennent du vrai Match/MatchFlow (T-011) quand c'est
-- possible ; la chronologie de la cérémonie vient du vrai Match/Mvp.timeline.
local C = require("../src/shared/Config/UI")
local Pvp = require("../src/shared/Config/Pvp")
local MvpConfig = require("../src/shared/Config/Mvp")
local Table = require("../src/shared/Strings/Table")
local Core = require("../src/shared/Strings/Core")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Mvp = require("../src/shared/Match/Mvp")
local EndModel = require("../src/client/Controllers/UI/EndModel")
local UIState = require("../src/client/Controllers/UI/UIState")

local E = C.MatchEvents
local P = EndModel.Phases
local PH = "—"
local ME, OTHER = 1, 2
local Ceremony = MvpConfig.Ceremony
local EPS = 1e-9

local function ctx(localUserId: number?, mvp: any?)
	return { ui = C, pvp = Pvp, mvp = mvp or MvpConfig, localUserId = localUserId or ME }
end

local function mvpStart(userId: number, startAt: number, duration: number?, matchId: string?)
	return {
		type = E.MvpStart,
		userId = userId,
		fighterId = "RubberBrawler",
		startAt = startAt,
		duration = duration or (Ceremony.CameraTravel + Ceremony.DefaultAnimationDuration + Ceremony.OutroDuration),
		matchId = matchId or "m1",
	}
end

local function results(result: string, matchId: string?)
	return { type = E.Results, result = result, rows = {}, matchId = matchId or "m1" }
end

-- Match 1v1 réel (MatchFlow). `deliver(userId, payload, now)` reçoit chaque MatchEvent adressé à un joueur.
local function realMatch(deliver: (userId: number, payload: any, now: number) -> ())
	local rules = {
		duel = Pvp.Modes.Duel,
		arenas = Pvp.Arenas,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = Pvp.Flow,
		mvp = MvpConfig,
	}
	local start = 1000
	local flow = MatchFlow.new({
		matchId = "m-end",
		mode = "Duel",
		arenaId = "A1",
		players = {
			{ userId = ME, name = "Alpha", fighterId = "RubberBrawler" },
			{ userId = OTHER, name = "Bravo", fighterId = "VoidSorcerer" },
		},
	}, rules, start)
	local sim: any = { now = start, start = start, hp = { [ME] = 100, [OTHER] = 100 }, flow = flow }
	local probe = {
		hp = function(id: number): number
			return sim.hp[id] or 0
		end,
		cinematic = function(): boolean
			return false
		end,
	}
	sim.dt = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor
	function sim.run(commands: { any })
		for _, command in commands do
			if command.kind == "Event" then
				for _, userId in command.to do
					deliver(userId, command.payload, sim.now)
				end
			end
		end
	end
	function sim.step()
		sim.run(flow:step(sim.now, probe))
	end
	function sim.advance(seconds: number)
		local target = sim.now + seconds
		while sim.now < target - EPS do
			sim.now = math.min(sim.now + sim.dt, target)
			sim.step()
		end
	end
	function sim.advanceUntil(done: () -> boolean, limit: number)
		local target = sim.now + limit
		while not done() and sim.now < target - EPS do
			sim.now = math.min(sim.now + sim.dt, target)
			sim.step()
		end
	end
	-- Joue le match jusqu'à la fin du dernier round gagné par `winner` (MvpStart envoyé au pas suivant l'annonce).
	function sim.playTo(winner: number, loser: number, done: () -> boolean)
		flow:markReady(ME)
		flow:markReady(OTHER)
		sim.step()
		sim.advance(Pvp.Arenas.Preparation)
		for _ = 1, Pvp.Modes.Duel.RoundsToWin do
			sim.advance(1)
			flow:onKO(loser, winner, sim.now)
			sim.hp[loser] = 0
			sim.step()
			sim.hp[loser] = 100
			sim.advanceUntil(done, Pvp.Modes.Duel.RoundEndAnnounce + Pvp.Arenas.Preparation)
			if done() then
				return
			end
		end
	end
	return sim
end

return function(t)
	-- Configuration -------------------------------------------------------------------------------------------------
	t.test("Config : E-12 / E-13 alignés sur T-011, Config.Mvp et la table des textes", function()
		t.ok(C.End.EarlyReturnBelow > 0 and C.End.EarlyReturnBelow < Pvp.Flow.EndScreenDuration, "fin anticipée")
		t.ok(C.End.BannerFirst > 0 and C.End.BannerFirst < Pvp.Flow.EndScreenDuration, "bandeau seul puis tableau")
		t.ok(C.End.ResultsTimeout > 0 and C.End.ResultsTimeout < Pvp.Flow.EndScreenDuration)
		t.ok(C.Mvp.Reason ~= nil and C.End.Reason ~= nil and C.Mvp.Reason ~= C.End.Reason, "motifs RG-NAV-12")
		t.ok(Ceremony.SkipAfter < Ceremony.MaxDuration, "« Passer » avant la fin")
		t.ok(Ceremony.CameraTravel + Ceremony.BannerDuration <= Ceremony.MaxDuration, "bandeau dans la cérémonie")
		-- Résultats produits par MatchFlow (resultKey) : chacun a son bandeau.
		for _, result in { "victory", "defeat", "draw", "forfeit_win", "forfeit_loss" } do
			local key = C.End.ResultKeys[result]
			t.ok(key ~= nil, "bandeau pour " .. result)
			t.ok(Table.EN[key] ~= nil and Table.FR[key] ~= nil, "clé EN/FR " .. tostring(key))
		end
		-- Motifs de Match/Rewards : antifarm, halved, forfeit => note ; none, abandon => aucune.
		t.eq(C.End.RewardReasons.antifarm, "end.no_rewards_short")
		t.eq(C.End.RewardReasons.halved, "end.rewards_halved")
		t.eq(C.End.RewardReasons.forfeit, "end.rewards_forfeit")
		t.eq(C.End.RewardReasons.none, nil)
		t.eq(C.End.RewardReasons.abandon, nil)
		local total = 0
		for _, column in C.End.Columns do
			total += column.Width
		end
		t.ok(math.abs(total - 1) < EPS, "§3.13 largeurs des colonnes : somme 1")
		t.eq(C.End.SkeletonRows, Pvp.Modes.Duel.MaxPlayers, "une ligne squelette par joueur du 1v1")
	end)

	-- E-12 ----------------------------------------------------------------------------------------------------------
	t.test(
		"E-12 (Mvp.timeline réel) : bandeau à startAt + CameraTravel, « Passer » à SkipAfter, fin à endAt",
		function()
			local tl = Mvp.timeline(Ceremony, 100)
			local mvp = { userId = ME, startAt = tl.startAt, duration = tl.duration }
			t.ok(math.abs(EndModel.mvpEndAt(mvp, ctx()) - tl.endAt) < EPS, "même fin que le serveur")
			local at = function(now: number)
				return EndModel.ceremony(mvp, now, ctx())
			end
			t.ok(not at(tl.startAt).banner and not at(tl.startAt).skipVisible, "départ : travelling seul")
			t.ok(not at(tl.bannerAt - 0.01).banner)
			t.ok(at(tl.bannerAt).banner, "bandeau à startAt + CameraTravel")
			t.ok(at(tl.bannerAt + Ceremony.BannerDuration - 0.01).banner)
			t.ok(not at(tl.bannerAt + Ceremony.BannerDuration).banner, "bandeau pendant BannerDuration")
			t.ok(not at(tl.skipAt - 0.01).skipVisible, "« Passer » caché avant SkipAfter")
			t.ok(at(tl.skipAt).skipVisible, "« Passer » visible à startAt + SkipAfter (CA-MVP-002-2)")
			local last = at(tl.endAt)
			t.ok(last.finished and not last.skipVisible and not last.banner, "fin de cérémonie")
		end
	)

	t.test("RG-MVP-06 : durée annoncée > MaxDuration => passage forcé à E-13 à startAt + MaxDuration", function()
		local state = EndModel.new()
		EndModel.onEvent(state, mvpStart(ME, 10, 20), 9.7, ctx())
		t.eq(state.phase, P.Mvp)
		local view = EndModel.view(state, 9.8, ctx())
		t.ok(view.mvpReason and view.letterbox and not view.endVisible, "bandes noires, HUD masqué")
		EndModel.tick(state, 10 + Ceremony.MaxDuration - 0.01, ctx())
		t.eq(state.phase, P.Mvp)
		EndModel.tick(state, 10 + Ceremony.MaxDuration, ctx())
		t.eq(state.phase, P.End, "8 s au plus")
		view = EndModel.view(state, 10 + Ceremony.MaxDuration, ctx())
		t.ok(view.endVisible and view.loading, "E-13 en chargement (Results pas encore reçu)")
		t.eq(view.resultKey, "end.victory", "bandeau connu : le MVP du 1v1 est le vainqueur (RG-MVP-01)")
		t.ok(not view.mvpReason and view.endReason)
	end)

	t.test(
		"CA-MVP-002-2 : « Passer » refusé avant SkipAfter, accepté une fois après, E-13 pour ce joueur seul",
		function()
			local mine, other = EndModel.new(), EndModel.new()
			EndModel.onEvent(mine, mvpStart(ME, 10), 9.7, ctx(ME))
			EndModel.onEvent(other, mvpStart(ME, 10), 9.7, ctx(OTHER))
			local accepted, id = EndModel.skip(other, 10 + Ceremony.SkipAfter - 0.01, ctx(OTHER))
			t.ok(not accepted and id == nil, "trop tôt")
			t.eq(other.phase, P.Mvp)
			t.ok(not EndModel.view(other, 10 + Ceremony.SkipAfter - 0.01, ctx(OTHER)).skip)
			t.ok(EndModel.view(other, 10 + Ceremony.SkipAfter, ctx(OTHER)).skip, "bouton visible")
			accepted, id = EndModel.skip(other, 10 + Ceremony.SkipAfter, ctx(OTHER))
			t.ok(accepted, "accepté")
			t.eq(id, "m1", "matchId de MvpStart envoyé dans MvpSkip")
			t.eq(other.phase, P.End, "E-13 pour ce joueur")
			t.eq(mine.phase, P.Mvp, "l'autre joueur reste dans la cérémonie")
			t.ok(not (EndModel.skip(other, 13, ctx(OTHER))), "une seule fois")
			local view = EndModel.view(other, 12.5, ctx(OTHER))
			t.ok(view.endVisible and view.loading and not view.table, "chargement tant que Results n'est pas reçu")
			t.eq(view.resultKey, "end.defeat", "bandeau provisoire : le MVP est l'adversaire")
			t.ok(not (EndModel.skip(EndModel.new(), 12, ctx())), "hors cérémonie : refusé")
		end
	)

	-- E-13 ----------------------------------------------------------------------------------------------------------
	t.test(
		"E-13 « Chargement » et « Erreur » : spinner, end.results_error à ResultsTimeout, retour auto gardé",
		function()
			local scoreRule = table.clone(MvpConfig)
			scoreRule.Rule1v1 = "Score" -- bandeau inconnu avant Results
			local state = EndModel.new()
			EndModel.onEvent(state, mvpStart(OTHER, 10), 9.7, ctx(ME, scoreRule))
			local accepted = EndModel.skip(state, 10 + Ceremony.SkipAfter, ctx(ME, scoreRule))
			t.ok(accepted)
			local shown = state.shownAt :: number
			local view = EndModel.view(state, shown, ctx(ME, scoreRule))
			t.ok(view.loading and not view.error, "chargement")
			t.eq(view.resultKey, nil, "bandeau inconnu : spinner end.results_loading")
			view = EndModel.view(state, shown + C.End.ResultsTimeout - 0.01, ctx(ME, scoreRule))
			t.ok(not view.error)
			view = EndModel.view(state, shown + C.End.ResultsTimeout, ctx(ME, scoreRule))
			t.ok(view.error, "Results absent après ResultsTimeout : end.results_error")
			t.ok(type(view.autoReturn) == "number", "retour automatique conservé")
			-- Results arrivé tard : erreur retirée, tableau dès son arrivée (BannerFirst déjà écoulé).
			local late = shown + C.End.ResultsTimeout + 1
			EndModel.onEvent(state, results("victory"), late, ctx(ME, scoreRule))
			view = EndModel.view(state, late, ctx(ME, scoreRule))
			t.ok(not view.error and not view.loading and view.table, "tableau à l'arrivée de Results")
			t.eq(view.resultKey, "end.victory")
		end
	)

	t.test(
		"CA-NAV-009-2 : bandeau seul BannerFirst, puis tableau ; retour automatique 10 → 0 puis fermeture",
		function()
			local state = EndModel.new()
			EndModel.onEvent(state, results("draw"), 50, ctx()) -- nul : pas de MVP, E-13 direct (§3.12 « Vide »)
			t.eq(state.phase, P.End)
			local view = EndModel.view(state, 50, ctx())
			t.eq(view.resultKey, "end.draw")
			t.ok(not view.table, "bandeau seul")
			t.eq(view.autoReturn, Pvp.Flow.EndScreenDuration, "« Retour dans 10 s »")
			t.ok(not EndModel.view(state, 50 + C.End.BannerFirst - 0.01, ctx()).table)
			t.ok(EndModel.view(state, 50 + C.End.BannerFirst, ctx()).table, "tableau après BannerFirst")
			t.eq(EndModel.view(state, 50 + Pvp.Flow.EndScreenDuration - 0.5, ctx()).autoReturn, 1)
			t.eq(EndModel.view(state, 50 + Pvp.Flow.EndScreenDuration, ctx()).autoReturn, 0)
			EndModel.onEvent(state, { type = E.ReturnToHub }, 50 + Pvp.Flow.EndScreenDuration, ctx())
			t.eq(state.phase, P.Idle, "retour au hub du serveur : écran fermé")
			view = EndModel.view(state, 61, ctx())
			t.ok(
				not view.endVisible and not view.endReason and not view.mvpReason and not view.timed,
				"horloge coupée"
			)
		end
	)

	t.test(
		"« Retour au hub » avant le retour du serveur : état « en cours », fermeture au retour serveur",
		function()
			local state = EndModel.new()
			t.ok(not EndModel.pressReturn(state), "hors écran de fin : rien")
			EndModel.onEvent(state, results("defeat"), 0, ctx())
			t.ok(not EndModel.pressReturn(state), "le contrat n'a pas de retour anticipé : l'écran reste")
			t.ok(EndModel.view(state, 3, ctx()).returnWaiting, "bouton « Patientez… »")
			EndModel.onEvent(state, { type = E.ReturnToHub }, Pvp.Flow.EndScreenDuration, ctx())
			t.eq(state.phase, P.Idle)
			t.ok(not EndModel.view(state, Pvp.Flow.EndScreenDuration, ctx()).returnWaiting)
		end
	)

	t.test("UB_MatchId : effacé => comme ReturnToHub ; autre match => écran de fin gardé refermé", function()
		local state = EndModel.new()
		EndModel.onEvent(state, results("draw", "m1"), 0, ctx())
		EndModel.onMatchId(state, "m1", 0.1, ctx())
		t.eq(state.phase, P.End, "même match : rien")
		EndModel.onEvent(state, { type = E.ReturnToHub }, 0.2, ctx())
		t.ok(state.phase == P.End and state.returned, "fin anticipée : écran gardé")
		EndModel.onMatchId(state, nil, 0.3, ctx())
		t.ok(state.phase == P.End and state.returned, "UB_MatchId effacé ensuite : écran toujours gardé")
		EndModel.onMatchId(state, "m2", 6, ctx())
		t.eq(state.phase, P.Idle, "nouveau match : l'ancien écran ne masque pas la préparation")
		-- Cérémonie : UB_MatchId effacé (joueur retiré) => fermeture.
		local ceremony = EndModel.new()
		EndModel.onEvent(ceremony, mvpStart(ME, 10, nil, "m3"), 9.7, ctx())
		EndModel.onMatchId(ceremony, "m3", 10, ctx())
		t.eq(ceremony.phase, P.Mvp)
		EndModel.onMatchId(ceremony, "", 11, ctx())
		t.eq(ceremony.phase, P.Idle)
		-- Retour normal (après EarlyReturnBelow) puis UB_MatchId effacé : rien de plus.
		local normal = EndModel.new()
		EndModel.onEvent(normal, results("victory"), 0, ctx())
		EndModel.onMatchId(normal, nil, C.End.EarlyReturnBelow, ctx())
		t.eq(normal.phase, P.Idle, "retour normal : écran fermé")
	end)

	t.test(
		"Fin anticipée (MatchFlow réel, S-02) : Results et ReturnToHub dans le même pas => écran gardé",
		function()
			local states = { [ME] = EndModel.new(), [OTHER] = EndModel.new() }
			local received: { [number]: { string } } = { [ME] = {}, [OTHER] = {} }
			local sim = realMatch(function(userId: number, payload: any, now: number)
				table.insert(received[userId], payload.type)
				EndModel.onEvent(states[userId], payload, now, ctx(userId))
			end)
			sim.flow:markReady(ME)
			sim.flow:markReady(OTHER)
			sim.step()
			sim.advance(Pvp.Arenas.Preparation + 1)
			sim.now = sim.start + Pvp.Flow.MatchMaxDuration -- chien de garde
			sim.step()
			local forcedAt = sim.now
			for _, userId in { ME, OTHER } do
				local list = received[userId]
				t.eq(list[#list - 1], E.Results, "Results reçu")
				t.eq(list[#list], E.ReturnToHub, "puis ReturnToHub dans le même pas")
				local state = states[userId]
				t.ok(state.phase == P.End and state.returned, "écran de fin gardé")
				local view = EndModel.view(state, forcedAt, ctx(userId))
				t.ok(view.endVisible, "visible")
				t.eq(view.resultKey, "end.draw", "fin forcée : nul")
				t.eq(view.autoReturn, Pvp.Flow.EndScreenDuration, "retour automatique conservé")
			end
			t.ok(EndModel.pressReturn(states[ME]), "après le retour du serveur, le bouton ferme l'écran")
			t.eq(states[ME].phase, P.Idle)
			EndModel.tick(states[OTHER], forcedAt + Pvp.Flow.EndScreenDuration - 0.01, ctx(OTHER))
			t.eq(states[OTHER].phase, P.End)
			EndModel.tick(states[OTHER], forcedAt + Pvp.Flow.EndScreenDuration, ctx(OTHER))
			t.eq(states[OTHER].phase, P.Idle, "fermé à l'échéance du retour automatique")
		end
	)

	t.test(
		"De bout en bout (MatchFlow réel) : MVP, « Passer » d'un seul joueur, retour au même instant que le serveur",
		function()
			local states = { [ME] = EndModel.new(), [OTHER] = EndModel.new() }
			local trace: { [number]: { string } } = { [ME] = {}, [OTHER] = {} }
			local expectedReturn: { [number]: number? } = {}
			local returnedAt: { [number]: number } = {}
			local mvpPayload: any = nil
			local sim = realMatch(function(userId: number, payload: any, now: number)
				local state = states[userId]
				if payload.type == E.ReturnToHub then
					expectedReturn[userId] = EndModel.returnAt(state, ctx(userId))
					returnedAt[userId] = now
				elseif payload.type == E.MvpStart then
					mvpPayload = payload
				end
				EndModel.tick(state, now, ctx(userId))
				EndModel.onEvent(state, payload, now, ctx(userId))
				if payload.type == E.MvpStart or payload.type == E.Results or payload.type == E.ReturnToHub then
					table.insert(trace[userId], payload.type .. ":" .. state.phase)
				end
			end)
			sim.playTo(ME, OTHER, function()
				return mvpPayload ~= nil
			end)
			t.ok(mvpPayload ~= nil, "MvpStart reçu")
			t.eq(mvpPayload.userId, ME, "MVP = vainqueur (RG-MVP-01)")
			-- OTHER passe la cérémonie dès que possible ; ME la regarde jusqu'au bout.
			sim.advanceUntil(function()
				return EndModel.view(states[OTHER], sim.now, ctx(OTHER)).skip
			end, Ceremony.MaxDuration)
			local accepted, id = EndModel.skip(states[OTHER], sim.now, ctx(OTHER))
			t.ok(accepted, "« Passer » accepté côté client")
			t.eq(id, "m-end")
			local commands, ok = sim.flow:skip(OTHER, sim.now)
			t.ok(ok, "et côté serveur (même instant : horloges cohérentes)")
			sim.run(commands)
			t.ok(states[OTHER].results ~= nil, "Results reçu par le joueur qui a passé")
			t.eq(states[ME].results, nil, "pas par l'autre")
			t.eq(states[ME].phase, P.Mvp)
			sim.advanceUntil(function()
				return returnedAt[ME] ~= nil and returnedAt[OTHER] ~= nil
			end, Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration + 1)
			t.eq(table.concat(trace[ME], ","), "MvpStart:Mvp,Results:End,ReturnToHub:Idle", "séquence du vainqueur")
			t.eq(table.concat(trace[OTHER], ","), "MvpStart:Mvp,Results:End,ReturnToHub:Idle", "séquence du perdant")
			for _, userId in { ME, OTHER } do
				local expected = expectedReturn[userId]
				t.ok(expected ~= nil, "échéance connue")
				t.ok(
					math.abs((expected :: number) - returnedAt[userId]) <= sim.dt + EPS,
					"décompte client et retour serveur au même instant (± un pas) : joueur " .. tostring(userId)
				)
			end
			t.eq(EndModel.view(states[ME], sim.now, ctx(ME)).resultKey, nil, "écran fermé")
		end
	)

	t.test("Résultats réels (MatchFlow) : bandeau par joueur, lignes, MVP marqué, score « — » en 1v1", function()
		local got: { [number]: any } = {}
		local sim = realMatch(function(userId: number, payload: any)
			if payload.type == E.Results then
				got[userId] = payload
			end
		end)
		sim.playTo(OTHER, ME, function()
			return got[ME] ~= nil
		end)
		sim.advanceUntil(function()
			return got[ME] ~= nil and got[OTHER] ~= nil
		end, Ceremony.MaxDuration + 1)
		t.eq(C.End.ResultKeys[got[ME].result], "end.defeat")
		t.eq(C.End.ResultKeys[got[OTHER].result], "end.victory")
		local rows = EndModel.rows(got[ME], ctx(ME), PH)
		t.eq(#rows, 2)
		t.ok(rows[1].isLocal and rows[1].name == "Alpha", "joueur local d'abord")
		t.ok(not rows[1].isMvp and rows[2].isMvp, "MVP = vainqueur (Bravo)")
		t.eq(rows[2].ko, Pvp.Modes.Duel.RoundsToWin, "KO du vainqueur")
		t.eq(rows[1].score, PH, "1v1 : score MVP « — » (end.mvp_rule_1v1)")
		t.ok(EndModel.winnerRule(got[ME], ctx(ME)), "MvpDetail = end.mvp_rule_1v1")
		local args = EndModel.formulaArgs(got[ME].mvpWeights)
		t.ok(args ~= nil, "poids reçus dans Results (RG-MVP-05)")
	end)

	-- Tableau, gains, textes -----------------------------------------------------------------------------------------
	t.test("Tableau : local d'abord puis score décroissant, valeurs arrondies, MVP, placeholders, hors 1v1", function()
		local data = {
			rows = {
				{ userId = OTHER, name = "Bravo", fighterId = "VoidSorcerer", ko = 1, assists = 0, damage = 71.4 },
				{ userId = ME, name = "Alpha", fighterId = "RubberBrawler", ko = 2, damage = 95.6, blocked = 18 },
			},
			mvpUserId = ME,
		}
		local rows = EndModel.rows(data, ctx(), PH)
		t.ok(rows[1].isLocal and rows[1].isMvp, "local et MVP (mvpUserId)")
		t.eq(rows[1].damage, 96, "arrondi")
		t.eq(rows[1].assists, PH, "valeur absente : « — »")
		t.eq(rows[2].damage, 71)
		t.eq(rows[2].blocked, PH)
		t.ok(not rows[2].isLocal and not rows[2].isMvp)
		local odd = EndModel.rows({ rows = { { userId = OTHER } } }, ctx(), PH)
		t.eq(odd[1].name, PH, "nom absent")
		t.eq(odd[1].ko, PH)
		t.eq(#EndModel.rows(nil, ctx(), PH), 0, "Results invalide : aucune ligne")
		-- Hors 1v1 (vague B) : score affiché, trié.
		local ffa = {
			rows = {
				{ userId = 3, name = "C", score = 120.4 },
				{ userId = OTHER, name = "B", score = 300 },
				{ userId = ME, name = "A", score = 50 },
			},
		}
		local list = EndModel.rows(ffa, ctx(), PH)
		t.ok(not EndModel.winnerRule(ffa, ctx()), "plus de MaxPlayers lignes : formule")
		t.eq(list[1].name, "A", "local d'abord")
		t.eq(list[2].name, "B", "puis score décroissant")
		t.eq(list[3].score, 120)
		local noWinner = table.clone(MvpConfig)
		noWinner.Rule1v1 = "Score"
		t.ok(not EndModel.winnerRule(data, ctx(ME, noWinner)), "règle 1v1 changée en configuration")
	end)

	t.test(
		"§3.13 colonnes : 7 colonnes de 0 à 1 dès 640 px ; en dessous, Assist. et Bloqués sous le nom",
		function()
			local function check(layout: any)
				local x = 0
				for _, column in layout.columns do
					t.ok(math.abs(column.x - x) < EPS, "colonnes contiguës : " .. column.field)
					x += column.w
				end
				t.ok(math.abs(x - 1) < EPS, "toute la largeur")
			end
			-- 800×360 : tableau à 0,90 de la largeur = 720 px ; 1366×768 : 1229 px.
			for _, width in { 800 * C.End.Table.Size[C.Axis.X], 1366 * C.End.Table.Size[C.Axis.X], C.End.NarrowTablePx } do
				local wide = EndModel.columns(width, C)
				t.ok(not wide.narrow, "large à " .. tostring(width))
				t.eq(#wide.columns, #C.End.Columns)
				t.eq(#wide.stacked, 0)
				check(wide)
			end
			local narrow = EndModel.columns(C.End.NarrowTablePx - 1, C) -- 667×375 : 600 px
			t.ok(narrow.narrow)
			t.eq(#narrow.columns, #C.End.Columns - 2)
			t.eq(narrow.stacked[1].Field, "assists")
			t.eq(narrow.stacked[2].Field, "blocked")
			for _, column in narrow.columns do
				t.ok(column.field ~= "assists" and column.field ~= "blocked", "colonne retirée : " .. column.field)
			end
			check(narrow)
		end
	)

	t.test("PO-03 : gains masqués si ShowProgression = false ; note selon le motif ; formule (RG-MVP-05)", function()
		local data = { rewards = { xp = 100, shards = 20, reason = "halved" } }
		t.eq(C.ShowProgression, false, "Alpha : progression masquée")
		t.ok(not EndModel.rewards(data, C).visible, "gains masqués")
		local shown = table.clone(C)
		shown.ShowProgression = true
		local view = EndModel.rewards(data, shown)
		t.ok(view.visible)
		t.eq(view.xp, 100)
		t.eq(view.shards, 20)
		t.eq(view.noteKey, "end.rewards_halved")
		t.eq(
			EndModel.rewards({ rewards = { xp = 0, shards = 0, reason = "antifarm" } }, shown).noteKey,
			"end.no_rewards_short"
		)
		t.eq(
			EndModel.rewards({ rewards = { xp = 50, shards = 5, reason = "forfeit" } }, shown).noteKey,
			"end.rewards_forfeit"
		)
		t.eq(EndModel.rewards({ rewards = { xp = 50, shards = 5, reason = "none" } }, shown).noteKey, nil)
		t.ok(not EndModel.rewards({}, shown).visible, "pas de gains reçus")
		local args = EndModel.formulaArgs(MvpConfig.ScoreWeights) :: any
		t.eq(args.ko, MvpConfig.ScoreWeights.KO)
		t.eq(args.assist, MvpConfig.ScoreWeights.Assist)
		t.eq(args.dmg, MvpConfig.ScoreWeights.DamageDealt)
		t.eq(args.block, MvpConfig.ScoreWeights.DamageBlocked)
		t.eq(args.win, MvpConfig.ScoreWeights.Victory)
		t.eq(args.surv, MvpConfig.ScoreWeights.Survival)
		t.eq(EndModel.formulaArgs({ KO = 1 }), nil, "poids incomplets : pas de formule")
		t.eq(EndModel.formulaArgs(nil), nil)
	end)

	t.test("Bandeau MVP et résultat provisoire : nom du combattant, forfait gagné", function()
		local strings = Core.new(Table, "fr")
		t.eq(EndModel.fighterKey("RubberBrawler", strings), "fighter.rubber_brawler.name")
		t.eq(EndModel.fighterKey("Inconnu", strings), "common.placeholder_value")
		t.eq(EndModel.fighterKey(nil, strings), "common.placeholder_value")
		local args = EndModel.bannerArgs(
			{ userId = ME, fighterId = "VoidSorcerer", startAt = 0, duration = 1 },
			"Alpha",
			strings
		)
		t.eq(args.name, "Alpha")
		t.eq(args.fighter, strings.get("fighter.void_sorcerer.name"))
		local state = EndModel.new()
		EndModel.onEvent(state, { type = E.Forfeit, winnerUserId = ME }, 5, ctx())
		EndModel.onEvent(state, mvpStart(ME, 5.3), 5, ctx())
		EndModel.tick(state, 5.3 + Ceremony.MaxDuration, ctx())
		t.eq(EndModel.view(state, 5.3 + Ceremony.MaxDuration, ctx()).resultKey, "end.forfeit_win")
		local loser = EndModel.new()
		EndModel.onEvent(loser, { type = E.Forfeit, winnerUserId = OTHER }, 5, ctx())
		t.ok(not loser.forfeitWin, "seul le vainqueur restant")
	end)

	t.test("RG-NAV-12 : motifs Mvp et End suivent la phase ; charges invalides ignorées", function()
		local state = EndModel.new()
		local view = EndModel.view(state, 0, ctx())
		t.ok(not view.mvpReason and not view.endReason and not view.timed, "au repos : rien, pas d'horloge")
		EndModel.onEvent(state, nil, 0, ctx())
		EndModel.onEvent(state, { type = E.MvpStart, userId = ME }, 0, ctx()) -- incomplet
		t.eq(state.phase, P.Idle, "MvpStart incomplet ignoré")
		EndModel.onEvent(state, mvpStart(ME, 10), 9.7, ctx())
		view = EndModel.view(state, 10, ctx())
		t.ok(view.mvpReason and not view.endReason and view.timed)
		UIState._reset()
		UIState.setReason(C.Mvp.Reason, view.mvpReason)
		t.ok(UIState.touchHidden() and UIState.hudHidden(), "HUD et bloc tactile masqués pendant la cérémonie")
		EndModel.onEvent(state, results("victory"), 11, ctx())
		view = EndModel.view(state, 11, ctx())
		t.ok(not view.mvpReason and view.endReason)
		EndModel.onEvent(state, mvpStart(ME, 20), 19.7, ctx())
		t.eq(state.phase, P.End, "MvpStart pendant E-13 ignoré")
		UIState._reset()
	end)

	t.test("Textes EN et FR de E-12 / E-13 : clés présentes, toutes les variables fournies", function()
		local formula = EndModel.formulaArgs(MvpConfig.ScoreWeights)
		local cases: { { any } } = {
			{ "mvp.banner", { name = "Alpha", fighter = "Rubber Brawler" } },
			{ "mvp.skip", nil },
			{ "end.mvp_tag", nil },
			{ "end.mvp_rule_1v1", nil },
			{ "end.mvp_detail", nil },
			{ "end.mvp_formula", formula },
			{ "end.rewards", nil },
			{ "end.xp", { n = 100 } },
			{ "end.shards", { n = 20 } },
			{ "end.return", nil },
			{ "end.auto_return", { s = 7 } },
			{ "end.results_loading", nil },
			{ "end.results_error", nil },
			{ "common.please_wait", nil },
			{ "common.placeholder_value", nil },
		}
		for _, key in C.End.ResultKeys do
			table.insert(cases, { key, nil })
		end
		for _, key in C.End.RewardReasons do
			table.insert(cases, { key, nil })
		end
		for _, column in C.End.Columns do
			table.insert(cases, { column.Key, nil })
		end
		for _, language in { "en", "fr" } do
			local strings = Core.new(Table, language)
			for _, case in cases do
				local key = case[1]
				t.ok(strings.has(key) and Table.FR[key] ~= nil, "clé présente : " .. key)
				local text = strings.format(key, case[2])
				t.ok(text ~= "" and string.find(text, "{", 1, true) == nil, language .. " " .. key .. " : " .. text)
			end
		end
	end)
end
