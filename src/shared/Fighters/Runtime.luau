--!strict
-- Fighters/Runtime : moteur serveur PUR des capacités et des ultimes (FON-CHR-001 à 003, FON-ULT-001).
-- Une capacité = un comportement (Behaviors) + ses paramètres de configuration : aucun code ne teste un Id.
-- Autorité : l'intention du client (slot, direction, point visé) est revalidée ici (existence du slot, sol,
-- direction) puis par CombatApi.startAction (état 10.0.3, cooldown, jauge). Portées, cônes, zones, trajectoires
-- et obstacles sont calculés avec les positions serveur. TOUS les dégâts passent par api.applyHit (contrat T-009).
-- Dépendances injectées (testable sous Lune) :
--   api   : sous-ensemble de CombatApi (applyHit, startAction, endAction, setCinematic, getState, setAwakening,
--           setBackstab, isTarget, now) ;
--   world : positions, orientation, combattants, sol, obstacles, ligne de vue, déplacements, diffusion des effets.

local CombatConfig = require("../Config/Combat")
local DefaultConfig = require("../Config/Fighters")
local DashRules = require("../Combat/DashRules")
local Geometry = require("../Combat/Geometry")
local Registry = require("./Registry")
local Rules = require("./Rules")
local Shapes = require("./Shapes")

type Vec = Geometry.Vec

export type World = {
	combatants: () -> { any },
	position: (key: any) -> Vec?, -- HumanoidRootPart
	look: (key: any) -> Vec?,
	fighterId: (key: any) -> string?,
	grounded: (key: any) -> boolean,
	obstacle: (from: Vec, to: Vec) -> number?, -- distance du premier obstacle statique sur le segment, ou nil
	lineOfSight: (from: Vec, key: any) -> boolean,
	groundBelow: (pos: Vec, maxDrop: number) -> number?, -- hauteur du sol sous la racine (chute ≤ maxDrop)
	moveTo: (key: any, pos: Vec, look: Vec?) -> (),
	-- Demande d'épinglage d'UNE action (saut, traction, cinématique) : true au début, false à la fin. Les demandes
	-- sont comptées côté serveur par Services/Fighters/Pin (S-04) : le personnage n'est désancré qu'à la dernière.
	setPinned: (key: any, pinned: boolean) -> (),
	emit: (key: any, event: string, data: { [string]: any }) -> (),
	log: ((message: string) -> ())?,
}

export type Intent = { aim: Vec?, point: Vec?, seq: number? }

local Runtime = {}
Runtime.__index = Runtime

function Runtime.new(opts: { api: any, world: World, config: any? }): any
	local config = opts.config or DefaultConfig
	local _, errors = Registry.validateAll(config)
	local invalid = {}
	for id in config.Roster do
		local ok = Registry.validateFighter(id, config)
		if not ok then
			invalid[id] = true
		end
	end
	local self = setmetatable({
		api = opts.api,
		world = opts.world,
		config = config,
		tech = config.Tech,
		casts = {} :: { any },
		effects = {} :: { any },
		invalid = invalid,
		loadErrors = errors,
		nextId = 0,
		pinSeq = 0, -- ordre des épinglages (S-04 : la dernière action qui épingle un personnage a la main)
		lastStep = nil :: number?,
	}, Runtime)
	local log = opts.world.log
	if log then
		for _, message in errors do
			log("[Fighters] configuration refusée : " .. message)
		end
	end
	return self
end

-- Outils ------------------------------------------------------------------------------------------------------

local function emit(self: any, cast: any, event: string, data: { [string]: any }?)
	local payload = data or {}
	payload.castId = cast.id
	payload.slot = cast.slot
	payload.fighterId = cast.fighterId
	payload.abilityId = cast.ability.Id
	self.world.emit(cast.key, event, payload)
end

-- Journal serveur (facultatif dans le monde) ; un journal en erreur ne doit rien casser.
local function report(self: any, message: string)
	local log = self.world.log
	if log then
		pcall(log, message)
	end
end

-- N-03 : une action terminée (annulée par une ré-entrance, par exemple clearFor appelé pendant un applyHit)
-- n'épingle plus personne : sa demande ne serait jamais rendue.
local function pin(self: any, cast: any, key: any)
	if cast.done then
		return
	end
	if not cast.pins[key] then
		self.pinSeq += 1
		cast.pins[key] = self.pinSeq
		self.world.setPinned(key, true)
	end
end

local function unpin(self: any, cast: any, key: any)
	if cast.pins[key] then
		cast.pins[key] = nil
		self.world.setPinned(key, false)
	end
end

local function unpinAll(self: any, cast: any)
	for key in table.clone(cast.pins) do
		unpin(self, cast, key)
	end
end

-- S-04 : action qui a la main sur les déplacements de `key` : la DERNIÈRE action en cours qui l'a épinglé
-- (une capture d'ultime prend la main sur une saisie ou un saut en cours), sinon nil.
local function pinOwner(self: any, key: any): any
	local owner, order = nil, 0
	for _, cast in self.casts do
		local seq = cast.pins[key]
		if seq ~= nil and not cast.done and seq > order then
			owner, order = cast, seq
		end
	end
	return owner
end

-- Déplacement scripté demandé par `source` (action ou effet persistant) : ignoré si le personnage est épinglé par
-- une autre action qui a la main (S-04). Retourne vrai si le déplacement a eu lieu.
local function move(self: any, source: any, key: any, pos: Vec, look: Vec?): boolean
	local owner = pinOwner(self, key)
	if owner ~= nil and owner ~= source then
		return false
	end
	self.world.moveTo(key, pos, look)
	return true
end

local function alive(self: any, key: any): boolean
	local state = self.api.getState(key)
	return state ~= nil and state ~= "Dead"
end

-- Adversaires valides (même match ou mannequins), vivants et positionnés.
function Runtime._targets(self: any, key: any): { { key: any, position: Vec } }
	local list = {}
	for _, other in self.world.combatants() do
		if other ~= key and self.api.isTarget(key, other) and alive(self, other) then
			local pos = self.world.position(other)
			if pos then
				table.insert(list, { key = other, position = pos })
			end
		end
	end
	return list
end

local function hit(self: any, cast: any, targetKey: any, spec: any): any
	local result = self.api.applyHit(cast.key, targetKey, spec)
	if result and result.outcome == "parried" then
		cast.parried = true
	end
	return result
end

local function withHeight(point: Vec, y: number): Vec
	return { X = point.X, Y = y, Z = point.Z }
end

-- Point au sol sous `pos` (racine posée à RootHeightAboveGround), ou `pos` si aucun sol n'est trouvé.
local function snapToGround(self: any, pos: Vec, maxDrop: number): (Vec, boolean)
	local ground = self.world.groundBelow(pos, maxDrop)
	if ground == nil then
		return pos, false
	end
	return withHeight(pos, ground + self.tech.RootHeightAboveGround), true
end

-- Fin d'une capacité ou d'un ultime (normale ou annulée).
local function finish(self: any, cast: any)
	if cast.done then
		return
	end
	cast.done = true
	unpinAll(self, cast)
end

-- Ultime en cinématique (autre que `except`) dont `key` est le lanceur ou la cible, sinon nil.
local function cinematicOf(self: any, key: any, except: any?): any
	for _, other in self.casts do
		if
			other ~= except
			and other.isUlt
			and not other.done
			and other.data.target ~= nil
			and (other.key == key or other.data.target == key)
		then
			return other
		end
	end
	return nil
end

-- S-06 : sortie de cinématique des DEUX participants d'un ultime arrêté avant sa fin normale (remise à zéro,
-- départ, erreur). Sans elle, l'un d'eux resterait en `Cinematic` (fin de round bloquée, T-011). Un participant
-- pris entre-temps dans une autre cinématique n'est pas touché. Chaque sortie est isolée : une erreur sur le
-- lanceur (personnage déjà retiré, par exemple) n'empêche pas de libérer la cible, et inversement.
local function releaseCinematic(self: any, cast: any)
	local d = cast.data
	if not cast.isUlt or d.target == nil or d.released then
		return
	end
	d.released = true
	for _, key in { cast.key, d.target } do
		if cinematicOf(self, key, cast) == nil then
			local ok, err = pcall(self.api.setCinematic, key, false, nil, "Neutral")
			if not ok then
				report(self, "[Fighters] sortie de cinématique impossible : " .. tostring(err))
			end
		end
	end
