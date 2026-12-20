--!strict
-- DashController (client) : dash (FON-DSH-001 à 004). Classification locale (DashRules, mêmes règles que le
-- serveur), déplacement prédit immédiatement (LinearVelocity horizontale, arrêt devant un obstacle), aimantation
-- du dash offensif, orientation vers la cible pendant le défensif, annulation sur refus (IntentResult) et
-- reprise sur « DashCorrected » (type imposé par le serveur). Touche : Preferences.dashKey (D-13), sauf si un
-- ProximityPrompt la réclame (PO-05). Bouton tactile : Input/Actions « Dash » (T-012).

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local DashRules = require(Shared:WaitForChild("Combat"):WaitForChild("DashRules")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local Client = script.Parent.Parent.Parent
local Actions = require(Client:WaitForChild("Input"):WaitForChild("Actions")) :: any
local Preferences = require(Client:WaitForChild("Input"):WaitForChild("Preferences")) :: any
local PromptGuard = require(Client:WaitForChild("Input"):WaitForChild("PromptGuard")) :: any
local Runtime = require(Client:WaitForChild("Animation"):WaitForChild("Runtime")) :: any
local CombatController = require(script.Parent.Parent:WaitForChild("Combat"):WaitForChild("CombatController")) :: any

local Dash = Config.Dash
local T = Config.Combat.Tech
local ACTION_NAME = "UB_Dash"

local DashController = {}

local localPlayer = Players.LocalPlayer
local active: any = nil -- { attachment, anim, facing }
local boundKey: Enum.KeyCode? = nil

local function rootOf(model: Instance?): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function fighterId(): string
	local id = localPlayer:GetAttribute(T.FighterIdAttribute)
	return if type(id) == "string" and Config.Fighters.Roster[id] then id else Config.Fighters.DefaultFighterId
end

local function kitDash(): any
	local kit = Config.Fighters.Kits[fighterId()]
	return kit and kit.Dash
end

local function stopDash()
	local current = active
	active = nil
	if current == nil then
		return
	end
	if current.attachment then
		current.attachment:Destroy()
	end
	if current.facing then
		current.facing:Disconnect()
	end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.AutoRotate = true
		Runtime.stop(humanoid, current.anim)
	end
end

local function others(): { any }
	local list = {}
	for _, player in Players:GetPlayers() do
		local root = player ~= localPlayer and rootOf(player.Character)
		if root then
			table.insert(list, { key = player.Character, position = root.Position })
		end
	end
	for _, model in CollectionService:GetTagged(T.DummyTag) do
		local root = rootOf(model)
		if root then
			table.insert(list, { key = model, position = root.Position })
		end
	end
	return list
end

-- Déplacement local : vitesse constante distance / durée ; obstacle = arrêt devant (A2).
local function perform(kind: string, direction: Vector3, distance: number, duration: number, refPosition: Vector3?)
	stopDash()
	local character = localPlayer.Character
	local root = rootOf(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or not (duration > 0) then
		return
	end
	local dir = Vector3.new(direction.X, 0, direction.Z)
	if dir.Magnitude <= 0 then
		return
	end
	dir = dir.Unit
	local travel = distance
	if kind == "Offensive" and refPosition then
		local homed, along = DashRules.offensiveTravel(root.Position, dir, distance, refPosition)
		dir = Vector3.new(homed.X, 0, homed.Z).Unit
		travel = along
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Model }
	local cast = workspace:Spherecast(root.Position, Dash.ObstacleProbeRadius, dir * travel, params)
	if cast then
		travel = math.max(0, cast.Distance)
	end
	local speed = distance / duration
	local plan = DashRules.plan(kind, kitDash(), false)
	local fraction = if kind == "Offensive" then plan.teleportFraction else 0
	if fraction > 0 then
		-- Téléportation partielle (Void Sorcerer, 10.5.3) : saut immédiat, puis le reste du trajet.
		local model = character :: Model
		model:PivotTo(root.CFrame + dir * travel * fraction)
		travel -= travel * fraction
	end
	local time = travel / speed
	local anim = string.format(Config.Combat.Fx.Anim.Dash, fighterId(), kind)
	Runtime.play(humanoid, anim, { duration = duration })
	local attachment = Instance.new("Attachment")
	attachment.Name = T.MoverName
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	mover.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
	mover.VectorVelocity = dir * speed
	mover.Parent = attachment
	attachment.Parent = root
	local state = { attachment = attachment, anim = anim, facing = nil :: RBXScriptConnection? }
	if kind == "Defensive" and Dash.Defensive.KeepFacingTarget and refPosition then
		-- FON-DSH-003 : le combattant reste orienté vers la cible pendant tout le repli.
		humanoid.AutoRotate = false
		state.facing = RunService.RenderStepped:Connect(function()
			local r = rootOf(localPlayer.Character)
			if r then
				r.CFrame = CFrame.lookAt(r.Position, Vector3.new(refPosition.X, r.Position.Y, refPosition.Z))
			end
		end)
	end
	active = state
	task.delay(time, function()
		if active == state then
			stopDash()
		end
	end)
end

local function attemptDash()
	local character = localPlayer.Character
	local root = rootOf(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = workspace.CurrentCamera
	if root == nil or humanoid == nil or camera == nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	local state = localPlayer:GetAttribute(T.StateAttribute)
	local lockEnd = localPlayer:GetAttribute(Dash.Tech.LockAttribute)
	local aerial = humanoid.FloorMaterial == Enum.Material.Air
	local refused = (state ~= nil and state ~= "Neutral" and state ~= "AttackRecovery")
		or (type(lockEnd) == "number" and now < lockEnd)
		or (aerial and localPlayer:GetAttribute(Dash.Tech.AirDashAttribute) == true)
	if refused then
		Actions.reject("Dash")
		return
	end
	local input = if humanoid.MoveDirection.Magnitude > 0 then humanoid.MoveDirection else nil
	local lock = CombatController.getLockTarget()
	local ref = DashRules.pickRefTarget(root.Position, camera.CFrame.LookVector, others(), lock)
	local refDir = if ref then ref.position - root.Position else nil
	local kind, _, direction = DashRules.classifyDash(input, root.CFrame.LookVector, refDir)
	local cooldownEnd = localPlayer:GetAttribute(T.CooldownAttributePrefix .. DashRules.cooldownKey(kind))
	if type(cooldownEnd) == "number" and now < cooldownEnd then
		Actions.reject("Dash")
		return
	end
	local dirVector = Vector3.new(direction.X, 0, direction.Z).Unit
	local payload = { kind = kind, direction = dirVector, target = if ref then ref.key else nil, aerial = aerial }
	if not NetClient.fire("Dash", payload) then
		Actions.reject("Dash")
		return
	end
	local plan = DashRules.plan(kind, kitDash(), aerial)
	perform(kind, dirVector, plan.distance, plan.duration, if ref then ref.position else nil)
end

local function bindKey()
	if boundKey then
		ContextActionService:UnbindAction(ACTION_NAME)
		boundKey = nil
	end
	if not T.BindKeys then
		return
	end
	local name = Preferences.get("dashKey") or T.FallbackKeys.Dash
	local ok, key = pcall(function()
		return (Enum.KeyCode :: any)[name]
	end)
	if not ok or key == nil then
		key = (Enum.KeyCode :: any)[T.FallbackKeys.Dash]
	end
	boundKey = key
	ContextActionService:BindActionAtPriority(ACTION_NAME, function(_, inputState)
		if Actions.isBlocked() or PromptGuard.isKeyClaimed(key) then
			return Enum.ContextActionResult.Pass -- PO-05 : priorité au ProximityPrompt d'une borne
		end
		if inputState == Enum.UserInputState.Begin then
			Actions.fire("Dash", "Begin", "Keyboard")
		elseif inputState == Enum.UserInputState.End then
			Actions.fire("Dash", "End", "Keyboard")
		end
		return Enum.ContextActionResult.Sink
	end, false, T.BindPriority, key)
end

function DashController.Init(_self: any)
	Actions.bind("Dash", function(phase)
		if phase == "Begin" then
			attemptDash()
		end
	end)
	bindKey()
	Preferences.onChanged("dashKey", bindKey)
end

function DashController.Start(_self: any)
	NetClient.on("IntentResult", function(payload: any)
		if type(payload) == "table" and payload.remote == "Dash" then
			stopDash()
			Actions.reject("Dash")
		end
	end)
	NetClient.on("CombatEvent", function(payload: any)
		if type(payload) == "table" and payload.type == "DashCorrected" and typeof(payload.direction) == "Vector3" then
			local lock = CombatController.getLockTarget()
			local ref = rootOf(lock)
			perform(payload.kind, payload.direction, payload.distance, payload.duration, ref and ref.Position)
		end
	end)
	localPlayer.CharacterAdded:Connect(function()
		active = nil
	end)
end

return DashController
