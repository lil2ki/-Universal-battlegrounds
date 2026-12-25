--!strict
-- Combat/Fighter : état serveur d'un combattant et règles du combat de base, en logique pure (testée sous Lune).
-- Exigences : FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004 (partie état), alpha-gameplay.md §2 à §4 et §10.
-- Le temps `now` est injecté (secondes, horloge serveur). Aucune valeur en dur : Config/Combat et Config/Dash.
-- Les fonctions renvoient des événements ({ type = ... }) que le service traduit en effets Roblox.
-- Un seul état principal à la fois (TA-ETAT-2) : toute écriture passe par setState, qui vérifie la transition.

local CombatConfig = require("../Config/Combat")
local Credit = require("./Credit")
local DashConfig = require("../Config/Dash")
local Damage = require("./Damage")
local FighterState = require("../FighterState")

type State = FighterState.State

export type Reaction = {
	Type: string, -- "Stun" | "Knockback" | "Ragdoll" | "None"
	Duration: number?,
	Distance: number?,
	StunAfter: number?,
	KnockbackDistance: number?, -- Ragdoll précédé d'un knockback (finisher M1)
	KnockbackDuration: number?,
	LaunchHeight: number?,
}

-- Description d'un coup : point d'entrée unique applyHit (CombatApi). Champs absents = valeur par défaut.
export type HitSpec = {
	attackId: string,
	damage: number,
	multiplier: number?, -- M1DamageMultiplier, Backstab
	guardDamage: number?, -- défaut Guard.DamageAbility
	blockable: boolean?, -- défaut true
	parryable: boolean?, -- défaut false
	unblockable: boolean?, -- ignore la garde (saisies, ultimes)
	breaksGuard: boolean?, -- lourde : garde brisée sur une cible en garde de face
	knockbackOnGuardBreak: boolean?,
	isGrab: boolean?,
	isUltimate: boolean?,
	environmental: boolean?, -- dégâts sans réaction ni parade ni garde (impact de mur)
	countsAsHit: boolean?, -- défaut true (anti-combo)
	reaction: Reaction?,
	hitStop: number?,
	fromFront: boolean?, -- calculé par le service à partir des positions
	sourcePosition: any?, -- source du coup pour la garde de face (projectile, centre de zone) ; défaut : attaquant
	activationId: any?, -- dédoublonnage « une fois par activation » (table recommandée)
}

-- Action générique (capacité, ultime : T-010) démarrée par Fighter.startAction. Durées en secondes (Config).
export type ActionSpec = {
	action: string?, -- "Ability" (défaut) ou "Ultimate" : ligne de FighterState vérifiée
	kind: string?, -- libellé de l'attaque (défaut : action)
	seq: number?,
	startup: number, -- activation (Activation)
	active: number,
	recovery: number,
	maxTargets: number?,
	cooldownKey: string?,
	cooldown: number?, -- démarré à la fin, ou à l'interruption (RG-CHR-09)
	cancelOnHit: string?, -- "Activation" (défaut), "Whole" ou "None" (RG-CHR-10)
}

export type HitResult = {
	outcome: string, -- "ignored" | "parried" | "blocked" | "guardBreak" | "hit"
	reason: string?,
	base: number,
	final: number,
	prevented: number,
	blocked: boolean,
	guardBroken: boolean,
	knockback: { distance: number, duration: number, launchHeight: number? }?,
	flinch: boolean,
	ragdoll: boolean,
	hitStop: number,
	ko: boolean,
	killer: any,
	assists: { any },
	hpAfter: number,
	events: { any },
}

local C = CombatConfig
local NEVER = -math.huge
local HALF = C.Tech.Half

local Fighter = {}
Fighter.NEVER = NEVER

local function emit(events: { any }?, event: any)
	if events then
		table.insert(events, event)
	end
end

function Fighter.new(key: any, now: number, opts: { isDummy: boolean? }?): any
	local f = {
		key = key,
		isDummy = (opts and opts.isDummy) == true,
		enabled = true,
		awakening = 0,
		history = {},
	}
	Fighter.reset(f, now, true)
	f.awakening = 0
	return f
end

-- Remise à neuf (début de round RG-PVP-01, réapparition) : PV, garde, cooldowns, drapeaux, compteurs.
-- La jauge d'Éveil est conservée si keepAwakening (RG-CBT-22).
function Fighter.reset(f: any, now: number, keepAwakening: boolean)
	f.state = "Neutral" :: State
	f.sub = nil
	f.stateEnd = nil
	f.after = nil
	f.attack = nil
	f.pendingM1 = nil
	f.dash = nil
	f.hp = C.Health.Max
	f.guard = C.Guard.Max
	f.guardBroken = false
	f.guardAt = now
	f.lastBlockedHitAt = NEVER
	f.blockHeld = false
	f.blockStart = NEVER
	f.invulnerableUntil = NEVER
	f.ungrabbableUntil = NEVER
	f.antiRagdollUntil = NEVER
	f.parryLockoutUntil = NEVER
	f.guardPresses = {} -- appuis de garde de la fenêtre glissante (IC-11, §3.4 règle 4), effacés au début de round
	f.m1EndLagUntil = NEVER
	f.backstabUntil = NEVER
	f.backstabMultiplier = 1
	f.momentumUntil = NEVER
	f.airDashUsed = false
	f.airDashes = 0
	f.dashLockEnd = NEVER
	f.cooldowns = {}
	-- lastPressAt : dernier appui M1 reçu, quel que soit son sort (§3.1 règle 1) ; effacé au début de round (§7 point 1).
	f.m1 = { lastStartAt = NEVER, lastRecoveryEnd = NEVER, chain = 0, lastLanded = false, lastPressAt = NEVER }
	f.combo = { hits = 0, locked = 0, lockedSince = nil, freeSince = now }
	f.lastAttacker = nil
	f.history = {}
	f.hitStopStamp = nil
	f.cinematicWith = nil
	f.knockbackId = 0
	f.wallHitId = 0
	if not keepAwakening then
		f.awakening = 0
	end
