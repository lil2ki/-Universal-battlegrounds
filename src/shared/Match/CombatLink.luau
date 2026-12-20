--!strict
-- Match/CombatLink : adaptation au contrat de combat publié par T-009 (Services/Combat/CombatApi). Module pur.
-- Contrat attendu : signaux KO(victim, killer) et DamageDealt(attacker, target, amount[, info]) ;
-- fonctions setCombatEnabled(player, bool) et resetCombatant(player).
-- Un signal peut être un objet :Connect(fn) (Signal Luau ou RBXScriptSignal), une BindableEvent (.Event)
-- ou une fonction d'abonnement fn(callback). `resolve` convertit l'argument reçu (Player, Model...) en UserId.

export type Handlers = {
	onKO: (victimId: number, killerId: number?) -> (),
	onDamage: (attackerId: number, targetId: number, amount: number, prevented: number?) -> (),
}
export type Link = {
	available: boolean,
	setCombatEnabled: (player: any, enabled: boolean) -> boolean,
	resetCombatant: (player: any) -> boolean,
	disconnect: () -> (),
}

local CombatLink = {}

local function connect(signal: any, callback: (...any) -> ()): any
	if signal == nil then
		return nil
	end
	if type(signal) == "function" then
		return signal(callback)
	end
	local ok, connectFn = pcall(function()
		return signal.Connect
	end)
	if ok and type(connectFn) == "function" then
		return signal:Connect(callback)
	end
	local okEvent, event = pcall(function()
		return signal.Event
	end)
	if okEvent and event ~= nil then
		return event:Connect(callback)
	end
	return nil
end

local function disconnectAll(connections: { any })
	for _, connection in connections do
		if type(connection) == "function" then
			connection()
		elseif type(connection) == "table" or type(connection) == "userdata" then
			local ok, fn = pcall(function()
				return connection.Disconnect
			end)
			if ok and type(fn) == "function" then
				connection:Disconnect()
			end
		end
	end
end

-- Lecture tolérante du 4e argument de DamageDealt : nombre ou table { prevented = n }.
local function preventedOf(info: any): number?
	if type(info) == "number" then
		return info
	elseif type(info) == "table" and type(info.prevented) == "number" then
		return info.prevented
	end
	return nil
end

-- api : module CombatApi (ou nil si T-009 n'est pas encore intégré : lien inactif, le service utilise son repli).
function CombatLink.connect(api: any, resolve: (any) -> number?, handlers: Handlers): Link
	local connections = {}
	local available = type(api) == "table"
	if available then
		local ko = connect(api.KO, function(victim: any, killer: any)
			local victimId = resolve(victim)
			if victimId ~= nil then
				handlers.onKO(victimId, if killer ~= nil then resolve(killer) else nil)
			end
		end)
		local dealt = connect(api.DamageDealt, function(attacker: any, target: any, amount: any, info: any)
			local attackerId, targetId = resolve(attacker), resolve(target)
			if attackerId ~= nil and targetId ~= nil and type(amount) == "number" then
				handlers.onDamage(attackerId, targetId, amount, preventedOf(info))
			end
		end)
		table.insert(connections, ko)
		table.insert(connections, dealt)
		available = ko ~= nil
	end

	local function call(name: string, ...: any): boolean
		if type(api) ~= "table" or type(api[name]) ~= "function" then
			return false
		end
		api[name](...)
		return true
	end

	return {
		available = available,
		setCombatEnabled = function(player: any, enabled: boolean): boolean
			return call("setCombatEnabled", player, enabled)
		end,
		resetCombatant = function(player: any): boolean
			return call("resetCombatant", player)
		end,
		disconnect = function()
			disconnectAll(connections)
		end,
	}
end

return CombatLink
