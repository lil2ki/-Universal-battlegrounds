--!strict
-- Profile/Tables : copie profonde, égalité profonde et gel des tables de données du profil.
-- Module pur (testé sous Lune). Les profils ne contiennent que des données (pas de cycles, pas de métatables).

local Tables = {}

function Tables.deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value :: any do
		copy[Tables.deepCopy(key)] = Tables.deepCopy(child)
	end
	return (copy :: any) :: T
end

function Tables.deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in a do
		if not Tables.deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function Tables.deepFreeze<T>(value: T): T
	if type(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			Tables.deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

-- Copie gelée : vue en lecture seule remise aux autres services et au client.
function Tables.readOnlyCopy<T>(value: T): T
	return Tables.deepFreeze(Tables.deepCopy(value))
end

return Tables
