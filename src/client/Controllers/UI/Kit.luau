--!strict
-- UI/Kit : briques d'interface créées par code (T-012 ; alpha-ux.md §1). ScreenGui par couche (§1.1, AN-04),
-- zone sûre (§1.2), placement échelle d'abord (§1.3), textes liés à Strings (rafraîchis au changement de langue),
-- icônes via Assets avec placeholder (§3.9.1 « Erreur »), profil d'entrée (§1.5). Aucun texte en dur.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets")) :: any
local UIConfig = require(Shared:WaitForChild("Config"):WaitForChild("UI")) :: any
local Strings = require(Shared:WaitForChild("Strings")) :: any
local Formats = require(Shared:WaitForChild("Strings"):WaitForChild("Formats")) :: any
local InputProfile = require("../../Input/Profile")
local HudModel = require("./HudModel")

local Kit = {}

local X, Y = UIConfig.Axis.X, UIConfig.Axis.Y
local RGB = UIConfig.Rgb

Kit.C = UIConfig
Kit.S = Strings
Kit.F = Formats
Kit.player = Players.LocalPlayer

type TextBinding = { key: string?, args: { [string]: any }?, compute: (() -> string)? }

local bindings: { [Instance]: TextBinding } = setmetatable({}, { __mode = "k" }) :: any
local profileListeners: { (profile: string) -> () } = {}
local currentProfile: string = "KeyboardAndMouse"
local lastGamepad = false
local profileWatching = false

local function rgb(values: { number }): Color3
	return Color3.fromRGB(values[RGB.R], values[RGB.G], values[RGB.B])
end
Kit.rgb = rgb

function Kit.color(name: string): Color3
	return rgb(UIConfig.Colors[name])
end

-- Crée une instance ; `props.Parent` est posé en dernier.
function Kit.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className) :: any
	local parent = nil
	for key, value in props or {} do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

-- Placement d'un élément selon la notation des tableaux §3.x (AP, Pos, Size, YY, Min, Max, Z, Aspect).
function Kit.place(instance: any, spec: any)
	if spec.AP then
		instance.AnchorPoint = Vector2.new(spec.AP[X], spec.AP[Y])
	end
	if spec.Pos then
		instance.Position = UDim2.fromScale(spec.Pos[X], spec.Pos[Y])
	end
	if spec.Size then
		instance.Size = UDim2.fromScale(spec.Size[X], spec.Size[Y])
	end
	if spec.YY then
		instance.SizeConstraint = Enum.SizeConstraint.RelativeYY
	end
	if spec.Z then
		instance.ZIndex = spec.Z
	end
	if spec.Min or spec.Max then
		local constraint = instance:FindFirstChildOfClass("UISizeConstraint") or Instance.new("UISizeConstraint")
		if spec.Min then
			constraint.MinSize = Vector2.new(spec.Min[X], spec.Min[Y])
		end
		if spec.Max then
			constraint.MaxSize = Vector2.new(spec.Max[X], spec.Max[Y])
		end
		constraint.Parent = instance
	end
	if spec.Aspect then
		Kit.new("UIAspectRatioConstraint", { AspectRatio = spec.Aspect, Parent = instance })
	end
end

function Kit.corner(instance: Instance, scale: number?, px: number?)
	Kit.new("UICorner", { CornerRadius = UDim.new(scale or 0, px or 0), Parent = instance })
end

-- §1.1 : ScreenGui d'une couche. AN-04 : IgnoreGuiInset déduit de ScreenInsets, posé avant lui.
function Kit.screenGui(name: string): ScreenGui
	local spec = UIConfig.Guis[name]
	local playerGui = Kit.player:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild(name)
	if existing and existing:IsA("ScreenGui") then
		return existing
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = spec.DisplayOrder
	gui.IgnoreGuiInset = spec.Insets ~= "CoreUISafeInsets"
	gui.ScreenInsets = (Enum.ScreenInsets :: any)[spec.Insets]
	gui.Enabled = spec.Enabled
	gui.Parent = playerGui
	return gui
end

-- §1.2 : cadre SafeArea d'un fond plein écran, recalculé sur TopbarInset et ViewportSize (signaux).
function Kit.safeArea(gui: ScreenGui): Frame
	local frame = Kit.new("Frame", { Name = "SafeArea", BackgroundTransparency = 1, Parent = gui })
	local function update()
		local topbar = GuiService.TopbarInset
		local minX, minY = 0, topbar.Max.Y
		local ok, insetMin, insetMax = pcall(function()
			return GuiService:GetGuiInset()
		end)
		if ok and insetMin and minY == 0 then
			minY = insetMin.Y
		end
		local maxX, maxY = 0, 0
		if ok and insetMax then
			maxX, maxY = insetMax.X, insetMax.Y
		end
		frame.Position = UDim2.fromOffset(minX, minY)
		frame.Size = UDim2.new(1, -(minX + maxX), 1, -(minY + maxY))
	end
	update()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return frame
