--!strict
-- Point d'entrée serveur : crée les Remotes (Net), puis charge les services.
-- Un service = un ModuleScript dont le nom finit par « Service », n'importe où sous Services/
-- (ex. Services/Combat/CombatService.luau). Il expose Init() (sans attente) et/ou Start().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Lifecycle = require(Shared:WaitForChild("Lifecycle")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any

NetServer.init()

local entries = {}
for _, descendant in script.Parent:WaitForChild("Services"):GetDescendants() do
	if descendant:IsA("ModuleScript") and string.match(descendant.Name, "Service$") then
		table.insert(entries, { name = descendant.Name, module = require(descendant) :: any })
	end
end

local report = Lifecycle.run(entries, function(fn)
	task.spawn(fn)
end, warn)
print(string.format("[UB] serveur : %d service(s) démarré(s), %d échec(s)", #report.started, #report.failed))
