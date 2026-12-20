--!strict
-- MatchController : côté client du match 1v1 (FON-PVP-003, FON-PVP-005, FON-MVP-002 ; T-011).
-- 1. RG-PVP-08 : dès que UB_MatchId est posé, sonde le sol de l'arène sous le personnage, puis envoie
--    MatchClientReady { matchId } (une fois par match).
-- 2. RG-PVP-15 : « Reset » de Roblox désactivé tant que le joueur est en match.
-- 3. FON-MVP-002 : caméra de la cérémonie (travelling de CameraTravel vers le MVP, départ à MvpStart.startAt en
--    horloge serveur, RG-MVP-07) ; caméra rendue au joueur à la fin, à « Passer » (Results reçu) ou au retour.
-- Le bandeau, le bouton « Passer » (MvpSkip) et l'écran de fin relèvent de l'UI (T-012).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local Pvp = Config.Pvp
local Ceremony = Config.Mvp.Ceremony
local Tech = Pvp.Tech

local MatchController = {}

local player = Players.LocalPlayer
local probing: string? = nil
local ceremonyToken = 0

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function setResetEnabled(enabled: boolean)
	task.spawn(function()
		for _ = 1, Tech.ResetCoreRetries do
			local ok = pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", enabled)
			if ok then
				return
			end
			task.wait(Tech.ResetCoreRetryDelay)
		end
	end)
end

-- Sol présent sous le personnage = arène chargée (streaming compris).
local function groundBelow(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Model }
	return workspace:Raycast(root.Position, Vector3.new(0, -Pvp.Flow.ReadyProbeDepth, 0), params) ~= nil
end

local function startProbe(matchId: string)
	if probing == matchId then
		return
	end
	probing = matchId
	task.spawn(function()
		while probing == matchId and player:GetAttribute(Tech.MatchIdAttribute) == matchId do
			if groundBelow() and NetClient.fire("MatchClientReady", { matchId = matchId }) then
				return
			end
			task.wait(Pvp.Flow.ReadyProbeInterval)
		end
	end)
end

local function restoreCamera()
	ceremonyToken += 1
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Custom
	end
end

local function onMatchIdChanged()
	local matchId = player:GetAttribute(Tech.MatchIdAttribute)
	if type(matchId) == "string" and matchId ~= "" then
		setResetEnabled(false)
		startProbe(matchId)
	else
		probing = nil
		setResetEnabled(true)
		restoreCamera()
	end
end

local function playCeremony(payload: any)
	if type(payload.startAt) ~= "number" or type(payload.duration) ~= "number" then
		return
	end
	ceremonyToken += 1
	local token = ceremonyToken
	task.delay(math.max(0, payload.startAt - serverNow()), function()
		if token ~= ceremonyToken then
			return
		end
		local mvp = Players:GetPlayerByUserId(payload.userId)
		local character = mvp and mvp.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if root == nil or not root:IsA("BasePart") or camera == nil then
			return -- état « Chargement » (alpha-ux.md §3.12) : caméra laissée telle quelle
		end
		local focus = root.Position
		local eye = focus + root.CFrame.LookVector * Ceremony.CameraDistance + Vector3.new(0, Ceremony.CameraHeight, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		TweenService:Create(camera, TweenInfo.new(Ceremony.CameraTravel), { CFrame = CFrame.lookAt(eye, focus) }):Play()
		task.delay(math.max(0, payload.startAt + payload.duration - serverNow()), function()
			if token == ceremonyToken then
				restoreCamera()
			end
		end)
	end)
end

function MatchController.Start(_self: any)
	player:GetAttributeChangedSignal(Tech.MatchIdAttribute):Connect(onMatchIdChanged)
	onMatchIdChanged()
	NetClient.on("MatchEvent", function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if payload.type == "MvpStart" then
			playCeremony(payload)
		elseif payload.type == "Results" or payload.type == "ReturnToHub" then
			restoreCamera()
		end
	end)
end

return MatchController
