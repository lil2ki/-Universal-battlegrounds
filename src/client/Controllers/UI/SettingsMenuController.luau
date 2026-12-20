--!strict
-- SettingsMenuController : E-05 Paramètres (alpha-ux.md §3.5, FON-NAV-006, MQ-08). Onglets Audio, Vidéo,
-- Contrôles, Langue ; application immédiate côté client (Input/Preferences, Strings.setLanguage, SoundGroup) ;
-- à la fermeture, envoi des seuls champs modifiés par SettingsUpdate, confirmation par ProfileSync
-- (toast settings.saved) ou refus / délai (settings.save_error, valeurs gardées pour la session).
-- Langue initiale : Player.LocaleId (D-01), puis valeur du profil.

local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Kit = require("./Kit")
local UIState = require("./UIState")
local Layout = require("./Layout")
local SettingsModel = require("./SettingsModel")
local Requests = require("./Requests")
local Preferences = require("../../Input/Preferences")
local ProfileController = require("../Profile/ProfileController") :: any

local SettingsMenuController = {}

local C = Kit.C
local SC = C.Settings
local MENU = "Settings"

local menu: any = nil
local tabsFrame: any = nil
local rowsFrame: any = nil
local activeTab = "audio"
local openedWith: { [string]: any } = {}
local tabButtons: { [string]: any } = {}

local function applySound()
	local master = Preferences.get("volumeMaster") / C.Percent
	for field, groupName in SC.SoundGroups do
		local group = SoundService:FindFirstChild(groupName)
		if group and group:IsA("SoundGroup") then
			group.Volume = master * Preferences.get(field) / C.Percent
		end
	end
end

local function smallButton(parent: Instance, name: string, x: number, key: string?): any
	local button = Kit.button(parent, name, { AP = { 0, C.Half }, Pos = { x, C.Half }, Z = C.ZIndex.Text }, key)
	button.Size = UDim2.fromOffset(SC.ButtonPx, SC.ButtonPx)
	return button
end

