--!strict
-- CombatApi : contrat publié par T-009 pour T-010 (combattants, capacités, ultimes) et T-011 (match).
-- Exigences : FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004, FON-ULT-001 (cadre d'état). Implémenté par
-- CombatService (Shared/Combat/Session) qui s'y attache en Init. Un combattant = un Player (personnage) ou
-- le Model d'un mannequin (tag Config.Combat.Tech.DummyTag). Le temps est l'horloge serveur
-- (workspace:GetServerTimeNow()), comme les attributs UB_CdEnd_* et UB_DashLockEnd.
--
-- CONTRAT STABLE (ajouts possibles, aucune suppression ni renommage) :
--   CombatApi.applyHit(attacker: Player | Model | nil, target: Player | Model, hitSpec: HitSpec) -> HitResult
--       Point d'entrée UNIQUE des dégâts. hitSpec : voir Shared/Combat/Fighter (HitSpec). Champs clés :
--       attackId, damage, multiplier?, guardDamage?, blockable?, parryable?, unblockable?, breaksGuard?,
--       isGrab?, isUltimate?, reaction?, hitStop?, sourcePosition? (projectile, centre de zone),
--       activationId? (table : une seule touche par cible et par activation). Garde de face calculée ici.
--       HitResult.outcome : "ignored" (reason) | "parried" | "blocked" | "guardBreak" | "hit".
--   Signaux (objets :Connect(fn) -> connexion :Disconnect()) :
--       CombatApi.KO:Connect(function(victim, killer?, assists) end)       killer nil = KO environnemental
--       CombatApi.DamageDealt:Connect(function(attacker?, target, amount, info) end)
--           info = { attackId, base, prevented, blocked, outcome, hpAfter } ; amount = dégâts finaux
--       CombatApi.Parried:Connect(function(defender, attacker?) end)
--       CombatApi.Suspicion:Connect(function(player, category, points, reason) end)   (fiche ADM)
--   CombatApi.setCombatEnabled(player, enabled: boolean)      préparation, cérémonie : intentions et coups refusés
--   CombatApi.resetCombatant(player, opts?: { resetAwakening: boolean? })
--       début de round (RG-PVP-01) : PV, garde, cooldowns, drapeaux ; jauge d'Éveil conservée sauf resetAwakening
--   Extensions pour T-010 :
--       canAct(player, "Ability" | "Ultimate") -> (ok, reason?)          état 10.0.3, IC-08, jauge pleine
--       startAction(player, ActionSpec) -> (ok, reason?, attack)          capacité, ultime (cooldown RG-CHR-09)
--       endAction(player, interrupted: boolean)
--       setCinematic(player, active, partner?, exitState? "Neutral" | "GettingUp")
--       getState(player) -> State?   getAwakening(player) -> number   setAwakening(player, value)
--       setBackstab(player, untilT, multiplier)   setInvulnerable(player, untilT)
--       isTarget(attacker, target) -> boolean (même match, mannequins) ; now() -> number ; isReady() -> boolean
--       getJournal(matchId?) -> { entrée du journal FON-CBT-007 règle 2 }
--   Réservé à DashService : intentDash, reportDashEnd, land.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Combat"):WaitForChild("Signal")) :: any

export type Combatant = Player | Model

local CombatApi = {
	KO = Signal.new("CombatApi.KO", warn),
	DamageDealt = Signal.new("CombatApi.DamageDealt", warn),
	Parried = Signal.new("CombatApi.Parried", warn),
	Suspicion = Signal.new("CombatApi.Suspicion", warn),
}

local impl: any = nil

-- Appelé une seule fois par CombatService.Init.
function CombatApi._bind(implementation: any)
	assert(impl == nil, "CombatApi : implémentation déjà attachée")
	impl = implementation
end

function CombatApi.isReady(): boolean
	return impl ~= nil
end

local function get(): any
	assert(impl ~= nil, "CombatApi : CombatService non initialisé")
	return impl
end

function CombatApi.applyHit(attacker: Combatant?, target: Combatant, hitSpec: any): any
	return get().applyHit(attacker, target, hitSpec)
end

function CombatApi.setCombatEnabled(player: Combatant, enabled: boolean)
	get().setCombatEnabled(player, enabled == true)
end

function CombatApi.resetCombatant(player: Combatant, opts: { resetAwakening: boolean? }?)
	get().resetCombatant(player, opts)
end

function CombatApi.canAct(player: Combatant, action: string): (boolean, string?)
	return get().canAct(player, action)
end

function CombatApi.startAction(player: Combatant, spec: any): (boolean, string?, any)
	return get().startAction(player, spec)
end

function CombatApi.endAction(player: Combatant, interrupted: boolean)
	get().endAction(player, interrupted)
end

function CombatApi.setCinematic(player: Combatant, active: boolean, partner: Combatant?, exitState: string?)
	get().setCinematic(player, active, partner, exitState)
end

function CombatApi.getState(player: Combatant): string?
	return get().getState(player)
end

function CombatApi.getAwakening(player: Combatant): number
	return get().getAwakening(player)
end

function CombatApi.setAwakening(player: Combatant, value: number)
	get().setAwakening(player, value)
end

function CombatApi.setBackstab(player: Combatant, untilT: number, multiplier: number)
	get().setBackstab(player, untilT, multiplier)
end

function CombatApi.setInvulnerable(player: Combatant, untilT: number)
	get().setInvulnerable(player, untilT)
end

function CombatApi.isTarget(attacker: Combatant, target: Combatant): boolean
	return get().isTarget(attacker, target)
end

function CombatApi.now(): number
	return workspace:GetServerTimeNow()
end

function CombatApi.getJournal(matchId: string?): { any }
	return get().getJournal(matchId)
end

-- Réservé à DashService (architecture-v1.md §3 : Dash passe par l'API d'état du combat).
function CombatApi.intentDash(player: Combatant, claim: any): (boolean, string?, any)
	return get().intentDash(player, claim)
end

function CombatApi.reportDashEnd(player: Combatant, displacement: number, plannedDistance: number): boolean
	return get().reportDashEnd(player, displacement, plannedDistance)
end

function CombatApi.land(player: Combatant)
	get().land(player)
end

return CombatApi