end

function Kit.viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.zero
end

function Kit.onViewport(callback: (size: Vector2) -> ()): RBXScriptConnection?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	callback(camera.ViewportSize)
	return camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		callback(camera.ViewportSize)
	end)
end

-- Icône : Assets si connue, sinon placeholder (jamais d'erreur, jamais d'identifiant d'asset en dur ici).
function Kit.image(id: string?): string
	if id ~= nil and Assets.has(id) then
		return Assets.get(id)
	end
	if Assets.has(UIConfig.Icons.Placeholder) then
		return Assets.get(UIConfig.Icons.Placeholder)
	end
	if Assets.has(UIConfig.Icons.ImagePlaceholder) then
		return Assets.get(UIConfig.Icons.ImagePlaceholder)
	end
	return ""
end

function Kit.icon(name: string): string
	return Kit.image(UIConfig.Icons[name] or name)
end

local function applyBinding(instance: any, binding: TextBinding)
	if binding.compute then
		instance.Text = binding.compute()
	elseif binding.key then
		instance.Text = Strings.format(binding.key, binding.args)
	end
end

-- Texte lié à une clé Strings (ou à une fonction qui compose des clés) ; rafraîchi au changement de langue.
function Kit.setText(instance: Instance, key: string, args: { [string]: any }?)
	local binding = { key = key, args = args }
	bindings[instance] = binding
	applyBinding(instance, binding)
end

function Kit.setTextFn(instance: Instance, compute: () -> string)
	local binding = { compute = compute }
	bindings[instance] = binding
	applyBinding(instance, binding)
end

-- Texte vide (aucune clé) : décompte effacé, cellule vide.
function Kit.clearText(instance: any)
	bindings[instance] = nil
	instance.Text = ""
end

-- Comme setText (ou clearText si key = nil), mais seulement si la clé ou les arguments ont changé : sert aux
-- décomptes rafraîchis à chaque image (aucune réécriture inutile). Signature : HudModel.textSignature.
local signatures: { [Instance]: string } = setmetatable({}, { __mode = "k" }) :: any
function Kit.setTextIfChanged(instance: Instance, key: string?, args: { [string]: any }?)
	local signature = HudModel.textSignature(key, args)
	if signatures[instance] == signature then
		return
	end
	signatures[instance] = signature
	if key == nil then
		Kit.clearText(instance)
	else
		Kit.setText(instance, key, args)
	end
end

Strings.onChanged(function()
	for instance, binding in bindings do
		if instance.Parent ~= nil then
			applyBinding(instance, binding)
		end
	end
end)

local function textStyle(instance: any, maxText: number?, secondary: boolean?, bold: boolean?)
	instance.BackgroundTransparency = 1
	instance.TextScaled = true
	instance.TextWrapped = true
	instance.TextColor3 = if secondary then Kit.color("TextSecondary") else Kit.color("Text")
	instance.FontFace = Font.new(UIConfig.Font, if bold then Enum.FontWeight.Bold else Enum.FontWeight.Medium)
	Kit.new("UITextSizeConstraint", {
		MinTextSize = if currentProfile == "Touch" then UIConfig.TextMin.Touch else UIConfig.TextMin.Pc,
		MaxTextSize = maxText or UIConfig.TextMaxDefault,
		Parent = instance,
	})
end

function Kit.label(
	parent: Instance,
	name: string,
	spec: any,
	key: string?,
	args: { [string]: any }?,
	options: any?
): any
	local label = Kit.new("TextLabel", { Name = name, Text = "" })
	Kit.place(label, spec)
	textStyle(label, spec.MaxText, options and options.secondary, options and options.bold)
	if options and options.align then
		label.TextXAlignment = options.align
	end
	if key then
		Kit.setText(label, key, args)
	end
	label.Parent = parent
	return label
end

function Kit.panel(parent: Instance, name: string, spec: any, corner: boolean?): any
	local frame = Kit.new("Frame", {
		Name = name,
		BackgroundColor3 = Kit.color("Panel"),
		BackgroundTransparency = UIConfig.Transparency.Panel,
		BorderSizePixel = 0,
	})
	Kit.place(frame, spec)
	if corner ~= false then
		Kit.corner(frame, 0, UIConfig.CornerPx)
	end
	frame.Parent = parent
	return frame
end

-- Bouton texte. style : "accent" (fond doré, texte noir) ou "secondary".
function Kit.button(parent: Instance, name: string, spec: any, key: string?, style: string?): any
	local accent = style == "accent"
	local button = Kit.new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = true,
		BorderSizePixel = 0,
		BackgroundColor3 = if accent then Kit.color("Accent") else Kit.color("Panel"),
		BackgroundTransparency = if accent then 0 else UIConfig.Transparency.Panel,
	})
	Kit.place(button, spec)
	textStyle(button, spec.MaxText, false, true)
	button.BackgroundTransparency = if accent then 0 else UIConfig.Transparency.Panel
	button.TextColor3 = if accent then Kit.color("AccentText") else Kit.color("Text")
	Kit.corner(button, 0, UIConfig.CornerPx)
	if key then
		Kit.setText(button, key)
	end
	button.SelectionImageObject = Kit.focusRing()
	button.Parent = parent
	return button
