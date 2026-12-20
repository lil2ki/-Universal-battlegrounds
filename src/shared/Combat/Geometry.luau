--!strict
-- Combat/Geometry : calculs géométriques purs du combat (FON-CBT-003 garde de face, FON-CBT-006 hitbox,
-- FON-DSH-001 angles). Les vecteurs sont des tables { X, Y, Z } : un Vector3 Roblox convient aussi
-- (mêmes champs), ce qui permet de tester sous Lune. Aucune valeur en dur (Config/Combat).

local CombatConfig = require("../Config/Combat")

export type Vec = { X: number, Y: number, Z: number }
export type Box = { Size: { X: number, Y: number, Z: number }, OffsetForward: number?, OffsetUp: number? }

local HALF = CombatConfig.Tech.Half

local Geometry = {}

function Geometry.vec(x: number, y: number, z: number): Vec
	return { X = x, Y = y, Z = z }
end

function Geometry.sub(a: Vec, b: Vec): Vec
	return { X = a.X - b.X, Y = a.Y - b.Y, Z = a.Z - b.Z }
end

function Geometry.dot(a: Vec, b: Vec): number
	return a.X * b.X + a.Y * b.Y + a.Z * b.Z
end

function Geometry.length(a: Vec): number
	return math.sqrt(Geometry.dot(a, a))
end

-- Projection horizontale (Y = 0).
function Geometry.flat(a: Vec): Vec
	return { X = a.X, Y = 0, Z = a.Z }
end

-- Vecteur unitaire, ou nil si la norme est nulle ou non finie (jamais de NaN : AG-10 S-01).
function Geometry.unit(a: Vec): Vec?
	local len = Geometry.length(a)
	if not (len > 0) or len == math.huge then
		return nil
	end
	return { X = a.X / len, Y = a.Y / len, Z = a.Z / len }
end

-- Angle horizontal en degrés entre deux directions (0 à 180), ou nil si l'une est verticale ou nulle.
function Geometry.flatAngleDeg(a: Vec, b: Vec): number?
	local ua = Geometry.unit(Geometry.flat(a))
	local ub = Geometry.unit(Geometry.flat(b))
	if ua == nil or ub == nil then
		return nil
	end
	return math.deg(math.acos(math.clamp(Geometry.dot(ua, ub), -1, 1)))
end

-- Garde de face (§3.3 règle 2) : angle entre l'avant du défenseur et (défenseur -> source) ≤ FrontHalfAngleDeg.
-- Une source à moins de FrontCenterRadius du défenseur compte comme de face.
function Geometry.isFront(defenderPos: Vec, defenderLook: Vec, sourcePos: Vec): boolean
	local toSource = Geometry.flat(Geometry.sub(sourcePos, defenderPos))
	if Geometry.length(toSource) < CombatConfig.Guard.FrontCenterRadius then
		return true
	end
	local angle = Geometry.flatAngleDeg(defenderLook, toSource)
	if angle == nil then
		return true
	end
	return angle <= CombatConfig.Guard.FrontHalfAngleDeg
end

-- Repère horizontal de l'attaquant : avant (look projeté) et droite.
local function frame(look: Vec): (Vec?, Vec?)
	local forward = Geometry.unit(Geometry.flat(look))
	if forward == nil then
		return nil, nil
	end
	-- droite = avant × haut, avec haut = (0, 1, 0)
	local right = { X = -forward.Z, Y = 0, Z = forward.X }
	return forward, right
end

-- Centre d'une boîte de hitbox (OffsetForward devant, OffsetUp au-dessus de la racine).
function Geometry.boxCenter(origin: Vec, look: Vec, box: Box): Vec
	local forward = frame(look)
	if forward == nil then
		return origin
	end
	local f = box.OffsetForward or 0
	local u = box.OffsetUp or 0
	return { X = origin.X + forward.X * f, Y = origin.Y + u, Z = origin.Z + forward.Z * f }
end

-- Le point est-il dans la boîte agrandie de `margin` (hurtbox : FON-CBT-006 règle 2) ?
function Geometry.boxContains(origin: Vec, look: Vec, box: Box, point: Vec, margin: number?): boolean
	local forward, right = frame(look)
	if forward == nil or right == nil then
		return false
	end
	local m = margin or 0
	local center = Geometry.boxCenter(origin, look, box)
	local d = Geometry.sub(point, center)
	local localX = Geometry.dot(d, right)
	local localZ = Geometry.dot(d, forward)
	return math.abs(localX) <= box.Size.X * HALF + m
		and math.abs(d.Y) <= box.Size.Y * HALF + m
		and math.abs(localZ) <= box.Size.Z * HALF + m
end

export type Candidate = { key: any, position: Vec }

-- Choix des cibles d'une activation (RG-CBT-01/02) : candidats triés par distance à l'attaquant,
-- en ignorant ceux déjà touchés, jusqu'à `maxTargets` au total pour l'activation.
function Geometry.selectTargets(
	origin: Vec,
	candidates: { Candidate },
	alreadyHit: { [any]: boolean },
	hitCount: number,
	maxTargets: number
): { Candidate }
	local remaining = maxTargets - hitCount
	if remaining <= 0 then
		return {}
	end
	local list = {}
	for _, candidate in candidates do
		if not alreadyHit[candidate.key] then
			table.insert(list, candidate)
		end
	end
	table.sort(list, function(a, b)
		return Geometry.length(Geometry.sub(a.position, origin)) < Geometry.length(Geometry.sub(b.position, origin))
	end)
	local result = {}
	for index = 1, math.min(remaining, #list) do
		table.insert(result, list[index])
	end
	return result
end

export type ClaimCheck = {
	attackerPos: Vec,
	attackerLook: Vec,
	targetPos: Vec,
	range: number,
}

-- Contrôle géométrique d'une annonce de coup (RG-CBT-12, AG-10 S-04.4 et S-04.5), positions serveur :
-- distance horizontale ≤ portée + HurtboxMargin + ClaimRangeTolerance, écart vertical borné, cible devant.
-- Retourne true ou false et un motif ("range", "vertical", "angle").
function Geometry.checkClaim(check: ClaimCheck): (boolean, string?)
	local delta = Geometry.sub(check.targetPos, check.attackerPos)
	local maxRange = check.range + CombatConfig.Hitbox.HurtboxMargin + CombatConfig.Hitbox.ClaimRangeTolerance
	if Geometry.length(Geometry.flat(delta)) > maxRange then
		return false, "range"
	end
	if math.abs(delta.Y) > CombatConfig.Tech.ClaimVerticalTolerance then
		return false, "vertical"
	end
	local angle = Geometry.flatAngleDeg(check.attackerLook, delta)
	if angle ~= nil and angle > CombatConfig.Tech.ClaimFrontHalfAngleDeg then
		return false, "angle"
	end
	return true, nil
end

return Geometry
