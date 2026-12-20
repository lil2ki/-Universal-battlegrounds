--!strict
-- Effects/Builders : construction des instances d'un effet par famille (Roblox seulement ; aucune valeur réglable ici).
-- Familles : Burst, Wave, Zone, Cone, Orb, Trail, Highlight. Repli PH-V : Part Neon semi transparente (alpha-assets.md §0).
-- Tout est parenté à un conteneur unique : le détruire nettoie l'effet entier (tweens, émetteurs, traînées compris).

local TweenService = game:GetService("TweenService")

local Builders = {}

local function color3(rgb: { number }): Color3
	return Color3.fromRGB(table.unpack(rgb))
end

local function newPart(cfg: any, name: string, shape: Enum.PartType, size: Vector3, cframe: CFrame, params: any): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Material = Enum.Material.Neon
	part.Color = color3(params.color)
	part.Transparency = params.transparency
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = cfg.Safety.CanCollide
	part.CanQuery = cfg.Safety.CanQuery
	part.CanTouch = cfg.Safety.CanTouch
	part.CastShadow = cfg.Safety.CastShadow
	return part
end

-- Suit la cible : soudure à la pièce d'ancrage (aucune écriture de position par image).
local function attach(part: Part, anchor: BasePart?, params: any)
	if anchor and params.follow then
		part.Anchored = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = anchor
		weld.Part1 = part
		weld.Parent = part
	end
end

local function fadeInfo(cfg: any, duration: number, fadeAll: boolean): TweenInfo
	if fadeAll then
		return TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
	local fade = duration * cfg.Build.FadeOutShare
	return TweenInfo.new(fade, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, duration - fade)
end

local function emitterTexture(cfg: any, assets: any): string
	local id = cfg.Build.ParticleTextureId
	if assets.has(id) then
		local content = assets.get(id)
		if content ~= "" then
			return content
		end
	end
	return cfg.Build.ParticleTexture
end

local function addEmitter(cfg: any, assets: any, parent: Instance, params: any, continuous: boolean)
	if params.particles <= 0 then
		return
	end
	local build = cfg.Build
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = emitterTexture(cfg, assets)
	emitter.Color = ColorSequence.new(color3(params.color))
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(build.ParticleSize, 0)
	emitter.Transparency = NumberSequence.new(cfg.Safety.MinTransparency, 1)
	emitter.Lifetime = NumberRange.new(build.ParticleLifetimeMin, build.ParticleLifetimeMax)
	emitter.Speed = NumberRange.new(build.ParticleSpeed)
	emitter.SpreadAngle = Vector2.new(build.ParticleSpread, build.ParticleSpread)
	emitter.Name = "UB_Particles"
	if continuous then
		emitter.Rate = params.particles / math.max(params.duration, build.ParticleLifetimeMin)
		emitter.Enabled = true
	else
		emitter.Rate = 0
		emitter.Enabled = false
	end
	emitter.Parent = parent
	if not continuous then
		emitter:Emit(params.particles)
	end
end

-- Corps mis à l'échelle (Burst, Wave, Orb, Zone) : Ball ou Disc/Cylinder, grossit, rétrécit ou reste, puis s'efface.
local function buildBody(cfg: any, assets: any, container: Folder, origin: CFrame, anchor: BasePart?, params: any)
	local build = cfg.Build
	local diameter = params.radius * build.DiameterFactor
	local isBall = params.shape == "Ball"
	local thickness = params.height or build.ZoneThickness
	local fullSize = if isBall then Vector3.one * diameter else Vector3.new(thickness, diameter, diameter)
	local startScale = if params.grow == "Expand" then build.WaveStartScale else 1
	local endScale = if params.grow == "Shrink" then build.WaveStartScale else 1
	local function scaled(scale: number): Vector3
		if isBall then
			return fullSize * scale
		end
		return Vector3.new(thickness, diameter * scale, diameter * scale)
	end
	local cframe = origin
	if not isBall then
		local lift = Vector3.new(0, thickness * build.Half, 0)
		cframe = origin * CFrame.new(lift) * CFrame.Angles(0, 0, build.QuarterTurn)
	end
	local part = newPart(
		cfg,
		params.id,
		if isBall then Enum.PartType.Ball else Enum.PartType.Cylinder,
		scaled(startScale),
		cframe,
		params
	)
	part.Parent = container
	attach(part, anchor, params)
	local persistent = params.grow == "Static"
	TweenService:Create(
		part,
		TweenInfo.new(params.duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = scaled(endScale) }
	):Play()
	TweenService:Create(part, fadeInfo(cfg, params.duration, not persistent), { Transparency = 1 }):Play()
	addEmitter(cfg, assets, part, params, params.family == "Orb" and persistent)
