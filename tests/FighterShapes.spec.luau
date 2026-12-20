--!strict
-- T-010 : géométrie pure des capacités (cône, sphère, cylindre, ligne balayée, rotation bornée, arc, dos).
local Fighters = require("../src/shared/Config/Fighters")
local Shapes = require("../src/shared/Fighters/Shapes")

local function V(x: number, y: number, z: number): any
	return { X = x, Y = y, Z = z }
end

local FORWARD = V(0, 0, -1)
local O = V(0, 3, 0)

local function at(distance: number, deg: number): any
	local r = math.rad(deg)
	return V(math.sin(r) * distance, 3, -math.cos(r) * distance)
end

return function(t: any)
	t.test("cône du Poing Colosse (18 studs, 70°) : 17 studs à 30° dedans ; 19 studs ou 40° dehors", function()
		t.ok(Shapes.inCone(O, FORWARD, 18, 70, at(17, 30)), "17 / 30°")
		t.ok(not Shapes.inCone(O, FORWARD, 18, 70, at(19, 0)), "19 studs")
		t.ok(not Shapes.inCone(O, FORWARD, 18, 70, at(10, 40)), "40°")
	end)

	t.test("ligne balayée : portée mesurée au centre de la cible, demi-largeur latérale", function()
		t.ok((Shapes.lineHit(O, FORWARD, 30, 1, V(0, 3, -29))), "29 studs")
		t.ok(not (Shapes.lineHit(O, FORWARD, 30, 1, V(0, 3, -31))), "31 studs")
		t.ok(not (Shapes.lineHit(O, FORWARD, 30, 1, V(1.5, 3, -10))), "écart latéral 1,5")
		t.ok(not (Shapes.lineHit(O, FORWARD, 30, 1, V(0, 3, 5))), "derrière")
		local ok, along = Shapes.lineHit(O, FORWARD, 30, 1, V(0.5, 3, -12))
		t.ok(ok and math.abs(along - 12) < 1e-9, "position le long de la ligne")
	end)

	t.test("sphère et cylindre (Fracture : rayon 8, hauteur 10 depuis le sol)", function()
		t.ok(Shapes.inSphere(O, 10, V(0, 3, -9.9)), "sphère")
		t.ok(not Shapes.inSphere(O, 10, V(0, 3, -10.1)), "hors sphère")
		local base = V(0, 0, 0)
		t.ok(Shapes.inCylinder(base, 8, 10, V(7.9, 3, 0)), "cylindre")
		t.ok(not Shapes.inCylinder(base, 8, 10, V(8.1, 3, 0)), "hors rayon")
		t.ok(not Shapes.inCylinder(base, 8, 10, V(0, 11, 0)), "au-dessus")
	end)

	t.test("rotation bornée (Rafale 180°/s) : 90° demandés en 0,25 s -> 45° effectués", function()
		local right = V(1, 0, 0)
		local turned = Shapes.turnToward(FORWARD, right, 45)
		local angle = math.deg(math.acos(math.clamp(turned.X * 0 + turned.Z * -1, -1, 1)))
		t.ok(math.abs(angle - 45) < 1e-6, tostring(angle))
		t.ok(turned.X > 0, "vers la droite")
		local left = Shapes.turnToward(FORWARD, V(-1, 0, 0), 45)
		t.ok(left.X < 0, "vers la gauche")
		local small = Shapes.turnToward(FORWARD, at(1, 10), 45)
		t.ok(math.abs(small.X - math.sin(math.rad(10))) < 1e-6, "angle sous la borne : direction atteinte")
	end)

	t.test("bornage horizontal d'un point visé et arc de saut (sommet à mi-course)", function()
		local clamped = Shapes.clampHorizontal(O, V(0, 3, -30), 15)
		t.ok(math.abs(Shapes.flatDistance(O, clamped) - 15) < 1e-9, "15 studs")
		local top = Shapes.arc(O, V(0, 3, -20), 8, 0.5)
		t.ok(math.abs(top.Y - 11) < 1e-9, "hauteur 8 au sommet")
		local land = Shapes.arc(O, V(0, 3, -20), 8, 1)
		t.ok(math.abs(land.Z + 20) < 1e-9 and math.abs(land.Y - 3) < 1e-9, "arrivée")
	end)

	t.test("bonus de dos : ≤ 4 studs et angle ≥ 120° entre l'avant de la cible et cible -> lanceur", function()
		local target = V(0, 3, -10)
		local look = FORWARD -- la cible regarde vers -Z
		t.ok(Shapes.isBehind(target, look, V(0, 3, -7), 4, 120), "dans le dos à 3 studs")
		t.ok(not Shapes.isBehind(target, look, V(0, 3, -13), 4, 120), "devant")
		t.ok(not Shapes.isBehind(target, look, V(0, 3, -5), 4, 120), "trop loin")
		t.ok(not Shapes.isBehind(target, look, V(3, 3, -10), 4, 120), "de côté (90°)")
	end)
	t.test(
		"caméra cinématique (P2) : orbite lente à rayon et hauteur constants, angle = vitesse × temps",
		function()
			local cam = Fighters.Tech.CinematicCamera
			local center = V(10, 3, -5)
			local back = V(0, 0, 1)
			local eye0, focus = Shapes.orbit(center, back, cam, 0)
			t.ok(
				math.abs(eye0.Z - (center.Z + cam.OrbitRadius)) < 1e-9 and math.abs(eye0.X - center.X) < 1e-9,
				"départ"
			)
			t.ok(math.abs(eye0.Y - (center.Y + cam.OrbitHeight)) < 1e-9, "hauteur")
			t.ok(math.abs(focus.Y - (center.Y + cam.LookHeight)) < 1e-9, "point regardé")
			local duration = Fighters.Kits.RubberBrawler.Ultimate.CinematicDuration
			local eye1 = Shapes.orbit(center, back, cam, duration)
			local r = math.sqrt((eye1.X - center.X) ^ 2 + (eye1.Z - center.Z) ^ 2)
			t.ok(math.abs(r - cam.OrbitRadius) < 1e-9, "rayon constant")
			local turned = math.deg(
				math.acos(
					((eye0.X - center.X) * (eye1.X - center.X) + (eye0.Z - center.Z) * (eye1.Z - center.Z)) / (r * r)
				)
			)
			t.ok(math.abs(turned - cam.OrbitDegPerSecond * duration) < 1e-6, "angle parcouru " .. turned)
		end
	)
end
