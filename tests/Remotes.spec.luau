--!strict
local Remotes = require("../src/shared/Net/Remotes")
local Schema = require("../src/shared/Net/Schema")
local NetConfig = require("../src/shared/Config/Net")

local function checkSpec(t, spec, where: string)
	t.ok(Schema.isKnownKind(spec.kind), where .. " : type inconnu " .. tostring(spec.kind))
	for _, child in spec.fields or {} do
		checkSpec(t, child, where)
	end
	for _, child in spec.options or {} do
		checkSpec(t, child, where)
	end
	if spec.item then
		checkSpec(t, spec.item, where)
	end
	if spec.inner then
		checkSpec(t, spec.inner, where)
	end
end

return function(t)
	t.test("chaque Remote ToServer a un schéma racine struct et une limite de débit", function()
		for _, def in Remotes.list do
			if def.direction == "ToServer" then
				t.ok(def.schema ~= nil, def.name .. " sans schéma")
				t.eq((def.schema :: any).kind, "struct", def.name .. " : payload racine")
				checkSpec(t, def.schema, def.name)
				local limit = NetConfig.RateLimits[def.name]
				t.ok(limit ~= nil, def.name .. " sans limite de débit")
				t.ok(limit.Capacity > 0 and limit.RefillPerSecond > 0, def.name .. " : limite invalide")
			end
		end
	end)

	t.test("aucune limite de débit orpheline", function()
		for name in NetConfig.RateLimits do
			local def = Remotes.byName[name]
			t.ok(def ~= nil and def.direction == "ToServer", "limite sans Remote : " .. name)
		end
	end)

	t.test("classes et sens valides, noms uniques", function()
		local seen = {}
		for _, def in Remotes.list do
			t.ok(def.class == "RemoteEvent" or def.class == "UnreliableRemoteEvent", def.name)
			t.ok(def.direction == "ToServer" or def.direction == "ToClient", def.name)
			t.ok(
				def.direction == "ToClient" or def.class == "RemoteEvent",
				def.name .. " : intention non fiable interdite"
			)
			t.ok(not seen[def.name], "doublon " .. def.name)
			seen[def.name] = true
		end
	end)
end