local function buildSlider(control: any, row: any)
	local minus = smallButton(control, "Minus", 0)
	minus.Text = Kit.F.Minus
	local plus = Kit.button(control, "Plus", { AP = { 1, C.Half }, Pos = { 1, C.Half }, Z = C.ZIndex.Text })
	plus.Size = UDim2.fromOffset(SC.ButtonPx, SC.ButtonPx)
	plus.Text = Kit.F.Plus
	local value = Kit.label(control, "Value", { AP = { 1, C.Half }, Pos = { 1, C.Half }, Size = { 1, 1 } })
	value.Position = UDim2.new(1, -(SC.ButtonPx + C.MarginPx), C.Half, 0)
	value.Size = UDim2.new(0, SC.ValueWidthPx, 1, 0)
	local track = Kit.new("TextButton", {
		Name = "Track",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Kit.color("Track"),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, C.Half),
		Position = UDim2.new(0, SC.ButtonPx + C.MarginPx, C.Half, 0),
		Size = UDim2.new(1, -(SC.ButtonPx + SC.ButtonPx + SC.ValueWidthPx + C.MarginPx * (1 + 1 + 1)), 0, SC.ButtonPx),
		Parent = control,
	})
	local fill = Kit.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = Kit.color("Accent"),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		Parent = track,
	})
	local handle = Kit.new("Frame", {
		Name = "Handle",
		AnchorPoint = Vector2.new(C.Half, C.Half),
		Size = UDim2.fromOffset(SC.HandlePx, SC.HandlePx),
		BackgroundColor3 = Kit.color("White"),
		Parent = track,
	})
	Kit.corner(handle, C.ButtonCorner)
	local function refresh()
		local v = Preferences.get(row.field)
		Kit.setText(value, "settings.value_percent", { p = v })
		fill.Size = UDim2.fromScale(v / C.Percent, 1)
		handle.Position = UDim2.fromScale(v / C.Percent, C.Half)
	end
	local function set(v: number)
		Preferences.set(row.field, v)
		refresh()
	end
	minus.Activated:Connect(function()
		set(SettingsModel.step(Preferences.get(row.field), -1, row, C))
	end)
	plus.Activated:Connect(function()
		set(SettingsModel.step(Preferences.get(row.field), 1, row, C))
	end)
	local dragging = false
	local function fromInput(position: Vector3)
		local ratio = (position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		set(SettingsModel.fromRatio(ratio, row, C))
	end
	track.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			fromInput(input.Position)
		elseif input.KeyCode == Enum.KeyCode.DPadLeft then
			set(SettingsModel.step(Preferences.get(row.field), -1, row, C))
		elseif input.KeyCode == Enum.KeyCode.DPadRight then
			set(SettingsModel.step(Preferences.get(row.field), 1, row, C))
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			fromInput(input.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	refresh()
end

local function buildChoice(control: any, row: any)
	local previous = smallButton(control, "Previous", 0)
	previous.Text = Kit.F.Previous
	local nextButton = Kit.button(control, "Next", { AP = { 1, C.Half }, Pos = { 1, C.Half }, Z = C.ZIndex.Text })
	nextButton.Size = UDim2.fromOffset(SC.ButtonPx, SC.ButtonPx)
	nextButton.Text = Kit.F.Next
	local value = Kit.label(control, "Value", { AP = { C.Half, C.Half }, Pos = { C.Half, C.Half }, Size = { 1, 1 } })
	value.Size = UDim2.new(1, -(SC.ButtonPx + SC.ButtonPx + C.MarginPx + C.MarginPx), 1, 0)
	local function refresh()
		Kit.setText(value, SettingsModel.optionKey(row, Preferences.get(row.field)))
	end
	previous.Activated:Connect(function()
		Preferences.set(row.field, SettingsModel.cycle(row, Preferences.get(row.field), -1))
		refresh()
	end)
	nextButton.Activated:Connect(function()
		Preferences.set(row.field, SettingsModel.cycle(row, Preferences.get(row.field), 1))
		refresh()
	end)
	refresh()
end

local function buildToggle(control: any, row: any)
	local button = Kit.button(control, "Toggle", { AP = { 0, C.Half }, Pos = { 0, C.Half }, Z = C.ZIndex.Text })
	button.Size = UDim2.fromOffset(SC.TogglePx[C.Axis.X], SC.TogglePx[C.Axis.Y])
	local function refresh()
		local on = Preferences.get(row.field) == true
		Kit.setText(button, if on then "common.on" else "common.off")
		button.BackgroundColor3 = if on then Kit.color("Accent") else Kit.color("Panel")
		button.TextColor3 = if on then Kit.color("AccentText") else Kit.color("Text")
	end
	button.Activated:Connect(function()
		Preferences.set(row.field, not (Preferences.get(row.field) == true))
		refresh()
	end)
	refresh()
end

local function renderRows()
	if rowsFrame == nil then
		return
	end
	for _, child in rowsFrame:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local rows = SettingsModel.visibleRows(activeTab, Kit.profile(), UserInputService.TouchEnabled)
	local rowHeight = Layout.settingsRowHeight(rowsFrame.AbsoluteSize.Y, C)
	for index, row in rows do
		local frame = Kit.new("Frame", {
			Name = row.field,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -C.ScrollBarPx, 0, rowHeight),
			LayoutOrder = index,
			Parent = rowsFrame,
		})
		Kit.label(frame, "Label", {
			AP = { 0, 0 },
			Pos = { 0, 0 },
			Size = { SC.LabelWidth, 1 },
			Z = C.ZIndex.Text,
			MaxText = SC.MaxText,
		}, row.key, nil, { align = Enum.TextXAlignment.Left })
		local control = Kit.new("Frame", {
			Name = "Control",
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(SC.ControlX, 0),
			Size = UDim2.fromScale(SC.ControlWidth, 1),
			Parent = frame,
		})
		if row.kind == "slider" then
			buildSlider(control, row)
		elseif row.kind == "choice" then
			buildChoice(control, row)
		else
			buildToggle(control, row)
		end
	end
	for id, button in tabButtons do
		local active = id == activeTab
		button.BackgroundColor3 = if active then Kit.color("Accent") else Kit.color("Panel")
		button.TextColor3 = if active then Kit.color("AccentText") else Kit.color("Text")
	end
end

local function save()
	local now = Preferences.snapshot()
	local changed = SettingsModel.diff(openedWith, now)
	local entries = {}
	for _, row in changed do
		table.insert(entries, { key = row.remote :: string, value = SettingsModel.toRemote(row, now[row.field], C) })
	end
	Requests.settings(entries, function(ok: boolean)
		UIState.toast(if ok then "settings.saved" else "settings.save_error")
	end)
end

local function build()
	menu = Kit.menu("SettingsMenu", "settings.title")
	tabsFrame = Kit.new("Frame", { Name = "Tabs", BackgroundTransparency = 1 })
	Kit.place(tabsFrame, SC.Tabs)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, C.MarginPx), -- AN-02 : 8 px fixes
		Parent = tabsFrame,
	})
	tabsFrame.Parent = menu.root
	for index, tab in SettingsModel.Tabs do
		local button = Kit.button(tabsFrame, tab.id, SC.TabButton, tab.key)
		button.LayoutOrder = index
		tabButtons[tab.id] = button
		button.Activated:Connect(function()
			activeTab = tab.id
			renderRows()
		end)
	end
	rowsFrame = Kit.new("ScrollingFrame", {
		Name = "Rows",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = C.ScrollBarPx,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	})
	Kit.place(rowsFrame, SC.Rows)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, C.MarginPx),
		Parent = rowsFrame,
	})
	rowsFrame.Parent = menu.root
	menu.close.Activated:Connect(function()
		UIState.closeMenu(MENU)
	end)
end

function SettingsMenuController.Init()
	local defaults = table.clone(SC.Defaults)
	defaults.language = Kit.S.languageFromLocale(Kit.player.LocaleId)
	Preferences.setDefaults(defaults)
	Kit.S.setLanguage(defaults.language)
	UIState.registerMenu(MENU, {
		open = function()
			if menu == nil then
				build()
			end
			openedWith = Preferences.snapshot()
			menu.show()
			renderRows()
			Kit.focus(tabButtons[activeTab])
		end,
		close = function()
			if menu then
				menu.hide()
			end
			save()
		end,
	})
end

function SettingsMenuController.Start()
	Preferences.onChanged("language", function(value: any)
		Kit.S.setLanguage(value)
	end)
	Preferences.onAnyChanged(function(field: string)
		if string.sub(field, 1, #"volume") == "volume" then
			applySound()
		end
	end)
	local function applyProfile(view: any)
		if view == nil then
			return
		end
		for field, value in SettingsModel.fromProfile(view.settings, C) do
			Preferences.set(field, value)
		end
	end
	applyProfile(ProfileController.get())
	ProfileController.onChanged(function(view: any, changed: { string })
		if table.find(changed, "settings") then
			applyProfile(view)
		end
	end)
	applySound()
	Kit.onProfile(function()
		if UIState.currentMenu() == MENU then
			renderRows()
		end
	end)
end

return SettingsMenuController
