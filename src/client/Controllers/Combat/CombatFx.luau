--!strict
-- CombatFx (client) : rendu des effets du combat commun (FON-CBT-003 à 005, ENF-ACC-002/004).
-- Effets par identifiant du manifeste (Config.Combat.Fx -> Shared.Assets) ; contenu absent = placeholder PH-V
-- (sphère Neon de couleur et taille de Config) et son ignoré (PH-S0). Hit-stop : animations en pause.
-- Aucun résultat de combat n'est décidé ici : on ne fait qu'afficher ce que le serveur a diffusé.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets")) :: any
local Config = require(Shared:WaitForChild("Config")) :: any
local UIConfig = require(Shared:WaitForChild("Config"):WaitForChild("UI")) :: any

local Client = script.Parent.Parent.Parent
local Runtime = require(Client:WaitForChild("Animation"):WaitForChild("Runtime")) :: any
local Preferences = require(Client:WaitForChild("Input"):WaitForChild("Preferences")) :: any

local Combat = Config.Combat
local Fx = Combat.Fx
local T = Combat.Tech

local CombatFx = {}

local function content(id: string?): string
	if id == nil or not Assets.has(id) then
		return ""
	end
	return Assets.get(id)
end

local function humanoidOf(model: any): Humanoid?
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	return model:FindFirstChildOfClass("Humanoid")
end

local function rootPosition(model: any): Vector3?
	if typeof(model) ~= "Instance" then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Sphère PH-V (alpha-assets.md §0) + son du manifeste s'il est publié.
function CombatFx.spawn(kind: string, position: Vector3, fighterId: string?)
	local lifetime = T.PlaceholderFxLifetime
	if kind == "Parry" and Preferences.get("flashReduction") == true then
		lifetime = T.ParryFlashReducedLifetime -- ENF-ACC-002
	end
	local part = Instance.new("Part")
	part.Name = "UB_Fx_" .. kind
	part.Shape = Enum.PartType.Ball
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Transparency = T.Half
	local color = Fx.PlaceholderColors[kind]
	if color then
		part.BrickColor = BrickColor.new(color)
	else
		part.Transparency = 1
	end
	local size = Fx.PlaceholderScale[kind] or T.PlaceholderFxSize
	part.Size = Vector3.one * size
	part.Position = position
	part.Parent = workspace

	local entry = Fx[kind]
	local sfx = entry and entry.Sfx
	if sfx and fighterId and string.find(sfx, "%s", 1, true) then
		sfx = string.format(sfx, fighterId)
	end
	local soundId = content(sfx)
	if soundId ~= "" then
		local sound = Instance.new("Sound")
		sound.SoundId = soundId
		local group = SoundService:FindFirstChild(UIConfig.Settings.SoundGroups.volumeSfx)
		if group and group:IsA("SoundGroup") then
			sound.SoundGroup = group
		end
		sound.Parent = part
		sound:Play()
		lifetime = math.max(lifetime, sound.TimeLength)
	end
	Debris:AddItem(part, lifetime)
end

-- CombatFx (non fiable) : { kind, source?, target?, position?, fxId?, fighterId? }.
function CombatFx.onFx(payload: any)
	if type(payload) ~= "table" or type(payload.kind) ~= "string" then
		return
	end
	local position = payload.position
	if typeof(position) ~= "Vector3" then
		position = rootPosition(payload.target) or rootPosition(payload.source)
	end
	if position then
		CombatFx.spawn(payload.kind, position, payload.fighterId)
	end
end

-- Hit-stop (§3.5 règle 7) : attaquant et cible figés pendant `duration`.
function CombatFx.hitStop(models: { any }, duration: number)
	if not (duration > 0) then
		return
	end
	for _, model in models do
		local humanoid = humanoidOf(model)
		if humanoid then
			Runtime.setPaused(humanoid, true)
			task.delay(duration, function()
				Runtime.setPaused(humanoid, false)
			end)
		end
	end
end

-- Réaction animée de la cible (animations communes RG-CHR-04).
function CombatFx.react(target: any, kind: string, fromFront: boolean?)
	local humanoid = humanoidOf(target)
	if humanoid == nil then
		return
	end
	local anim = Fx.Anim
	if kind == "GuardBreak" then
		Runtime.play(humanoid, anim.GuardBreak, { duration = Combat.Guard.BreakStun })
	elseif kind == "Hit" or kind == "HitHeavy" then
		local id = if fromFront == false then anim.HitBack else anim.HitFront
		Runtime.play(humanoid, id, { duration = Combat.M1.HitStun })
	end
end

function CombatFx.playState(model: any, state: string, fighterId: string)
	local humanoid = humanoidOf(model)
	if humanoid == nil then
		return
	end
	local guardAnim = string.format(Fx.Anim.Guard, fighterId)
	if state == "Blocking" then
		Runtime.play(humanoid, guardAnim, { looped = true })
	else
		Runtime.stop(humanoid, guardAnim)
	end
	if state == "GettingUp" then
		Runtime.play(humanoid, Fx.Anim.WakeUp, { duration = Combat.Reactions.WakeUpDuration })
	end
end

return CombatFx
