--!strict
-- Fighters/Shapes : géométrie pure des capacités (FON-CHR-001 §5.3 « Hitbox ») : cône, sphère, cylindre, ligne
-- balayée (poing, bras, projectile), rotation bornée, arc de saut, bornage d'un point, bonus de dos.
-- Vecteurs { X, Y, Z } (un Vector3 convient aussi). Aucune valeur en dur : Config/Fighters (Tech).
-- Les portées sont mesurées au centre (racine) de la cible : AbilityHurtboxMargin s'y ajoute (0 par défaut).

local FightersConfig = require("../Config/Fighters")
local Geometry = require("../Combat/Geometry")

type Vec = Geometry.Vec

local Tech = FightersConfig.Tech
local HALF = Tech.Half

local Shapes = {}

local function add(a: Vec, b: Vec): Vec
	return { X = a.X + b.X, Y = a.Y + b.Y, Z = a.Z + b.Z }
end

local function scale(a: Vec, k: number): Vec
	return { X = a.X * k, Y = a.Y * k, Z = a.Z * k }
end

Shapes.add = add
Shapes.scale = scale

function Shapes.lerp(a: Vec, b: Vec, alpha: number): Vec
	return add(a, scale(Geometry.sub(b, a), alpha))
end

-- Distance horizontale entre deux points.
function Shapes.flatDistance(a: Vec, b: Vec): number
	return Geometry.length(Geometry.flat(Geometry.sub(b, a)))
end

-- Direction horizontale unitaire, ou `fallback` (ou nil) si elle est nulle.
function Shapes.flatDir(v: Vec?, fallback: Vec?): Vec?
	local dir = if v then Geometry.unit(Geometry.flat(v)) else nil
	if dir then
		return dir
	end
	return if fallback then Geometry.unit(Geometry.flat(fallback)) else nil
end

local function verticalOk(center: Vec, point: Vec): boolean
	return math.abs(point.Y - center.Y) <= Tech.VerticalTolerance
end

-- Cône horizontal (Rafale, Poing Colosse) : distance ≤ portée, angle ≤ ouverture / 2, écart vertical borné.
function Shapes.inCone(origin: Vec, dir: Vec, range: number, angleDeg: number, point: Vec): boolean
	if not verticalOk(origin, point) then
		return false
	end
	local delta = Geometry.flat(Geometry.sub(point, origin))
	local dist = Geometry.length(delta)
	if dist > range + Tech.AbilityHurtboxMargin then
		return false
	end
	if dist <= 0 then
		return true
	end
	local angle = Geometry.flatAngleDeg(dir, delta)
	return angle ~= nil and angle <= angleDeg * HALF
end

