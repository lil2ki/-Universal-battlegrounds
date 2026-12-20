--!strict
-- T-011 critère 2 : gestionnaire de match 1v1 (chargement, préparation, rounds, fin, forfait, déconnexion,
-- cérémonie MVP, retour au hub). FON-PVP-003 à 006, FON-MVP-001/002, RG-PVP-08/10/11.
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")

local DT = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor -- pas fin, exact en binaire
local duel = Pvp.Modes.Duel

local function rules()
	return {
		duel = duel,
		arenas = Pvp.Arenas,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = Pvp.Flow,
		mvp = Mvp,
	}
end

local function newFlow(now: number, matchId: string?, a: number?, b: number?)
	return MatchFlow.new({
		matchId = matchId or "m1",
		mode = "Duel",
		arenaId = "A1",
		players = {
			{ userId = a or 1, name = "Alpha", fighterId = "RubberBrawler" },
			{ userId = b or 2, name = "Bravo", fighterId = "VoidSorcerer" },
		},
	}, rules(), now)
end

-- Banc d'essai : horloge, PV, cinématique, journal de toutes les commandes.
local function harness(flow: any, start: number)
	local h = { now = start, hp = { [1] = 100, [2] = 100 }, cinematic = false, log = {} }
	local probe = {
		hp = function(userId: number): number
			return h.hp[userId] or 0
		end,
		cinematic = function(): boolean
			return h.cinematic
		end,
	}
	function h.step(): { any }
		local commands = flow:step(h.now, probe)
		for _, c in commands do
			c.at = h.now
			table.insert(h.log, c)
		end
		return commands
	end
	function h.advance(seconds: number)
		local target = h.now + seconds
		while h.now < target - 1e-9 do
			h.now = math.min(h.now + DT, target)
			h.step()
		end
	end
	function h.until_(predicate: () -> boolean, limit: number)
		local stop = h.now + limit
		while not predicate() and h.now < stop do
			h.now += DT
			h.step()
		end
	end
	function h.events(kind: string, userId: number?): { any }
		local out = {}
		for _, c in h.log do
			if c.kind == "Event" and c.payload.type == kind then
				if userId == nil or table.find(c.to, userId) then
					table.insert(out, c)
				end
			end
		end
		return out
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
	return h
end

local function startFight(flow: any, h: any)
	flow:markReady(1)
	flow:markReady(2)
	h.step()
	h.advance(Pvp.Arenas.Preparation)
end

local function winRoundByKO(flow: any, h: any, victim: number, killer: number)
	flow:onKO(victim, killer, h.now)
	h.hp[victim] = 0
	h.step()
	h.advance(duel.RoundEndAnnounce)
	h.hp[victim] = 100
end

