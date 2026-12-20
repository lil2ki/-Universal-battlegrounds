--!strict
-- T-009 : règles pures du dash (TA-DSH-001-1/2, TA-DSH-004-1, CA-DSH-001 à 004 pour leur partie logique).
local Combat = require("../src/shared/Config/Combat")
local Dash = require("../src/shared/Config/Dash")
local DashRules = require("../src/shared/Combat/DashRules")
local Fighter = require("../src/shared/Combat/Fighter")
local Geometry = require("../src/shared/Combat/Geometry")

local V = Geometry.vec
local FORWARD = V(0, 0, -1)

local function dirAt(deg: number): any
	local r = math.rad(deg)
	return V(math.sin(r), 0, -math.cos(r))
end

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or 1e-6)
end

return function(t)
	t.test("TA-DSH-001-1 : θ = 49° offensif ; 51° latéral ; 129° latéral ; 131° défensif", function()
		for deg, expected in { [49] = "Offensive", [51] = "Lateral", [129] = "Lateral", [131] = "Defensive" } do
			local kind, theta = DashRules.classifyDash(dirAt(deg), FORWARD, FORWARD)
			t.eq(kind, expected, deg .. "°")
			t.ok(near(theta, deg, 1e-4), "θ " .. theta)
		end
	end)

	t.test("CA-DSH-001-1 : adversaire devant : avant = offensif, arrière = défensif, gauche = latéral", function()
		local toTarget = V(0, 0, -10)
		t.eq((DashRules.classifyDash(FORWARD, FORWARD, toTarget)), "Offensive")
		t.eq((DashRules.classifyDash(V(0, 0, 1), FORWARD, toTarget)), "Defensive")
		t.eq((DashRules.classifyDash(V(-1, 0, 0), FORWARD, toTarget)), "Lateral")
	end)

	t.test("CA-DSH-001-2 : sans adversaire à 40 studs, un dash sans entrée est offensif", function()
		local ref = DashRules.pickRefTarget(V(0, 0, 0), FORWARD, { { key = "far", position = V(0, 0, -50) } }, nil)
		t.eq(ref, nil)
		t.eq((DashRules.classifyDash(nil, FORWARD, nil)), "Offensive")
		t.eq((DashRules.classifyDash(V(0, 0, 0), FORWARD, nil)), "Offensive", "entrée nulle")
	end)

	t.test("cible de référence : verrouillée, sinon cône caméra, sinon la plus proche", function()
		local candidates = {
			{ key = "behind", position = V(0, 0, 5) },
			{ key = "front", position = V(0, 0, -20) },
		}
		t.eq(DashRules.pickRefTarget(V(0, 0, 0), FORWARD, candidates, nil).key, "front", "cône prioritaire")
		t.eq(DashRules.pickRefTarget(V(0, 0, 0), FORWARD, candidates, "behind").key, "behind", "verrouillée")
		t.eq(DashRules.pickRefTarget(V(0, 0, 0), V(0, 0, 1), { candidates[2] }, nil).key, "front", "hors cône")
	end)

	t.test("reclassification serveur : type annoncé gardé à moins de 10° de la frontière", function()
		t.eq(DashRules.serverResolve("Offensive", 58), "Offensive")
		t.eq(DashRules.serverResolve("Offensive", 61), "Lateral")
		t.eq(DashRules.serverResolve("Lateral", 42), "Lateral")
		t.eq(DashRules.serverResolve("Lateral", 39), "Offensive")
		t.eq(DashRules.serverResolve("Defensive", 121), "Defensive")
		t.eq(DashRules.serverResolve("Defensive", 100), "Lateral")
	end)

	t.test("TA-DSH-001-2 : verrou global de 0,4 s depuis la FIN du dash", function()
		local f = Fighter.new("F", 0)
		local plan = DashRules.plan("Offensive", nil, false)
		Fighter.startDash(f, 0, "Offensive", plan.duration, plan.invulnerability, false)
		Fighter.update(f, plan.duration + 0.01)
		t.eq(f.state, "Neutral")
		local ok, reason = DashRules.canDash(f, plan.duration + 0.3, "Lateral", false)
		t.eq(ok, false)
		t.eq(reason, "lock")
		t.ok((DashRules.canDash(f, plan.duration + 0.45, "Lateral", false)), "accepté à 0,45 s")
		t.eq((DashRules.canDash(f, plan.duration + 0.45, "Offensive", false)), false, "cooldown du type")
		t.eq(f.cooldowns[DashRules.cooldownKey("Offensive")], plan.duration + Dash.Offensive.Cooldown)
	end)

	t.test("CA-DSH-001-3 : deux appuis à 0,2 s d'intervalle ne produisent qu'un dash", function()
		local f = Fighter.new("F", 0)
		local plan = DashRules.plan("Lateral", nil, false)
		t.ok((DashRules.canDash(f, 0, "Lateral", false)))
		Fighter.startDash(f, 0, "Lateral", plan.duration, plan.invulnerability, false)
		Fighter.update(f, 0.2)
		t.eq((DashRules.canDash(f, 0.2, "Lateral", false)), false)
	end)

	t.test("TA-DSH-004-1 : dash latéral aérien = 16 × 0,8 = 12,8 studs ; multiplicateurs des combattants", function()
		t.ok(near(DashRules.plan("Lateral", nil, true).distance, 12.8))
		local rubber = { OffensiveDistanceMultiplier = 1.15 }
		t.ok(near(DashRules.plan("Offensive", rubber, false).distance, 27.6), "Rubber Brawler 27,6")
		local void = { LateralDurationMultiplier = 0.85, OffensiveTeleportFraction = 0.8 }
		t.ok(near(DashRules.plan("Lateral", void, false).duration, 0.2125), "Void Sorcerer 0,2125 s")
		t.eq(DashRules.plan("Offensive", void, false).teleportFraction, 0.8)
		local cheat = { OffensiveDistanceMultiplier = 3 }
		t.ok(DashRules.plan("Offensive", cheat, false).distance <= Dash.Offensive.Distance * 1.15 + 1e-9, "borné")
	end)

	t.test("CA-DSH-004-2 : un second dash aérien avant l'atterrissage est refusé", function()
		local f = Fighter.new("F", 0)
		Fighter.startDash(f, 0, "Lateral", 0.25, 0, true)
		Fighter.update(f, 1)
		local ok, reason = DashRules.canDash(f, 1, "Defensive", true)
		t.eq(ok, false)
		t.eq(reason, "air_used")
		Fighter.land(f)
		t.ok((DashRules.canDash(f, 1, "Defensive", true)), "après atterrissage")
	end)

	t.test(
		"CA-DSH-004-1 : une lourde qui tombe dans les 0,12 s d'invulnérabilité du latéral ne touche pas",
		function()
			local d = Fighter.new("D", 0)
			local plan = DashRules.plan("Lateral", nil, false)
			Fighter.startDash(d, 0, "Lateral", plan.duration, plan.invulnerability, false)
			local heavy = Fighter.hitSpecFor({ kind = "Heavy", step = 1 }, 1)
			t.eq(Fighter.receiveHit(nil, d, heavy, 0.1).reason, "invulnerable")
			local r = Fighter.receiveHit(nil, d, heavy, 0.15)
			t.eq(r.outcome, "hit", "après l'invulnérabilité")
			t.eq(d.dash, nil, "RG-DSH-04 : dash interrompu")
			t.ok(d.cooldowns[DashRules.cooldownKey("Lateral")] ~= nil, "cooldown démarré")
		end
	)

	t.test("dash défensif et offensif : aucune invulnérabilité (RG-DSH-06)", function()
		t.eq(DashRules.plan("Defensive", nil, false).invulnerability, 0)
		t.eq(DashRules.plan("Offensive", nil, false).invulnerability, 0)
	end)

	t.test("IC-08 : dash accepté pendant la récupération d'un M1 et l'annule", function()
		local f = Fighter.new("F", 0)
		Fighter.tryM1(f, 0, 1)
		Fighter.update(f, Combat.M1.Startup + Combat.M1.Active + 0.01)
		t.eq(f.state, "AttackRecovery")
		t.ok((DashRules.canDash(f, 0.21, "Defensive", false)))
		Fighter.startDash(f, 0.21, "Defensive", 0.3, 0, false)
		t.eq(f.state, "Dashing")
		t.eq(f.attack, nil)
	end)

	t.test("CA-DSH-002-1 : sur un mannequin à 15 studs, le dash offensif s'arrête à 3 ± 1 studs", function()
		local dir, travel = DashRules.offensiveTravel(V(0, 0, 0), FORWARD, 24, V(0, 0, -15))
		t.ok(near(travel, 12), "parcours " .. travel)
		t.ok(near(dir.Z, -1), "direction")
		local _, far = DashRules.offensiveTravel(V(0, 0, 0), FORWARD, 24, V(0, 0, -100))
		t.eq(far, 24, "distance maximale")
	end)

	t.test("aimantation : correction d'au plus 15°", function()
		local homed = DashRules.homingDirection(FORWARD, dirAt(40))
		local angle = Geometry.flatAngleDeg(FORWARD, homed)
		t.ok(near(angle :: number, Dash.Offensive.MaxHomingDeg, 1e-4), "15°")
		t.ok(Geometry.dot(homed, dirAt(40)) > Geometry.dot(FORWARD, dirAt(40)), "vers la cible")
		local small = DashRules.homingDirection(FORWARD, dirAt(10))
		t.ok(near(Geometry.flatAngleDeg(small, dirAt(10)) :: number, 0, 1e-4), "petit écart rattrapé")
	end)

	t.test("CA-DSH-002-2 : frappe d'élan : démarrage de 0 s, coup 1, dans la fenêtre de 0,3 s", function()
		local f = Fighter.new("F", 0)
		Fighter.startDash(f, 0, "Offensive", 0.35, 0, false)
		Fighter.update(f, 0.4)
		t.ok((Fighter.tryM1(f, 0.5, 1, true)), "accepté")
		t.eq(f.attack.step, 1)
		t.eq(f.attack.phase, "Active", "actif tout de suite")
		t.ok(near(f.attack.activeAt, 0.5), "M1 raccourci de 0,10 s")
		local g = Fighter.new("G", 0)
		Fighter.startDash(g, 0, "Offensive", 0.35, 0, false)
		Fighter.update(g, 0.4)
		Fighter.tryM1(g, 0.35 + Dash.Offensive.MomentumStrikeWindow + 0.05, 1, true)
		t.eq(g.attack.phase, "Startup", "hors fenêtre : M1 normal")
	end)

	t.test("contrôle de fin de dash : tolérance de 1,2 × la distance prévue", function()
		t.ok(near(DashRules.maxDisplacement(20), 24))
	end)
end
