--!strict
-- Net/Client : accès client aux Remotes déclarés dans Net/Remotes.
-- Le client envoie des intentions (ToServer) et écoute les événements (ToClient). Il ne décide d'aucun résultat.
-- Limiteur miroir (Net/ClientThrottle) : fire() renvoie false sans rien envoyer si l'envoi dépasserait
-- les limites serveur ; le contrôleur annule alors son retour local (comme pour un IntentResult).
-- Usage :
--   if not NetClient.fire("CombatM1", { step = 1, aim = dir, seq = n }) then annulerAnimation() end
--   NetClient.on("IntentResult", function(payload) ... end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientThrottle = require("./ClientThrottle")
local NetConfig = require("../Config/Net")
local Remotes = require("./Remotes")

local FOLDER_NAME = "UB_Remotes"

local NetClient = {}

local instances: { [string]: Instance } = {}
local throttle = ClientThrottle.new(Remotes.list, NetConfig)

local function getRemote(remoteName: string): any
	local cached = instances[remoteName]
	if cached then
		return cached
	end
	local folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, NetConfig.ClientRemoteWait)
	assert(folder ~= nil, "NetClient : dossier des Remotes introuvable")
	local remote = (folder :: Instance):WaitForChild(remoteName, NetConfig.ClientRemoteWait)
	assert(remote ~= nil, "NetClient : Remote introuvable : " .. remoteName)
	instances[remoteName] = remote :: Instance
	return remote
end

function NetClient.fire(remoteName: string, payload: any): boolean
	local def = Remotes.byName[remoteName]
	assert(def ~= nil and def.direction == "ToServer", "NetClient.fire : Remote ToServer inconnu : " .. remoteName)
	if not throttle:allow(remoteName, os.clock()) then
		return false
	end
	getRemote(remoteName):FireServer(payload)
	return true
end

function NetClient.on(remoteName: string, callback: (payload: any) -> ()): RBXScriptConnection
	local def = Remotes.byName[remoteName]
	assert(def ~= nil and def.direction == "ToClient", "NetClient.on : Remote ToClient inconnu : " .. remoteName)
	return getRemote(remoteName).OnClientEvent:Connect(callback)
end

return NetClient
