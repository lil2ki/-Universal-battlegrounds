--!strict
-- Branchement réel du lecteur (Roblox) : Shared.Assets, Instance.new("Animation"), task.
-- API publiée pour T-009, T-010, T-011 :
--   local Runtime = require(script.Parent.Animation.Runtime)
--   local handle = Runtime.play(humanoid, "UB_Anim_RubberBrawlerM1_Hit1", { duration = ..., onMarker = {...} })
--   Runtime.stop(humanoid, "UB_Anim_RubberBrawlerM1_Hit1")
-- Aucun identifiant Roblox ici : la lecture passe par Assets.get.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnimationPlayer = require(script.Parent.AnimationPlayer)
local Assets = require(ReplicatedStorage.Shared.Assets)

local player = AnimationPlayer.new({
	assets = Assets,
	createAnimation = function(content: string)
		local animation = Instance.new("Animation")
		animation.AnimationId = content
		return animation
	end,
	scheduler = {
		delay = function(seconds: number, fn: () -> ())
			return task.delay(seconds, fn)
		end,
		cancel = function(token: any)
			task.cancel(token)
		end,
		now = os.clock,
	},
})

local Runtime = {}

function Runtime.play(humanoid: Humanoid, animId: string, options: AnimationPlayer.Options?): AnimationPlayer.Handle
	return player:play(humanoid, animId, options)
end

function Runtime.stop(humanoid: Humanoid, animId: string?, fadeTime: number?)
	player:stop(humanoid, animId, fadeTime)
end

function Runtime.setPaused(humanoid: Humanoid, paused: boolean)
	player:setPaused(humanoid, paused)
end

return Runtime
