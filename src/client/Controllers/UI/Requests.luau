--!strict
-- UI/Requests : requêtes client -> serveur de l'UI avec confirmation (RG-NAV-04 : le succès n'est affiché
-- qu'après confirmation serveur ; délai Config.UI.RequestTimeout). Remotes du contrat T-005 :
--   SettingsUpdate { key, value } -> confirmé par ProfileSync (section settings) ; refus : IntentResult.
--   FighterSelect { fighterId }   -> confirmé par l'attribut UB_FighterId ; refus : IntentResult (reason).
--   MvpSkip { matchId }           -> sans réponse attendue.
-- Le rappel reçoit (ok: boolean, reason: string?) ; reason = "timeout" au délai.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("./Kit")
local ProfileController = require("../Profile/ProfileController") :: any

local NetClient = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"):WaitForChild("Client")) :: any

type Callback = (ok: boolean, reason: string?) -> ()
type Pending = { callback: Callback, cancel: () -> () }

local Requests = {}

local pending: { [string]: { Pending } } = { SettingsUpdate = {}, FighterSelect = {} }
local started = false

local function resolve(remote: string, ok: boolean, reason: string?)
	local list = pending[remote]
	pending[remote] = {}
	for _, item in list do
		item.cancel()
		task.spawn(item.callback, ok, reason)
	end
end

local function start()
	if started then
		return
	end
	started = true
	NetClient.on("IntentResult", function(payload: any)
		if type(payload) == "table" and pending[payload.remote] ~= nil then
			resolve(payload.remote, false, if type(payload.reason) == "string" then payload.reason else nil)
		end
	end)
	ProfileController.onChanged(function(_view: any, changed: { string })
		if table.find(changed, "settings") then
			resolve("SettingsUpdate", true, nil)
		end
	end)
	Kit.player:GetAttributeChangedSignal("UB_FighterId"):Connect(function()
		resolve("FighterSelect", true, nil)
	end)
end

local function track(remote: string, callback: Callback)
	local item: Pending = { callback = callback, cancel = function() end }
	item.cancel = Kit.timeout(Kit.C.RequestTimeout, function()
		local list = pending[remote]
		local index = table.find(list, item)
		if index then
			table.remove(list, index)
			callback(false, "timeout")
		end
	end)
	table.insert(pending[remote], item)
end

-- Envoie plusieurs paramètres ; un seul rappel quand le serveur a répondu (ou au délai).
function Requests.settings(entries: { { key: string, value: any } }, callback: Callback?)
	start()
	if #entries == 0 then
		return
	end
	for _, entry in entries do
		if not NetClient.fire("SettingsUpdate", { key = entry.key, value = entry.value }) then
			if callback then
				task.spawn(callback, false, "throttled")
			end
			return
		end
	end
	if callback then
		track("SettingsUpdate", callback)
	end
end

function Requests.fighter(fighterId: string, callback: Callback)
	start()
	if not NetClient.fire("FighterSelect", { fighterId = fighterId }) then
		task.spawn(callback, false, "throttled")
		return
	end
	track("FighterSelect", callback)
end

function Requests.skipMvp(matchId: string?)
	if type(matchId) == "string" then
		NetClient.fire("MvpSkip", { matchId = matchId })
	end
end

Requests.start = start

return Requests
