--!strict
-- Combat/Session : orchestration pure du combat d'une instance serveur. Registre des combattants, intentions
-- (M1, lourde, garde, dash, actions de T-010), hitbox serveur, annonces de coup, point d'entrée UNIQUE des dégâts
-- (applyHit), journal, KO, suspicion. Exigences : FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004,
-- alpha-gameplay.md §10 (ordre de résolution). Le monde (temps, positions, ligne de vue, sol, match) est injecté :
-- testable sous Lune. CombatService est l'adaptateur Roblox ; CombatApi publie le contrat (T-010, T-011).

local CombatConfig = require("../Config/Combat")
local DashConfig = require("../Config/Dash")
local SecurityConfig = require("../Config/Security")
local DashRules = require("./DashRules")
local Fighter = require("./Fighter")
local Geometry = require("./Geometry")
local Signal = require("./Signal")

type Vec = Geometry.Vec
type HitSpec = Fighter.HitSpec
type HitResult = Fighter.HitResult

export type Info = { userId: number?, matchId: string? }
export type Deps = {
	now: () -> number,
	position: (key: any) -> Vec?, -- HumanoidRootPart
	look: (key: any) -> Vec?, -- LookVector du HumanoidRootPart
	info: ((key: any) -> Info)?, -- UserId et match (attribut UB_MatchId)
	lineOfSight: ((from: Vec, targetKey: any) -> boolean)?, -- géométrie statique seulement (§3.6 règle 4)
	grounded: ((key: any) -> boolean)?, -- le serveur fait foi pour « aérien »
	log: ((message: string) -> ())?,
}
export type AddOptions = {
	isDummy: boolean?,
	m1Multiplier: number?, -- Fighters.Roster.<Id>.M1DamageMultiplier (borné RG-CHR-05)
	fighterDash: any?, -- Fighters.Kits.<Id>.Dash
}
export type DashClaim = { kind: string, direction: Vec, targetKey: any?, aerial: boolean }
export type DashStart = { kind: string, plan: DashRules.Plan, direction: Vec, refKey: any?, refPosition: Vec? }

local C = CombatConfig
local T = CombatConfig.Tech

local Session = {}
Session.__index = Session

-- Ciblage (hors match : seuls les mannequins, sauf HubPvpEnabled ; en match : même match uniquement).
function Session.canTarget(attacker: Info, target: Info, targetIsDummy: boolean): boolean
	if attacker.matchId ~= target.matchId then
		return false
	end
	if targetIsDummy or attacker.matchId ~= nil then
		return true
	end
	return T.HubPvpEnabled
end

function Session.new(deps: Deps): any
	local log = deps.log or print
	local self = setmetatable({
		deps = deps,
		log = log,
		fighters = {} :: { [any]: any },
		order = {} :: { any },
		journal = {} :: { any },
		ledger = setmetatable({}, { __mode = "k" }) :: any,
		published = {} :: { [any]: { [string]: any } },
		KO = Signal.new("KO", log),
		DamageDealt = Signal.new("DamageDealt", log),
		Parried = Signal.new("Parried", log),
		Suspicion = Signal.new("Suspicion", log),
		Changed = Signal.new("Changed", log),
		Fx = Signal.new("Fx", log),
		Motion = Signal.new("Motion", log),
	}, Session)
	return self
end

local function info(self: any, key: any): Info
	local fn = self.deps.info
	return if fn then fn(key) else {}
end

function Session.add(self: any, key: any, opts: AddOptions?): any
	local now = self.deps.now()
	local f = Fighter.new(key, now, { isDummy = opts and opts.isDummy })
	local m = opts and opts.m1Multiplier
	f.m1Multiplier = if type(m) == "number"
		then math.clamp(m, C.Movement.M1DamageMultiplierMin, C.Movement.M1DamageMultiplierMax)
		else 1
	f.fighterDash = opts and opts.fighterDash
	f.suspicion = 0
	if self.fighters[key] == nil then
		table.insert(self.order, key)
	end
	self.fighters[key] = f
	self.published[key] = {}
	self:_sync(key)
	return f
end

function Session.remove(self: any, key: any)
	self.fighters[key] = nil
	self.published[key] = nil
	local index = table.find(self.order, key)
	if index then
		table.remove(self.order, index)
	end
end

function Session.get(self: any, key: any): any
	return self.fighters[key]
end

