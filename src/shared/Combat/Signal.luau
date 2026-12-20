--!strict
-- Combat/Signal : signal minimal (Connect / Fire / Disconnect), pur, utilisable sous Lune et en jeu.
-- Les abonnés sont appelés dans l'ordre d'abonnement, chacun protégé par pcall : une erreur d'un abonné
-- n'empêche pas les autres ni l'émetteur (journalisée par la fonction `log`).

export type Connection = { Connected: boolean, Disconnect: (self: Connection) -> () }
export type Signal = {
	Connect: (self: Signal, handler: (...any) -> ()) -> Connection,
	Fire: (self: Signal, ...any) -> (),
	DisconnectAll: (self: Signal) -> (),
}

local Signal = {}

function Signal.new(name: string, log: ((message: string) -> ())?): Signal
	local handlers: { (...any) -> () } = {}
	local logger = log or print
	local signal = {} :: any

	function signal.Connect(_: any, handler: (...any) -> ()): Connection
		table.insert(handlers, handler)
		local connection = { Connected = true } :: any
		function connection:Disconnect()
			if not connection.Connected then
				return
			end
			connection.Connected = false
			local index = table.find(handlers, handler)
			if index then
				table.remove(handlers, index)
			end
		end
		return connection
	end

	function signal.Fire(_: any, ...: any)
		for _, handler in table.clone(handlers) do
			local ok, err = pcall(handler, ...)
			if not ok then
				logger(string.format("[Signal %s] %s", name, tostring(err)))
			end
		end
	end

	function signal.DisconnectAll(_: any)
		table.clear(handlers)
	end

	return signal
end

return Signal
