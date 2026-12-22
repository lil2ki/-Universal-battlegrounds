--!strict
-- T-011, revue AG-10 S-03 et S-05 (décision AG-00 du 20/12/2026) :
--   * S-03 : volume de l'arène (Layout.inArena, marge Pvp.Arenas.BoundsMargin) et décision du relevé
--     (Survey.bounds) : membre hors limites replacé et signalé ; intrus sans match renvoyé au hub ;
--   * S-05 : un partant est détaché de son match ; seul un membre présent compte (Survey.memberFlow).
local Layout = require("../src/shared/Match/Layout")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")
local Registry = require("../src/shared/Match/Registry")
local Survey = require("../src/shared/Match/Survey")

local A = Pvp.Arenas
local HALF = Pvp.World.HalfFactor
local DT = Pvp.Discs.PollInterval * HALF * HALF
local ARENAS = Layout.arenas(Pvp)
local A1 = Layout.arenaById(Pvp, "A1") :: any

local function at(dx: number, dy: number, dz: number): any
	return { X = A1.center.X + dx, Y = A1.center.Y + dy, Z = A1.center.Z + dz }
end

local function inside(p: any): boolean
	local ok = Layout.inArena(Pvp, A1, p)
	return ok
end

local function member(position: any, alive: boolean?): string?
	return Survey.bounds(Pvp, ARENAS, {
		member = true,
		arena = A1,
		alive = if alive == nil then true else alive,
		position = position,
	})
end

local function outsider(position: any, alive: boolean?): string?
	return Survey.bounds(Pvp, ARENAS, {
		member = false,
		arena = nil,
		alive = if alive == nil then true else alive,
		position = position,
	})
end

local function rules()
	return {
		duel = Pvp.Modes.Duel,
		arenas = A,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = Pvp.Flow,
		mvp = Mvp,
	}
end

local function newFlow(matchId: string, arenaId: string, a: number, b: number): any
	return MatchFlow.new({
		matchId = matchId,
		mode = "Duel",
		arenaId = arenaId,
		players = { { userId = a, name = tostring(a) }, { userId = b, name = tostring(b) } },
	}, rules(), 0)
end