function Session.isTarget(self: any, attackerKey: any, targetKey: any): boolean
	local target = self.fighters[targetKey]
	if target == nil or attackerKey == targetKey then
		return false
	end
	return Session.canTarget(info(self, attackerKey), info(self, targetKey), target.isDummy)
end

-- Publication des valeurs répliquées (attributs) : un champ n'est émis que s'il change.
local function round(value: number, step: number): number
	return math.floor(value / step + T.Half) * step
end

function Session._sync(self: any, key: any)
	local f = self.fighters[key]
	local cache = self.published[key]
	if f == nil or cache == nil then
		return
	end
	local function put(field: string, value: any)
		if cache[field] ~= value then
			cache[field] = value
			self.Changed:Fire(key, field, value)
		end
	end
	put("State", f.state)
	put("Hp", f.hp)
	put("Guard", round(f.guard, T.GuardAttributeStep))
	put("Awakening", round(f.awakening, T.AwakeningAttributeStep))
	put("DashLockEnd", if f.dashLockEnd == Fighter.NEVER then 0 else f.dashLockEnd)
	put("AirDashUsed", f.airDashUsed)
	for cooldownKey, endsAt in f.cooldowns do
		put("Cooldown:" .. cooldownKey, endsAt)
	end
end

function Session._syncAll(self: any)
	for _, key in self.order do
		self:_sync(key)
	end
end

function Session._suspect(self: any, key: any, reason: string)
	local f = self.fighters[key]
	local category = T.SuspicionReasons[reason]
	if f == nil or category == nil then
		return
	end
	local points = SecurityConfig.Points[category] or 0
	f.suspicion += points
	self.Suspicion:Fire(key, category, points, reason)
end

local function flatDirection(from: Vec?, to: Vec?, fallback: Vec?): Vec?
	if from and to then
		local dir = Geometry.unit(Geometry.flat(Geometry.sub(to, from)))
		if dir then
			return dir
		end
	end
	return if fallback then Geometry.unit(Geometry.flat(fallback)) else nil
end

local function opposite(v: Vec?): Vec?
	return if v then Geometry.vec(-v.X, -v.Y, -v.Z) else nil
end

-- Événements propres à un combattant (retour de Fighter.update, tryM1, startDash...).
function Session._events(self: any, key: any, events: { any })
	for _, e in events do
		if e.type == "AttackStarted" then
			self.Fx:Fire(key, "AttackStarted", { kind = e.kind, step = e.step, seq = e.seq, momentum = e.momentum })
		elseif e.type == "Released" then
			local pos = self.deps.position(key)
			local fromPos = if e.from ~= nil then self.deps.position(e.from) else nil
			local away = flatDirection(fromPos, pos, opposite(self.deps.look(key)))
			self.Motion:Fire(key, {
				kind = "Release",
				direction = away,
				distance = C.AntiCombo.ReleasePushDistance,
				duration = C.AntiCombo.ReleasePushDuration,
			})
			self.Fx:Fire(key, "Release", { position = pos })
		elseif e.type == "DashEnded" then
			self.Fx:Fire(key, "DashEnded", { kind = e.kind, interrupted = e.interrupted })
		elseif e.type == "InvalidTransition" then
			-- TA-ETAT-2 : assertion serveur journalisée.
			self.log(string.format("[Combat] transition hors diagramme %s -> %s", tostring(e.from), tostring(e.to)))
		end
	end
end

local function ignoredResult(reason: string, spec: any, hp: number): HitResult
	return {
		outcome = "ignored",
		reason = reason,
		base = if type(spec) == "table" and type(spec.damage) == "number" then spec.damage else 0,
		final = 0,
		prevented = 0,
		blocked = false,
		guardBroken = false,
		knockback = nil,
		flinch = false,
		ragdoll = false,
		hitStop = 0,
		ko = false,
		killer = nil,
		assists = {},
		hpAfter = hp,
		events = {},
	}
end

local function validSpec(spec: any): boolean
	if type(spec) ~= "table" or type(spec.attackId) ~= "string" then
		return false
	end
	local damage = spec.damage
	return type(damage) == "number" and damage == damage and damage >= 0 and damage < math.huge
end

local function writeJournal(self: any, attackerKey: any?, targetKey: any, spec: HitSpec, result: HitResult, now: number)
	local targetInfo = info(self, targetKey)
	local sourceInfo = if attackerKey ~= nil then info(self, attackerKey) else {}
	table.insert(self.journal, {
		matchId = targetInfo.matchId,
		t = now,
		sourceUserId = sourceInfo.userId,
		targetUserId = targetInfo.userId,
		attackId = spec.attackId,
		base = result.base,
		final = result.final,
		blocked = result.blocked,
		prevented = result.prevented,
		targetHpAfter = result.hpAfter,
		outcome = result.outcome,
	})
	if #self.journal > T.JournalMax then
		table.remove(self.journal, 1)
	end
