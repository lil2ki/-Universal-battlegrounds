--!strict
-- UI/Slot : emplacement de capacité commun à la barre PC (E-09) et aux boutons tactiles (E-10) (alpha-ux.md §3.9.1).
-- Icône, balayage circulaire en deux moitiés (UB_UI_Cooldown_HalfMask, angles de Layout.sweep), texte du temps
-- restant, flash blanc de fin, vibration au refus serveur (§3.10 « Erreur »), points de dash (3 types).

local Kit = require("./Kit")
local Layout = require("./Layout")

local Slot = {}

local C = Kit.C
local HUD = C.Hud
local DOUBLE = 1 / C.Half -- l'image du masque couvre tout l'emplacement depuis une moitié

local shaking: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- §3.10 « Erreur » : refus serveur => le bouton vibre (décalage de ShakePx pendant ShakeDuration).
-- Utilisable pour tout bouton (emplacement ou bouton tactile simple).
function Slot.shake(button: any)
	if shaking[button] then
		return
	end
	shaking[button] = true
	local base = button.Position
	button.Position = base + UDim2.fromOffset(C.ShakePx, 0)
	task.delay(C.ShakeDuration, function()
		button.Position = base
		shaking[button] = nil
	end)
end

local function half(parent: any, name: string, rightSide: boolean): any
	local clip = Kit.new("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromScale(if rightSide then C.Half else 0, 0),
		Size = UDim2.fromScale(C.Half, 1),
		ZIndex = C.ZIndex.Overlay,
		Visible = false,
		Parent = parent,
	})
	local mask = Kit.new("ImageLabel", {
		Name = "Mask",
		BackgroundTransparency = 1,
		Image = Kit.icon("HalfMask"),
		ImageColor3 = Kit.color("Black"),
		ImageTransparency = C.Transparency.SweepMask,
		Position = UDim2.fromScale(if rightSide then -1 else 0, 0),
		Size = UDim2.fromScale(DOUBLE, 1),
		ZIndex = C.ZIndex.Overlay,
		Parent = clip,
	})
	return clip, mask
end

-- Crée un emplacement dans `button` (ImageButton déjà placé). Retourne { apply(view), shake(), setIcon(id) }.
function Slot.decorate(button: any, iconId: string?, withPips: boolean): any
	local icon = Kit.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = Kit.image(iconId),
	})
	Kit.place(icon, HUD.SlotIcon)
	icon.Parent = button
	local sweep = Kit.new("Frame", {
		Name = "Sweep",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(C.Half, C.Half),
		Position = UDim2.fromScale(C.Half, C.Half),
		Size = UDim2.fromScale(1, 1),
		ZIndex = C.ZIndex.Overlay,
		Parent = button,
	})
	local rightClip, rightMask = half(sweep, "Right", true)
	local leftClip, leftMask = half(sweep, "Left", false)
	local timer = Kit.label(button, "Timer", HUD.SlotTimer, nil, nil, { bold = true })
	local flash = Kit.new("Frame", {
		Name = "Flash",
		BackgroundColor3 = Kit.color("White"),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = C.ZIndex.Focus,
		Parent = button,
	})
	Kit.corner(flash, C.ButtonCorner)
	local pips: { [string]: any } = {}
	local air: any = nil
	if withPips then
		local row = Kit.new("Frame", { Name = "Pips", BackgroundTransparency = 1 })
		Kit.place(row, HUD.Pips)
		Kit.new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, C.ShakePx),
			Parent = row,
		})
		for order, kind in C.DashKinds do
			pips[kind] = Kit.new("ImageLabel", {
				Name = kind,
				LayoutOrder = order,
				BackgroundTransparency = 1,
				Image = Kit.icon("Dash" .. kind),
				Size = UDim2.fromScale(1, 1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				ZIndex = C.ZIndex.Focus,
				Parent = row,
			})
		end
		row.Parent = button
		air = Kit.label(button, "Air", HUD.SlotKey, nil)
		air.AnchorPoint = Vector2.new(0, 0)
		air.Position = UDim2.fromScale(0, 0)
		air.Text = Kit.F.Air
		air.Visible = false
	end

	local wasReady = true
	local slot = {}

	function slot.apply(view: any)
		local angles = Layout.sweep(if view.ready and not view.greyed then 0 else view.fraction, C)
		rightClip.Visible = angles.rightVisible
		leftClip.Visible = angles.leftVisible
		rightMask.Rotation = angles.rightAngle
		leftMask.Rotation = C.HalfTurnDeg + angles.leftAngle
		timer.Text = view.text
		icon.ImageTransparency = if view.greyed then C.Transparency.Disabled else 0
		for kind, pip in pips do
			pip.ImageTransparency = if view.pips and view.pips[kind] then 0 else C.Transparency.Disabled
		end
		if air then
			air.Visible = view.airUsed == true
		end
		if view.ready and not wasReady then
			flash.BackgroundTransparency = 0
			Kit.tween(flash, C.FlashDuration, { BackgroundTransparency = 1 })
		end
		wasReady = view.ready
	end

	function slot.shake()
		Slot.shake(button)
	end

	function slot.setIcon(id: string?)
		icon.Image = Kit.image(id)
	end

	slot.icon = icon
	return slot
end

return Slot
