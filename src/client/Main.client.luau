--!strict
-- Point d'entrée client : attend la réplication initiale, puis charge les contrôleurs.
-- Un contrôleur = un ModuleScript dont le nom finit par « Controller », n'importe où sous Controllers/.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Lifecycle = require(Shared:WaitForChild("Lifecycle")) :: any

local entries = {}
for _, descendant in script.Parent:WaitForChild("Controllers"):GetDescendants() do
	if descendant:IsA("ModuleScript") and string.match(descendant.Name, "Controller$") then
		table.insert(entries, { name = descendant.Name, module = require(descendant) :: any })
	end
end

local report = Lifecycle.run(entries, function(fn)
	task.spawn(fn)
end, warn)
print(string.format("[UB] client : %d contrôleur(s) démarré(s), %d échec(s)", #report.started, #report.failed))
