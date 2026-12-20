--!strict
-- Fighters/Registry : registre des combattants (FON-CHR-001, RG-CHR-01 à 03, RG-CHR-05, RG-CHR-08), validation
-- de chargement (alpha-gameplay.md §5 point 4, TA-CHR-001-1) et règle de changement de combattant (RG-CHR-03).
-- Un combattant = une entrée de Roster + un kit (Kits.<Id>) : aucun code ne teste un Id particulier.
-- La configuration est injectable (tests : combattant « Mannequin » créé par configuration, CA-CHR-001-1).

local CombatConfig = require("../Config/Combat")
local DefaultConfig = require("../Config/Fighters")

local Registry = {}

export type SelectRequest = {
	requested: string,
	current: string?,
	now: number,
	readyAt: number?, -- UB_FighterSwapReadyAt (temps serveur) : prochain changement possible
	context: string?, -- UB_Context ("Hub", "Training", "Pit", "Queue", "Match") ; nil = hub (T-011 absent)
	inMatch: boolean?,
}

local function cfgOf(config: any?): any
	return config or DefaultConfig
end

-- Kit d'un combattant connu, sinon nil.
function Registry.kit(id: string?, config: any?): any
	local cfg = cfgOf(config)
	if type(id) ~= "string" then
		return nil
	end
	return cfg.Kits[id]
end

function Registry.status(id: string?, config: any?): string?
	local cfg = cfgOf(config)
	local entry = if type(id) == "string" then cfg.Roster[id] else nil
	return if entry then entry.Status else nil
end

-- Combattant jouable : statut actif et kit présent (RG-CHR-02).
function Registry.isPlayable(id: string?, config: any?): boolean
	local cfg = cfgOf(config)
	return Registry.status(id, cfg) == cfg.Tech.StatusActive and Registry.kit(id, cfg) ~= nil
end

-- Combattant effectif d'un joueur : l'équipé s'il est jouable, sinon le combattant par défaut (CA-CHR-001-2).
function Registry.resolve(id: string?, config: any?): string
	local cfg = cfgOf(config)
	if Registry.isPlayable(id, cfg) then
		return id :: string
	end
	return cfg.DefaultFighterId
end

-- Combattants affichables (actifs et « bientôt », triés par Id) ; les retirés disparaissent du menu.
function Registry.listVisible(config: any?): { string }
	local cfg = cfgOf(config)
	local list = {}
	for id, entry in cfg.Roster do
		if entry.Status ~= cfg.Tech.StatusRetired then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

-- Capacité ou ultime d'un kit par nom de slot ("Ability1" à "Ability4", "Ultimate").
function Registry.slot(kit: any, slotName: string, config: any?): any
	local cfg = cfgOf(config)
	if kit == nil then
		return nil
	end
	if slotName == cfg.UltimateSlotName then
		return kit.Ultimate
	end
	return kit.Abilities and kit.Abilities[slotName]
end

-- Dégâts totaux d'une capacité (multi-coups compris), pour RG-CHR-08.
function Registry.totalDamage(ability: any): number
	if type(ability.Damage) == "number" then
		return ability.Damage
	end
	local perTick = ability.DamagePerTick
	if type(perTick) ~= "number" then
		return 0
	end
	if type(ability.TickCount) == "number" then
		return perTick * ability.TickCount
	end
	if type(ability.ZoneTickTimes) == "table" then
		return perTick * #ability.ZoneTickTimes
	end
	return perTick
end

local function inBounds(value: any, min: number, max: number): boolean
	return type(value) == "number" and value >= min and value <= max
end

