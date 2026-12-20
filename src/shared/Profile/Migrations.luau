--!strict
-- Profile/Migrations : migrations successives vN -> vN+1 du profil (RG-PRG-03, FON-PRG-001 A1, TS-DAT-02).
-- Module pur (testé sous Lune). Steps[i] migre de la version i - 1 vers la version i ; il en faut
-- exactement Config.Profile.SchemaVersion (vérifié par tests/ProfileMigrations.spec.luau).
-- Ajouter une version : incrémenter SchemaVersion, ajouter l'étape en fin de liste, ne jamais modifier une étape publiée.

local Template = require("./Template")

export type Step = (data: { [string]: any }, userId: number, now: number) -> { [string]: any }

local Migrations = {}

local function copyIfType(target: { [string]: any }, field: string, value: any, expected: string)
	if type(value) == expected then
		target[field] = value
	end
end

-- v0 : format antérieur au versionnage (prototype), toute donnée sans champ `schema`.
-- Champs plats reconnus : shards, xp, level, equippedFighter, settings. Le reste est ignoré.
local function v0ToV1(old: { [string]: any }, userId: number, now: number): { [string]: any }
	local data = Template.create(userId, now) :: any
	copyIfType(data.progression, "shards", old.shards, "number")
	copyIfType(data.progression, "xp", old.xp, "number")
	copyIfType(data.progression, "level", old.level, "number")
	copyIfType(data.fighters, "equipped", old.equippedFighter, "string")
	if type(old.settings) == "table" then
		data.settings = old.settings
	end
	if type(old.createdAt) == "number" then
		data.createdAt = old.createdAt
	end
	return data
end

Migrations.Steps = table.freeze({
	v0ToV1,
}) :: { Step }

-- Applique les étapes de `fromVersion` à `toVersion`. Lève une erreur si une étape manque (aucune perte silencieuse).
function Migrations.run(
	data: { [string]: any },
	fromVersion: number,
	toVersion: number,
	steps: { Step },
	userId: number,
	now: number
): { [string]: any }
	assert(fromVersion <= toVersion, "Migrations : version plus récente que le serveur")
	local current = data
	for version = fromVersion, toVersion - 1 do
		local step = steps[version + 1]
		assert(step ~= nil, "Migrations : étape manquante v" .. version)
		current = step(current, userId, now)
		assert(type(current) == "table", "Migrations : l'étape v" .. version .. " ne retourne pas de table")
		current.schema = version + 1
	end
	return current
end

return Migrations