end

function Kit.iconButton(parent: Instance, name: string, spec: any, icon: string): any
	local button = Kit.new("ImageButton", {
		Name = name,
		BackgroundTransparency = 1,
		Image = Kit.icon(icon),
		ScaleType = Enum.ScaleType.Fit,
	})
	Kit.place(button, spec)
	button.SelectionImageObject = Kit.focusRing()
	button.Parent = parent
	return button
end

function Kit.imageLabel(parent: Instance, name: string, spec: any, icon: string): any
	local image = Kit.new("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		Image = Kit.icon(icon),
		ScaleType = Enum.ScaleType.Fit,
	})
	Kit.place(image, spec)
	image.Parent = parent
	return image
end

-- §1.5 : cadre de focus manette (UB_UI_Focus_Ring, doré).
function Kit.focusRing(): ImageLabel
	local ring = Kit.new("ImageLabel", {
		Name = "FocusRing",
		BackgroundTransparency = 1,
		Image = Kit.icon("FocusRing"),
		Size = UDim2.fromScale(1, 1),
	})
	Kit.new("UIStroke", { Color = Kit.color("Accent"), Thickness = UIConfig.FocusRingPx, Parent = ring })
	return ring
end

-- Fond plein écran assombri qui bloque les clics.
function Kit.backdrop(parent: Instance, transparency: number?): any
	return Kit.new("Frame", {
		Name = "Dim",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.color("Backdrop"),
		BackgroundTransparency = transparency or UIConfig.Transparency.Backdrop,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = UIConfig.ZIndex.Background,
		Parent = parent,
	})
end

function Kit.bar(parent: Instance, name: string, spec: any, colorName: string): (any, any)
	local track = Kit.new("Frame", {
		Name = name,
		BackgroundColor3 = Kit.color("Track"),
		BorderSizePixel = 0,
	})
	Kit.place(track, spec)
	Kit.corner(track, UIConfig.ButtonCorner)
	local fill = Kit.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.color(colorName),
		BorderSizePixel = 0,
		ZIndex = (spec.Z or UIConfig.ZIndex.Content) + 1,
		Parent = track,
	})
	Kit.corner(fill, UIConfig.ButtonCorner)
	track.Parent = parent
	return track, fill
end

function Kit.tween(instance: Instance, duration: number, goal: { [string]: any }, style: Enum.EasingStyle?): Tween
	local tween = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Quad), goal)
	tween:Play()
	return tween
end

-- Tween en boucle (lueur, clignotement) ; retourne la fonction d'arrêt.
function Kit.loop(instance: Instance, duration: number, goal: { [string]: any }): () -> ()
	local info = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tween = TweenService:Create(instance, info, goal)
	tween:Play()
	return function()
		tween:Cancel()
	end
end

-- §1.7 : spinner (UB_UI_Spinner) qui tourne tant qu'il est visible ; retourne (image, arrêt).
function Kit.spinner(parent: Instance, spec: any): (any, () -> ())
	local image = Kit.imageLabel(parent, "Spinner", spec, "Spinner")
	local info = TweenInfo.new(UIConfig.SpinnerTurn, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1)
	local tween = TweenService:Create(image, info, { Rotation = UIConfig.FullTurnDeg })
	tween:Play()
	return image, function()
		tween:Cancel()
		image:Destroy()
	end
end