end

-- Temps verrouillé cumulé à l'instant t (sans double compte des stuns qui se chevauchent : un seul état).
function Fighter.lockedTime(f: any, t: number): number
	local running = if f.combo.lockedSince then t - f.combo.lockedSince else 0
	return f.combo.locked + running
end

-- Pause anti-combo (§3.8 règle 1) : PauseReset secondes hors stun, knockback et ragdoll remettent à 0.
local function refreshCombo(f: any, t: number)
	local combo = f.combo
	if combo.lockedSince == nil and combo.freeSince ~= nil and t - combo.freeSince >= C.AntiCombo.PauseReset then
		combo.hits = 0
		combo.locked = 0
	end
end

local function setState(f: any, state: State, t: number, events: { any }?, sub: string?)
	local from = f.state
	if from ~= state and not FighterState.canTransition(from, state) then
		emit(events, { type = "InvalidTransition", from = from, to = state, at = t })
	end
	local wasLocked = FighterState.Locked[from] == true
	local isLocked = FighterState.Locked[state] == true
	if wasLocked and not isLocked then
		f.combo.locked += t - (f.combo.lockedSince or t)
		f.combo.lockedSince = nil
		f.combo.freeSince = t
	elseif isLocked and not wasLocked then
		refreshCombo(f, t)
		f.combo.lockedSince = t
		f.combo.freeSince = nil
	end
	f.state = state
	f.sub = sub
	if state ~= "Stunned" and state ~= "Ragdoll" and state ~= "GettingUp" and state ~= "Dashing" then
		f.stateEnd = nil
	end
	if state ~= "Stunned" then
		f.after = nil
	end
	emit(events, { type = "State", from = from, to = state, sub = sub, at = t })
	-- Garde maintenue pendant une action : elle se lève au retour en Neutre, sans fenêtre de parade.
	if state == "Neutral" and f.blockHeld and f.enabled then
		f.blockStart = NEVER
		setState(f, "Blocking", t, events)
	end
end

local function startCooldown(f: any, key: string, t: number, duration: number, events: { any }?)
	f.cooldowns[key] = t + duration
	emit(events, { type = "Cooldown", key = key, endsAt = t + duration })
end

function Fighter.cooldownEnd(f: any, key: string): number
	return f.cooldowns[key] or NEVER
end

-- Fin d'une attaque (complète ou interrompue). `keepState` : ne pas toucher à l'état principal.
local function finishAttack(f: any, t: number, interrupted: boolean, keepState: boolean, events: { any }?)
	local a = f.attack
	if a == nil then
		return
	end
	f.attack = nil
	if a.cooldownKey and a.cooldown and (not interrupted or C.Abilities.CooldownStartsOnInterrupt) then
		startCooldown(f, a.cooldownKey, t, a.cooldown, events)
	end
	if a.kind == "M1" then
		if interrupted then
			f.m1.chain = 0
			f.pendingM1 = nil
		else
			f.m1.lastRecoveryEnd = t
			f.m1.lastLanded = a.landed
			if a.step >= C.M1.HitCount then
				f.m1EndLagUntil = t + C.M1.EndLag
			end
		end
	end
	emit(events, { type = "AttackEnded", kind = a.kind, seq = a.seq, interrupted = interrupted, at = t })
	if keepState then
		return
	end
	-- Appui mémorisé (§2.3) : exécuté à la fin normale de la récupération si le M1 y est acceptable (EndLag passé,
	-- ServerMinInterval depuis le début du coup précédent). Sinon, abandon silencieux : aucun coup, refus ni point (V-02).
	-- Son début nominal est la fin nominale du coup qui s'achève (V-04).
	local pending = f.pendingM1
	f.pendingM1 = nil
	if
		not interrupted
		and pending ~= nil
		and t >= f.m1EndLagUntil
		and t - f.m1.lastStartAt >= C.M1.ServerMinInterval
	then
		Fighter._startM1(f, t, pending.seq, false, events, a.nominalRecoveryEnd)
		return
	end
	setState(f, "Neutral", t, events)
end

local function endDash(f: any, t: number, interrupted: boolean, events: { any }?)
	local d = f.dash
	if d == nil then
		return
	end
	f.dash = nil
	startCooldown(f, DashConfig.Tech.CooldownKeyPrefix .. d.kind, t, DashConfig[d.kind].Cooldown, events)
	f.dashLockEnd = t + DashConfig.GlobalLock
	if d.kind == "Offensive" and not interrupted then
		f.momentumUntil = t + DashConfig.Offensive.MomentumStrikeWindow
	end
	emit(events, { type = "DashEnded", kind = d.kind, interrupted = interrupted, at = t, lockEnd = f.dashLockEnd })
	if not interrupted then
		setState(f, "Neutral", t, events)
	end
end

