--!strict
-- HudController : E-09 HUD de combat PC et HUD d'E-10 sur mobile, dans UB_HudGui (T-012 ; alpha-ux.md §3.9,
-- §3.9.1, §3.10 ; FON-NAV-008, MQ-03, MQ-04 ; CA-NAV-008-1, CA-NAV-008-2 ; RG-NAV-02, RG-NAV-12).
-- Vitals : PV (Humanoid.HealthChanged, MaxHealth), garde (UB_Guard, UB_State), Éveil (UB_Awakening) ; maxima des
-- jauges lus dans Config.Combat. Barre de capacités PC : Heavy, Ability1 à 4, Dash (Slot + Cooldowns,
-- UB_CdEnd_*), touche affichée ; ultime signalé par la touche sur la jauge d'Éveil pleine.
-- Règle « écran étroit » (Layout.isNarrow) recalculée sur signaux (AbsoluteSize de la barre et de l'écran), sans
-- boucle. Mobile : disposition §3.10, barre masquée (les boutons de TouchController portent les recharges), fil des
-- KO masqué si le bloc tactile le recouvrirait (Layout.mobileHud, AN-05 de T-007).
-- Aussi : RoundInfo et fil des KO (MatchEvent), combo et annonces (CombatEvent Impact), bouton Paramètres,
-- mesure de performance (settings.showPerf). Cinématique (UB_State) : motif UIState qui masque HUD et bloc tactile.
-- Logique pure : HudModel et Layout (tests/UIHud.spec.luau, tests/UILayout.spec.luau). Le client ne décide de rien.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local Slot = require("./Slot")
local Cooldowns = require("./Cooldowns")
local UIState = require("./UIState")
local HudModel = require("./HudModel")
local Layout = require("./Layout")
local Observe = require("./Observe")
local Preferences = require("../../Input/Preferences")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConfigFolder = Shared:WaitForChild("Config")
local CombatConfig = require(ConfigFolder:WaitForChild("Combat")) :: any
local FightersConfig = require(ConfigFolder:WaitForChild("Fighters")) :: any
local PvpConfig = require(ConfigFolder:WaitForChild("Pvp")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local HudController = {}

local C = Kit.C
local HUD = C.Hud
local A = C.Attributes
local EVENTS = C.MatchEvents

type SlotEntry = { frame: any, slot: any, key: any }

local gui: any = nil
local ui: { [string]: any } = {} -- éléments créés (Vitals, barres, étiquettes)
local slots: { [string]: SlotEntry } = {}
local humanoid: Humanoid? = nil
local healthConnections: { RBXScriptConnection } = {}
local lastHealth = 1
local stateValue: any = nil
local guardValue: any = nil
local fighterId: string? = nil
local missingLogged: { [string]: boolean } = {}
local stopGuardBlink: (() -> ())? = nil
local stopGlow: (() -> ())? = nil
local feedLines: { any } = {}
local feedMax = HUD.KillFeedLines
local feedOrder = 0
local combo = HudModel.newCombo()
local flashToken = 0
local perfToken = 0
local frameConnection: RBXScriptConnection? = nil
local match: { scores: any, round: number?, endsAt: number?, stoppedAt: number? } =
	{ scores = nil, round = nil, endsAt = nil, stoppedAt = nil }
local timerToken = 0

local function layers()
	return HudModel.layers(UIState.getContext(), UIState.hudHidden(), UIState.touchHidden(), Kit.isTouch(), C)
end

-- Replace un élément selon une spec §3.x (les contraintes de taille de la spec précédente sont retirées).
local function reposition(instance: any, spec: any)
	local constraint = instance:FindFirstChildOfClass("UISizeConstraint")
	if constraint then
		constraint:Destroy()
	end
	instance.SizeConstraint = Enum.SizeConstraint.RelativeXY
	Kit.place(instance, spec)
end

-- Visibilité ---------------------------------------------------------------------------------------------------

local function refreshVisibility()
	if gui == nil then
		return
	end
	local touch = Kit.isTouch()
	local view = layers()
	gui.Enabled = HudModel.hudEnabled(view.hud, humanoid ~= nil)
	ui.roundInfo.Visible = view.roundInfo
	local viewport = Kit.viewport()
	local clear = Layout.mobileHud(viewport.X, viewport.Y, C, view.withHub).killFeedVisible
	-- §3.9.1 « Vide » : fil des KO vide => cadre invisible.
	ui.killFeed.Visible = HudModel.killFeedVisible(view.killFeed, touch, clear) and #feedLines > 0
	ui.combo.Visible = view.combo and HudModel.comboVisible(combo.count, C)
	ui.settings.Visible = view.settingsButton
end

-- Disposition (profil, écran étroit, hub) ---------------------------------------------------------------------

-- §3.9 règle « écran étroit » : bord gauche mesuré de la barre (AbsolutePosition), ou calculé (Layout) tant que
-- la couche n'est pas encore rendue.
local function computeNarrow(): boolean
	local size = gui.AbsoluteSize
	if size.X <= 0 then
		local viewport = Kit.viewport()
		return Layout.pcHud(viewport.X, viewport.Y, C).narrow
	end
	local bar = ui.abilityBar
	local barLeft = if gui.Enabled and bar.AbsoluteSize.X > 0
		then bar.AbsolutePosition.X - gui.AbsolutePosition.X
		else Layout.pcAbilityBar(size.X, size.Y, C).left
	return Layout.isNarrow(barLeft, size.X, C)
end

local function refreshAwakeningKey()
	if Kit.isTouch() then
		Kit.setText(ui.awakeningKey, "hud.ultimate_ready")
		return
	end
	Kit.setTextFn(ui.awakeningKey, function()
		local key = Kit.S.format(Kit.F.KeyTag, { key = Kit.F.KeyNames[FightersConfig.UltimateSlotName] })
		return key .. Kit.F.Separator .. Kit.S.get("hud.ultimate_ready")
	end)
end

local function trimFeed()
	while #feedLines > feedMax do
		local line = table.remove(feedLines, 1)
		line:Destroy()
	end
	for _, line in feedLines do
		line.Size = UDim2.fromScale(1, 1 / feedMax)
	end
end

local function applyLayout()
	if gui == nil then
		return
	end
	local touch = Kit.isTouch()
	local view = layers()
	local layout = HudModel.hudLayout(touch, not touch and computeNarrow(), view.withHub, C)
	reposition(ui.vitals, layout.vitals)
	reposition(ui.awakening, layout.awakening)
	reposition(ui.health, layout.health)
	reposition(ui.guard, layout.guard)
	reposition(ui.killFeed, layout.killFeed)
	reposition(ui.roundInfo, layout.roundInfo)
	reposition(ui.combo, layout.combo)
	reposition(ui.settings, layout.settings)
	reposition(ui.perf, layout.perf)
	ui.abilityBar.Visible = layout.abilityBar
	gui:SetAttribute("UB_HudNarrow", layout.narrow) -- lecture en Studio (scénario de T-012-preuves.md)
	feedMax = layout.killFeedLines
	trimFeed()
	refreshAwakeningKey()
	refreshVisibility()
end

-- Vitals ---------------------------------------------------------------------------------------------------------

local function setHealth(health: number?, maxHealth: number?)
	local fraction = HudModel.healthFraction(health, maxHealth)
	ui.healthFill.Size = UDim2.fromScale(fraction, 1)
	ui.healthFill.BackgroundColor3 = Kit.color(HudModel.healthColor(fraction, 1, C))
	if HudModel.healthTrail(lastHealth, fraction) == "drop" then
		Kit.tween(ui.healthTrail, HUD.TrailDelay, { Size = UDim2.fromScale(fraction, 1) })
	else
		ui.healthTrail.Size = UDim2.fromScale(fraction, 1)
	end
	lastHealth = fraction
	local current, max = HudModel.healthText(health, maxHealth)
	if current ~= nil then
		Kit.setText(ui.healthText, Kit.F.Fraction, { cur = current, max = max })
	else
		Kit.setText(ui.healthText, "common.placeholder_value") -- §3.9.1 « Chargement » : « — »
	end
end

local function attachHumanoid(newHumanoid: Humanoid?)
	for _, connection in healthConnections do
		connection:Disconnect()
	end
	table.clear(healthConnections)
	humanoid = newHumanoid
	lastHealth = 1
	if newHumanoid then
		local function update()
			setHealth(newHumanoid.Health, newHumanoid.MaxHealth)
		end
		table.insert(healthConnections, newHumanoid.HealthChanged:Connect(update))
		table.insert(healthConnections, newHumanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update))
		update()
	else
		setHealth(nil, nil)
	end
	refreshVisibility()
end

local function refreshGuard()
	local view = HudModel.guard(stateValue, guardValue, C, CombatConfig.Guard.Max)
	ui.guard.Visible = view.visible
	Kit.tween(ui.guardFill, HUD.GaugeTween, { Size = UDim2.fromScale(view.fraction, 1) })
	if view.low and stopGuardBlink == nil then
		ui.guardFill.BackgroundColor3 = Kit.color("Guard")
		stopGuardBlink = Kit.loop(ui.guardFill, HUD.BlinkTween, { BackgroundColor3 = Kit.color("GuardLow") })
	elseif not view.low and stopGuardBlink then
		stopGuardBlink()
		stopGuardBlink = nil
		ui.guardFill.BackgroundColor3 = Kit.color("Guard")
	end
end

local function refreshAwakening(value: any)
	local view = HudModel.awakening(value, C, CombatConfig.Awakening.Max)
	Kit.tween(ui.awakeningFill, HUD.GaugeTween, { Size = UDim2.fromScale(view.fraction, 1) })
	ui.awakeningKey.Visible = view.full
	-- §3.9 : lueur pulsée démarrée à plein, arrêtée en dessous.
	if view.full and stopGlow == nil then
		ui.glow.ImageTransparency = 1
		stopGlow = Kit.loop(ui.glow, HUD.GlowPulse, { ImageTransparency = 0 })
	elseif not view.full and stopGlow then
		stopGlow()
		stopGlow = nil
		ui.glow.ImageTransparency = 1
	end
end

local function onState(value: any)
	stateValue = value
	refreshGuard()
	UIState.setReason(HUD.CinematicReason, HudModel.isCinematic(value, C))
end

local function buildVitals()
	local vitals = Kit.new("Frame", { Name = "Vitals", BackgroundTransparency = 1 })
	Kit.place(vitals, HUD.VitalsWide)
	local awakening, awakeningFill = Kit.bar(vitals, "AwakeningBar", HUD.Awakening, "Awakening")
	local glow = Kit.imageLabel(awakening, "Glow", HUD.Glow, "GlowUltimate")
	glow.ImageTransparency = 1
	local awakeningKey = Kit.label(awakening, "AwakeningKey", HUD.AwakeningKey, nil, nil, { bold = true })
	awakeningKey.Visible = false

	local health = Kit.new("Frame", { Name = "HealthBar", BackgroundColor3 = Kit.color("Track"), BorderSizePixel = 0 })
	Kit.place(health, HUD.Health)
	Kit.corner(health, C.ButtonCorner)
	local trail = Kit.new("Frame", {
		Name = "HealthTrail",
		BackgroundColor3 = Kit.color("HealthTrail"),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = C.ZIndex.Text,
		Parent = health,
	})
	Kit.corner(trail, C.ButtonCorner)
	local fill = Kit.new("Frame", {
		Name = "HealthFill",
		BackgroundColor3 = Kit.color("Health"),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = C.ZIndex.Overlay,
		Parent = health,
	})
	Kit.corner(fill, C.ButtonCorner)
	local text = Kit.label(health, "HealthText", HUD.HealthText, "common.placeholder_value", nil, { bold = true })
	health.Parent = vitals

	local guard, guardFill = Kit.bar(vitals, "GuardBar", HUD.Guard, "Guard")
	guard.Visible = false
	vitals.Parent = gui

	ui.vitals = vitals
	ui.awakening = awakening
	ui.awakeningFill = awakeningFill
	ui.glow = glow
	ui.awakeningKey = awakeningKey
	ui.health = health
	ui.healthTrail = trail
	ui.healthFill = fill
	ui.healthText = text
	ui.guard = guard
	ui.guardFill = guardFill
end

-- Barre de capacités PC -----------------------------------------------------------------------------------------

local function refreshKeys()
	local dashKey = Preferences.get("dashKey")
	for name, entry in slots do
		local keyName = HudModel.slotKeyName(name, dashKey, Kit.F.KeyNames, C)
		if keyName ~= nil then
			Kit.setText(entry.key, Kit.F.KeyTag, { key = keyName })
		else
			Kit.clearText(entry.key)
		end
	end
end

-- §3.9.1 « Vide » : capacité absente du kit => emplacement retiré (la barre se resserre) et absence journalisée.
local function refreshSlots()
	local abilities = HudModel.abilitySet(fighterId, FightersConfig.Kits, FightersConfig.SlotNames)
	local shown = HudModel.pcSlots(abilities, C, FightersConfig.SlotNames)
	for name, entry in slots do
		local visible = table.find(shown, name) ~= nil
		entry.frame.Visible = visible
		entry.slot.setIcon(HudModel.slotIconId(fighterId, name, C))
		local tag = tostring(fighterId) .. "/" .. name
		if not visible and not missingLogged[tag] then
			missingLogged[tag] = true
			warn("[HudController] capacité absente de la configuration du combattant : " .. tag)
		end
	end
end

local function buildAbilityBar()
	local bar = Kit.new("Frame", { Name = "AbilityBar", BackgroundTransparency = 1 })
	Kit.place(bar, HUD.AbilityBar)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, HUD.SlotPaddingPx),
		Parent = bar,
	})
	for order, name in HUD.Slots do
		-- Cadre (pas de bouton) : la barre PC n'a pas d'action au clic et ne capte pas le clic gauche (M1).
		local frame = Kit.new("Frame", {
			Name = name,
			LayoutOrder = order,
			BackgroundColor3 = Kit.color("Panel"),
			BackgroundTransparency = C.Transparency.Panel,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			ZIndex = C.ZIndex.Content,
		})
		Kit.new("UIAspectRatioConstraint", {
			AspectRatio = 1,
			DominantAxis = Enum.DominantAxis.Height,
			Parent = frame,
		})
		Kit.corner(frame, 0, C.CornerPx)
		local slot = Slot.decorate(frame, HudModel.slotIconId(fighterId, name, C), name == HUD.DashSlot)
		local key = Kit.label(frame, "Key", HUD.SlotKey, nil, nil, { bold = true })
		frame.Parent = bar
		slots[name] = { frame = frame, slot = slot, key = key }
		Cooldowns.watch(name, slot.apply)
	end
	bar.Parent = gui
	ui.abilityBar = bar