end

-- POINT D'ENTRÉE UNIQUE DES DÉGÂTS (critère 3 de T-009). `attackerKey` nil = environnement.
-- Dédoublonnage « une fois par activation » si spec.activationId est une table. Garde de face calculée ici
-- si spec.fromFront est absent (source = spec.sourcePosition, sinon l'attaquant).
function Session.applyHit(self: any, attackerKey: any?, targetKey: any, spec: HitSpec): HitResult
	local target = self.fighters[targetKey]
	if not validSpec(spec) then
		return ignoredResult("invalid_spec", spec, if target then target.hp else 0)
	end
	if target == nil then
		return ignoredResult("unknown_target", spec, 0)
	end
	local attacker = if attackerKey ~= nil then self.fighters[attackerKey] else nil
	if attackerKey ~= nil and attackerKey == targetKey then
		return ignoredResult("self", spec, target.hp)
	end
	if attacker and not self:isTarget(attackerKey, targetKey) then
		return ignoredResult("not_target", spec, target.hp)
	end
	local activation = spec.activationId
	local seen = if type(activation) == "table" then self.ledger[activation] else nil
	if seen and seen[targetKey] then
		return ignoredResult("already_hit", spec, target.hp)
	end

	local now = self.deps.now()
	self:_events(targetKey, Fighter.update(target, now))
	if attacker then
		self:_events(attackerKey, Fighter.update(attacker, now))
	end

	local hit = table.clone(spec) :: any
	local targetPos = self.deps.position(targetKey)
	local sourcePos = spec.sourcePosition or (if attackerKey ~= nil then self.deps.position(attackerKey) else nil)
	if hit.fromFront == nil then
		local targetLook = self.deps.look(targetKey)
		hit.fromFront = if targetPos
				and targetLook
				and sourcePos
			then Geometry.isFront(targetPos, targetLook, sourcePos)
			else true
	end

	local result = Fighter.receiveHit(attacker, target, hit, now)
	self:_events(targetKey, result.events)
	if result.outcome == "ignored" then
		return result
	end
	if type(activation) == "table" then
		local set = self.ledger[activation] or {}
		set[targetKey] = true
		self.ledger[activation] = set
	end

	writeJournal(self, attackerKey, targetKey, hit, result, now)
	local away = flatDirection(sourcePos, targetPos, opposite(self.deps.look(targetKey)))
	local fxData = {
		attackId = hit.attackId,
		source = attackerKey,
		position = targetPos,
		hitStop = result.hitStop,
		fromFront = hit.fromFront,
		final = result.final,
	}
	if result.outcome == "parried" then
		self.Fx:Fire(targetKey, "Parry", fxData)
		self.Parried:Fire(targetKey, attackerKey)
	elseif result.outcome == "blocked" and not result.guardBroken then
		self.Fx:Fire(targetKey, "Blocked", fxData)
		self.Motion:Fire(targetKey, {
			kind = "Pushback",
			direction = away,
			distance = C.Guard.PushbackStuds,
			duration = C.Guard.PushbackDuration,
		})
	elseif result.guardBroken then
		self.Fx:Fire(targetKey, "GuardBreak", fxData)
	elseif hit.environmental then
		self.Fx:Fire(targetKey, "WallImpact", fxData)
	else
		local heavy = result.knockback ~= nil or result.ragdoll or (hit.hitStop or 0) > C.M1.HitStop
		self.Fx:Fire(targetKey, if heavy then "HitHeavy" else "Hit", fxData)
	end
	if result.knockback then
		self.Motion:Fire(targetKey, {
			kind = "Knockback",
			direction = away,
			distance = result.knockback.distance,
			duration = result.knockback.duration,
			launchHeight = result.knockback.launchHeight,
			knockbackId = target.knockbackId,
			attackerKey = attackerKey,
		})
	end
	self.DamageDealt:Fire(attackerKey, targetKey, result.final, {
		attackId = hit.attackId,
		base = result.base,
		prevented = result.prevented,
		blocked = result.blocked,
		outcome = result.outcome,
		hpAfter = result.hpAfter,
	})
	if result.ko then
		self.Fx:Fire(targetKey, "KO", fxData)
		self.KO:Fire(targetKey, result.killer, result.assists)
	end
	self:_sync(targetKey)
	if attackerKey ~= nil then
		self:_sync(attackerKey)
	end
	return result
end

-- Impact de mur pendant un knockback (RG-CBT-09) : 2 dégâts crédités à l'attaquant, une fois par knockback.
function Session.wallImpact(self: any, attackerKey: any?, targetKey: any, knockbackId: number): HitResult?
	local target = self.fighters[targetKey]
	if target == nil or not Fighter.claimWallImpact(target, knockbackId) then
		return nil
	end
	local attacker = if attackerKey ~= nil and self.fighters[attackerKey] then attackerKey else nil
	return self:applyHit(attacker, targetKey, {
		attackId = "WallImpact",
		damage = C.Reactions.WallImpactDamage,
		environmental = true,
		unblockable = true,
	})
end

-- KO hors coup (chute, Humanoid tué par l'environnement) : crédit RG-CBT-14 depuis l'historique.
function Session.environmentalKO(self: any, key: any): boolean
	local f = self.fighters[key]
	if f == nil or f.state == "Dead" then
		return false
	end
	local now = self.deps.now()
	local hpBefore = f.hp
	local killer, assists, events = Fighter.kill(f, now)
	self:_events(key, events)
	local targetInfo = info(self, key)
	table.insert(self.journal, {
		matchId = targetInfo.matchId,
		t = now,
		targetUserId = targetInfo.userId,
		attackId = "Environment",
		base = hpBefore,
		final = hpBefore,
		blocked = false,
		prevented = 0,
		targetHpAfter = 0,
		outcome = "ko",
	})
	self.KO:Fire(key, killer, assists)
	self:_sync(key)
	return true
end

-- Cible la plus proche (frappe d'élan §4.2 règle 2) : distance horizontale, ou nil.
function Session._nearestTargetDistance(self: any, key: any): number?
	local origin = self.deps.position(key)
	if origin == nil then
		return nil
	end
	local best = nil
	for _, other in self.order do
		if other ~= key and self:isTarget(key, other) then
			local pos = self.deps.position(other)
			if pos then
				local d = Geometry.length(Geometry.flat(Geometry.sub(pos, origin)))
				if best == nil or d < best then
					best = d
				end
			end
		end
	end
	return best
end

function Session.intentM1(self: any, key: any, seq: number): (boolean, string?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown"
	end
	local now = self.deps.now()
	local momentum = false
	if now <= f.momentumUntil then
		local d = self:_nearestTargetDistance(key)
		momentum = d ~= nil and d <= DashConfig.Offensive.MomentumStrikeMaxDistance
	end
	local ok, reason, events = Fighter.tryM1(f, now, seq, momentum)
	self:_events(key, events)
	if not ok and reason == "m1_interval" then
		self:_suspect(key, "m1_interval") -- TA-CBT-001-3
	end
	self:_sync(key)
	return ok, reason
end

function Session.intentHeavy(self: any, key: any, seq: number): (boolean, string?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown"
	end
	local ok, reason, events = Fighter.tryHeavy(f, self.deps.now(), seq)
	self:_events(key, events)
	if ok then
		self.Fx:Fire(key, "HeavyCharge", { seq = seq })
	end
	self:_sync(key)
	return ok, reason
end

-- `latency` : latence aller estimée (s), bornée par Fighter (Parry.LatencyCompensationMax).
function Session.intentBlock(self: any, key: any, active: boolean, latency: number?): (boolean, string?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown"
	end
	local ok, reason, events = Fighter.setBlock(f, self.deps.now(), active, latency)
	self:_events(key, events)
	self:_sync(key)
	return ok, reason
end

-- Hitbox de l'attaque de base en cours (M1, lourde) : vérifiée par le serveur (§3.6 règles 2 à 4).
local function inHitbox(attack: any, origin: Vec, look: Vec, targetPos: Vec): boolean
	local margin = C.Hitbox.HurtboxMargin + T.HurtboxBodyRadius
	return Geometry.boxContains(origin, look, attack.hitbox, targetPos, margin)
end

local function hasSight(self: any, attack: any, origin: Vec, look: Vec, targetKey: any): boolean
	local los = self.deps.lineOfSight
	if los == nil then
		return true
	end
	return los(Geometry.boxCenter(origin, look, attack.hitbox), targetKey)
end

function Session._evaluate(self: any, key: any, f: any, now: number)
	local a = f.attack
	local origin, look = self.deps.position(key), self.deps.look(key)
	if origin == nil or look == nil then
		return
	end
	local candidates = {}
	for _, other in self.order do
		if other ~= key and not a.hit[other] and self:isTarget(key, other) then
			local pos = self.deps.position(other)
			if pos and inHitbox(a, origin, look, pos) then
				table.insert(candidates, { key = other, position = pos })
			end
		end
	end
	for _, candidate in Geometry.selectTargets(origin, candidates, a.hit, a.hitCount, a.maxTargets) do
		if f.attack ~= a or not Fighter.isAttackLive(f, now) then
			break -- parade ou interruption de l'attaquant pendant la résolution
		end
		if hasSight(self, a, origin, look, candidate.key) then
			local spec = Fighter.hitSpecFor(a, f.m1Multiplier)
			spec.sourcePosition = origin
			local result = self:applyHit(key, candidate.key, spec)
			if result.outcome ~= "ignored" then
				Fighter.registerTarget(a, candidate.key)
			end
		end
	end
end

-- Pas de simulation serveur (§10) : minuteurs de tous les combattants, puis hitboxes actives.
function Session.step(self: any)
	local now = self.deps.now()
	for _, key in table.clone(self.order) do
		local f = self.fighters[key]
		if f then
			self:_events(key, Fighter.update(f, now))
		end
	end
	for _, key in table.clone(self.order) do
		local f = self.fighters[key]
		if f and f.attack and f.attack.hitbox and Fighter.isAttackLive(f, now) then
			self:_evaluate(key, f, now)
		end
	end
	self:_syncAll()
end

-- Annonce de coup du client (CombatHitClaim, RG-CBT-12) : attaque `seq` active (avec un délai de grâce borné
-- par la latence), cible valide, pas encore touchée, distance, hauteur, angle et ligne de vue vérifiés.
function Session.claimHit(self: any, key: any, seq: number, targetKey: any, latency: number?): (boolean, string?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown"
	end
	local now = self.deps.now()
	self:_events(key, Fighter.update(f, now))
	local a = f.attack
	if a == nil or a.seq ~= seq or a.hitbox == nil then
		return false, "no_attack"
	end
	local grace = math.clamp(latency or 0, 0, T.ClaimLateGrace)
	local live = Fighter.isAttackLive(f, now) or (a.phase == "Recovery" and now <= a.activeEnd + grace)
	if not live then
		return false, "not_active"
	end
	if self.fighters[targetKey] == nil then
		return false, "unknown_target"
	end
	if not self:isTarget(key, targetKey) then
		return false, "not_target"
	end
	if a.hit[targetKey] then
		return false, "already_hit"
	end
	if a.hitCount >= a.maxTargets then
		return false, "max_targets"
	end
	local origin, look, targetPos = self.deps.position(key), self.deps.look(key), self.deps.position(targetKey)
	if origin == nil or look == nil or targetPos == nil then
		return false, "no_position"
	end
	local ok, why =
		Geometry.checkClaim({ attackerPos = origin, attackerLook = look, targetPos = targetPos, range = a.range })
	if not ok then
		local reason = "claim_" .. tostring(why)
		self:_suspect(key, reason)
		return false, reason
	end
	if not hasSight(self, a, origin, look, targetKey) then
		self:_suspect(key, "claim_sight")
		return false, "claim_sight"
	end
	local spec = Fighter.hitSpecFor(a, f.m1Multiplier)
	spec.sourcePosition = origin
	local result = self:applyHit(key, targetKey, spec)
	if result.outcome == "ignored" then
		return false, result.reason
	end
	Fighter.registerTarget(a, targetKey)
	return true, nil
end

-- Intention de dash (FON-DSH-001 à 004) : cible de référence, reclassification serveur (± tolérance),
-- acceptation, plan (distance, durée, invulnérabilité). Le déplacement est fait par DashService.
function Session.intentDash(self: any, key: any, claim: DashClaim): (boolean, string?, DashStart?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown", nil
	end
	local now = self.deps.now()
	self:_events(key, Fighter.update(f, now))
	local origin, look = self.deps.position(key), self.deps.look(key)
	if origin == nil or look == nil then
		return false, "no_position", nil
	end
	local aerial = claim.aerial
	if self.deps.grounded then
		aerial = not self.deps.grounded(key)
	end
	local candidates = {}
	for _, other in self.order do
		if other ~= key and self:isTarget(key, other) then
			local pos = self.deps.position(other)
			if pos then
				table.insert(candidates, { key = other, position = pos })
			end
		end
	end
	local locked = if claim.targetKey ~= nil and self:isTarget(key, claim.targetKey) then claim.targetKey else nil
	local ref = DashRules.pickRefTarget(origin, look, candidates, locked)
	local refDir = if ref then Geometry.sub(ref.position, origin) else nil
	local _, theta, direction = DashRules.classifyDash(claim.direction, look, refDir)
	local kind = DashRules.serverResolve(claim.kind, theta)
	local ok, reason = DashRules.canDash(f, now, kind, aerial)
	if not ok then
		return false, reason, nil
	end
	local plan = DashRules.plan(kind, f.fighterDash, aerial)
	self:_events(key, Fighter.startDash(f, now, kind, plan.duration, plan.invulnerability, aerial))
	self.Fx:Fire(key, "DashStarted", { kind = kind, aerial = aerial })
	self:_sync(key)
	return true,
		nil,
		{
			kind = kind,
			plan = plan,
			direction = direction,
			refKey = if ref then ref.key else nil,
			refPosition = if ref then ref.position else nil,
		}
end

-- Contrôle de fin de dash (§4.1 règle 6, E2) : true si le déplacement est conforme ; sinon suspicion.
function Session.reportDashEnd(self: any, key: any, displacement: number, plannedDistance: number): boolean
	if displacement <= DashRules.maxDisplacement(plannedDistance) then
		return true
	end
	self:_suspect(key, "dash_distance")
	return false
end

function Session.land(self: any, key: any)
	local f = self.fighters[key]
	if f then
		Fighter.land(f)
		self:_sync(key)
	end
end

-- Match et cérémonies (contrat T-011).
function Session.setEnabled(self: any, key: any, enabled: boolean)
	local f = self.fighters[key]
	if f then
		self:_events(key, Fighter.setEnabled(f, enabled, self.deps.now()))
		self:_sync(key)
	end
end

function Session.reset(self: any, key: any, keepAwakening: boolean)
	local f = self.fighters[key]
	if f then
		Fighter.reset(f, self.deps.now(), keepAwakening)
		self:_sync(key)
	end
end

-- Actions de T-010 (capacités, ultime) : état et cooldown vérifiés ici (RG-CHR-07).
function Session.canAct(self: any, key: any, action: string): (boolean, string?)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown"
	end
	return Fighter.canAct(f, self.deps.now(), action)
end

function Session.startAction(self: any, key: any, spec: Fighter.ActionSpec): (boolean, string?, any)
	local f = self.fighters[key]
	if f == nil then
		return false, "unknown", nil
	end
	local now = self.deps.now()
	self:_events(key, Fighter.update(f, now))
	local ok, reason, attack, events = Fighter.startAction(f, now, spec)
	self:_events(key, events)
	self:_sync(key)
	return ok, reason, attack
end

function Session.endAction(self: any, key: any, interrupted: boolean)
	local f = self.fighters[key]
	if f then
		self:_events(key, Fighter.endAction(f, self.deps.now(), interrupted))
		self:_sync(key)
	end
end

function Session.setCinematic(self: any, key: any, active: boolean, partner: any?, exitState: string?)
	local f = self.fighters[key]
	if f then
		self:_events(key, Fighter.setCinematic(f, self.deps.now(), active, partner, exitState))
		self:_sync(key)
	end
end

function Session.setAwakening(self: any, key: any, value: number)
	local f = self.fighters[key]
	if f then
		Fighter.setAwakening(f, value)
		self:_sync(key)
	end
end

function Session.setBackstab(self: any, key: any, untilT: number, multiplier: number)
	local f = self.fighters[key]
	if f then
		Fighter.setBackstab(f, untilT, multiplier)
	end
end

-- Invulnérabilité posée par une capacité (fin d'ultime, téléportation) : instant de fin, temps serveur.
function Session.setInvulnerable(self: any, key: any, untilT: number)
	local f = self.fighters[key]
	if f then
		f.invulnerableUntil = math.max(f.invulnerableUntil, untilT)
	end
end

-- Journal des dégâts (FON-CBT-007 règle 2), filtré par match si `matchId` est donné.
function Session.getJournal(self: any, matchId: string?): { any }
	if matchId == nil then
		return table.clone(self.journal)
	end
	local out = {}
	for _, entry in self.journal do
		if entry.matchId == matchId then
			table.insert(out, entry)
		end
	end
	return out
end

return Session
