--!strict
-- UI/Observe : abonnement aux attributs répliqués (alpha-ux.md §1.9, V-6 : jamais de lecture en boucle).
-- Observe.player(name, fn) : attribut du Player. Observe.fighter(name, fn) : attribut du personnage, avec repli
-- sur le Player (architecture-v1.md §5 place UB_State, UB_Guard, UB_Awakening sur le Player ; alpha-ux.md §1.9
-- sur le personnage : les deux sont suivis, le personnage d'abord). Le rappel reçoit la valeur courante tout de
-- suite, puis à chaque changement et à chaque nouveau personnage. Retourne la fonction de désabonnement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("UI")) :: any

local Observe = {}

local player = Players.LocalPlayer

function Observe.player(name: string, callback: (value: any) -> ()): () -> ()
	callback(player:GetAttribute(name))
	local connection = player:GetAttributeChangedSignal(name):Connect(function()
		callback(player:GetAttribute(name))
	end)
	return function()
		connection:Disconnect()
	end
end

function Observe.fighter(name: string, callback: (value: any) -> ()): () -> ()
	local characterConnection: RBXScriptConnection? = nil
	local character: Model? = nil

	local function current(): any
		if character then
			local value = character:GetAttribute(name)
			if value ~= nil then
				return value
			end
		end
		return player:GetAttribute(name)
	end

	local function fire()
		callback(current())
	end

	local function attach(newCharacter: Model?)
		if characterConnection then
			characterConnection:Disconnect()
			characterConnection = nil
		end
		character = newCharacter
		if newCharacter then
			characterConnection = newCharacter:GetAttributeChangedSignal(name):Connect(fire)
		end
		fire()
	end

	local playerConnection = player:GetAttributeChangedSignal(name):Connect(fire)
	local addedConnection = player.CharacterAdded:Connect(attach)
	attach(player.Character)
	return function()
		playerConnection:Disconnect()
		addedConnection:Disconnect()
		if characterConnection then
			characterConnection:Disconnect()
		end
	end
end

-- Appelé à chaque nouveau personnage (et pour le personnage courant), avec son Humanoid.
function Observe.character(callback: (character: Model, humanoid: Humanoid) -> ()): () -> ()
	local function attach(character: Model)
		local humanoid = character:WaitForChild("Humanoid", UIConfig.RequestTimeout)
		if humanoid and humanoid:IsA("Humanoid") then
			callback(character, humanoid)
		end
	end
	local connection = player.CharacterAdded:Connect(attach)
	if player.Character then
		task.spawn(attach, player.Character)
	end
	return function()
		connection:Disconnect()
	end
end

-- Identifiant utilisateur d'une référence reçue d'un événement (Player, userId ou Model de personnage).
function Observe.userIdOf(value: any): number?
	if typeof(value) == "Instance" then
		if value:IsA("Player") then
			return value.UserId
		end
		local owner = Players:GetPlayerFromCharacter(value)
		return if owner then owner.UserId else nil
	end
	if type(value) == "number" then
		return value
	end
	return nil
end

function Observe.isLocal(value: any): boolean
	return Observe.userIdOf(value) == player.UserId
end

function Observe.nameOf(userId: number?): string
	if userId == nil then
		return ""
	end
	local other = Players:GetPlayerByUserId(userId)
	return if other then other.DisplayName else tostring(userId)
end

return Observe