end

-- Cône plat PH-V : lamelles réparties dans l'angle, du lanceur vers l'avant (-Z).
local function buildCone(cfg: any, assets: any, container: Folder, origin: CFrame, anchor: BasePart?, params: any)
	local build = cfg.Build
	local count = params.slats
	local range = params.radius
	local spread = math.rad(params.angle or 0)
	for index = 0, count - 1 do
		local t = if count > 1 then index / (count - 1) - build.Half else 0
		local cframe = origin
			* CFrame.Angles(0, spread * t, 0)
			* CFrame.new(0, build.ZoneThickness * build.Half, -range * build.Half)
		local slat = newPart(
			cfg,
			params.id,
			Enum.PartType.Block,
			Vector3.new(build.ConeSlatWidth, build.ZoneThickness, range),
			cframe,
			params
		)
		slat.Parent = container
		attach(slat, anchor, params)
		TweenService:Create(slat, fadeInfo(cfg, params.duration, false), { Transparency = 1 }):Play()
	end
	local carrier = newPart(
		cfg,
		params.id,
		Enum.PartType.Block,
		Vector3.one * build.ZoneThickness,
		origin,
		{ color = params.color, transparency = 1 }
	)
	carrier.Parent = container
	attach(carrier, anchor, params)
	addEmitter(cfg, assets, carrier, params, false)
end

local function buildTrail(cfg: any, _assets: any, container: Folder, origin: CFrame, anchor: BasePart?, params: any)
	local build = cfg.Build
	local carrier = anchor
	if carrier == nil or not params.follow then
		local made = newPart(
			cfg,
			params.id,
			Enum.PartType.Block,
			Vector3.one * build.ZoneThickness,
			origin,
			{ color = params.color, transparency = 1 }
		)
		made.Parent = container
		carrier = made
	end
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, build.TrailOffset, 0)
	top.Parent = carrier
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -build.TrailOffset, 0)
	bottom.Parent = carrier
	local trail = Instance.new("Trail")
	trail.Name = params.id
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new(color3(params.color))
	trail.Lifetime = params.duration
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new(params.transparency, 1)
	trail.WidthScale = NumberSequence.new(build.TrailWidth, 0)
	trail.Parent = carrier
	-- Les attachements et la traînée sont détruits avec le conteneur (ou, sur une pièce suivie, par destroyExtras).
	return { top, bottom, trail }
end

local function buildHighlight(cfg: any, assets: any, container: Folder, origin: CFrame, anchor: BasePart?, params: any)
	if anchor == nil then
		buildBody(cfg, assets, container, origin, anchor, params)
		return
	end
	local build = cfg.Build
	local highlight = Instance.new("Highlight")
	highlight.Name = params.id
	highlight.Adornee = anchor:FindFirstAncestorOfClass("Model") or anchor
	highlight.FillColor = color3(params.color)
	highlight.OutlineColor = color3(params.color)
	highlight.FillTransparency = math.max(params.transparency, build.HighlightFillTransparency)
	highlight.OutlineTransparency = build.HighlightOutlineTransparency
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = container
end

-- Construit l'effet ; retourne le conteneur et les instances à détruire en plus (sur une pièce qui n'est pas la nôtre).
function Builders.build(
	cfg: any,
	assets: any,
	parent: Instance,
	origin: CFrame,
	anchor: BasePart?,
	params: any
): (Folder, { Instance })
	local container = Instance.new("Folder")
	container.Name = params.id
	container.Parent = parent
	local extras: { Instance } = {}
	local family = params.family
	if family == "Cone" then
		buildCone(cfg, assets, container, origin, anchor, params)
	elseif family == "Trail" then
		extras = buildTrail(cfg, assets, container, origin, anchor, params)
	elseif family == "Highlight" then
		buildHighlight(cfg, assets, container, origin, anchor, params)
	else
		buildBody(cfg, assets, container, origin, anchor, params)
	end
	return container, extras
end

return Builders
