--!strict
-- T-008 critères 3 et 5 : aucun appel DataStore hors de ProfileService ; le client ne peut pas écrire le profil
-- (aucun Remote d'écriture brute ; SettingsUpdate n'accepte qu'une clé connue et une valeur scalaire bornée).
local fs = require("@lune/fs")

local NetConfig = require("../src/shared/Config/Net")
local Remotes = require("../src/shared/Net/Remotes")
local Schema = require("../src/shared/Net/Schema")
local Settings = require("../src/shared/Profile/Settings")

local PROFILE_SERVICE_DIR = "src/server/Services/Profile/"
-- API DataStore Roblox : service, magasins et méthodes d'accès.
local DATASTORE_PATTERNS = {
	"DataStoreService",
	"GetDataStore",
	"GetOrderedDataStore",
	"GetGlobalDataStore",
	"UpdateAsync",
	"SetAsync",
	"GetAsync",
	"IncrementAsync",
	"RemoveAsync",
}
-- Remotes client -> serveur qui modifient le profil par intention validée côté serveur.
local PROFILE_INTENTS = { SettingsUpdate = true, FighterSelect = true }
-- Remotes client -> serveur en lecture seule (aucun champ de payload).
local READ_ONLY_REQUESTS = { ProfileRequest = true }

local function listLuau(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			listLuau(path, out)
		elseif string.match(name, "%.luau?$") then
			table.insert(out, path)
		end
	end
end

local function stripComments(source: string): string
	local noBlocks = string.gsub(source, "%-%-%[(=*)%[.-%]%1%]", "")
	return (string.gsub(noBlocks, "%-%-[^\n]*", ""))
end

return function(t)
	t.test("critère 3 : aucun appel DataStore hors de Services/Profile (code, hors commentaires)", function()
		local files = {}
		listLuau("src", files)
		t.ok(#files > 0, "sources trouvées")
		local offenders = {}
		local inService = 0
		for _, path in files do
			local code = stripComments(fs.readFile(path))
			local isProfileService = string.sub(path, 1, #PROFILE_SERVICE_DIR) == PROFILE_SERVICE_DIR
			for _, pattern in DATASTORE_PATTERNS do
				if string.find(code, pattern, 1, true) then
					if isProfileService then
						inService += 1
					else
						table.insert(offenders, path .. " : " .. pattern)
					end
				end
			end
		end
		t.eq(#offenders, 0, "appels DataStore hors ProfileService : " .. table.concat(offenders, ", "))
		t.ok(inService > 0, "ProfileService utilise bien DataStoreService")
	end)

	t.test("critère 5 : aucun Remote client -> serveur d'écriture brute du profil", function()
		for _, def in Remotes.list do
			if def.direction == "ToServer" and not READ_ONLY_REQUESTS[def.name] then
				local lower = string.lower(def.name)
				for _, word in { "profile", "save", "data", "shard", "currency", "stat", "inventory", "purchase" } do
					t.ok(string.find(lower, word, 1, true) == nil, "Remote suspect : " .. def.name)
				end
			end
		end
		local profileSync = Remotes.byName.ProfileSync
		t.eq(profileSync.direction, "ToClient", "ProfileSync en lecture seule pour le client")
		for name in PROFILE_INTENTS do
			t.eq(Remotes.byName[name].direction, "ToServer", name)
		end
	end)

	t.test(
		"critère 5 : SettingsUpdate = { key, value } ; clés alignées sur Profile/Settings ; valeur scalaire",
		function()
			local spec = Remotes.byName.SettingsUpdate.schema :: any
			t.eq(spec.kind, "struct")
			local fieldCount = 0
			for _ in spec.fields do
				fieldCount += 1
			end
			t.eq(fieldCount, 2, "seulement key et value")
			local keySpec = spec.fields.key
			t.eq(keySpec.kind, "enum")
			for _, key in keySpec.values do
				t.ok(Settings.Rules[key] ~= nil, "clé du Remote sans règle serveur : " .. key)
			end
			for key in Settings.Rules do
				t.ok(table.find(keySpec.values, key) ~= nil, "règle serveur absente du Remote : " .. key)
			end
			local valueSpec = spec.fields.value
			t.eq(valueSpec.kind, "union")
			for _, option in valueSpec.options do
				t.ok(
					option.kind == "number" or option.kind == "boolean" or option.kind == "string",
					"valeur non scalaire : " .. tostring(option.kind)
				)
			end
		end
	)

	t.test("AN-01 : ProfileRequest = demande en lecture seule, payload vide, débit très bas", function()
		for name in READ_ONLY_REQUESTS do
			local def = Remotes.byName[name]
			t.ok(def ~= nil, name)
			t.eq(def.direction, "ToServer")
			local spec = def.schema :: any
			t.eq(spec.kind, "struct")
			t.eq(next(spec.fields), nil, "aucun champ")
			t.eq((Schema.validate(spec, {})), true, "payload vide accepté")
			t.eq((Schema.validate(spec, { profile = {} })), false, "aucune donnée acceptée")
			local limit = NetConfig.RateLimits[name]
			t.ok(limit ~= nil and limit.RefillPerSecond <= 1, "débit soutenu ≤ 1/s")
		end
	end)

	t.test("le client ne référence ni ProfileService ni Sessions (aucune écriture côté client)", function()
		local files = {}
		listLuau("src/client", files)
		for _, path in files do
			local code = stripComments(fs.readFile(path))
			t.ok(string.find(code, "ProfileService", 1, true) == nil, path)
			t.ok(string.find(code, "Sessions", 1, true) == nil, path)
		end
	end)
end