end

local function cancel(self: any, cast: any, reason: string)
	if cast.done then
		return
	end
	if cast.isUlt and not cast.ultResolved then
		cast.ultResolved = true
		self.api.setAwakening(cast.key, Rules.gaugeAfter(if cast.conflict then "conflict" else "cancel"))
	end
	releaseCinematic(self, cast)
	emit(self, cast, "Cancel", { reason = reason })
	finish(self, cast)
end

-- Ultime : la hitbox (figée) de `cast` contient-elle `pos` ? (conflit FON-ULT-001 A3)
local function ultContains(_self: any, cast: any, pos: Vec): boolean
	local ult = cast.ability
	local d = cast.data
	if ult.Behavior == "PointCinematic" then
		return d.center ~= nil and Shapes.inSphere(d.center, ult.Hitbox.Radius, pos)
	end
	-- S-01 : le lanceur ne se déplace pas pendant l'activation : le cône part du point figé au lancement, jamais
	-- de la position courante (que le client propriétaire contrôle).
	return Shapes.inCone(cast.origin, d.dir, ult.Hitbox.Range, ult.Hitbox.AngleDeg, pos)
end

local function activeUltOf(self: any, key: any): any
	for _, other in self.casts do
		if other.key == key and other.isUlt and not other.done and not other.ultResolved then
			return other
		end
	end
	return nil
end

-- Comportements des capacités ----------------------------------------------------------------------------------

local Behaviors: { [string]: any } = {}

