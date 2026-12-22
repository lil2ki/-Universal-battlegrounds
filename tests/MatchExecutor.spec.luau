--!strict
-- T-011, revue AG-10 et décision AG-00 du 20/12/2026 : exécution protégée des commandes (Match/Executor).
-- S-01 : une erreur sur un joueur ne fait perdre ni les autres joueurs, ni les autres matchs, ni leurs arènes.
-- S-04 : capacités coupées (ClearAbilities) avant le gel de fin de match ; gel compté avec le motif MatchFreeze.
-- S-07 : état de mort lu avant resetCombatant ; mort -> réapparition, vivant -> placement.
-- Le monde Roblox est remplacé par une doublure qui journalise les appels et peut lever des erreurs.
local Executor = require("../src/shared/Match/Executor")
local Fighters = require("../src/shared/Config/Fighters")
local MatchFlow = require("../src/shared/Match/MatchFlow")
local Matchmaker = require("../src/shared/Match/Matchmaker")
local Mvp = require("../src/shared/Config/Mvp")
local PinCounter = require("../src/shared/Fighters/PinCounter")
local Pvp = require("../src/shared/Config/Pvp")
local Registry = require("../src/shared/Match/Registry")

local DT = Pvp.Discs.PollInterval * Pvp.World.HalfFactor * Pvp.World.HalfFactor
local duel = Pvp.Modes.Duel
local REASONS = Fighters.Tech.PinReasons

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

local function newFlow(matchId: string, arenaId: string, a: number, b: number, now: number): any
	return MatchFlow.new({
		matchId = matchId,
		mode = "Duel",
		arenaId = arenaId,
		players = {
			{ userId = a, name = tostring(a) },
			{ userId = b, name = tostring(b) },
		},
	}, rules(), now)
end

local SIMPLE = {
	"fire",
	"setCombat",
	"setFrozen",
	"clearAbilities",
	"resetCombatant",
	"respawn",
	"leaveMatch",
	"placeInHub",
	"detach",
}