local function release(f: any, t: number, events: { any }?)
	-- Libération RG-CBT-18 : la réaction s'arrête, invulnérable et insaisissable, compteurs à 0.
	-- Depuis un ragdoll, le relevé reste obligatoire (diagramme 10.0.3) : Ragdoll -> GettingUp -> Neutral.
	f.after = nil
	if f.state == "Ragdoll" then
		f.stateEnd = t + C.Reactions.WakeUpDuration
		setState(f, "GettingUp", t, events)
	else
		f.stateEnd = nil
		setState(f, "Neutral", t, events)
	end
	f.combo.hits = 0
	f.combo.locked = 0
	f.invulnerableUntil = math.max(f.invulnerableUntil, t + C.AntiCombo.ReleaseInvulnerability)
	f.ungrabbableUntil = math.max(f.ungrabbableUntil, t + C.AntiCombo.ReleaseInvulnerability)
	emit(events, { type = "Released", from = f.lastAttacker, at = t })
end

local function onStateEnd(f: any, t: number, events: { any }?)
	local state = f.state
	if state == "Stunned" then
		if f.sub == "Knockback" and f.after ~= nil then
			local after = f.after
			f.after = nil
			if after.kind == "Ragdoll" then
				f.stateEnd = t + after.duration
				setState(f, "Ragdoll", t, events)
				return
			elseif after.duration > 0 then
				f.stateEnd = t + after.duration
				setState(f, "Stunned", t, events, "Stun")
				return
			end
		end
		if f.sub == "GuardBreak" then
			f.guardBroken = false
			f.guard = C.Guard.RestoreAfterBreak
			f.guardAt = t
			emit(events, { type = "GuardRestored", at = t })
		end
		setState(f, "Neutral", t, events)
	elseif state == "Ragdoll" then
		f.stateEnd = t + C.Reactions.WakeUpDuration
		setState(f, "GettingUp", t, events)
	elseif state == "GettingUp" then
		f.invulnerableUntil = math.max(f.invulnerableUntil, t + C.Reactions.WakeUpInvulnerability)
		f.antiRagdollUntil = t + C.Reactions.AntiReRagdollWindow
		setState(f, "Neutral", t, events)
	elseif state == "Dashing" then
		endDash(f, t, false, events)
	else
		f.stateEnd = nil
	end
end

-- Prochain minuteur à expirer (et son type), ou nil.
local function nextTimer(f: any): (number?, string?)
	local best, kind = math.huge, nil
	local function consider(t: number?, k: string)
		if t ~= nil and t < best then
			best, kind = t, k
		end
	end
	local a = f.attack
	if a then
		consider(a.cancelAt, "attackCancel")
		if a.phase == "Startup" then
			consider(a.activeAt, "attackActive")
		elseif a.phase == "Active" then
			consider(a.activeEnd, "attackRecovery")
		else
			consider(a.recoveryEnd, "attackEnd")
		end
	end
	consider(f.stateEnd, "stateEnd")
	if f.combo.lockedSince ~= nil then
		consider(f.combo.lockedSince + (C.AntiCombo.ReleaseThreshold - f.combo.locked), "release")
	end
	if best == math.huge then
		return nil, nil
	end
	return best, kind
end

local function regenGuard(f: any, now: number)
	if f.guardBroken then
		f.guardAt = now
		return
	end
	local from = math.max(f.guardAt, f.lastBlockedHitAt + C.Guard.RegenDelay)
	if now > from and f.guard < C.Guard.Max then
		f.guard = math.min(C.Guard.Max, f.guard + (now - from) * C.Guard.RegenPerSecond)
	end
	f.guardAt = math.max(f.guardAt, now)
end

-- Fait expirer tous les minuteurs jusqu'à `now`, dans l'ordre chronologique (ordre de résolution §10.2).
function Fighter.update(f: any, now: number, events: { any }?): { any }
	local out = events or {}
	local guardCount = 0
	while guardCount < C.Tech.MaxEventsPerUpdate do
		guardCount += 1
		local t, kind = nextTimer(f)
		if t == nil or t > now then
			break
		end
		regenGuard(f, t)
		local a = f.attack
		if kind == "attackCancel" and a then
			finishAttack(f, t, true, true, out)
		elseif kind == "attackActive" and a then
			a.phase = "Active"
			emit(out, { type = "AttackPhase", kind = a.kind, phase = "Active", seq = a.seq, at = t })
		elseif kind == "attackRecovery" and a then
			a.phase = "Recovery"
			if not a.detached then
				setState(f, "AttackRecovery", t, out)
			end
		elseif kind == "attackEnd" and a then
			finishAttack(f, t, false, a.detached == true, out)
		elseif kind == "stateEnd" then
			onStateEnd(f, t, out)
		elseif kind == "release" then
			release(f, t, out)
		end
	end
	regenGuard(f, now)
	refreshCombo(f, now)
	return out
end

-- Phase de l'attaque en cours : "Startup", "Active", "Recovery" ou nil.
function Fighter.attackPhase(f: any): string?
	return if f.attack then f.attack.phase else nil
end

-- L'attaque est-elle évaluée (fenêtre active, y compris la fenêtre d'échange §3.6 règle 6) ?
function Fighter.isAttackLive(f: any, now: number): boolean
	local a = f.attack
	return a ~= nil and a.phase == "Active" and (a.cancelAt == nil or now < a.cancelAt)
end

-- Marque une cible touchée par l'activation en cours (RG-CBT-01/02). false si déjà touchée ou plafond atteint.
function Fighter.registerTarget(attack: any, targetKey: any): boolean
	if attack.hit[targetKey] or attack.hitCount >= attack.maxTargets then
		return false
	end
	attack.hit[targetKey] = true
	attack.hitCount += 1
	attack.landed = true
	return true
