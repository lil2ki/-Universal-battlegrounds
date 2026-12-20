--!strict
-- HubController : E-03 bandeau de menu et en-tête du hub (alpha-ux.md §3.3, FON-NAV-002, MQ-02).
-- Publie aussi le contexte (attribut Player UB_Context) dans UIState pour les autres couches.
-- PC : bandeau vertical à gauche, icône + libellé. Mobile : rangée en haut à gauche dimensionnée en px depuis la
-- hauteur de l'écran (AN-01, Layout.hubTouchMenuBar), icônes seules, info-bulle à l'appui long (0,4 s).
-- Boutons Cosmétiques, Boutique, Profil : désactivés (cadenas + common.coming_soon). RG-NAV-02 : Combattants et
-- Supporter désactivés en file. En-tête : PO-03 (UI.ShowProgression = false => combattant équipé seulement).

local Kit = require("./Kit")
local UIState = require("./UIState")
local Layout = require("./Layout")
local HudModel = require("./HudModel")
local Observe = require("./Observe")

local HubController = {}

local C = Kit.C
local H = C.Hub
local A = C.Attributes
local X, Y = C.Axis.X, C.Axis.Y

type Entry = { spec: any, button: any, icon: any, label: any, lock: any, tooltip: any, state: any }

local entries: { Entry } = {}
local gui: any = nil
local bar: any = nil
local listLayout: any = nil
local header: any = nil

local function supporterConfigured(): boolean
	return type(C.Supporter.PassId) == "number" and C.Supporter.PassId > 0
end

local function showTooltip(entry: Entry, key: string)
	Kit.setText(entry.tooltip, key)
	entry.tooltip.Visible = true
	task.delay(C.TooltipDuration, function()
		entry.tooltip.Visible = false
	end)
end

local function refreshButtons()
	local touch = Kit.isTouch()
	for _, entry in entries do
		local state = HudModel.hubButton(entry.spec, UIState.getContext(), supporterConfigured(), C)
		entry.state = state
		entry.button.Visible = state.visible
		entry.lock.Visible = not state.enabled
		entry.button.AutoButtonColor = state.enabled
		local transparency = if state.enabled then 0 else C.Transparency.Disabled
		entry.icon.ImageTransparency = transparency
		entry.label.TextTransparency = transparency
		entry.label.Visible = not touch
		if state.hint ~= nil and not touch then
			local hint = state.hint
			Kit.setTextFn(entry.label, function()
				return Kit.S.get(entry.spec.Key) .. Kit.F.Separator .. Kit.S.get(hint)
			end)
		else
			Kit.setText(entry.label, entry.spec.Key)
		end
	end
end

local function visibleCount(): number
	local count = 0
	for _, entry in entries do
		if entry.button.Visible then
			count += 1
		end
	end
	return count
end

-- §3.3 : disposition PC ou mobile (AN-01).
local function applyLayout()
	if bar == nil then
		return
	end
	local touch = Kit.isTouch()
	refreshButtons()
	for _, child in bar:GetChildren() do
		if child:IsA("UISizeConstraint") then
			child:Destroy()
		end
	end
	if touch then
		local size = gui.AbsoluteSize
		local row = Layout.hubTouchMenuBar(size.X, size.Y, C, visibleCount())
		bar.AnchorPoint = Vector2.new(H.MenuBarTouch.AP[X], H.MenuBarTouch.AP[Y])
		bar.Position = UDim2.fromScale(H.MenuBarTouch.Pos[X], H.MenuBarTouch.Pos[Y])
		bar.Size = UDim2.fromOffset(row.width, row.height)
		listLayout.FillDirection = Enum.FillDirection.Horizontal
		listLayout.Padding = UDim.new(0, row.gap)
		for _, entry in entries do
			local constraint = entry.button:FindFirstChildOfClass("UISizeConstraint")
			if constraint then
				constraint:Destroy()
			end
			entry.button.Size = UDim2.fromOffset(row.button, row.button)
			entry.icon.Size = UDim2.fromScale(1, 1)
			entry.icon.Position = UDim2.fromScale(0, 0)
		end
	else
		Kit.place(bar, H.MenuBarPc)
		listLayout.FillDirection = Enum.FillDirection.Vertical
		listLayout.Padding = UDim.new(H.MenuBarPcPadding, 0)
		for _, entry in entries do
			Kit.place(entry.button, { Size = H.MenuButtonPc.Size, Min = H.MenuButtonPc.Min, Max = H.MenuButtonPc.Max })
			entry.icon.Size = UDim2.fromScale(1, 1)
			entry.icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		end
	end
	local headerSpec = if touch then H.HeaderTouch else H.HeaderPc
	Kit.place(header, headerSpec)
end

