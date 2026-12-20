--!strict
-- T-009 : géométrie pure (garde de face, hitbox, annonce de coup) et attribution des KO.
local Combat = require("../src/shared/Config/Combat")
local Credit = require("../src/shared/Combat/Credit")
local Geometry = require("../src/shared/Combat/Geometry")
local Signal = require("../src/shared/Combat/Signal")

local V = Geometry.vec
local ORIGIN = V(0, 0, 0)
local FORWARD = V(0, 0, -1)

return function(t)
	t.test("garde de face : demi-cercle avant ≤ 90°, source à moins de 1 stud = de face", function()
		t.ok(Geometry.isFront(ORIGIN, FORWARD, V(0, 0, -5)), "devant")
		t.ok(Geometry.isFront(ORIGIN, FORWARD, V(5, 0, -0.01)), "à 89,9°")
		t.eq(Geometry.isFront(ORIGIN, FORWARD, V(5, 0, 0.5)), false, "côté arrière")
		t.eq(Geometry.isFront(ORIGIN, FORWARD, V(0, 0, 5)), false, "dos")
		t.ok(Geometry.isFront(ORIGIN, FORWARD, V(0, 0, 0.5)), "source au centre")
	end)

	t.test("TA-CBT-001-4 : 4 mannequins dans la hitbox M1 : exactement 3 touchés (les plus proches)", function()
		local box = Combat.M1.Hitbox
		local margin = Combat.Hitbox.HurtboxMargin
		local positions = { V(0, 0, -2), V(1, 0, -3), V(-1, 0, -4), V(0.5, 0, -4.5), V(0, 0, -9) }
		local candidates = {}
		for index, position in positions do
			if Geometry.boxContains(ORIGIN, FORWARD, box, position, margin) then
				table.insert(candidates, { key = index, position = position })
			end
		end
		t.eq(#candidates, 4, "4 dans la boîte, le 5e hors portée")
		local chosen = Geometry.selectTargets(ORIGIN, candidates, {}, 0, Combat.M1.MaxTargets)
		t.eq(#chosen, 3)
		t.eq(chosen[1].key, 1)
		t.eq(#Geometry.selectTargets(ORIGIN, candidates, { [1] = true }, 3, Combat.M1.MaxTargets), 0, "plafond")
	end)

	t.test("boîte : rien derrière l'attaquant ; orientation suivie", function()
		local box = Combat.M1.Hitbox
		t.eq(Geometry.boxContains(ORIGIN, FORWARD, box, V(0, 0, 2), 0), false)
		t.ok(Geometry.boxContains(ORIGIN, V(1, 0, 0), box, V(3, 0, 0), 0), "tourné vers +X")
	end)

	t.test(
		"CA-CBT-006-2 : annonce de coup à 15 studs pour un M1 de portée 5 refusée ; à 6 studs acceptée",
		function()
			local ok, reason = Geometry.checkClaim({
				attackerPos = ORIGIN,
				attackerLook = FORWARD,
				targetPos = V(0, 0, -15),
				range = 5,
			})
			t.eq(ok, false)
			t.eq(reason, "range")
			local okNear = Geometry.checkClaim({
				attackerPos = ORIGIN,
				attackerLook = FORWARD,
				targetPos = V(0, 0, -6),
				range = 5,
			})
			t.ok(okNear, "à 6 studs : acceptée")
			local okBack, why =
				Geometry.checkClaim({ attackerPos = ORIGIN, attackerLook = FORWARD, targetPos = V(0, 0, 3), range = 5 })
			t.eq(okBack, false)
			t.eq(why, "angle")
			local okUp, whyUp = Geometry.checkClaim({
				attackerPos = ORIGIN,
				attackerLook = FORWARD,
				targetPos = V(0, 20, -3),
				range = 5,
			})
			t.eq(okUp, false)
			t.eq(whyUp, "vertical")
		end
	)

	t.test("vecteur nul : jamais de NaN (AG-10 S-01)", function()
		t.eq(Geometry.unit(V(0, 0, 0)), nil)
		t.eq(Geometry.flatAngleDeg(V(0, 1, 0), FORWARD), nil)
	end)

	t.test("CA-CBT-007-2 : KO sans coup depuis 10 s : crédité à personne ; sinon au dernier attaquant", function()
		local history = {}
		Credit.record(history, "A", 20, 0)
		local killer = Credit.resolve(history, 10.5)
		t.eq(killer, nil)
		Credit.record(history, "B", 5, 11)
		Credit.record(history, "A", 16, 12)
		Credit.record(history, "C", 3, 13)
		local k, assists = Credit.resolve(history, 14)
		t.eq(k, "C", "dernier dans la fenêtre")
		t.eq(#assists, 1, "assistance si ≥ 15 dégâts")
		t.eq(assists[1], "A")
	end)

	t.test("Signal : abonnés appelés, erreurs isolées, désabonnement", function()
		local logged = {}
		local s = Signal.new("test", function(m)
			table.insert(logged, m)
		end)
		local calls = 0
		s:Connect(function()
			error("boom")
		end)
		local c = s:Connect(function(x)
			calls += x
		end)
		s:Fire(2)
		t.eq(calls, 2)
		t.eq(#logged, 1)
		c:Disconnect()
		s:Fire(2)
		t.eq(calls, 2)
	end)
end
