--!strict
-- T-011, revue AG-10 S-07 et politique de réapparition tranchée par AG-00 le 20/12/2026 (Match/Respawn) :
-- CharacterAutoLoads = false ; une seule demande à la fois ; mort hors match -> Pvp.Respawn.OutOfMatchDelay ;
-- mort en match -> le match décide (ResetRound au round suivant, une seule réapparition, à RoundEnd + annonce).
local CombatLink = require("../src/shared/Match/CombatLink")
local Executor = require("../src/shared/Match/Executor")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Mvp = require("../src/shared/Config/Mvp")
local Pvp = require("../src/shared/Config/Pvp")
local Registry = require("../src/shared/Match/Registry")
local Respawn = require("../src/shared/Match/Respawn")

local DT = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor
local DELAY = Pvp.Respawn.OutOfMatchDelay
local duel = Pvp.Modes.Duel

local function rules()
	return {
		duel = duel,
		arenas = Pvp.Arenas,
		forfeit = Pvp.Forfeit,
		antiFarm = Pvp.AntiFarm,
		flow = Pvp.Flow,
		mvp = Mvp,
	}
end

-- Faux signal minimal (:Connect / :Fire).
local function newSignal(): any
	local signal = { handlers = {} }
	function signal:Connect(fn)
		table.insert(self.handlers, fn)
		return {
			Disconnect = function()
				local index = table.find(signal.handlers, fn)
				if index then
					table.remove(signal.handlers, index)
				end
			end,
		}
	end
	function signal:Fire(...)
		for _, fn in table.clone(self.handlers) do
			fn(...)
		end
	end
	return signal
end

-- Monde minimal : la réapparition passe par Respawn (comme MatchService) et compte les LoadCharacter.
local function newWorld(respawner: any, clock: { now: number }): any
	local w = { dead = {}, loads = {}, loadAt = {}, calls = {} }
	local function note(name: string)
		return function(userId: number)
			table.insert(w.calls, { name = name, id = userId, at = clock.now })
		end
	end
	w.api = {
		fire = function() end,
		setCombat = function() end,
		setFrozen = function() end,
		clearAbilities = note("clearAbilities"),
		resetCombatant = note("resetCombatant"),
		isDead = function(userId: number): boolean
			return w.dead[userId] == true
		end,
		respawn = function(userId: number)
			if respawner:request(userId) then
				w.loads[userId] = (w.loads[userId] or 0) + 1
				w.loadAt[userId] = clock.now
			end
		end,
		placeInArena = note("placeInArena"),
		leaveMatch = function() end,
		placeInHub = note("placeInHub"),
		ceremony = function() end,
		log = function() end,
		detach = function() end,
		release = function() end,
		warn = function() end,
	}
	return w
end

