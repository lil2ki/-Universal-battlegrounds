--!strict
-- Match/Registry : matchs simultanés d'une instance et routage des signaux de combat (FON-PVP-004, critère 3 T-011).
-- Un joueur appartient au plus à un match ; KO et dégâts ne sont transmis qu'au match commun des deux joueurs.
-- Module pur : les matchs sont des MatchFlow (ou tout objet exposant la même interface).

export type Registry = {
	add: (self: Registry, flow: any) -> (),
	remove: (self: Registry, matchId: string) -> (),
	detach: (self: Registry, userId: number) -> (),
	get: (self: Registry, matchId: string) -> any,
	matchOf: (self: Registry, userId: number) -> any,
	count: (self: Registry) -> number,
	routeKO: (self: Registry, victimId: number, killerId: number?, now: number) -> boolean,
	routeDamage: (self: Registry, attackerId: number, targetId: number, amount: number, prevented: number?) -> boolean,
	routeLeave: (self: Registry, userId: number) -> boolean,
	stepAll: (self: Registry, now: number, probe: any) -> { { flow: any, commands: { any }, error: string? } },
	_byMatch: { [string]: any },
	_order: { string },
	_byUser: { [number]: string },
}

local Registry = {}
Registry.__index = Registry

function Registry.new(): Registry
	return setmetatable({ _byMatch = {}, _order = {}, _byUser = {} }, Registry) :: any
end

function Registry.add(self: Registry, flow: any)
	assert(self._byMatch[flow.matchId] == nil, "Registry : matchId en double " .. tostring(flow.matchId))
	for _, userId in flow:userIds() do
		assert(self._byUser[userId] == nil, "Registry : joueur déjà en match " .. tostring(userId))
	end
	self._byMatch[flow.matchId] = flow
	table.insert(self._order, flow.matchId)
	for _, userId in flow:userIds() do
		self._byUser[userId] = flow.matchId
	end
end

function Registry.remove(self: Registry, matchId: string)
	local flow = self._byMatch[matchId]
	if flow == nil then
		return
	end
	self._byMatch[matchId] = nil
	local index = table.find(self._order, matchId)
	if index then
		table.remove(self._order, index)
	end
	for userId, id in self._byUser do
		if id == matchId then
			self._byUser[userId] = nil
		end
	end
end

-- Détache un joueur de son match (retour au hub anticipé) sans supprimer le match.
function Registry.detach(self: Registry, userId: number)
	self._byUser[userId] = nil
end

function Registry.get(self: Registry, matchId: string): any
	return self._byMatch[matchId]
end

function Registry.matchOf(self: Registry, userId: number): any
	local id = self._byUser[userId]
	return if id then self._byMatch[id] else nil
end

function Registry.count(self: Registry): number
	return #self._order
end

function Registry.routeKO(self: Registry, victimId: number, killerId: number?, now: number): boolean
	local flow = self:matchOf(victimId)
	if flow == nil then
		return false
	end
	-- Un tueur hors de ce match n'est pas crédité (aucune fuite entre matchs).
	local sameMatch = killerId ~= nil and self._byUser[killerId] == flow.matchId
	flow:onKO(victimId, if sameMatch then killerId else nil, now)
	return true
end

function Registry.routeDamage(
	self: Registry,
	attackerId: number,
	targetId: number,
	amount: number,
	prevented: number?
): boolean
	local id = self._byUser[attackerId]
	if id == nil or self._byUser[targetId] ~= id then
		return false
	end
	self._byMatch[id]:onDamage(attackerId, targetId, amount, prevented)
	return true
end

function Registry.routeLeave(self: Registry, userId: number): boolean
	local flow = self:matchOf(userId)
	if flow == nil then
		return false
	end
	flow:onLeave(userId)
	return true
end

-- Fait avancer tous les matchs ; les matchs terminés (phase Done) sont retirés après leur dernier pas.
-- `probe` : sonde commune, ou fonction (flow) -> sonde propre au match (PV, cinématique de ses joueurs).
-- S-01 (revue AG-10 de T-011) : chaque pas est isolé ; l'erreur d'un match est renvoyée dans `error` (commandes
-- vides pour ce pas) sans arrêter les autres. Le chien de garde de MatchFlow (MatchMaxDuration) borne un match bloqué.
function Registry.stepAll(self: Registry, now: number, probe: any): { { flow: any, commands: { any }, error: string? } }
	local results = {}
	for _, matchId in table.clone(self._order) do
		local flow = self._byMatch[matchId]
		local ok, commands = pcall(function()
			return flow:step(now, if type(probe) == "function" then probe(flow) else probe)
		end)
		if ok then
			table.insert(results, { flow = flow, commands = commands })
		else
			table.insert(results, { flow = flow, commands = {}, error = tostring(commands) })
		end
		if flow.phase == "Done" then
			self:remove(matchId)
		end
	end
	return results
end

return Registry
