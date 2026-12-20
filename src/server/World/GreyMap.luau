--!strict
-- World/GreyMap : carte grise générée par code (FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004 ; D-18 option A).
-- Hub (sol, murs, place, 8 apparitions), anneau de disques (modèles portant les attributs du contrat UX §1.9),
-- zone Training avec mannequins (tag UB_Dummy), 4 arènes à >= 1 000 studs (sol, couvertures, murs invisibles,
-- plafond, podium). Toute la géométrie vient de Shared/Match/Layout (Config.Pvp) ; aucune valeur en dur.
-- Sera remplacée par les meshes d'AG-13 (via Assets) : seules les positions de Layout sont contractuelles.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Layout = require(Shared:WaitForChild("Match"):WaitForChild("Layout")) :: any

local Pvp = Config.Pvp
local World = Pvp.World
local Hub = World.Hub
local HALF = World.HalfFactor
local Tech = Pvp.Tech

export type Built = {
	folder: Folder,
	discs: { [string]: Model },
	discRings: { [string]: BasePart },
	dummies: { { model: Model, kind: string, origin: CFrame } },
}

local GreyMap = {}

local function color(name: string): Color3
	local c = World.Palette[name]
	return Color3.fromRGB(c.R, c.G, c.B)
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, paletteKey: string?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if paletteKey then
		p.Color = color(paletteKey)
	end
	p.Parent = parent
	return p
end

local function invisible(p: Part)
	p.Transparency = 1
	p.CastShadow = false
end

-- Quatre murs autour d'un carré de côté `size` centré en (cx, cz), de hauteur `height` au-dessus de y0.
local function walls(parent: Instance, prefix: string, cx: number, cz: number, size: number, height: number, y0: number)
	local thick = Hub.WallThickness
	local y = y0 + height * HALF
	local offset = (size + thick) * HALF
	local long = size + thick + thick
	local list = {
		part(parent, prefix .. "N", Vector3.new(long, height, thick), CFrame.new(cx, y, cz - offset)),
		part(parent, prefix .. "S", Vector3.new(long, height, thick), CFrame.new(cx, y, cz + offset)),
		part(parent, prefix .. "E", Vector3.new(thick, height, long), CFrame.new(cx + offset, y, cz)),
		part(parent, prefix .. "W", Vector3.new(thick, height, long), CFrame.new(cx - offset, y, cz)),
	}
	return list
end

local function buildHub(folder: Folder)
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = folder
	local floorY = -Hub.FloorThickness * HALF
	part(hub, "Floor", Vector3.new(Hub.Size, Hub.FloorThickness, Hub.Size), CFrame.new(0, floorY, 0), "Floor")
	for _, wall in walls(hub, "Wall", 0, 0, Hub.Size, Hub.WallHeight, 0) do
		wall.Color = color("Wall")
	end
	local marker = Hub.MarkerThickness
	local plaza = part(
		hub,
		"Plaza",
		Vector3.new(marker, Hub.PlazaRadius / HALF, Hub.PlazaRadius / HALF),
		CFrame.new(0, marker * HALF, 0) * CFrame.Angles(0, 0, math.rad(World.FullTurnDeg * HALF * HALF)),
		"Plaza"
	)
	plaza.Shape = Enum.PartType.Cylinder

	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = hub
	for i, position in Layout.hubSpawns(Pvp) do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn" .. tostring(i)
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = Hub.Spawns.ForceFieldDuration
		spawn.Size = Vector3.new(Hub.Spawns.Size, marker, Hub.Spawns.Size)
		spawn.CFrame = CFrame.lookAt(
			Vector3.new(position.X, marker, position.Z),
			Vector3.new(position.X / HALF, marker, position.Z / HALF)
		)
		spawn.Color = color("Plaza")
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.Parent = spawns
	end
end

local function buildDiscs(folder: Folder, built: Built)
	local discs = Instance.new("Folder")
	discs.Name = "Discs"
	discs.Parent = folder
	local marker = Hub.MarkerThickness
	local quarter = math.rad(World.FullTurnDeg * HALF * HALF)
	for _, disc in Layout.discs(Pvp) do
		local model = Instance.new("Model")
		model.Name = disc.id
		local base = part(
			model,
			"Pad",
			Vector3.new(marker, disc.radius / HALF, disc.radius / HALF),
			CFrame.new(disc.center.X, marker * HALF, disc.center.Z) * CFrame.Angles(0, 0, quarter),
			"Disc"
		)
		base.Shape = Enum.PartType.Cylinder
		local ringDiameter = (disc.radius + Hub.DiscRingWidth) / HALF
		local ring = part(
			model,
			"Ring",
			Vector3.new(marker * HALF, ringDiameter, ringDiameter),
			CFrame.new(disc.center.X, marker * HALF * HALF, disc.center.Z) * CFrame.Angles(0, 0, quarter),
			"White"
		)
		ring.Shape = Enum.PartType.Cylinder
		ring.CanCollide = false
		model.PrimaryPart = base
		model:SetAttribute(Tech.DiscAttributes.Mode, disc.mode)
		model.Parent = discs
		CollectionService:AddTag(model, Tech.DiscTag)
		built.discs[disc.id] = model
		built.discRings[disc.id] = ring
	end
