--!strict
-- CombatController (client) : entrées M1, lourde, garde et verrouillage (FON-CBT-001 à 004, FON-CTL-001),
-- retour local immédiat (animation, RG-GEN-02), annonces de coup (CombatHitClaim) pendant la fenêtre active,
-- annulation sur IntentResult, rendu des événements serveur (CombatEvent, CombatFx). Le serveur décide tout.
-- Entrées : Input/Actions (boutons tactiles T-012) ; clavier et souris liés ici par ContextActionService.
-- API : CombatController.getLockTarget() -> Model? (utilisée par DashController, référence du dash §4.1).

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local Geometry = require(Shared:WaitForChild("Combat"):WaitForChild("Geometry")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local Client = script.Parent.Parent.Parent
local Actions = require(Client:WaitForChild("Input"):WaitForChild("Actions")) :: any
local Runtime = require(Client:WaitForChild("Animation"):WaitForChild("Runtime")) :: any
local CombatFx = require(script.Parent:WaitForChild("CombatFx")) :: any

local Combat = Config.Combat
local T = Combat.Tech
local M1 = Combat.M1
local Heavy = Combat.Heavy

local CombatController = {}

local localPlayer = Players.LocalPlayer
local seq = 0
local lastM1At = -math.huge
local lastStep = 0
local lastRecoveryEnd = -math.huge
local endLagUntil = -math.huge
local current: any = nil -- attaque locale en cours : { remote, seq, anim, activeAt, activeEnd, hitbox, maxTargets, claimed }
local lockTarget: Model? = nil
local blocking = false

local function clock(): number
	return workspace:GetServerTimeNow()
end

local function character(): Model?
	return localPlayer.Character
end

local function rootOf(model: Instance?): BasePart?
	local root = model and model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function fighterId(): string
	local id = localPlayer:GetAttribute(T.FighterIdAttribute)
	return if type(id) == "string" then id else Config.Fighters.DefaultFighterId
end

local function myState(): string
	local state = localPlayer:GetAttribute(T.StateAttribute)
	return if type(state) == "string" then state else "Neutral"
end

-- Cibles possibles côté client : personnages des autres joueurs et mannequins (le serveur filtre le match).
local function candidates(): { Model }
	local list = {}
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer and player.Character then
			table.insert(list, player.Character)
		end
	end
	for _, model in CollectionService:GetTagged(T.DummyTag) do
		if model:IsA("Model") then
			table.insert(list, model)
		end
	end
	return list
end

local function cancelCurrent(name: string)
	local humanoid = character() and (character() :: Model):FindFirstChildOfClass("Humanoid")
	if current and humanoid then
		Runtime.stop(humanoid, current.anim)
	end
	current = nil
	lastStep = 0
	Actions.reject(name)
end

-- RG-CBT-03 : rotation vers la cible verrouillée, bornée à LockOnMaxTurnDeg.
local function faceLockTarget()
	local root = rootOf(character())
	local target = rootOf(lockTarget)
	if root == nil or target == nil then
		return
	end
	local to = Geometry.flat(target.Position - root.Position)
	local angle = Geometry.flatAngleDeg(root.CFrame.LookVector, to)
	if angle == nil or angle > M1.LockOnMaxTurnDeg then
		return
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(to.X, 0, to.Z))
end

local function startLocal(remote: string, anim: string, duration: number, startup: number, active: number, cfg: any)
	local humanoid = character() and (character() :: Model):FindFirstChildOfClass("Humanoid")
	if humanoid then
		Runtime.play(humanoid, anim, { duration = duration })
	end
	local now = clock()
	current = {
		remote = remote,
		seq = seq,
		anim = anim,
		activeAt = now + startup,
		activeEnd = now + startup + active,
		hitbox = cfg.Hitbox,
		maxTargets = cfg.MaxTargets,
		claimed = {},
		count = 0,
	}
end

local function onM1()
	local now = clock()
	local state = myState()
	local allowed = state == "Neutral" or state == "AttackRecovery" or state == "AttackActive" or state == "Dashing"
	if not allowed or now < endLagUntil or now - lastM1At < M1.ServerMinInterval then
		Actions.reject("M1")
		return
	end
	local step = 1
	if lastStep > 0 and lastStep < M1.HitCount and now <= lastRecoveryEnd + M1.ChainWindow then
		step = lastStep + 1
	end
	seq += 1
	local root = rootOf(character())
	local aim = if root then root.CFrame.LookVector else Vector3.zAxis
	faceLockTarget()
	if not NetClient.fire("CombatM1", { step = step, aim = aim, seq = seq }) then
		Actions.reject("M1")
		return
	end
	local cadence = M1.Startup + M1.Active + M1.Recovery
	lastM1At = now
	lastStep = step
	lastRecoveryEnd = now + cadence
	if step >= M1.HitCount then
		endLagUntil = lastRecoveryEnd + M1.EndLag
	end
	startLocal("CombatM1", string.format(Combat.Fx.Anim.M1, fighterId(), step), cadence, M1.Startup, M1.Active, M1)