-- Profil d'entrée (§1.5).
local function computeProfile(): string
	local preferred: string? = nil
	pcall(function()
		preferred = ((UserInputService :: any).PreferredInput :: EnumItem).Name
	end)
	return InputProfile.resolve({
		preferredInput = preferred,
		touchEnabled = UserInputService.TouchEnabled,
		keyboardEnabled = UserInputService.KeyboardEnabled,
		lastInputGamepad = lastGamepad,
	})
end

local function refreshProfile()
	local nextProfile = computeProfile()
	if nextProfile ~= currentProfile then
		currentProfile = nextProfile
		for _, listener in table.clone(profileListeners) do
			task.spawn(listener, currentProfile)
		end
	end
end

local function watchProfile()
	if profileWatching then
		return
	end
	profileWatching = true
	currentProfile = computeProfile()
	pcall(function()
		(UserInputService :: any):GetPropertyChangedSignal("PreferredInput"):Connect(refreshProfile)
	end)
	UserInputService.LastInputTypeChanged:Connect(function(inputType: Enum.UserInputType)
		local isGamepad = string.find(inputType.Name, "Gamepad") ~= nil
		local isTouch = inputType == Enum.UserInputType.Touch
		local isKeyboard = inputType == Enum.UserInputType.Keyboard or string.find(inputType.Name, "Mouse") ~= nil
		if isGamepad then
			lastGamepad = true
		elseif isTouch or isKeyboard then
			lastGamepad = false
		end
		refreshProfile()
	end)
end

function Kit.profile(): string
	watchProfile()
	return currentProfile
end

function Kit.isTouch(): boolean
	return Kit.profile() == "Touch"
end

function Kit.onProfile(listener: (profile: string) -> ()): () -> ()
	watchProfile()
	table.insert(profileListeners, listener)
	return function()
		local index = table.find(profileListeners, listener)
		if index then
			table.remove(profileListeners, index)
		end
	end
end

-- §1.5 manette : premier élément focalisé à l'ouverture d'un menu.
function Kit.focus(instance: GuiObject?)
	if instance and Kit.profile() == "Gamepad" then
		GuiService.SelectedObject = instance
	end
end

-- RG-NAV-04 : bouton « en cours ». Retourne la fonction de fin (rétablit l'état précédent).
function Kit.busy(button: any, key: string): () -> ()
	local before = bindings[button]
	local wasActive = button.Active
	button.Active = false
	button.AutoButtonColor = false
	Kit.setText(button, key)
	return function()
		button.Active = wasActive
		button.AutoButtonColor = true
		if before then
			bindings[button] = before
			applyBinding(button, before)
		end
	end
end

-- Fonction de rappel une seule fois après `seconds` (délai RG-NAV-04) ; retourne l'annulation.
function Kit.timeout(seconds: number, callback: () -> ()): () -> ()
	local cancelled = false
	task.delay(seconds, function()
		if not cancelled then
			callback()
		end
	end)
	return function()
		cancelled = true
	end
end

function Kit.now(): number
	return Workspace:GetServerTimeNow()
end

-- Gabarit de menu de UB_MenuGui (§3.4, §3.5, §3.6) : fond, SafeArea, panneau, titre, ✕.
-- Retourne { container, root, close, show(), hide() }. show : tween de Position et de transparence (0,18 s).
function Kit.menu(name: string, titleKey: string, rootSpec: any?, titleSpec: any?, closeSpec: any?): any
	local gui = Kit.screenGui("UB_MenuGui")
	local container = Kit.new("CanvasGroup", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	Kit.backdrop(container)
	local safe = Kit.safeArea(gui)
	safe.Parent = container
	local spec = rootSpec or UIConfig.Menu.Root
	local root = Kit.panel(safe, "Root", spec)
	Kit.label(root, "Title", titleSpec or UIConfig.Menu.Title, titleKey, nil, {
		bold = true,
		align = Enum.TextXAlignment.Left,
	})
	local close = Kit.iconButton(root, "CloseButton", closeSpec or UIConfig.Menu.Close, "Close")
	local menu = { container = container, root = root, close = close, safe = safe }
	function menu.show()
		container.Visible = true
		container.GroupTransparency = 1
		root.Position = UDim2.fromScale(spec.Pos[X], spec.Pos[Y] + UIConfig.MenuOpenOffsetY)
		Kit.tween(root, UIConfig.MenuOpenTween, { Position = UDim2.fromScale(spec.Pos[X], spec.Pos[Y]) })
		Kit.tween(container, UIConfig.MenuOpenTween, { GroupTransparency = 0 })
	end
	function menu.hide()
		container.Visible = false
	end
	return menu
end

return Kit
