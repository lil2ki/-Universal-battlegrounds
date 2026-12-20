--!strict
-- T-008 critère 4 : débit DataStore d'un serveur de 20 joueurs, mesuré par simulation d'une heure
-- (horloge simulée, DataStore en mémoire). Chaque appel UpdateAsync compte pour une requête.
-- Quota Roblox par serveur et par minute (architecture-v1.md §6, doc Roblox consultée le 15/12/2026) :
-- 60 + 40 × joueurs. Hypothèses de charge (pessimistes, propres au test, pas des valeurs [EQ]) :
-- profil modifié en permanence, une fin de match (sauvegarde immédiate) par joueur toutes les 2 min,
-- chaque joueur part et revient toutes les 10 min.
local MemoryStore = require("../src/shared/Profile/MemoryStore")
local ProfileConfig = require("../src/shared/Config/Profile")
local Sessions = require("../src/shared/Profile/Sessions")

local PLAYERS = 20
local QUOTA_BASE = 60
local QUOTA_PER_PLAYER = 40
local QUOTA_SHARE_MAX = 0.1
local SIM_SECONDS = 3600
local MATCH_CYCLE = 120
local CHURN_CYCLE = 600
local SECONDS_PER_MINUTE = 60

local function always()
	return true
end

-- Retourne le nombre de requêtes par minute sur la simulation.
local function simulate(withMatches: boolean, withChurn: boolean): number
	local clock = 0
	local store = MemoryStore.new()
	local calls = 0
	local manager = Sessions.new({
		jobId = "job-A",
		update = function(key, userId, transform)
			calls += 1
			store:update(key, userId, transform)
		end,
		now = function()
			return clock
		end,
		-- Attentes sans effet sur l'horloge : l'écart minimal n'est pas appliqué, le décompte est majoré.
		wait = function() end,
		spawn = function(fn)
			fn()
		end,
		log = function() end,
	})
	local sessions = {}
	for userId = 1, PLAYERS do
		sessions[userId] = manager:load(userId, always)
	end
	local step = ProfileConfig.MinWriteSpacing
	while clock < SIM_SECONDS do
		clock += step
		for userId = 1, PLAYERS do
			local session = sessions[userId]
			manager:update(session, function(profile)
				profile.progression.xp += 1
				return true
			end)
			local phase = clock + userId * step
			if withChurn and phase % CHURN_CYCLE == 0 then
				manager:release(session)
				sessions[userId] = manager:load(userId, always)
			elseif withMatches and phase % MATCH_CYCLE == 0 then
				manager:save(session)
			end
		end
		manager:autosaveTick()
	end
	return calls / (SIM_SECONDS / SECONDS_PER_MINUTE)
end

return function(t)
	local quota = QUOTA_BASE + QUOTA_PER_PLAYER * PLAYERS

	t.test("20 joueurs, autosave seul (profils toujours modifiés) : sous 10 % du quota", function()
		local perMinute = simulate(false, false)
		print(
			string.format(
				"    autosave seul : %.1f requêtes/min sur %d (%.1f %%)",
				perMinute,
				quota,
				perMinute / quota * 100
			)
		)
		t.ok(perMinute < quota * QUOTA_SHARE_MAX, "débit " .. perMinute)
		-- Une écriture par joueur et par AutosaveInterval, plus les 20 chargements initiaux.
		local expected = PLAYERS * SECONDS_PER_MINUTE / ProfileConfig.AutosaveInterval
		t.ok(perMinute <= expected + PLAYERS / (SIM_SECONDS / SECONDS_PER_MINUTE) + 1, "proche du calcul")
	end)

	t.test("20 joueurs, fins de match toutes les 2 min et départs/arrivées : sous 10 % du quota", function()
		local perMinute = simulate(true, true)
		print(
			string.format(
				"    charge pessimiste : %.1f requêtes/min sur %d (%.1f %%)",
				perMinute,
				quota,
				perMinute / quota * 100
			)
		)
		t.ok(perMinute < quota * QUOTA_SHARE_MAX, "débit " .. perMinute)
	end)
end
