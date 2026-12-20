--!strict
-- T-009 : formules pures des dégâts, de l'atténuation et de l'Éveil (TA-CBT-007-1, TA-CBT-008-1, CA-CBT-008-2,
-- CA-CBT-010-1). Valeurs attendues = celles de alpha-gameplay.md avec la configuration Alpha.
local Combat = require("../src/shared/Config/Combat")
local Damage = require("../src/shared/Combat/Damage")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return function(t)
	t.test("TA-CBT-007-1 : formule des dégâts finaux (bloqué, ragdoll, atténuation, arrondi 0,1)", function()
		t.eq(Damage.final({ base = 3, hitIndex = 1, blockedFront = true }), 0.6, "(3, bloqué)")
		t.eq(Damage.final({ base = 5, hitIndex = 1, targetRagdoll = true }), 2.5, "(5, ragdoll)")
		t.eq(Damage.final({ base = 1.25, hitIndex = 9 }), 0.9, "(1,25, coup 9)")
		t.eq(Damage.final({ base = 9, hitIndex = 8, blockedFront = true }), 1.4, "(9, bloqué, coup 8)")
		t.eq(Damage.final({ base = 3, hitIndex = 1, multiplier = 1.5 }), 4.5, "Backstab x1,5")
	end)

	t.test("TA-CBT-008-1 : attenuation(6) = 1, (7) = 0,9, (11) = 0,5, (20) = 0,5", function()
		t.eq(Damage.attenuation(6), 1)
		t.eq(Damage.attenuation(7), 0.9)
		t.eq(Damage.attenuation(11), 0.5)
		t.eq(Damage.attenuation(20), 0.5)
	end)

	t.test("CA-CBT-008-2 : coups 7 à 12 multipliés par 0,9 ; 0,8 ; 0,7 ; 0,6 ; 0,5 ; 0,5", function()
		local expected = { 0.9, 0.8, 0.7, 0.6, 0.5, 0.5 }
		for index = 1, 6 do
			t.eq(Damage.attenuation(index), 1, "coup " .. index)
		end
		for offset, value in expected do
			t.ok(near(Damage.attenuation(6 + offset), value), "coup " .. (6 + offset))
		end
	end)

	t.test("CA-CBT-010-1 : 40 dégâts infligés + 40 subis remplissent la jauge (60 + 40 = 100), bornée", function()
		local gauge = 0
		gauge = Damage.addAwakening(gauge, Damage.awakeningDealt(40, false, false))
		t.ok(near(gauge, 60), "infligés")
		gauge = Damage.addAwakening(gauge, Damage.awakeningTaken(40))
		t.eq(gauge, Combat.Awakening.Max)
		gauge = Damage.addAwakening(gauge, Damage.awakeningTaken(10))
		t.eq(gauge, Combat.Awakening.Max, "borne")
	end)

	t.test("Éveil : gain nul contre un mannequin et pour les dégâts d'ultime du lanceur", function()
		t.eq(Damage.awakeningDealt(10, true, false), 0, "mannequin")
		t.eq(Damage.awakeningDealt(30, false, true), 0, "ultime")
		t.eq(Damage.awakeningTaken(30), 30, "la victime gagne normalement")
	end)

	t.test("arrondi exact au pas de 0,1", function()
		t.eq(Damage.round(0.875), 0.9)
		t.eq(Damage.round(1.44), 1.4)
		t.eq(Damage.round(3 * 0.2), 0.6)
		t.eq(Damage.round(100 - 0.6), 99.4)
	end)
end
