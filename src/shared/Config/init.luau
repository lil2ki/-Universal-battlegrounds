--!strict
-- Config : point d'entrée unique des valeurs [EQ] (RG-GEN-03, ENF-MNT-004).
-- Usage : local Config = require(ReplicatedStorage.Shared.Config) ; Config.Combat.M1.Damage[1]
-- Toutes les tables sont gelées : aucune écriture à l'exécution.
-- Les modules purs (testés sous Lune) peuvent requérir un sous-module directement : require("../Config/Net").

local function deepFreeze<T>(value: T): T
	if type(value) == "table" and not table.isfrozen(value) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

local Config = {
	Audio = require(script.Audio),
	Combat = require(script.Combat),
	Dash = require(script.Dash),
	Effects = require(script.Effects),
	Fighters = require(script.Fighters),
	Pvp = require(script.Pvp),
	Mvp = require(script.Mvp),
	Net = require(script.Net),
	Profile = require(script.Profile),
	Security = require(script.Security),
	UI = require(script.UI),
}

return deepFreeze(Config)
