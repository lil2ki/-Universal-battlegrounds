--!strict
-- Branchement réel du lecteur sonore (Roblox) : Shared.Assets, Shared.Config.Audio, SoundService, task.
-- API publiée pour T-009 (CombatFx), T-010, T-011 et T-012 :
--   local Audio = require(script.Parent.Audio.Runtime)       -- depuis src/client/<dossier>
--   local handle = Audio.play("UB_Sfx_CommonHit_Heavy", hitPart, { volume = 1, pitch = 1 })
--     cible : BasePart / Attachment (son spatial), Vector3 (position du monde), ou nil (non spatial)
--     options : volume, pitch (multiplicateurs), priority ("UltWarning" | "SelfImpact" | "OwnAction" | ...),
--               spatial (false = jamais spatialisé), onEnd(completed)
--     handle : { soundId, placeholder, audible, isPlaying(), stop() }
--   Audio.stop("UB_Sfx_VoidSorcererPullOrb_Hum")             -- arrête les boucles d'un son
--   Audio.stop(nil, "Sfx")                                   -- tout un groupe ; Audio.stopAll()
--   Audio.setGroupVolume("Sfx" | "Ui" | "Music", 0.5)        -- catégories de volume (T-012, ENF-ACC-001)
-- Aucun identifiant Roblox ici : la lecture passe par Assets.get. Un son non publié se replie selon
-- Config.Audio (silence, blip ou autre son) et le jeu reste jouable.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local AudioConfig = require(ReplicatedStorage.Shared.Config.Audio)
local Assets = require(ReplicatedStorage.Shared.Assets)
local AudioPlayer = require(script.Parent.AudioPlayer)

-- Les SoundGroup (noms de Config.Audio.Groups) sont créés une fois ; ceux qui existent déjà (T-012) sont gardés.
local soundGroups: { [string]: SoundGroup } = {}
for key, group in AudioConfig.Groups do
	local existing = SoundService:FindFirstChild(group.Name)
	if existing ~= nil and existing:IsA("SoundGroup") then
		soundGroups[key] = existing
	else
		local created = Instance.new("SoundGroup")
		created.Name = group.Name
		created.Volume = group.Volume
		created.Parent = SoundService
		soundGroups[key] = created
	end
end

local function listenerPosition(): Vector3?
	local camera = Workspace.CurrentCamera
	return if camera ~= nil then camera.CFrame.Position else nil
end

local function positionOf(target: any): Vector3?
	if typeof(target) == "Vector3" then
		return target
	elseif typeof(target) == "Instance" then
		if target:IsA("BasePart") then
			return target.Position
		elseif target:IsA("Attachment") then
			return target.WorldPosition
		end
	end
	return nil
end

local player = AudioPlayer.new({
	config = AudioConfig,
	assets = Assets,
	scheduler = {
		delay = function(seconds: number, fn: () -> ())
			return task.delay(seconds, fn)
		end,
		cancel = function(token: any)
			task.cancel(token)
		end,
		now = os.clock,
	},
	distanceTo = function(target: any): number?
		local from, position = listenerPosition(), positionOf(target)
		if from == nil or position == nil then
			return nil
		end
		return (position - from).Magnitude
	end,
	applyGroupVolume = function(group: string, volume: number)
		local soundGroup = soundGroups[group]
		if soundGroup ~= nil then
			soundGroup.Volume = volume
		end
	end,
	createSound = function(spec: AudioPlayer.SoundSpec): AudioPlayer.SoundObject
		local sound = Instance.new("Sound")
		sound.Name = spec.soundId
		sound.SoundId = spec.content
		sound.Volume = spec.volume
		sound.PlaybackSpeed = spec.pitch
		sound.Looped = spec.looped
		sound.SoundGroup = soundGroups[spec.group]
		local anchor: Instance? = nil -- point d'émission créé pour une position du monde
		if spec.target ~= nil then
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = spec.rollOffMin
			sound.RollOffMaxDistance = spec.rollOffMax
			if typeof(spec.target) == "Vector3" then
				local attachment = Instance.new("Attachment")
				attachment.WorldPosition = spec.target
				attachment.Parent = Workspace.Terrain
				anchor = attachment
				sound.Parent = attachment
			else
				sound.Parent = spec.target
			end
		else
			sound.Parent = SoundService
		end
		return {
			play = function()
				sound:Play()
			end,
			stop = function()
				sound:Stop()
			end,
			destroy = function()
				sound:Destroy()
				if anchor ~= nil then
					anchor:Destroy()
				end
			end,
			onEnded = function(fn: () -> ()): () -> ()
				local connection = sound.Ended:Connect(fn)
				return function()
					connection:Disconnect()
				end
			end,
		}
	end,
})

local Runtime = {}

function Runtime.play(soundId: string, target: any?, options: AudioPlayer.Options?): AudioPlayer.Handle
	return player:play(soundId, target, options)
end

function Runtime.stop(soundId: string?, group: string?)
	player:stop(soundId, group)
end

function Runtime.stopAll()
	player:stop(nil, nil)
end

function Runtime.setGroupVolume(group: string, volume: number): number
	return player:setGroupVolume(group, volume)
end

function Runtime.getGroupVolume(group: string): number
	return player:getGroupVolume(group)
end

return Runtime
