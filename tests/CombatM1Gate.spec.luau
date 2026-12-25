--!strict
-- T-018 : filtre M1 du client (src/client/Controllers/Combat/M1Gate.luau, logique pure) et client honnête face au
-- serveur (Combat/Session) : alpha-gameplay.md §2.3 (buffer M1, V-02, V-04), §3.1 règles 1 et 2, V-03 (critère 7).
-- Simulation client-serveur : base de temps commune (le client lit l'horloge serveur estimée, GetServerTimeNow),
-- latence aller et retour constante, gigue uniforme à graine fixe, canaux ordonnés (RemoteEvent) dans chaque sens.
local Combat = require("../src/shared/Config/Combat")
local Session = require("../src/shared/Combat/Session")
local M1Gate = require("../src/client/Controllers/Combat/M1Gate")

local M1 = Combat.M1
local CADENCE = M1.Startup + M1.Active + M1.Recovery
local DT = 1 / 60
local EPS = 1e-6

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or EPS)
end

local function fresh(): any
	return M1Gate.new(Combat)
end

-- Appui puis envoi, comme CombatController.onM1. Retourne le plan (nil = refus local).
local function send(g: any, now: number, seq: number, state: string?): any
	local plan = M1Gate.press(g, now, state or "Neutral")
	if plan then
		M1Gate.commit(g, plan, seq)
	end
	return plan
end

-- Coup 1 envoyé à 0, appui mémorisé à 0,16 s (seq 2).
local function queued(): any
	local g = fresh()
	send(g, 0, 1)
	local plan = send(g, 0.16, 2, "AttackActive")
	assert(plan and plan.queued, "appui de 0,16 s mémorisé")
	return g
end

local function V(x: number, y: number, z: number): any
	return { X = x, Y = y, Z = z }
end

-- Client honnête (M1Gate, comme CombatController) face au serveur (Session). `opts` : latency (s, aller et retour),
-- jitter (s, gigue maximale ajoutée à chaque message), seed, dummy (mannequin devant l'attaquant), period (s entre
-- deux appuis), duration (s d'appuis). Retourne les envois, refus locaux, refus serveur par motif, points, débuts.
local function simulate(opts: any): any
	local seed = opts.seed or 1
	local function rand(): number -- générateur de Park et Miller : exact en double précision, reproductible
		seed = seed * 16807 % 2147483647
		return seed / 2147483647
	end
	local world = { now = 0, pos = { A = V(0, 0, 0) } }
	local session = Session.new({
		now = function()
			return world.now
		end,
		position = function(key)
			return world.pos[key]
		end,
		look = function()
			return V(0, 0, -1)
		end,
		info = function(key)
			return { userId = if key == "A" then 1 else 2, matchId = nil }
		end,
		lineOfSight = function()
			return true
		end,
		grounded = function()
			return true
		end,
		log = function() end,
	})
	local fighter = session:add("A")
	if opts.dummy then
		world.pos.D = V(0, 0, -3)
		session:add("D", { isDummy = true })
	end
	local result = { presses = 0, sent = 0, localRefused = 0, refused = {}, points = 0, starts = {}, hits = 0 }
	local g = M1Gate.new(Combat)
	local myState = "Neutral"
	local seq = 0

	-- File d'événements triée par instant (ordre d'insertion à instant égal).
	local queue = {}
	local function at(time: number, fn: (number) -> ())
		local index = #queue + 1
		while index > 1 and queue[index - 1].time > time do
			index -= 1
		end
		table.insert(queue, index, { time = time, fn = fn })
	end
	local lastUp, lastDown = -math.huge, -math.huge
	local function delay(): number
		return opts.latency + rand() * (opts.jitter or 0)
	end
	local function up(time: number, fn: (number) -> ())
		lastUp = math.max(time + delay(), lastUp)
		at(lastUp, fn)
	end
	local function down(time: number, fn: (number) -> ())
		lastDown = math.max(time + delay(), lastDown)
		at(lastDown, fn)
	end

	-- Serveur -> client : état répliqué, AttackStarted, IntentResult.
	session.Changed:Connect(function(key, field, value)
		if key == "A" and field == "State" then
			down(world.now, function(time)
				myState = value
				M1Gate.onState(g, value, time)
			end)
		end
	end)
	session.Fx:Connect(function(key, kind, data)
		if key == "A" and kind == "AttackStarted" then
			table.insert(result.starts, fighter.m1.lastStartAt)
			down(world.now, function()
				M1Gate.serverStarted(g, data.seq, data.step)
			end)
		end
	end)
	session.Suspicion:Connect(function(key, _category, points)
		if key == "A" then
			result.points += points
		end
	end)
	session.DamageDealt:Connect(function(attacker)
		if attacker == "A" then
			result.hits += 1
		end
	end)

	local function serverM1(s: number): (number) -> ()
		return function(time)
			world.now = time
			local ok, reason = session:intentM1("A", s)
			if not ok then
				result.refused[reason] = (result.refused[reason] or 0) + 1
				down(time, function(received)
					M1Gate.refused(g, s, received) -- CombatController.onIntentResult
				end)
			end
		end
	end

	local function press(i: number)
		local time = i * opts.period
		at(time, function()
			result.presses += 1
			local plan = M1Gate.press(g, time, myState)
			if plan == nil then
				result.localRefused += 1
			else
				seq += 1
				result.sent += 1
				up(time, serverM1(seq))
				M1Gate.commit(g, plan, seq)
			end
			if (i + 1) * opts.period < opts.duration - EPS then
				press(i + 1)
			end
		end)
	end

	local stopAt = opts.duration + opts.latency * 2 + (opts.jitter or 0) * 2 + M1.EndLag + CADENCE
	local function frame(k: number)
		local time = k * DT
		at(time, function()
			world.now = time
			session:step()
			M1Gate.update(g, time)
			if time < stopAt then
				frame(k + 1)
			end
		end)
	end

	frame(1)
	press(0)
	while #queue > 0 do
		local item = table.remove(queue, 1)
		item.fn(item.time)
	end
	result.minGap = math.huge
	for index = 2, #result.starts do
		result.minGap = math.min(result.minGap, result.starts[index] - result.starts[index - 1])
	end
	return result