end

local function newAttack(kind: string, seq: number, t: number, startup: number, active: number, recovery: number): any
	local activeAt = t + startup
	return {
		kind = kind,
		seq = seq,
		step = 1,
		startAt = t,
		activeAt = activeAt,
		activeEnd = activeAt + active,
		recoveryEnd = activeAt + active + recovery,
		phase = if startup > 0 then "Startup" else "Active",
		hit = {},
		hitCount = 0,
		maxTargets = 1,
		landed = false,
		detached = false,
		cancelAt = nil,
		cancelOnHit = "Activation",
	}
end

-- `nominalStart` : début nominal du coup (V-04), absent pour un coup parti de Neutre (= début réel `t`).
function Fighter._startM1(f: any, t: number, seq: number, momentum: boolean, events: { any }?, nominalStart: number?)
	local m1 = f.m1
	local step = 1
	if not momentum and m1.chain > 0 and m1.chain < C.M1.HitCount and t <= m1.lastRecoveryEnd + C.M1.ChainWindow then
		if C.M1.ContinueChainOnWhiff or m1.lastLanded then
			step = m1.chain + 1
		end
	end
	m1.chain = step
	m1.lastStartAt = t
	local startup = if momentum then DashConfig.Offensive.MomentumStrikeStartup else C.M1.Startup
	local a = newAttack("M1", seq, t, startup, C.M1.Active, C.M1.Recovery)
	-- Fin nominale de la récupération (V-04) : fixée au démarrage, jamais prolongée par le hit-stop (extendTimers ne
	-- touche que recoveryEnd, la fin réelle). Elle ouvre la fenêtre du buffer (tryM1).
	a.nominalRecoveryEnd = (nominalStart or t) + (startup + C.M1.Active + C.M1.Recovery)
	a.step = step
	a.maxTargets = C.M1.MaxTargets
	a.range = C.M1.Range
	a.hitbox = C.M1.Hitbox
	a.momentum = momentum
	a.multiplier = 1
	if t < f.backstabUntil then
		a.multiplier = f.backstabMultiplier
		f.backstabUntil = NEVER -- consommé au premier M1, touché ou non
	end
	f.momentumUntil = NEVER
	f.attack = a
	setState(f, "AttackActive", t, events)
	emit(events, { type = "AttackStarted", kind = "M1", step = step, seq = seq, at = t, momentum = momentum })
	if a.phase == "Active" then
		emit(events, { type = "AttackPhase", kind = "M1", phase = "Active", seq = seq, at = t })
	end
end

-- Refus de cadence (§3.1 règle 1, R-05) : "m1_interval" (catégorie IntentRefused de Tech.SuspicionReasons) si
-- l'appui M1 précédent reçu date de moins de ServerMinInterval, sinon "busy" (sans point).
local function cadenceRefusal(previousPress: number, now: number): string
	return if now - previousPress < C.M1.ServerMinInterval then "m1_interval" else "busy"
end

-- Intention M1 (§2.3 buffer M1, §3.1 règle 1). Retourne ok, motif de refus (ou "queued"), événements.
-- ServerMinInterval s'applique au début du coup (Neutre ici, exécution d'un appui mémorisé dans finishAttack),
-- non à l'arrivée de l'appui (HYP-T006-02). La fenêtre du buffer s'ouvre InputBuffer avant la fin NOMINALE de la
-- récupération et se ferme à sa fin RÉELLE (V-04).
-- `momentum` : le service a vérifié que la cible est à ≤ MomentumStrikeMaxDistance (frappe d'élan §4.2).
function Fighter.tryM1(f: any, now: number, seq: number, momentum: boolean?): (boolean, string?, { any })
	local events = Fighter.update(f, now)
	-- Tout appui qui arrive ici compte comme « appui M1 précédent reçu », quel que soit son sort.
	local m1 = f.m1
	local previousPress = m1.lastPressAt
	m1.lastPressAt = now
	if not f.enabled then
		return false, "disabled", events
	end
	if now < f.m1EndLagUntil then
		return false, "endlag", events
	end
	local a = f.attack
	if f.state == "Neutral" then
		if now - m1.lastStartAt < C.M1.ServerMinInterval then
			return false, cadenceRefusal(previousPress, now), events
		end
		Fighter._startM1(f, now, seq, momentum == true and now <= f.momentumUntil, events)
		return true, nil, events
	end
	if (f.state == "AttackActive" or f.state == "AttackRecovery") and a and a.kind == "M1" and not a.detached then
		if f.pendingM1 == nil and now >= a.nominalRecoveryEnd - C.M1.InputBuffer then
			f.pendingM1 = { seq = seq, at = now }
			return true, "queued", events
		end
		return false, cadenceRefusal(previousPress, now), events
	end
	return false, "state", events
end

-- Appui de garde (IC-11, §3.4 règle 4, V-01) : daté à son arrivée `now` (jamais à blockStart, compensé de la
-- latence), compté dans la fenêtre glissante ]now − AntiSpamPressWindow ; now], appuis faits pendant le verrou
-- compris. Au-delà de AntiSpamMaxPresses appuis, la parade est verrouillée (le blocage reste possible).
local function countGuardPress(f: any, now: number)
	local kept = {}
	for _, at in f.guardPresses do
		if now - at < C.Parry.AntiSpamPressWindow then
			table.insert(kept, at)
		end
	end
	table.insert(kept, now)
	f.guardPresses = kept
	if #kept > C.Parry.AntiSpamMaxPresses then
		f.parryLockoutUntil = math.max(f.parryLockoutUntil, now + C.Parry.AntiSpamLockout)
	end
