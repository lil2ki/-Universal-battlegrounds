--!strict
-- Match/ArenaPool : réservation des arènes d'une instance (FON-PVP-003, CA-PVP-003-1). Module pur.
-- Réservation atomique : Luau est monothread, reserve() lit et écrit sans rendement ; une arène n'a jamais deux matchs.
-- Ordre d'allocation = ordre de la liste « compatible » (Config.Pvp.Modes.<mode>.CompatibleArenas).

export type ArenaPool = {
	reserve: (self: ArenaPool, compatible: { string }, owner: string) -> string?,
	release: (self: ArenaPool, arenaId: string) -> boolean,
	ownerOf: (self: ArenaPool, arenaId: string) -> string?,
	isFree: (self: ArenaPool, arenaId: string) -> boolean,
	freeCount: (self: ArenaPool, compatible: { string }) -> number,
	_owners: { [string]: string },
	_known: { [string]: boolean },
}

local ArenaPool = {}
ArenaPool.__index = ArenaPool

function ArenaPool.new(arenaIds: { string }): ArenaPool
	local known = {}
	for _, id in arenaIds do
		known[id] = true
	end
	return setmetatable({ _owners = {}, _known = known }, ArenaPool) :: any
end

-- Première arène libre de la liste, réservée pour `owner` (matchId). nil si aucune.
function ArenaPool.reserve(self: ArenaPool, compatible: { string }, owner: string): string?
	for _, id in compatible do
		if self._known[id] and self._owners[id] == nil then
			self._owners[id] = owner
			return id
		end
	end
	return nil
end

function ArenaPool.release(self: ArenaPool, arenaId: string): boolean
	if self._owners[arenaId] == nil then
		return false
	end
	self._owners[arenaId] = nil
	return true
end

function ArenaPool.ownerOf(self: ArenaPool, arenaId: string): string?
	return self._owners[arenaId]
end

function ArenaPool.isFree(self: ArenaPool, arenaId: string): boolean
	return self._known[arenaId] == true and self._owners[arenaId] == nil
end

function ArenaPool.freeCount(self: ArenaPool, compatible: { string }): number
	local count = 0
	for _, id in compatible do
		if self:isFree(id) then
			count += 1
		end
	end
	return count
end

return ArenaPool
