--!strict
-- Effects/Registry : effets vivants, plafonds de performance et nettoyage garanti (module pur ; planificateur injecté).
-- Chaque effet admis est détruit à la fin de sa durée (scheduler) ; destroy doit être idempotent.
-- Un P2 est refusé au-delà des plafonds ; un P1 évince les P2 les plus anciens, puis les plus anciens tout court
-- si le plafond absolu est atteint : un effet de télégraphie n'est jamais refusé.

export type Handle = {
	id: string,
	prio: number,
	cost: number,
	alive: boolean,
	destroy: (self: Handle) -> (),
	[any]: any,
}

local Registry = {}
Registry.__index = Registry

function Registry.new(budget: any, scheduler: (delay: number, fn: () -> ()) -> ())
	return setmetatable({ budget = budget, scheduler = scheduler, live = {} :: { Handle }, totalCost = 0 }, Registry)
end

function Registry.count(self: any): number
	return #self.live
end

function Registry.cost(self: any): number
	return self.totalCost
end

function Registry.remove(self: any, handle: Handle)
	local index = table.find(self.live, handle)
	if index then
		table.remove(self.live, index)
		self.totalCost -= handle.cost
	end
	if handle.alive then
		handle.alive = false
		handle:destroy()
	end
end

local function evictOldest(self: any, onlyPrio: number?): boolean
	for _, handle in self.live do
		if onlyPrio == nil or handle.prio == onlyPrio then
			self:remove(handle)
			return true
		end
	end
	return false
end

function Registry.admit(self: any, handle: Handle, lifetime: number): boolean
	local budget = self.budget
	local function over(): boolean
		return #self.live >= budget.MaxLiveEffects or self.totalCost + handle.cost > budget.MaxLiveParticleCost
	end
	if over() then
		if handle.prio ~= budget.Priority.Critical then
			return false
		end
		local evicting = true
		while evicting and over() do
			evicting = evictOldest(self, budget.Priority.Normal)
		end
		evicting = true
		while evicting and #self.live >= budget.HardMaxLiveEffects do
			evicting = evictOldest(self, nil)
		end
	end
	handle.alive = true
	table.insert(self.live, handle)
	self.totalCost += handle.cost
	self.scheduler(lifetime, function()
		self:remove(handle)
	end)
	return true
end

function Registry.clear(self: any)
	while #self.live > 0 do
		self:remove(self.live[1])
	end
end

return Registry
