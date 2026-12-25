--!strict
-- DiscController : E-07, panneaux des disques dans le monde (T-012 ; alpha-ux.md §3.7, MQ-09 ; FON-PVP-001/002,
-- CA-PVP-001-2, CA-PVP-002-2). Un BillboardGui par modèle tagué Config.UI.Discs.Tag (CollectionService), créé par
-- le client dans PlayerGui et posé sur la PrimaryPart du disque, Discs.Billboard.Height studs au-dessus de son centre
-- (StudsOffsetWorldSpace : aucune instance ajoutée au modèle du serveur ; streaming : rebranché sur PrimaryPart).
-- Contenu (HudModel.discView, pur) : mode, « n/max », icône et texte d'état, lisibles sans la couleur de l'anneau.
-- Mises à jour sur AttributeChanged du disque (pas de lecture en boucle) ; « Début dans {s} » rafraîchi par un seul
-- RenderStepped tant qu'au moins un disque est en décompte, coupé ensuite. Le serveur (MatchService) décide de
-- l'état ; ce contrôleur ne fait qu'afficher.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local HudModel = require("./HudModel")

local DiscController = {}

local C = Kit.C
local D = C.Discs
local A = C.Attributes
local X, Y = C.Axis.X, C.Axis.Y
local NAMES = { A.DiscMode, A.DiscState, A.DiscCount, A.DiscMax, A.DiscCountdownEnd, A.DiscQueuePos }

type Panel = {
	model: Model,
	gui: any,
	mode: any,
	count: any,
	icon: any,
	state: any,
	iconName: string?,
	connections: { RBXScriptConnection },
}

local panels: { [Instance]: Panel } = {}
local frame: RBXScriptConnection? = nil

local function attributes(model: Instance): { [string]: any }
	local out = {}
	for _, name in NAMES do
		out[name] = model:GetAttribute(name)
	end
	return out
end

local function render(panel: Panel)
	local view = HudModel.discView(attributes(panel.model), Kit.now(), C)
	Kit.setTextIfChanged(panel.mode, view.modeKey)
	Kit.setTextIfChanged(panel.count, view.countKey, view.countArgs)
	Kit.setTextIfChanged(panel.state, view.stateKey, view.stateArgs)
	if view.icon ~= panel.iconName then
		panel.iconName = view.icon
		panel.icon.Image = Kit.icon(view.icon)
	end
end

local function counting(panel: Panel): boolean
	return panel.model:GetAttribute(A.DiscState) == D.CountdownState
end

-- Un seul RenderStepped pour tous les disques en décompte ; coupé dès qu'il n'y en a plus.
local function refreshFrame()
	local any = false
	for _, panel in panels do
		if counting(panel) then
			any = true
			break
		end
	end
	if any and frame == nil then
		frame = RunService.RenderStepped:Connect(function()
			for _, panel in panels do
				if counting(panel) then
					render(panel)
				end
			end
		end)
	elseif not any and frame ~= nil then
		frame:Disconnect()
		frame = nil
	end
end

local function adorn(panel: Panel)
	panel.gui.Adornee = panel.model.PrimaryPart
end

local function textSpec(spec: any): any
	local out = table.clone(spec)
	out.MaxText = D.PanelMaxText
	return out
end

local function add(instance: Instance)
	if panels[instance] ~= nil or not instance:IsA("Model") then
		return
	end
	local model = instance :: Model
	local billboard = Kit.new("BillboardGui", {
		Name = D.PanelName .. model.Name,
		Size = UDim2.fromScale(D.Billboard.Size[X], D.Billboard.Size[Y]),
		StudsOffsetWorldSpace = Vector3.new(0, D.Billboard.Height, 0),
		MaxDistance = D.Billboard.MaxDistance,
		AlwaysOnTop = false,
		LightInfluence = 0,
		ResetOnSpawn = false,
	})
	local mode = Kit.label(billboard, "ModeLabel", textSpec(D.ModeLabel), nil, nil, {
		bold = true,
		align = Enum.TextXAlignment.Left,
	})
	local count = Kit.label(billboard, "CountLabel", textSpec(D.CountLabel), nil, nil, {
		bold = true,
		align = Enum.TextXAlignment.Right,
	})
	local icon = Kit.imageLabel(billboard, "StateIcon", D.StateIcon, "Placeholder")
	local state = Kit.label(billboard, "StateLabel", textSpec(D.StateLabel), nil, nil, {
		align = Enum.TextXAlignment.Left,
	})
	local panel: Panel = {
		model = model,
		gui = billboard,
		mode = mode,
		count = count,
		icon = icon,
		state = state,
		iconName = nil,
		connections = {},
	}
	panels[instance] = panel
	table.insert(
		panel.connections,
		model.AttributeChanged:Connect(function()
			render(panel)
			refreshFrame()
		end)
	)
	table.insert(
		panel.connections,
		model:GetPropertyChangedSignal("PrimaryPart"):Connect(function()
			adorn(panel)
		end)
	)
	adorn(panel)
	render(panel)
	billboard.Parent = Kit.player:WaitForChild("PlayerGui")
	refreshFrame()
end

local function remove(instance: Instance)
	local panel = panels[instance]
	if panel == nil then
		return
	end
	panels[instance] = nil
	for _, connection in panel.connections do
		connection:Disconnect()
	end
	panel.gui:Destroy()
	refreshFrame()
end

function DiscController.Start()
	CollectionService:GetInstanceAddedSignal(D.Tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(D.Tag):Connect(remove)
	for _, instance in CollectionService:GetTagged(D.Tag) do
		add(instance)
	end
end

return DiscController
