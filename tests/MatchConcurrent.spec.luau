--!strict
-- T-011 critère 3 : plusieurs matchs simultanés dans une instance, sans conflit (arènes, signaux de combat, fins).
-- Le combat (T-009) est remplacé par un faux CombatApi conforme au contrat de la fiche T-009.
local CombatLink = require("../src/shared/Match/CombatLink")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Matchmaker = require("../src/shared/Match/Matchmaker")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")
local Registry = require("../src/shared/Match/Registry")

local POLL = Pvp.Discs.PollInterval

-- Faux signal minimal (:Connect / :Fire / :Disconnect).
local function newSignal()
	local signal = { handlers = {} }
	function signal:Connect(fn)
		table.insert(self.handlers, fn)
		local connection = {}
		function connection.Disconnect()
			local index = table.find(signal.handlers, fn)
			if index then
				table.remove(signal.handlers, index)
			end
		end
		return connection
	end
	function signal:Fire(...)
		for _, fn in table.clone(self.handlers) do
			fn(...)
		end
	end
	return signal
end

-- Faux CombatApi (contrat T-009) : joueurs simulés = tables { UserId }.
local function fakeCombatApi()
	local api = {
		KO = newSignal(),
		DamageDealt = newSignal(),
		Parried = newSignal(),
		enabled = {},
		resets = {},
	}
	function api.setCombatEnabled(player, enabled)
		api.enabled[player.UserId] = enabled
	end
	function api.resetCombatant(player)
		api.resets[player.UserId] = (api.resets[player.UserId] or 0) + 1
	end
	function api.applyHit() end
	return api
end

local function rules()
	return {
		duel = Pvp.Modes.Duel,
		arenas = Pvp.Arenas,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = Pvp.Flow,
		mvp = Mvp,
	}
end

