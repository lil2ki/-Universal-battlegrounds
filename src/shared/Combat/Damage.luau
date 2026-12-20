--!strict
-- Combat/Damage : formules pures des dégâts (FON-CBT-007), de l'atténuation anti-combo (FON-CBT-008,
-- RG-CBT-17, IC-07 additive) et des gains de la jauge d'Éveil (FON-CBT-010, RG-CBT-21).
-- Aucune valeur en dur : tout vient de Config/Combat. Testé sous Lune (tests/CombatDamage.spec.luau).

local CombatConfig = require("../Config/Combat")

export type DamageInput = {
	base: number,
	hitIndex: number, -- rang du coup dans la chaîne subie (n), 1 pour un coup isolé
	blockedFront: boolean?,
	targetRagdoll: boolean?,
	multiplier: number?, -- M1DamageMultiplier, Backstab...
}

local Damage = {}

-- Arrondi au pas de Config.Combat.Health.DamageRounding (0,1) : valeur exacte en virgule flottante.
function Damage.round(value: number, step: number?): number
	local s = step or CombatConfig.Health.DamageRounding
	local inverse = math.round(1 / s)
	return math.floor(value * inverse + CombatConfig.Tech.Half) / inverse
end

-- attenuation(n) = max(Min ; 1 − Step × (n − (Start − 1))) pour n ≥ Start, sinon 1.
function Damage.attenuation(n: number): number
	local cfg = CombatConfig.AntiCombo
	if n < cfg.AttenuationStartHit then
		return 1
	end
	local steps = n - (cfg.AttenuationStartHit - 1)
	-- Arrondi au pas d'atténuation : 1 − 3 × 0,1 vaut exactement 0,7 (pas 0,69999...).
	return math.max(cfg.AttenuationMin, Damage.round(1 - cfg.AttenuationStep * steps, cfg.AttenuationStep))
end

-- Dégâts finaux (formule §3.7), arrondis à 0,1.
function Damage.final(input: DamageInput): number
	local value = input.base * Damage.attenuation(input.hitIndex)
	if input.blockedFront then
		value *= CombatConfig.Guard.DamageMultiplier
	end
	if input.targetRagdoll then
		value *= CombatConfig.Reactions.RagdollDamageMultiplier
	end
	value *= input.multiplier or 1
	return Damage.round(value)
end

-- Gain d'Éveil du lanceur pour des dégâts finaux infligés (RG-CBT-21). Nul contre un mannequin
-- (PerDamageDummy) et pour les dégâts d'ultime si UltDamageGivesCasterGauge = false.
function Damage.awakeningDealt(final: number, targetIsDummy: boolean, isUltimate: boolean): number
	local cfg = CombatConfig.Awakening
	if isUltimate and not cfg.UltDamageGivesCasterGauge then
		return 0
	end
	if targetIsDummy then
		return final * cfg.PerDamageDummy
	end
	return final * cfg.PerDamageDealt
end

-- Gain d'Éveil de la victime pour des dégâts finaux subis.
function Damage.awakeningTaken(final: number): number
	return final * CombatConfig.Awakening.PerDamageTaken
end

-- Ajoute un gain à une jauge et la borne à [0, Max].
function Damage.addAwakening(current: number, gain: number): number
	return math.clamp(current + gain, 0, CombatConfig.Awakening.Max)
end

return Damage
