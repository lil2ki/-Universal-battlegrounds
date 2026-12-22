--!strict
-- T-011, revue AG-10 S-02 et décision AG-00 du 20/12/2026 : bornes du match.
--   * attente d'une fin de cinématique limitée à Pvp.Flow.CinematicHoldMax (sonde toujours vraie, sonde en erreur) ;
--   * chien de garde Pvp.Flow.MatchMaxDuration : fin forcée, retour au hub, arène libérée ;
--   * cohérence des deux clés avec la configuration (aucun match normal n'est coupé).
local Fighters = require("../src/shared/Config/Fighters")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")

local DT = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor
local duel = Pvp.Modes.Duel
local FLOW = Pvp.Flow

local function rules()
	return {
		duel = duel,
		arenas = Pvp.Arenas,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = FLOW,
		mvp = Mvp,
	}
end

local function newFlow(): any
	return MatchFlow.new({
		matchId = "m1",
		mode = "Duel",
		arenaId = "A1",
		players = { { userId = 1, name = "Alpha" }, { userId = 2, name = "Bravo" } },
	}, rules(), 0)
end

-- Banc : horloge, PV, sonde de cinématique (booléen ou fonction), journal de toutes les commandes.
local function harness(flow: any): any
	local h = { now = 0, hp = { [1] = 100, [2] = 100 }, cinematic = false :: any, hpError = false, log = {} }
	local probe = {
		hp = function(userId: number): number
			if h.hpError then
				error("PV illisibles")
			end
			return h.hp[userId]
		end,
		cinematic = function(): boolean
			if type(h.cinematic) == "function" then
				return h.cinematic()
			end
			return h.cinematic
		end,
	}
	function h.step()
		for _, c in flow:step(h.now, probe) do
			c.at = h.now
			table.insert(h.log, c)
		end
	end
	function h.advance(seconds: number)
		local target = h.now + seconds
		while h.now < target - 1e-9 do
			h.now = math.min(h.now + DT, target)
			h.step()
		end
	end
	function h.untilPhase(phase: string, limit: number)
		local stop = h.now + limit
		while flow.phase ~= phase and h.now < stop - 1e-9 do
			h.now += DT
			h.step()
		end
	end
	function h.commands(kind: string): { any }
		local out = {}
		for _, c in h.log do
			if c.kind == kind then
				table.insert(out, c)
			end
		end
		return out
	end
	function h.events(kind: string): { any }
		local out = {}
		for _, c in h.log do
			if c.kind == "Event" and c.payload.type == kind then
				table.insert(out, c)
			end
		end
		return out
	end
	function h.warns(code: string): number
		local n = 0
		for _, c in h.log do
			if c.kind == "Warn" and c.code == code then
				n += 1
			end
		end
		return n
	end
	return h
end

local function startFight(flow: any, h: any)
	flow:markReady(1)
	flow:markReady(2)
	h.step()
	h.advance(Pvp.Arenas.Preparation)
end

local function longestCinematic(): number
	local longest = 0
	for _, kit in Fighters.Kits do
		local ult = kit.Ultimate
		if ult and type(ult.CinematicDuration) == "number" then
			longest = math.max(longest, ult.CinematicDuration)
		end
	end
	return longest
end

return function(t)
	t.test(
		"configuration : CinematicHoldMax couvre la plus longue cinématique d'ultime, sans dépasser un round",
		function()
			local longest = longestCinematic()
			t.ok(longest > 0, "cinématiques lues dans Config.Fighters")
			t.ok(FLOW.CinematicHoldMax > longest, "aucune cinématique légitime coupée")
			t.ok(FLOW.CinematicHoldMax < duel.RoundDuration)
		end
	)

	t.test("configuration : MatchMaxDuration au-dessus du pire cas normal d'un match", function()
		local worst = Pvp.Arenas.LoadWaitBeforeStart
			+ duel.MaxRounds * (Pvp.Arenas.Preparation + duel.RoundDuration + FLOW.CinematicHoldMax + duel.RoundEndAnnounce)
			+ Mvp.Ceremony.MaxDuration
			+ FLOW.EndScreenDuration
		t.ok(FLOW.MatchMaxDuration > worst, string.format("%.1f > %.1f", FLOW.MatchMaxDuration, worst))
	end)

	t.test(
		"S-02 : sonde de cinématique toujours vraie : round résolu au plus tard CinematicHoldMax après le chrono",
		function()
			local flow = newFlow()
			local h = harness(flow)
			startFight(flow, h)
			h.cinematic = true
			h.hp[1], h.hp[2] = 80, 40
			local chrono = flow.roundEndsAt
			h.advance(duel.RoundDuration + FLOW.CinematicHoldMax - DT * 2)
			t.eq(flow.phase, "Fighting", "attente bornée mais pas encore écoulée")
			h.untilPhase("RoundEnd", FLOW.CinematicHoldMax)
			t.eq(flow.phase, "RoundEnd")
			local roundEnd = h.events("RoundEnd")[1]
			t.ok(roundEnd.at <= chrono + FLOW.CinematicHoldMax + DT, "fin à " .. roundEnd.at)
			t.eq(roundEnd.payload.winnerUserId, 1)
			t.eq(roundEnd.payload.reason, "Timeout")
			t.eq(h.warns("cinematic_hold_exceeded"), 1, "journalisé une fois")
		end
	)

	t.test(
		"S-02 : KO pendant une cinématique bloquée : résolu au plus tard CinematicHoldMax après le KO",
		function()
			local flow = newFlow()
			local h = harness(flow)
			startFight(flow, h)
			h.cinematic = true
			h.advance(DT * 4)
			t.eq(flow.phase, "Fighting", "sans rien à résoudre, aucune attente ne commence")
			local koAt = h.now
			flow:onKO(2, 1, koAt)
			h.untilPhase("RoundEnd", FLOW.CinematicHoldMax * 2)
			t.eq(flow.phase, "RoundEnd")
			local at = h.events("RoundEnd")[1].at
			t.ok(at >= koAt + FLOW.CinematicHoldMax - DT, "l'attente a bien eu lieu")
			t.ok(at <= koAt + FLOW.CinematicHoldMax + DT, "bornée")
			t.eq(h.events("RoundEnd")[1].payload.reason, "KO")
		end
	)

	t.test("S-02 : cinématique légitime plus courte que la borne : la fin du round l'attend, sans journal", function()
		local flow = newFlow()
		local h = harness(flow)
		startFight(flow, h)
		h.advance(duel.RoundDuration - DT)
		h.cinematic = true
		local endsAt = h.now + longestCinematic()
		h.advance(DT * 2)
		t.eq(flow.phase, "Fighting", "chrono écoulé, cinématique en cours")
		h.cinematic = function()
			return h.now < endsAt
		end
		h.untilPhase("RoundEnd", FLOW.CinematicHoldMax)
		t.eq(flow.phase, "RoundEnd")
		t.ok(h.events("RoundEnd")[1].at >= endsAt, "résolu après la fin de la cinématique")
		t.eq(h.warns("cinematic_hold_exceeded"), 0)
	end)

	t.test(
		"S-02 : l'attente repart de zéro à chaque round (borne dépassée au round 1, attente normale au round 2)",
		function()
			local flow = newFlow()
			local h = harness(flow)
			startFight(flow, h)
			h.cinematic = true
			flow:onKO(2, 1, h.now)
			h.untilPhase("RoundEnd", FLOW.CinematicHoldMax * 2)
			t.eq(h.warns("cinematic_hold_exceeded"), 1, "round 1 : borne dépassée")
			h.cinematic = false
			h.untilPhase("Fighting", duel.RoundEndAnnounce + Pvp.Arenas.Preparation + DT * 4)
			t.eq(flow.round, 2)
			local koAt = h.now
			h.cinematic = true
			flow:onKO(1, 2, koAt)
			h.advance(FLOW.CinematicHoldMax - DT * 2)
			t.eq(flow.phase, "Fighting", "round 2 : la cinématique est encore attendue")
			h.cinematic = false
			h.step()
			t.eq(flow.phase, "RoundEnd")
			t.eq(h.warns("cinematic_hold_exceeded"), 1, "aucun journal au round 2")
		end
	)

	t.test(
		"S-02 : sonde de cinématique en erreur : aucune cinématique, round résolu au chrono, journalisé",
		function()
			local flow = newFlow()
			local h = harness(flow)
			startFight(flow, h)
			h.cinematic = function(): boolean
				error("sonde en panne")
			end
			h.hp[2] = 30
			h.advance(duel.RoundDuration)
			t.eq(flow.phase, "RoundEnd")
			t.eq(h.warns("cinematic_probe_error"), 1)
		end
	)

	t.test("S-02 : PV illisibles en permanence : le chien de garde termine le match à MatchMaxDuration", function()
		local flow = newFlow()
		local h = harness(flow)
		startFight(flow, h)
		h.hpError = true
		h.advance(FLOW.MatchMaxDuration - h.now - DT)
		t.eq(flow.phase, "Fighting", "bloqué, mais pas d'erreur levée")
		t.eq(#h.commands("Release"), 0)
		h.advance(DT)
		t.eq(flow.phase, "Done", "fin forcée")
		t.ok(flow.ended)
		t.eq(flow.result.kind, "Draw")
		t.eq(h.warns("match_max_duration"), 1)
		t.eq(#h.commands("Release"), 1)
		t.eq(h.commands("Release")[1].arenaId, "A1")
		t.eq(h.commands("Release")[1].at, FLOW.MatchMaxDuration)
		local back = h.commands("ReturnToHub")
		t.eq(#back, 1)
		t.eq(#back[1].userIds, 2, "les deux renvoyés au hub")
		t.eq(#h.events("Results"), 2, "résultats envoyés aux deux")
		t.eq(#h.events("ReturnToHub"), 1)
		local logs = h.commands("Log")
		t.eq(#logs, 1)
		t.eq(logs[1].record.forced, true, "fin forcée journalisée")
		local clear = h.commands("ClearAbilities")
		t.eq(#clear, 1, "capacités coupées à la fin forcée")
		h.advance(DT * 4)
		t.eq(#h.commands("Release"), 1, "une seule libération")
	end)

	t.test(
		"S-02 : match déjà terminé mais bloqué (cérémonie sans fin) : fin forcée sans second calcul",
		function()
			local flow = newFlow()
			local h = harness(flow)
			startFight(flow, h)
			for _ = 1, duel.RoundsToWin do
				flow:onKO(2, 1, h.now)
				h.step()
				h.advance(duel.RoundEndAnnounce)
				if flow.phase == "Preparation" then
					h.advance(Pvp.Arenas.Preparation)
				end
			end
			t.eq(flow.phase, "MvpCeremony")
			flow.ceremony.endAt = math.huge -- défaut simulé : la cérémonie ne finit jamais
			h.untilPhase("Done", FLOW.MatchMaxDuration)
			t.eq(flow.phase, "Done")
			t.ok(h.now <= FLOW.MatchMaxDuration + DT, "au plus tard MatchMaxDuration")
			t.eq(flow.result.kind, "Win", "résultat conservé")
			t.eq(#h.commands("Log"), 1, "un seul journal de fin")
			t.eq(#h.events("Results"), 2, "résultats envoyés à ceux qui ne les avaient pas")
			t.eq(#h.commands("Release"), 1)
			t.eq(#h.commands("ReturnToHub")[1].userIds, 2)
			t.eq(h.warns("match_max_duration"), 1)
		end
	)

	t.test("S-02 : pire cas normal (5 rounds au chrono, attente maximale à chaque round) : jamais coupé", function()
		local flow = newFlow()
		local h = harness(flow)
		h.advance(Pvp.Arenas.LoadWaitBeforeStart - DT)
		flow:markReady(1)
		flow:markReady(2)
		h.advance(DT)
		t.eq(flow.phase, "Preparation")
		h.cinematic = true
		-- 1 gagne, 2 gagne, deux nuls, puis 1 gagne : 2 victoires au 5e round, cérémonie MVP.
		local hpByRound = { { 80, 40 }, { 40, 80 }, { 60, 60 }, { 60, 60 }, { 80, 40 } }
		for round = 1, duel.MaxRounds do
			h.hp[1], h.hp[2] = hpByRound[round][1], hpByRound[round][2]
			h.untilPhase("RoundEnd", Pvp.Arenas.Preparation + duel.RoundDuration + FLOW.CinematicHoldMax + DT * 4)
			t.eq(flow.phase, "RoundEnd", "round " .. round .. " résolu")
			if round < duel.MaxRounds then
				h.untilPhase("Preparation", duel.RoundEndAnnounce + DT * 2)
			end
		end
		h.untilPhase("Done", duel.RoundEndAnnounce + Mvp.Ceremony.MaxDuration + FLOW.EndScreenDuration + DT * 8)
		t.eq(flow.phase, "Done")
		t.eq(flow.result.kind, "Win")
		t.eq(#h.events("MvpStart"), 1)
		t.ok(not flow.forced, "fin normale")
		t.eq(h.warns("match_max_duration"), 0)
		t.ok(h.now < FLOW.MatchMaxDuration, string.format("fini à %.1f s", h.now))
	end)
end
