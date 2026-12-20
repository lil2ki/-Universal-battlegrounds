--!strict
-- Effects/Shake : secousse de caméra locale (décalage du Humanoid), durée et amplitude fournies par Params.shake.
-- Une seule secousse à la fois ; le décalage d'origine est toujours restauré.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shake = {}

local active = false

function Shake.play(duration: number, amplitude: number)
	if active then
		return
	end
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil then
		return
	end
	active = true
	local base = humanoid.CameraOffset
	local started = os.clock()
	local random = Random.new()
	local connection: RBXScriptConnection? = nil
	connection = RunService.RenderStepped:Connect(function()
		local progress = (os.clock() - started) / duration
		if progress >= 1 or humanoid.Parent == nil then
			if connection then
				connection:Disconnect()
			end
			active = false
			if humanoid.Parent then
				humanoid.CameraOffset = base
			end
			return
		end
		local strength = amplitude * (1 - progress)
		humanoid.CameraOffset = base + Vector3.new(random:NextNumber(-1, 1), random:NextNumber(-1, 1), 0) * strength
	end)
end

return Shake
