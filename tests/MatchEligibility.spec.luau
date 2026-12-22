--!strict
-- T-011, AG-09 AN-06 et revue AG-10 S-08 (règles tranchées par AG-00 le 20/12/2026) :
--   * pour s'inscrire sur un disque, le joueur doit être en état Neutre (CdCF 10.9, FON-PVP-001 E1) ;
--   * un inscrit qui n'est plus vivant (mort ou en apparition) pendant plus de ExitDelay est désinscrit ;
--   * au lancement, un inscrit qui n'est pas vivant est exclu (rien n'est lancé, aucune arène réservée).
local Matchmaker = require("../src/shared/Match/Matchmaker")
local Pvp = require("../src/shared/Config/Pvp")
local Survey = require("../src/shared/Match/Survey")

local POLL = Pvp.Discs.PollInterval
local DISCS = { { id = "Duel1", mode = "Duel" } }

local function status(over: { [string]: any }): (boolean, boolean)
	local input = {
		inMatch = false,
		hasCharacter = true,
		health = 100,
		state = "Neutral",
		combatReady = true,
		respawning = false,
	}
	for k, v in over do
		input[k] = v
	end
	if over.noState then
		input.state = nil -- état inconnu (une clé à nil ne peut pas s'écrire dans un littéral)
	end
	return Survey.status(input :: any)
end

local function find(events: { any }, kind: string): any
	for _, e in events do
		if e.type == kind then
			return e
		end
	end
	return nil
end

-- Relevés successifs de t0 à t1 inclus ; `alive` et `eligible` fixes. Renvoie tous les évènements.
local function stand(mm: any, userId: number, t0: number, t1: number, eligible: boolean, alive: boolean): { any }
	local all = {}
	local t = t0
	while t <= t1 + 1e-9 do
		for _, e in mm:observe(userId, "Duel1", t, eligible, alive) do
			table.insert(all, e)
		end
		t += POLL
	end
	return all
end

-- Deux joueurs inscrits sur Duel1 : décompte lancé. Renvoie le Matchmaker et l'heure du dernier relevé.
local function countdown(): (any, number)
	local mm = Matchmaker.new(DISCS, Pvp)
	stand(mm, 1, 0, Pvp.Discs.EnterDelay, true, true)
	stand(mm, 2, 0, Pvp.Discs.EnterDelay, true, true)
	assert(mm:view("Duel1").state == "Countdown", "décompte attendu")
	return mm, Pvp.Discs.EnterDelay
end

return function(t)
	t.test("AN-06 : seul l'état Neutre permet l'inscription ; vivant reste vrai hors Neutre", function()
		local eligible, alive = status({})
		t.ok(eligible and alive, "Neutre")
		for _, state in { "Stunned", "Blocking", "AttackActive", "AttackRecovery", "Dashing", "Ragdoll", "Cinematic" } do
			local e, a = status({ state = state })
			t.ok(not e, state .. " : non éligible")
			t.ok(a, state .. " : vivant")
		end
		for _, state in { "Dead", "Spawning" } do
			local e, a = status({ state = state })
			t.ok(not e and not a, state .. " : ni éligible ni vivant")
		end
	end)

	t.test(
		"AN-06 / S-08 : PV à 0, sans personnage, réapparition en cours : pas vivant ; en match : non éligible",
		function()
			for _, over in { { health = 0 }, { hasCharacter = false }, { respawning = true } } do
				local e, a = status(over)
				t.ok(not e and not a)
			end
			local e, a = status({ inMatch = true })
			t.ok(not e and a, "en match : vivant, non éligible")
			local e2, a2 = status({ combatReady = true, noState = true })
			t.ok(not e2 and a2, "état inconnu avec CombatApi : non éligible")
			local e3 = status({ combatReady = false, noState = true })
			t.ok(e3, "sans CombatApi (T-009 absent) : vivant suffit")
		end
	)

	t.test(
		"AN-06 : un joueur étourdi sur le disque n'est pas inscrit (NotReady), puis l'est une fois Neutre",
		function()
			local mm = Matchmaker.new(DISCS, Pvp)
			local events = stand(mm, 1, 0, Pvp.Discs.EnterDelay * 2, false, true)
			t.ok(find(events, "NotReady") ~= nil, "message")
			t.eq(find(events, "Registered"), nil)
			local later = stand(mm, 1, Pvp.Discs.EnterDelay * 2 + POLL, Pvp.Discs.EnterDelay * 4, true, true)
			t.ok(find(later, "Registered") ~= nil, "inscrit une fois Neutre")
		end
	)

	t.test("S-08 : un inscrit qui n'est plus vivant plus de ExitDelay est désinscrit (motif not_ready)", function()
		local mm = Matchmaker.new(DISCS, Pvp)
		stand(mm, 1, 0, Pvp.Discs.EnterDelay, true, true)
		t.eq(mm:queuedDisc(1), "Duel1")
		local base = 1
		local events = stand(mm, 1, base, base + Pvp.Discs.ExitDelay, false, false)
		t.eq(find(events, "Unregistered"), nil, "pas avant ExitDelay")
		for _, e in mm:observe(1, "Duel1", base + Pvp.Discs.ExitDelay + POLL, false, false) do
			table.insert(events, e)
		end
		local gone = find(events, "Unregistered")
		t.ok(gone ~= nil, "désinscrit")
		t.eq(gone.reason, "not_ready")
		t.eq(mm:queuedDisc(1), nil)
		t.eq(mm:view("Duel1").state, "Free")
	end)

	t.test(
		"S-08 : un inscrit étourdi ou qui bloque (vivant, non Neutre) reste inscrit ; bref passage à 0 PV toléré",
		function()
			local mm = Matchmaker.new(DISCS, Pvp)
			stand(mm, 1, 0, Pvp.Discs.EnterDelay, true, true)
			stand(mm, 1, 1, 1 + Pvp.Discs.ExitDelay * 4, false, true)
			t.eq(mm:queuedDisc(1), "Duel1", "vivant, non Neutre : toujours inscrit")
			local t0 = 1 + Pvp.Discs.ExitDelay * 4 + POLL
			mm:observe(1, "Duel1", t0, false, false)
			mm:observe(1, "Duel1", t0 + POLL, false, false)
			mm:observe(1, "Duel1", t0 + POLL * 2, true, true)
			mm:observe(1, "Duel1", t0 + POLL * 3, false, false)
			mm:observe(1, "Duel1", t0 + POLL * 4, false, false)
			t.eq(mm:queuedDisc(1), "Duel1", "jamais plus de ExitDelay d'affilée")
		end
	)

	t.test("S-08 (essai E6) : inscrit mort juste avant la fin du décompte : exclu, rien n'est lancé", function()
		local mm, last = countdown()
		local endsAt = mm:view("Duel1").countdownEnd
		mm:observe(1, "Duel1", endsAt - POLL, true, true)
		mm:observe(2, "Duel1", endsAt - POLL, false, false) -- mort depuis moins de ExitDelay
		t.ok(last < endsAt)
		local events = mm:step(endsAt)
		t.eq(find(events, "Launch"), nil, "pas de lancement")
		local gone = find(events, "Unregistered")
		t.ok(gone ~= nil and gone.userId == 2 and gone.reason == "not_ready", "joueur 2 exclu")
		t.eq(mm:queuedDisc(1), "Duel1", "joueur 1 toujours inscrit")
		t.eq(mm:view("Duel1").state, "Waiting")
		t.eq(mm:view("Duel1").count, 1)
		t.eq(
			mm:pool():freeCount(Pvp.Modes.Duel.CompatibleArenas),
			#Pvp.Modes.Duel.CompatibleArenas,
			"aucune arène prise"
		)
		t.eq(find(mm:step(endsAt + POLL), "Launch"), nil, "rien plus tard non plus")
	end)

	t.test("S-08 : tous vivants à la fin du décompte : lancement normal", function()
		local mm = countdown()
		local endsAt = mm:view("Duel1").countdownEnd
		mm:observe(1, "Duel1", endsAt - POLL, true, true)
		mm:observe(2, "Duel1", endsAt - POLL, false, true) -- étourdi mais vivant
		local launch = find(mm:step(endsAt), "Launch")
		t.ok(launch ~= nil, "lancé")
		t.eq(#launch.userIds, 2)
	end)

	t.test(
		"S-08 : en attente d'arène, un inscrit mort est exclu au lancement (arène libérée entre-temps)",
		function()
			local mm = countdown()
			for _, arenaId in Pvp.Modes.Duel.CompatibleArenas do
				mm:pool():reserve({ arenaId }, "occupée-" .. arenaId)
			end
			local endsAt = mm:view("Duel1").countdownEnd
			mm:step(endsAt)
			t.eq(mm:view("Duel1").state, "ArenaWait")
			mm:observe(2, "Duel1", endsAt + POLL, false, false)
			mm:releaseArena(Pvp.Modes.Duel.CompatibleArenas[1])
			local events = mm:step(endsAt + POLL)
			t.eq(find(events, "Launch"), nil)
			t.ok(find(events, "Unregistered") ~= nil)
			t.ok(mm:pool():isFree(Pvp.Modes.Duel.CompatibleArenas[1]), "arène libérée restée libre")
			t.eq(mm:view("Duel1").queuePos, nil, "retiré de la file d'attente d'arène")
		end
	)
end