end

local function onHeavy()
	local state = myState()
	if state ~= "Neutral" then
		Actions.reject("Heavy")
		return
	end
	local cooldownEnd = localPlayer:GetAttribute(T.CooldownAttributePrefix .. T.HeavyCooldownKey)
	if type(cooldownEnd) == "number" and clock() < cooldownEnd then
		Actions.reject("Heavy")
		return
	end
	seq += 1
	local root = rootOf(character())
	local aim = if root then root.CFrame.LookVector else Vector3.zAxis
	faceLockTarget()
	if not NetClient.fire("CombatHeavy", { aim = aim, seq = seq }) then
		Actions.reject("Heavy")
		return
	end
	local duration = Heavy.Startup + Heavy.Active + Heavy.Recovery
	startLocal(
		"CombatHeavy",
		string.format(Combat.Fx.Anim.Heavy, fighterId()),
		duration,
		Heavy.Startup,
		Heavy.Active,
		Heavy
	)
end

local function onBlock(active: boolean)
	if active == blocking then
		return
	end
	blocking = active
	if not NetClient.fire("CombatBlock", { active = active }) and active then
		blocking = false
		Actions.reject("Block")
	end
end

-- Verrouillage (FON-CTL-001) : la plus proche dans le cône de la caméra, à LockOn.MaxDistance au plus.
local function pickLock(exclude: Model?): Model?
	local root = rootOf(character())
	local camera = workspace.CurrentCamera
	if root == nil or camera == nil then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, model in candidates() do
		local other = rootOf(model)
		if other and model ~= exclude then
			local delta = other.Position - root.Position
			local angle = Geometry.flatAngleDeg(camera.CFrame.LookVector, delta)
			local dist = delta.Magnitude
			if
				angle
				and angle <= Combat.LockOn.ConeDeg * T.Half
				and dist <= Combat.LockOn.MaxDistance
				and dist < bestDist
			then
				best, bestDist = model, dist
			end
		end
	end
	return best
end

function CombatController.getLockTarget(): Model?
	return lockTarget
end

-- Annonces de coup (RG-CBT-12) : pendant la fenêtre active locale, cibles dans la hitbox de configuration.
local function claimStep()
	local a = current
	if a == nil then
		return
	end
	local now = clock()
	if now > a.activeEnd then
		current = nil
		return
	end
	if now < a.activeAt or a.count >= a.maxTargets then
		return
	end
	local root = rootOf(character())
	if root == nil then
		return
	end
	local margin = Combat.Hitbox.HurtboxMargin + T.HurtboxBodyRadius
	for _, model in candidates() do
		local other = rootOf(model)
		if other and not a.claimed[model] and a.count < a.maxTargets then
			if Geometry.boxContains(root.Position, root.CFrame.LookVector, a.hitbox, other.Position, margin) then
				a.claimed[model] = true
				a.count += 1
				NetClient.fire("CombatHitClaim", { seq = a.seq, target = model })
			end
		end
	end
	-- Verrou rompu si la cible disparaît ou s'éloigne (FON-CTL-001).
	local locked = rootOf(lockTarget)
	if lockTarget and (locked == nil or (locked.Position - root.Position).Magnitude > Combat.LockOn.MaxDistance) then
		lockTarget = nil
	end
end

local function onIntentResult(payload: any)
	if type(payload) ~= "table" then
		return
	end
	if payload.remote == "CombatM1" or payload.remote == "CombatHeavy" then
		if current and current.remote == payload.remote and current.seq == payload.seq then
			cancelCurrent(if payload.remote == "CombatM1" then "M1" else "Heavy")
		end
	elseif payload.remote == "CombatBlock" then
		blocking = false
		Actions.reject("Block")
	end
end

