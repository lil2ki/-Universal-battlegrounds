--!strict
-- T-011 critère 2 : présence sur disque, file et compte à rebours (FON-PVP-001, FON-PVP-002).
local Matchmaker = require("../src/shared/Match/Matchmaker")
local Pvp = require("../src/shared/Config/Pvp")

local DISCS = {
	{ id = "Duel1", mode = "Duel" },
	{ id = "Duel2", mode = "Duel" },
	{ id = "Duel3", mode = "Duel" },
	{ id = "Ranked1", mode = "Ranked" },
}
local POLL = Pvp.Discs.PollInterval

local function new()
	return Matchmaker.new(DISCS, Pvp)
end

local function types(events: { any }): string
	local out = {}
	for _, e in events do
		table.insert(out, e.type)
	end
	return table.concat(out, ",")
end

-- Relevés successifs d'un joueur sur un disque, de t0 à t1 inclus, toutes les POLL secondes.
local function stand(mm: any, userId: number, discId: string?, t0: number, t1: number): { any }
	local all = {}
	local t = t0
	while t <= t1 + 1e-9 do
		for _, e in mm:observe(userId, discId, t, true) do
			table.insert(all, e)
		end
		t += POLL
	end
	return all
end

local function find(events: { any }, kind: string): any
	for _, e in events do
		if e.type == kind then
			return e
		end
	end
	return nil
end