end

-- RoundInfo (Match seulement) -----------------------------------------------------------------------------------

local function roundDuration(): number?
	local mode = PvpConfig.Modes[HUD.RoundMode]
	return if mode then mode.RoundDuration else nil
end

local function renderRound(): boolean
	local now = match.stoppedAt or Kit.now()
	local info = HudModel.roundInfo(match.scores, Kit.player.UserId, match.endsAt, now, C, roundDuration())
	local time = string.format(Kit.F.Timer, info.minutes, info.seconds)
	Kit.setText(ui.roundScore, Kit.F.ScoreLine, { a = info.mine, b = info.other, time = time })
	if match.round ~= nil then
		Kit.setText(ui.roundLabel, "match.round", { n = match.round })
	else
		Kit.clearText(ui.roundLabel)
	end
	return info.running and match.stoppedAt == nil
end

-- Chrono : un rafraîchissement par TimerTick (task.delay en chaîne) tant que le round court.
local function startTimer()
	timerToken += 1
	local token = timerToken
	local function tick()
		if token ~= timerToken then
			return
		end
		if renderRound() then
			task.delay(HUD.TimerTick, tick)
		end
	end
	tick()
end

local function buildRoundInfo()
	local panel = Kit.panel(gui, "RoundInfo", HUD.RoundInfo)
	panel.Visible = false
	ui.roundInfo = panel
	ui.roundScore = Kit.label(panel, "Score", HUD.RoundScore, nil, nil, { bold = true })
	ui.roundLabel = Kit.label(panel, "Round", HUD.RoundLabel, nil, nil, { secondary = true })
	renderRound()
