--!strict
-- UI/HudModel : logique pure du HUD, des annonces de match et de l'écran de fin (T-012 ; alpha-ux.md §3.2 à §3.13).
-- Aucun accès à `game` : configuration (Config.UI) et horloge passées en paramètre. Testé sous Lune
-- (tests/UIHud.spec.luau). Les contrôleurs n'y ajoutent que la création des instances et les abonnements.

local Layout = require("./Layout")

local HudModel = {}

-- §1.6 : couleur de la barre de PV (nom de Config.UI.Colors).
function HudModel.healthColor(health: number, maxHealth: number, ui: any): string
	if maxHealth <= 0 then
		return "Health"
	end
	return if health / maxHealth < ui.Thresholds.HealthLow then "HealthLow" else "Health"
end

-- §3.9.1 « Chargement » : valeur manquante => barre pleine.
function HudModel.healthFraction(health: number?, maxHealth: number?): number
	if health == nil or maxHealth == nil or maxHealth <= 0 then
		return 1
	end
	return Layout.clamp(health / maxHealth, 0, 1)
end

-- Maximum d'une jauge : valeur de Config.Combat (Guard.Max, Awakening.Max) si fournie, sinon Thresholds.GaugeFull.
local function gaugeMax(max: number?, ui: any): number
	return if type(max) == "number" and max > 0 then max else ui.Thresholds.GaugeFull
end