return function(t)
	t.test("configuration : délai hors match > 0, et plus court que l'annonce + la préparation d'un round", function()
		t.ok(DELAY > 0)
		t.ok(DELAY <= duel.RoundEndAnnounce + Pvp.Arenas.Preparation)
	end)

	t.test("une seule demande en cours : LoadCharacter jamais lancé deux fois pour la même réapparition", function()
		local r = Respawn.new(Pvp.Respawn)
		t.ok(r:request(1), "première demande")
		t.ok(not r:request(1), "seconde refusée tant que la première n'est pas terminée")
		t.ok(r:isPending(1))
		r:done(1)
		t.ok(not r:isPending(1))
		t.ok(r:request(1), "nouvelle demande après placement")
	end)

	t.test("mort en match : rien n'est programmé (le match décide)", function()
		local r = Respawn.new(Pvp.Respawn)
		t.eq(r:onDied(1, true, 10), nil)
		t.eq(r:scheduledAt(1), nil)
		t.eq(#r:due(10 + DELAY * 4), 0)
	end)

	t.test("mort hors match (hub, Training, file) : réapparition après OutOfMatchDelay, une seule fois", function()
		local r = Respawn.new(Pvp.Respawn)
		t.eq(r:onDied(1, false, 10), 10 + DELAY)
		t.eq(#r:due(10 + DELAY - DT), 0, "pas avant le délai")
		local due = r:due(10 + DELAY)
		t.eq(#due, 1)
		t.eq(due[1], 1)
		t.ok(r:isPending(1), "devient une demande en cours")
		t.eq(#r:due(10 + DELAY + DT), 0, "une seule fois")
		t.eq(r:onDied(1, false, 10 + DELAY + DT), nil, "mort pendant une réapparition en cours : rien de plus")
	end)

	t.test(
		"une demande immédiate annule l'échéance programmée ; échec -> nouvel essai ; départ -> oublié",
		function()
			local r = Respawn.new(Pvp.Respawn)
			r:onDied(1, false, 0)
			t.ok(r:request(1))
			t.eq(r:scheduledAt(1), nil, "échéance annulée")
			t.eq(#r:due(DELAY * 2), 0)
			r:failed(1, 5)
			t.ok(not r:isPending(1))
			t.eq(r:scheduledAt(1), 5 + DELAY, "nouvel essai programmé")
			r:forget(1)
			t.eq(r:scheduledAt(1), nil)
			t.eq(#r:due(DELAY * 10), 0)
		end
	)

	t.test(
		"S-07 : KO en round : une seule réapparition, à RoundEnd + RoundEndAnnounce, mort lue avant reset",
		function()
			local clock = { now = 0 }
			local respawner = Respawn.new(Pvp.Respawn)
			local world = newWorld(respawner, clock)
			local registry = Registry.new()
			local flow = MatchFlow.new({
				matchId = "m1",
				mode = "Duel",
				arenaId = "A1",
				players = { { userId = 1, name = "1" }, { userId = 2, name = "2" } },
			}, rules(), 0)
			registry:add(flow)
			flow:markReady(1)
			flow:markReady(2)
			local api = { KO = newSignal(), DamageDealt = newSignal() }
			CombatLink.connect(api, function(p)
				return if type(p) == "table" then p.UserId else nil
			end, {
				onKO = function(victimId: number, killerId: number?)
					registry:routeKO(victimId, killerId, clock.now)
				end,
				onDamage = function() end,
			})
			local probe = {
				hp = function(): number
					return Pvp.World.HalfFactor
				end,
			}
			local function advance(seconds: number)
				local target = clock.now + seconds
				while clock.now < target - 1e-9 do
					clock.now = math.min(clock.now + DT, target)
					Executor.stepAll(registry, clock.now, probe, world.api)
				end
			end
			advance(Pvp.Arenas.Preparation + DT)
			t.eq(flow.phase, "Fighting")
			local resets = #world.calls
			-- KO de 2 : le corps meurt (mort physique) ; la mort en match n'est pas programmée hors match.
			world.dead[2] = true
			api.KO:Fire({ UserId = 2 }, { UserId = 1 })
			t.eq(#world.calls, resets, "contrat 2 : rien n'est exécuté dans l'abonné du signal KO")
			t.eq(respawner:onDied(2, registry:matchOf(2) ~= nil, clock.now), nil)
			advance(DT)
			t.eq(flow.phase, "RoundEnd")
			local roundEndAt = clock.now
			advance(duel.RoundEndAnnounce + Pvp.Arenas.Preparation + DELAY)
			t.eq(world.loads[2], 1, "une seule réapparition (LoadCharacter)")
			t.eq(world.loadAt[2], roundEndAt + duel.RoundEndAnnounce, "à RoundEnd + RoundEndAnnounce")
			t.eq(world.loads[1], nil, "le vivant n'est pas rechargé")
			t.eq(#respawner:due(clock.now), 0, "aucune réapparition automatique en plus")
			local placed2 = 0
			for _, c in world.calls do
				if c.name == "placeInArena" and c.id == 2 then
					placed2 += 1
				end
			end
			t.eq(placed2, 0, "le corps mort n'est pas déplacé (placé à son CharacterAdded)")
		end
	)
end