end

local function buildDummy(parent: Instance, kind: string, index: number, origin: CFrame): Model
	local size = Hub.Training.DummySize
	local model = Instance.new("Model")
	model.Name = "Dummy" .. tostring(index) .. "_" .. kind
	local root = part(model, "HumanoidRootPart", Vector3.new(size.Body, size.Height, size.Body), origin, "Dummy")
	local head = part(
		model,
		"Head",
		Vector3.new(size.Head, size.Head, size.Head),
		origin * CFrame.new(0, (size.Height + size.Head) * HALF, 0),
		"Dummy"
	)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = head
	weld.Parent = root
	head.Anchored = false
	model.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.Parent = model
	model:SetAttribute(Tech.DummyKindAttribute, kind)
	model:SetAttribute(Tech.DummyDamageAttribute, 0)
	model.Parent = parent
	CollectionService:AddTag(model, Config.Combat.Tech.DummyTag)
	return model
end

local function buildTraining(folder: Folder, built: Built)
	local training = Instance.new("Folder")
	training.Name = "Training"
	training.Parent = folder
	local zone = Layout.training(Pvp)
	local marker = Hub.MarkerThickness
	part(
		training,
		"Zone",
		Vector3.new(zone.size.X, marker, zone.size.Z),
		CFrame.new(zone.center.X, marker * HALF, zone.center.Z),
		"Training"
	)
	local dummies = Instance.new("Folder")
	dummies.Name = "Dummies"
	dummies.Parent = training
	local height = Hub.Training.DummySize.Height
	for i, dummy in zone.dummies do
		local p = dummy.position
		local origin = CFrame.lookAt(
			Vector3.new(p.X, marker + height * HALF, p.Z),
			Vector3.new(p.X, marker + height * HALF, p.Z - 1)
		)
		local model = buildDummy(dummies, dummy.kind, i, origin)
		table.insert(built.dummies, { model = model, kind = dummy.kind, origin = origin })
	end
end

local function buildArena(folder: Folder, arena: any)
	local model = Instance.new("Folder")
	model.Name = arena.id
	model.Parent = folder
	local cx, cz = arena.center.X, arena.center.Z
	local thickness = Hub.FloorThickness
	part(
		model,
		"Floor",
		Vector3.new(arena.size, thickness, arena.size),
		CFrame.new(cx, arena.center.Y - thickness * HALF, cz),
		"Arena"
	)
	for i, cover in arena.covers do
		part(
			model,
			"Cover" .. tostring(i),
			Vector3.new(cover.W, cover.H, cover.D),
			CFrame.new(cx + cover.X, arena.center.Y + cover.H * HALF, cz + cover.Z),
			"Cover"
		)
	end
	local ceiling = Pvp.Arenas.CeilingHeight
	for _, wall in walls(model, "Bound", cx, cz, arena.size, ceiling, arena.center.Y) do
		invisible(wall)
	end
	local top = part(
		model,
		"Ceiling",
		Vector3.new(arena.size, Hub.WallThickness, arena.size),
		CFrame.new(cx, arena.center.Y + ceiling + Hub.WallThickness * HALF, cz)
	)
	invisible(top)
	local podium = Layout.podium(Pvp, arena)
	local p = Pvp.Arenas.Podium
	part(
		model,
		"Podium",
		Vector3.new(p.Size, p.Height, p.Size),
		CFrame.new(podium.X, arena.center.Y + p.Height * HALF, podium.Z),
		"Podium"
	)
end

-- Construit la carte une seule fois (idempotent : renvoie la carte existante si le dossier est déjà là).
function GreyMap.build(): Built
	local built: Built = {
		folder = nil :: any,
		discs = {},
		discRings = {},
		dummies = {},
	}
	local existing = workspace:FindFirstChild(World.FolderName)
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = World.FolderName
	built.folder = folder
	Lighting.ClockTime = World.ClockTime

	buildHub(folder)
	buildDiscs(folder, built)
	buildTraining(folder, built)
	local arenas = Instance.new("Folder")
	arenas.Name = "Arenas"
	arenas.Parent = folder
	for _, arena in Layout.arenas(Pvp) do
		buildArena(arenas, arena)
	end
	folder.Parent = workspace
	return built
end

-- Couleur d'anneau d'un état de disque (Config.Pvp.Discs.RingColors -> Palette).
function GreyMap.ringColor(state: string): Color3?
	local key = Pvp.Discs.RingColors[state]
	return if key then color(key) else nil
end

return GreyMap
