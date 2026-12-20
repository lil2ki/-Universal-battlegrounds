--!strict
-- T-008 : schéma du profil (Template), profil par défaut, fusion, invariants, migrations (RG-PRG-03, TS-DAT-02).
local FightersConfig = require("../src/shared/Config/Fighters")
local Migrations = require("../src/shared/Profile/Migrations")
local ProfileConfig = require("../src/shared/Config/Profile")
local Template = require("../src/shared/Profile/Template")

local USER = 42
local NOW = 1000

return function(t)
	t.test("une étape de migration par version : #Steps == SchemaVersion", function()
		t.eq(#Migrations.Steps, ProfileConfig.SchemaVersion)
	end)

	t.test("profil par défaut : version courante, combattant par défaut, solde nul, aucun cosmétique", function()
		local profile = Template.create(USER, NOW)
		t.eq(profile.schema, ProfileConfig.SchemaVersion)
		t.eq(profile.userId, USER)
		t.eq(profile.createdAt, NOW)
		t.eq(profile.fighters.equipped, FightersConfig.DefaultFighterId)
		t.eq(profile.progression.shards, 0)
		t.eq(profile.progression.level, 1)
		t.eq(#profile.inventory.skins + #profile.inventory.emotes + #profile.inventory.mvp, 0)
		t.eq(next(profile.settings), nil, "paramètres vides = valeurs par défaut du client")
		for _, field in Template.STAT_FIELDS do
			t.eq(profile.stats.global[field], 0, field)
		end
		t.eq((Template.validate(profile)), true)
	end)

	t.test("migration v0 -> v1 : champs plats reconnus repris, types invalides ignorés", function()
		local old = { shards = 140, xp = "30", level = 2, equippedFighter = "VoidSorcerer", inconnu = true }
		local migrated = Migrations.run(old, 0, 1, Migrations.Steps, USER, NOW) :: any
		t.eq(migrated.schema, 1)
		t.eq(migrated.progression.shards, 140)
		t.eq(migrated.progression.xp, 0, "xp textuel ignoré")
		t.eq(migrated.progression.level, 2)
		t.eq(migrated.fighters.equipped, "VoidSorcerer")
		t.eq(migrated.inconnu, nil)
		t.eq((Template.validate(migrated)), true)
	end)

	t.test("migration : étape manquante ou version plus récente -> erreur (aucune perte silencieuse)", function()
		t.throws(function()
			Migrations.run({}, 0, 2, Migrations.Steps, USER, NOW)
		end)
		t.throws(function()
			Migrations.run({}, 2, 1, Migrations.Steps, USER, NOW)
		end)
		t.throws(function()
			Migrations.run({}, 0, 1, {
				function()
					return nil :: any
				end,
			}, USER, NOW)
		end)
	end)

	t.test("migration : profil déjà à jour inchangé", function()
		local data = Template.create(USER, NOW) :: any
		data.progression.shards = 7
		local result = Migrations.run(data, 1, 1, Migrations.Steps, USER, NOW) :: any
		t.eq(result.progression.shards, 7)
	end)

	t.test("fusion : champs absents ou de mauvais type complétés, valeurs et champs inconnus conservés", function()
		local data = Template.create(USER, NOW) :: any
		data.progression.shards = 55
		data.progression.xp = nil
		data.inventory = "cassé"
		data.stats.global.kos = nil
		data.stats.byFighter.RubberBrawler = { kos = 3 }
		data.futur = "garde"
		local fixed = Template.reconcile(data, USER, NOW)
		t.eq(data.progression.shards, 55)
		t.eq(data.progression.xp, 0)
		t.eq(type(data.inventory), "table")
		t.eq(type(data.inventory.skins), "table")
		t.eq(data.stats.global.kos, 0)
		t.eq(data.stats.byFighter.RubberBrawler.kos, 3)
		t.eq(data.stats.byFighter.RubberBrawler.wins, 0)
		t.eq(data.futur, "garde")
		t.ok(table.find(fixed, "profile.progression.xp") ~= nil)
		t.ok(table.find(fixed, "profile.inventory") ~= nil)
	end)

	t.test("invariants : solde, XP, niveau, combattant, paramètres (RG-PRG-12)", function()
		local function invalid(mutate: (any) -> ()): string?
			local p = Template.create(USER, NOW) :: any
			mutate(p)
			local ok, why = Template.validate(p)
			t.eq(ok, false)
			return why
		end
		t.eq(
			invalid(function(p)
				p.progression.shards = -1
			end),
			"shards"
		)
		t.eq(
			invalid(function(p)
				p.progression.shards = 0 / 0
			end),
			"shards"
		)
		t.eq(
			invalid(function(p)
				p.progression.shards = math.huge
			end),
			"shards"
		)
		t.eq(
			invalid(function(p)
				p.progression.xp = 1.5
			end),
			"xp"
		)
		t.eq(
			invalid(function(p)
				p.progression.level = 0
			end),
			"level"
		)
		t.eq(
			invalid(function(p)
				p.fighters.equipped = nil
			end),
			"fighters"
		)
		t.eq(
			invalid(function(p)
				p.settings = nil
			end),
			"settings"
		)
	end)

	t.test("idempotence : markOnce refuse un doublon et borne la liste", function()
		local list = {}
		t.eq(Template.markOnce(list, "m1", 2), true)
		t.eq(Template.markOnce(list, "m1", 2), false)
		Template.markOnce(list, "m2", 2)
		Template.markOnce(list, "m3", 2)
		t.eq(#list, 2)
		t.eq(list[1], "m2")
	end)

	t.test("statistiques par combattant créées à la demande", function()
		local profile = Template.create(USER, NOW)
		local stats = Template.fighterStats(profile, "VoidSorcerer")
		stats.kos += 1
		t.eq(profile.stats.byFighter.VoidSorcerer.kos, 1)
		t.eq(Template.fighterStats(profile, "VoidSorcerer"), stats)
	end)
end