-- §3.9 : garde visible si le joueur bloque ou si elle n'est pas pleine ; « basse » sous 25.
-- `max` = Config.Combat.Guard.Max (valeur [EQ] lue en configuration, jamais dans l'UI).
function HudModel.guard(state: string?, guard: number?, ui: any, max: number?)
	local full = gaugeMax(max, ui)
	local value = if type(guard) == "number" then guard else full
	return {
		fraction = Layout.clamp(value / full, 0, 1),
		visible = state == ui.States.Blocking or value < full,
		low = value < ui.Thresholds.GuardLow,
	}
end

-- §3.9 : Éveil ; « G » et lueur seulement quand la jauge est pleine. `max` = Config.Combat.Awakening.Max.
function HudModel.awakening(value: number?, ui: any, max: number?)
	local full = gaugeMax(max, ui)
	local v = if type(value) == "number" then value else 0
	return { fraction = Layout.clamp(v / full, 0, 1), full = v >= full }
end

-- §1.1, §3.9 à §3.11, RG-NAV-02, RG-NAV-12 : visibilité des couches et des éléments.
function HudModel.layers(context: string?, hudHidden: boolean, touchHidden: boolean, isTouch: boolean, ui: any)
	local hud = Layout.contextIn(context, ui.Hud.VisibleContexts) and not hudHidden
	local withHub = Layout.contextIn(context, ui.Hud.HubContexts)
	return {
		hub = Layout.contextIn(context, ui.Hub.VisibleContexts) and not hudHidden,
		hud = hud,
		withHub = withHub,
		touch = isTouch and context ~= nil and not touchHidden,
		roundInfo = hud and context == ui.Contexts.Match,
		killFeed = hud and context ~= ui.Contexts.Training,
		combo = hud and context ~= ui.Contexts.Training,
		trainingPanel = hud and context == ui.Contexts.Training,
		settingsButton = hud and not withHub,
	}
end

-- §3.9 HealthText « 72 / 100 » : PV arrondis au supérieur (un combattant vivant n'affiche jamais 0) ;
-- nil si la valeur manque (§3.9.1 « Chargement » : « — »).
function HudModel.healthText(health: number?, maxHealth: number?): (number?, number?)
	if type(health) ~= "number" or type(maxHealth) ~= "number" or maxHealth <= 0 then
		return nil, nil
	end
	return math.ceil(Layout.clamp(health, 0, maxHealth)), math.ceil(maxHealth)
end

-- §3.9 / §3.10 : emplacements des éléments de Vitals selon le profil, la règle « écran étroit » et la
-- cohabitation avec le hub (mobile : Vitals descend sous la rangée du hub). Retourne des specs de Config.UI.
function HudModel.vitalsSpecs(isTouch: boolean, narrow: boolean, withHub: boolean, ui: any)
	local hud = ui.Hud
	if isTouch then
		local vitals = hud.VitalsTouch
		if withHub then
			vitals = table.clone(hud.VitalsTouch)
			vitals.Pos = { hud.VitalsTouch.Pos[ui.Axis.X], hud.VitalsTouchWithHubY }
		end
		return { vitals = vitals, health = hud.HealthTouch, awakening = hud.AwakeningTouch, guard = hud.Guard }
	end
	return {
		vitals = if narrow then hud.VitalsNarrow else hud.VitalsWide,
		health = hud.Health,
		awakening = hud.Awakening,
		guard = hud.Guard,
	}
end

-- §3.9 / §3.10 : fil des KO (spec et nombre de lignes). PC avec hub : descend sous l'en-tête du hub.
function HudModel.killFeedSpec(isTouch: boolean, withHub: boolean, ui: any): (any, number)
	local hud = ui.Hud
	if isTouch then
		return hud.KillFeedTouch, hud.KillFeedLinesTouch
	end
	if withHub then
		local spec = table.clone(hud.KillFeed)
		spec.Pos = { hud.KillFeed.Pos[ui.Axis.X], hud.KillFeedWithHubY }
		return spec, hud.KillFeedLines
	end
	return hud.KillFeed, hud.KillFeedLines
end

-- §3.9 + AN-05 : fil des KO visible si la couche le permet et, sur mobile, s'il ne passe pas sous le bloc tactile
-- (`clearOfCluster` = Layout.mobileHud(...).killFeedVisible).
function HudModel.killFeedVisible(layerKillFeed: boolean, isTouch: boolean, clearOfCluster: boolean): boolean
	return layerKillFeed and (not isTouch or clearOfCluster)
end

-- §3.9 / §3.10 : disposition complète du HUD (specs de Config.UI) selon le profil, la règle « écran étroit »
-- (`narrow`, Layout.isNarrow) et la cohabitation avec le hub. Mobile : barre de capacités masquée (les boutons
-- tactiles portent les temps de recharge), éléments déplacés pour ne jamais recouvrir le bloc tactile.
function HudModel.hudLayout(isTouch: boolean, narrow: boolean, withHub: boolean, ui: any)
	local hud = ui.Hud
	local vitals = HudModel.vitalsSpecs(isTouch, narrow, withHub, ui)
	local killFeed, lines = HudModel.killFeedSpec(isTouch, withHub, ui)
	return {
		vitals = vitals.vitals,
		health = vitals.health,
		awakening = vitals.awakening,
		guard = vitals.guard,
		killFeed = killFeed,
		killFeedLines = lines,
		roundInfo = if isTouch then hud.RoundInfoTouch else hud.RoundInfo,
		combo = if isTouch then hud.ComboTouch else hud.Combo,
		settings = if isTouch then hud.SettingsButtonTouch else hud.SettingsButton,
		perf = if isTouch then hud.PerfTouch else hud.Perf,
		abilityBar = not isTouch,
		narrow = narrow and not isTouch,
		showKeys = not isTouch, -- §1.5 : touches affichées seulement au clavier
	}
end

-- §3.9 HealthTrail : après une perte, la traînée reste à l'ancienne valeur puis rattrape (« drop ») ;
-- un soin ou une nouvelle vie la recale tout de suite (« snap »).
function HudModel.healthTrail(previous: number, current: number): string
	return if current < previous then "drop" else "snap"
end

-- §3.9.1 « Chargement » : HUD masqué tant que le personnage n'est pas chargé.
function HudModel.hudEnabled(layerHud: boolean, characterReady: boolean): boolean
	return layerHud and characterReady
end

-- RG-NAV-12, §3.9 : en cinématique (UB_State = "Cinematic"), HUD et bloc tactile sont masqués.
function HudModel.isCinematic(state: any, ui: any): boolean
	return state == ui.States.Cinematic
end

-- §3.9 Slot.Key : touche affichée ([R], [1] à [4], [E] ou [Q] selon settings.dashKey).
function HudModel.slotKeyName(slot: string, dashKey: any, keyNames: { [string]: string }, ui: any): string?
	if slot == ui.Hud.DashSlot then
		if type(dashKey) == "string" and table.find(ui.DashKeys, dashKey) ~= nil then
			return dashKey
		end
		return ui.Settings.Defaults.dashKey
	end
	return keyNames[slot]
end

-- §3.9 Slot.Icon : UB_Icon_Action_Heavy / _Dash, sinon UB_Icon_<Fighter>_<Slot>.
function HudModel.slotIconId(fighterId: string?, slot: string, ui: any): string?
	local actionIcon = ui.Icons[slot]
	if actionIcon ~= nil then
		return actionIcon
	end
	if fighterId == nil then
		return nil
	end
	return ui.Icons.FighterSlotPrefix .. fighterId .. "_" .. slot
end

-- Capacités présentes dans le kit d'un combattant ({ [slot] = true }) ; nil si le combattant est inconnu.
function HudModel.abilitySet(fighterId: any, kits: any, slotNames: { string }): { [string]: boolean }?
	local kit = if type(fighterId) == "string" and type(kits) == "table" then kits[fighterId] else nil
	if type(kit) ~= "table" or type(kit.Abilities) ~= "table" then
		return nil
	end
	local set = {}
	for _, slot in slotNames do
		if kit.Abilities[slot] ~= nil then
			set[slot] = true
		end
	end
	return set
end

-- §3.9.1 « Vide » : emplacements de la barre PC. Une capacité absente du kit est retirée (la barre se resserre).
function HudModel.pcSlots(abilities: { [string]: boolean }?, ui: any, slotNames: { string }): { string }
	local out = {}
	for _, slot in ui.Hud.Slots do
		local isAbility = table.find(slotNames, slot) ~= nil
		if not isAbility or abilities == nil or abilities[slot] then
			table.insert(out, slot)
		end
	end
	return out
end

-- §3.9 RoundInfo : score (joueur local, adversaire) et chrono restant du round (minutes, secondes).
-- Sans fin de round connue (préparation) : `idleSeconds` (durée d'un round, Config.Pvp) est affiché, chrono arrêté.
function HudModel.roundInfo(
	scores: any,
	localUserId: number,
	endsAt: number?,
	now: number,
	ui: any,
	idleSeconds: number?
)
	local mine, other = HudModel.scoreLine(scores, localUserId)
	local hasEnd = type(endsAt) == "number"
	local remaining = if hasEnd then math.max((endsAt :: number) - now, 0) else math.max(idleSeconds or 0, 0)
	local minutes, seconds = Layout.minutesSeconds(remaining, ui)
	return { mine = mine, other = other, minutes = minutes, seconds = seconds, running = hasEnd and remaining > 0 }
end

-- §3.9 KillFeed : ligne d'un MatchEvent KO { killerUserId?, victimUserId }. nil si la victime manque.
-- killer nil => KO sans auteur (environnement) : clé hud.ko_env.
function HudModel.feedEntry(payload: any): { killer: number?, victim: number }?
	if type(payload) ~= "table" or type(payload.victimUserId) ~= "number" then
		return nil
	end
	local killer = if type(payload.killerUserId) == "number" then payload.killerUserId else nil
	return { killer = killer, victim = payload.victimUserId }
end

-- §3.9 StatusFlash : clé à afficher pour un impact, seulement s'il concerne le joueur local (source ou cible).
function HudModel.flashFor(kind: string?, involved: boolean, ui: any): string?
	if not involved then
		return nil
	end
	return HudModel.flashKey(kind, ui)
end

-- §3.9 compteur de combo : +1 par coup confirmé ; remis à 0 après ComboResetAfter sans coup ([EQ] PO-06).
export type Combo = { count: number, last: number? }

function HudModel.newCombo(): Combo
	return { count = 0, last = nil }
end

function HudModel.comboHit(combo: Combo, now: number, ui: any): number
	if combo.last ~= nil and now - (combo.last :: number) > ui.Hud.ComboResetAfter then
		combo.count = 0
	end
	combo.count += 1
	combo.last = now
	return combo.count
end

function HudModel.comboExpired(combo: Combo, now: number, ui: any): boolean
	return combo.last ~= nil and now - (combo.last :: number) > ui.Hud.ComboResetAfter
end

function HudModel.comboVisible(count: number, ui: any): boolean
	return count >= ui.Thresholds.ComboMinHits
end

-- §3.9 fil des KO : nouvelle ligne en fin de liste ; les plus anciennes sortent au-delà de `max`.
function HudModel.pushFeed(lines: { any }, line: any, max: number): { any }
	table.insert(lines, line)
	while #lines > max do
		table.remove(lines, 1)
	end
	return lines
end

-- CombatEvent « Impact » : coup confirmé ?
function HudModel.isHit(kind: string?, ui: any): boolean
	return kind ~= nil and table.find(ui.ImpactKinds.Hits, kind) ~= nil
end

-- §3.9 StatusFlash : clé pour un impact qui concerne le joueur, ou nil.
function HudModel.flashKey(kind: string?, ui: any): string?
	if kind == ui.ImpactKinds.GuardBreak then
		return "hud.guard_broken"
	elseif kind == ui.ImpactKinds.Parry then
		return "hud.parry"
	end
	return nil
end

-- §3.9 RoundInfo : victoires (joueur local, meilleur adversaire) depuis MatchEvent Score.
function HudModel.scoreLine(scores: any, localUserId: number): (number, number)
	local mine, other = 0, 0
	if type(scores) ~= "table" then
		return mine, other
	end
	for _, entry in scores do
		if type(entry) == "table" and type(entry.wins) == "number" then
			if entry.userId == localUserId then
				mine = entry.wins
			else
				other = math.max(other, entry.wins)
			end
		end
	end
	return mine, other
end

-- Signature d'un texte (clé + arguments triés) : Kit.setTextIfChanged ne réécrit un libellé que si elle change
-- (décomptes rafraîchis à chaque image). Clé absente => "" (texte vide).
function HudModel.textSignature(key: string?, args: { [string]: any }?): string
	if key == nil then
		return ""
	end
	local parts = { key }
	if args ~= nil then
		local names = {}
		for name in args do
			table.insert(names, tostring(name))
		end
		table.sort(names)
		for _, name in names do
			table.insert(parts, name .. "=" .. tostring((args :: any)[name]))
		end
	end
	return table.concat(parts, "\0")
end

-- §3.13 : clé du bandeau de résultat ; inconnu => nil.
function HudModel.resultKey(result: any, ui: any): string?
	if type(result) ~= "string" then
		return nil
	end
	return ui.End.ResultKeys[result]
end

-- §3.13 : note de gains selon Results.rewards.reason (Match/Rewards).
function HudModel.rewardNoteKey(rewards: any, ui: any): string?
	if type(rewards) ~= "table" or type(rewards.reason) ~= "string" then
		return nil
	end
	return ui.End.RewardReasons[rewards.reason]
end

-- §3.13 : lignes du tableau, joueur local d'abord puis score décroissant.
function HudModel.endRows(rows: any, localUserId: number): { any }
	local list = {}
	if type(rows) ~= "table" then
		return list
	end
	for _, row in rows do
		if type(row) == "table" then
			table.insert(list, row)
		end
	end
	table.sort(list, function(a, b)
		if (a.userId == localUserId) ~= (b.userId == localUserId) then
			return a.userId == localUserId
		end
		return (tonumber(a.score) or 0) > (tonumber(b.score) or 0)
	end)
	return list
end

-- §3.13 : sous NarrowTablePx, les colonnes Assist. et Bloqués passent sous le nom.
function HudModel.endColumns(tableWidthPx: number, ui: any)
	local narrow = tableWidthPx < ui.End.NarrowTablePx
	local columns, stacked = {}, {}
	for _, column in ui.End.Columns do
		if narrow and column.Narrow then
			table.insert(stacked, column)
		else
			table.insert(columns, column)
		end
	end
	return { narrow = narrow, columns = columns, stacked = stacked }
end

-- §3.12 : cérémonie MVP vue par le client (horloge serveur) ; durée bornée par RG-MVP-06.
function HudModel.mvpPhase(now: number, startAt: number, duration: number, skipAfter: number, maxDuration: number)
	local elapsed = now - startAt
	local limit = math.min(duration, maxDuration)
	return {
		started = elapsed >= 0,
		skipVisible = elapsed >= skipAfter,
		finished = elapsed >= limit,
		remaining = math.max(limit - elapsed, 0),
	}
end

-- §3.2, D-13 : "ask" (écran E-02), "default" (E enregistrée d'office : mobile, manette) ou "none" (déjà choisie).
function HudModel.dashKeyPlan(profile: string, profileDashKey: any, ui: any): string
	if type(profileDashKey) == "string" and table.find(ui.DashKeys, profileDashKey) ~= nil then
		return "none"
	end
	return if profile == "KeyboardAndMouse" then "ask" else "default"
end

-- §3.4 : état du bouton Équiper -> (clé, actif, arguments).
function HudModel.equipState(
	selected: string?,
	equipped: string?,
	status: string?,
	context: string?,
	swapReadyAt: number?,
	now: number,
	ui: any
): (string, boolean, { [string]: any }?)
	if selected == nil then
		return "fighters.select_hint", false, nil
	end
	if equipped == nil then
		return "common.loading", false, nil
	end
	if status ~= ui.FighterActiveStatus then
		return "fighters.locked_soon", false, nil
	end
	if selected == equipped then
		return "fighters.equipped", false, nil
	end
	if context == ui.Contexts.Queue then
		return "fighters.locked_queue", false, nil
	end
	if type(swapReadyAt) == "number" and swapReadyAt > now then
		return "fighters.wait_cooldown", false, { s = math.ceil(swapReadyAt - now) }
	end
	return "fighters.equip", true, nil
end

-- §3.3, RG-NAV-02 : bouton du bandeau du hub.
function HudModel.hubButton(spec: any, context: string?, supporterConfigured: boolean, ui: any)
	if spec.Disabled then
		return { visible = true, enabled = false, hint = "common.coming_soon" }
	end
	if spec.Menu == "Supporter" and not supporterConfigured then
		return { visible = false, enabled = false, hint = nil } -- §3.6 « Vide » : pass non configuré
	end
	if context == ui.Contexts.Queue and (spec.Menu == "Fighters" or spec.Menu == "Supporter") then
		return { visible = true, enabled = false, hint = "fighters.locked_queue" }
	end
	return { visible = true, enabled = true, hint = nil }
end

-- §3.7 : panneau de disque depuis ses attributs.
function HudModel.discView(attrs: { [string]: any }, now: number, ui: any)
	local a = ui.Attributes
	local stateName = attrs[a.DiscState]
	local state = if type(stateName) == "string" then ui.Discs.States[stateName] else nil
	local mode = attrs[a.DiscMode]
	local count, max = attrs[a.DiscCount], attrs[a.DiscMax]
	local args: { [string]: any } = {}
	if stateName == "Countdown" and type(attrs[a.DiscCountdownEnd]) == "number" then
		args.s = Layout.countdown(attrs[a.DiscCountdownEnd], now)
	elseif stateName == "ArenaWait" then
		args.n = attrs[a.DiscQueuePos]
	end
	return {
		modeKey = if type(mode) == "string" and ui.Discs.Modes[mode]
			then ui.Discs.Modes[mode]
			else "common.placeholder_value",
		countKey = if type(count) == "number" and type(max) == "number"
			then "disc.count"
			else "common.placeholder_value",
		countArgs = { n = count, max = max },
		stateKey = if state then state.Key else "common.placeholder_value",
		stateArgs = args,
		icon = if state then state.Icon else "Placeholder",
	}
end

return HudModel