local function isNumber(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Validation d'une capacité (champs 10.6.1, RG-CHR-08). Ajoute les erreurs à `errors`.
local function validateAbility(cfg: any, where: string, ability: any, errors: { string })
	if type(ability) ~= "table" then
		table.insert(errors, where .. " : absente")
		return
	end
	if type(ability.Id) ~= "string" then
		table.insert(errors, where .. ".Id : absent")
	end
	if table.find(cfg.Behaviors.Abilities, ability.Behavior) == nil then
		table.insert(errors, where .. ".Behavior : comportement inconnu " .. tostring(ability.Behavior))
	end
	for _, field in cfg.Tech.RequiredAbilityFields do
		if not isNumber(ability[field]) then
			table.insert(errors, where .. "." .. field .. " : nombre attendu")
		end
	end
	if isNumber(ability.Activation) and isNumber(ability.Duration) and ability.Duration < ability.Activation then
		table.insert(errors, where .. ".Duration : inférieure à l'activation")
	end
	if table.find(cfg.Tech.CancelOnHitValues, ability.CancelOnHit) == nil then
		table.insert(errors, where .. ".CancelOnHit : valeur inconnue " .. tostring(ability.CancelOnHit))
	end
	-- RG-CHR-08 : ≥ HeavyDamageThreshold dégâts ou imblocable => activation ≥ MinTelegraphForHeavyOrUnblockable.
	local rules = CombatConfig.Abilities
	local heavy = Registry.totalDamage(ability) >= rules.HeavyDamageThreshold or ability.Unblockable == true
	if heavy and isNumber(ability.Activation) and ability.Activation < rules.MinTelegraphForHeavyOrUnblockable then
		table.insert(errors, where .. ".Activation : inférieure au minimum RG-CHR-08")
	end
end

-- Validation de l'ultime (FON-ULT-001, RG-ULT-01, RG-ULT-02).
local function validateUltimate(cfg: any, where: string, ult: any, errors: { string })
	if type(ult) ~= "table" then
		table.insert(errors, where .. " : absent")
		return
	end
	if table.find(cfg.Behaviors.Ultimates, ult.Behavior) == nil then
		table.insert(errors, where .. ".Behavior : comportement inconnu " .. tostring(ult.Behavior))
	end
	local u = CombatConfig.Ultimate
	if not inBounds(ult.Activation, u.TelegraphMin, u.TelegraphMax) then
		table.insert(errors, where .. ".Activation : hors de RG-ULT-01")
	end
	if not inBounds(ult.CinematicDuration, 0, u.CinematicMax) then
		table.insert(errors, where .. ".CinematicDuration : hors de RG-ULT-02")
	end
	if not isNumber(ult.Damage) or not isNumber(ult.MissRecovery) then
		table.insert(errors, where .. " : Damage et MissRecovery attendus")
	end
end

-- Validation de chargement d'un combattant (§5 point 4). Retourne ok et la liste des erreurs.
function Registry.validateFighter(id: string, config: any?): (boolean, { string })
	local cfg = cfgOf(config)
	local errors = {}
	local entry = cfg.Roster[id]
	if entry == nil then
		return false, { id .. " : absent du Roster" }
	end
	local b = cfg.Bounds
	if not inBounds(entry.SpeedModifier, b.SpeedModifierMin, b.SpeedModifierMax) then
		table.insert(errors, id .. ".SpeedModifier : hors bornes RG-CHR-05")
	end
	if not inBounds(entry.M1DamageMultiplier, b.M1DamageMultiplierMin, b.M1DamageMultiplierMax) then
		table.insert(errors, id .. ".M1DamageMultiplier : hors bornes RG-CHR-05")
	end
	local kit = cfg.Kits[id]
	if kit == nil then
		-- Un combattant « bientôt » ou retiré peut ne pas avoir de kit ; un actif doit en avoir un.
		if entry.Status == cfg.Tech.StatusActive then
			table.insert(errors, id .. " : actif sans kit")
		end
		return #errors == 0, errors
	end
	for _, slotName in cfg.SlotNames do
		validateAbility(cfg, id .. "." .. slotName, kit.Abilities and kit.Abilities[slotName], errors)
	end
	validateUltimate(cfg, id .. "." .. cfg.UltimateSlotName, kit.Ultimate, errors)
	return #errors == 0, errors
end

-- Validation de tout le registre. Retourne ok et les erreurs ; un combattant invalide n'est pas jouable.
function Registry.validateAll(config: any?): (boolean, { string })
	local cfg = cfgOf(config)
	local all = {}
	for id in cfg.Roster do
		local _, errors = Registry.validateFighter(id, cfg)
		for _, message in errors do
			table.insert(all, message)
		end
	end
	if not Registry.isPlayable(cfg.DefaultFighterId, cfg) then
		table.insert(all, "DefaultFighterId : combattant par défaut non jouable")
	end
	return #all == 0, all
end

-- RG-CHR-03 : changement dans le hub seulement, hors file et hors match, au plus une fois par ChangeCooldown.
-- Retourne ok et un motif de refus (clé courte, traduite par l'UI : fighters.<motif>).
function Registry.canSelect(request: SelectRequest, config: any?): (boolean, string?)
	local cfg = cfgOf(config)
	local t = cfg.Tech
	if type(request.requested) ~= "string" or cfg.Roster[request.requested] == nil then
		return false, t.Refusals.Unknown
	end
	if not Registry.isPlayable(request.requested, cfg) then
		return false, t.Refusals.Unavailable
	end
	if request.inMatch then
		return false, t.Refusals.NotInHub
	end
	if request.context == t.QueueContext then
		return false, t.Refusals.InQueue
	end
	if request.context ~= nil and table.find(t.SwapContexts, request.context) == nil then
		return false, t.Refusals.NotInHub
	end
	if request.current == request.requested then
		return false, t.Refusals.Already
	end
	if request.readyAt ~= nil and request.now < request.readyAt then
		return false, t.Refusals.Cooldown
	end
	return true, nil
end

-- Vitesse de marche d'un combattant (RG-CHR-05) : base × SpeedModifier borné. Destinée à CombatService
-- (seul propriétaire de WalkSpeed, demande d'évolution DE-1 du rapport T-010).
function Registry.walkSpeed(base: number, id: string?, config: any?): number
	local cfg = cfgOf(config)
	local entry = if type(id) == "string" then cfg.Roster[id] else nil
	local modifier = if entry then entry.SpeedModifier else 1
	return base * math.clamp(modifier, cfg.Bounds.SpeedModifierMin, cfg.Bounds.SpeedModifierMax)
end

return Registry
