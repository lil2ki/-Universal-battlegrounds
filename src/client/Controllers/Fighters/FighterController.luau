--!strict
-- FighterController (client) : entrées des capacités et de l'ultime, retour local immédiat, rendu des
-- événements serveur des combattants (FON-CHR-001 à 003, FON-ULT-001 ; T-010).
-- Entrées : Input/Actions (Ability1 à Ability4, Ultimate). Les boutons tactiles (T-012) publient sur Actions ou
-- appellent FighterController.cast(slotIndex) / FighterController.castUltimate(). Clavier : touches 1 à 4 et G
-- (ContextActionService, si Config.Fighters.Tech.BindKeys).
-- Le client ne décide de rien : il envoie une intention (slot, direction, point visé), joue l'animation
-- d'activation en local (RG-GEN-02) et l'arrête si le serveur refuse (IntentResult). Tout le reste (bras,
-- orbe, zones, marquages, cinématique) est affiché à partir des CombatEvent { type = "Fighter" } du serveur.
-- Animations, VFX et sons par identifiant du manifeste (façades T-014, T-015, T-016) ; contenu absent =
-- placeholders (PH-M Block pour le bras tant que la réserve R3 de T-013 n'est pas levée, PH-V, PH-S0).
-- Caméra des ultimes (P2) : orbite lente scriptée pour le lanceur et la cible seulement (RG-ULT-04) ;
-- option « secousses réduites » (Preferences cameraShake = false) : zoom simple.

local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any
local Shapes = require(Shared:WaitForChild("Fighters"):WaitForChild("Shapes")) :: any

local Client = script.Parent.Parent.Parent
local Actions = require(Client:WaitForChild("Input"):WaitForChild("Actions")) :: any
local Preferences = require(Client:WaitForChild("Input"):WaitForChild("Preferences")) :: any
local Anim = require(Client:WaitForChild("Animation"):WaitForChild("Runtime")) :: any
local Audio = require(Client:WaitForChild("Audio"):WaitForChild("Runtime")) :: any
local Effects = require(Client:WaitForChild("Effects")) :: any
local CombatController = require(script.Parent.Parent:WaitForChild("Combat"):WaitForChild("CombatController")) :: any

local Fighters = Config.Fighters
local Tech = Fighters.Tech
local PH = Tech.Placeholder

local FighterController = {}

local localPlayer = Players.LocalPlayer
local seq = 0
local pendingAnim: { [number]: { humanoid: Humanoid, id: string?, slot: string } } = {} -- seq -> animation locale à annuler
local casts: { [number]: any } = {} -- castId -> rendu en cours (bras, orbe, zone, marquage)
local camera: any = nil -- cinématique en cours pour ce client

-- Outils ---------------------------------------------------------------------------------------------------------

local function clock(): number
	return workspace:GetServerTimeNow()
end

local function rootOf(model: any): BasePart?
	if typeof(model) ~= "Instance" then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function humanoidOf(model: any): Humanoid?
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	return model:FindFirstChildOfClass("Humanoid")
end

local function fighterIdOf(owner: any): string
	local id = if typeof(owner) == "Instance" then owner:GetAttribute(Tech.FighterIdAttribute) else nil
	return if type(id) == "string" and Fighters.Kits[id] then id else Fighters.DefaultFighterId
end

local function abilityOf(fighterId: string, slot: string): any
	local kit = Fighters.Kits[fighterId]
	if kit == nil then
		return nil
	end
	if slot == Fighters.UltimateSlotName then
		return kit.Ultimate
	end
	return kit.Abilities[slot]
end

local function folder(): Folder
	local existing = workspace:FindFirstChild(PH.FolderName)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = PH.FolderName
	created.Parent = workspace
	return created
end

local function newPart(name: string, shape: Enum.PartType, color: string, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.BrickColor = BrickColor.new(color)
	part.Transparency = transparency
	part.Parent = folder()
	return part
end

-- Disque plat au sol (marquage de la Fracture, cercle d'avertissement de l'Implosion, zone de l'Orbe).
local function disc(position: Vector3, radius: number, color: string, lifetime: number): Part
	local part = newPart("UB_Telegraph", Enum.PartType.Cylinder, color, PH.TelegraphTransparency)
	part.Size = Vector3.new(PH.TelegraphThickness, radius / Tech.Half, radius / Tech.Half)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(PH.DiscRollDeg))
	Debris:AddItem(part, lifetime)
	return part
end

local function first(list: any): string?
	return if type(list) == "table" then list[1] else nil
end

-- Identifiants après le premier (effets d'impact : onde, cratère, poussière...).
local function rest(list: any): { string }
	local out = {}
	if type(list) == "table" then
		for index, id in list do
			if index > 1 then
				table.insert(out, id)
			end
		end
	end
	return out
end

local function playVfx(id: string?, target: any, fighterId: string, duration: number?)
	if id and target then
		Effects.play(id, target, { fighterId = fighterId, duration = duration })
	end
end

local function playSfx(id: string?, target: any)
	if id then
		Audio.play(id, target)
	end
end

local function playAnim(model: any, id: string?, duration: number?)
	local humanoid = humanoidOf(model)
	if humanoid and id then
		Anim.play(humanoid, id, { duration = duration })
	end
end

local function stopAnim(model: any, id: string?)
	local humanoid = humanoidOf(model)
	if humanoid and id then
		Anim.stop(humanoid, id)
	end
end

-- Entrées ----------------------------------------------------------------------------------------------------------

-- Direction : vers la cible verrouillée, sinon la caméra projetée à l'horizontale (fiche §2.1 « Visée »).
local function aimDirection(root: BasePart): Vector3?
	local lock = rootOf(CombatController.getLockTarget())
	local dir = if lock then lock.Position - root.Position else workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(dir.X, 0, dir.Z)
	return if flat.Magnitude > 0 then flat.Unit else nil
end

-- Point visé (Fracture, Implosion) : cible verrouillée, sinon sol sous la souris (PC). Le serveur le borne.
local function aimPoint(): Vector3?
	local lock = rootOf(CombatController.getLockTarget())
	if lock then
		return lock.Position
	end
	if not UserInputService.MouseEnabled then
		return nil
	end
	local mouse = UserInputService:GetMouseLocation()
	local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { localPlayer.Character :: any, folder() }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * Tech.AimRayLength, params)
	return if hit then hit.Position else nil
end

local function nextSeq(): number
	seq = seq % Config.Net.Bounds.AttackSequenceMax + 1
	return seq
end

local function request(slot: string, slotIndex: number?): boolean
	local character = localPlayer.Character
	local root = rootOf(character)
	local humanoid = humanoidOf(character)
	if root == nil or humanoid == nil then
		return false
	end
	local ability = abilityOf(fighterIdOf(localPlayer), slot)
	if ability == nil then
		return false
	end
	local isUlt = slot == Fighters.UltimateSlotName
	-- Retour local léger : un refus évident (cooldown, jauge) n'est pas envoyé ; le serveur revérifie tout.
	if isUlt then
		local gauge = localPlayer:GetAttribute(Tech.AwakeningAttribute)
		if type(gauge) == "number" and gauge < Config.Combat.Awakening.Max then
			return false
		end
	else
		local readyAt = localPlayer:GetAttribute(Tech.CooldownAttributePrefix .. slot)
		if type(readyAt) == "number" and clock() < readyAt then
			return false
		end
	end
	local aim = aimDirection(root)
	if aim == nil then
		return false
	end
	local n = nextSeq()
	local sent
	if isUlt then
		sent = NetClient.fire("UltimateCast", { aim = aim, seq = n })
	else
		sent = NetClient.fire("AbilityCast", { slot = slotIndex, aim = aim, point = aimPoint(), seq = n })
	end
	if not sent then
		return false
	end
	local animId = ability.Assets and ability.Assets.Anim
	if animId then
		Anim.play(humanoid, animId, { duration = ability.Activation })
	end
	pendingAnim[n] = { humanoid = humanoid, id = animId, slot = slot }
	task.delay(ability.Activation, function()
		pendingAnim[n] = nil
	end)
	return true
end

-- API pour T-012 (boutons tactiles) : slotIndex de 1 à AbilitySlots.
function FighterController.cast(slotIndex: number): boolean
	local slot = Fighters.SlotNames[slotIndex]
	if slot == nil then
		return false
	end
	local ok = request(slot, slotIndex)
	if not ok then
		Actions.reject(slot)
	end
	return ok
end

function FighterController.castUltimate(): boolean
	local ok = request(Fighters.UltimateSlotName, nil)
	if not ok then
		Actions.reject(Fighters.UltimateSlotName)
	end
	return ok
end

local function onIntentResult(payload: any)
	if type(payload) ~= "table" then
		return
	end
	if payload.remote ~= "AbilityCast" and payload.remote ~= "UltimateCast" then
		return
	end
	local pending = if type(payload.seq) == "number" then pendingAnim[payload.seq] else nil
	if pending then
		if pending.id then
			Anim.stop(pending.humanoid, pending.id)
		end
		pendingAnim[payload.seq] = nil
		Actions.reject(pending.slot) -- l'UI fait vibrer le bouton du slot refusé (§3.10)
	end
end

-- Rendu des événements serveur ----------------------------------------------------------------------------------

local function clearCast(id: any)
	local state = casts[id]
	if state == nil then
		return
	end
	casts[id] = nil
	for _, part in state.parts do
		part:Destroy()
	end
	if state.connection then
		state.connection:Disconnect()
	end
end

local function stateFor(id: any): any
	local state = casts[id]
	if state == nil then
		state = { parts = {} }
		casts[id] = state
	end
	return state
end

-- Bras étiré (PH-M Block, longueur portée par Size.Z) : épaule -> poing, avance à `speed`, retour sur Retract.
local function stretchArm(payload: any, ability: any)
	local source = payload.source
	local state = stateFor(payload.castId)
	local arm = newPart("UB_Arm", Enum.PartType.Block, PH.ArmColor, 0)
	local fist = newPart("UB_Fist", Enum.PartType.Ball, PH.ArmColor, 0)
	fist.Size = Vector3.one * PH.FistSize
	table.insert(state.parts, arm)
	table.insert(state.parts, fist)
	local startAt = clock()
	local dir: Vector3 = payload.dir
	state.reach = payload.reach
	state.connection = RunService.RenderStepped:Connect(function()
		local root = rootOf(source)
		if root == nil then
			clearCast(payload.castId)
			return
		end
		local t = clock() - startAt
		local length = math.min(state.reach, payload.speed * t)
		if state.retractAt then
			local k = if ability.RetractTime > 0
				then math.clamp((clock() - state.retractAt) / ability.RetractTime, 0, 1)
				else 1
			length = state.retractFrom * (1 - k)
			if k >= 1 then
				clearCast(payload.castId)
				return
			end
		end
		local right = root.CFrame.RightVector * PH.ArmShoulderOffset
		local shoulder = root.Position + right
		local tip = shoulder + dir * math.max(length, PH.ArmThickness)
		arm.Size = Vector3.new(PH.ArmThickness, PH.ArmThickness, (tip - shoulder).Magnitude)
		arm.CFrame = CFrame.lookAt((shoulder + tip) * Tech.Half, tip)
		fist.Position = tip
	end)
end

local function retractArm(payload: any)
	local state = casts[payload.castId]
	if state and state.retractAt == nil then
		state.retractAt = clock()
		state.retractFrom = payload.reach or state.reach or 0
	end
end

local function orb(payload: any)
	local state = stateFor(payload.castId)
	local ball = newPart("UB_Orb", Enum.PartType.Ball, PH.OrbColor, 0)
	ball.Size = Vector3.one * payload.radius * PH.ProjectileSizeFactor
	table.insert(state.parts, ball)
	local startAt = clock()
	state.connection = RunService.RenderStepped:Connect(function()
		local s = math.min(payload.range, payload.speed * (clock() - startAt))
		ball.Position = payload.origin + payload.dir * s
	end)
end

local function zone(payload: any, fighterId: string, ability: any)
	clearCast(payload.castId)
	local state = stateFor(payload.castId)
	table.insert(state.parts, disc(payload.position, payload.radius, PH.OrbColor, payload.duration))
	playVfx(ability.Assets.Vfx[#ability.Assets.Vfx], payload.position, fighterId, payload.duration)
	playSfx(first(ability.Assets.Sfx), payload.position)
end

-- Caméra cinématique (P2) : orbite lente autour de la scène, ou zoom simple si « secousses réduites ».
local function startCamera(payload: any, ult: any)
	local cam = workspace.CurrentCamera
	local root = rootOf(payload.source)
	local center = if typeof(payload.position) == "Vector3"
		then payload.position
		else (if root then root.Position else nil)
	if cam == nil or center == nil then
		return
	end
	local reduced = Preferences.get("cameraShake") == false
	camera = { previousType = cam.CameraType, previousFov = cam.FieldOfView, castId = payload.castId }
	if reduced then
		cam.FieldOfView = PH.CinematicFieldOfView
		return
	end
	local back = if root then -root.CFrame.LookVector else Vector3.zAxis
	local startAt = clock()
	cam.CameraType = Enum.CameraType.Scriptable
	camera.connection = RunService.RenderStepped:Connect(function()
		local eye, focus = Shapes.orbit(center, back, Tech.CinematicCamera, clock() - startAt)
		cam.CFrame = CFrame.lookAt(Vector3.new(eye.X, eye.Y, eye.Z), Vector3.new(focus.X, focus.Y, focus.Z))
	end)
	task.delay(ult.CinematicDuration, function()
		if camera and camera.castId == payload.castId then
			FighterController._endCamera()
		end
	end)
end

function FighterController._endCamera()
	local cam = workspace.CurrentCamera
	if camera == nil or cam == nil then
		return
	end
	if camera.connection then
		camera.connection:Disconnect()
	end
	cam.CameraType = camera.previousType
	cam.FieldOfView = camera.previousFov
	camera = nil
end

local function onFighterEvent(payload: any)
	local source = payload.source
	local fighterId = if type(payload.fighterId) == "string" then payload.fighterId else Fighters.DefaultFighterId
	local ability = abilityOf(fighterId, payload.slot)
	if ability == nil then
		return
	end
	local assets = ability.Assets or {}
	local root = rootOf(source)
	local isMine = source == localPlayer.Character
	local event = payload.event
	if event == "Cast" then
		if not isMine then
			playAnim(source, assets.Anim, ability.Activation)
		end
		playVfx(first(assets.Vfx), root, fighterId, ability.Activation)
		playSfx(first(assets.Sfx), root)
		if typeof(payload.position) == "Vector3" and payload.radius then
			-- Implosion : cercle d'avertissement dès t = 0, visible par tous (CA-CHR-003-3, ENF-ACC-004).
			local state = stateFor(payload.castId)
			table.insert(state.parts, disc(payload.position, payload.radius, PH.WarningColor, ability.Activation))
		end
	elseif event == "Extend" then
		stretchArm(payload, ability)
		playSfx(first(assets.Sfx), root)
	elseif event == "Retract" then
		retractArm(payload)
	elseif event == "Grab" then
		playAnim(source, assets.PullAnim, payload.duration)
		playAnim(payload.target, assets.VictimAnim, payload.duration)
		playVfx(first(assets.Vfx), rootOf(payload.target), fighterId, nil)
		playSfx(assets.Sfx[#assets.Sfx], rootOf(payload.target))
		retractArm({ castId = payload.castId })
	elseif event == "Headbutt" then
		playAnim(source, assets.HeadbuttAnim, nil)
		clearCast(payload.castId)
	elseif event == "Leap" then
		playAnim(source, assets.AirAnim, payload.duration)
		playSfx(first(assets.Sfx), root)
	elseif event == "Impact" or event == "Rupture" then
		if event == "Impact" then
			playAnim(source, assets.LandAnim, nil)
		end
		clearCast(payload.castId)
		for _, id in rest(assets.Vfx) do
			playVfx(id, payload.position, fighterId, nil)
		end
		playSfx(assets.Sfx[#assets.Sfx], payload.position)
	elseif event == "Channel" then
		playAnim(source, assets.LoopAnim, payload.count * payload.interval)
		playSfx(first(assets.Sfx), root)
	elseif event == "Tick" then
		playVfx(first(assets.Vfx), root, fighterId, ability.TickInterval)
	elseif event == "Projectile" then
		orb(payload)
	elseif event == "Zone" then
		zone(payload, fighterId, ability)
	elseif event == "ZoneEnd" or event == "Cancel" then
		clearCast(payload.castId)
		stopAnim(source, assets.Anim)
		if camera and camera.castId == payload.castId then
			FighterController._endCamera()
		end
	elseif event == "Burst" then
		playVfx(first(assets.Vfx), payload.position, fighterId, nil)
		playSfx(first(assets.Sfx), payload.position)
	elseif event == "Teleport" then
		playVfx(assets.Vfx[1], payload.from, fighterId, nil)
		playVfx(assets.Vfx[#assets.Vfx - 1], payload.to, fighterId, nil)
		playSfx(first(assets.Sfx), payload.to)
	elseif event == "Backstab" then
		playVfx(assets.Vfx[#assets.Vfx], root, fighterId, payload.duration)
	elseif event == "Marking" then
		local state = stateFor(payload.castId)
		table.insert(state.parts, disc(payload.position, payload.radius, PH.TelegraphColor, payload.duration))
		playVfx(first(assets.Vfx), payload.position, fighterId, payload.duration)
		playSfx(first(assets.Sfx), payload.position)
	elseif event == "UltCinematic" then
		clearCast(payload.castId)
		playAnim(source, assets.CasterAnim, payload.duration)
		playAnim(payload.target, assets.VictimAnim, payload.duration)
		for _, id in rest(assets.Vfx) do
			playVfx(id, payload.position or root, fighterId, payload.duration)
		end
		playSfx(assets.Sfx[#assets.Sfx], payload.position or root)
		-- Caméra imposée au lanceur et à la cible seulement (RG-ULT-04).
		if isMine or payload.target == localPlayer.Character then
			startCamera(payload, ability)
		end
	elseif event == "UltWhiff" then
		clearCast(payload.castId)
		playAnim(source, assets.WhiffAnim, payload.recovery)
	elseif event == "UltEnd" or event == "UltConflict" then
		clearCast(payload.castId)
		if camera and camera.castId == payload.castId then
			FighterController._endCamera()
		end
	end
end

local function onCombatEvent(payload: any)
	if type(payload) == "table" and payload.type == Tech.EventKind and type(payload.event) == "string" then
		onFighterEvent(payload)
	end
end

local function bindKeys()
	for _, slot in Fighters.SlotNames do
		local keyName = Tech.Keys[slot]
		local keyCode = keyName and (Enum.KeyCode :: any)[keyName]
		if keyCode then
			ContextActionService:BindActionAtPriority("UB_" .. slot, function(_, inputState)
				if Actions.isBlocked() then
					return Enum.ContextActionResult.Pass
				end
				if inputState == Enum.UserInputState.Begin then
					Actions.fire(slot, "Begin", "Keyboard")
				elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
					Actions.fire(slot, "End", "Keyboard")
				end
				return Enum.ContextActionResult.Sink
			end, false, Tech.BindPriority, keyCode)
		end
	end
	local ultKey = (Enum.KeyCode :: any)[Tech.Keys[Fighters.UltimateSlotName]]
	if ultKey then
		ContextActionService:BindActionAtPriority("UB_" .. Fighters.UltimateSlotName, function(_, inputState)
			if Actions.isBlocked() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				Actions.fire(Fighters.UltimateSlotName, "Begin", "Keyboard")
			end
			return Enum.ContextActionResult.Sink
		end, false, Tech.BindPriority, ultKey)
	end
end

function FighterController.Init(_self: any)
	for index, slot in Fighters.SlotNames do
		Actions.bind(slot, function(phase)
			if phase == "Begin" then
				FighterController.cast(index)
			end
		end)
	end
	Actions.bind(Fighters.UltimateSlotName, function(phase)
		if phase == "Begin" then
			FighterController.castUltimate()
		end
	end)
	if Tech.BindKeys then
		bindKeys()
	end
end

function FighterController.Start(_self: any)
	NetClient.on("IntentResult", onIntentResult)
	NetClient.on("CombatEvent", onCombatEvent)
	localPlayer.CharacterRemoving:Connect(function()
		FighterController._endCamera()
	end)
end

return FighterController
