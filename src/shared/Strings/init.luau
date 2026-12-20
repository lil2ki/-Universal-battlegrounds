--!strict
-- Strings : point d'entrée unique des textes (ReplicatedStorage.Shared.Strings ; T-012, RG-GEN-08, D-01).
-- Usage : local Strings = require(Shared.Strings) ; Strings.get("loading.play") ; Strings.format(k, { n = 3 })
-- Langue : Strings.setLanguage("fr") ; abonnement : Strings.onChanged(fn). Table : Strings/Table (générée).

local Core = require(script:WaitForChild("Core")) :: any
local Table = require(script:WaitForChild("Table")) :: any

return Core.new(Table, "en")