-- Ligne qui s'allonge (Poing Fronde) ou saisie (Grappin) : lancement, portée limitée par le premier obstacle.
local function launchLine(self: any, cast: any, ability: any, grab: boolean)
	local d = cast.data
	-- S-01 : la saisie (lancée au sol, lanceur immobile pendant l'activation) part du point figé au lancement ;
	-- le Poing Fronde, lançable en l'air, part de la position courante.
	local origin = if grab then cast.origin else self.world.position(cast.key) or cast.origin
	d.origin = origin
	d.speed = ability.Range / ability.ExtendTime
	local tip = Shapes.add(origin, Shapes.scale(cast.aim, ability.Range))
	local blocked = if ability.StopsOnObstacle then self.world.obstacle(origin, tip) else nil
	d.reachMax = if blocked then math.min(ability.Range, blocked) else ability.Range
	d.half = ability.Hitbox.Size.X * self.tech.Half
	d.launched = true
	emit(self, cast, "Extend", {
		origin = origin,
		dir = cast.aim,
		reach = d.reachMax,
		speed = d.speed,
		retract = ability.RetractTime,
		grab = grab,
	})
end

local function lineCandidates(self: any, cast: any, reach: number): { any }
	local d = cast.data
	local list = {}
	for _, candidate in Runtime._targets(self, cast.key) do
		local ok, along = Shapes.lineHit(d.origin, cast.aim, reach, d.half, candidate.position)
		if ok and not (d.skip and d.skip[candidate.key]) then
			candidate.along = along
			table.insert(list, candidate)
		end
	end
	table.sort(list, function(a, b)
		return a.along < b.along
	end)
	return list
end

local function retract(self: any, cast: any, reach: number)
	emit(self, cast, "Retract", { reach = reach, retract = cast.ability.RetractTime })
	finish(self, cast)
end

-- Poing Fronde (ExtendingStrike) : poing simulé par le serveur, 1re cible sur la ligne, arrêt à l'obstacle.
Behaviors.ExtendingStrike = function(self: any, cast: any, now: number)
	local ability = cast.ability
	local d = cast.data
	if now < cast.activeAt then
		return
	end
	if not d.launched then
		launchLine(self, cast, ability, false)
		d.count = 0
	end
	local reach = math.min(d.reachMax, d.speed * (now - cast.activeAt))
	for _, candidate in lineCandidates(self, cast, reach) do
		if d.count >= ability.MaxTargets then
			break
		end
		if self.world.lineOfSight(d.origin, candidate.key) then
			local spec = Rules.hitSpec(ability, cast.activation, d.origin)
			local result = hit(self, cast, candidate.key, spec)
			if result.outcome ~= "ignored" then
				d.count += 1
				reach = candidate.along
			end
			if cast.parried then
				break
			end
		end
	end
	if cast.parried or d.count >= ability.MaxTargets or reach >= d.reachMax then
		retract(self, cast, reach)
	end
end

-- N-01 (revue AG-10 du 22/12/2026, §3.6 règle 4) : destination de la traction du Grappin. Elle part du point figé
-- `origin` (cast.origin pour une saisie), jamais de la position courante du lanceur, que le client propriétaire
-- contrôle. La cible s'arrête devant le premier obstacle du segment, à une demi-largeur de corps, comme le pas
-- d'attraction de l'Orbe (S-07) : elle n'est jamais tirée à travers un mur.
local function pullDestination(self: any, origin: Vec, aim: Vec, from: Vec, ability: any): Vec
	local to = withHeight(Shapes.add(origin, Shapes.scale(aim, ability.PullEndDistance)), from.Y)
	local delta = Geometry.sub(to, from)
	local dist = Geometry.length(delta)
	if dist <= 0 then
		return to
	end
	local dir = Shapes.scale(delta, 1 / dist)
	local clearance = CombatConfig.Tech.HurtboxBodyRadius
	local blocked = self.world.obstacle(from, Shapes.add(from, Shapes.scale(dir, dist + clearance)))
	if blocked == nil then
		return to
	end
	return Shapes.add(from, Shapes.scale(dir, math.max(0, math.min(dist, blocked - clearance))))
end

-- Grappin Élastique (GrabLine) : saisie imblocable de la 1re cible, traction, coup de tête.
Behaviors.GrabLine = function(self: any, cast: any, now: number)
	local ability = cast.ability
	local d = cast.data
	if now < cast.activeAt then
		return
	end
	if not d.launched then
		launchLine(self, cast, ability, true)
		d.skip = {}
		d.grabActivation = {}
		d.headActivation = {}
	end
	if d.grabbed == nil then
		local reach = math.min(d.reachMax, d.speed * (now - cast.activeAt))
		for _, candidate in lineCandidates(self, cast, reach) do
			-- S-01 : portée validée depuis le point figé au lancement (une dérive du client ne l'allonge pas).
			local inRange = Shapes.flatDistance(cast.origin, candidate.position)
				<= ability.Range + ability.GrabRangeTolerance
			if inRange and self.world.lineOfSight(d.origin, candidate.key) then
				local hold = {
					Type = ability.Reaction.Type,
					Duration = ability.PullDuration + ability.HeadbuttDelay + self.tech.GrabHoldMargin,
				}
				local spec =
					Rules.catchSpec(ability.Id .. self.tech.GrabSuffix, d.grabActivation, d.origin, hold, true, false)
				local result = hit(self, cast, candidate.key, spec)
				if cast.done then
					return -- N-03 : action terminée pendant l'applyHit (ré-entrance) : ni saisie ni épinglage
				end
				if result.outcome ~= "ignored" then
					d.grabbed = candidate.key
					d.grabAt = now
					d.from = candidate.position
					d.to = pullDestination(self, d.origin, cast.aim, candidate.position, ability) -- N-01
					pin(self, cast, candidate.key)
					emit(
						self,
						cast,
						"Grab",
						{ target = candidate.key, from = d.from, to = d.to, duration = ability.PullDuration }
					)
					break
				end
			end
			d.skip[candidate.key] = true
		end
		if d.grabbed == nil and reach >= d.reachMax then
			retract(self, cast, reach)
		end
		return
	end
	local target = d.grabbed
	if not alive(self, target) then
		finish(self, cast)
		return
	end
	-- S-04 : la cible passe en cinématique avec un autre partenaire (ultime d'un tiers) : la saisie s'arrête sans
	-- traction ni coup de tête, et la cinématique garde seule la main sur la cible.
	if self.api.getState(target) == "Cinematic" then
		local ult = cinematicOf(self, target, nil)
		if ult == nil or (ult.key ~= cast.key and ult.data.target ~= cast.key) then
			cancel(self, cast, "target_cinematic")
			return
		end
	end
	local facing = Shapes.scale(cast.aim, -1)
	local alpha = (now - d.grabAt) / ability.PullDuration
	if alpha < 1 then
		move(self, cast, target, Shapes.lerp(d.from, d.to, alpha), facing)
		return
	end
	if not d.pulled then
		d.pulled = true
		move(self, cast, target, d.to, facing)
	end
	if now >= d.grabAt + ability.PullDuration + ability.HeadbuttDelay then
		unpin(self, cast, target)
		local source = self.world.position(cast.key) or d.origin
		hit(self, cast, target, Rules.hitSpec(ability, d.headActivation, source, { isGrab = false }))
		if cast.done then
			return -- N-03 : action terminée pendant l'applyHit (ré-entrance)
		end
		emit(self, cast, "Headbutt", { target = target })
		finish(self, cast)
	end
end

-- Ressort Météore (LeapSlam) : point d'arrivée sur la cible de référence (≤ LeapMaxDistance), arc sans
-- collision (sinon dernier point libre), une seule évaluation à l'impact.
Behaviors.LeapSlam = function(self: any, cast: any, now: number)
	local ability = cast.ability
	local d = cast.data
	local tech = self.tech
	if now < cast.activeAt then
		return
	end
	if not d.launched then
		d.launched = true
		local origin = self.world.position(cast.key) or cast.origin
		-- Cible de référence : même règle que le dash (§4.1 règle 2), la direction visée tenant lieu de caméra.
		local ref = DashRules.pickRefTarget(origin, cast.aim, Runtime._targets(self, cast.key), nil)
		local dest = if ref
			then withHeight(ref.position, origin.Y)
			else Shapes.add(origin, Shapes.scale(cast.aim, ability.LeapMaxDistance))
		dest = Shapes.clampHorizontal(origin, dest, ability.LeapMaxDistance)
		local steps = math.max(1, math.ceil(ability.LeapAirTime / tech.SimulationStep))
		local previous = origin
		local landing = dest
		-- « Dernier point libre » : chaque tronçon est prolongé de la demi-largeur du corps, pour qu'un point
		-- d'échantillonnage posé sur la surface d'un obstacle ne soit jamais retenu (pas de traversée de mur).
		local clearance = CombatConfig.Tech.HurtboxBodyRadius
		for index = 1, steps do
			local point = Shapes.arc(origin, dest, ability.LeapArcHeight, index / steps)
			local segment = Geometry.sub(point, previous)
			local span = Geometry.length(segment)
			local probe = if span > 0 then Shapes.add(point, Shapes.scale(segment, clearance / span)) else point
			if self.world.obstacle(previous, probe) ~= nil then
				landing = withHeight(previous, origin.Y)
				break
			end
			previous = point
		end
		d.from = origin
		d.to = snapToGround(self, landing, tech.GroundSearchDepth)
		pin(self, cast, cast.key)
		emit(
			self,
			cast,
			"Leap",
			{ from = d.from, to = d.to, height = ability.LeapArcHeight, duration = ability.LeapAirTime }
		)
	end
	local alpha = (now - cast.activeAt) / ability.LeapAirTime
	if alpha < 1 then
		move(self, cast, cast.key, Shapes.arc(d.from, d.to, ability.LeapArcHeight, alpha), cast.aim)
		return
	end
	move(self, cast, cast.key, d.to, cast.aim)
	unpin(self, cast, cast.key)
	local list = {}
	for _, candidate in Runtime._targets(self, cast.key) do
		if Shapes.inSphere(d.to, ability.Hitbox.Radius, candidate.position) then
			table.insert(list, candidate)
		end
	end
	Shapes.sortByDistance(d.to, list)
	local count = 0
	for _, candidate in list do
		if count >= ability.MaxTargets then
			break
		end
		if self.world.lineOfSight(d.to, candidate.key) then
			local result = hit(self, cast, candidate.key, Rules.hitSpec(ability, cast.activation, d.to))
			if result.outcome ~= "ignored" then
				count += 1
			end
		end
	end
	emit(
		self,
		cast,
		"Impact",
		{ position = d.to, radius = ability.Hitbox.Radius, crater = ability.GroundImpact == true }
	)
	finish(self, cast)
end

-- Orbe d'Attraction (ProjectileZone) : le projectile et la zone survivent au lanceur occupé (effet séparé).
Behaviors.ProjectileZone = function(self: any, cast: any, now: number)
	if now < cast.activeAt then
		return
	end
	local ability = cast.ability
	local origin = self.world.position(cast.key) or cast.origin
	table.insert(self.effects, {
		kind = "Orb",
		owner = cast.key,
		cast = cast,
		ability = ability,
		origin = origin,
		dir = cast.aim,
		launchAt = now,
		traveled = 0,
		guardTaken = {},
		lastHold = {},
	})
	emit(self, cast, "Projectile", {
		origin = origin,
		dir = cast.aim,
		speed = ability.ProjectileSpeed,
		range = ability.ProjectileMaxRange,
		radius = ability.ProjectileRadius,
	})
	finish(self, cast)
end

-- Onde de Répulsion (SelfBurst) : sphère centrée sur le lanceur pendant la fenêtre active ; parable.
Behaviors.SelfBurst = function(self: any, cast: any, now: number)
	local ability = cast.ability
	local d = cast.data
	if now < cast.activeAt then
		return
	end
	local center = self.world.position(cast.key)
	if center == nil then
		finish(self, cast)
		return
	end
	if not d.started then
		d.started = true
		d.count = 0
		emit(self, cast, "Burst", { position = center, radius = ability.Hitbox.Radius })
	end
	local list = {}
	for _, candidate in Runtime._targets(self, cast.key) do
		if Shapes.inSphere(center, ability.Hitbox.Radius, candidate.position) then
			table.insert(list, candidate)
		end
	end
	Shapes.sortByDistance(center, list)
	for _, candidate in list do
		if d.count >= ability.MaxTargets or cast.parried then
			break
		end
		if self.world.lineOfSight(center, candidate.key) then
			local result = hit(self, cast, candidate.key, Rules.hitSpec(ability, cast.activation, center))
			if result.outcome ~= "ignored" and result.outcome ~= "parried" then
				d.count += 1
			end
		end
	end
	if cast.parried or now >= cast.activeAt + ability.ActiveDuration then
		finish(self, cast)
	end
end

-- Pas du Néant (Teleport) : point le plus lointain sur la ligne, à WallMargin d'un mur, posé au sol ; jamais
-- dans un mur. Bonus de dos via CombatApi.setBackstab.
function Runtime.teleportDestination(self: any, origin: Vec, dir: Vec, ability: any): Vec
	local tech = self.tech
	local reachTip = Shapes.add(origin, Shapes.scale(dir, ability.MaxDistance + ability.WallMargin))
	local wall = self.world.obstacle(origin, reachTip)
	local dist = ability.MaxDistance
	if wall ~= nil then
		dist = math.min(dist, wall - ability.WallMargin)
	end
	dist = math.max(0, dist)
	while dist > 0 do
		local candidate = Shapes.add(origin, Shapes.scale(dir, dist))
		local landed, ok = snapToGround(self, candidate, ability.GroundSnapMaxDrop)
		if ok then
			return landed
		end
		dist -= tech.TeleportSearchStep
	end
	return origin
end

Behaviors.Teleport = function(self: any, cast: any, now: number)
	local ability = cast.ability
	if now < cast.activeAt then
		return
	end
	local origin = self.world.position(cast.key) or cast.origin
	local landing = self:teleportDestination(origin, cast.aim, ability)
	if not move(self, cast, cast.key, landing, cast.aim) then
		landing = origin -- S-04 : lanceur tenu par une autre action (saisie, cinématique) : il ne se téléporte pas
	end
	emit(self, cast, "Teleport", { from = origin, to = landing })
	local backstab = ability.Backstab
	if backstab then
		for _, candidate in Runtime._targets(self, cast.key) do
			local look = self.world.look(candidate.key)
			if
				look
				and Shapes.isBehind(candidate.position, look, landing, backstab.MaxDistance, backstab.MinBackAngleDeg)
			then
				self.api.setBackstab(cast.key, now + backstab.Window, backstab.M1Multiplier)
				emit(self, cast, "Backstab", { duration = backstab.Window })
				break
			end
		end
	end
	finish(self, cast)
end

-- Point visé borné à `maxDist`, au sol (Fracture, Implosion). Sans point : direction × maxDist.
-- S-05 (§3.6 règle 4, aucune capacité `ignoreWalls`) : le point s'arrête au premier obstacle entre le lanceur et
-- lui, reculé de AimWallMargin, comme le point d'arrivée du Pas du Néant (teleportDestination).
function Runtime.aimPoint(self: any, origin: Vec, aim: Vec, point: Vec?, maxDist: number): Vec
	local target = if point then withHeight(point, origin.Y) else Shapes.add(origin, Shapes.scale(aim, maxDist))
	target = Shapes.clampHorizontal(origin, target, maxDist)
	local delta = Geometry.flat(Geometry.sub(target, origin))
	local dist = Geometry.length(delta)
	if dist > 0 then
		local dir = Shapes.scale(delta, 1 / dist)
		local margin = self.tech.AimWallMargin
		local wall = self.world.obstacle(origin, Shapes.add(origin, Shapes.scale(dir, dist + margin)))
		if wall ~= nil then
			target = Shapes.add(origin, Shapes.scale(dir, math.max(0, math.min(dist, wall - margin))))
		end
	end
	return (snapToGround(self, target, self.tech.GroundSearchDepth))
end

-- Fracture (DelayedGroundZone) : marquage visible par tous, rupture unique ; persiste après l'activation.
Behaviors.DelayedGroundZone = function(self: any, cast: any, now: number)
	local ability = cast.ability
	if now < cast.activeAt then
		return
	end
	local center = cast.data.center
	local base = withHeight(center, center.Y - self.tech.RootHeightAboveGround)
	table.insert(self.effects, {
		kind = "Marking",
		owner = cast.key,
		cast = cast,
		ability = ability,
		center = center,
		base = base,
		ruptureAt = cast.activeAt + ability.MarkingDuration,
		activation = cast.activation,
	})
	emit(self, cast, "Marking", { position = base, radius = ability.Hitbox.Radius, duration = ability.MarkingDuration })
	finish(self, cast)
end

-- Rafale Caoutchouc (ChanneledCone) : coups réguliers dans un cône recalculé, rotation bornée du lanceur.
Behaviors.ChanneledCone = function(self: any, cast: any, now: number)
	local ability = cast.ability
	local d = cast.data
	if now < cast.activeAt then
		return
	end
	if d.tick == nil then
		d.tick = 1
		d.dir = cast.aim
		d.lastAt = cast.activeAt
		emit(self, cast, "Channel", { count = ability.TickCount, interval = ability.TickInterval })
	end
	local look = self.world.look(cast.key)
	d.dir = Shapes.turnToward(d.dir, look, ability.CasterTurnRateDeg * math.max(0, now - d.lastAt))
	d.lastAt = now
	local origin = self.world.position(cast.key)
	while origin and d.tick <= ability.TickCount and now >= cast.activeAt + (d.tick - 1) * ability.TickInterval do
		local final = d.tick == ability.TickCount
		local list = {}
		for _, candidate in Runtime._targets(self, cast.key) do
			if Shapes.inCone(origin, d.dir, ability.Hitbox.Range, ability.Hitbox.AngleDeg, candidate.position) then
				table.insert(list, candidate)
			end
		end
		Shapes.sortByDistance(origin, list)
		local activation = {}
		local count = 0
		for _, candidate in list do
			if count >= ability.MaxTargets then
				break
			end
			if self.world.lineOfSight(origin, candidate.key) then
				local spec = Rules.hitSpec(ability, activation, origin, {
					damage = ability.DamagePerTick,
					guardDamage = ability.GuardDamagePerTick,
					reaction = if final then ability.FinalReaction else ability.TickReaction,
					hitStop = if final then ability.FinalHitStop else ability.TickHitStop,
				})
				local result = hit(self, cast, candidate.key, spec)
				if result.outcome ~= "ignored" then
					count += 1
				end
			end
		end
		emit(self, cast, "Tick", { index = d.tick, dir = d.dir })
		d.tick += 1
	end
	if d.tick > ability.TickCount then
		finish(self, cast)
	end
end

-- Effets persistants (projectile, zone, marquage) --------------------------------------------------------------

-- Membres de la zone : dans la sphère ET en ligne de vue du centre (§3.6 règle 4, S-07 de la revue AG-10) ;
-- un membre caché derrière un mur n'est ni attiré, ni frappé, ni maintenu. Les plus proches d'abord.
local function zoneMembers(self: any, eff: any, center: Vec, radius: number, maxTargets: number): { any }
	local list = {}
	for _, candidate in Runtime._targets(self, eff.owner) do
		if Shapes.inSphere(center, radius, candidate.position) and self.world.lineOfSight(center, candidate.key) then
			table.insert(list, candidate)
		end
	end
	Shapes.sortByDistance(center, list)
	while #list > maxTargets do
		table.remove(list)
	end
	return list
end

local function updateOrb(self: any, eff: any, now: number, dt: number)
	local ability = eff.ability
	local cast = eff.cast
	if ability.DespawnOnCasterDeath and not alive(self, eff.owner) then
		emit(self, cast, "ZoneEnd", { despawn = true })
		eff.done = true
		return
	end
	if eff.zone == nil then
		local s = math.min(ability.ProjectileMaxRange, ability.ProjectileSpeed * (now - eff.launchAt))
		local from = Shapes.add(eff.origin, Shapes.scale(eff.dir, eff.traveled))
		local to = Shapes.add(eff.origin, Shapes.scale(eff.dir, s))
		local contact = nil
		local onWall = false
		local wall = self.world.obstacle(from, to)
		if wall ~= nil then
			contact = eff.traveled + wall
			onWall = true
		end
		for _, candidate in Runtime._targets(self, eff.owner) do
			local ok, along = Shapes.lineHit(eff.origin, eff.dir, s, ability.ProjectileRadius, candidate.position)
			if ok and (contact == nil or along < contact) then
				contact = along
				onWall = false
			end
		end
		if contact == nil and s < ability.ProjectileMaxRange then
			eff.traveled = s
			return
		end
		local reach = contact or ability.ProjectileMaxRange
		if onWall then
			-- S-07 : contre un mur, le centre recule du rayon du projectile ; posé sur la surface, il verrait à travers.
			reach = math.max(0, reach - ability.ProjectileRadius)
		end
		local center = Shapes.add(eff.origin, Shapes.scale(eff.dir, reach))
		eff.zone = { center = center, startAt = now, nextTick = 1 }
		emit(self, cast, "Zone", { position = center, radius = ability.ZoneRadius, duration = ability.ZoneDuration })
	end
	local zone = eff.zone
	local t = now - zone.startAt
	if t >= ability.ZoneDuration then
		emit(self, cast, "ZoneEnd", {})
		eff.done = true
		return
	end
	local members = zoneMembers(self, eff, zone.center, ability.ZoneRadius, ability.MaxTargets)
	-- Attraction vers le centre, y compris pour une cible en garde (CA-CHR-003-1).
	for _, member in members do
		local state = self.api.getState(member.key)
		local movable = state ~= "Ragdoll" and state ~= "Cinematic" and state ~= "GettingUp"
		local toCenter = Geometry.flat(Geometry.sub(zone.center, member.position))
		local dist = Geometry.length(toCenter)
		if
			movable
			and dist > ability.PullStopDistance
			and (state ~= "Blocking" or ability.PullAppliesWhileGuarding)
		then
			local step = math.min(ability.PullSpeed * dt, dist - ability.PullStopDistance)
			local dir = Shapes.scale(toCenter, 1 / dist)
			-- S-07 : le pas s'arrête devant un obstacle (demi-largeur du corps comprise), jamais à travers.
			local clearance = CombatConfig.Tech.HurtboxBodyRadius
			local probe = Shapes.add(member.position, Shapes.scale(dir, step + clearance))
			local blocked = self.world.obstacle(member.position, probe)
			if blocked ~= nil then
				step = math.min(step, blocked - clearance)
			end
			if step > 0 then
				-- S-04 : un membre tenu par une action (saisie, saut, cinématique) n'est pas attiré.
				move(self, eff, member.key, Shapes.add(member.position, Shapes.scale(dir, step)), nil)
			end
		end
	end
	-- Coups de zone (IC-10 : garde −GuardDamageOnce une seule fois par cible et par activation). Ligne de vue
	-- déjà vérifiée par zoneMembers.
	while zone.nextTick <= #ability.ZoneTickTimes and t >= ability.ZoneTickTimes[zone.nextTick] do
		local activation = {}
		for _, member in members do
			local spec = Rules.hitSpec(ability, activation, zone.center, {
				damage = ability.DamagePerTick,
				guardDamage = if eff.guardTaken[member.key] then 0 else ability.GuardDamageOnce,
				reaction = { Type = "Stun", Duration = ability.ZoneStunDuration },
				hitStop = ability.TickHitStop,
			})
			local result = self.api.applyHit(eff.owner, member.key, spec)
			if result.blocked or result.guardBroken then
				eff.guardTaken[member.key] = true
			end
			eff.lastHold[member.key] = now
		end
		zone.nextTick += 1
	end
	-- Stun maintenu tant que la cible est dans la zone (renouvelé toutes les ZoneStunRefresh s), sauf en garde.
	for _, member in members do
		local last = eff.lastHold[member.key]
		local state = self.api.getState(member.key)
		if state ~= "Blocking" and (last == nil or now - last >= ability.ZoneStunRefresh) then
			eff.lastHold[member.key] = now
			local hold = { Type = "Stun", Duration = ability.ZoneStunDuration }
			local spec = Rules.catchSpec(ability.Id .. self.tech.HoldSuffix, nil, zone.center, hold, false, false)
			spec.unblockable = false
			spec.blockable = true
			self.api.applyHit(eff.owner, member.key, spec)
		end
	end
end

local function updateMarking(self: any, eff: any, now: number)
	local ability = eff.ability
	if now < eff.ruptureAt then
		return
	end
	local list = {}
	for _, candidate in Runtime._targets(self, eff.owner) do
		if Shapes.inCylinder(eff.base, ability.Hitbox.Radius, ability.Hitbox.Height, candidate.position) then
			table.insert(list, candidate)
		end
	end
	Shapes.sortByDistance(eff.base, list)
	local count = 0
	for _, candidate in list do
		if count >= ability.MaxTargets then
			break
		end
		if self.world.lineOfSight(eff.center, candidate.key) then
			local result =
				self.api.applyHit(eff.owner, candidate.key, Rules.hitSpec(ability, eff.activation, eff.center))
			if result.outcome ~= "ignored" then
				count += 1
			end
		end
	end
	emit(
		self,
		eff.cast,
		"Rupture",
		{ position = eff.base, radius = ability.Hitbox.Radius, crater = ability.GroundImpact == true }
	)
	eff.done = true
end

-- Ultimes (FON-ULT-001) ----------------------------------------------------------------------------------------

local function startCinematic(self: any, cast: any, target: any, now: number)
	local ult = cast.ability
	local d = cast.data
	cast.attackLive = false -- la cinématique termine l'action (setCinematic) : ce n'est pas une interruption
	-- AN-09 : la cible est notée AVANT le premier setCinematic(true). Une panne ensuite (épinglage, par exemple)
	-- passe par abortCast, dont releaseCinematic sort alors les DEUX participants de la cinématique.
	d.target = target
	self.api.setCinematic(cast.key, true, target)
	self.api.setCinematic(target, true, cast.key)
	pin(self, cast, cast.key)
	pin(self, cast, target)
	if cast.done then
		return -- N-03 : action terminée pendant un épinglage (ré-entrance) : ni minuterie ni annonce
	end
	d.cinematicEnd = now + Rules.cinematicDuration(ult)
	d.finalActivation = {}
	emit(self, cast, "UltCinematic", {
		target = target,
		duration = Rules.cinematicDuration(ult),
		position = d.center,
		dir = d.dir,
	})
end

local function endCinematic(self: any, cast: any, now: number)
	local ult = cast.ability
	local d = cast.data
	local target = d.target
	local casterIn = alive(self, cast.key)
	local targetIn = alive(self, target)
	cast.ultResolved = true
	if targetIn then
		local place = d.center
		local casterPos = self.world.position(cast.key)
		if ult.Behavior == "ConeCinematic" and casterPos then
			-- N-01 (revue AG-10 du 22/12/2026, §3.6 règle 4) : la victime est posée devant le point figé au lancement
			-- (cast.origin), jamais devant la position courante du lanceur ; le point s'arrête au premier obstacle,
			-- reculé de AimWallMargin, puis il est posé au sol (aimPoint). Elle n'est jamais posée derrière un mur.
			local front = Shapes.add(cast.origin, Shapes.scale(d.dir, ult.VictimEndOffsetForward))
			place = self:aimPoint(cast.origin, d.dir, front, ult.VictimEndOffsetForward)
		end
		if place then
			move(self, cast, target, place, nil)
		end
		local source = casterPos or place
		if casterIn then
			-- N-02 (b) : la jauge du lanceur est consommée AVANT les dégâts finaux. Une panne après eux (sortie de
			-- cinématique de la cible, par exemple) ne laisse plus une jauge pleine ni un nouvel ultime possible.
			self.api.setAwakening(cast.key, Rules.gaugeAfter("hit"))
			self.api.applyHit(cast.key, target, Rules.finalUltSpec(ult, d.finalActivation, source))
			self.api.setCinematic(target, false, nil, "GettingUp")
		else
			-- E1 : lanceur parti, la cinématique s'arrête ; dégâts appliqués sans crédit, invulnérabilité de relevé.
			self.api.setCinematic(target, false, nil, "Neutral")
			self.api.applyHit(nil, target, Rules.finalUltSpec(ult, d.finalActivation, source))
			self.api.setInvulnerable(target, now + CombatConfig.Ultimate.VictimWakeUpInvulnerability)
		end
	elseif casterIn then
		self.api.setAwakening(cast.key, Rules.gaugeAfter("hit")) -- cible partie : l'ultime est consommé
	end
	if casterIn then
		self.api.setCinematic(cast.key, false, nil, "Neutral")
	end
	emit(self, cast, "UltEnd", { target = target, completed = casterIn and targetIn })
	finish(self, cast)
end

local function ultCandidates(self: any, cast: any): ({ any }, Vec?)
	local ult = cast.ability
	local d = cast.data
	local list = {}
	if self.world.position(cast.key) == nil then
		return list, nil -- lanceur absent
	end
	-- S-01 : Poing Colosse évalué depuis le point figé au lancement (cast.origin), Implosion depuis son centre figé.
	local center = if ult.Behavior == "PointCinematic" then d.center else cast.origin
	for _, candidate in Runtime._targets(self, cast.key) do
		if ultContains(self, cast, candidate.position) and self.world.lineOfSight(center, candidate.key) then
			table.insert(list, candidate)
		end
	end
	Shapes.sortByDistance(center, list)
	return list, center
end

local function evaluateUlt(self: any, cast: any, now: number)
	local ult = cast.ability
	local list, center = ultCandidates(self, cast)
	local caught = nil
	local catchActivation = {}
	local secondaryActivation = {}
	for _, candidate in list do
		if caught == nil then
			-- Conflit A3 : la cible a lancé son ultime AVANT nous et sa hitbox nous contient : seul le sien s'applique.
			local rival = activeUltOf(self, candidate.key)
			local origin = cast.origin -- S-01 : lanceur immobile pendant l'activation, position figée au lancement
			if rival and rival.startAt < cast.startAt and origin and ultContains(self, rival, origin) then
				cast.conflict = true
				cast.ultResolved = true
				self.api.setAwakening(cast.key, Rules.gaugeAfter("conflict"))
				self.api.endAction(cast.key, false)
				emit(self, cast, "UltConflict", { rival = candidate.key })
				finish(self, cast)
				return
			end
			local spec = Rules.catchSpec(ult.Id .. self.tech.CatchSuffix, catchActivation, center, nil, false, true)
			local result = self.api.applyHit(cast.key, candidate.key, spec)
			if cast.done then
				return -- N-03 : action terminée pendant l'applyHit (ré-entrance) : aucune cinématique
			end
			if result.outcome ~= "ignored" then
				caught = candidate.key
				if rival and origin and ultContains(self, rival, origin) then
					rival.conflict = true -- l'autre lanceur retrouve une jauge pleine (A3)
				end
			end
		else
			self.api.applyHit(
				cast.key,
				candidate.key,
				Rules.secondarySpec(ult, secondaryActivation, center, self.tech.SecondarySuffix)
			)
			if cast.done then
				return -- N-03 : idem pour les cibles secondaires
			end
		end
	end
	if caught == nil then
		cast.ultResolved = true
		self.api.setAwakening(cast.key, Rules.gaugeAfter("miss"))
		emit(self, cast, "UltWhiff", { recovery = ult.MissRecovery })
		finish(self, cast)
		return
	end
	startCinematic(self, cast, caught, now)
end

local function ultBehavior(self: any, cast: any, now: number)
	local d = cast.data
	if d.target ~= nil then
		if not alive(self, cast.key) or not alive(self, d.target) or now >= d.cinematicEnd then
			endCinematic(self, cast, now)
		end
		return
	end
	if now >= cast.activeAt then
		evaluateUlt(self, cast, now)
	end
end

Behaviors.ConeCinematic = ultBehavior
Behaviors.PointCinematic = ultBehavior

-- Préparation au lancement (point visé figé, direction) et annonce à tous les clients (RG-ULT-01, ENF-ACC-004).
local function prepare(self: any, cast: any, origin: Vec, intent: Intent)
	local ability = cast.ability
	local d = cast.data
	if ability.Behavior == "DelayedGroundZone" then
		d.center = self:aimPoint(origin, cast.aim, intent.point, ability.TargetPointMaxDistance)
	elseif ability.Behavior == "PointCinematic" then
		-- Point figé au début de l'activation : cible verrouillée (≤ PointMaxDistance, dans le cône de visée),
		-- sinon point visé borné. Le Remote UltimateCast ne porte que `aim` : la cible est déduite côté serveur.
		-- S-05 : une cible hors de vue du lanceur n'est pas verrouillable ; on passe au candidat suivant, sinon le
		-- point droit devant, borné au mur par aimPoint (défaut retenu par AG-00, à confirmer par AG-02 avec I-4).
		local best, bestDist = nil, math.huge
		for _, candidate in Runtime._targets(self, cast.key) do
			local dist = Shapes.flatDistance(origin, candidate.position)
			local inCone = Shapes.inCone(
				origin,
				cast.aim,
				ability.PointMaxDistance,
				CombatConfig.LockOn.ConeDeg,
				candidate.position
			)
			if inCone and dist < bestDist and self.world.lineOfSight(origin, candidate.key) then
				best, bestDist = candidate, dist
			end
		end
		local point = if best then best.position else intent.point
		d.center = self:aimPoint(origin, cast.aim, point, ability.PointMaxDistance)
	elseif ability.Behavior == "ConeCinematic" then
		d.dir = cast.aim
	end
	emit(self, cast, "Cast", {
		aim = cast.aim,
		position = d.center,
		radius = if d.center and ability.Hitbox then ability.Hitbox.Radius else nil,
		activation = ability.Activation,
		ultimate = cast.isUlt,
	})
end

-- API ----------------------------------------------------------------------------------------------------------

-- Intention de capacité ou d'ultime. `slotName` : "Ability1" à "Ability4" ou UltimateSlotName.
-- Retourne ok et un motif de refus (renvoyé au client par IntentResult).
function Runtime.cast(self: any, key: any, slotName: string, intent: Intent): (boolean, string?)
	local config = self.config
	local fighterId = Registry.resolve(self.world.fighterId(key), config)
	if self.invalid[fighterId] then
		return false, "invalid_kit"
	end
	local ability = Registry.slot(Registry.kit(fighterId, config), slotName, config)
	if ability == nil or Behaviors[ability.Behavior] == nil then
		return false, "unknown_slot"
	end
	local isUlt = slotName == config.UltimateSlotName
	local origin, look = self.world.position(key), self.world.look(key)
	if origin == nil or look == nil then
		return false, "no_position"
	end
	local aim = Shapes.flatDir(intent.aim, look)
	if aim == nil then
		return false, "bad_aim"
	end
	local canAir = if isUlt then CombatConfig.Ultimate.CanCastInAir else ability.CanCastInAir == true
	if not canAir and not self.world.grounded(key) then
		return false, "air"
	end
	local spec = Rules.actionSpec(ability, slotName, isUlt, intent.seq)
	local ok, reason = self.api.startAction(key, spec)
	if not ok then
		return false, reason or "refused"
	end
	local now = self.api.now()
	local timeline = Rules.timeline(ability, isUlt)
	self.nextId += 1
	local cast = {
		id = self.nextId,
		key = key,
		slot = slotName,
		isUlt = isUlt,
		ability = ability,
		fighterId = fighterId,
		startAt = now,
		activeAt = now + timeline.startup,
		endAt = Rules.endsAt(now, timeline),
		aim = aim,
		origin = origin,
		activation = {},
		attackLive = true,
		cutAt = nil :: number?,
		pins = {},
		data = {},
		done = false,
	}
	table.insert(self.casts, cast)
	prepare(self, cast, origin, intent)
	return true, nil
end

-- Surveillance de l'action du lanceur (RG-CHR-10) : tant que l'action vit, l'état est AttackActive ou
-- AttackRecovery ; un autre état avant la fin prévue signifie que le combat l'a coupée (coup non bloqué, parade).
local function watch(self: any, cast: any, now: number): string?
	local state = self.api.getState(cast.key)
	if state == nil or state == "Dead" then
		return "caster_down"
	end
	if state == "Cinematic" and cast.data.target == nil then
		return "cinematic" -- pris dans l'ultime d'un autre
	end
	if cast.attackLive then
		if now >= cast.endAt then
			cast.attackLive = false
		elseif state ~= "AttackActive" and state ~= "AttackRecovery" then
			cast.attackLive = false
			cast.cutAt = now
		end
	end
	if Rules.cancels(cast.ability.CancelOnHit, cast.cutAt, cast.activeAt) then
		return "interrupted"
	end
	return nil
end

local function stepCast(self: any, cast: any, now: number)
	local reason = watch(self, cast, now)
	if reason ~= nil and not (cast.isUlt and cast.data.target ~= nil) then
		cancel(self, cast, reason)
	else
		Behaviors[cast.ability.Behavior](self, cast, now)
	end
end

local function stepEffect(self: any, eff: any, now: number, dt: number)
	if eff.kind == "Orb" then
		updateOrb(self, eff, now, dt)
	elseif eff.kind == "Marking" then
		updateMarking(self, eff, now)
	end
end

-- S-06 : une erreur dans une action (comportement ou appel au monde) n'arrête ni les autres actions, ni les effets,
-- et ne laisse personne ancré ni figé en cinématique. L'action est journalisée, ses épinglages rendus, les deux
-- participants d'une cinématique libérés, l'annulation diffusée (le client coupe animation et caméra) ; elle est
-- retirée au même pas. La jauge d'Éveil n'est pas touchée : l'erreur vient du serveur, pas du joueur.
local function abortCast(self: any, cast: any, err: any)
	report(
		self,
		string.format("[Fighters] erreur dans %s (%s) : %s", cast.ability.Id, cast.ability.Behavior, tostring(err))
	)
	cast.done = true
	cast.ultResolved = true
	for key in table.clone(cast.pins) do
		cast.pins[key] = nil
		local ok, failure = pcall(self.world.setPinned, key, false)
		if not ok then
			report(self, "[Fighters] désépinglage impossible : " .. tostring(failure))
		end
	end
	local ok, failure = pcall(releaseCinematic, self, cast)
	if not ok then
		report(self, "[Fighters] sortie de cinématique impossible : " .. tostring(failure))
	end
	pcall(emit, self, cast, "Cancel", { reason = "error" })
end

local function abortEffect(self: any, eff: any, err: any)
	report(self, string.format("[Fighters] erreur dans l'effet %s (%s) : %s", eff.ability.Id, eff.kind, tostring(err)))
	eff.done = true
	pcall(emit, self, eff.cast, "ZoneEnd", { despawn = true })
end

function Runtime.step(self: any)
	local now = self.api.now()
	local dt = if self.lastStep then math.max(0, now - self.lastStep) else 0
	self.lastStep = now
	-- Ordre de lancement (horloge serveur) : l'ultime lancé en premier est évalué en premier à égalité (A3).
	-- Chaque action et chaque effet est isolé (S-06).
	for _, cast in table.clone(self.casts) do
		if not cast.done then
			local ok, err = pcall(stepCast, self, cast, now)
			if not ok then
				abortCast(self, cast, err)
			end
		end
	end
	for _, eff in table.clone(self.effects) do
		if not eff.done then
			local ok, err = pcall(stepEffect, self, eff, now, dt)
			if not ok then
				abortEffect(self, eff, err)
			end
		end
	end
	local keep = {}
	for _, cast in self.casts do
		if not cast.done then
			table.insert(keep, cast)
		end
	end
	self.casts = keep
	local keepEffects = {}
	for _, eff in self.effects do
		if not eff.done then
			table.insert(keepEffects, eff)
		end
	end
	self.effects = keepEffects
end

-- Combattant en cinématique d'ultime (lanceur ou cible) : la fin de round attend (FON-ULT-001 A4, T-011).
function Runtime.inCinematic(self: any, key: any): boolean
	for _, cast in self.casts do
		if
			cast.isUlt
			and not cast.done
			and cast.data.target ~= nil
			and (cast.key == key or cast.data.target == key)
		then
			return true
		end
	end
	return false
end

function Runtime.cinematicCount(self: any): number
	local count = 0
	for _, cast in self.casts do
		if cast.isUlt and not cast.done and cast.data.target ~= nil then
			count += 1
		end
	end
	return count
end

-- Début de round (RG-PVP-01, T-011) ou départ d'un combattant : ses capacités, saisies et cinématiques sont
-- arrêtées (sans toucher à la jauge d'Éveil, conservée), ses orbes et marquages supprimés. Une cinématique arrêtée
-- libère ses DEUX participants (S-06, via cancel) et rend ses épinglages. Comme dans Runtime.step, chaque arrêt
-- est isolé : une erreur sur une action (traitée comme abortCast) n'empêche pas l'arrêt des suivantes ni le
-- retrait des effets ; clearFor ne lève jamais (appelé par T-011 à chaque round).
function Runtime.clearFor(self: any, key: any)
	for _, cast in self.casts do
		local d = cast.data
		if not cast.done and (cast.key == key or d.target == key or d.grabbed == key) then
			cast.ultResolved = true
			local ok, err = pcall(cancel, self, cast, "reset")
			if not ok then
				abortCast(self, cast, err)
			end
		end
	end
	for _, eff in self.effects do
		if not eff.done and eff.owner == key then
			eff.done = true
			local ok, err = pcall(emit, self, eff.cast, "ZoneEnd", { despawn = true })
			if not ok then
				report(self, "[Fighters] fin de zone non diffusée : " .. tostring(err))
			end
		end
	end
end

-- Capacités et effets en cours (tests, débogage).
function Runtime.activeCasts(self: any): { any }
	return self.casts
end

function Runtime.activeEffects(self: any): { any }
	return self.effects
end

return Runtime