end

-- Intention attaque lourde (§3.2 règle 1) : depuis Neutre seulement, cooldown serveur.
function Fighter.tryHeavy(f: any, now: number, seq: number): (boolean, string?, { any })
	local events = Fighter.update(f, now)
	if not f.enabled then
		return false, "disabled", events
	end
	if f.state ~= "Neutral" then
		return false, "state", events
	end
	if now < Fighter.cooldownEnd(f, C.Tech.HeavyCooldownKey) then
		return false, "cooldown", events
	end
	local h = C.Heavy
	local a = newAttack("Heavy", seq, now, h.Startup, h.Active, h.Recovery)
	a.maxTargets = h.MaxTargets
	a.range = h.Range
	a.hitbox = h.Hitbox
	a.cooldownKey = C.Tech.HeavyCooldownKey
	a.cooldown = h.Cooldown
	f.attack = a
	setState(f, "AttackActive", now, events)
	emit(events, { type = "AttackStarted", kind = "Heavy", step = 1, seq = seq, at = now })
	return true, nil, events
end

-- Garde (§3.3 règle 1, §3.4 règles 1 et 4). `latency` : latence aller estimée (s).
-- Seule la transition acceptée Neutre -> Blocage (nouveau t_g) compte comme appui de garde : ni une intention
-- refusée ("disabled", "state"), ni une intention reçue alors que la garde est déjà tenue.
function Fighter.setBlock(f: any, now: number, active: boolean, latency: number?): (boolean, string?, { any })
	local events = Fighter.update(f, now)
	if active then
		f.blockHeld = true
		if not f.enabled then
			return false, "disabled", events
		end
		if f.state == "Blocking" then
			return true, nil, events
		end
		if f.state ~= "Neutral" then
			return false, "state", events
		end
		f.blockStart = now - math.clamp(latency or 0, 0, C.Parry.LatencyCompensationMax)
		countGuardPress(f, now)
		setState(f, "Blocking", now, events)
		return true, nil, events
	end
	f.blockHeld = false
	if f.state == "Blocking" then
		if now - f.blockStart < C.Parry.AntiSpamMinHold then
			f.parryLockoutUntil = now + C.Parry.AntiSpamLockout
		end
		setState(f, "Neutral", now, events)
	end
	return true, nil, events
end