-- Sphère (Onde, impact du Ressort, zone de l'Orbe, Implosion) : distance 3D ≤ rayon.
function Shapes.inSphere(center: Vec, radius: number, point: Vec): boolean
	return Geometry.length(Geometry.sub(point, center)) <= radius + Tech.AbilityHurtboxMargin
end

-- Cylindre posé au sol (Fracture) : rayon horizontal, racine de la cible entre le sol et sol + hauteur.
function Shapes.inCylinder(base: Vec, radius: number, height: number, point: Vec): boolean
	local dy = point.Y - base.Y
	if dy < 0 or dy > height then
		return false
	end
	return Shapes.flatDistance(base, point) <= radius + Tech.AbilityHurtboxMargin
end

-- Ligne balayée (Poing Fronde, Grappin, projectile) : position le long de l'axe `s` (0 = origine) et écart latéral.
-- Touché si 0 ≤ s ≤ `reach` (centre du poing ou du projectile) et écart latéral ≤ `halfWidth`.
-- Retourne touché, s.
function Shapes.lineHit(origin: Vec, dir: Vec, reach: number, halfWidth: number, point: Vec): (boolean, number)
	if not verticalOk(origin, point) then
		return false, math.huge
	end
	local delta = Geometry.flat(Geometry.sub(point, origin))
	local along = Geometry.dot(delta, dir)
	if along < 0 or along > reach then
		return false, along
	end
	local lateral = Geometry.length(Geometry.sub(delta, scale(dir, along)))
	return lateral <= halfWidth + Tech.AbilityHurtboxMargin, along
end

-- Tourne `current` vers `desired` d'au plus `maxDeg` degrés (rotation horizontale du lanceur, Rafale).
function Shapes.turnToward(current: Vec, desired: Vec?, maxDeg: number): Vec
	local from = Shapes.flatDir(current) or Geometry.vec(0, 0, -1)
	local to = if desired then Shapes.flatDir(desired) else nil
	if to == nil then
		return from
	end
	local angle = Geometry.flatAngleDeg(from, to) or 0
	if angle <= maxDeg then
		return to
	end
	-- Signe de la rotation : composante verticale du produit vectoriel from × to.
	local cross = from.Z * to.X - from.X * to.Z
	local theta = math.rad(maxDeg) * (if cross >= 0 then 1 else -1)
	local c, s = math.cos(theta), math.sin(theta)
	-- Rotation autour de l'axe Y : x' = x cos + z sin ; z' = -x sin + z cos.
	return { X = from.X * c + from.Z * s, Y = 0, Z = -from.X * s + from.Z * c }
end

-- Point ramené à `maxDist` (horizontal) de l'origine ; la hauteur du point est conservée.
function Shapes.clampHorizontal(origin: Vec, point: Vec, maxDist: number): Vec
	local delta = Geometry.flat(Geometry.sub(point, origin))
	local dist = Geometry.length(delta)
	if dist <= maxDist or dist <= 0 then
		return point
	end
	local k = maxDist / dist
	return { X = origin.X + delta.X * k, Y = point.Y, Z = origin.Z + delta.Z * k }
end

-- Arc de saut (Ressort Météore) : interpolation horizontale linéaire, parabole de hauteur `height`.
function Shapes.arc(from: Vec, to: Vec, height: number, alpha: number): Vec
	local a = math.clamp(alpha, 0, 1)
	local base = Shapes.lerp(from, to, a)
	-- 4 h a (1 − a) : sommet à a = 1/2. Le facteur 4 = 1 / (HALF × HALF).
	local lift = height * a * (1 - a) / (HALF * HALF)
	return { X = base.X, Y = base.Y + lift, Z = base.Z }
end

-- Bonus de dos (Pas du Néant) : lanceur à ≤ maxDist de la cible et angle entre l'avant de la cible et
-- (cible -> lanceur) ≥ minAngleDeg.
function Shapes.isBehind(targetPos: Vec, targetLook: Vec, casterPos: Vec, maxDist: number, minAngleDeg: number): boolean
	local delta = Geometry.sub(casterPos, targetPos)
	if Geometry.length(Geometry.flat(delta)) > maxDist then
		return false
	end
	local angle = Geometry.flatAngleDeg(targetLook, delta)
	return angle ~= nil and angle >= minAngleDeg
end

-- Caméra cinématique en orbite lente (ultimes, P2) : position à l'instant `elapsed`, départ derrière `startDir`
-- (direction horizontale vers la caméra), rotation de `degPerSecond`. Retourne la position et le point regardé.
function Shapes.orbit(center: Vec, startDir: Vec, settings: any, elapsed: number): (Vec, Vec)
	local dir = Shapes.flatDir(startDir) or Geometry.vec(0, 0, 1)
	local theta = math.rad(settings.OrbitDegPerSecond * math.max(0, elapsed))
	local c, s = math.cos(theta), math.sin(theta)
	local turned = { X = dir.X * c + dir.Z * s, Y = 0, Z = -dir.X * s + dir.Z * c }
	local eye = add(center, scale(turned, settings.OrbitRadius))
	eye = { X = eye.X, Y = center.Y + settings.OrbitHeight, Z = eye.Z }
	local focus = { X = center.X, Y = center.Y + settings.LookHeight, Z = center.Z }
	return eye, focus
end

-- Tri par distance à un point (sélection des cibles : la plus proche d'abord, RG-CBT-02).
function Shapes.sortByDistance(center: Vec, list: { { key: any, position: Vec } })
	table.sort(list, function(a, b)
		return Geometry.length(Geometry.sub(a.position, center)) < Geometry.length(Geometry.sub(b.position, center))
	end)
end

return Shapes
