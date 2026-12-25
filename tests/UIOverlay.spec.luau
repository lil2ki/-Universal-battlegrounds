--!strict
-- T-012 priorité 3 (E-07, E-08 ; FON-PVP-001 à 003, FON-PVP-005, CA-PVP-001-2, CA-PVP-002-2, CA-PVP-003-2,
-- RG-PVP-08, RG-NAV-12) : logique pure de UB_OverlayGui (src/client/Controllers/UI/OverlayModel.luau), panneau de
-- disque (HudModel.discView), drapeau de préparation (UIState) et bloc tactile pendant la préparation (TouchModel).
-- Les évènements viennent du vrai Match/MatchFlow et du vrai Match/Matchmaker (T-011) quand c'est possible.
local C = require("../src/shared/Config/UI")
local Pvp = require("../src/shared/Config/Pvp")
local MvpConfig = require("../src/shared/Config/Mvp")
local Table = require("../src/shared/Strings/Table")
local Core = require("../src/shared/Strings/Core")
local Formats = require("../src/shared/Strings/Formats")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Matchmaker = require("../src/shared/Match/Matchmaker")
local OverlayModel = require("../src/client/Controllers/UI/OverlayModel")
local HudModel = require("../src/client/Controllers/UI/HudModel")
local TouchModel = require("../src/client/Controllers/UI/TouchModel")
local UIState = require("../src/client/Controllers/UI/UIState")

local A = C.Attributes
local E = C.MatchEvents
local PH = "—"
local ME, OTHER = 1, 2

local function ctx(localUserId: number?)
	return {
		ui = C,
		pvp = Pvp,
		localUserId = localUserId or ME,
		nameOf = function(userId: number?): string
			return "Joueur" .. tostring(userId)
		end,
	}
end

local function disc(stateName: string?, count: number?, max: number?, countdownEnd: number?, queuePos: number?)
	return {
		[A.DiscMode] = "Duel",
		[A.DiscState] = stateName,
		[A.DiscCount] = count,
		[A.DiscMax] = max,
		[A.DiscCountdownEnd] = countdownEnd,
		[A.DiscQueuePos] = queuePos,
	}
end

local function has(list: { string }, value: string): boolean
	return table.find(list, value) ~= nil
end

-- Match 1v1 réel (MatchFlow) : renvoie le flux et une fonction qui avance l'horloge et livre les MatchEvent reçus
-- par `userId` à `deliver(payload, now)`.
local function realMatch(userId: number, deliver: (payload: any, now: number) -> ())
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
		matchId = "m-ui",
		mode = "Duel",
		arenaId = "A1",
		players = {
			{ userId = ME, name = "Alpha", fighterId = "RubberBrawler" },
			{ userId = OTHER, name = "Bravo", fighterId = "VoidSorcerer" },
		},
	}, rules, start)
	local sim = { now = start, hp = { [ME] = 100, [OTHER] = 100 } }
	local probe = {
		hp = function(id: number): number
			return sim.hp[id] or 0
		end,
		cinematic = function(): boolean
			return false
		end,
	}
	local dt = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor
	function sim.step()
		for _, command in flow:step(sim.now, probe) do
			if command.kind == "Event" and table.find(command.to, userId) then
				deliver(command.payload, sim.now)
			end
		end
	end
	function sim.advance(seconds: number)
		local target = sim.now + seconds
		while sim.now < target - 1e-9 do
			sim.now = math.min(sim.now + dt, target)
			sim.step()
		end
	end
	sim.flow = flow
	return sim
end

