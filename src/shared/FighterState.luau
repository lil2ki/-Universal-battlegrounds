--!strict
-- FighterState : états d'un combattant et actions autorisées (CdCF 10.0.3). Le serveur est la référence.
-- Données pures (aucun équilibrage). La fiche « combat » est propriétaire de ce fichier après T-005.
-- Valeur d'une permission : false = interdit ; true = autorisé ; chaîne = autorisé sous condition
-- (la condition est vérifiée par le service concerné).

export type State =
	"Spawning"
	| "Neutral"
	| "AttackActive"
	| "AttackRecovery"
	| "Blocking"
	| "Dashing"
	| "Stunned"
	| "Ragdoll"
	| "GettingUp"
	| "Cinematic"
	| "Emote"
	| "Dead"

export type Action = "Move" | "Attack" | "Ability" | "Block" | "Dash" | "Ultimate" | "Emote" | "Hittable"

type Permission = boolean | string

local NONE: { [Action]: Permission } = {
	Move = false,
	Attack = false,
	Ability = false,
	Block = false,
	Dash = false,
	Ultimate = false,
	Emote = false,
	Hittable = false,
}

local function with(overrides: { [Action]: Permission }): { [Action]: Permission }
	local row = table.clone(NONE)
	for action, value in overrides do
		row[action] = value
	end
	return table.freeze(row)
end

local Permissions: { [State]: { [Action]: Permission } } = {
	Spawning = with({}),
	Neutral = with({
		Move = true,
		Attack = true,
		Ability = true,
		Block = true,
		Dash = true,
		Ultimate = "awakeningFull",
		Emote = "outOfCombat",
		Hittable = true,
	}),
	AttackActive = with({ Move = "scriptedStep", Attack = "buffer", Hittable = true }),
	AttackRecovery = with({
		Attack = "chain",
		Ability = "cancelRecovery",
		Dash = "cancelRecovery",
		Ultimate = "awakeningFull",
		Hittable = true,
	}),
	Blocking = with({ Move = "guardSpeed", Hittable = "reducedFromFront" }),
	Dashing = with({ Attack = "endOfOffensiveDash", Hittable = "unlessLateralInvulnerability" }),
	Stunned = with({ Hittable = true }),
	Ragdoll = with({ Hittable = "reducedDamage" }),
	GettingUp = with({}),
	Cinematic = with({}),
	Emote = with({
		Move = "cancelsEmote",
		Attack = "cancelsEmote",
		Ability = "cancelsEmote",
		Block = "cancelsEmote",
		Dash = "cancelsEmote",
		Ultimate = "cancelsEmote",
		Hittable = true,
	}),
	Dead = with({}),
}

-- Transitions autorisées (diagramme 10.0.3). Mort possible depuis tout état touchable (PV <= 0).
-- Précisions T-009 (alpha-gameplay.md §3.5 et §3.8) : une réaction ragdoll sans knockback (ex. Ressort Météore)
-- passe directement en Ragdoll depuis un état touchable ; la libération anti-combo (RG-CBT-18) fait sortir
-- de Stunned vers Neutral, et de Ragdoll vers GettingUp (le relevé reste obligatoire après un ragdoll) ;
-- la fin de relevé, la parade et la cinématique ramènent à Neutral.
-- Cinématique (FON-ULT-001 §6) : le lanceur y entre depuis l'activation de son ultime (AttackActive), la cible
-- depuis tout état touchable ; la cérémonie MVP (§8.2) y place aussi les participants.
local Transitions: { [State]: { State } } = {
	Spawning = { "Neutral" },
	Neutral = { "AttackActive", "Blocking", "Dashing", "Emote", "Stunned", "Ragdoll", "Cinematic", "Dead" },
	AttackActive = { "AttackRecovery", "Stunned", "Ragdoll", "Neutral", "Cinematic", "Dead" },
	AttackRecovery = { "AttackActive", "Dashing", "Neutral", "Stunned", "Ragdoll", "Cinematic", "Dead" },
	Blocking = { "Neutral", "Stunned", "Ragdoll", "Cinematic", "Dead" },
	Dashing = { "AttackActive", "Neutral", "Stunned", "Ragdoll", "Cinematic", "Dead" },
	Stunned = { "Neutral", "Ragdoll", "Cinematic", "Dead" },
	Ragdoll = { "GettingUp", "Cinematic", "Dead" },
	GettingUp = { "Neutral" },
	Cinematic = { "Neutral", "GettingUp", "Dead" },
	Emote = { "Neutral", "AttackActive", "Blocking", "Dashing", "Stunned", "Ragdoll", "Cinematic", "Dead" },
	Dead = { "Spawning" },
}

-- États où la cible est « verrouillée » pour l'anti-combo (stun, knockback, ragdoll : §3.8).
local Locked: { [State]: boolean } = { Stunned = true, Ragdoll = true }

local FighterState = {
	Permissions = table.freeze(Permissions),
	Transitions = table.freeze(Transitions),
	Locked = table.freeze(Locked),
	States = table.freeze({
		"Spawning",
		"Neutral",
		"AttackActive",
		"AttackRecovery",
		"Blocking",
		"Dashing",
		"Stunned",
		"Ragdoll",
		"GettingUp",
		"Cinematic",
		"Emote",
		"Dead",
	}) :: { State },
	Actions = table.freeze({ "Move", "Attack", "Ability", "Block", "Dash", "Ultimate", "Emote", "Hittable" }) :: { Action },
}

-- Retourne la permission brute (false, true ou condition).
function FighterState.permission(state: State, action: Action): Permission
	local row = Permissions[state]
	assert(row ~= nil, "FighterState : état inconnu " .. tostring(state))
	return row[action]
end

function FighterState.can(state: State, action: Action): boolean
	return FighterState.permission(state, action) ~= false
end

function FighterState.canTransition(from: State, to: State): boolean
	local targets = Transitions[from]
	return targets ~= nil and table.find(targets, to) ~= nil
end

return FighterState
