--!strict
-- Input/Preferences : valeurs des paramètres côté client (FON-NAV-006, D-13), lues par l'UI et par T-009.
-- Module pur (testé sous Lune). Les défauts viennent de Config.UI.Settings.Defaults (posés par l'UI au démarrage).
-- API stable : Preferences.get("dashKey") -> "E" | "Q" ; Preferences.onChanged("dashKey", fn) -> unbind ;
-- Preferences.set(field, value) (UI seulement) ; Preferences.isSet(field) (choix du joueur reçu ou fait).
-- Le serveur reste la référence (profil) : ces valeurs ne servent qu'à l'affichage et aux entrées locales.

local Preferences = {}

local defaults: { [string]: any } = {}
local values: { [string]: any } = {}
local listeners: { [string]: { (value: any) -> () } } = {}
local anyListeners: { (field: string, value: any) -> () } = {}

function Preferences.setDefaults(newDefaults: { [string]: any })
	for field, value in newDefaults do
		defaults[field] = value
	end
end

function Preferences.get(field: string): any
	local value = values[field]
	if value == nil then
		return defaults[field]
	end
	return value
end

function Preferences.isSet(field: string): boolean
	return values[field] ~= nil
end

-- Retourne true si la valeur a changé (les abonnés sont alors prévenus).
function Preferences.set(field: string, value: any): boolean
	local before = Preferences.get(field)
	values[field] = value
	local after = Preferences.get(field)
	if before == after then
		return false
	end
	for _, listener in table.clone(listeners[field] or {}) do
		listener(after)
	end
	for _, listener in table.clone(anyListeners) do
		listener(field, after)
	end
	return true
end

function Preferences.onChanged(field: string, listener: (value: any) -> ()): () -> ()
	local list = listeners[field]
	if list == nil then
		list = {}
		listeners[field] = list
	end
	table.insert(list, listener)
	return function()
		local index = table.find(list, listener)
		if index then
			table.remove(list, index)
		end
	end
end

function Preferences.onAnyChanged(listener: (field: string, value: any) -> ()): () -> ()
	table.insert(anyListeners, listener)
	return function()
		local index = table.find(anyListeners, listener)
		if index then
			table.remove(anyListeners, index)
		end
	end
end

function Preferences.snapshot(): { [string]: any }
	local copy = table.clone(defaults)
	for field, value in values do
		copy[field] = value
	end
	return copy
end

-- Tests uniquement.
function Preferences._reset()
	table.clear(defaults)
	table.clear(values)
	table.clear(listeners)
	table.clear(anyListeners)
end

return Preferences
