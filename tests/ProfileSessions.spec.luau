--!strict
-- T-008 : sessions de profil avec un DataStore simulé en mémoire (MemoryStore) et une horloge simulée.
-- Couvre : nouveau joueur, migration v0 -> v1, verrou d'un autre serveur, verrou périmé, échec puis réessai,
-- BindToClose, perte du verrou, modification atomique, autosave, RG-PRG-02.
local MemoryStore = require("../src/shared/Profile/MemoryStore")
local ProfileConfig = require("../src/shared/Config/Profile")
local FightersConfig = require("../src/shared/Config/Fighters")
local Sessions = require("../src/shared/Profile/Sessions")

local FRAME = 0.03

-- failures : pannes avant écriture ; commitThenFail : écriture effectuée puis erreur renvoyée ;
-- onUpdate : crochet appelé avant chaque UpdateAsync (scénarios concurrents).
type World = { clock: number, store: any, failures: number, commitThenFail: number, onUpdate: ((any) -> ())? }

local function newWorld(): World
	return { clock = 1000, store = MemoryStore.new(), failures = 0, commitThenFail = 0, onUpdate = nil }
end

-- Un serveur Roblox simulé : son propre jobId, le stockage et l'horloge du monde partagés.
local function newServer(world: World, jobId: string)
	local server: any = { logs = {}, lost = {}, budget = true, budgetAt = nil }
	server.manager = Sessions.new({
		jobId = jobId,
		update = function(key, userId, transform)
			if world.failures > 0 then
				world.failures -= 1
				error("panne DataStore simulée")
			end
			local hook = world.onUpdate
			if hook then
				hook(server)
			end
			world.store:update(key, userId, transform)
			if world.commitThenFail > 0 then
				world.commitThenFail -= 1
				error("écriture effectuée puis erreur simulée")
			end
		end,
		now = function()
			return world.clock
		end,
		wait = function(seconds: number?)
			world.clock += seconds or FRAME
		end,
		spawn = function(fn)
			fn()
		end,
		log = function(message)
			table.insert(server.logs, message)
		end,
		onLost = function(userId, reason)
			table.insert(server.lost, { userId = userId, reason = reason })
		end,
		hasWriteBudget = function()
			if server.budgetAt ~= nil then
				return world.clock >= server.budgetAt
			end
			return server.budget
		end,
	})
	return server
end

local function always()
	return true
end

local function key(userId: number): string
	return ProfileConfig.KeyPrefix .. tostring(userId)
end