local function onCombatEvent(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local mine = character()
	if payload.type == "AttackStarted" then
		if payload.source == mine then
			if payload.kind == "M1" and type(payload.step) == "number" then
				lastStep = payload.step -- le serveur fait foi pour le numéro de coup
			end
			return
		end
		local humanoid = payload.source and payload.source:FindFirstChildOfClass("Humanoid")
		local id = if type(payload.fighterId) == "string" then payload.fighterId else Config.Fighters.DefaultFighterId
		if humanoid and payload.kind == "M1" then
			local cadence = M1.Startup + M1.Active + M1.Recovery
			Runtime.play(humanoid, string.format(Combat.Fx.Anim.M1, id, payload.step or 1), { duration = cadence })
		elseif humanoid and payload.kind == "Heavy" then
			local duration = Heavy.Startup + Heavy.Active + Heavy.Recovery
			Runtime.play(humanoid, string.format(Combat.Fx.Anim.Heavy, id), { duration = duration })
		end
	elseif payload.type == "Impact" then
		CombatFx.hitStop({ payload.source, payload.target }, payload.hitStop or 0)
		CombatFx.react(payload.target, payload.kind, payload.fromFront)
		if payload.target == mine and current and payload.kind ~= "Blocked" and payload.kind ~= "Parry" then
			cancelCurrent(if current.remote == "CombatM1" then "M1" else "Heavy") -- interruption (A5)
		end
	elseif payload.type == "Motion" and payload.kind == "Knockback" then
		local humanoid = payload.target and payload.target:FindFirstChildOfClass("Humanoid")
		if humanoid then
			Runtime.play(humanoid, Combat.Fx.Anim.Knockback, { duration = payload.duration })
		end
	end
end

-- Animations d'état des combattants (garde, relevé) à partir de l'attribut répliqué UB_State.
local function watchState(owner: Instance, getModel: () -> Model?)
	owner:GetAttributeChangedSignal(T.StateAttribute):Connect(function()
		local state = owner:GetAttribute(T.StateAttribute)
		local id = owner:GetAttribute(T.FighterIdAttribute)
		if type(state) == "string" then
			CombatFx.playState(getModel(), state, if type(id) == "string" then id else Config.Fighters.DefaultFighterId)
		end
		if owner == localPlayer and state ~= "Blocking" and not Actions.isHeld("Block") then
			blocking = false
		end
	end)
end

local function bindKeys()
	local keys = T.FallbackKeys
	local function bind(action: string, keyName: string)
		-- Indexer un Enum avec un nom inconnu lève une erreur : UserInputType d'abord, sinon KeyCode.
		local okType, asType = pcall(function()
			return (Enum.UserInputType :: any)[keyName]
		end)
		local input: any = if okType and asType then asType else (Enum.KeyCode :: any)[keyName]
		ContextActionService:BindActionAtPriority("UB_" .. action, function(_, inputState)
			if Actions.isBlocked() then
				return Enum.ContextActionResult.Pass
			end
			if inputState == Enum.UserInputState.Begin then
				Actions.fire(action, "Begin", "Keyboard")
			elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
				Actions.fire(action, "End", "Keyboard")
			end
			-- Le clic gauche reste disponible pour la caméra et l'interface.
			return if input == Enum.UserInputType.MouseButton1
				then Enum.ContextActionResult.Pass
				else Enum.ContextActionResult.Sink
		end, false, T.BindPriority, input)
	end
	bind("M1", keys.M1)
	bind("Heavy", keys.Heavy)
	bind("Block", keys.Block)
	bind("LockOn", keys.LockOn)
end

function CombatController.Init(_self: any)
	Actions.bind("M1", function(phase)
		if phase == "Begin" then
			onM1()
		end
	end)
	Actions.bind("Heavy", function(phase)
		if phase == "Begin" then
			onHeavy()
		end
	end)
	Actions.bind("Block", function(phase)
		onBlock(phase == "Begin")
	end)
	Actions.bind("LockOn", function(phase)
		if phase == "Begin" then
			lockTarget = if lockTarget then nil else pickLock(nil)
		end
	end)
	Actions.bind("LockOnNext", function(phase)
		if phase == "Begin" then
			lockTarget = pickLock(lockTarget) or lockTarget
		end
	end)
	if T.BindKeys then
		bindKeys()
	end
end

function CombatController.Start(_self: any)
	NetClient.on("IntentResult", onIntentResult)
	NetClient.on("CombatEvent", onCombatEvent)
	NetClient.on("CombatFx", CombatFx.onFx)
	RunService.Heartbeat:Connect(claimStep)
	local function watchPlayer(player: Player)
		watchState(player, function()
			return player.Character
		end)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	local function watchDummy(model: Instance)
		if model:IsA("Model") then
			watchState(model, function()
				return model
			end)
		end
	end
	CollectionService:GetInstanceAddedSignal(T.DummyTag):Connect(watchDummy)
	for _, model in CollectionService:GetTagged(T.DummyTag) do
		watchDummy(model)
	end
end

return CombatController
