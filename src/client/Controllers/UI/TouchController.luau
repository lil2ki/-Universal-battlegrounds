--!strict
-- TouchController : E-10, bloc tactile à 12 boutons dans UB_TouchGui (T-012 ; alpha-ux.md §3.10, FON-NAV-010,
-- MQ-04, CA-NAV-010-2 ; RG-NAV-11, RG-NAV-12, PO-08, PO-09).
-- Disposition : Config.UI.Touch, positions en unités de S converties par TouchModel (cadre RelativeYY 0,858 × 0,66,
-- ancre (1, 1) en (0,985 ; 0,97), UIAspectRatioConstraint 1,3, UISizeConstraint 312×240 à 442×340).
-- Appuis : Input/TouchBehavior (Garde en maintien, Course en bascule, Cible : appui court = LockOn, long =
-- LockOnNext, Attaque maintenue répétée selon Touch.AttackHoldRepeats). Les actions sont publiées sur Input/Actions,
-- où les contrôleurs Combat (M1, Heavy, Block, LockOn, LockOnNext), Dash (Dash) et Fighters (Ability1 à 4,
-- Ultimate) sont abonnés et envoient les intentions par Net. Course (Sprint) : aucun abonné au 21/12/2026 (la
-- course n'est pas codée côté combat) ; le bouton publie l'action et affiche son état de bascule.
-- Ce contrôleur ne décide de rien : temps de recharge (UB_CdEnd_*), Éveil (UB_Awakening) et refus
-- (Actions.onRejected, alimenté par IntentResult) viennent du serveur.
-- Saut : Humanoid.Jump = true (et action « Jump ») ; bouton de saut Roblox masqué avec repli (PO-08).
-- Masquage (RG-NAV-12) : menu ouvert, cinématique, MVP, fin de partie, profil non tactile, personnage absent ;
-- à chaque masquage, toutes les actions maintenues ou basculées sont relâchées.
-- Préparation d'un round (drapeau UIState Arena.PrepFlag, posé par OverlayController ; §3.8, CA-PVP-003-2) : bloc
-- visible à opacité 0,5 au plus et sans effet (appuis ignorés, actions maintenues relâchées à l'entrée).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local Slot = require("./Slot")
local Cooldowns = require("./Cooldowns")
local UIState = require("./UIState")
local HudModel = require("./HudModel")
local TouchModel = require("./TouchModel")
local Observe = require("./Observe")
local Actions = require("../../Input/Actions")
local TouchBehavior = require("../../Input/TouchBehavior")
local Preferences = require("../../Input/Preferences")

local ConfigFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local FightersConfig = require(ConfigFolder:WaitForChild("Fighters")) :: any
local CombatConfig = require(ConfigFolder:WaitForChild("Combat")) :: any

local TouchController = {}

local C = Kit.C
local T = C.Touch
local A = C.Attributes
local SOURCE = "Touch"

type Entry = {
	spec: any,
	button: any,
	icon: any,
	slot: any?,
	stroke: any,
	tooltip: any,
	scale: any,
	glow: any?,
	input: InputObject?,
	stamp: number?,
}

local gui: any = nil
local entries: { [string]: Entry } = {}
local order: { string } = {}
local behavior = TouchBehavior.new(T, C.TooltipHold)
local byAction = TouchModel.buttonsByAction(C)
local humanoid: Humanoid? = nil
local fighterId: string? = nil
local awakeningFull = false
local abilities: { [string]: boolean }? = nil
local showJump = true
local repeatConnection: RBXScriptConnection? = nil
local stopGlow: (() -> ())? = nil
local tooltipShown: { [string]: boolean } = {}
local robloxJumpConnection: RBXScriptConnection? = nil
local jumpToken = 0
local jumpWarned = false
local prep = false

local function dispatch(events: { any })
	for _, event in events do
		Actions.fire(event.action, event.phase, SOURCE)
	end
end

local function stopRepeat()
	if repeatConnection then
		repeatConnection:Disconnect()
		repeatConnection = nil
	end
end

-- PO-09 : Attaque maintenue => End puis Begin à chaque cadence (une connexion seulement tant que le doigt reste posé).
local function startRepeat(action: string)
	stopRepeat()
	if not T.AttackHoldRepeats then
		return
	end
	repeatConnection = RunService.Heartbeat:Connect(function()
		dispatch(behavior:repeatDue(action, os.clock()))
	end)
end

-- Course en bascule : contour accent quand elle est active (§3.10).
local function refreshToggles()
	for _, entry in entries do
		entry.stroke.Enabled = T.ToggleActions[entry.spec.Action] == true and behavior:isToggled(entry.spec.Action)
	end
end

-- Relâche tout (menu ouvert, bloc masqué) : RG-NAV-03 et RG-NAV-12.
local function releaseAll()
	stopRepeat()
	for _, entry in entries do
		entry.input = nil
		entry.stamp = nil
	end
	dispatch(behavior:clear())
	refreshToggles()
end

local function showTooltip(entry: Entry)
	if tooltipShown[entry.spec.Id] then
		return
	end
	tooltipShown[entry.spec.Id] = true
	entry.tooltip.Visible = true
	task.delay(C.TooltipDuration, function()
		entry.tooltip.Visible = false
	end)
end

local function press(entry: Entry)
	local action = entry.spec.Action
	dispatch(behavior:press(action, os.clock()))
	if entry.spec.Id == T.JumpId and humanoid then
		humanoid.Jump = true
	end
	if action == TouchBehavior.RepeatAction then
		startRepeat(action)
	end
	refreshToggles()
	-- §3.10 : le nom du bouton sert d'info-bulle au premier appui long.
	local stamp = os.clock()
	entry.stamp = stamp
	task.delay(C.TooltipHold, function()
		if entry.stamp == stamp then
			showTooltip(entry)
		end
	end)
end

local function release(entry: Entry)
	local action = entry.spec.Action
	entry.stamp = nil
	dispatch(behavior:release(action, os.clock()))
	if action == TouchBehavior.RepeatAction then
		stopRepeat()
	end
	refreshToggles()
end

local function isPress(input: InputObject): boolean
	-- MouseButton1 : clic de l'émulateur d'appareil de Studio.
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function isOver(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel
end

-- Multi-touch : chaque bouton suit son propre InputObject jusqu'à sa fin, même si le doigt glisse hors du bouton.
local function wire(entry: Entry)
	local function finish(input: InputObject)
		if entry.input == input then
			entry.input = nil
			release(entry)
		end
	end
	entry.button.InputBegan:Connect(function(input: InputObject)
		if not isPress(input) or entry.input ~= nil or not TouchModel.acceptsPress(prep) then
			return
		end
		entry.input = input
		press(entry)
		local connection: RBXScriptConnection? = nil
		connection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if isOver(input) then
				if connection then
					connection:Disconnect()
				end
				finish(input)
			end
		end)
	end)
	entry.button.InputEnded:Connect(function(input: InputObject)
		if isPress(input) then
			finish(input)
		end
	end)
end

-- §3.10 « Vide » : Ultime seulement à Éveil plein ; capacité absente du kit masquée ; Saut selon PO-08.
local function applyButtons()
	for _, id in order do
		local entry = entries[id]
		entry.button.Visible =
			TouchModel.buttonVisible(entry.spec, awakeningFull, abilities, showJump, C, FightersConfig.SlotNames)
	end
end

local function applyOpacity()
	local base = TouchModel.transparency(Preferences.get("touchOpacity"), C)
	local transparency = TouchModel.prepTransparency(base, prep, C)
	for _, entry in entries do
		entry.button.ImageTransparency = transparency
		entry.button.BackgroundTransparency = transparency
	end
end

local function applyIcons()
	for _, entry in entries do
		if entry.spec.Icon == nil then
			local iconId = TouchModel.iconId(entry.spec, fighterId, C)
			if entry.slot then
				entry.slot.setIcon(iconId)
			else
				entry.icon.Image = Kit.image(iconId)
			end
		end
	end
end

local function refreshEnabled()
	if gui == nil then
		return
	end
	local layers = HudModel.layers(UIState.getContext(), UIState.hudHidden(), UIState.touchHidden(), Kit.isTouch(), C)
	local enabled = TouchModel.enabled(layers.touch, humanoid ~= nil)
	if not enabled then
		releaseAll()
	end
	gui.Enabled = enabled
end

-- §3.10 : apparition de l'Ultime (UIScale 0 -> 1 en UltimateAppear + lueur pulsée tant que la jauge est pleine).
local function onAwakening(value: any)
	local full = HudModel.awakening(value, C, CombatConfig.Awakening.Max).full
	if full == awakeningFull then
		return
	end
	awakeningFull = full
	applyButtons()
	local entry = entries[T.UltimateId]
	if entry == nil then
		return
	end
	if stopGlow then
		stopGlow()
		stopGlow = nil
	end
	if full then
		entry.scale.Scale = 0
		Kit.tween(entry.scale, T.UltimateAppear, { Scale = 1 })
		if entry.glow then
			entry.glow.ImageTransparency = 1
			stopGlow = Kit.loop(entry.glow, C.Hud.GlowPulse, { ImageTransparency = 0 })
		end
	elseif entry.glow then
		entry.glow.ImageTransparency = 1
	end
end

-- PO-08 : bouton de saut Roblox. Chemin exact (Touch.JumpPath), puis recherche par nom dans TouchGui ; masqué et
-- remasqué si Roblox le réaffiche (signal Visible, pas de boucle). Introuvable : repli (TouchModel.jumpPlan).
local function findRobloxJump(): GuiObject?
	local playerGui = Kit.player:WaitForChild("PlayerGui")
	local touchGui = playerGui:WaitForChild(T.TouchGuiName, T.JumpButtonWait)
	if touchGui == nil then
		return nil
	end
	local node: Instance? = touchGui
	for _, name in T.JumpPath do
		node = if node then node:WaitForChild(name, T.JumpButtonWait) else nil
	end
	if node == nil then
		node = touchGui:FindFirstChild(T.JumpButtonName, true)
	end
	return if node and node:IsA("GuiObject") then node else nil
end

local function applyJumpPlan()
	jumpToken += 1
	local token = jumpToken
	local button = findRobloxJump()
	if token ~= jumpToken then
		return
	end
	if robloxJumpConnection then
		robloxJumpConnection:Disconnect()
		robloxJumpConnection = nil
	end
	local plan = TouchModel.jumpPlan(button ~= nil, C)
	if plan.hideRoblox and button then
		local found = button :: GuiObject
		found.Visible = false
		robloxJumpConnection = found:GetPropertyChangedSignal("Visible"):Connect(function()
			if found.Visible then
				found.Visible = false
			end
		end)
	elseif plan.fallback and not jumpWarned then
		jumpWarned = true
		warn("[TouchController] PO-08 : bouton de saut Roblox introuvable ; repli (bouton Roblox laissé tel quel)")
	end
	showJump = plan.showOurs
	applyButtons()
end

local function scheduleJumpPlan()
	if Kit.isTouch() then
		task.spawn(applyJumpPlan)
	end
end

local function build(cluster: any, spec: any)
	local scale = TouchModel.buttonScale(spec, C)
	local button = Kit.new("ImageButton", {
		Name = spec.Id,
		Image = Kit.icon("TouchBase"),
		AutoButtonColor = false,
		BackgroundColor3 = Kit.color("Panel"),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(C.Half, C.Half),
		Position = UDim2.fromScale(scale.posX, scale.posY),
		Size = UDim2.fromScale(scale.sizeX, scale.sizeY),
		ZIndex = C.ZIndex.Content,
	})
	Kit.new("UIAspectRatioConstraint", { AspectRatio = 1, Parent = button })
	Kit.corner(button, C.ButtonCorner)
	local uiScale = Kit.new("UIScale", { Scale = 1, Parent = button })
	local stroke = Kit.new("UIStroke", {
		Color = Kit.color("Accent"),
		Thickness = T.ActiveStrokePx,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Enabled = false,
		Parent = button,
	})
	local slot: any = nil
	local icon: any = nil
	local iconId = TouchModel.iconId(spec, fighterId, C)
	if spec.Cd then
		slot = Slot.decorate(button, iconId, spec.Id == C.Hud.DashSlot)
		icon = slot.icon
	else
		icon = Kit.new("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Image = Kit.image(iconId),
			AnchorPoint = Vector2.new(C.Half, C.Half),
			Position = UDim2.fromScale(C.Half, C.Half),
			ZIndex = C.ZIndex.Text,
			Parent = button,
		})
	end
	icon.Size = UDim2.fromScale(T.IconScale, T.IconScale)
	local glow: any = nil
	if spec.Id == T.UltimateId then
		glow = Kit.imageLabel(button, "Glow", T.Glow, "GlowUltimate")
		glow.ImageTransparency = 1
	end
	local tooltip = Kit.label(button, "Tooltip", T.Tooltip, spec.Key)
	tooltip.BackgroundTransparency = C.Transparency.Panel
	tooltip.BackgroundColor3 = Kit.color("Panel")
	tooltip.Visible = false
	button.Parent = cluster
	local entry: Entry = {
		spec = spec,
		button = button,
		icon = icon,
		slot = slot,
		stroke = stroke,
		tooltip = tooltip,
		scale = uiScale,
		glow = glow,
		input = nil,
		stamp = nil,
	}
	entries[spec.Id] = entry
	table.insert(order, spec.Id)
	wire(entry)
	if slot then
		Cooldowns.watch(spec.Action, slot.apply)
	end
end

function TouchController.Start()
	gui = Kit.screenGui("UB_TouchGui")
	local clusterScale = TouchModel.clusterScale(C)
	local cluster = Kit.new("Frame", { Name = "Cluster", BackgroundTransparency = 1 })
	Kit.place(cluster, {
		AP = T.Cluster.AP,
		Pos = { clusterScale.posX, clusterScale.posY },
		Size = { clusterScale.sizeX, clusterScale.sizeY },
		YY = true,
		Min = T.ClusterMin,
		Max = T.ClusterMax,
		Aspect = T.Cluster.Aspect,
	})
	cluster.Parent = gui
	for _, spec in T.Buttons do
		build(cluster, spec)
	end

	Observe.player(A.FighterId, function(value: any)
		fighterId = if type(value) == "string" then value else nil
		abilities = HudModel.abilitySet(fighterId, FightersConfig.Kits, FightersConfig.SlotNames)
		applyIcons()
		applyButtons()
	end)
	Observe.fighter(A.Awakening, onAwakening)
	Observe.character(function(_character: Model, newHumanoid: Humanoid)
		humanoid = newHumanoid
		refreshEnabled()
		scheduleJumpPlan()
	end)
	Kit.player.CharacterRemoving:Connect(function()
		humanoid = nil
		refreshEnabled()
	end)
	Actions.onRejected(function(name: string)
		local id = byAction[name]
		local entry = if id then entries[id] else nil
		if entry and gui.Enabled then
			Slot.shake(entry.button)
		end
	end)
	Preferences.onChanged("touchOpacity", applyOpacity)
	UIState.onContextChanged(refreshEnabled)
	UIState.onReasonsChanged(refreshEnabled)
	UIState.onFlagsChanged(function()
		local active = UIState.hasFlag(C.Arena.PrepFlag)
		if active == prep then
			return
		end
		prep = active
		if active then
			releaseAll()
		end
		applyOpacity()
	end)
	Kit.onProfile(function()
		refreshEnabled()
		scheduleJumpPlan()
	end)
	applyOpacity()
	applyButtons()
	refreshEnabled()
end

return TouchController
