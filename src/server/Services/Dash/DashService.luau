--!strict
-- DashService : intention de dash côté serveur (FON-DSH-001 à 004 ; architecture-v1.md §3).
-- Validation et classification par CombatApi (Shared/Combat/Session + DashRules : état, verrou global, cooldown
-- du type, reclassification ± tolérance, aérien décidé par le serveur). Le client déplace son personnage
-- (prédiction) ; le serveur contrôle la position de fin (≤ ServerDistanceFactorMax × distance prévue, E2),
-- corrige et signale la suspicion. Atterrissage : AirDashUsed remis à faux (RG-DSH-08).
-- Remote possédé : Dash. Émet : IntentResult (refus), CombatEvent « DashCorrected » (type imposé, au seul joueur).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any

local CombatApi = require(script.Parent.Parent:WaitForChild("Combat"):WaitForChild("CombatApi")) :: any

local DashConfig = Config.Dash
local CombatTech = Config.Combat.Tech

local DashService = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function onDash(player: Player, payload: any)
	local root = rootOf(player)
	if root == nil then
		return
	end
	local claim = {
		kind = payload.kind,
		direction = payload.direction,
		target = payload.target,
		aerial = payload.aerial,
	}
	local ok, reason, start = CombatApi.intentDash(player, claim)
	if not ok then
		NetServer.fire("IntentResult", player, { remote = "Dash", reason = reason or "refused" })
		return
	end
	local dir = Vector3.new(start.direction.X, 0, start.direction.Z)
	if start.kind ~= payload.kind then
		NetServer.fire("CombatEvent", player, {
			type = "DashCorrected",
			kind = start.kind,
			direction = dir,
			distance = start.plan.distance,
			duration = start.plan.duration,
		})
	end
	local from = root.Position
	local planned = start.plan.distance
	task.delay(start.plan.duration + DashConfig.Tech.EndCheckGrace, function()
		local now = rootOf(player)
		if now == nil then
			return
		end
		local displacement = flat(now.Position - from).Magnitude
		if not CombatApi.reportDashEnd(player, displacement, planned) then
			local character = player.Character
			if character and dir.Magnitude > 0 then
				local target = from + dir.Unit * planned
				local rotation = now.CFrame - now.CFrame.Position
				character:PivotTo(CFrame.new(target.X, now.Position.Y, target.Z) * rotation)
			end
		end
	end)
end

local function watchLanding(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", CombatTech.CharacterPartWait) :: Humanoid?
	if humanoid == nil then
		return
	end
	humanoid:GetPropertyChangedSignal("FloorMaterial"):Connect(function()
		if humanoid.FloorMaterial ~= Enum.Material.Air and CombatApi.isReady() then
			CombatApi.land(player)
		end
	end)
end

function DashService.Init(_self: any)
	NetServer.on("Dash", onDash)
end

function DashService.Start(_self: any)
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			watchLanding(player, character)
		end)
		if player.Character then
			watchLanding(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return DashService
