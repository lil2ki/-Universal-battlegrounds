--!strict
-- T-011 critères 2 et 3 : allocation d'arène atomique, plus d'arène libre, file AttenteArene (FON-PVP-003).
local ArenaPool = require("../src/shared/Match/ArenaPool")
local Matchmaker = require("../src/shared/Match/Matchmaker")
local Pvp = require("../src/shared/Config/Pvp")

local POLL = Pvp.Discs.PollInterval
local COMPATIBLE = Pvp.Modes.Duel.CompatibleArenas

local function fill(mm: any, discId: string, a: number, b: number)
	local t = 0
	while t <= Pvp.Discs.EnterDelay + 1e-9 do
		mm:observe(a, discId, t, true)
		mm:observe(b, discId, t, true)
		t += POLL
	end
end

local function launches(events: { any }): { any }
	local out = {}
	for _, e in events do
		if e.type == "Launch" then
			table.insert(out, e)
		end
	end
	return out
end

local function three()
	return Matchmaker.new({
		{ id = "Duel1", mode = "Duel" },
		{ id = "Duel2", mode = "Duel" },
		{ id = "Duel3", mode = "Duel" },
	}, Pvp)
end

return function(t)
	t.test("réserve dans l'ordre de compatibilité, jamais deux fois la même arène", function()
		local pool = ArenaPool.new({ "A1", "A2", "A3", "A4" })
		t.eq(pool:reserve(COMPATIBLE, "m1"), COMPATIBLE[1])
		t.eq(pool:reserve(COMPATIBLE, "m2"), COMPATIBLE[2])
		t.eq(pool:reserve(COMPATIBLE, "m3"), COMPATIBLE[3])
		t.eq(pool:reserve(COMPATIBLE, "m4"), nil, "plus d'arène compatible libre")
		t.ok(pool:isFree("A3"), "A3 n'est pas compatible 1v1")
		t.ok(pool:release(COMPATIBLE[2]))
		t.ok(not pool:release(COMPATIBLE[2]), "libération idempotente")
		t.eq(pool:reserve(COMPATIBLE, "m5"), COMPATIBLE[2])
		t.eq(pool:ownerOf(COMPATIBLE[2]), "m5")
	end)

	t.test("CA-PVP-003-1 : 3 disques lancés ensemble, 2 arènes libres -> le 3e passe en ArenaWait", function()
		local mm = three()
		mm:pool():reserve({ COMPATIBLE[1] }, "occupé") -- une des 3 arènes compatibles est déjà prise
		fill(mm, "Duel1", 1, 2)
		fill(mm, "Duel2", 3, 4)
		fill(mm, "Duel3", 5, 6)
		local endsAt = mm:view("Duel1").countdownEnd
		t.eq(mm:view("Duel3").countdownEnd, endsAt, "décomptes simultanés")
		local events = mm:step(endsAt)
		local list = launches(events)
		t.eq(#list, 2)
		t.ok(list[1].arenaId ~= list[2].arenaId, "arènes distinctes")
		t.ok(list[1].matchId ~= list[2].matchId, "matchId distincts")
		t.eq(mm:view("Duel3").state, "ArenaWait")
		t.eq(mm:view("Duel3").queuePos, 1)
		local wait = nil
		for _, e in events do
			if e.type == "ArenaWait" then
				wait = e
			end
		end
		t.ok(wait ~= nil and wait.position == 1 and #wait.userIds == 2, "annonce position 1")
		t.eq(#launches(mm:step(endsAt + POLL)), 0, "toujours aucune arène")
		-- libération : le disque en attente part au pas suivant
		t.ok(mm:releaseArena(list[1].arenaId))
		local again = launches(mm:step(endsAt + POLL * 2))
		t.eq(#again, 1)
		t.eq(again[1].discId, "Duel3")
		t.eq(again[1].arenaId, list[1].arenaId)
	end)

	t.test("ArenaWait : priorité à l'ordre d'arrivée dans l'état", function()
		local mm = three()
		for _, id in COMPATIBLE do
			mm:pool():reserve({ id }, "occupé")
		end
		fill(mm, "Duel2", 3, 4)
		local first = mm:view("Duel2").countdownEnd
		mm:step(first)
		t.eq(mm:view("Duel2").queuePos, 1)
		-- Duel1 arrive plus tard en attente
		local t0 = first
		while t0 <= first + Pvp.Discs.EnterDelay + 1e-9 do
			mm:observe(1, "Duel1", t0, true)
			mm:observe(2, "Duel1", t0, true)
			t0 += POLL
		end
		mm:step(mm:view("Duel1").countdownEnd)
		t.eq(mm:view("Duel1").queuePos, 2)
		mm:releaseArena(COMPATIBLE[2])
		local list = launches(mm:step(first + Pvp.Modes.Duel.Countdown * 2))
		t.eq(#list, 1)
		t.eq(list[1].discId, "Duel2", "premier arrivé, premier servi")
		t.eq(mm:view("Duel1").queuePos, 1)
	end)

	t.test("quitter le disque pendant ArenaWait : retour en Waiting et sortie de la file d'arène", function()
		local mm = three()
		for _, id in COMPATIBLE do
			mm:pool():reserve({ id }, "occupé")
		end
		fill(mm, "Duel1", 1, 2)
		local endsAt = mm:view("Duel1").countdownEnd
		mm:step(endsAt)
		t.eq(mm:view("Duel1").state, "ArenaWait")
		mm:removePlayer(2, endsAt + POLL)
		t.eq(mm:view("Duel1").state, "Waiting")
		t.eq(mm:view("Duel1").queuePos, nil)
		mm:releaseArena(COMPATIBLE[1])
		t.eq(#launches(mm:step(endsAt + POLL * 2)), 0, "plus rien à lancer")
	end)
end