return function(t)
	t.test("chargement : les deux prêts -> Prep immédiat, combat coupé et joueurs figés", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		h.step()
		t.eq(flow.phase, "Loading")
		flow:markReady(1)
		flow:markReady(2)
		h.step()
		t.eq(flow.phase, "Preparation")
		local prep = h.events("Prep")
		t.eq(#prep, 1)
		t.eq(prep[1].payload.endsAt, h.now + Pvp.Arenas.Preparation)
		t.eq(prep[1].payload.matchId, "m1")
		t.eq(#prep[1].to, 2)
		t.eq(h.commands("Combat")[1].enabled, false)
		t.eq(h.commands("Freeze")[1].frozen, true)
		t.eq(#h.commands("ResetRound"), 1)
	end)

	t.test("CA-PVP-003-2 : pendant la Préparation, aucun KO ni dégât n'est compté", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		flow:markReady(1)
		flow:markReady(2)
		h.step()
		flow:onDamage(1, 2, 30)
		flow:onKO(2, 1, h.now)
		h.advance(Pvp.Arenas.Preparation - DT)
		t.eq(flow.phase, "Preparation")
		h.advance(DT)
		t.eq(flow.phase, "Fighting")
		local start = h.events("RoundStart")[1]
		t.eq(start.payload.endsAt, h.now + duel.RoundDuration)
		t.eq(flow.byId[1].stats.damageDealt, 0)
		t.eq(#h.events("KO"), 0)
		local combat = h.commands("Combat")
		t.eq(combat[#combat].enabled, true)
	end)

	t.test(
		"RG-PVP-08 : client non chargé -> départ à LoadWaitBeforeStart, retrait à LoadKickAfter, forfait",
		function()
			local flow = newFlow(0)
			local h = harness(flow, 0)
			flow:markReady(1)
			h.advance(Pvp.Arenas.LoadWaitBeforeStart - DT)
			t.eq(flow.phase, "Loading")
			h.advance(DT)
			t.eq(flow.phase, "Preparation")
			h.advance(Pvp.Arenas.LoadKickAfter - Pvp.Arenas.LoadWaitBeforeStart)
			local removed = h.commands("Remove")
			t.eq(#removed, 1)
			t.eq(removed[1].userId, 2)
			t.eq(flow.result.kind, "Forfeit")
			t.eq(flow.result.winnerUserId, 1)
		end
	)

	t.test("BO3 par KO : RoundEnd, Score, fin, MVP = vainqueur, résultats, retour au hub, arène libérée", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		flow:onDamage(1, 2, 40)
		winRoundByKO(flow, h, 2, 1)
		local roundEnd = h.events("RoundEnd")[1].payload
		t.eq(roundEnd.round, 1)
		t.eq(roundEnd.winnerUserId, 1)
		t.eq(roundEnd.reason, "KO")
		t.eq(h.events("Score")[1].payload.scores[1].wins, 1)
		t.eq(#h.events("KO"), 1)
		t.eq(flow.phase, "Preparation", "round 2 en préparation")
		h.advance(Pvp.Arenas.Preparation)
		winRoundByKO(flow, h, 2, 1)
		t.ok(flow.ended, "match terminé")
		t.eq(flow.result.kind, "Win")
		t.eq(flow.phase, "MvpCeremony")
		local mvp = h.events("MvpStart")[1].payload
		t.eq(mvp.userId, 1, "TA-MVP-001-1 : MVP = vainqueur")
		t.eq(mvp.fighterId, "RubberBrawler")
		t.eq(#h.events("Results"), 0, "pas de résultats avant la fin de la cérémonie")
		h.until_(function()
			return flow.phase == "EndScreen"
		end, Mvp.Ceremony.MaxDuration * 2)
		local results = h.events("Results", 1)[1].payload
		t.eq(results.result, "victory")
		t.eq(h.events("Results", 2)[1].payload.result, "defeat")
		t.eq(results.mvpUserId, 1)
		t.eq(results.rows[1].ko, 2)
		t.eq(results.rows[1].damage, 40)
		t.eq(results.mvpWeights, Mvp.ScoreWeights)
		h.advance(Pvp.Flow.EndScreenDuration)
		t.eq(flow.phase, "Done")
		t.eq(#h.commands("ReturnToHub"), 1)
		t.eq(#h.commands("ReturnToHub")[1].userIds, 2)
		t.eq(h.commands("Release")[1].arenaId, "A1")
		t.eq(#h.events("ReturnToHub"), 1)
	end)

	t.test("TA-MVP-002-1 : de T0 à l'écran de fin <= MaxDuration (6,5 s attendus)", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		winRoundByKO(flow, h, 1, 2)
		h.advance(Pvp.Arenas.Preparation)
		winRoundByKO(flow, h, 1, 2)
		local startAt = h.events("MvpStart")[1].payload.startAt
		h.until_(function()
			return flow.phase == "EndScreen"
		end, Mvp.Ceremony.MaxDuration * 2)
		local shownAt = h.events("Results")[1].at
		local expected = Mvp.Ceremony.CameraTravel + Mvp.Ceremony.DefaultAnimationDuration + Mvp.Ceremony.OutroDuration
		t.ok(shownAt - startAt <= Mvp.Ceremony.MaxDuration, "durée " .. (shownAt - startAt))
		t.ok(math.abs(shownAt - startAt - expected) <= Mvp.Ceremony.SyncTolerance, "≈ " .. expected)
		t.eq(#h.commands("Ceremony"), 1)
		t.eq(h.commands("Ceremony")[1].mvpUserId, 2)
	end)

	t.test("CA-PVP-006-1 : au temps, plus haut pourcentage de PV ; KO en double ignoré", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		h.hp[1], h.hp[2] = 72, 40
		h.advance(duel.RoundDuration - DT * 2)
		t.eq(flow.phase, "Fighting")
		h.advance(DT * 2)
		t.eq(flow.phase, "RoundEnd")
		local roundEnd = h.events("RoundEnd")[1].payload
		t.eq(roundEnd.winnerUserId, 1)
		t.eq(roundEnd.reason, "Timeout")
	end)

	t.test("une cinématique d'ultime retarde l'évaluation de fin de round", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		h.cinematic = true
		h.hp[2] = 10
		h.advance(duel.RoundDuration + DT * 4)
		t.eq(flow.phase, "Fighting")
		h.cinematic = false
		h.step()
		t.eq(flow.phase, "RoundEnd")
	end)

	t.test(
		"TA-PVP-006-2 : égalités répétées -> match nul après MaxRounds, pas de MVP ni de cérémonie (P-03)",
		function()
			local flow = newFlow(0)
			local h = harness(flow, 0)
			startFight(flow, h)
			for round = 1, duel.MaxRounds do
				flow:onKO(1, 2, h.now)
				flow:onKO(2, 1, h.now)
				h.step()
				t.eq(h.events("RoundEnd")[round].payload.winnerUserId, nil)
				h.advance(duel.RoundEndAnnounce)
				if round < duel.MaxRounds then
					h.advance(Pvp.Arenas.Preparation)
				end
			end
			t.eq(flow.round, duel.MaxRounds)
			t.eq(flow.result.kind, "Draw")
			t.eq(#h.events("MvpStart"), 0)
			t.eq(#h.commands("Ceremony"), 0)
			t.eq(flow.phase, "EndScreen")
			t.eq(h.events("Results", 1)[1].payload.result, "draw")
			t.eq(h.events("Results", 1)[1].payload.mvpUserId, nil)
		end
	)

	t.test("CA-PVP-005-1 : déconnexion en plein round -> victoire par forfait en <= MaxResolveDelay", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		flow:onDamage(2, 1, 15)
		h.advance(Pvp.Arenas.Preparation) -- match court, mais le partant a infligé >= LoserMinDamage : pas d'anti-farm
		local leftAt = h.now
		flow:onLeave(2)
		h.until_(function()
			return flow.ended
		end, Pvp.Forfeit.MaxResolveDelay)
		t.ok(flow.ended, "résolu")
		t.ok(h.now - leftAt <= Pvp.Forfeit.MaxResolveDelay, "délai")
		t.eq(flow.result.kind, "Forfeit")
		t.eq(flow.result.winnerUserId, 1)
		local forfeit = h.events("Forfeit", 1)
		t.eq(#forfeit, 1, "annonce Forfeit au restant (match.opponent_left)")
		t.eq(forfeit[1].payload.winnerUserId, 1)
		t.eq(#h.events("Forfeit", 2), 0, "rien au partant")
		t.eq(flow.phase, "MvpCeremony", "RG-PVP-11 : la cérémonie a lieu")
		h.until_(function()
			return flow.phase == "EndScreen"
		end, Mvp.Ceremony.MaxDuration * 2)
		local results = h.events("Results", 1)[1].payload
		t.eq(results.result, "forfeit_win")
		t.eq(results.rewards.reason, "forfeit")
		t.eq(#h.events("Results", 2), 0, "rien n'est envoyé au partant")
		t.ok(results.rows[2].abandoned, "abandon compté")
		h.advance(Pvp.Flow.EndScreenDuration)
		t.eq(#h.commands("ReturnToHub")[1].userIds, 1)
	end)

	t.test("les deux joueurs partent : match abandonné, arène libérée, aucun retour ni résultat", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		flow:onLeave(1)
		flow:onLeave(2)
		h.step()
		t.eq(flow.result.kind, "Abandoned")
		t.eq(flow.phase, "Done")
		t.eq(#h.commands("Release"), 1)
		t.eq(#h.commands("ReturnToHub"), 0)
		t.eq(#h.events("Results"), 0)
	end)

	t.test("CA-PVP-004-2 : fin idempotente (KO et fin du chrono simultanés, départ après la fin)", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		winRoundByKO(flow, h, 2, 1)
		h.advance(Pvp.Arenas.Preparation)
		h.advance(duel.RoundDuration - DT)
		flow:onKO(2, 1, h.now)
		flow:onKO(2, 1, h.now)
		h.hp[2] = 0
		h.advance(DT)
		h.advance(duel.RoundEndAnnounce)
		flow:onLeave(2)
		flow:onKO(1, 2, h.now)
		h.advance(Mvp.Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration + DT)
		t.eq(#h.commands("Log"), 1, "une seule fin")
		t.eq(#h.events("MvpStart"), 1)
		t.eq(flow.byId[1].stats.ko, 2, "KO en double non compté")
		t.eq(flow.phase, "Done")
	end)

	t.test("FON-MVP-002 A2 : MVP déconnecté pendant la cérémonie -> écran de fin direct", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		winRoundByKO(flow, h, 2, 1)
		h.advance(Pvp.Arenas.Preparation)
		winRoundByKO(flow, h, 2, 1)
		t.eq(flow.phase, "MvpCeremony")
		flow:onLeave(1)
		h.step()
		t.eq(flow.phase, "EndScreen")
		t.eq(h.events("Results", 2)[1].payload.result, "defeat")
	end)

	t.test("CA-MVP-002-2 : « Passer » refusé avant SkipAfter, accepté après, pour ce joueur seul", function()
		local flow = newFlow(0)
		local h = harness(flow, 0)
		startFight(flow, h)
		winRoundByKO(flow, h, 2, 1)
		h.advance(Pvp.Arenas.Preparation)
		winRoundByKO(flow, h, 2, 1)
		local startAt = h.events("MvpStart")[1].payload.startAt
		local _, early = flow:skip(2, startAt + Mvp.Ceremony.SkipAfter - DT)
		t.ok(not early, "trop tôt")
		local commands, ok = flow:skip(2, startAt + Mvp.Ceremony.SkipAfter)
		t.ok(ok, "accepté")
		t.eq(#commands, 1)
		t.eq(commands[1].to[1], 2)
		t.eq(commands[1].payload.type, "Results")
		t.eq(flow.phase, "MvpCeremony", "les autres continuent")
		local _, twice = flow:skip(2, startAt + Mvp.Ceremony.SkipAfter + DT)
		t.ok(not twice, "une seule fois")
		h.until_(function()
			return flow.phase == "EndScreen"
		end, Mvp.Ceremony.MaxDuration * 2)
		t.eq(#h.events("Results", 2), 0, "pas de second envoi au joueur qui a passé")
		t.eq(#h.events("Results", 1), 1)
	end)
end
