--!strict
-- UI/Cooldowns : suivi des recharges pour la barre PC (E-09) et les boutons tactiles (E-10) (alpha-ux.md §3.9.1).
-- Source : attributs UB_CdEnd_<clé> (heure de fin en temps serveur), UB_DashLockEnd, UB_AirDashUsed.
-- V-6 : aucune boucle permanente ; une seule connexion RenderStepped tant qu'au moins une recharge est active.
-- Durées totales lues dans la configuration (Combat.Heavy, Fighters.Kits, Dash), jamais dans l'UI.
-- Cooldowns.watch(slot, fn) : fn(view) à chaque image active et à chaque changement ; slot parmi Config.UI.Hud.Slots.
-- view = { remaining, fraction, ready, text, greyed?, pips?, airUsed? }.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local Layout = require("./Layout")
local Observe = require("./Observe")

local ConfigFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local CombatConfig = require(ConfigFolder:WaitForChild("Combat")) :: any
local FightersConfig = require(ConfigFolder:WaitForChild("Fighters")) :: any
local DashConfig = require(ConfigFolder:WaitForChild("Dash")) :: any

local Cooldowns = {}

local C = Kit.C
local A = C.Attributes
local DASH = "Dash"

local ends: { [string]: number } = {}
local lockEnd: number? = nil
local airUsed = false
local listeners: { [string]: { (view: any) -> () } } = {}
local loop: RBXScriptConnection? = nil
local started = false

local function dashKey(kind: string): string
	return C.DashCooldownPrefix .. kind
end

local function total(slot: string): number?
	if slot == "Heavy" then
		return CombatConfig.Heavy.Cooldown
	end
	if string.sub(slot, 1, #C.DashCooldownPrefix) == C.DashCooldownPrefix and slot ~= DASH then
		local kind = DashConfig[string.sub(slot, #C.DashCooldownPrefix + 1)]
		return if kind then kind.Cooldown else nil
	end
	local fighterId = Kit.player:GetAttribute(A.FighterId)
	local kit = if type(fighterId) == "string" then FightersConfig.Kits[fighterId] else nil
	local ability = if kit and kit.Abilities then kit.Abilities[slot] else nil
	return if ability then ability.Cooldown else nil
end

local function view(slot: string, now: number)
	if slot == DASH then
		local byKind = {}
		for _, kind in C.DashKinds do
			byKind[kind] = ends[dashKey(kind)]
		end
		local summary = Layout.dashSummary(byKind, lockEnd, now, C.DashKinds)
		local soonestTotal = nil
		for _, kind in C.DashKinds do
			local finish = byKind[kind]
			if finish and math.abs((finish - now) - summary.soonest) < C.FlashDuration then
				soonestTotal = total(dashKey(kind))
			end
		end
		local remaining = math.max(summary.soonest, summary.lockRemaining)
		return {
			remaining = remaining,
			fraction = Layout.cooldownFraction(summary.soonest, soonestTotal),
			ready = not summary.greyed,
			greyed = summary.greyed,
			pips = summary.pips,
			airUsed = airUsed,
			text = Layout.cooldownText(summary.soonest, C, Kit.S.formatNumber),
		}
	end
	local finish = ends[slot]
	local remaining = if finish then math.max(finish - now, 0) else 0 -- §3.9.1 : attribut absent => prêt
	return {
		remaining = remaining,
		fraction = Layout.cooldownFraction(remaining, total(slot)),
		ready = remaining <= 0,
		text = Layout.cooldownText(remaining, C, Kit.S.formatNumber),
	}
end

local function anyActive(now: number): boolean
	if lockEnd and lockEnd > now then
		return true
	end
	for _, finish in ends do
		if finish > now then
			return true
		end
	end
	return false
end

local function publish()
	local now = Kit.now()
	for slot, list in listeners do
		local v = view(slot, now)
		for _, listener in list do
			listener(v)
		end
	end
	if not anyActive(now) and loop then
		loop:Disconnect()
		loop = nil
	end
end

local function ensureLoop()
	if loop == nil and anyActive(Kit.now()) then
		loop = RunService.RenderStepped:Connect(publish)
	end
end

local function start()
	if started then
		return
	end
	started = true
	local keys = { "Heavy" }
	for _, slot in FightersConfig.SlotNames do
		table.insert(keys, slot)
	end
	for _, kind in C.DashKinds do
		table.insert(keys, dashKey(kind))
	end
	for _, key in keys do
		Observe.fighter(A.CdPrefix .. key, function(value: any)
			ends[key] = if type(value) == "number" then value else nil
			publish()
			ensureLoop()
		end)
	end
	Observe.fighter(A.DashLock, function(value: any)
		lockEnd = if type(value) == "number" then value else nil
		publish()
		ensureLoop()
	end)
	Observe.fighter(A.AirDashUsed, function(value: any)
		airUsed = value == true
		publish()
	end)
	-- Combattant changé : durées totales différentes.
	Kit.player:GetAttributeChangedSignal(A.FighterId):Connect(publish)
end

function Cooldowns.watch(slot: string, listener: (view: any) -> ()): () -> ()
	start()
	local list = listeners[slot]
	if list == nil then
		list = {}
		listeners[slot] = list
	end
	table.insert(list, listener)
	listener(view(slot, Kit.now()))
	return function()
		local index = table.find(list, listener)
		if index then
			table.remove(list, index)
		end
	end
end

return Cooldowns
