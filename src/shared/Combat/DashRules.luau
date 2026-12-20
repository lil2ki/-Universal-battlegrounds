--!strict
-- Combat/DashRules : règles pures du dash (FON-DSH-001 à 004) : classification, cible de référence,
-- reclassification serveur (± tolérance), acceptation, distance et durée, aimantation du dash offensif.
-- Aucune valeur en dur (Config/Dash, Config/Combat). Testé sous Lune (tests/DashRules.spec.luau).

local CombatConfig = require("../Config/Combat")
local DashConfig = require("../Config/Dash")
local Fighter = require("./Fighter")
local Geometry = require("./Geometry")

type Vec = Geometry.Vec

export type Plan = {
	kind: string,
	distance: number,
	duration: number,
	invulnerability: number,
	aerial: boolean,
	teleportFraction: number,
}

local DashRules = {}

DashRules.Kinds = table.freeze({ "Offensive", "Defensive", "Lateral" })

function DashRules.cooldownKey(kind: string): string
	return DashConfig.Tech.CooldownKeyPrefix .. kind
end

-- Type selon l'angle θ (degrés) entre la direction du dash et la référence (RG-DSH-03).
function DashRules.kindForAngle(theta: number): string
	if theta <= DashConfig.OffensiveMaxAngleDeg then
		return "Offensive"
	elseif theta >= DashConfig.DefensiveMinAngleDeg then
		return "Defensive"
	end
	return "Lateral"
end

-- Direction du dash : entrée horizontale, à défaut l'avant du personnage (§4.1 règle 1).
function DashRules.direction(inputDir: Vec?, characterLook: Vec): Vec
	local input = if inputDir then Geometry.unit(Geometry.flat(inputDir)) else nil
	if input then
		return input
	end
	return Geometry.unit(Geometry.flat(characterLook)) or Geometry.vec(0, 0, -1)
end

-- classifyDash (§4.1) : `inputDir` est déjà relatif à la caméra et exprimé dans le monde
-- (Humanoid.MoveDirection) ; `refTargetDir` = direction vers la cible de référence, ou nil.
-- Sans cible : référence = avant du personnage. Retourne le type, θ et la direction du dash.
function DashRules.classifyDash(inputDir: Vec?, characterLook: Vec, refTargetDir: Vec?): (string, number, Vec)
	local direction = DashRules.direction(inputDir, characterLook)
	local reference = if refTargetDir then Geometry.unit(Geometry.flat(refTargetDir)) else nil
	local ref = reference or Geometry.unit(Geometry.flat(characterLook)) or direction
	local theta = Geometry.flatAngleDeg(direction, ref) or 0
	return DashRules.kindForAngle(theta), theta, direction
end

export type RefCandidate = { key: any, position: Vec }

-- Cible de référence (§4.1 règle 2) : verrouillée ; sinon la plus proche à ≤ RefTargetMaxDistance dans le cône
-- devant la caméra ; sinon la plus proche à ≤ RefTargetMaxDistance ; sinon nil.
function DashRules.pickRefTarget(
	origin: Vec,
	cameraLook: Vec,
	candidates: { RefCandidate },
	lockedKey: any?
): RefCandidate?
	local bestCone, bestConeDist = nil, math.huge
	local bestAny, bestAnyDist = nil, math.huge
	local halfCone = DashConfig.RefTargetConeDeg * CombatConfig.Tech.Half
	for _, candidate in candidates do
		if lockedKey ~= nil and candidate.key == lockedKey then
			return candidate
		end
		local delta = Geometry.sub(candidate.position, origin)
		local dist = Geometry.length(Geometry.flat(delta))
		if dist <= DashConfig.RefTargetMaxDistance then
			if dist < bestAnyDist then
				bestAny, bestAnyDist = candidate, dist
			end
			local angle = Geometry.flatAngleDeg(cameraLook, delta)
			if angle ~= nil and angle <= halfCone and dist < bestConeDist then
				bestCone, bestConeDist = candidate, dist
			end
		end
	end
	return bestCone or bestAny
end

-- Reclassification serveur (§4.1 règle 4) : le type annoncé est gardé si θ serveur est dans son domaine
-- élargi de ServerAngleToleranceDeg ; sinon le type serveur s'impose.
function DashRules.serverResolve(claimed: string, serverTheta: number): string
	local tol = DashConfig.ServerAngleToleranceDeg
	local ok
	if claimed == "Offensive" then
		ok = serverTheta <= DashConfig.OffensiveMaxAngleDeg + tol
	elseif claimed == "Defensive" then
		ok = serverTheta >= DashConfig.DefensiveMinAngleDeg - tol
	else
		ok = serverTheta >= DashConfig.OffensiveMaxAngleDeg - tol
			and serverTheta <= DashConfig.DefensiveMinAngleDeg + tol
	end
	if ok then
		return claimed
	end
	return DashRules.kindForAngle(serverTheta)