-- Dash : démarrage (les contrôles d'acceptation sont dans Combat/DashRules).
function Fighter.startDash(
	f: any,
	now: number,
	kind: string,
	duration: number,
	invulnerability: number,
	aerial: boolean
): { any }
	local events = Fighter.update(f, now)
	if f.attack then
		finishAttack(f, now, false, true, events) -- annulation de la récupération d'un M1
		f.pendingM1 = nil
	end
	f.dash = { kind = kind, startAt = now, endAt = now + duration, aerial = aerial }
	f.stateEnd = now + duration
	if invulnerability > 0 then
		f.invulnerableUntil = math.max(f.invulnerableUntil, now + invulnerability)
	end
	if aerial then
		f.airDashes += 1
		f.airDashUsed = f.airDashes >= DashConfig.Aerial.MaxPerJump
	end
	setState(f, "Dashing", now, events)
	f.stateEnd = now + duration
	emit(events, { type = "DashStarted", kind = kind, at = now, endsAt = now + duration, aerial = aerial })
	return events
end

-- Atterrissage : le dash aérien redevient disponible (RG-DSH-08).
function Fighter.land(f: any)
	f.airDashUsed = false
	f.airDashes = 0
end

function Fighter.setEnabled(f: any, enabled: boolean, now: number): { any }
	local events = Fighter.update(f, now)
	f.enabled = enabled
	if not enabled then
		f.blockHeld = false
		f.pendingM1 = nil
		if f.state == "Blocking" then
			setState(f, "Neutral", now, events)
		end
	end
	return events
end

-- Contrôle d'état d'une capacité ou de l'ultime (10.0.3, §2.3, RG-CHR-07). Le cooldown, la jauge et le sol
-- propres à la capacité sont vérifiés par Fighter.startAction ou par l'appelant (T-010).
-- Annulation de récupération : seulement celle d'un M1 (IC-08).
function Fighter.canAct(f: any, now: number, action: string): (boolean, string?)
	Fighter.update(f, now)
	if not f.enabled then
		return false, "disabled"
	end
	if FighterState.permission(f.state, action :: any) == false then
		return false, "state"
	end
	if f.state == "AttackRecovery" then
		local a = f.attack
		if not (a and a.kind == "M1" and not a.detached) then
			return false, "state"
		end
	end
	if action == "Ultimate" and f.awakening < C.Awakening.Max then
		return false, "awakening"
	end
	return true, nil
end

-- Démarre une action générique (capacité, ultime). Retourne ok, motif, attaque créée, événements.
function Fighter.startAction(f: any, now: number, spec: ActionSpec): (boolean, string?, any, { any })
	local action = spec.action or "Ability"
	local ok, reason = Fighter.canAct(f, now, action)
	local events = {}
	if not ok then
		return false, reason, nil, events
	end
	if spec.cooldownKey and now < Fighter.cooldownEnd(f, spec.cooldownKey) then
		return false, "cooldown", nil, events
	end
	if f.attack then
		finishAttack(f, now, false, true, events) -- annulation de la récupération d'un M1
	end
	f.pendingM1 = nil
	local a = newAttack(spec.kind or action, spec.seq or 0, now, spec.startup, spec.active, spec.recovery)
	a.maxTargets = spec.maxTargets or a.maxTargets
	a.cooldownKey = spec.cooldownKey
	a.cooldown = spec.cooldown
	a.cancelOnHit = spec.cancelOnHit or a.cancelOnHit
	f.attack = a
	setState(f, "AttackActive", now, events)
	emit(events, { type = "AttackStarted", kind = a.kind, step = 1, seq = a.seq, at = now })
	if a.phase == "Active" then
		emit(events, { type = "AttackPhase", kind = a.kind, phase = "Active", seq = a.seq, at = now })
	end
	return true, nil, a, events
end

-- Termine l'action en cours avant son terme (fin anticipée ou annulation par T-010).
function Fighter.endAction(f: any, now: number, interrupted: boolean): { any }
	local events = Fighter.update(f, now)
	if f.attack then
		finishAttack(f, now, interrupted, false, events)
	end
	return events
end

-- Cinématique d'ultime ou cérémonie (FON-ULT-001 §6, §8.2). `partner` : l'autre participant (lanceur ou cible),
-- seul autorisé à toucher pendant la cinématique (dégâts finaux de l'ultime). Sortie : "Neutral" ou "GettingUp".
function Fighter.setCinematic(f: any, now: number, active: boolean, partner: any?, exitState: string?): { any }
	local events = Fighter.update(f, now)
	if active then
		if f.state == "Dead" then
			return events
		end
		if f.attack then
			finishAttack(f, now, false, true, events)
		end
		if f.dash then
			endDash(f, now, true, events)
		end
		f.pendingM1 = nil
		f.after = nil
		f.stateEnd = nil
		f.cinematicWith = partner
		setState(f, "Cinematic", now, events)
		return events
	end
	if f.state ~= "Cinematic" then
		return events
	end
	f.cinematicWith = nil
	if exitState == "GettingUp" then
		f.stateEnd = now + C.Reactions.WakeUpDuration
		setState(f, "GettingUp", now, events)
		f.stateEnd = now + C.Reactions.WakeUpDuration
	else
		setState(f, "Neutral", now, events)
	end
	return events
end

-- Impact de mur (RG-CBT-09) : une seule fois par knockback. Retourne true si l'impact est à appliquer.
function Fighter.claimWallImpact(f: any, knockbackId: number): boolean
	if knockbackId ~= f.knockbackId or f.wallHitId == knockbackId then
		return false
	end
	f.wallHitId = knockbackId
	return true
end

-- Mort hors coup (chute, Humanoid tué par l'environnement) : KO crédité selon l'historique (RG-CBT-14, CA-CBT-007-2).
function Fighter.kill(f: any, now: number): (any, { any }, { any })
	local events = Fighter.update(f, now)
	f.hp = 0
	f.attack = nil
	f.dash = nil
	f.pendingM1 = nil
	f.stateEnd = nil
	f.after = nil
	if f.state ~= "Dead" then
		setState(f, "Dead", now, events)
	end
	local killer, assists = Credit.resolve(f.history, now)
	return killer, assists, events
end

function Fighter.setAwakening(f: any, value: number)
	f.awakening = math.clamp(value, 0, C.Awakening.Max)
end

-- Bonus Backstab (Pas du Néant, T-010) : prochain M1 × multiplicateur avant `untilT`.
function Fighter.setBackstab(f: any, untilT: number, multiplier: number)
	f.backstabUntil = untilT
	f.backstabMultiplier = multiplier
end

-- HitSpec d'une attaque de base (M1 ou lourde), à partir de la configuration.
-- `m1Multiplier` : Stats.M1DamageMultiplier du combattant (RG-CHR-05).
function Fighter.hitSpecFor(attack: any, m1Multiplier: number?): HitSpec
	if attack.kind == "Heavy" then
		local h = C.Heavy
		return {
			attackId = "Heavy",
			damage = h.Damage,
			guardDamage = C.Guard.DamageAbility,
			blockable = true,
			parryable = h.Parryable,
			breaksGuard = h.BreaksGuard,
			knockbackOnGuardBreak = h.KnockbackOnGuardBreak,
			reaction = {
				Type = "Knockback",
				Distance = h.KnockbackDistance,
				Duration = h.KnockbackDuration,
				StunAfter = h.StunAfterKnockback,
			},
			hitStop = h.HitStop,
			activationId = attack,
		}
	end
	local m = C.M1
	local finisher = attack.step >= m.HitCount
	local reaction: Reaction = if finisher
		then {
			Type = "Ragdoll",
			Duration = m.Finisher.RagdollDuration,
			KnockbackDistance = m.Finisher.KnockbackDistance,
			KnockbackDuration = m.Finisher.KnockbackDuration,
		}
		else { Type = "Stun", Duration = m.HitStun }
	return {
		attackId = "M1_" .. tostring(attack.step),
		damage = m.Damage[attack.step],
		multiplier = (m1Multiplier or 1) * (attack.multiplier or 1),
		guardDamage = m.GuardDamage,
		blockable = true,
		parryable = m.Parryable,
		reaction = reaction,
		hitStop = if finisher then m.FinisherHitStop else m.HitStop,
		activationId = attack,
	}
end

-- Prolonge les minuteurs en cours (hit-stop §3.5 règle 7). Le ragdoll n'est jamais prolongé (TA-CBT-005-1).
local function extendTimers(f: any, now: number, duration: number)
	if f.hitStopStamp == now then
		return
	end
	f.hitStopStamp = now
	local a = f.attack
	if a then
		if a.activeAt > now then
			a.activeAt += duration
		end
		if a.activeEnd > now then
			a.activeEnd += duration
		end
		if a.recoveryEnd > now then
			a.recoveryEnd += duration
		end
	end
	if f.state == "Stunned" and f.stateEnd ~= nil and f.stateEnd > now then
		f.stateEnd += duration
	end
end

-- Interruption des actions de la cible par un coup non bloqué (§10 étape 6, §3.6 règle 6, RG-DSH-04).
local function interrupt(f: any, now: number, events: { any })
	local a = f.attack
	if a and not a.detached then
		local cancelOnHit = a.cancelOnHit or "Activation"
		if a.phase == "Startup" and cancelOnHit ~= "None" then
			finishAttack(f, now, true, true, events)
		elseif a.phase == "Active" and cancelOnHit ~= "None" then
			a.detached = true
			a.cancelAt = now + C.Hitbox.TradeWindow
		elseif a.phase == "Recovery" then
			if cancelOnHit == "Whole" then
				finishAttack(f, now, true, true, events)
			else
				finishAttack(f, now, false, true, events)
			end
		else
			a.detached = true
		end
	end
	f.pendingM1 = nil
	if f.state == "Dashing" and DashConfig.InterruptOnHit then
		endDash(f, now, true, events)
	end
end

local function applyStun(f: any, now: number, duration: number, sub: string, events: { any })
	if f.state == "Stunned" and f.sub == "Knockback" then
		local after = f.after
		if after == nil or after.kind ~= "Ragdoll" then
			f.after = { kind = "Stun", duration = math.max(if after then after.duration else 0, duration) }
		end
		return
	end
	local keepSub = if f.state == "Stunned" and f.sub == "GuardBreak" then "GuardBreak" else sub
	local remaining = if f.state == "Stunned" and f.stateEnd then f.stateEnd else now
	f.stateEnd = math.max(remaining, now + duration)
	setState(f, "Stunned", now, events, keepSub)
	f.stateEnd = math.max(remaining, now + duration)
end

local function applyKnockback(f: any, now: number, duration: number, after: any, events: { any })
	f.knockbackId += 1
	setState(f, "Stunned", now, events, "Knockback")
	f.stateEnd = now + duration
	f.after = after
end

local function guardBreak(f: any, now: number, events: { any })
	f.guard = 0
	f.guardBroken = true
	f.guardAt = now
	f.blockStart = NEVER
	setState(f, "Stunned", now, events, "GuardBreak")
	f.stateEnd = now + C.Guard.BreakStun
	emit(events, { type = "GuardBroken", at = now })
end

-- Application de la réaction d'un coup non bloqué (§3.5). Retourne knockback, flinch, ragdoll.
local function applyReaction(f: any, now: number, reaction: Reaction?, events: { any }): (any, boolean, boolean)
	if reaction == nil or reaction.Type == "None" then
		return nil, false, false
	end
	if f.state == "Ragdoll" then
		return nil, false, false -- un coup ne prolonge ni ne remplace le ragdoll (RG-CBT-08)
	end
	local kind = reaction.Type
	if kind == "Ragdoll" and now < f.antiRagdollUntil then
		-- Anti-re-ragdoll (RG-CBT-19) : flinch court, sans knockback.
		applyStun(f, now, C.Reactions.AntiReRagdollFlinch, "Flinch", events)
		return nil, true, false
	end
	if kind == "Stun" then
		applyStun(f, now, reaction.Duration or 0, "Stun", events)
		return nil, false, false
	elseif kind == "Knockback" then
		local duration = reaction.Duration or 0
		applyKnockback(f, now, duration, { kind = "Stun", duration = reaction.StunAfter or 0 }, events)
		return { distance = reaction.Distance or 0, duration = duration, launchHeight = reaction.LaunchHeight },
			false,
			false
	elseif kind == "Ragdoll" then
		local distance = reaction.KnockbackDistance or 0
		local duration = reaction.Duration or 0
		if distance > 0 then
			local kbDuration = reaction.KnockbackDuration or 0
			applyKnockback(f, now, kbDuration, { kind = "Ragdoll", duration = duration }, events)
			return { distance = distance, duration = kbDuration, launchHeight = reaction.LaunchHeight }, false, true
		end
		f.stateEnd = now + duration
		setState(f, "Ragdoll", now, events)
		f.stateEnd = now + duration
		local launch = if reaction.LaunchHeight
			then { distance = 0, duration = duration * HALF, launchHeight = reaction.LaunchHeight }
			else nil
		return launch, false, true
	end
	return nil, false, false
end

local function ignored(reason: string, spec: HitSpec, target: any): HitResult
	return {
		outcome = "ignored",
		reason = reason,
		base = spec.damage,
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
		hpAfter = target.hp,
		events = {},
	}
end

-- Résolution d'un coup sur une cible (§10 étapes 5 à 8). `attacker` peut être nil (environnement).
-- Le dédoublonnage « une fois par activation » est fait par l'appelant (registerTarget / activationId).
function Fighter.receiveHit(attacker: any?, target: any, spec: HitSpec, now: number): HitResult
	local events = Fighter.update(target, now)
	if attacker then
		Fighter.update(attacker, now, events)
	end
	-- Étape 5a : cible touchable ?
	if not target.enabled then
		return ignored("disabled", spec, target)
	end
	-- Cinématique : touchable seulement par son partenaire, et par l'ultime (dégâts finaux, §6 règle 5).
	local cinematicHit = target.state == "Cinematic"
		and attacker ~= nil
		and spec.isUltimate == true
		and target.cinematicWith == attacker.key
	if not cinematicHit and not FighterState.can(target.state, "Hittable") then
		return ignored("state", spec, target)
	end
	if now < target.invulnerableUntil then
		return ignored("invulnerable", spec, target)
	end
	if spec.isGrab and now < target.ungrabbableUntil then
		return ignored("ungrabbable", spec, target)
	end

	local result = ignored("", spec, target)
	result.reason = nil
	result.events = events
	local base = spec.damage
	local front = spec.fromFront ~= false
	local environmental = spec.environmental == true
	local countsAsHit = spec.countsAsHit ~= false and not environmental
	refreshCombo(target, now)
	local hitIndex = target.combo.hits + 1

	-- Étape 5b : parade (§3.4).
	if
		not environmental
		and C.Features.ParryEnabled
		and target.state == "Blocking"
		and spec.parryable == true
		and (front or not C.Parry.RequiresFront)
		and now >= target.parryLockoutUntil
	then
		local elapsed = now - target.blockStart
		if elapsed >= 0 and elapsed <= C.Parry.Window then
			result.outcome = "parried"
			result.prevented = base
			if attacker then
				if attacker.attack then
					finishAttack(attacker, now, true, true, events)
				end
				if attacker.state == "Dashing" then
					endDash(attacker, now, true, events)
				end
				attacker.pendingM1 = nil
				applyStun(attacker, now, C.Parry.AttackerStun, "Stun", events)
				attacker.lastAttacker = target.key
			end
			emit(events, { type = "Parried", at = now })
			return result
		end
	end

	-- Étape 5c : blocage et garde brisée (§3.2 règle 4, §3.3).
	local blockedFront = false
	if not environmental and target.state == "Blocking" and front and spec.unblockable ~= true then
		if spec.breaksGuard then
			guardBreak(target, now, events)
			result.outcome = "guardBreak"
			result.guardBroken = true
		elseif spec.blockable ~= false then
			blockedFront = true
		end
	end

	-- Étape 5d : dégâts.
	local final = Damage.final({
		base = base,
		hitIndex = hitIndex,
		blockedFront = blockedFront,
		targetRagdoll = target.state == "Ragdoll",
		multiplier = spec.multiplier,
	})
	result.final = final
	result.blocked = blockedFront
	result.prevented = if blockedFront then Damage.round(base - final) else 0

	if blockedFront then
		result.outcome = "blocked"
		target.guard = math.max(0, target.guard - (spec.guardDamage or C.Guard.DamageAbility))
		target.lastBlockedHitAt = now
		target.guardAt = now
		if target.guard <= 0 then
			guardBreak(target, now, events)
			result.guardBroken = true
		end
	elseif result.outcome ~= "guardBreak" then
		result.outcome = "hit"
	end

	-- Étape 6 : réaction et interruption (coups non bloqués uniquement).
	local unblocked = not blockedFront
	if unblocked and not environmental then
		local wasRagdoll = target.state == "Ragdoll"
		interrupt(target, now, events)
		local reaction = spec.reaction
		if result.outcome == "guardBreak" and not spec.knockbackOnGuardBreak then
			reaction = nil -- garde brisée sur place (IC-05)
		end
		if not result.guardBroken or spec.knockbackOnGuardBreak then
			local knockback, flinch, ragdoll = applyReaction(target, now, reaction, events)
			result.knockback = knockback
			result.flinch = flinch
			result.ragdoll = ragdoll
		end
		if
			not wasRagdoll
			and (target.state == "AttackActive" or target.state == "AttackRecovery" or target.state == "Dashing")
		then
			setState(target, "Neutral", now, events)
		end
		local hitStop = spec.hitStop or C.Abilities.DefaultHitStop
		if hitStop > 0 then
			result.hitStop = hitStop
			if not wasRagdoll then
				extendTimers(target, now, hitStop)
			end
			if attacker then
				extendTimers(attacker, now, hitStop)
			end
		end
	end

	-- Étape 7 : PV, journal (appelant), jauges d'Éveil, compteurs anti-combo.
	if final > 0 then
		target.hp = math.max(0, Damage.round(target.hp - final))
		if attacker then
			Credit.record(target.history, attacker.key, final, now)
			attacker.awakening = Damage.addAwakening(
				attacker.awakening,
				Damage.awakeningDealt(final, target.isDummy, spec.isUltimate == true)
			)
		end
		target.awakening = Damage.addAwakening(target.awakening, Damage.awakeningTaken(final))
	end
	if attacker then
		target.lastAttacker = attacker.key
	end
	if countsAsHit and (unblocked or C.AntiCombo.CountBlockedHits) then
		target.combo.hits += 1
	end
	result.hpAfter = target.hp

	-- Étape 8 : KO.
	if target.hp <= 0 and target.state ~= "Dead" then
		target.attack = nil
		target.dash = nil
		target.stateEnd = nil
		setState(target, "Dead", now, events)
		result.ko = true
		local killer, assists = Credit.resolve(target.history, now)
		result.killer = killer
		result.assists = assists
	end
	return result
end

return Fighter