return function(t)
	local edge = A1.size * HALF + A.BoundsMargin

	t.test("S-03 : Layout.inArena : carré du sol + marge, du rattrapage au plafond + marge", function()
		t.ok(inside(at(0, Pvp.Flow.SpawnHeight, 0)), "centre")
		t.ok(inside(at(edge, 0, -edge)), "coin, marge comprise")
		t.ok(not inside(at(edge + DT, 0, 0)), "au-delà de la marge (X)")
		t.ok(not inside(at(0, 0, -edge - DT)), "au-delà de la marge (Z)")
		t.ok(inside(at(0, A.CeilingHeight + A.BoundsMargin, 0)), "sous le plafond + marge")
		t.ok(not inside(at(0, A.CeilingHeight + A.BoundsMargin + DT, 0)), "au-dessus")
		local isIn, below = Layout.inArena(Pvp, A1, at(0, -A.CatchDepth - DT, 0))
		t.ok(not isIn and below, "sous le niveau de rattrapage, dans le carré : chute")
		local isIn2, below2 = Layout.inArena(Pvp, A1, at(edge * 2, -A.CatchDepth - DT, 0))
		t.ok(not isIn2 and not below2, "sous le sol mais hors du carré : pas une simple chute")
		local found = Layout.arenaAt(Pvp, ARENAS, at(0, 0, 0))
		t.eq(found and found.id, "A1")
		t.eq(Layout.arenaAt(Pvp, ARENAS, { X = 0, Y = Pvp.Flow.SpawnHeight, Z = 0 }), nil, "hub : aucune arène")
	end)

	t.test("S-03 : membre hors limites (exploit de la revue) : replacé dans l'arène et signalé", function()
		t.eq(member(at(0, Pvp.Flow.SpawnHeight, 0)), nil, "dans l'arène : rien")
		t.eq(member(at(edge - DT, 0, 0)), nil, "dans la marge : rien")
		t.eq(member(at(A1.size * 4, Pvp.Flow.SpawnHeight, 0)), "ReturnToArena", "loin de l'arène")
		t.eq(member({ X = 0, Y = Pvp.Flow.SpawnHeight, Z = 0 }), "ReturnToArena", "téléporté dans le hub")
		t.eq(member(at(edge + DT, 0, 0)), "ReturnToArena", "juste au-delà de la marge")
		t.eq(member(at(0, A.CeilingHeight + A.BoundsMargin + DT, 0)), "ReturnToArena", "au-dessus du plafond")
		t.eq(member(at(0, -A.CatchDepth - DT, 0)), "CatchArena", "chute sous le sol : rattrapé sans suspicion")
	end)

	t.test("S-03 : points de placement du match tous dans le volume (aucun faux signalement)", function()
		for _, arena in ARENAS do
			for team = 1, 2 do
				for slot = 1, A.SpawnsPerTeam do
					local p = Layout.teamSpawn(Pvp, arena, team, slot)
					t.ok((Layout.inArena(Pvp, arena, p)), arena.id .. " équipe " .. team .. " point " .. slot)
				end
			end
			local mvpSpot, others = Layout.ceremonySpots(Pvp, Mvp, arena, A.SpawnsPerTeam * 2 - 1)
			t.ok((Layout.inArena(Pvp, arena, mvpSpot.position)), arena.id .. " podium")
			for i, spot in others do
				t.ok((Layout.inArena(Pvp, arena, spot.position)), arena.id .. " cérémonie " .. i)
			end
		end
	end)

	t.test(
		"S-03 : un membre qui n'est pas vivant (mort, réapparition en cours) n'est ni replacé ni signalé",
		function()
			t.eq(member({ X = 0, Y = Pvp.Flow.SpawnHeight, Z = 0 }, false), nil)
			t.eq(member(at(0, -A.CatchDepth - DT, 0), false), nil)
		end
	)

	t.test("S-03 : intrus sans match dans une arène : renvoyé au hub ; hub : rattrapage sous la carte", function()
		for _, arena in ARENAS do
			local p = { X = arena.center.X, Y = Pvp.Flow.SpawnHeight, Z = arena.center.Z }
			t.eq(outsider(p), "Evict", "intrus en " .. arena.id)
		end
		t.eq(outsider({ X = 0, Y = Pvp.Flow.SpawnHeight, Z = 0 }), nil, "place du hub")
		t.eq(outsider({ X = 0, Y = -Pvp.World.Hub.CatchDepth - DT, Z = 0 }), "CatchHub", "sous le hub")
		t.eq(outsider({ X = A1.center.X, Y = 0, Z = A1.center.Z }, false), nil, "corps sans vie : rien")
	end)

	t.test("S-05 : un partant détaché n'est plus rattaché ; seul un membre présent compte", function()
		local registry = Registry.new()
		local flow = newFlow("m1", "A1", 1, 2)
		registry:add(flow)
		t.eq(Survey.memberFlow(registry, 2), flow, "membre présent")
		registry:routeLeave(2)
		t.eq(Survey.memberFlow(registry, 2), nil, "parti (sans détachement) : ignoré")
		registry:detach(2) -- MatchService.onPlayerRemoving, après routeLeave
		t.eq(registry:matchOf(2), nil, "détaché")
		t.eq(Survey.memberFlow(registry, 1), flow, "l'autre reste membre")
		-- Revenu sur le serveur pendant la fin de l'ancien match : hors match, il peut rejoindre un nouveau match.
		local eligible = Survey.status({
			inMatch = Survey.memberFlow(registry, 2) ~= nil,
			hasCharacter = true,
			health = 100,
			state = "Neutral",
			combatReady = true,
			respawning = false,
		})
		t.ok(eligible, "revenu, hors match : éligible")
		local fresh = newFlow("m2", "A2", 2, 3)
		registry:add(fresh)
		t.eq(Survey.memberFlow(registry, 2), fresh)
	end)

	t.test("S-05 : retour avant la fin de l'ancien match : seul le restant est renvoyé, rien au partant", function()
		local registry = Registry.new()
		local flow = newFlow("m1", "A1", 1, 2)
		registry:add(flow)
		flow:markReady(1)
		flow:markReady(2)
		local probe = {
			hp = function(): number
				return HALF
			end,
		}
		local now = 0
		registry:stepAll(now, probe)
		now = A.Preparation
		registry:stepAll(now, probe)
		registry:routeLeave(2)
		registry:detach(2)
		local back, toLeaver = {}, 0
		local stop = now + Pvp.Forfeit.MaxResolveDelay + Mvp.Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration + DT
		while now < stop and registry:count() > 0 do
			now += DT
			t.eq(registry:matchOf(2), nil, "jamais rattaché pendant la fin du match")
			for _, r in registry:stepAll(now, probe) do
				for _, c in r.commands do
					if c.kind == "ReturnToHub" then
						back = c.userIds
					elseif c.kind == "Event" and table.find(c.to, 2) then
						toLeaver += 1
					end
				end
			end
		end
		t.eq(registry:count(), 0, "match terminé")
		t.eq(#back, 1)
		t.eq(back[1], 1)
		t.eq(toLeaver, 0)
	end)
end
