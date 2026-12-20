--!strict
-- ProfileController : vue locale du profil reçue par ProfileSync (lecture seule, gelée) et envoi des
-- paramètres par SettingsUpdate (FON-PRG-001, FON-NAV-006). Le client n'écrit jamais le profil (RG-PRG-01) :
-- il envoie une intention, le serveur valide et renvoie la vue à jour.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any
local View = require(Shared:WaitForChild("Profile"):WaitForChild("View")) :: any

type Listener = (view: any, changedSections: { string }) -> ()

local ProfileController = {}

local current: any = nil
local listeners: { Listener } = {}

-- Vue gelée du profil, ou nil tant que le serveur ne l'a pas envoyée.
function ProfileController.get(): any
	return current
end

-- Abonnement aux changements de la vue. Retourne une fonction de désabonnement.
function ProfileController.onChanged(listener: Listener): () -> ()
	table.insert(listeners, listener)
	return function()
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end
end

-- Demande au serveur de modifier un paramètre (clés : Profile/Settings.Rules). Réponse : ProfileSync ou IntentResult.
function ProfileController.setSetting(key: string, value: any)
	NetClient.fire("SettingsUpdate", { key = key, value = value })
end

function ProfileController.Start()
	-- Abonnement dans Start : NetClient attend la création des Remotes (Init ne doit pas céder).
	NetClient.on("ProfileSync", function(payload: any)
		local nextView, changed = View.apply(current, payload)
		if nextView == current or #changed == 0 then
			return
		end
		current = nextView
		for _, listener in listeners do
			task.spawn(listener, current, changed)
		end
	end)
	-- AN-01 : le ProfileSync complet a pu partir avant cet abonnement ; on redemande la vue
	-- (sans effet si le profil n'est pas encore prêt : le serveur l'enverra au chargement).
	NetClient.fire("ProfileRequest", {})
end

return ProfileController