local function buildButton(spec: any, order: number)
	local button = Kit.new("ImageButton", {
		Name = spec.Id,
		LayoutOrder = order,
		BackgroundColor3 = Kit.color("Panel"),
		BackgroundTransparency = C.Transparency.Panel,
		BorderSizePixel = 0,
		ZIndex = H.MenuButtonPc.Z,
	})
	Kit.corner(button, 0, C.CornerPx)
	button.SelectionImageObject = Kit.focusRing()
	local icon = Kit.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = Kit.icon(spec.Icon),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = C.ZIndex.Text,
		Parent = button,
	})
	local label = Kit.label(button, "Label", {
		AP = { 1, C.Half },
		Pos = { 1, C.Half },
		Size = { 1 - H.MenuButtonPc.Size[Y], 1 },
		Z = C.ZIndex.Text,
		MaxText = H.MenuButtonPc.MaxText,
	}, spec.Key, nil, { align = Enum.TextXAlignment.Left })
	label.Size = UDim2.new(1, -button.AbsoluteSize.Y, 1, 0)
	local lock = Kit.imageLabel(button, "LockOverlay", H.LockOverlay, "Lock")
	local tooltip = Kit.label(button, "Tooltip", H.Tooltip, spec.Key)
	tooltip.BackgroundTransparency = C.Transparency.Panel
	tooltip.BackgroundColor3 = Kit.color("Panel")
	tooltip.Visible = false
	button.Parent = bar
	local entry: Entry = {
		spec = spec,
		button = button,
		icon = icon,
		label = label,
		lock = lock,
		tooltip = tooltip,
		state = nil,
	}
	table.insert(entries, entry)
	-- PC : libellé à droite de l'icône carrée.
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not Kit.isTouch() then
			label.Size = UDim2.new(1, -(button.AbsoluteSize.Y + C.MarginPx), 1, 0)
		end
	end)

	local pressedAt: number? = nil
	button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			local stamp = os.clock()
			pressedAt = stamp
			task.delay(C.TooltipHold, function()
				if pressedAt == stamp then
					showTooltip(entry, entry.state and entry.state.hint or spec.Key)
				end
			end)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			pressedAt = nil
		end
	end)
	button.Activated:Connect(function()
		local state = entry.state
		if state == nil or not state.enabled then
			if state and state.hint and Kit.isTouch() then
				showTooltip(entry, state.hint)
			end
			return
		end
		if spec.Menu == nil then
			return
		end
		if UIState.currentMenu() == spec.Menu then
			UIState.closeMenu(spec.Menu)
		else
			UIState.openMenu(spec.Menu)
		end
	end)
end

local function buildHeader()
	header = Kit.new("Frame", { Name = "Header", BackgroundTransparency = 1 })
	Kit.place(header, H.HeaderPc)
	header.Parent = gui
	if C.ShowProgression then
		local level = Kit.label(header, "LevelLabel", H.Level, "common.placeholder_value")
		local _, fill = Kit.bar(header, "XPBar", H.XPBar, "Accent")
		local shards = Kit.label(header, "ShardsLabel", H.Shards, "common.placeholder_value")
		shards.TextXAlignment = Enum.TextXAlignment.Right
		Kit.imageLabel(
			shards,
			"Icon",
			{ AP = { 1, C.Half }, Pos = { 0, C.Half }, Size = { 1, 1 }, YY = true },
			"Shards"
		)
		local function refresh()
			local p = Kit.player
			local lv, xp, nextXp, sh =
				p:GetAttribute(A.Level), p:GetAttribute(A.XP), p:GetAttribute(A.XPNext), p:GetAttribute(A.Shards)
			if type(lv) == "number" then
				Kit.setText(level, "hub.header.level", { n = lv })
			else
				Kit.setText(level, "common.placeholder_value") -- §3.3 « Chargement » (E1)
			end
			if type(xp) == "number" and type(nextXp) == "number" and nextXp > 0 then
				fill.Size = UDim2.fromScale(Layout.clamp(xp / nextXp, 0, 1), 1)
			else
				fill.Size = UDim2.fromScale(0, 1)
			end
			if type(sh) == "number" then
				Kit.setText(shards, "hub.header.shards", { n = sh })
			else
				Kit.setText(shards, "common.placeholder_value")
			end
		end
		for _, name in { A.Level, A.XP, A.XPNext, A.Shards } do
			Observe.player(name, refresh)
		end
	else
		local fighter = Kit.label(header, "FighterLabel", H.Fighter)
		fighter.TextXAlignment = Enum.TextXAlignment.Right
		Observe.player(A.FighterId, function(id: any)
			if type(id) == "string" then
				Kit.setTextFn(fighter, function()
					return Kit.S.format("hub.header.fighter", { name = Kit.S.get(Kit.S.fighterKey(id, "name")) })
				end)
			else
				Kit.setText(fighter, "hub.header.fighter", { name = Kit.S.get("common.placeholder_value") })
			end
		end)
	end
end

local function refreshVisibility()
	if gui == nil then
		return
	end
	local layers = HudModel.layers(UIState.getContext(), UIState.hudHidden(), UIState.touchHidden(), Kit.isTouch(), C)
	gui.Enabled = layers.hub
	refreshButtons()
end

function HubController.Start()
	gui = Kit.screenGui("UB_HubGui")
	bar = Kit.new("Frame", { Name = "MenuBar", BackgroundTransparency = 1 })
	Kit.place(bar, H.MenuBarPc)
	listLayout = Kit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Vertical,
		Parent = bar,
	})
	bar.Parent = gui
	for order, spec in H.Buttons do
		buildButton(spec, order)
	end
	buildHeader()

	Observe.player(A.Context, function(value: any)
		UIState.setContext(if type(value) == "string" then value else nil)
	end)
	UIState.onContextChanged(refreshVisibility)
	UIState.onReasonsChanged(refreshVisibility)
	Kit.onProfile(applyLayout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	applyLayout()
	refreshVisibility()
end

return HubController
