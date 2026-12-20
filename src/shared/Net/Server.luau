--!strict
-- Net/Server : création des Remotes et enveloppe serveur (validation de type + débit par joueur).
-- Seul point d'entrée réseau côté serveur : aucun service ne crée ni n'écoute un Remote directement.
-- Usage :
--   NetServer.on("CombatM1", function(player, payload) ... end)  -- payload déjà validé
--   NetServer.fire("IntentResult", player, { remote = "CombatM1", seq = 3, reason = "cooldown" })
--   NetServer.onReject(function(player, remote, reason, detail) ... end) -- branchement anti-triche (ADM)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guard = require("./Guard")
local NetConfig = require("../Config/Net")
local Remotes = require("./Remotes")

export type Handler = (player: Player, payload: any) -> ()
export type RejectHook = (player: Player, remote: string, reason: string, detail: string?) -> ()

local FOLDER_NAME = "UB_Remotes"

local NetServer = {}

local guard: Guard.Guard? = nil
local instances: { [string]: Instance } = {}
local handlers: { [string]: Handler } = {}
local rejectHooks: { RejectHook } = {}

local function onReceive(remoteName: string, player: Player, argCount: number, payload: any)
	local g = guard :: Guard.Guard
	local ok, reason, detail = g:check(player.UserId, remoteName, os.clock(), argCount, payload)
	if not ok then
		for _, hook in rejectHooks do
			task.spawn(hook, player, remoteName, reason :: string, detail)
		end
		return
	end
	local handler = handlers[remoteName]
	if handler == nil then
		return
	end
	local success, err = pcall(handler, player, payload)
	if not success then
		warn(string.format("[Net] handler %s (UserId %d) : %s", remoteName, player.UserId, tostring(err)))
	end
end

-- Crée les Remotes déclarés dans Net/Remotes. Appelé une fois par src/server/Main avant les services.
function NetServer.init()
	if guard ~= nil then
		return
	end
	guard = Guard.new(Remotes.list, NetConfig)

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, def in Remotes.list do
		local remote = Instance.new(def.class)
		remote.Name = def.name
		remote.Parent = folder
		instances[def.name] = remote
		-- Tous les Remotes sont écoutés, y compris ToClient, pour refuser et tracer les envois forgés.
		local name = def.name;
		(remote :: any).OnServerEvent:Connect(function(player: Player, ...)
			onReceive(name, player, select("#", ...), (...))
		end)
	end
	folder.Parent = ReplicatedStorage

	Players.PlayerRemoving:Connect(function(player)
		(guard :: Guard.Guard):forget(player.UserId)
	end)
end

-- Enregistre le traitement d'un Remote ToServer. Un seul propriétaire par Remote.
function NetServer.on(remoteName: string, handler: Handler)
	local def = Remotes.byName[remoteName]
	assert(def ~= nil and def.direction == "ToServer", "NetServer.on : Remote ToServer inconnu : " .. remoteName)
	assert(handlers[remoteName] == nil, "NetServer.on : Remote déjà pris en charge : " .. remoteName)
	handlers[remoteName] = handler
end

function NetServer.onReject(hook: RejectHook): () -> ()
	table.insert(rejectHooks, hook)
	return function()
		local index = table.find(rejectHooks, hook)
		if index then
			table.remove(rejectHooks, index)
		end
	end
end

local function toClientRemote(remoteName: string): any
	local def = Remotes.byName[remoteName]
	assert(def ~= nil and def.direction == "ToClient", "NetServer : Remote ToClient inconnu : " .. remoteName)
	local remote = instances[remoteName]
	assert(remote ~= nil, "NetServer : init() non appelé")
	return remote
end

function NetServer.fire(remoteName: string, player: Player, payload: any)
	toClientRemote(remoteName):FireClient(player, payload)
end

function NetServer.fireList(remoteName: string, players: { Player }, payload: any)
	local remote = toClientRemote(remoteName)
	for _, player in players do
		remote:FireClient(player, payload)
	end
end

function NetServer.fireAll(remoteName: string, payload: any)
	toClientRemote(remoteName):FireAllClients(payload)
end

return NetServer