return function(t)
	t.test("faux CombatApi : KO et dégâts routés vers le bon match, jamais vers un autre", function()
		local api = fakeCombatApi()
		local registry = Registry.new()
		local link = CombatLink.connect(api, function(p)
			return if type(p) == "table" then p.UserId else nil
		end, {
			onKO = function(victimId, killerId)
				registry:routeKO(victimId, killerId, 0)
			end,
			onDamage = function(attackerId, targetId, amount, prevented)
				registry:routeDamage(attackerId, targetId, amount, prevented)
			end,
		})
		t.ok(link.available, "lien actif")
		local players = {}
		for id = 1, 4 do
			players[id] = { UserId = id }
		end
		local m1 = MatchFlow.new({
			matchId = "m1",
			mode = "Duel",
			arenaId = "A1",
			players = { { userId = 1, name = "1" }, { userId = 2, name = "2" } },
		}, rules(), 0)
		local m2 = MatchFlow.new({
			matchId = "m2",
			mode = "Duel",
			arenaId = "A2",
			players = { { userId = 3, name = "3" }, { userId = 4, name = "4" } },
		}, rules(), 0)
		registry:add(m1)
		registry:add(m2)
		for id = 1, 4 do
			registry:matchOf(id):markReady(id)
		end
		local probe = {
			hp = function()
				return Pvp.World.HalfFactor
			end,
		}
		registry:stepAll(0, probe)
		registry:stepAll(Pvp.Arenas.Preparation, probe)
		t.eq(m1.phase, "Fighting")
		t.eq(m2.phase, "Fighting")

		api.DamageDealt:Fire(players[1], players[2], 12, { prevented = 3 })
		api.DamageDealt:Fire(players[1], players[3], 50) -- cible d'un autre match : ignorée
		api.KO:Fire(players[3], players[1]) -- tueur hors du match : non crédité
		t.eq(m1.byId[1].stats.damageDealt, 12)
		t.eq(m1.byId[2].stats.damageBlocked, 3)
		t.eq(m2.byId[3].stats.damageDealt, 0)
		t.eq(m1.byId[1].stats.ko, 0)
		t.eq(m2.byId[3].stats.deaths, 1)

		t.ok(link.setCombatEnabled(players[1], false))
		t.eq(api.enabled[1], false)
		t.ok(link.resetCombatant(players[2]))
		t.eq(api.resets[2], 1)
		link.disconnect()
		api.KO:Fire(players[2], players[1])
		t.eq(m1.byId[2].stats.deaths, 0, "déconnecté")
	end)

	t.test("sans CombatApi (T-009 absent) : lien inactif, appels sans effet", function()
		local link = CombatLink.connect(nil, function()
			return nil
		end, {
			onKO = function() end,
			onDamage = function() end,
		})
		t.ok(not link.available)
		t.ok(not link.setCombatEnabled({}, true))
		t.ok(not link.resetCombatant({}))
	end)

	t.test(
		"3 disques lancés ensemble : 3 matchs, 3 arènes distinctes, fins indépendantes, arènes libérées",
		function()
			local mm = Matchmaker.new({
				{ id = "Duel1", mode = "Duel" },
				{ id = "Duel2", mode = "Duel" },
				{ id = "Duel3", mode = "Duel" },
			}, Pvp)
			local tm = 0
			while tm <= Pvp.Discs.EnterDelay + 1e-9 do
				for id = 1, 6 do
					mm:observe(id, "Duel" .. tostring(math.ceil(id / 2)), tm, true)
				end
				tm += POLL
			end
			local now = mm:view("Duel1").countdownEnd
			local registry = Registry.new()
			local arenas = {}
			for _, e in mm:step(now) do
				if e.type == "Launch" then
					t.ok(arenas[e.arenaId] == nil, "arène unique " .. e.arenaId)
					arenas[e.arenaId] = true
					local players = {}
					for _, userId in e.userIds do
						table.insert(players, { userId = userId, name = tostring(userId) })
					end
					registry:add(MatchFlow.new({
						matchId = e.matchId,
						mode = e.mode,
						arenaId = e.arenaId,
						players = players,
					}, rules(), now))
				end
			end
			t.eq(registry:count(), 3)
			for id = 1, 6 do
				registry:matchOf(id):markReady(id)
			end

			local hp = { [5] = 1 } -- match 3 : le joueur 5 gagne chaque round au temps
			local probe = {
				hp = function(userId: number)
					return hp[userId] or Pvp.World.HalfFactor
				end,
			}
			local released = {}
			local returned = {}
			local function step(at: number)
				for _, r in registry:stepAll(at, probe) do
					for _, c in r.commands do
						if c.kind == "Release" then
							table.insert(released, c.arenaId)
							mm:releaseArena(c.arenaId)
						elseif c.kind == "ReturnToHub" then
							for _, userId in c.userIds do
								returned[userId] = r.flow.matchId
							end
						elseif c.kind == "Event" then
							for _, userId in c.to do
								t.eq(
									registry:matchOf(userId) or r.flow,
									r.flow,
									"évènement envoyé hors de son match"
								)
							end
						end
					end
				end
			end
			local dt = POLL
			step(now)
			now += Pvp.Arenas.Preparation
			step(now)
			-- Match 1 : deux KO de 1 ; match 2 : forfait de 4 ; match 3 : continue au temps.
			for _ = 1, Pvp.Modes.Duel.RoundsToWin do
				registry:routeKO(2, 1, now)
				step(now)
				now += Pvp.Modes.Duel.RoundEndAnnounce
				step(now)
				now += Pvp.Arenas.Preparation
				step(now)
			end
			registry:routeLeave(4)
			local duel = Pvp.Modes.Duel
			local roundSpan = duel.RoundDuration + duel.RoundEndAnnounce + Pvp.Arenas.Preparation
			local stop = now + roundSpan * duel.RoundsToWin + Mvp.Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration
			while now < stop do
				now += dt
				step(now)
			end
			t.eq(returned[1], returned[2], "1 et 2 ensemble")
			t.ok(returned[3] ~= nil and returned[4] == nil, "4 est parti")
			t.ok(returned[5] ~= nil and returned[5] == returned[6], "match 3 terminé au temps")
			t.eq(#released, 3)
			t.eq(registry:count(), 0)
			t.eq(mm:pool():freeCount(Pvp.Modes.Duel.CompatibleArenas), #Pvp.Modes.Duel.CompatibleArenas)
		end
	)
end
