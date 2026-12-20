--!strict
-- Profile/MemoryStore : stockage en mémoire avec la sémantique d'UpdateAsync (lecture-modification atomique,
-- `nil` retourné par la transformation = aucune écriture). Utilisé en Studio sans accès aux API
-- (profil non persistant, avertissement dans les logs) et comme faux DataStore dans les tests Lune.

local Tables = require("./Tables")

export type MemoryStore = {
	records: { [string]: any },
	reads: number,
	writes: number,
	update: (self: MemoryStore, key: string, userId: number, transform: (current: any) -> any) -> (),
}

local MemoryStore = {}
MemoryStore.__index = MemoryStore

function MemoryStore.new(): MemoryStore
	local self = setmetatable({ records = {}, reads = 0, writes = 0 }, MemoryStore)
	return (self :: any) :: MemoryStore
end

function MemoryStore.update(self: MemoryStore, key: string, _userId: number, transform: (current: any) -> any)
	self.reads += 1
	-- Copie : la transformation ne doit jamais modifier la valeur stockée par effet de bord.
	local nextValue = transform(Tables.deepCopy(self.records[key]))
	if nextValue ~= nil then
		self.records[key] = Tables.deepCopy(nextValue)
		self.writes += 1
	end
end

return MemoryStore