return function(t)
	t.test("CA-PVP-001-1 : traverser le disque en moins de EnterDelay n'inscrit pas", function()
		local mm = new()
		local events = stand(mm, 1, "Duel1", 0.1, 0.1 + Pvp.Discs.EnterDelay - POLL)
		for _, e in mm:observe(1, nil, 0.1 + Pvp.Discs.EnterDelay, true) do
			table.insert(events, e)
		end
		t.eq(find(events, "Registered"), nil)
		t.eq(mm:view("Duel1").count, 0)
	end)

	t.test("CA-PVP-001-2 : rester EnterDelay sur le disque inscrit le joueur (1/2, Waiting)", function()
		local mm = new()
		local events = stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		t.ok(find(events, "Registered") ~= nil, "inscrit")
		local view = mm:view("Duel1")
		t.eq(view.state, "Waiting")
		t.eq(view.count, 1)
		t.eq(view.max, Pvp.Modes.Duel.MaxPlayers)
		t.eq(mm:queuedDisc(1), "Duel1")
	end)

	t.test("un relevé hors du disque remet à zéro la présence", function()
		local mm = new()
		mm:observe(1, "Duel1", 0, true)
		mm:observe(1, nil, POLL, true)
		local events = stand(mm, 1, "Duel1", POLL * 2, POLL * 2 + Pvp.Discs.EnterDelay - POLL)
		t.eq(find(events, "Registered"), nil)
	end)

	t.test("second inscrit : compte à rebours, fin diffusée en horloge serveur", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		local events = stand(mm, 2, "Duel1", 1, 1 + Pvp.Discs.EnterDelay)
		local started = find(events, "CountdownStarted")
		t.ok(started ~= nil, "décompte")
		t.eq(started.endsAt, 1 + Pvp.Discs.EnterDelay + Pvp.Modes.Duel.Countdown)
		t.eq(mm:view("Duel1").state, "Countdown")
		t.eq(mm:view("Duel1").countdownEnd, started.endsAt)
	end)

	t.test("sortie : désinscription après plus de ExitDelay hors du disque ; annulation du décompte", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		stand(mm, 2, "Duel1", 0, Pvp.Discs.EnterDelay)
		t.eq(mm:view("Duel1").state, "Countdown")
		local base = 2
		local events = stand(mm, 2, nil, base, base + Pvp.Discs.ExitDelay)
		t.eq(find(events, "Unregistered"), nil, "pas encore (ExitDelay exact)")
		for _, e in mm:observe(2, nil, base + Pvp.Discs.ExitDelay + POLL, true) do
			table.insert(events, e)
		end
		t.ok(find(events, "Unregistered") ~= nil, "désinscrit")
		local cancelled = find(events, "CountdownCancelled")
		t.ok(cancelled ~= nil, "décompte annulé")
		t.eq(cancelled.userIds[1], 1)
		t.eq(mm:view("Duel1").state, "Waiting")
		t.eq(mm:view("Duel1").countdownEnd, nil)
		-- le décompte annulé ne lance rien
		t.eq(find(mm:step(base + Pvp.Modes.Duel.Countdown * 2), "Launch"), nil)
	end)

	t.test("un bref passage hors du disque (<= ExitDelay) ne désinscrit pas", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		mm:observe(1, nil, 1, true)
		mm:observe(1, nil, 1 + POLL, true)
		mm:observe(1, "Duel1", 1 + POLL * 2, true)
		mm:observe(1, nil, 1 + POLL * 3, true)
		mm:observe(1, nil, 1 + POLL * 4, true)
		t.eq(mm:queuedDisc(1), "Duel1")
	end)

	t.test("déconnexion d'un inscrit : désinscription immédiate et annulation", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		stand(mm, 2, "Duel1", 0, Pvp.Discs.EnterDelay)
		local events = mm:removePlayer(1, 1)
		t.eq(types(events), "Unregistered,CountdownCancelled,DiscChanged")
		t.eq(events[1].reason, "disconnect")
		t.eq(mm:view("Duel1").count, 1)
	end)

	t.test("décompte à 0 : lancement avec arène, disque Launch puis Free", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		stand(mm, 2, "Duel1", 0, Pvp.Discs.EnterDelay)
		local endsAt = mm:view("Duel1").countdownEnd
		t.eq(find(mm:step(endsAt - POLL), "Launch"), nil, "pas avant la fin")
		local launch = find(mm:step(endsAt), "Launch")
		t.ok(launch ~= nil, "lancé")
		t.eq(launch.arenaId, Pvp.Modes.Duel.CompatibleArenas[1])
		t.eq(#launch.userIds, 2)
		t.eq(mm:view("Duel1").state, "Launch")
		t.eq(mm:queuedDisc(1), nil, "plus en file")
		mm:step(endsAt + POLL)
		t.eq(mm:view("Duel1").state, "Free")
		t.eq(mm:view("Duel1").count, 0)
	end)

	t.test("disque complet : évènement Full (message une fois), pas d'inscription", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		stand(mm, 2, "Duel1", 0, Pvp.Discs.EnterDelay)
		local events = stand(mm, 3, "Duel1", 0, Pvp.Discs.EnterDelay + POLL)
		local fulls = 0
		local firsts = 0
		for _, e in events do
			if e.type == "Full" then
				fulls += 1
				if e.first then
					firsts += 1
				end
			end
		end
		t.ok(fulls >= 2, "poussée répétée")
		t.eq(firsts, 1, "message unique")
		t.eq(mm:view("Duel1").count, 2)
	end)

	t.test("non éligible (mort, apparition, en match) : NotReady une fois, pas d'inscription", function()
		local mm = new()
		local events = {}
		local t0 = 0
		while t0 <= Pvp.Discs.EnterDelay * 2 do
			for _, e in mm:observe(1, "Duel1", t0, false) do
				table.insert(events, e)
			end
			t0 += POLL
		end
		t.eq(types(events), "NotReady")
		t.eq(mm:queuedDisc(1), nil)
	end)

	t.test("déjà en file : un second disque n'inscrit pas tant que le premier n'est pas quitté", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		local events = stand(mm, 1, "Duel2", 1, 1 + Pvp.Discs.ExitDelay)
		t.eq(find(events, "Registered"), nil)
		t.eq(mm:queuedDisc(1), "Duel1")
	end)

	t.test("disque d'un mode inactif (Ranked) : Soon, jamais d'inscription", function()
		local mm = new()
		local events = stand(mm, 1, "Ranked1", 0, Pvp.Discs.EnterDelay * 2)
		t.eq(#events, 0)
		t.eq(mm:view("Ranked1").state, "Soon")
	end)

	t.test("seul depuis LongWaitHint : conseil une seule fois, sans annulation", function()
		local mm = new()
		stand(mm, 1, "Duel1", 0, Pvp.Discs.EnterDelay)
		local at = Pvp.Discs.EnterDelay + Pvp.Discs.LongWaitHint
		t.eq(find(mm:step(at - POLL), "LongWait"), nil)
		local hint = find(mm:step(at), "LongWait")
		t.ok(hint ~= nil and hint.userId == 1, "conseil")
		t.eq(find(mm:step(at + POLL), "LongWait"), nil, "une seule fois")
		t.eq(mm:queuedDisc(1), "Duel1")
	end)
end
