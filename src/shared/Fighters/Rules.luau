--!strict
-- Fighters/Rules : règles pures communes aux capacités et aux ultimes (FON-CHR-001 §5.3 à §5.5, FON-ULT-001 §6) :
-- chronologie transmise à CombatApi.startAction (RG-CHR-07, RG-CHR-09), annulation (RG-CHR-10), descriptions de
-- coup (HitSpec, contrat T-009 : seule entrée des dégâts), jauge d'Éveil après l'ultime (RG-CBT-23).
-- Aucune valeur en dur : Config/Fighters et Config/Combat.

local CombatConfig = require("../Config/Combat")

local Rules = {}

export type Timeline = { startup: number, active: number, recovery: number }

-- Chronologie de l'action côté CombatApi : activation, puis le lanceur reste occupé jusqu'à Duration
-- (activation comprise, P-07) ; pour l'ultime, la récupération est celle de l'échec (MissRecovery) : en cas de
-- touche, la cinématique (setCinematic) termine l'action.
function Rules.timeline(ability: any, isUltimate: boolean): Timeline
	local startup = ability.Activation
	if isUltimate then
		return { startup = startup, active = 0, recovery = ability.MissRecovery }
	end
	return { startup = startup, active = 0, recovery = math.max(0, ability.Duration - startup) }
end

-- Fin de l'action selon la même arithmétique que Combat/Fighter (activeAt + active + recovery).
function Rules.endsAt(startAt: number, timeline: Timeline): number
	local activeAt = startAt + timeline.startup
	return activeAt + timeline.active + timeline.recovery
end

-- ActionSpec de CombatApi.startAction (état, cooldown par slot : UB_CdEnd_<slot> pour le HUD T-012).
function Rules.actionSpec(ability: any, slotName: string, isUltimate: boolean, seq: number?): any
	local timeline = Rules.timeline(ability, isUltimate)
	return {
		action = if isUltimate then "Ultimate" else "Ability",
		kind = ability.Id,
		seq = seq,
		startup = timeline.startup,
		active = timeline.active,
		recovery = timeline.recovery,
		maxTargets = ability.MaxTargets,
		cooldownKey = if isUltimate then nil else slotName,
		cooldown = if isUltimate then nil else ability.Cooldown,
		cancelOnHit = ability.CancelOnHit,
	}
end

-- RG-CHR-10 : l'action du lanceur a été coupée par le combat (coup non bloqué, parade) à `cutAt`.
-- "Activation" : annulée si la coupure tombe pendant l'activation ; "Whole" : toujours ; "None" : jamais.
function Rules.cancels(cancelOnHit: string?, cutAt: number?, activeAt: number): boolean
	if cutAt == nil or cancelOnHit == "None" then
		return false
	end
	if cutAt < activeAt then
		return true
	end
	return cancelOnHit == "Whole"
end

-- HitSpec d'une capacité, à partir de sa configuration. `overrides` remplace des champs (dégâts par coup, réaction...).
function Rules.hitSpec(ability: any, activation: any, source: any?, overrides: { [string]: any }?): any
	local spec = {
		attackId = ability.Id,
		damage = if type(ability.Damage) == "number" then ability.Damage else 0,
		guardDamage = ability.GuardDamage,
		blockable = ability.Blockable ~= false,
		parryable = ability.Parryable == true,
		unblockable = ability.Unblockable == true,
		isGrab = ability.IsGrab == true,
		reaction = ability.Reaction,
		hitStop = ability.HitStop,
		sourcePosition = source,
		activationId = activation,
	}
	if overrides then
		for field, value in overrides do
			spec[field] = value
		end
	end
	return spec
end

-- Saisie ou capture d'ultime : coup sans dégâts, imblocable, qui ne compte pas pour l'anti-combo. Le serveur
-- de combat décide si la cible est touchable (invulnérabilité, insaisissable, cinématique d'un tiers : RG-ULT-06).
function Rules.catchSpec(
	attackId: string,
	activation: any,
	source: any?,
	reaction: any?,
	isGrab: boolean,
	isUlt: boolean
): any
	return {
		attackId = attackId,
		damage = 0,
		guardDamage = 0,
		blockable = false,
		parryable = false,
		unblockable = true,
		isGrab = isGrab,
		isUltimate = isUlt,
		countsAsHit = false,
		reaction = reaction,
		hitStop = 0,
		sourcePosition = source,
		activationId = activation,
	}
end

-- Coup secondaire d'un ultime (FON-ULT-001 A1) : 10 dégâts et knockback de 12 studs.
function Rules.secondarySpec(ult: any, activation: any, source: any?, suffix: string): any
	local u = CombatConfig.Ultimate
	return {
		attackId = ult.Id .. suffix,
		damage = u.SecondaryTargetDamage,
		blockable = false,
		parryable = false,
		unblockable = u.Unblockable,
		isUltimate = true,
		reaction = {
			Type = "Knockback",
			Distance = u.SecondaryKnockbackDistance,
			Duration = u.SecondaryKnockbackDuration,
			StunAfter = 0,
		},
		sourcePosition = source,
		activationId = activation,
	}
end

-- Dégâts finaux de l'ultime (RG-ULT-05) : en une fois, garde ignorée, atténuation anti-combo appliquée.
function Rules.finalUltSpec(ult: any, activation: any, source: any?): any
	return {
		attackId = ult.Id,
		damage = ult.Damage,
		blockable = false,
		parryable = false,
		unblockable = CombatConfig.Ultimate.Unblockable,
		isUltimate = true,
		reaction = nil,
		sourcePosition = source,
		activationId = activation,
	}
end

-- Jauge d'Éveil du lanceur après l'ultime (RG-CBT-23, FON-ULT-001 A3).
function Rules.gaugeAfter(outcome: string): number
	local a = CombatConfig.Awakening
	if outcome == "hit" then
		return a.AfterHit
	elseif outcome == "conflict" then
		return a.Max
	end
	return a.AfterMiss -- "miss" ou "cancel"
end

-- Durée effective de la cinématique (RG-ULT-02).
function Rules.cinematicDuration(ult: any): number
	return math.min(ult.CinematicDuration, CombatConfig.Ultimate.CinematicMax)
end

return Rules