end

local function count(result: any, reason: string): number
	return result.refused[reason] or 0
end

local HONEST = { period = 0.1, duration = 10 }
local LATENCIES = { 0, 0.15, 0.3 }

return function(t)
	t.test(
		"Sans M1 local en cours : envoi et animation immédiats ; état, EndLag, ServerMinInterval (T-009)",
		function()
			local g = fresh()
			local plan, started = M1Gate.press(g, 0, "Neutral")
			t.ok(plan ~= nil and not plan.queued, "envoi immédiat")
			t.eq(plan.step, 1)
			t.eq(plan.startAt, 0, "début nominal = maintenant")
			t.eq(started, nil)
			local now = M1Gate.commit(g, plan, 1)
			t.ok(now ~= nil and now.seq == 1 and now.step == 1 and now.startAt == 0, "animation locale immédiate")
			t.ok(M1Gate.inProgress(g, CADENCE - DT), "coup local en cours")
			t.ok(not M1Gate.inProgress(g, CADENCE + EPS), "fin nominale à 0,35 s")
			for _, state in { "Stunned", "Ragdoll", "GettingUp", "Blocking", "Cinematic", "Dead", "Emote", "Spawning" } do
				t.eq((M1Gate.press(fresh(), 0, state)), nil, "état répliqué " .. state .. " : refus local")
			end
			t.ok((M1Gate.press(fresh(), 0, "Dashing")) ~= nil, "fin de dash offensif : jugée par le serveur")
			-- ServerMinInterval depuis le dernier début local, même après une annulation par le serveur.
			local h = fresh()
			send(h, 0, 1)
			t.eq(M1Gate.refused(h, 1, 0.05), "current")
			t.eq((M1Gate.press(h, M1.ServerMinInterval - 0.01, "Neutral")), nil, "moins de ServerMinInterval")
			local late = M1Gate.press(h, M1.ServerMinInterval + 0.01, "Neutral")
			t.ok(late ~= nil and not late.queued, "ServerMinInterval écoulé : envoi immédiat")
			t.eq(late.step, 1, "chaîne remise à 1 après l'annulation")
		end
	)

	t.test(
		"M1 local en cours : trop tôt refusé, fenêtre fin nominale − InputBuffer, un seul appui mémorisé",
		function()
			local g = fresh()
			send(g, 0, 1)
			local open = CADENCE - M1.InputBuffer
			t.eq((M1Gate.press(g, 0.10, "AttackActive")), nil, "0,10 s : trop tôt")
			t.eq((M1Gate.press(g, open - 0.01, "AttackActive")), nil, "juste avant l'ouverture : trop tôt")
			local plan = M1Gate.press(g, open + 0.01, "AttackActive")
			t.ok(plan ~= nil and plan.queued, "dans la fenêtre : envoyé et mémorisé")
			t.eq(plan.step, 2, "numéro + 1")
			t.ok(near(plan.startAt, CADENCE), "démarrage local prévu à la fin nominale")
			t.eq(M1Gate.commit(g, plan, 2), nil, "aucune animation à l'appui")
			t.eq((M1Gate.press(g, 0.20, "AttackRecovery")), nil, "un appui est déjà mémorisé")
			t.eq(M1Gate.update(g, CADENCE - DT), nil, "rien avant la fin nominale")
			local started = M1Gate.update(g, CADENCE + DT * 0.5)
			t.ok(started ~= nil and started.seq == 2 and started.step == 2, "coup 2 démarré localement")
			t.ok(near(started.startAt, CADENCE), "animation à la fin nominale du coup 1, pas à l'appui")
			t.ok(near(g.endAt, 2 * CADENCE), "fin nominale du coup 2")
			t.eq(M1Gate.update(g, CADENCE + DT), nil, "démarré une seule fois")
		end
	)

	-- Tech.M1GateMargin : aux bornes comparées par le client et le serveur, le client est plus strict d'une marge, pour
	-- qu'une égalité d'instants arrondie différemment de part et d'autre ne produise aucun refus serveur.
	t.test(
		"Bornes : le client est plus strict que le serveur de Tech.M1GateMargin (ouverture, ServerMinInterval)",
		function()
			local margin = Combat.Tech.M1GateMargin
			local g = fresh()
			send(g, 0, 1)
			local open = CADENCE - M1.InputBuffer
			t.eq(
				(M1Gate.press(g, open, "AttackActive")),
				nil,
				"ouverture exacte (acceptée par le serveur) : refus local"
			)
			t.eq((M1Gate.press(g, open + margin * 0.5, "AttackActive")), nil, "dans la marge : refus local")
			t.ok((M1Gate.press(g, open + margin * 2, "AttackActive")) ~= nil, "au-delà de la marge : envoyé")
			local h = fresh()
			send(h, 0, 1)
			M1Gate.cancel(h, 0.05)
			t.eq((M1Gate.press(h, M1.ServerMinInterval, "Neutral")), nil, "ServerMinInterval exact : refus local")
			t.ok(
				(M1Gate.press(h, M1.ServerMinInterval + margin * 2, "Neutral")) ~= nil,
				"au-delà de la marge : envoyé"
			)
		end
	)

	t.test(
		"TA-CBT-001-3 (c) côté client : appuis 0,00 / 0,10 / 0,20 / 0,30 / 0,40 s : 0,00 et 0,20 s envoyés",
		function()
			local g = fresh()
			local sent = {}
			for index, time in { 0.00, 0.10, 0.20, 0.30, 0.40 } do
				if send(g, time, index, if index == 1 then "Neutral" else "AttackActive") then
					table.insert(sent, time)
				end
			end
			t.eq(#sent, 2, "2 envois, 3 refus locaux")
			t.eq(sent[1], 0.00)
			t.eq(sent[2], 0.20)
		end
	)

	t.test("4e coup : refus local pendant le coup, EndLag depuis sa fin nominale ; chaîne (ChainWindow)", function()
		local g = fresh()
		send(g, 0, 1)
		for k = 1, M1.HitCount - 1 do
			local plan = send(g, (k - 1) * CADENCE + 0.16, k + 1, "AttackActive")
			t.ok(plan ~= nil and plan.queued and plan.step == k + 1, "coup " .. (k + 1) .. " mémorisé")
			M1Gate.update(g, k * CADENCE + DT)
		end
		t.eq(g.step, M1.HitCount)
		local fourthEnd = M1.HitCount * CADENCE
		t.ok(near(g.endAt, fourthEnd), "fin nominale du 4e coup")
		t.eq((M1Gate.press(g, fourthEnd - 0.05, "AttackRecovery")), nil, "pendant le 4e coup : refus local")
		t.eq((M1Gate.press(g, fourthEnd + M1.EndLag - 0.05, "Neutral")), nil, "EndLag non écoulé")
		local after = M1Gate.press(g, fourthEnd + M1.EndLag + 0.05, "Neutral")
		t.ok(after ~= nil and not after.queued and after.step == 1, "après l'EndLag : coup 1")
		-- TA-CBT-001-1 côté client : chaîne dans ChainWindow après la fin nominale, sinon retour à 1.
		local inside = fresh()
		send(inside, 0, 1)
		local plan2 = M1Gate.press(inside, CADENCE + M1.ChainWindow - 0.01, "Neutral")
		t.ok(plan2 ~= nil and plan2.step == 2, "dans ChainWindow : coup 2")
		local outside = fresh()
		send(outside, 0, 1)
		local plan1 = M1Gate.press(outside, CADENCE + M1.ChainWindow + 0.01, "Neutral")
		t.ok(plan1 ~= nil and plan1.step == 1, "hors ChainWindow : coup 1")
	end)

	t.test("Abandon silencieux (V-02) : état qui quitte l'attaque, coup reçu, annulation par le serveur", function()
		for _, state in { "Stunned", "Ragdoll", "GettingUp", "Cinematic", "Dead", "Dashing", "Blocking" } do
			local g = queued()
			t.eq(M1Gate.onState(g, state, 0.20), true, state)
			t.eq(g.pending, nil, state .. " : appui mémorisé effacé")
			t.ok(not M1Gate.inProgress(g, 0.21), state .. " : coup local arrêté")
			t.eq(M1Gate.update(g, CADENCE + DT), nil, state .. " : aucun coup local")
		end
		for _, state in { "Neutral", "AttackActive", "AttackRecovery" } do
			local g = queued()
			t.eq(M1Gate.onState(g, state, 0.20), false, state)
			t.ok(g.pending ~= nil, state .. " : appui mémorisé gardé")
		end
		local hit = queued() -- CombatEvent Impact non bloqué sur soi
		t.eq(M1Gate.abandon(hit, 0.20), true)
		t.eq(M1Gate.update(hit, CADENCE + DT), nil, "coup reçu : aucun coup local")
		local cut = fresh() -- le serveur refuse le coup en cours, sans appui mémorisé
		send(cut, 0, 1)
		local reason, promoted = M1Gate.refused(cut, 1, 0.10)
		t.eq(reason, "current")
		t.eq(promoted, nil)
		t.eq(cut.step, 0, "chaîne remise à 1")
		t.ok(not M1Gate.inProgress(cut, 0.11), "coup local arrêté")
		t.eq(M1Gate.update(cut, CADENCE + DT), nil, "annulation : aucun coup local")
		local rejected = queued() -- le serveur refuse l'appui mémorisé : le coup en cours continue
		t.eq((M1Gate.refused(rejected, 2, 0.20)), "pending")
		t.ok(M1Gate.inProgress(rejected, 0.30), "coup 1 toujours en cours")
		t.eq(rejected.step, 1)
		t.eq(M1Gate.update(rejected, CADENCE + DT), nil, "le coup suivant ne démarre pas")
		t.eq((M1Gate.refused(rejected, 99, 0.30)), nil, "refus d'un appui inconnu : sans effet")
		t.ok(M1Gate.inProgress(rejected, 0.30), "refus inconnu : coup 1 toujours en cours")
	end)

	-- Le serveur n'a jamais démarré le coup refusé : l'appui mémorisé déjà envoyé lui arrive comme un appui immédiat.
	-- Le client le garde (daté de son envoi) au lieu de l'abandonner, sinon il se décale d'un coup (V-03, T-018).
	t.test(
		"Coup en cours refusé (EndLag) avec un appui mémorisé déjà envoyé : l'appui devient le coup en cours",
		function()
			local g = queued() -- coup 1 envoyé à 0 (seq 1), appui mémorisé envoyé à 0,16 s (seq 2)
			local reason, promoted = M1Gate.refused(g, 1, 0.20)
			t.eq(reason, "current")
			t.ok(promoted ~= nil and promoted.seq == 2, "appui de 0,16 s promu, à animer")
			t.eq(promoted.step, 1, "chaîne remise à 1 après le refus")
			t.ok(near(promoted.startAt, 0.16), "daté de son envoi, comme un appui immédiat")
			t.eq(g.pending, nil)
			t.eq(g.seq, 2)
			t.ok(near(g.endAt, 0.16 + CADENCE), "fin nominale du coup promu")
			t.eq(M1Gate.update(g, CADENCE + DT), nil, "pas de second démarrage")
			local plan = M1Gate.press(g, 0.16 + CADENCE - M1.InputBuffer + 0.01, "AttackActive")
			t.ok(plan ~= nil and plan.queued and plan.step == 2, "la fenêtre du buffer suit le coup promu")
			-- Refus reçu après la fin nominale du coup promu : rien à animer, chronologie quand même rebasée.
			local late = queued()
			local lateReason, latePromoted = M1Gate.refused(late, 1, 0.16 + CADENCE + 0.05)
			t.eq(lateReason, "current")
			t.eq(latePromoted, nil, "coup promu déjà fini localement")
			t.eq(late.seq, 2)
			t.ok(near(late.startAt, 0.16), "ServerMinInterval compté depuis l'envoi de l'appui promu")
			-- Un refus du coup promu lui-même l'annule comme un coup ordinaire.
			t.eq((M1Gate.refused(g, 2, 0.40)), "current")
			t.ok(not M1Gate.inProgress(g, 0.41), "coup promu annulé")
			t.eq(g.step, 0)
		end
	)

	t.test("Numéro de coup imposé par le serveur (I-3 de T-009)", function()
		local g = fresh()
		send(g, 0, 1)
		M1Gate.serverStarted(g, 1, 3)
		local plan = send(g, 0.16, 2, "AttackActive")
		t.eq(plan.step, 4, "le coup suivant suit le numéro du serveur")
		M1Gate.serverStarted(g, 2, 2)
		local started = M1Gate.update(g, CADENCE + DT)
		t.eq(started.step, 2, "numéro de l'appui mémorisé corrigé")
		local h = fresh()
		send(h, 0, 1)
		M1Gate.serverStarted(h, 1, M1.HitCount)
		t.ok(near(h.endLagUntil, CADENCE + M1.EndLag), "4e coup annoncé : EndLag local")
		t.eq((M1Gate.press(h, 0.20, "AttackActive")), nil, "4e coup : rien n'est mémorisé")
	end)

	t.test(
		"Critère 7 (V-03) : client honnête, appuis toutes les 0,1 s pendant 10 s : 0 refus de cadence, 0 point",
		function()
			for _, dummy in { false, true } do
				for _, latency in LATENCIES do
					local label = string.format("latence %.2f s, %s", latency, if dummy then "mannequin" else "vide")
					local r = simulate({
						latency = latency,
						dummy = dummy,
						period = HONEST.period,
						duration = HONEST.duration,
					})
					t.eq(r.presses, math.floor(HONEST.duration / HONEST.period + 0.5), label .. " : appuis")
					t.eq(count(r, "m1_interval"), 0, label .. " : refus m1_interval")
					t.eq(count(r, "busy"), 0, label .. " : refus busy")
					t.eq(r.points, 0, label .. " : points de suspicion")
					t.ok(#r.starts >= 3 * M1.HitCount, label .. " : combos joués (" .. #r.starts .. " coups)")
					t.ok(r.minGap >= M1.ServerMinInterval - EPS, label .. " : écart minimal " .. r.minGap)
					if dummy then
						t.ok(r.hits > 0, label .. " : impacts (hit-stop)")
					end
					print(
						string.format(
							"    V-03 %s : %d coups, %d envois, refus endlag %d, state %d ; %d point(s)",
							label,
							#r.starts,
							r.sent,
							count(r, "endlag"),
							count(r, "state"),
							r.points
						)
					)
				end
			end
		end
	)

	t.test("Critère 7 (V-03) : mesure sans seuil avec gigue 0 à 0,05 s puis 0 à 0,15 s (graine fixe)", function()
		for _, jitter in { 0.05, 0.15 } do
			for _, dummy in { false, true } do
				for _, latency in LATENCIES do
					local r = simulate({
						latency = latency,
						jitter = jitter,
						seed = 20261222,
						dummy = dummy,
						period = HONEST.period,
						duration = HONEST.duration,
					})
					local label = string.format(
						"latence %.2f s, gigue 0-%.2f s, %s",
						latency,
						jitter,
						if dummy then "mannequin" else "vide"
					)
					-- Garantie serveur, quelle que soit la gigue : jamais moins de ServerMinInterval entre deux débuts.
					t.ok(r.minGap >= M1.ServerMinInterval - EPS, label .. " : écart minimal " .. r.minGap)
					print(
						string.format(
							"    V-03 %s : %d coups, %d envois, refus m1_interval %d, busy %d, endlag %d, state %d ; %d point(s), %.1f/min",
							label,
							#r.starts,
							r.sent,
							count(r, "m1_interval"),
							count(r, "busy"),
							count(r, "endlag"),
							count(r, "state"),
							r.points,
							r.points * 60 / HONEST.duration
						)
					)
				end
			end
		end
	end)
end