end

-- Fil des KO -----------------------------------------------------------------------------------------------------

local function removeLine(line: any)
	local index = table.find(feedLines, line)
	if index then
		table.remove(feedLines, index)
	end
	line:Destroy()
	refreshVisibility()
end

local function pushFeed(payload: any)
	local entry = HudModel.feedEntry(payload)
	if entry == nil then
		return
	end
	feedOrder += 1
	local spec = HudModel.killFeedSpec(Kit.isTouch(), layers().withHub, C)
	local line = Kit.label(ui.killFeed, "Line", { Size = { 1, 1 / feedMax }, MaxText = spec.MaxText }, nil, nil, {
		align = Enum.TextXAlignment.Right,
	})
	line.LayoutOrder = feedOrder
	if entry.killer ~= nil then
		local killer, victim = Observe.nameOf(entry.killer), Observe.nameOf(entry.victim)
		Kit.setText(line, Kit.F.FeedLine, { killer = killer, victim = victim })
	else
		Kit.setText(line, "hud.ko_env", { name = Observe.nameOf(entry.victim) })
	end
	table.insert(feedLines, line)
	trimFeed()
	refreshVisibility()
	task.delay(HUD.KillFeedDuration, function()
		if line.Parent ~= nil then
			removeLine(line)
		end
	end)
