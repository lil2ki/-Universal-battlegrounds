--!strict
-- Revue AG-10 (T-005) : le limiteur client garantit qu'un client légitime ne déclenche jamais les limites serveur,
-- même avec une gigue réseau <= Config.Net.ClientThrottle.JitterAllowance (RG-ADM-05, ENF-SEC-002).
local ClientThrottle = require("../src/shared/Net/ClientThrottle")
local RateLimiter = require("../src/shared/Net/RateLimiter")
local Remotes = require("../src/shared/Net/Remotes")
local NetConfig = require("../src/shared/Config/Net")
local CombatConfig = require("../src/shared/Config/Combat")

local FRAME = 1 / 60
local DURATION = 10
local BASE_LATENCY = 0.2

local function toServerNames(): { string }
	local names = {}
	for _, def in Remotes.list do
		if def.direction == "ToServer" then
			table.insert(names, def.name)
		end
	end
	table.sort(names)
	return names
end

-- Générateur pseudo-aléatoire déterministe (reproductible).
local function lcg(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
end

-- Le client tente d'envoyer `names` (tour à tour) à chaque frame pendant DURATION. Les envois acceptés arrivent
-- au serveur dans l'ordre (RemoteEvent fiable et ordonné), avec une gigue dans [0, J]. Le serveur applique les
-- mêmes seaux que Net/Guard (global puis Remote). Retourne (envoyés, refusés par le serveur).
local function simulate(names: { string }, jitterAt: (number) -> number): (number, number)
	local client = ClientThrottle.new(Remotes.list, NetConfig)
	local serverGlobal = RateLimiter.new(NetConfig.Global)
	local serverLimiters = {}
	for _, name in names do
		serverLimiters[name] = RateLimiter.new(NetConfig.RateLimits[name])
	end

	local arrivals = {}
	local lastArrival = -math.huge
	local frame = 0
	local now = 0
	while now < DURATION do
		local name = names[(frame % #names) + 1]
		if client:allow(name, now) then
			local arrival = math.max(lastArrival, now + BASE_LATENCY + jitterAt(now))
			lastArrival = arrival
			table.insert(arrivals, { at = arrival, name = name })
		end
		frame += 1
		now = frame * FRAME
	end

	local rejected = 0
	for _, a in arrivals do
		local ok = serverGlobal:allow("p", a.at)
		if ok then
			ok = serverLimiters[a.name]:allow("p", a.at)
		end
		if not ok then
			rejected += 1
		end
	end
	return #arrivals, rejected
end

return function(t)
	local J = NetConfig.ClientThrottle.JitterAllowance

	t.test("chaque limite client est utilisable (rafale >= 1) et sous la limite serveur", function()
		for name, limit in NetConfig.RateLimits do
			local c = ClientThrottle.derive(limit, NetConfig.ClientThrottle)
			t.ok(c.Capacity >= 1, name .. " : rafale client nulle")
			t.ok(c.Capacity <= limit.Capacity and c.RefillPerSecond <= limit.RefillPerSecond, name)
		end
	end)

	t.test("spam maximal d'un seul Remote, gigue aléatoire : aucun refus serveur", function()
		for _, name in toServerNames() do
			local rand = lcg(#name)
			local sent, rejected = simulate({ name }, function()
				return rand() * J
			end)
			t.ok(sent > 0, name .. " : rien envoyé")
			t.eq(rejected, 0, name .. " : refus serveur sur " .. sent .. " envois")
		end
	end)

	t.test("spam maximal d'un seul Remote, gigue pire cas (retard puis rattrapage) : aucun refus", function()
		for _, name in toServerNames() do
			local sent, rejected = simulate({ name }, function(now)
				-- Paquets retardés de J pendant une fenêtre, puis plus aucun retard : arrivées groupées.
				return if now % 2 < 1 then J else 0
			end)
			t.eq(rejected, 0, name .. " : refus serveur sur " .. sent .. " envois")
		end
	end)

	t.test("spam de tous les Remotes à la fois (plafond global sollicité) : aucun refus serveur", function()
		local rand = lcg(42)
		local _, rejected = simulate(toServerNames(), function()
			return rand() * J
		end)
		t.eq(rejected, 0, "aléatoire")
		local _, rejectedWorst = simulate(toServerNames(), function(now)
			return if now % 2 < 1 then J else 0
		end)
		t.eq(rejectedWorst, 0, "pire cas")
	end)

	t.test("combo M1 légitime à cadence max avec 3 cibles par coup : jamais bridé côté client", function()
		local client = ClientThrottle.new(Remotes.list, NetConfig)
		local m1 = CombatConfig.M1
		local hitInterval = m1.Startup + m1.Active + m1.Recovery
		local now = 0
		local refused = 0
		while now < DURATION do
			for _ = 1, #m1.Damage do
				if not client:allow("CombatM1", now) then
					refused += 1
				end
				for _ = 1, m1.MaxTargets do
					if not client:allow("CombatHitClaim", now + m1.Startup) then
						refused += 1
					end
				end
				now += hitInterval
			end
			now += m1.EndLag
		end
		t.eq(refused, 0, "envois légitimes bridés")
	end)

	t.test("un Remote inconnu ou ToClient n'est jamais autorisé par le limiteur client", function()
		local client = ClientThrottle.new(Remotes.list, NetConfig)
		t.eq(client:allow("ProfileSync", 0), false)
		t.eq(client:allow("GiveMoney", 0), false)
	end)
end