-- Doublure du monde : journal ordonné des appels. `fails[nom](id)` vrai : la primitive lève une erreur.
-- `hooks[nom](id, valeur)` : effet supplémentaire (ex. compteur d'épinglage).
local function newWorld(mm: any?): any
	local w = { calls = {}, fails = {}, hooks = {}, dead = {}, warnings = {}, released = {} }
	local function enter(name: string, id: any, value: any)
		local fail = w.fails[name]
		if fail and fail(id) then
			error("panne simulée : " .. name .. " " .. tostring(id))
		end
		table.insert(w.calls, { name = name, id = id, value = value })
		local hook = w.hooks[name]
		if hook then
			hook(id, value)
		end
	end
	local api: any = {}
	for _, name in SIMPLE do
		api[name] = function(userId: number, value: any)
			enter(name, userId, value)
		end
	end
	function api.isDead(userId: number): boolean
		enter("isDead", userId, nil)
		return w.dead[userId] == true
	end
	function api.placeInArena(flow: any, userId: number)
		enter("placeInArena", userId, flow.matchId)
	end
	function api.ceremony(_flow: any, command: any)
		enter("ceremony", command.mvpUserId, nil)
	end
	function api.log(record: any)
		enter("log", record.matchId, record)
	end
	function api.release(arenaId: string)
		enter("release", arenaId, nil)
		table.insert(w.released, arenaId)
		if mm then
			mm:releaseArena(arenaId)
		end
	end
	function api.warn(message: string)
		table.insert(w.warnings, message)
	end
	w.api = api
	function w.count(name: string, id: any?): number
		local n = 0
		for _, c in w.calls do
			if c.name == name and (id == nil or c.id == id) then
				n += 1
			end
		end
		return n
	end
	function w.first(name: string, id: any?): number?
		for i, c in w.calls do
			if c.name == name and (id == nil or c.id == id) then
				return i
			end
		end
		return nil
	end
	function w.last(name: string, id: any?): number?
		local found = nil
		for i, c in w.calls do
			if c.name == name and (id == nil or c.id == id) then
				found = i
			end
		end
		return found
	end
	return w
end

local PROBE = {
	hp = function(): number
		return Pvp.World.HalfFactor
	end,
}

-- Deux matchs (1 contre 2 en A1, 3 contre 4 en A2) menés ensemble jusqu'à leur fin : 1 et 3 gagnent par KO.
-- Les arènes sont réservées dans un vrai Matchmaker ; la doublure les libère.
local function twoMatches(): (any, any, any)
	local mm = Matchmaker.new({}, Pvp)
	mm:pool():reserve({ "A1" }, "m1")
	mm:pool():reserve({ "A2" }, "m2")
	local registry = Registry.new()
	registry:add(newFlow("m1", "A1", 1, 2, 0))
	registry:add(newFlow("m2", "A2", 3, 4, 0))
	for id = 1, 4 do
		registry:matchOf(id):markReady(id)
	end
	return mm, registry, newWorld(mm)
end

local function drive(registry: any, world: any, from: number, to: number, probe: any?): (number, number)
	local t, errors = from, 0
	while t < to - 1e-9 do
		t = math.min(t + DT, to)
		errors += Executor.stepAll(registry, t, probe or PROBE, world.api)
	end
	return t, errors
end

-- Joue les deux matchs jusqu'au retour au hub (KO de 2 et de 4 à chaque round).
local function playToEnd(registry: any, world: any): number
	local t, errors = drive(registry, world, 0, Pvp.Arenas.Preparation + DT)
	for _ = 1, duel.RoundsToWin do
		registry:routeKO(2, 1, t)
		registry:routeKO(4, 3, t)
		local more
		t, more = drive(registry, world, t, t + duel.RoundEndAnnounce + Pvp.Arenas.Preparation + DT)
		errors += more
	end
	local _, more = drive(registry, world, t, t + Mvp.Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration + DT)
	return errors + more
end

return function(t)
	t.test(
		"S-01 : retour au hub du joueur 1 en erreur : les deux arènes libérées, les autres joueurs renvoyés",
		function()
			local mm, registry, world = twoMatches()
			world.fails.placeInHub = function(id)
				return id == 1
			end
			local errors = playToEnd(registry, world)
			t.ok(errors >= 1, "erreur constatée")
			t.ok(#world.warnings >= 1, "erreur journalisée")
			t.eq(#world.released, 2, "deux libérations")
			t.ok(mm:pool():isFree("A1") and mm:pool():isFree("A2"), "A1 et A2 libres")
			for id = 2, 4 do
				t.eq(world.count("placeInHub", id), 1, "joueur " .. id .. " renvoyé au hub")
			end
			for id = 1, 4 do
				t.eq(world.count("detach", id), 1, "joueur " .. id .. " détaché")
				t.eq(world.count("setFrozen", id) > 0, true, "gel géré pour " .. id)
			end
			t.eq(registry:count(), 0, "matchs retirés du registre")
			t.eq(registry:matchOf(1), nil)
		end
	)

	t.test("S-01 : toutes les primitives du joueur 1 en panne : rien d'autre n'est perdu", function()
		local mm, registry, world = twoMatches()
		for _, name in SIMPLE do
			world.fails[name] = function(id)
				return id == 1
			end
		end
		world.fails.isDead = world.fails.fire
		world.fails.placeInArena = world.fails.fire
		local errors = playToEnd(registry, world)
		t.ok(errors > 0)
		t.ok(mm:pool():isFree("A1") and mm:pool():isFree("A2"), "arènes libérées")
		t.eq(world.count("placeInHub", 2), 1, "joueur 2 renvoyé au hub")
		t.eq(world.count("detach", 2), 1)
		t.eq(world.count("respawn", 1), 0, "aucune action réussie sur 1")
		t.eq(registry:count(), 0)
		-- les évènements de résultats arrivent aux autres joueurs
		local results = 0
		for _, c in world.calls do
			if c.name == "fire" and c.value.type == "Results" then
				results += 1
			end
		end
		t.eq(results, 3, "Results pour 2, 3 et 4")
	end)

	t.test("S-01 : le pas d'un match en erreur est isolé, l'autre match avance", function()
		local _, registry, world = twoMatches()
		local broken = true
		local function probeFor(flow: any): any
			if flow.matchId == "m1" and broken then
				error("sonde en panne")
			end
			return PROBE
		end
		local errors = Executor.stepAll(registry, DT, probeFor, world.api)
		t.ok(errors >= 1, "erreur comptée")
		t.ok(#world.warnings >= 1, "erreur journalisée")
		t.eq(registry:get("m1").phase, "Loading", "m1 n'a pas avancé")
		t.eq(registry:get("m2").phase, "Preparation", "m2 a avancé")
		broken = false
		Executor.stepAll(registry, DT * 2, probeFor, world.api)
		t.eq(registry:get("m1").phase, "Preparation", "m1 reprend au pas suivant")
	end)

	t.test("S-01 : une commande en erreur n'empêche pas les suivantes ; Release toujours en dernier", function()
		local world = newWorld()
		local flow = newFlow("m1", "A1", 1, 2, 0)
		world.fails.setCombat = function()
			return true
		end
		local errors = Executor.run(flow, {
			{ kind = "Release", arenaId = "A1" },
			{ kind = "Combat", enabled = true },
			{ kind = "Freeze", frozen = false },
			{ kind = "Event", to = { 1, 2 }, payload = { type = "RoundStart" } },
		}, world.api)
		t.eq(errors, 2, "deux setCombat en erreur")
		t.eq(world.count("setFrozen"), 2, "gel rendu aux deux")
		t.eq(world.count("fire"), 2, "évènement aux deux")
		t.eq(world.last("release"), #world.calls, "Release exécuté en dernier")
		t.ok((world.first("fire") :: number) < (world.first("release") :: number))
	end)

	t.test("S-01 : commande mal formée ou inconnue : journalisée, les suivantes et Release exécutés", function()
		local world = newWorld()
		local flow = newFlow("m1", "A1", 1, 2, 0)
		local errors = Executor.run(flow, {
			{ kind = "Event", payload = { type = "Score" } }, -- sans destinataires
			{ kind = "ReturnToHub" }, -- sans userIds
			{ kind = "Inconnue" },
			{ kind = "ReturnToHub", userIds = { 1, 2 } },
			{ kind = "Release", arenaId = "A1" },
		}, world.api)
		t.eq(errors, 3, "trois erreurs journalisées")
		t.eq(#world.warnings, 3)
		t.eq(world.count("detach"), 2, "le retour suivant a lieu")
		t.eq(world.count("placeInHub"), 2)
		t.eq(world.count("release"), 1, "arène libérée")
	end)

	t.test(
		"S-07 : début de round : mort lue avant resetCombatant ; mort -> réapparition, vivant -> placé",
		function()
			local world = newWorld()
			local flow = newFlow("m1", "A1", 1, 2, 0)
			world.dead[2] = true
			Executor.run(flow, { { kind = "ResetRound", round = 2, userIds = { 1, 2 } } }, world.api)
			for id = 1, 2 do
				local dead = world.first("isDead", id) :: number
				local reset = world.first("resetCombatant", id) :: number
				t.ok(dead < (world.first("clearAbilities", id) :: number), "mort lue avant clearFor (" .. id .. ")")
				t.ok(dead < reset, "mort lue avant resetCombatant (" .. id .. ")")
			end
			t.eq(world.count("respawn", 2), 1, "2 réapparaît")
			t.eq(world.count("placeInArena", 2), 0, "corps mort non déplacé")
			t.eq(world.count("placeInArena", 1), 1, "1 replacé")
			t.eq(world.count("respawn", 1), 0)
			t.ok((world.first("resetCombatant", 2) :: number) < (world.first("respawn", 2) :: number))
		end
	)

	t.test(
		"S-07 : retour au hub : détachement d'abord, mort lue avant resetCombatant, état illisible = réapparition",
		function()
			local world = newWorld()
			local flow = newFlow("m1", "A1", 1, 2, 0)
			world.dead[1] = true
			Executor.run(flow, { { kind = "ReturnToHub", userIds = { 1, 2 } } }, world.api)
			t.ok((world.last("detach") :: number) < (world.first("setFrozen") :: number), "détachés avant tout")
			t.eq(world.count("respawn", 1), 1)
			t.eq(world.count("placeInHub", 1), 0)
			t.eq(world.count("placeInHub", 2), 1)
			for id = 1, 2 do
				t.ok((world.first("isDead", id) :: number) < (world.first("resetCombatant", id) :: number))
				t.eq(world.count("leaveMatch", id), 1, "attributs effacés")
				t.eq(world.count("clearAbilities", id), 1, "capacités coupées")
			end
			local broken = newWorld()
			broken.fails.isDead = function()
				return true
			end
			Executor.run(flow, { { kind = "Remove", userId = 2, reason = "load_timeout" } }, broken.api)
			t.eq(broken.count("detach", 2), 1)
			t.eq(broken.count("respawn", 2), 1, "état illisible : réapparition (toujours au hub)")
		end
	)

	t.test("S-04 : fin de match : ClearAbilities (présents) émis avant le gel", function()
		for _, forfeit in { false, true } do
			local flow = newFlow("m1", "A1", 1, 2, 0)
			flow:markReady(1)
			flow:markReady(2)
			local probe = PROBE
			flow:step(0, probe)
			flow:step(Pvp.Arenas.Preparation, probe)
			local out
			if forfeit then
				flow:onLeave(2)
				out = flow:step(Pvp.Arenas.Preparation + DT, probe)
			else
				flow:onKO(2, 1, Pvp.Arenas.Preparation)
				flow:step(Pvp.Arenas.Preparation + DT, probe)
				local at = Pvp.Arenas.Preparation + DT + duel.RoundEndAnnounce
				flow:step(at, probe)
				flow:step(at + Pvp.Arenas.Preparation, probe)
				flow:onKO(2, 1, at + Pvp.Arenas.Preparation)
				flow:step(at + Pvp.Arenas.Preparation + DT, probe)
				out = flow:step(at + Pvp.Arenas.Preparation + DT + duel.RoundEndAnnounce, probe)
			end
			t.ok(flow.ended, "match terminé")
			local clear, freeze
			for i, c in out do
				if c.kind == "ClearAbilities" then
					clear = clear or i
				elseif c.kind == "Freeze" and c.frozen then
					freeze = freeze or i
				end
			end
			t.ok(clear ~= nil and freeze ~= nil and clear < freeze, "ClearAbilities avant Freeze")
			local ids = out[clear :: number].userIds
			t.eq(#ids, if forfeit then 1 else 2, "présents seulement")
			t.eq(ids[1], 1)
		end
	end)

	t.test(
		"S-04 : capacité en cours à la fin du match : coupée, puis gel MatchFreeze seul jusqu'au retour",
		function()
			local applied = {}
			local counter = PinCounter.new({
				apply = function(key, pinned)
					table.insert(applied, { key = key, pinned = pinned })
				end,
				reasons = REASONS,
			})
			local world = newWorld()
			world.hooks.setFrozen = function(id, value)
				if value then
					counter:acquire(id, REASONS.MatchFreeze)
				else
					counter:release(id, REASONS.MatchFreeze)
				end
			end
			world.hooks.clearAbilities = function(id)
				counter:release(id, REASONS.FighterPin) -- FighterService.clearFor rend l'épinglage de la capacité
			end
			local registry = Registry.new()
			local flow = newFlow("m1", "A1", 1, 2, 0)
			registry:add(flow)
			flow:markReady(1)
			flow:markReady(2)
			local now = drive(registry, world, 0, Pvp.Arenas.Preparation + DT)
			t.eq(flow.phase, "Fighting")
			t.ok(not counter:isPinned(1), "dégelé pendant le combat")
			for _ = 1, duel.RoundsToWin do
				counter:acquire(1, REASONS.FighterPin) -- Grappin de 1 en cours au moment du KO
				registry:routeKO(2, 1, now)
				now = drive(registry, world, now, now + DT)
				now = drive(registry, world, now, now + duel.RoundEndAnnounce + Pvp.Arenas.Preparation)
			end
			t.eq(flow.phase, "MvpCeremony")
			t.eq(counter:count(1, REASONS.FighterPin), 0, "capacité coupée avant la cérémonie")
			t.eq(counter:count(1, REASONS.MatchFreeze), 1, "gel du match tenu")
			t.ok(counter:isPinned(1) and counter:isPinned(2), "les deux figés pendant la cérémonie")
			drive(registry, world, now, now + Mvp.Ceremony.MaxDuration + Pvp.Flow.EndScreenDuration + DT)
			t.eq(flow.phase, "Done")
			t.ok(not counter:isPinned(1) and not counter:isPinned(2), "dégelés au retour")
			t.eq(applied[#applied].pinned, false, "dernier effet : désancrage")
		end
	)
end