end

-- Acceptation (§4.1 règle 5, §4.4 règle 2). Retourne ok et un motif de refus.
function DashRules.canDash(f: any, now: number, kind: string, aerial: boolean): (boolean, string?)
	if not f.enabled then
		return false, "disabled"
	end
	local fromM1Recovery = f.state == "AttackRecovery"
		and f.attack ~= nil
		and f.attack.kind == "M1"
		and not f.attack.detached
		and table.find(DashConfig.CancelableFrom, "M1Recovery") ~= nil
	if f.state ~= "Neutral" and not fromM1Recovery then
		return false, "state"
	end
	if now < f.dashLockEnd then
		return false, "lock"
	end
	if now < Fighter.cooldownEnd(f, DashRules.cooldownKey(kind)) then
		return false, "cooldown"
	end
	if aerial and f.airDashUsed then
		return false, "air_used"
	end
	return true, nil
end

local function multiplier(fighterDash: any?, key: string): number
	local value = if fighterDash then fighterDash[key] else nil
	if type(value) ~= "number" then
		return 1
	end
	-- RG-CHR-05 : multiplicateurs bornés.
	return math.clamp(value, CombatConfig.Movement.FighterModifierMin, CombatConfig.Movement.FighterModifierMax)
end

-- Distance, durée et invulnérabilité (§4.1 règle 6, tableau §4.1). `fighterDash` = Fighters.<Id>.Dash (ou nil).
function DashRules.plan(kind: string, fighterDash: any?, aerial: boolean): Plan
	local cfg = DashConfig[kind]
	local distance = cfg.Distance * multiplier(fighterDash, kind .. "DistanceMultiplier")
	if aerial then
		distance *= DashConfig.Aerial.DistanceFactor
	end
	local fraction = 0
	if kind == "Offensive" and fighterDash and type(fighterDash.OffensiveTeleportFraction) == "number" then
		fraction = math.clamp(fighterDash.OffensiveTeleportFraction, 0, 1)
	end
	return {
		kind = kind,
		distance = distance,
		duration = cfg.Duration * multiplier(fighterDash, kind .. "DurationMultiplier"),
		invulnerability = cfg.Invulnerability,
		aerial = aerial,
		teleportFraction = fraction,
	}
end

-- Tourne `dir` vers `toTarget` d'au plus MaxHomingDeg (aimantation du dash offensif, §4.2 règle 1).
function DashRules.homingDirection(dir: Vec, toTarget: Vec): Vec
	local d = Geometry.unit(Geometry.flat(dir))
	local t = Geometry.unit(Geometry.flat(toTarget))
	if d == nil then
		return dir
	end
	if t == nil then
		return d
	end
	local angle = Geometry.flatAngleDeg(d, t) or 0
	local maxTurn = DashConfig.Offensive.MaxHomingDeg
	if angle <= maxTurn then
		return t
	end
	local r = math.rad(maxTurn)
	local c, s = math.cos(r), math.sin(r)
	local a = Geometry.vec(d.X * c + d.Z * s, 0, -d.X * s + d.Z * c)
	local b = Geometry.vec(d.X * c - d.Z * s, 0, d.X * s + d.Z * c)
	if Geometry.dot(a, t) >= Geometry.dot(b, t) then
		return a
	end
	return b
end

-- Trajet du dash offensif : direction aimantée et distance parcourue (arrêt à StopDistance de la cible).
function DashRules.offensiveTravel(start: Vec, dir: Vec, distance: number, targetPos: Vec?): (Vec, number)
	if targetPos == nil then
		return Geometry.unit(Geometry.flat(dir)) or dir, distance
	end
	local toTarget = Geometry.flat(Geometry.sub(targetPos, start))
	local homed = DashRules.homingDirection(dir, toTarget)
	local along = Geometry.dot(toTarget, homed)
	if along <= 0 then
		return homed, distance
	end
	return homed, math.clamp(along - DashConfig.Offensive.StopDistance, 0, distance)
end

-- Déplacement maximal toléré par le serveur avant correction (§4.1 règle 6, E2).
function DashRules.maxDisplacement(plannedDistance: number): number
	return plannedDistance * DashConfig.ServerDistanceFactorMax
end

return DashRules