return function(t)
	-- Configuration -------------------------------------------------------------------------------------------------
	t.test("Config : contrat E-07 / E-08 aligné sur T-011 (attributs, tag, évènements, durées)", function()
		t.eq(A.DiscId, Pvp.Tech.DiscIdAttribute, "UB_DiscId")
		t.eq(C.Discs.Tag, Pvp.Tech.DiscTag, "tag des disques")
		local D = Pvp.Tech.DiscAttributes
		t.eq(A.DiscMode, D.Mode)
		t.eq(A.DiscState, D.State)
		t.eq(A.DiscCount, D.Count)
		t.eq(A.DiscMax, D.Max)
		t.eq(A.DiscCountdownEnd, D.CountdownEnd)
		t.eq(A.DiscQueuePos, D.QueuePos)
		t.eq(A.MatchId, Pvp.Tech.MatchIdAttribute)
		t.eq(A.Context, Pvp.Tech.ContextAttribute)
		for state in Pvp.Discs.RingColors do
			t.ok(C.Discs.States[state] ~= nil, "état de disque affiché : " .. state)
		end
		t.ok(C.Discs.States[C.Discs.CountdownState] ~= nil and C.Discs.States[C.Discs.ArenaWaitState] ~= nil)
		t.eq(C.Arena.BannerDuration, Pvp.Modes.Duel.RoundEndAnnounce, "annonce = durée serveur de fin de round")
		t.ok(C.Arena.TimeUpShow > 0 and C.Arena.TimeUpShow < C.Arena.BannerDuration, "TEMPS ! puis gagnant")
		t.ok(C.Arena.FightShow > 0 and C.Arena.LoadingGrace > 0)
		t.ok(C.Discs.Countdown.Size[C.Axis.X] > 0 and C.Discs.Countdown.YY, "CountdownBig carré (YY)")
		for _, name in { "CountdownStarted", "CountdownCancelled", "ArenaWait", "Launch", "Forfeit" } do
			t.eq(E[name], name, "évènement de file " .. name)
		end
	end)

	-- §3.7 panneau de disque (HudModel.discView) --------------------------------------------------------------------
	t.test("E-07 panneau : 6 états, icône et texte lisibles sans la couleur ; n/max ; décompte ceil", function()
		local now = 50
		local expected = {
			Free = { "disc.state.free", "DiscFree" },
			Waiting = { "disc.state.waiting", "DiscWaiting" },
			Countdown = { "disc.state.countdown", "DiscCountdown" },
			ArenaWait = { "disc.state.arena_wait", "DiscArenaWait" },
			Launch = { "disc.state.launch", "DiscLaunch" },
			Soon = { "disc.state.soon", "Lock" },
		}
		for state, pair in expected do
			local view = HudModel.discView(disc(state, 1, 2, now + 3.2, 4), now, C)
			t.eq(view.stateKey, pair[1], state)
			t.eq(view.icon, pair[2], state .. " icône")
			t.ok(C.Icons[view.icon] ~= nil, state .. " icône du manifeste UI")
			t.eq(view.modeKey, "disc.mode_1v1")
		end
		local countdown = HudModel.discView(disc("Countdown", 2, 2, now + 3.2), now, C)
		t.eq(countdown.stateArgs.s, 4, "ceil(3,2) = 4")
		local wait = HudModel.discView(disc("ArenaWait", 2, 2, nil, 3), now, C)
		t.eq(wait.stateArgs.n, 3, "position d'attente d'arène")
		local free = HudModel.discView(disc("Free", 0, 2), now, C)
		t.eq(free.countKey, "disc.count")
		t.eq(free.countArgs.n, 0)
		t.eq(free.countArgs.max, 2, "« Vide » : 0/2")
	end)

	t.test("E-07 panneau « Chargement » : sans attributs, common.placeholder_value partout", function()
		local view = HudModel.discView({}, 0, C)
		t.eq(view.modeKey, "common.placeholder_value")
		t.eq(view.countKey, "common.placeholder_value")
		t.eq(view.stateKey, "common.placeholder_value")
		t.eq(view.icon, "Placeholder")
	end)

	t.test("CA-PVP-001-2 : inscription réelle (Matchmaker) => panneau « 1/2 » au relevé suivant", function()
		local mm = Matchmaker.new({ { id = "Duel1", mode = "Duel" } }, Pvp)
		local poll = Pvp.Discs.PollInterval
		local now = 0
		mm:observe(ME, "Duel1", now, true, true)
		while now <= Pvp.Discs.EnterDelay + poll do
			now += poll
			mm:observe(ME, "Duel1", now, true, true)
			mm:step(now)
		end
		local v = mm:view("Duel1")
		local view = HudModel.discView(disc(v.state, v.count, v.max, v.countdownEnd, v.queuePos), now, C)
		t.eq(view.stateKey, "disc.state.waiting")
		t.eq(view.countArgs.n, 1)
		t.eq(view.countArgs.max, 2)
		t.ok(now - Pvp.Discs.EnterDelay <= Pvp.Discs.EnterDelay + poll, "affiché en <= 0,5 s + un relevé")
	end)

	-- §3.7 bannière de file ------------------------------------------------------------------------------------------
	t.test("E-07 bannière : visible en file seulement ; « En attente… n/max » ; indication de sortie", function()
		local state = OverlayModel.new()
		t.ok(not OverlayModel.queueView("Hub", disc("Waiting", 1, 2), 0, state, C, PH).visible, "hub")
		t.ok(not OverlayModel.queueView("Match", disc("Waiting", 1, 2), 0, state, C, PH).visible, "match")
		local view = OverlayModel.queueView("Queue", disc("Waiting", 1, 2), 0, state, C, PH)
		t.ok(view.visible)
		t.eq(view.key, "queue.banner_waiting")
		t.eq(view.args.n, 1)
		t.eq(view.args.max, 2)
		t.eq(view.countdown, nil, "pas de décompte en attente")
		local unknown = OverlayModel.queueView("Queue", nil, 0, state, C, PH)
		t.eq(unknown.args.n, PH, "disque inconnu : placeholder")
		t.eq(unknown.args.max, PH)
	end)

	t.test("E-07 bannière : attente d'arène => queue.arena_wait { n = UB_QueuePos }", function()
		local state = OverlayModel.new()
		local view = OverlayModel.queueView("Queue", disc("ArenaWait", 2, 2, nil, 2), 0, state, C, PH)
		t.eq(view.key, "queue.arena_wait")
		t.eq(view.args.n, 2)
		t.eq(view.countdown, nil)
	end)

	t.test("CA-PVP-002-2 : grand décompte = ceil(fin − maintenant), 5 à 1, coupé à 0", function()
		local state = OverlayModel.new()
		local endsAt = 100 + Pvp.Modes.Duel.Countdown
		local seen = {}
		local now = 100
		while now < endsAt + 1 do
			local view = OverlayModel.queueView("Queue", disc("Countdown", 2, 2, endsAt), now, state, C, PH)
			if view.countdown ~= nil and seen[#seen] ~= view.countdown then
				table.insert(seen, view.countdown)
			end
			if now >= endsAt then
				t.eq(view.countdown, nil, "coupé à 0")
			end
			now += 1 / 60
		end
		t.eq(table.concat(seen, ","), "5,4,3,2,1")
	end)

	t.test("CA-PVP-002-2 : chaque chiffre change à moins de CountdownSyncTolerance de la seconde exacte", function()
		local state = OverlayModel.new()
		local endsAt = 200 + Pvp.Modes.Duel.Countdown
		local frame = 1 / 30 -- appareil lent (30 FPS)
		local previous: number? = nil
		local now = 200
		while now < endsAt + frame do
			local digit = OverlayModel.queueView("Queue", disc("Countdown", 2, 2, endsAt), now, state, C, PH).countdown
			if digit ~= previous and previous ~= nil then
				local boundary = endsAt - (previous - 1)
				t.ok(math.abs(now - boundary) <= Pvp.Discs.CountdownSyncTolerance, "écart à " .. tostring(previous))
			end
			previous = digit
			now += frame
		end
	end)

	t.test(
		"Kit.setTextIfChanged : signature stable (ordre des arguments), change avec la clé ou une valeur",
		function()
			local a = HudModel.textSignature("queue.banner_waiting", { n = 1, max = 2 })
			t.eq(a, HudModel.textSignature("queue.banner_waiting", { max = 2, n = 1 }), "ordre indifférent")
			t.ok(a ~= HudModel.textSignature("queue.banner_waiting", { n = 2, max = 2 }), "valeur changée : réécrit")
			t.ok(a ~= HudModel.textSignature("queue.arena_wait", { n = 1, max = 2 }), "clé changée : réécrit")
			t.ok(
				HudModel.textSignature("match.fight", nil) == HudModel.textSignature("match.fight", {}),
				"sans argument"
			)
			t.eq(HudModel.textSignature(nil, { n = 1 }), "", "clé absente : texte vide")
			t.ok(HudModel.textSignature("a", { b = 1 }) ~= HudModel.textSignature("a", { b = "1x" }))
			-- Contrat : clé puis arguments triés par nom (indépendant de l'ordre de parcours de la table).
			local many = HudModel.textSignature("k", { z = 1, y = 2, x = 3, w = 4, v = 5, u = 6 })
			t.eq(many, table.concat({ "k", "u=6", "v=5", "w=4", "x=3", "y=2", "z=1" }, "\0"), "arguments triés")
		end
	)

	t.test("CountdownBig : une animation d'échelle par nouvelle seconde, aucune hors décompte", function()
		t.ok(OverlayModel.pulse(nil, 5))
		t.ok(OverlayModel.pulse(5, 4))
		t.ok(not OverlayModel.pulse(4, 4), "même seconde")
		t.ok(not OverlayModel.pulse(1, nil), "fin du décompte")
	end)

	t.test("RC-07 : la bannière suit l'état du disque, pas l'évènement (exclusion au lancement)", function()
		local state = OverlayModel.new()
		local now = 300
		OverlayModel.onEvent(state, { type = E.CountdownStarted, discId = "Duel1", endsAt = now + 5 }, now, ctx())
		-- Repli tant que les attributs manquent : le décompte de l'évènement s'affiche.
		t.eq(OverlayModel.queueView("Queue", nil, now + 1, state, C, PH).countdown, 4, "repli sur l'évènement")
		-- Exclusion au lancement : aucun CountdownCancelled ; le disque repasse en Waiting.
		local view = OverlayModel.queueView("Queue", disc("Waiting", 1, 2), now + 2, state, C, PH)
		t.eq(view.countdown, nil, "les attributs font foi : plus de décompte")
		t.eq(view.key, "queue.banner_waiting")
		-- Disque en attente d'arène sans évènement ArenaWait.
		local wait = OverlayModel.queueView("Queue", disc("ArenaWait", 2, 2, nil, 1), now + 2, state, C, PH)
		t.eq(wait.key, "queue.arena_wait")
		t.eq(wait.countdown, nil)
		-- Attributs lus : le repli est effacé (s'ils manquent de nouveau, aucun décompte périmé ne revient).
		OverlayModel.onDisc(state, disc("Waiting", 1, 2), C)
		t.eq(state.countdown, nil)
		t.eq(OverlayModel.queueView("Queue", nil, now + 2, state, C, PH).countdown, nil)
	end)

	t.test("RC-07 : sortie de la file => repli effacé ; repli d'attente d'arène sans attributs", function()
		local state = OverlayModel.new()
		OverlayModel.onEvent(state, { type = E.ArenaWait, discId = "Duel1", position = 2 }, 0, ctx())
		local view = OverlayModel.queueView("Queue", nil, 0, state, C, PH)
		t.eq(view.key, "queue.arena_wait")
		t.eq(view.args.n, 2)
		OverlayModel.onContext(state, "Hub", C)
		t.eq(state.arenaWait, nil)
		OverlayModel.onEvent(state, { type = E.CountdownStarted, endsAt = 10 }, 0, ctx())
		OverlayModel.onContext(state, "Queue", C)
		t.ok(state.countdown ~= nil, "toujours en file : repli gardé")
		OverlayModel.onDisc(state, nil, C)
		t.ok(state.countdown ~= nil, "attributs absents : repli gardé")
	end)

	t.test("RC-07 (Matchmaker réel) : exclusion au lancement sans CountdownCancelled ; vue = Waiting", function()
		local mm = Matchmaker.new({ { id = "Duel1", mode = "Duel" } }, Pvp)
		local poll = Pvp.Discs.PollInterval
		local now = 0
		local events = {}
		local function pass(aliveOther: boolean)
			now += poll
			for _, e in mm:observe(ME, "Duel1", now, true, true) do
				table.insert(events, e)
			end
			for _, e in mm:observe(OTHER, "Duel1", now, aliveOther, aliveOther) do
				table.insert(events, e)
			end
			for _, e in mm:step(now) do
				table.insert(events, e)
			end
		end
		for _ = 1, 4 do
			pass(true)
		end
		t.eq(mm:view("Duel1").state, "Countdown", "décompte lancé")
		-- OTHER meurt juste avant la fin du décompte.
		local guard = 0
		while mm:view("Duel1").state == "Countdown" and guard < 100 do
			guard += 1
			local remaining = (mm:view("Duel1").countdownEnd or now) - now
			pass(remaining > poll)
		end
		-- Le joueur resté inscrit reçoit seulement les évènements qui lui sont adressés : on les rejoue tous (avec ou
		-- sans CountdownCancelled : le résultat affiché ne doit pas en dépendre).
		local state = OverlayModel.new()
		for _, e in events do
			local to = e.userIds or { e.userId }
			if table.find(to, ME) then
				OverlayModel.onEvent(state, e, now, ctx())
			end
		end
		local launched = false
		for _, e in events do
			if e.type == "Launch" then
				launched = true
			end
		end
		local v = mm:view("Duel1")
		local attrs = disc(v.state, v.count, v.max, v.countdownEnd, v.queuePos)
		OverlayModel.onDisc(state, attrs, C)
		local view = OverlayModel.queueView("Queue", attrs, now, state, C, PH)
		t.ok(not launched, "pas de lancement")
		t.eq(v.state, "Waiting", "disque revenu en attente (1/2)")
		t.eq(view.countdown, nil, "aucun décompte affiché au joueur resté inscrit")
		t.eq(view.key, "queue.banner_waiting")
		t.eq(view.args.n, 1)
	end)

	-- Cas exact de RC-07 (recontrôle AG-09 de T-011) : disque en ArenaWait (aucune arène libre), un inscrit meurt,
	-- exclu au lancement suivant (S-08). Avant le lot 3 de T-011, _unregister n'émet CountdownCancelled que depuis
	-- Countdown : le joueur resté inscrit ne reçoit AUCUN évènement, seuls les attributs repassent en Waiting. Après le
	-- lot 3 (décision AG-00 du 25/12/2026), il reçoit CountdownCancelled. Le test vaut dans les deux cas : seul
	-- l'affichage est exigé.
	t.test(
		"RC-07 (Matchmaker réel, ArenaWait) : exclusion au lancement => annonce d'attente d'arène effacée",
		function()
			local mm = Matchmaker.new({ { id = "Duel1", mode = "Duel" } }, Pvp, nil, {}) -- aucune arène : ArenaWait
			local poll = Pvp.Discs.PollInterval
			local now = 0
			local state = OverlayModel.new()
			local received: { string } = {} -- types des évènements adressés au joueur resté inscrit (ME)
			local function deliver(events: { any })
				for _, e in events do
					local to = e.userIds or { e.userId }
					if table.find(to, ME) then
						table.insert(received, e.type)
						OverlayModel.onEvent(state, e, now, ctx())
					end
				end
			end
			local function pass(otherAlive: boolean)
				now += poll
				deliver(mm:observe(ME, "Duel1", now, true, true))
				deliver(mm:observe(OTHER, "Duel1", now, otherAlive, otherAlive))
				deliver(mm:step(now))
			end
			local guard = 0
			while mm:view("Duel1").state ~= "ArenaWait" and guard < 100 do
				guard += 1
				pass(true)
			end
			local v = mm:view("Duel1")
			t.eq(v.state, "ArenaWait", "décompte fini, aucune arène libre")
			t.ok(has(received, "CountdownStarted") and has(received, "ArenaWait"), "évènements reçus jusque-là")
			local attrs = disc(v.state, v.count, v.max, v.countdownEnd, v.queuePos)
			local waiting = OverlayModel.queueView("Queue", attrs, now, state, C, PH)
			t.eq(waiting.key, "queue.arena_wait", "annonce d'attente d'arène")
			t.eq(waiting.args.n, 1, "position 1")
			t.eq(waiting.countdown, nil)
			-- Le repli par évènement est armé (ArenaWait reçu) : c'est lui qui resterait affiché sans les attributs.
			t.ok(state.arenaWait ~= nil, "repli ArenaWait armé")

			-- OTHER meurt pendant l'attente d'arène : exclu au relevé suivant (S-08).
			table.clear(received)
			pass(false)
			v = mm:view("Duel1")
			t.eq(v.state, "Waiting", "disque revenu en Waiting (1/2)")
			t.eq(v.count, 1)
			for _, kind in received do
				t.eq(kind, "CountdownCancelled", "seul évènement admis pour le joueur resté (lot 3 de T-011)")
			end
			if not has(received, "CountdownCancelled") then
				-- Comportement serveur avant le lot 3 : rien reçu, l'évènement seul laisserait l'attente d'arène.
				t.eq(#received, 0, "aucun évènement pour le joueur resté : seuls les attributs changent")
				t.ok(state.arenaWait ~= nil, "l'évènement seul laisserait l'attente d'arène")
			end

			-- Attribut d'état du disque repassé en Waiting (DiscChanged) : il fait foi.
			attrs = disc(v.state, v.count, v.max, v.countdownEnd, v.queuePos)
			local view = OverlayModel.queueView("Queue", attrs, now, state, C, PH)
			t.eq(view.key, "queue.banner_waiting", "bannière « En attente… »")
			t.eq(view.args.n, 1)
			t.eq(view.countdown, nil, "aucun décompte")
			OverlayModel.onDisc(state, attrs, C)
			t.eq(state.arenaWait, nil, "repli effacé à la lecture des attributs")
			t.eq(state.countdown, nil)
			local after = OverlayModel.queueView("Queue", nil, now, state, C, PH)
			t.eq(after.key, "queue.banner_waiting", "même sans attributs ensuite, plus d'attente d'arène périmée")
			t.eq(after.countdown, nil)
		end
	)

	-- Lot 3 de T-011 (décision AG-00 du 25/12/2026, point 15) : le serveur émettra aussi CountdownCancelled depuis
	-- ArenaWait. L'évènement et l'attribut d'état du disque (retour à Waiting) coexistent : même affichage final et un
	-- seul toast, quel que soit l'ordre d'arrivée ; départ en Countdown ou en ArenaWait.
	t.test(
		"RC-07 (lot 3) : CountdownCancelled et attribut Waiting, dans les deux ordres : aucun double effet",
		function()
			local now = 400
			local function scenario(origin: string, eventFirst: boolean)
				local state = OverlayModel.new()
				local toasts: { string } = {}
				local function event(payload: any)
					for _, key in OverlayModel.onEvent(state, payload, now, ctx()) do
						table.insert(toasts, key)
					end
				end
				-- Avant l'annulation : décompte en cours, ou attente d'arène (évènements et attributs reçus).
				event({ type = E.CountdownStarted, discId = "Duel1", endsAt = now + 3 })
				local before = disc("Countdown", 2, 2, now + 3)
				if origin == "ArenaWait" then
					event({ type = E.ArenaWait, discId = "Duel1", position = 1 })
					before = disc("ArenaWait", 2, 2, nil, 1)
				end
				OverlayModel.onDisc(state, before, C)
				local shown = OverlayModel.queueView("Queue", before, now, state, C, PH)
				if origin == "ArenaWait" then
					t.eq(shown.key, "queue.arena_wait", origin .. " : attente d'arène affichée")
				else
					t.eq(shown.countdown, 3, origin .. " : décompte affiché")
				end
				-- Annulation : l'évènement et l'attribut, dans l'ordre demandé.
				local after = disc("Waiting", 1, 2)
				local cancel = { type = E.CountdownCancelled, discId = "Duel1" }
				if eventFirst then
					event(cancel)
					OverlayModel.onDisc(state, after, C)
				else
					OverlayModel.onDisc(state, after, C)
					local mid = OverlayModel.queueView("Queue", after, now, state, C, PH)
					t.eq(mid.key, "queue.banner_waiting", origin .. " : l'attribut seul efface déjà l'affichage")
					t.eq(mid.countdown, nil)
					t.eq(#toasts, 0, origin .. " : l'attribut ne donne pas de toast")
					event(cancel)
				end
				local view = OverlayModel.queueView("Queue", after, now, state, C, PH)
				local bare = OverlayModel.queueView("Queue", nil, now, state, C, PH) -- attributs perdus ensuite
				t.ok(state.countdown == nil and state.arenaWait == nil, origin .. " : aucun repli restant")
				return {
					signature = table.concat({
						tostring(view.key),
						tostring(view.args and view.args.n),
						tostring(view.args and view.args.max),
						tostring(view.countdown),
						tostring(bare.key),
						tostring(bare.countdown),
					}, "|"),
					toasts = toasts,
				}
			end
			for _, origin in { "Countdown", "ArenaWait" } do
				local eventFirst = scenario(origin, true)
				local attrFirst = scenario(origin, false)
				t.eq(
					eventFirst.signature,
					attrFirst.signature,
					origin .. " : même affichage final dans les deux ordres"
				)
				t.eq(eventFirst.signature, "queue.banner_waiting|1|2|nil|queue.banner_waiting|nil", origin)
				for _, result in { eventFirst, attrFirst } do
					t.eq(#result.toasts, 1, origin .. " : un seul toast")
					t.eq(result.toasts[1], "queue.countdown_cancelled")
				end
			end
			-- Attributs jamais reçus (disque hors du streaming) : l'évènement seul efface aussi l'attente d'arène.
			local state = OverlayModel.new()
			OverlayModel.onEvent(state, { type = E.ArenaWait, discId = "Duel1", position = 2 }, now, ctx())
			t.eq(OverlayModel.queueView("Queue", nil, now, state, C, PH).key, "queue.arena_wait")
			OverlayModel.onEvent(state, { type = E.CountdownCancelled, discId = "Duel1" }, now, ctx())
			local view = OverlayModel.queueView("Queue", nil, now, state, C, PH)
			t.eq(view.key, "queue.banner_waiting", "CountdownCancelled depuis ArenaWait : attente d'arène effacée")
			t.eq(view.countdown, nil)
		end
	)

	-- §3.8 E-08 ------------------------------------------------------------------------------------------------------
	t.test("E-08 : roundSteps : KO, fin du chrono (TEMPS ! puis gagnant), égalité, double KO", function()
		local ko = OverlayModel.roundSteps({ round = 1, winnerUserId = ME, reason = "KO" }, "Alpha", C)
		t.eq(#ko, 1)
		t.eq(ko[1].key, "match.round_winner")
		t.eq(ko[1].args.n, 1)
		t.eq(ko[1].args.name, "Alpha")
		t.eq(ko[1].duration, C.Arena.BannerDuration)
		local timeout = OverlayModel.roundSteps({ round = 2, winnerUserId = OTHER, reason = "Timeout" }, "Bravo", C)
		t.eq(#timeout, 2)
		t.eq(timeout[1].key, "match.time_up")
		t.eq(timeout[2].key, "match.round_winner")
		t.eq(timeout[2].args.name, "Bravo")
		t.ok(math.abs(timeout[1].duration + timeout[2].duration - C.Arena.BannerDuration) < 1e-9, "2 s au total")
		local tie = OverlayModel.roundSteps({ round = 3, reason = "TimeoutDraw" }, nil, C)
		t.eq(tie[1].key, "match.time_up")
		t.eq(tie[2].key, "match.round_draw")
		t.eq(tie[2].args.n, 3)
		local double = OverlayModel.roundSteps({ round = 4, reason = "DoubleKO" }, nil, C)
		t.eq(#double, 1)
		t.eq(double[1].key, "match.round_draw")
		t.eq(OverlayModel.currentStep(timeout, 10, 10 + C.Arena.TimeUpShow / 2), timeout[1])
		t.eq(OverlayModel.currentStep(timeout, 10, 10 + C.Arena.TimeUpShow), timeout[2])
		t.eq(OverlayModel.currentStep(timeout, 10, 10 + C.Arena.BannerDuration), nil, "terminé")
		t.eq(OverlayModel.currentStep(timeout, 10, 9), nil, "pas encore commencé")
	end)

	t.test("E-08 : chargement (Launch) -> préparation 3, 2, 1 -> COMBAT ! 0,6 s -> rien", function()
		local state = OverlayModel.new()
		local now = 10
		OverlayModel.onEvent(state, { type = E.Launch, discId = "Duel1", matchId = "m" }, now, ctx())
		t.ok(OverlayModel.view(state, now).loading, "ArenaLoading")
		local prepEnd = now + Pvp.Arenas.Preparation
		OverlayModel.onEvent(state, { type = E.Prep, round = 1, endsAt = prepEnd }, now, ctx())
		local view = OverlayModel.view(state, now)
		t.ok(not view.loading, "chargement terminé à Prep")
		t.ok(view.prep, "drapeau Prep")
		t.eq(view.prepDigit, 3)
		t.eq(OverlayModel.view(state, now + 1.5).prepDigit, 2)
		t.eq(OverlayModel.view(state, now + 2.5).prepDigit, 1)
		t.eq(OverlayModel.view(state, prepEnd).prepDigit, nil, "0 n'est pas affiché")
		t.ok(OverlayModel.view(state, prepEnd).prep, "toujours en préparation tant que RoundStart n'est pas reçu")
		OverlayModel.onEvent(state, { type = E.RoundStart, round = 1, endsAt = prepEnd + 90 }, prepEnd, ctx())
		view = OverlayModel.view(state, prepEnd)
		t.ok(view.fight and not view.prep, "COMBAT ! et fin du drapeau")
		t.ok(OverlayModel.view(state, prepEnd + C.Arena.FightShow - 0.01).fight)
		OverlayModel.tick(state, prepEnd + C.Arena.FightShow, ctx())
		view = OverlayModel.view(state, prepEnd + C.Arena.FightShow)
		t.ok(not view.fight and not view.timed, "plus rien à animer : RenderStepped coupé")
	end)

	t.test("E-08 : fin de round : annonce 2 s ; forfait : bandeau 2 s au restant, gardé à MvpStart", function()
		local state = OverlayModel.new()
		OverlayModel.onEvent(state, { type = E.RoundEnd, round = 1, winnerUserId = OTHER, reason = "KO" }, 0, ctx())
		local view = OverlayModel.view(state, 0)
		t.eq(view.banner.key, "match.round_winner")
		t.eq(view.banner.args.name, "Joueur2", "nom résolu par nameOf")
		t.eq(OverlayModel.view(state, C.Arena.BannerDuration).banner, nil)
		OverlayModel.onEvent(state, { type = E.Forfeit, winnerUserId = ME }, 5, ctx())
		OverlayModel.onEvent(state, { type = E.MvpStart, userId = ME, startAt = 5.3, duration = 6.5 }, 5, ctx())
		t.ok(OverlayModel.view(state, 6).forfeit, "Forfeit puis MvpStart dans le même pas : bandeau gardé")
		t.ok(not OverlayModel.view(state, 5 + C.Arena.BannerDuration).forfeit)
		local other = OverlayModel.new()
		OverlayModel.onEvent(other, { type = E.Forfeit, winnerUserId = OTHER }, 5, ctx())
		t.ok(not OverlayModel.view(other, 5).forfeit, "seul le vainqueur restant voit le bandeau")
		OverlayModel.onEvent(state, { type = E.Results, result = "forfeit_win" }, 6, ctx())
		t.ok(not OverlayModel.view(state, 6).forfeit, "Results : tout est effacé")
	end)

	t.test("§3.7 « Erreur » : décompte annulé => toast queue.countdown_cancelled (une fois)", function()
		local state = OverlayModel.new()
		local toasts = OverlayModel.onEvent(state, { type = E.CountdownCancelled, discId = "Duel1" }, 0, ctx())
		t.eq(#toasts, 1)
		t.eq(toasts[1], "queue.countdown_cancelled")
		t.eq(#OverlayModel.onEvent(state, { type = E.CountdownStarted, endsAt = 5 }, 0, ctx()), 0)
		t.eq(#OverlayModel.onEvent(state, { type = "Inconnu" }, 0, ctx()), 0, "évènement inconnu ignoré")
		t.eq(#OverlayModel.onEvent(state, nil, 0, ctx()), 0, "charge invalide ignorée")
	end)

	t.test("RG-PVP-08 « Erreur » : retiré (UB_MatchId effacé sans Results) => common.error_generic", function()
		local state = OverlayModel.new()
		OverlayModel.onEvent(state, { type = E.Launch }, 0, ctx())
		t.eq(#OverlayModel.onMatchId(state, "m1"), 0)
		OverlayModel.onEvent(state, { type = E.Prep, round = 1, endsAt = 8 }, 5, ctx())
		local toasts = OverlayModel.onMatchId(state, nil)
		t.eq(#toasts, 1)
		t.eq(toasts[1], "common.error_generic")
		t.ok(not OverlayModel.view(state, 6).prep, "drapeau Prep retiré")
		-- Fin normale : Results puis effacement : aucun toast.
		local normal = OverlayModel.new()
		OverlayModel.onMatchId(normal, "m2")
		OverlayModel.onEvent(normal, { type = E.Results, result = "victory" }, 0, ctx())
		t.eq(#OverlayModel.onMatchId(normal, nil), 0, "fin normale")
		-- Fin forcée : Results et ReturnToHub (S-02) : aucun toast.
		local forced = OverlayModel.new()
		OverlayModel.onMatchId(forced, "m3")
		OverlayModel.onEvent(forced, { type = E.ReturnToHub }, 0, ctx())
		t.eq(#OverlayModel.onMatchId(forced, ""), 0, "retour au hub reçu")
		t.eq(#OverlayModel.onMatchId(OverlayModel.new(), nil), 0, "hors match : rien")
	end)

	t.test("RG-PVP-08 : Launch sans préparation au-delà de LoadKickAfter + LoadingGrace => un seul toast", function()
		local state = OverlayModel.new()
		OverlayModel.onEvent(state, { type = E.Launch }, 0, ctx())
		local limit = Pvp.Arenas.LoadKickAfter + C.Arena.LoadingGrace
		t.eq(#OverlayModel.tick(state, limit - 0.01, ctx()), 0)
		t.ok(OverlayModel.view(state, limit - 0.01).loading)
		local toasts = OverlayModel.tick(state, limit, ctx())
		t.eq(#toasts, 1)
		t.eq(toasts[1], "common.error_generic")
		t.ok(not OverlayModel.view(state, limit).loading, "spinner retiré")
		t.eq(#OverlayModel.tick(state, limit + 1, ctx()), 0, "une seule fois")
		local ready = OverlayModel.new()
		OverlayModel.onEvent(ready, { type = E.Launch }, 0, ctx())
		OverlayModel.onEvent(ready, { type = E.Prep, round = 1, endsAt = 8 }, Pvp.Arenas.LoadWaitBeforeStart, ctx())
		t.eq(#OverlayModel.tick(ready, limit + 1, ctx()), 0, "préparation reçue : pas d'erreur")
	end)

	t.test("E-08 de bout en bout (MatchFlow réel) : annonces vues par le joueur, 2 rounds, MVP", function()
		local state = OverlayModel.new()
		local seen = {}
		local sim
		sim = realMatch(ME, function(payload: any, now: number)
			OverlayModel.onEvent(state, payload, now, ctx())
			local view = OverlayModel.view(state, now)
			if payload.type == E.Prep then
				table.insert(seen, "Prep" .. tostring(view.prepDigit))
			elseif payload.type == E.RoundStart then
				table.insert(seen, if view.fight then "Fight" else "?")
			elseif payload.type == E.RoundEnd then
				table.insert(seen, view.banner and view.banner.key or "?")
			elseif payload.type == E.MvpStart then
				table.insert(seen, if view.prep or view.fight or view.banner then "?" else "Mvp")
			end
		end)
		sim.flow:markReady(ME)
		sim.flow:markReady(OTHER)
		sim.step()
		sim.advance(Pvp.Arenas.Preparation)
		for _ = 1, Pvp.Modes.Duel.RoundsToWin do
			sim.advance(1)
			sim.flow:onKO(OTHER, ME, sim.now)
			sim.hp[OTHER] = 0
			sim.step()
			sim.hp[OTHER] = 100
			sim.advance(Pvp.Modes.Duel.RoundEndAnnounce + Pvp.Arenas.Preparation)
		end
		t.eq(
			table.concat(seen, ","),
			"Prep3,Fight,match.round_winner,Prep3,Fight,match.round_winner,Mvp",
			"séquence affichée"
		)
	end)

	-- Drapeau de préparation et bloc tactile (§3.8, CA-PVP-003-2) --------------------------------------------------
	t.test("UIState : drapeau Prep sans masquage ; motifs Mvp et End masquent HUD et bloc tactile", function()
		UIState._reset()
		local calls = 0
		UIState.onFlagsChanged(function()
			calls += 1
		end)
		UIState.setFlag(C.Arena.PrepFlag, true)
		UIState.setFlag(C.Arena.PrepFlag, true)
		t.eq(calls, 1, "un seul signal par changement")
		t.ok(UIState.hasFlag(C.Arena.PrepFlag))
		t.ok(not UIState.touchHidden() and not UIState.hudHidden(), "le bloc reste visible en préparation")
		UIState.setFlag(C.Arena.PrepFlag, false)
		t.ok(not UIState.hasFlag(C.Arena.PrepFlag))
		t.eq(calls, 2)
		UIState.setReason(C.Mvp.Reason, true)
		t.ok(UIState.touchHidden() and UIState.hudHidden(), "cérémonie MVP")
		UIState.setReason(C.Mvp.Reason, false)
		UIState.setReason(C.End.Reason, true)
		t.ok(UIState.touchHidden() and UIState.hudHidden(), "écran de fin")
		local layers = HudModel.layers("Match", UIState.hudHidden(), UIState.touchHidden(), true, C)
		t.ok(not layers.hud and not layers.touch and not layers.hub, "RG-NAV-12 : HUD, bloc et hub masqués")
		UIState._reset()
		t.ok(not UIState.hasFlag(C.Arena.PrepFlag) and not UIState.touchHidden())
	end)

	t.test("CA-PVP-003-2 : pendant la préparation, bloc à opacité 0,5 au plus et appuis sans effet", function()
		t.eq(C.Transparency.PrepTouch, 0.5)
		local base = TouchModel.transparency(80, C)
		t.ok(math.abs(TouchModel.prepTransparency(base, false, C) - base) < 1e-9, "hors préparation : réglage")
		t.eq(TouchModel.prepTransparency(base, true, C), C.Transparency.PrepTouch, "80 % => 0,5")
		local dim = TouchModel.transparency(C.Settings.TouchOpacityMin, C)
		t.eq(TouchModel.prepTransparency(dim, true, C), dim, "opacité réglée plus basse conservée")
		t.ok(TouchModel.acceptsPress(false))
		t.ok(not TouchModel.acceptsPress(true))
	end)

	-- Textes ---------------------------------------------------------------------------------------------------------
	t.test("Textes EN et FR des annonces : toutes les variables fournies (aucun « { » restant)", function()
		local cases = {
			{ "queue.banner_waiting", { n = 1, max = 2 } },
			{ "queue.arena_wait", { n = 2 } },
			{ "queue.leave_hint", nil },
			{ "queue.countdown_cancelled", nil },
			{ "disc.count", { n = 0, max = 2 } },
			{ "disc.state.countdown", { s = 3 } },
			{ "disc.state.arena_wait", { n = 1 } },
			{ "match.loading_arena", nil },
			{ "match.fight", nil },
			{ "match.time_up", nil },
			{ "match.opponent_left", nil },
			{ "common.error_generic", nil },
		}
		for _, step in OverlayModel.roundSteps({ round = 2, winnerUserId = ME, reason = "Timeout" }, "Alpha", C) do
			table.insert(cases, { step.key, step.args })
		end
		for _, step in OverlayModel.roundSteps({ round = 2, reason = "DoubleKO" }, nil, C) do
			table.insert(cases, { step.key, step.args })
		end
		for _, language in { "en", "fr" } do
			local strings = Core.new(Table, language)
			for _, case in cases do
				t.ok(strings.has(case[1]), "clé présente : " .. case[1])
				t.ok(Table.FR[case[1]] ~= nil, "clé FR : " .. case[1])
				local text = strings.format(case[1], case[2])
				t.ok(string.find(text, "{", 1, true) == nil, language .. " " .. case[1] .. " : " .. text)
			end
			t.eq(strings.format(Formats.NumberLine, { n = 3 }), "3", "chiffre du décompte")
		end
	end)
end