return function(t)
	t.test("nouveau joueur : profil par défaut, verrou posé, une seule écriture", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session, reason = a.manager:load(1, always)
		t.ok(session ~= nil, "chargé : " .. tostring(reason))
		t.eq(session.isNew, true)
		t.eq(session.data.schema, ProfileConfig.SchemaVersion)
		t.eq(session.data.fighters.equipped, FightersConfig.DefaultFighterId)
		t.eq(session.data.progression.shards, 0)
		local record = world.store.records[key(1)]
		t.eq(record.lock.jobId, "job-A", "verrou posé")
		t.eq(record.lock.ts, world.clock)
		t.eq(world.store.writes, 1)
	end)

	t.test("profil existant : rechargé sans perte après libération", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(7, always)
		a.manager:update(session, function(profile)
			profile.progression.shards += 25
			profile.settings.dashKey = "Q"
			return true
		end)
		t.eq(a.manager:release(session), true)
		t.eq(world.store.records[key(7)].lock, nil, "verrou libéré")
		local b = newServer(world, "job-B")
		local again = b.manager:load(7, always)
		t.eq(again.isNew, false)
		t.eq(again.data.progression.shards, 25)
		t.eq(again.data.settings.dashKey, "Q")
	end)

	t.test("migration v0 -> v1 au chargement (RG-PRG-03), données conservées", function()
		local world = newWorld()
		world.store.records[key(2)] = {
			data = { shards = 140, xp = 30, level = 2, equippedFighter = "VoidSorcerer", createdAt = 500 },
		}
		local a = newServer(world, "job-A")
		local session = a.manager:load(2, always)
		t.ok(session ~= nil)
		t.eq(session.data.schema, ProfileConfig.SchemaVersion)
		t.eq(session.data.progression.shards, 140)
		t.eq(session.data.progression.xp, 30)
		t.eq(session.data.progression.level, 2)
		t.eq(session.data.fighters.equipped, "VoidSorcerer")
		t.eq(session.data.createdAt, 500)
		t.eq(session.data.lastLogin, world.clock)
		t.eq(world.store.records[key(2)].data.schema, ProfileConfig.SchemaVersion, "profil migré écrit")
	end)

	t.test("verrou détenu par un autre serveur : attente bornée à LockWaitMax puis refus sans écriture", function()
		local world = newWorld()
		local b = newServer(world, "job-B")
		local held = b.manager:load(3, always)
		b.manager:update(held, function(profile)
			profile.progression.shards = 99
			return true
		end)
		t.ok(b.manager:save(held), "B sauvegarde")
		local writesBefore = world.store.writes
		local startClock = world.clock

		local a = newServer(world, "job-A")
		local session, reason = a.manager:load(3, always)
		t.eq(session, nil)
		t.eq(reason, "locked")
		t.ok(world.clock - startClock >= ProfileConfig.LockWaitMax, "a attendu LockWaitMax")
		t.ok(world.clock - startClock < ProfileConfig.LockWaitMax + ProfileConfig.LockRetryInterval + FRAME)
		t.eq(world.store.writes, writesBefore, "aucune écriture par A")
		t.eq(world.store.records[key(3)].lock.jobId, "job-B")
		t.eq(world.store.records[key(3)].data.progression.shards, 99)
	end)

	t.test("verrou libéré pendant l'attente (changement de serveur) : chargement réussi", function()
		local world = newWorld()
		local b = newServer(world, "job-B")
		local held = b.manager:load(4, always)
		local a = newServer(world, "job-A")
		local checks = 0
		-- isActive est appelé à chaque tentative : B libère pendant que A attend
		local session = a.manager:load(4, function()
			checks += 1
			if checks == 3 then
				b.manager:release(held)
			end
			return true
		end)
		t.ok(session ~= nil, "A obtient le verrou")
		t.eq(world.store.records[key(4)].lock.jobId, "job-A")
	end)

	t.test("verrou périmé : repris ; l'ancien serveur ne peut plus écrire et expulse", function()
		local world = newWorld()
		local b = newServer(world, "job-B")
		local old = b.manager:load(5, always)
		b.manager:update(old, function(profile)
			profile.progression.shards = 10
			return true
		end)
		world.clock += ProfileConfig.LockExpiry -- B ne rafraîchit plus (serveur bloqué)

		local a = newServer(world, "job-A")
		local session = a.manager:load(5, always)
		t.ok(session ~= nil, "verrou périmé repris")
		t.eq(world.store.records[key(5)].lock.jobId, "job-A")
		local stale = false
		for _, line in a.logs do
			if string.find(line, "périmé", 1, true) then
				stale = true
			end
		end
		t.ok(stale, "reprise journalisée")

		local writes = world.store.writes
		t.eq(b.manager:save(old), false, "B refuse d'écrire")
		t.eq(world.store.writes, writes, "aucune double écriture")
		t.eq(b.lost[1].userId, 5, "B expulse le joueur")
		t.eq(b.manager:get(5), nil)
		t.eq(world.store.records[key(5)].lock.jobId, "job-A")
	end)

	t.test("échec de lecture puis réessai (E1) : chargement réussi après délai croissant", function()
		local world = newWorld()
		world.failures = 2
		local a = newServer(world, "job-A")
		local startClock = world.clock
		local session = a.manager:load(6, always)
		t.ok(session ~= nil)
		t.eq(world.clock - startClock, ProfileConfig.WriteBackoff[1] + ProfileConfig.WriteBackoff[2])
	end)

	t.test("ReadAttempts échecs : expulsion sans écriture (RG-PRG-02)", function()
		local world = newWorld()
		world.store.records[key(8)] = { data = { schema = ProfileConfig.SchemaVersion, marker = "original" } }
		world.failures = ProfileConfig.ReadAttempts
		local a = newServer(world, "job-A")
		local session, reason = a.manager:load(8, always)
		t.eq(session, nil)
		t.eq(reason, "read_failed")
		t.eq(world.store.writes, 0)
		t.eq(world.store.records[key(8)].data.marker, "original")
		t.eq(world.store.records[key(8)].lock, nil)
	end)

	t.test("échec d'écriture puis réessai (E2) : sauvegarde réussie, délais croissants", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(9, always)
		a.manager:update(session, function(profile)
			profile.progression.shards = 42
			return true
		end)
		world.clock += ProfileConfig.MinWriteSpacing
		world.failures = 2
		local startClock = world.clock
		t.eq(a.manager:save(session), true)
		t.eq(world.clock - startClock, ProfileConfig.WriteBackoff[1] + ProfileConfig.WriteBackoff[2])
		t.eq(world.store.records[key(9)].data.progression.shards, 42)
		t.eq(Sessions.isDirty(session), false)
	end)

	t.test("échecs d'écriture répétés : profil conservé en mémoire, réécrit au cycle suivant", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(10, always)
		a.manager:update(session, function(profile)
			profile.progression.shards = 5
			return true
		end)
		world.clock += ProfileConfig.MinWriteSpacing
		world.failures = #ProfileConfig.WriteBackoff + 1
		t.eq(a.manager:save(session), false)
		t.eq(Sessions.isDirty(session), true, "toujours modifié")
		t.eq(session.data.progression.shards, 5, "en mémoire")
		t.eq(a.manager:save(session), true, "cycle suivant")
		t.eq(world.store.records[key(10)].data.progression.shards, 5)
	end)

	t.test("écart minimal entre deux écritures d'une même clé", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(11, always)
		local loadedAt = world.clock
		a.manager:save(session)
		t.ok(world.clock - loadedAt >= ProfileConfig.MinWriteSpacing, "attente après l'écriture du chargement")
		local firstSave = world.clock
		a.manager:save(session)
		t.ok(world.clock - firstSave >= ProfileConfig.MinWriteSpacing)
	end)

	t.test("BindToClose : tous les profils sauvegardés et verrous libérés dans CloseBudget", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		for userId = 20, 24 do
			local session = a.manager:load(userId, always)
			a.manager:update(session, function(profile)
				profile.progression.shards = userId
				return true
			end)
		end
		world.failures = 1 -- une panne pendant la fermeture : réessai
		local startClock = world.clock
		t.eq(a.manager:closeAll(), true)
		t.ok(world.clock - startClock <= ProfileConfig.CloseBudget, "dans le budget")
		for userId = 20, 24 do
			local record = world.store.records[key(userId)]
			t.eq(record.lock, nil, "verrou libéré " .. userId)
			t.eq(record.data.progression.shards, userId, "données " .. userId)
		end
		t.eq(#a.manager:list(), 0)
		local late, reason = a.manager:load(30, always)
		t.eq(late, nil, "aucun chargement pendant la fermeture")
		t.eq(reason, "closing")
	end)

	t.test("profil écrit par une version plus récente : refusé sans écriture", function()
		local world = newWorld()
		world.store.records[key(12)] = { data = { schema = ProfileConfig.SchemaVersion + 1 } }
		local a = newServer(world, "job-A")
		local session, reason = a.manager:load(12, always)
		t.eq(session, nil)
		t.eq(reason, "newer_schema")
		t.eq(world.store.writes, 0)
	end)

	t.test("enregistrement corrompu : refusé sans écriture", function()
		local world = newWorld()
		world.store.records[key(13)] = "pas une table"
		local a = newServer(world, "job-A")
		local _, reason = a.manager:load(13, always)
		t.eq(reason, "corrupt")
		t.eq(world.store.writes, 0)
	end)

	t.test("joueur parti pendant l'attente du verrou : abandon sans écriture", function()
		local world = newWorld()
		local b = newServer(world, "job-B")
		b.manager:load(14, always)
		local writes = world.store.writes
		local a = newServer(world, "job-A")
		local checks = 0
		local session, reason = a.manager:load(14, function()
			checks += 1
			return checks < 3
		end)
		t.eq(session, nil)
		t.eq(reason, "left")
		t.eq(world.store.writes, writes)
	end)

	t.test("modification atomique : refus, erreur, yield et solde négatif n'altèrent pas le profil", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(15, always)
		a.manager:update(session, function(profile)
			profile.progression.shards = 50
			return true
		end)
		local ok, why = a.manager:update(session, function(profile)
			profile.progression.shards = 0
			return false
		end)
		t.eq(ok, false)
		t.eq(why, "rejected")
		ok, why = a.manager:update(session, function(profile)
			profile.progression.shards -= 80
			return true
		end)
		t.eq(ok, false, "RG-PRG-12 : solde jamais négatif")
		t.eq(why, "invalid_shards")
		ok, why = a.manager:update(session, function(profile)
			profile.progression.shards = 1
			error("bug")
		end)
		t.eq(why, "error")
		ok, why = a.manager:update(session, function(profile)
			profile.progression.shards = 1
			coroutine.yield()
			return true
		end)
		t.eq(why, "yielded")
		t.eq(session.data.progression.shards, 50, "profil inchangé")
	end)

	t.test("CA-PRG-008-1 : deux dépenses dépassant le solde, une seule aboutit", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(16, always)
		a.manager:update(session, function(profile)
			profile.progression.shards = 100
			return true
		end)
		local function spend(profile)
			if profile.progression.shards < 70 then
				return false
			end
			profile.progression.shards -= 70
			return true
		end
		local first = a.manager:update(session, spend)
		local second = a.manager:update(session, spend)
		t.eq(first, true)
		t.eq(second, false)
		t.eq(session.data.progression.shards, 30)
	end)

	t.test(
		"autosave : seulement si modifié, après AutosaveInterval ; rafraîchit le verrou avant expiration",
		function()
			local world = newWorld()
			local a = newServer(world, "job-A")
			local session = a.manager:load(17, always)
			t.eq(a.manager:autosaveTick(), 0, "rien à faire juste après le chargement")
			a.manager:update(session, function(profile)
				profile.progression.xp = 10
				return true
			end)
			world.clock += ProfileConfig.AutosaveInterval - 1
			t.eq(a.manager:autosaveTick(), 0, "intervalle non écoulé")
			world.clock += 1
			t.eq(a.manager:autosaveTick(), 1, "modifié et intervalle écoulé")
			t.eq(world.store.records[key(17)].data.progression.xp, 10)
			-- Sans modification : écriture de rafraîchissement avant que le verrou ne paraisse périmé.
			local refreshes = 0
			local lastLockTs = world.store.records[key(17)].lock.ts
			for _ = 1, 20 do
				world.clock += ProfileConfig.AutosaveInterval
				refreshes += a.manager:autosaveTick()
				local ts = world.store.records[key(17)].lock.ts
				t.ok(world.clock - ts < ProfileConfig.LockExpiry, "verrou jamais périmé pour un joueur présent")
				lastLockTs = ts
			end
			t.ok(refreshes > 0 and refreshes < 20, "rafraîchissements espacés : " .. refreshes)
			t.ok(lastLockTs > 0)
		end
	)

	t.test("autosave reporté si le budget DataStore est épuisé", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(18, always)
		a.manager:update(session, function(profile)
			profile.progression.xp = 3
			return true
		end)
		world.clock += ProfileConfig.AutosaveInterval
		a.budget = false
		t.eq(a.manager:autosaveTick(), 0)
		a.budget = true
		t.eq(a.manager:autosaveTick(), 1)
	end)

	t.test("reconnexion rapide sur le même serveur : attend la libération précédente", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local first = a.manager:load(19, always)
		local released = false
		local session = a.manager:load(19, function()
			return true
		end)
		-- La session précédente occupe la place : refus après LockWaitMax (aucune double session).
		t.eq(session, nil)
		a.manager:release(first)
		released = true
		local again = a.manager:load(19, always)
		t.ok(released and again ~= nil)
	end)

	t.test("AN-02 : fermeture commencée pendant le chargement : session libérée, aucun verrou orphelin", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		world.onUpdate = function(server)
			world.onUpdate = nil
			server.manager._closing = true -- closeAll démarre pendant l'UpdateAsync du chargement
		end
		local session, reason = a.manager:load(40, always)
		t.eq(session, nil)
		t.eq(reason, "closing")
		t.eq(world.store.records[key(40)].lock, nil, "verrou libéré")
		t.eq(#a.manager:list(), 0)
		t.eq(a.manager._loading, 0)
	end)

	t.test("AN-03 : libération écrite puis erreur : réussite, ni « verrou perdu » ni expulsion", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(41, always)
		a.manager:update(session, function(profile)
			profile.progression.shards = 7
			return true
		end)
		world.clock += ProfileConfig.MinWriteSpacing
		world.commitThenFail = 1
		t.eq(a.manager:release(session), true)
		t.eq(#a.lost, 0, "aucune expulsion")
		for _, line in a.logs do
			t.ok(string.find(line, "verrou perdu", 1, true) == nil, line)
		end
		t.eq(world.store.records[key(41)].lock, nil)
		t.eq(world.store.records[key(41)].data.progression.shards, 7)
	end)

	t.test("AN-03 : verrou absent mais données différentes : toujours traité comme perdu", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(42, always)
		world.clock += ProfileConfig.MinWriteSpacing
		world.failures = 1
		world.onUpdate = function()
			world.onUpdate = nil
			world.store.records[key(42)] = { data = { schema = ProfileConfig.SchemaVersion, autre = true } }
		end
		t.eq(a.manager:release(session), false)
		t.eq(world.store.records[key(42)].data.autre, true, "donnée d'autrui non écrasée")
	end)

	t.test("AN-05 : aucune requête sans budget ; chargement repris dès que le budget revient", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		a.budgetAt = world.clock + 3
		local startClock = world.clock
		local session = a.manager:load(43, always)
		t.ok(session ~= nil)
		t.eq(world.store.reads, 1, "une seule requête, après le retour du budget")
		t.ok(world.clock - startClock >= 3)
	end)

	t.test("AN-05 : budget jamais rendu : attente bornée à LockWaitMax puis requête quand même", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		a.budget = false
		local startClock = world.clock
		local session = a.manager:load(44, always)
		t.ok(session ~= nil)
		t.ok(world.clock - startClock <= ProfileConfig.LockWaitMax + ProfileConfig.LockRetryInterval)
	end)

	t.test("AN-05 : sauvegarde immédiate retardée tant que le budget est épuisé", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(45, always)
		a.manager:update(session, function(profile)
			profile.progression.xp = 1
			return true
		end)
		world.clock += ProfileConfig.MinWriteSpacing
		local reads = world.store.reads
		a.budgetAt = world.clock + 2
		local startClock = world.clock
		t.eq(a.manager:save(session), true)
		t.eq(world.store.reads, reads + 1)
		t.ok(world.clock - startClock >= 2)
	end)

	t.test("AN-06 : update ne peut modifier ni userId ni schema", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		local session = a.manager:load(46, always)
		local ok, why = a.manager:update(session, function(profile)
			profile.userId = 999
			return true
		end)
		t.eq(ok, false)
		t.eq(why, "invalid_identity")
		ok, why = a.manager:update(session, function(profile)
			profile.schema = 0
			return true
		end)
		t.eq(why, "invalid_identity")
		t.eq(session.data.userId, 46)
	end)

	t.test("AN-06 : une libération en erreur ne bloque pas BindToClose jusqu'à CloseBudget", function()
		local world = newWorld()
		local a = newServer(world, "job-A")
		a.manager:load(47, always)
		a.manager.release = function()
			error("bug simulé")
		end
		local startClock = world.clock
		t.eq(a.manager:closeAll(), true)
		t.ok(world.clock - startClock < ProfileConfig.CloseBudget, "pas d'attente jusqu'au délai")
	end)
end