end

local function clearFeed()
	for _, line in feedLines do
		line:Destroy()
	end
	table.clear(feedLines)
end

local function buildKillFeed()
	local feed = Kit.new("Frame", { Name = "KillFeed", BackgroundTransparency = 1 })
	Kit.place(feed, HUD.KillFeed)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = feed,
	})
	feed.Visible = false
	feed.Parent = gui
	ui.killFeed = feed
end

-- Événements de match (MatchEvent) : score, rounds, KO. Les annonces plein écran relèvent d'E-08 (priorité 3).
local function onMatchEvent(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local kind = payload.type
	if kind == EVENTS.Prep then
		match.round = if type(payload.round) == "number" then payload.round else match.round
		match.endsAt = nil
		match.stoppedAt = nil
		timerToken += 1
		renderRound()
	elseif kind == EVENTS.RoundStart then
		match.round = if type(payload.round) == "number" then payload.round else match.round
		match.endsAt = if type(payload.endsAt) == "number" then payload.endsAt else nil
		match.stoppedAt = nil
		startTimer()
	elseif kind == EVENTS.RoundEnd then
		match.stoppedAt = Kit.now()
		timerToken += 1
		renderRound()
	elseif kind == EVENTS.Score then
		match.scores = payload.scores
		renderRound()
	elseif kind == EVENTS.KO then
		pushFeed(payload)
	elseif kind == EVENTS.Results or kind == EVENTS.ReturnToHub then
		match.scores, match.round, match.endsAt, match.stoppedAt = nil, nil, nil, nil
		timerToken += 1
		clearFeed()
		renderRound()
		refreshVisibility()
	end
end

-- Combo et annonces (CombatEvent Impact) --------------------------------------------------------------------------

local function refreshCombo()
	if HudModel.comboVisible(combo.count, C) then
		Kit.setText(ui.combo, "hud.combo", { n = combo.count })
	end
	refreshVisibility()
end

local function showFlash(key: string)
	flashToken += 1
	local token = flashToken
	Kit.setText(ui.flash, key)
	ui.flash.Visible = true
	task.delay(HUD.StatusFlashDuration, function()
		if token == flashToken then
			ui.flash.Visible = false
		end
	end)
end

local function onCombatEvent(payload: any)
	if type(payload) ~= "table" or payload.type ~= C.CombatEvents.Impact then
		return
	end
	local fromMe = Observe.isLocal(payload.source)
	local onMe = Observe.isLocal(payload.target)
	if fromMe and HudModel.isHit(payload.kind, C) then
		local now = os.clock()
		HudModel.comboHit(combo, now, C)
		refreshCombo()
		-- PO-06 : remise à 0 après ComboResetAfter sans nouveau coup.
		task.delay(HUD.ComboResetAfter, function()
			if combo.last == now then
				combo.count = 0
				combo.last = nil
				refreshCombo()
			end
		end)
	end
	local key = HudModel.flashFor(payload.kind, fromMe or onMe, C)
	if key ~= nil then
		showFlash(key)
	end
end

-- Paramètres et performance ----------------------------------------------------------------------------------------

local function setPerf(enabled: any)
	perfToken += 1
	local token = perfToken
	if frameConnection then
		frameConnection:Disconnect()
		frameConnection = nil
	end
	ui.perf.Visible = enabled == true
	if enabled ~= true then
		return
	end
	-- Images comptées seulement tant que l'option est active ; affichage rafraîchi une fois par PerfInterval.
	local frames = 0
	local since = os.clock()
	frameConnection = RunService.RenderStepped:Connect(function()
		frames += 1
	end)
	Kit.setText(ui.perf, "common.placeholder_value")
	local function tick()
		if token ~= perfToken then
			return
		end
		local now = os.clock()
		local elapsed = now - since
		local fps = if elapsed > 0 then math.round(frames / elapsed) else 0
		frames = 0
		since = now
		local ping = math.round(Kit.player:GetNetworkPing() * HUD.MsPerSecond)
		Kit.setText(ui.perf, "hud.perf", { ping = ping, fps = fps })
		task.delay(HUD.PerfInterval, tick)
	end
	task.delay(HUD.PerfInterval, tick)
end

local function buildOverlays()
	ui.combo = Kit.label(gui, "ComboCounter", HUD.Combo, nil, nil, { bold = true })
	ui.combo.Visible = false
	ui.flash = Kit.label(gui, "StatusFlash", HUD.StatusFlash, nil, nil, { bold = true })
	ui.flash.Visible = false
	ui.settings = Kit.iconButton(gui, "SettingsButton", HUD.SettingsButton, "MenuSettings")
	ui.settings.Activated:Connect(function()
		UIState.openMenu(HUD.SettingsMenu)
	end)
	ui.perf = Kit.label(gui, "PerfLabel", HUD.Perf, nil, nil, { secondary = true })
	ui.perf.Visible = false
end

function HudController.Start()
	gui = Kit.screenGui("UB_HudGui")
	buildVitals()
	buildAbilityBar()
	buildRoundInfo()
	buildKillFeed()
	buildOverlays()

	Observe.player(A.FighterId, function(value: any)
		fighterId = if type(value) == "string" then value else nil
		refreshSlots()
	end)
	Observe.fighter(A.State, onState)
	Observe.fighter(A.Guard, function(value: any)
		guardValue = value
		refreshGuard()
	end)
	Observe.fighter(A.Awakening, refreshAwakening)
	setHealth(nil, nil) -- §3.9.1 « Chargement » : barre pleine et « — » jusqu'au personnage
	Observe.character(function(_character: Model, newHumanoid: Humanoid)
		attachHumanoid(newHumanoid)
	end)
	Kit.player.CharacterRemoving:Connect(function()
		attachHumanoid(nil)
	end)
	Preferences.onChanged("dashKey", refreshKeys)
	Preferences.onChanged("showPerf", setPerf)
	UIState.onContextChanged(applyLayout)
	UIState.onReasonsChanged(refreshVisibility)
	Kit.onProfile(applyLayout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	ui.abilityBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	Kit.onViewport(applyLayout)
	refreshKeys()
	setPerf(Preferences.get("showPerf"))
	applyLayout()

	-- Événements serveur en dernier : NetClient.on attend la réplication des Remotes.
	NetClient.on("MatchEvent", onMatchEvent)
	NetClient.on("CombatEvent", onCombatEvent)
end

return HudController
