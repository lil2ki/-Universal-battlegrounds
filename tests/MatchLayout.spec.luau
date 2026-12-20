--!strict
-- T-011 : géométrie de la carte grise issue de la configuration (FON-HUB-001, -002, -004 ; CA-HUB-004-1).
local Layout = require("../src/shared/Match/Layout")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")

local HALF = Pvp.World.HalfFactor
local MIN_ARENA_DISTANCE = 1000 -- CA-HUB-004-1

return function(t)
	t.test("hub : points d'apparition et disques en nombre configuré, dans les limites du hub", function()
		local hub = Pvp.World.Hub
		t.eq(#Layout.hubSpawns(Pvp), hub.Spawns.Count)
		local discs = Layout.discs(Pvp)
		t.eq(#discs, #hub.Discs)
		local duels = 0
		for _, disc in discs do
			t.ok(math.abs(disc.center.X) + disc.radius <= hub.Size * HALF, disc.id)
			t.ok(math.abs(disc.center.Z) + disc.radius <= hub.Size * HALF, disc.id)
			t.eq(disc.height, Pvp.Discs.Height)
			if disc.mode == "Duel" then
				duels += 1
				t.eq(disc.radius, Pvp.Discs.Radius.Duel)
			end
		end
		t.eq(duels, 3, "FON-HUB-001 : 3 disques 1v1")
	end)

	t.test("disques sans chevauchement entre eux ni avec la place centrale", function()
		local discs = Layout.discs(Pvp)
		for i, a in discs do
			t.ok(Layout.distance2D(a.center, { X = 0, Y = 0, Z = 0 }) - a.radius > Pvp.World.Hub.PlazaRadius, a.id)
			for j = i + 1, #discs do
				local b = discs[j]
				t.ok(Layout.distance2D(a.center, b.center) > a.radius + b.radius, a.id .. "/" .. b.id)
			end
		end
	end)

	t.test("Training : mannequins configurés, tous dans la zone, zone dans le hub et hors des disques", function()
		local training = Layout.training(Pvp)
		t.eq(#training.dummies, #Pvp.World.Hub.Training.Dummies)
		for _, dummy in training.dummies do
			t.ok(Layout.inRect(dummy.position, training.center, training.size, HALF), dummy.kind)
		end
		for _, disc in Layout.discs(Pvp) do
			t.ok(not Layout.inRect(disc.center, training.center, training.size, HALF), disc.id)
		end
		t.ok(math.abs(training.center.X) + training.size.X * HALF <= Pvp.World.Hub.Size * HALF, "zone dans le hub (X)")
	end)

	t.test("CA-HUB-004-1 : arènes à >= 1000 studs du hub et entre elles", function()
		local arenas = Layout.arenas(Pvp)
		t.eq(#arenas, #Pvp.Arenas.List)
		for i, a in arenas do
			t.ok(Layout.distance2D(a.center, { X = 0, Y = 0, Z = 0 }) >= MIN_ARENA_DISTANCE, a.id)
			for j = i + 1, #arenas do
				t.ok(Layout.distance2D(a.center, arenas[j].center) >= MIN_ARENA_DISTANCE, a.id .. "/" .. arenas[j].id)
			end
		end
		for _, id in Pvp.Modes.Duel.CompatibleArenas do
			t.ok(Layout.arenaById(Pvp, id) ~= nil, "arène compatible connue " .. id)
		end
	end)

	t.test("apparitions d'équipe : de part et d'autre du centre, dans l'arène, tournées vers le centre", function()
		local arena = Layout.arenaById(Pvp, "A1") :: any
		local p1, look1 = Layout.teamSpawn(Pvp, arena, 1, 1)
		local p2 = Layout.teamSpawn(Pvp, arena, 2, 1)
		t.ok(p1.X < arena.center.X and p2.X > arena.center.X, "côtés opposés")
		t.eq(look1.X, arena.center.X)
		for _, p in { p1, p2 } do
			t.ok(math.abs(p.X - arena.center.X) < arena.size * HALF, "dans l'arène")
			t.eq(p.Y, Pvp.Flow.SpawnHeight)
		end
	end)

	t.test("cérémonie : MVP sur le podium, l'autre joueur à OthersArcRadius face à lui", function()
		local arena = Layout.arenaById(Pvp, "A2") :: any
		local mvp, others = Layout.ceremonySpots(Pvp, Mvp, arena, 1)
		local podium = Layout.podium(Pvp, arena)
		t.eq(mvp.position.X, podium.X)
		t.eq(mvp.position.Z, podium.Z)
		t.eq(#others, 1)
		local d = Layout.distance2D(mvp.position, others[1].position)
		t.ok(math.abs(d - Mvp.Ceremony.OthersArcRadius) < 1e-6, "distance " .. d)
		t.eq(others[1].look, mvp.position)
		t.ok(math.abs(podium.X - arena.center.X) < arena.size * HALF, "podium dans l'arène")
	end)

	t.test("détection : cylindre du disque (rayon, hauteur) et rectangle Training", function()
		local c = { X = 10, Y = 0, Z = 0 }
		t.ok(Layout.inCylinder({ X = 10, Y = 3, Z = 5 }, c, 6, 8))
		t.ok(not Layout.inCylinder({ X = 10, Y = 3, Z = 7 }, c, 6, 8), "hors rayon")
		t.ok(not Layout.inCylinder({ X = 10, Y = 9, Z = 0 }, c, 6, 8), "trop haut")
		t.ok(not Layout.inCylinder({ X = 10, Y = -1, Z = 0 }, c, 6, 8), "sous le disque")
	end)
end
