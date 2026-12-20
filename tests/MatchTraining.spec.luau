--!strict
-- T-011 : contexte du joueur (UB_Context), compteur de dégâts des mannequins et mannequin Mobile (FON-HUB-002),
-- accès au premier disque depuis chaque apparition (CA-HUB-001-1).
local Combat = require("../src/shared/Config/Combat")
local Layout = require("../src/shared/Match/Layout")
local Pvp = require("../src/shared/Config/Pvp")
local Training = require("../src/shared/Match/Training")

local C = Pvp.Tech.Contexts
local RESET = Pvp.World.Hub.Training.DummyResetAfter

return function(t)
	t.test("contexte : Match > Queue > Training > Hub", function()
		t.eq(Training.context(true, true, true, C), "Match")
		t.eq(Training.context(false, true, true, C), "Queue")
		t.eq(Training.context(false, false, true, C), "Training")
		t.eq(Training.context(false, false, false, C), "Hub")
	end)

	t.test("FON-HUB-002 : dégâts cumulés par mannequin, remis à 0 après DummyResetAfter sans coup", function()
		local meter = Training.newMeter(RESET)
		local a, b = {}, {}
		t.eq(meter:hit(a, 3, 0), 3)
		t.eq(meter:hit(a, 5, 1), 8)
		t.eq(meter:hit(b, 2, 1), 2, "mannequins indépendants")
		t.eq(#meter:step(1 + RESET - 0.1), 0, "pas encore")
		t.eq(meter:hit(a, 1, 1 + RESET - 0.1), 9, "un coup relance le délai")
		local reset = meter:step(1 + RESET)
		t.eq(#reset, 1)
		t.eq(reset[1], b)
		t.eq(meter:total(b), 0)
		t.eq(meter:total(a), 9)
		t.eq(#meter:step(1 + RESET + RESET), 1)
		t.eq(meter:total(a), 0)
	end)

	t.test("compteur : montants nuls, négatifs ou NaN ignorés", function()
		local meter = Training.newMeter(RESET)
		local a = {}
		t.eq(meter:hit(a, 0, 0), 0)
		t.eq(meter:hit(a, -4, 0), 0)
		t.eq(meter:hit(a, 0 / 0, 0), 0)
		t.eq(#meter:step(RESET * 10), 0, "aucun coup enregistré")
	end)

	t.test("mannequin Mobile : pas latéraux alternés toutes les MobileInterval", function()
		local cfg = Pvp.World.Hub.Training
		local mobile = Training.newMobile(cfg.MobileStep, cfg.MobileInterval)
		t.eq(mobile:step(0), nil, "armement")
		t.eq(mobile:step(cfg.MobileInterval * 0.5), nil)
		t.eq(mobile:step(cfg.MobileInterval), cfg.MobileStep)
		t.eq(mobile:step(cfg.MobileInterval * 2), -cfg.MobileStep)
		t.eq(mobile:step(cfg.MobileInterval * 3), cfg.MobileStep)
	end)

	t.test(
		"CA-HUB-001-1 : premier disque atteignable en <= ReachMaxSeconds de marche depuis chaque apparition",
		function()
			local discs = Layout.discs(Pvp)
			for i, spawn in Layout.hubSpawns(Pvp) do
				local best = math.huge
				for _, disc in discs do
					best = math.min(best, Layout.distance2D(spawn, disc.center) - disc.radius)
				end
				local seconds = best / Combat.Movement.WalkSpeed
				t.ok(seconds <= Pvp.World.Hub.ReachMaxSeconds, "apparition " .. i .. " : " .. seconds .. " s")
			end
		end
	)

	t.test("Training : contexte déterminé par la zone configurée", function()
		local zone = Layout.training(Pvp)
		local half = Pvp.World.HalfFactor
		t.ok(Layout.inRect(zone.center, zone.center, zone.size, half))
		for _, spawn in Layout.hubSpawns(Pvp) do
			t.ok(not Layout.inRect(spawn, zone.center, zone.size, half), "apparition hors Training")
		end
	end)
end
