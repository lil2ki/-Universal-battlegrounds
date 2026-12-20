--!strict
-- T-008 : logique pure du profil : décision du verrou, file d'écriture, paramètres, vue client, tables.
local Lock = require("../src/shared/Profile/Lock")
local NetConfig = require("../src/shared/Config/Net")
local ProfileConfig = require("../src/shared/Config/Profile")
local Settings = require("../src/shared/Profile/Settings")
local Tables = require("../src/shared/Profile/Tables")
local Template = require("../src/shared/Profile/Template")
local View = require("../src/shared/Profile/View")
local WriteQueue = require("../src/shared/Profile/WriteQueue")

local NOW = 10000
local EXPIRY = ProfileConfig.LockExpiry

return function(t)
	t.test("verrou : libre, le nôtre, occupé, périmé, illisible", function()
		t.eq(Lock.decide(nil, "A", NOW, EXPIRY), "free")
		t.eq(Lock.decide(Lock.new("A", NOW - EXPIRY * 2), "A", NOW, EXPIRY), "own")
		t.eq(Lock.decide(Lock.new("B", NOW - EXPIRY + 1), "A", NOW, EXPIRY), "busy")
		t.eq(Lock.decide(Lock.new("B", NOW - EXPIRY), "A", NOW, EXPIRY), "stale")
		t.eq(Lock.decide({ jobId = "B", ts = 0 / 0 }, "A", NOW, EXPIRY), "stale")
		t.eq(Lock.decide({ jobId = 3, ts = NOW }, "A", NOW, EXPIRY), "stale")
		t.eq(Lock.canAcquire("busy"), false)
		t.eq(Lock.canAcquire("stale"), true)
		t.eq(Lock.isOwned(Lock.new("A", NOW), "A"), true)
		t.eq(Lock.isOwned(Lock.new("B", NOW), "A"), false)
		t.eq(Lock.isOwned(nil, "A"), false)
	end)

	t.test("file d'écriture : une écriture à la fois, demandes fusionnées, libération conservée", function()
		local q = WriteQueue.new()
		t.eq(WriteQueue.request(q, false), true, "premier appelant écrit")
		t.eq(WriteQueue.request(q, false), false, "écriture en cours")
		t.eq(WriteQueue.request(q, true), false)
		local hasWork, release = WriteQueue.take(q)
		t.eq(hasWork, true)
		t.eq(release, true, "demande de libération fusionnée")
		hasWork = WriteQueue.take(q)
		t.eq(hasWork, false)
		WriteQueue.finish(q)
		t.eq(q.writing, false)
	end)

	t.test("file d'écriture : écart minimal et échéance de l'autosave", function()
		local spacing = ProfileConfig.MinWriteSpacing
		t.eq(WriteQueue.spacingDelay(nil, NOW, spacing), 0)
		t.eq(WriteQueue.spacingDelay(NOW, NOW, spacing), spacing)
		t.eq(WriteQueue.spacingDelay(NOW - spacing, NOW, spacing), 0)
		local interval = ProfileConfig.AutosaveInterval
		local function due(lastAttempt: number, lockRefreshed: number, dirty: boolean): boolean
			return WriteQueue.isAutosaveDue(
				{ now = NOW, lastAttemptAt = lastAttempt, lockRefreshedAt = lockRefreshed, dirty = dirty },
				ProfileConfig
			)
		end
		t.eq(due(NOW - interval + 1, NOW, true), false)
		t.eq(due(NOW - interval, NOW, true), true)
		t.eq(due(NOW - interval, NOW - interval, false), false, "propre, verrou récent")
		t.eq(due(NOW - interval, NOW - EXPIRY + interval, false), true, "verrou à rafraîchir")
	end)

	t.test("paramètres : clé et valeur cohérentes, sinon refus (D-01, D-13)", function()
		t.eq((Settings.validate("DashKey", "Q")), true)
		t.eq((Settings.validate("DashKey", "Z")), false)
		t.eq((Settings.validate("Language", "fr")), true)
		t.eq((Settings.validate("Language", true)), false)
		t.eq((Settings.validate("MusicVolume", NetConfig.Bounds.SettingVolumeMax)), true)
		t.eq((Settings.validate("MusicVolume", NetConfig.Bounds.SettingVolumeMax + 1)), false)
		t.eq((Settings.validate("MusicVolume", 0 / 0)), false)
		t.eq((Settings.validate("ReducedFlashes", "On")), false)
		t.eq((Settings.validate("Inconnu", 1)), false)
		t.eq((Settings.validate(nil, 1)), false)
		local settings = {}
		t.eq(Settings.apply(settings, "DashKey", "E"), true)
		t.eq(Settings.apply(settings, "DashKey", "X"), false)
		t.eq(settings.dashKey, "E")
	end)

	t.test("paramètres : nettoyage au chargement des champs inconnus ou invalides", function()
		local settings: { [string]: any } = { dashKey = "Q", language = "de", musicVolume = 0.5, pirate = 1 }
		local removed = Settings.sanitize(settings)
		t.eq(#removed, 2)
		t.eq(settings.dashKey, "Q")
		t.eq(settings.musicVolume, 0.5)
		t.eq(settings.language, nil)
		t.eq(settings.pirate, nil)
	end)

	t.test("vue client : aucune donnée interne (reçus, matchs récompensés, verrou, identifiants)", function()
		local profile = Template.create(1, NOW) :: any
		table.insert(profile.purchases.receipts, "r1")
		table.insert(profile.rewardedMatches, "m1")
		local view = View.build(profile)
		t.eq(view.purchases, nil)
		t.eq(view.rewardedMatches, nil)
		t.eq(view.userId, nil)
		t.eq(view.lock, nil)
		t.eq(view.progression.shards, 0)
		for key in view do
			t.ok(table.find(View.Sections, key) ~= nil, "section autorisée : " .. tostring(key))
		end
	end)

	t.test("vue client : diff des sections et application côté client (gelée, payload invalide ignoré)", function()
		local before = Template.create(1, NOW) :: any
		local after = Tables.deepCopy(before)
		t.eq(View.changed(before, after), nil)
		after.progression.shards = 9
		after.rewardedMatches = { "m1" }
		local sections = View.changed(before, after) :: any
		t.ok(sections ~= nil and sections.progression ~= nil)
		t.eq(sections.rewardedMatches, nil)

		local view, changed = View.apply(nil, { full = true, profile = View.build(before) })
		t.ok(view ~= nil and table.isfrozen(view :: any))
		t.eq(#changed, #View.Sections)
		local nextView, partial = View.apply(view, { full = false, sections = sections })
		t.eq((nextView :: any).progression.shards, 9)
		t.eq(#partial, 1)
		t.eq((nextView :: any).settings, (view :: any).settings, "sections inchangées réutilisées")
		local same, none = View.apply(nextView, "n'importe quoi")
		t.eq(same, nextView)
		t.eq(#none, 0)
		local orphan = View.apply(nil, { full = false, sections = sections })
		t.eq(orphan, nil, "diff sans vue complète ignoré")
	end)

	t.test("vue serveur en lecture seule : toute écriture lève une erreur", function()
		local view = Tables.readOnlyCopy(Template.create(1, NOW)) :: any
		t.throws(function()
			view.progression.shards = 1000
		end)
		t.throws(function()
			view.newField = true
		end)
	end)
end
