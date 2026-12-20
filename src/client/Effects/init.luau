--!strict
-- Effects (client) : API unique des VFX cosmétiques de l'Alpha (T-015, AG-06).
--   Effects.play(effectId, target, options?) -> handle?    joue un effet ; nil si ignoré (plafond, décoratif en qualité Low)
--   Effects.playKind(kind, target, options?) -> handle?    idem depuis un évènement CombatFx (Hit, Parry, Release, HeavyCharge...)
--   Effects.stop(handle)                                  arrête et nettoie un effet (idempotent)
--   Effects.stopAll()                                     nettoie tout (fin de match)
--   Effects.has(effectId) -> boolean ; Effects.ids() -> { string } ; Effects.liveCount() -> number
-- target : CFrame | Vector3 | BasePart | Attachment. Une pièce ou un attachement est suivi si l'effet est « Follow ».
-- options : { duration: number? (durée serveur), fighterId: string? (remplace %s dans l'identifiant) }.
-- Cosmétique pur : aucun effet ne donne d'avantage de jeu, ne bloque un rayon ni ne cache l'adversaire (Config.Effects.Safety).
-- Un identifiant inconnu joue le repli PH-V. Réglages lus dans Preferences : flashReduction, cameraShake, vfxQuality.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets")) :: any
local Cfg = require(Shared:WaitForChild("Config"):WaitForChild("Effects")) :: any

local Client = script.Parent
local Preferences = require(Client:WaitForChild("Input"):WaitForChild("Preferences")) :: any

local Builders = require(script:WaitForChild("Builders")) :: any
local Catalog = require(script:WaitForChild("Catalog")) :: any
local Params = require(script:WaitForChild("Params")) :: any
local Registry = require(script:WaitForChild("Registry")) :: any
local Shake = require(script:WaitForChild("Shake")) :: any

local Effects = {}

local registry = Registry.new(Cfg.Budget, function(delay: number, fn: () -> ())
	task.delay(delay, fn)
end)

local function settings(): any
	local access = Cfg.Accessibility
	return {
		flashReduction = Preferences.get(access.FlashPreference) == true,
		cameraShake = Preferences.get(access.ShakePreference),
		vfxQuality = Preferences.get(access.QualityPreference),
	}
end

local function effectsFolder(): Instance
	local existing = workspace:FindFirstChild(Cfg.Build.Folder)
	if existing then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = Cfg.Build.Folder
	folder.Parent = workspace
	return folder
end

local function locate(target: any): (CFrame?, BasePart?)
	if typeof(target) == "CFrame" then
		return target, nil
	elseif typeof(target) == "Vector3" then
		return CFrame.new(target), nil
	elseif typeof(target) == "Instance" then
		if target:IsA("Attachment") then
			local parent = target.Parent
			return target.WorldCFrame, if parent and parent:IsA("BasePart") then parent else nil
		elseif target:IsA("BasePart") then
			return target.CFrame, target
		end
	end
	return nil, nil
end

function Effects.has(effectId: string): boolean
	return not Catalog.resolve(Cfg, effectId, nil).fallback
end

function Effects.ids(): { string }
	return Catalog.ids(Cfg)
end

function Effects.liveCount(): number
	return registry:count()
end

function Effects.play(effectId: string, target: any, options: any?): any?
	local origin, anchor = locate(target)
	if origin == nil then
		return nil
	end
	local fighterId = if options then options.fighterId else nil
	local resolved = Catalog.resolve(Cfg, effectId, fighterId)
	local current = settings()
	local params = Params.resolve(Cfg, resolved.id, resolved.def, options, current)
	if params == nil then
		return nil
	end
	local container, extras = Builders.build(Cfg, Assets, effectsFolder(), origin, anchor, params)
	local handle = {
		id = resolved.id,
		prio = params.prio,
		cost = params.cost,
		alive = false,
		fallback = resolved.fallback,
		destroy = function()
			for _, instance in extras do
				instance:Destroy()
			end
			container:Destroy()
		end,
	}
	if not registry:admit(handle, params.duration) then
		container:Destroy()
		return nil
	end
	Debris:AddItem(container, params.duration + Cfg.Budget.CleanupGrace)
	if params.shake then
		Shake.play(params.shake.duration, params.shake.amplitude)
	end
	return handle
end

function Effects.playKind(kind: string, target: any, options: any?): any?
	local fighterId = if options then options.fighterId else nil
	local id = Catalog.forKind(Cfg, kind, fighterId)
	if id == nil then
		return nil
	end
	return Effects.play(id, target, options)
end

function Effects.stop(handle: any?)
	if handle then
		registry:remove(handle)
	end
end

function Effects.stopAll()
	registry:clear()
end

return Effects
