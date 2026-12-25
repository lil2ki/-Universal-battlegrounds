--!strict
-- T-009 : orchestration serveur pure (Combat/Session) : point d'entrée unique applyHit, hitbox serveur,
-- annonces de coup (CombatHitClaim), ciblage hors match, journal, KO, signaux du contrat CombatApi, dash serveur.
-- Le monde est simulé : positions et orientations dans des tables, horloge manipulée par le test.
local Combat = require("../src/shared/Config/Combat")
local Dash = require("../src/shared/Config/Dash")
local Fighter = require("../src/shared/Combat/Fighter")
local Security = require("../src/shared/Config/Security")
local Session = require("../src/shared/Combat/Session")

local DT = 1 / 60
local EPS = 1e-6

local function V(x: number, y: number, z: number): any
	return { X = x, Y = y, Z = z }
end

local FORWARD = V(0, 0, -1)

-- Monde de test : `world.now`, positions, orientations, mur (ligne de vue coupée), sol.
local function newWorld(): any
	local world = { now = 0, pos = {}, look = {}, matches = {}, users = {}, blocked = {}, air = {}, logs = {} }
	world.session = Session.new({
		now = function()
			return world.now
		end,
		position = function(key)
			return world.pos[key]
		end,
		look = function(key)
			return world.look[key] or FORWARD
		end,
		info = function(key)
			return { userId = world.users[key], matchId = world.matches[key] }
		end,
		lineOfSight = function(_from, key)
			return not world.blocked[key]
		end,
		grounded = function(key)
			return not world.air[key]
		end,
		log = function(message)
			table.insert(world.logs, message)
		end,
	})
	return world
end

local function add(world: any, key: string, position: any, opts: any?): any
	world.pos[key] = position
	world.users[key] = #world.session.order + 1
	return world.session:add(key, opts)
end

local function advance(world: any, to: number)
	while world.now < to - EPS do
		world.now = math.min(to, world.now + DT)
		world.session:step()
	end
end

local function record(signal: any): { any }
	local calls = {}
	signal:Connect(function(...)
		table.insert(calls, table.pack(...))
	end)
	return calls
end

return function(t)
	t.test("Ciblage : hors match seuls les mannequins ; en match, même match uniquement", function()
		t.eq(Session.canTarget({}, {}, true), true, "mannequin du hub")
		t.eq(Session.canTarget({}, {}, false), Combat.Tech.HubPvpEnabled, "joueur du hub")
		t.eq(Session.canTarget({ matchId = "m1" }, { matchId = "m1" }, false), true, "même match")
		t.eq(Session.canTarget({ matchId = "m1" }, { matchId = "m2" }, false), false, "autre match")
		t.eq(Session.canTarget({ matchId = "m1" }, {}, true), false, "mannequin hors du match")
	end)

	t.test(
		"CA-CBT-001-1 (serveur) : combo M1 sur un mannequin, hitbox serveur : 14 dégâts, journal, signaux",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local d = add(w, "D", V(0, 0, -3), { isDummy = true })
			local dealt = record(w.session.DamageDealt)
			-- Le client met aussi son animation en pause pendant le hit-stop (§3.5 règle 7) : cadence 0,35 + 0,05.
			local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery + Combat.M1.HitStop
			for step = 1, Combat.M1.HitCount do
				t.ok(w.session:intentM1("A", step), "M1 " .. step .. " accepté")
				advance(w, w.now + cadence)
			end
			advance(w, w.now + cadence)
			t.ok(math.abs(d.hp - (Combat.Health.Max - 14)) < EPS, "PV " .. d.hp)
			t.eq(#dealt, Combat.M1.HitCount, "un DamageDealt par impact")
			t.eq(dealt[1][1], "A")
			t.eq(dealt[1][2], "D")
			local total = 0
			for _, entry in w.session:getJournal() do
				total += entry.final
				t.eq(entry.sourceUserId, w.users.A)
				t.eq(entry.targetUserId, w.users.D)
			end
			t.ok(math.abs(total - 14) < EPS, "CA-CBT-007-1 : journal = PV perdus")
		end
	)

	-- T-018 : ce test envoyait le second M1 à 0,2 s (refus « m1_interval » à l'arrivée). Depuis HYP-T006-02, un appui
	-- à 0,2 s est mémorisé (TA-CBT-001-3 (a)) ; le refus avec suspicion se vérifie à 0,10 s, avant la fenêtre du buffer.
	t.test("TA-CBT-001-3 (b) : deux M1 à 0,10 s : le second est refusé et la suspicion augmente de 2", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		local suspicion = record(w.session.Suspicion)
		t.ok(w.session:intentM1("A", 1))
		w.now = 0.10
		local ok, reason = w.session:intentM1("A", 2)
		t.eq(ok, false)
		t.eq(reason, "m1_interval")
		t.eq(#suspicion, 1)
		t.eq(suspicion[1][2], "IntentRefused")
		t.eq(a.suspicion, Security.Points.IntentRefused)
		t.eq(Security.Points.IntentRefused, 2, "R-05 : 2 points")
	end)

	t.test("TA-CBT-001-3 (c) (R-05) : 5 M1 de 0,00 à 0,40 s : 2 coups (0,00 et 0,35 s), 3 refus, 6 points", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		local starts = {}
		w.session.Fx:Connect(function(key, kind, data)
			if key == "A" and kind == "AttackStarted" then
				table.insert(starts, { seq = data.seq, at = a.m1.lastStartAt })
			end
		end)
		local expected = { { true, nil }, { false, "m1_interval" }, { true, "queued" } }
		table.insert(expected, { false, "m1_interval" })
		table.insert(expected, { false, "m1_interval" })
		for index, time in { 0.00, 0.10, 0.20, 0.30, 0.40 } do
			advance(w, time)
			local ok, reason = w.session:intentM1("A", index)
			t.eq(ok, expected[index][1], "appui à " .. time)
			t.eq(reason, expected[index][2], "motif à " .. time)
		end
		advance(w, 1.0)
		t.eq(#starts, 2, "2 coups démarrés")
		t.ok(math.abs(starts[1].at - 0) < EPS and starts[1].seq == 1, "1er coup à 0,00 s")
		local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
		t.ok(math.abs(starts[2].at - cadence) < EPS and starts[2].seq == 3, "2e coup (appui de 0,20 s) à 0,35 s")
		t.ok(starts[2].at - starts[1].at >= Combat.M1.ServerMinInterval, "jamais moins de 0,30 s entre deux débuts")
		t.eq(a.suspicion, 3 * Security.Points.IntentRefused, "6 points")
	end)

	t.test("TA-CBT-001-5 : appui de référence 0,00 / 0,16 / 0,47 s : accepté, mémorisé, busy, 0 point", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		local suspicion = record(w.session.Suspicion)
		t.eq((w.session:intentM1("A", 1)), true)
		advance(w, 0.16)
		local ok, reason = w.session:intentM1("A", 2)
		t.ok(ok and reason == "queued", "0,16 s : mémorisé")
		advance(w, 0.47)
		local ok3, reason3 = w.session:intentM1("A", 3)
		t.eq(ok3, false)
		t.eq(reason3, "busy", "intervalle de 0,31 s depuis l'appui de 0,16 s : pas m1_interval")
		t.eq(#suspicion, 0)
		t.eq(a.suspicion, 0)
	end)

	-- Fiche T-018, résultat attendu 1, point 1 : tout appui qui atteint tryM1 compte comme « appui M1 précédent reçu »,
	-- quel que soit son sort (§3.1 règle 1), y compris un appui refusé.
	t.test("§3.1 règle 1 : un appui refusé compte comme appui M1 précédent reçu", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		t.eq((w.session:intentM1("A", 1)), true)
		advance(w, 0.16)
		local _, queuedReason = w.session:intentM1("A", 2)
		t.eq(queuedReason, "queued")
		advance(w, 0.47)
		local _, busyReason = w.session:intentM1("A", 3)
		t.eq(busyReason, "busy", "0,47 s : refusé sans point")
		advance(w, 0.49)
		local ok, reason = w.session:intentM1("A", 4)
		t.eq(ok, false)
		t.eq(reason, "m1_interval", "0,49 s : 0,02 s après l'appui refusé de 0,47 s (0,33 s après celui de 0,16 s)")
		t.eq(a.suspicion, Security.Points.IntentRefused)
	end)

	-- V-02 : appui mémorisé puis interruption ; aucun coup, aucun refus, 0 point (abandon silencieux).
	-- Le coup 1 de A touche B (devant lui, même match) : le hit-stop prolonge sa phase active (0,25 s au lieu de 0,20 s).
	-- La coupure se fait donc pendant la récupération réelle, après activeEnd (IC-08 : dash seulement depuis la Recovery).
	local function queuedThenCut(cut: (w: any) -> ()): (any, any, { number })
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		add(w, "B", V(0, 0, -3))
		w.matches.A, w.matches.B = "m", "m"
		local suspicion = record(w.session.Suspicion)
		local started = {}
		w.session.Fx:Connect(function(key, kind, data)
			if key == "A" and kind == "AttackStarted" then
				table.insert(started, data.seq)
			end
		end)
		assert(w.session:intentM1("A", 1), "M1 1")
		advance(w, 0.16)
		local ok, reason = w.session:intentM1("A", 2)
		assert(ok and reason == "queued", "M1 2 mémorisé")
		advance(w, a.attack.activeEnd + DT) -- récupération réelle du coup 1 (hit-stop compris)
		assert(a.state == "AttackRecovery" and a.pendingM1 ~= nil, "récupération du coup 1, appui mémorisé")
		cut(w)
		advance(w, 2)
		return a, suspicion, started
	end

	t.test(
		"TA-CBT-001-5 (V-02) : appui mémorisé puis coup reçu, dash ou début de round : abandon silencieux",
		function()
			local cases = {
				{
					"coup reçu non bloqué",
					function(w)
						local r = w.session:applyHit("B", "A", Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1))
						assert(r.outcome == "hit", "coup reçu : " .. r.outcome)
					end,
				},
				{
					"dash",
					function(w)
						local ok =
							w.session:intentDash("A", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })
						assert(ok, "dash accepté pendant la récupération du M1 (IC-08)")
					end,
				},
				{
					"début de round",
					function(w)
						w.session:reset("A", true)
						local f = w.session:get("A")
						assert(f.m1.lastPressAt == Fighter.NEVER, "dernier appui M1 effacé")
						assert(f.pendingM1 == nil, "appui mémorisé effacé")
					end,
				},
			}
			for _, case in cases do
				local name, cut = case[1], case[2]
				local a, suspicion, started = queuedThenCut(cut)
				t.eq(#started, 1, name .. " : seul le coup 1 a démarré")
				t.eq(started[1], 1, name)
				t.eq(#suspicion, 0, name .. " : aucun point")
				t.eq(a.suspicion, 0, name)
				t.eq(a.pendingM1, nil, name)
			end
		end
	)

	t.test(
		"TA-CBT-001-5 (V-02) : appui mémorisé pendant le 4e coup : abandonné (EndLag), sans refus ni point",
		function()
			local w = newWorld()
			local a = add(w, "A", V(0, 0, 0))
			local suspicion = record(w.session.Suspicion)
			local started = {}
			w.session.Fx:Connect(function(key, kind, data)
				if key == "A" and kind == "AttackStarted" then
					table.insert(started, { seq = data.seq, step = data.step })
				end
			end)
			local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
			t.eq((w.session:intentM1("A", 1)), true)
			for index = 2, Combat.M1.HitCount + 1 do
				-- 0,16 s après le début nominal du coup en cours : dans sa fenêtre du buffer.
				advance(w, (index - 2) * cadence + 0.16)
				local ok, reason = w.session:intentM1("A", index)
				t.ok(ok and reason == "queued", "appui " .. index .. " mémorisé : " .. tostring(reason))
			end
			advance(w, Combat.M1.HitCount * cadence + Combat.M1.EndLag * Combat.Tech.Half)
			t.eq(#started, Combat.M1.HitCount, "4 coups, pas de 5e")
			t.eq(started[Combat.M1.HitCount].step, Combat.M1.HitCount)
			t.eq(a.pendingM1, nil)
			t.eq(a.state, "Neutral")
			t.eq(#suspicion, 0)
			t.eq(a.suspicion, 0)
		end
	)

	t.test("TA-CBT-001-4 : 4 mannequins dans la hitbox : exactement 3 touchés ; personne derrière", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local inside = {}
		for index, x in { -1, 0, 1, 0.5 } do
			inside[index] = add(w, "D" .. index, V(x, 0, -2 - index * 0.5), { isDummy = true })
		end
		local behind = add(w, "B", V(0, 0, 3), { isDummy = true })
		w.session:intentM1("A", 1)
		advance(w, 0.4)
		local touched = 0
		for _, f in inside do
			if f.hp < Combat.Health.Max then
				touched += 1
			end
		end
		t.eq(touched, Combat.M1.MaxTargets)
		t.eq(behind.hp, Combat.Health.Max, "hors hitbox")
	end)

	t.test("TA-CBT-006-1 : un M1 à travers un mur (ligne de vue coupée) ne touche pas", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local d = add(w, "D", V(0, 0, -3), { isDummy = true })
		w.blocked.D = true
		w.session:intentM1("A", 1)
		advance(w, 0.4)
		t.eq(d.hp, Combat.Health.Max)
	end)

	t.test("Hors match, un joueur ne touche pas un autre joueur ; en match, oui", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local b = add(w, "B", V(0, 0, -3))
		w.session:intentM1("A", 1)
		advance(w, 0.4)
		t.eq(b.hp, Combat.Health.Max, "hub : pas de PvP")
		w.matches.A, w.matches.B = "m1", "m1"
		w.now = 1
		w.session:intentM1("A", 2)
		advance(w, 1.4)
		t.ok(b.hp < Combat.Health.Max, "match : touché")
		t.eq(w.session:getJournal("m1")[1].matchId, "m1")
	end)

	t.test("CA-CBT-006-2 : annonce à 15 studs refusée (suspicion HitOutOfRange) ; à 4 studs acceptée", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		local far = add(w, "F", V(0, 0, -15), { isDummy = true })
		local near = add(w, "N", V(0, 0, -4), { isDummy = true })
		w.blocked.N = true -- la hitbox serveur ne le voit pas : seule l'annonce peut le toucher
		w.session:intentM1("A", 7)
		w.now = Combat.M1.Startup + DT
		local ok, reason = w.session:claimHit("A", 7, "F", 0)
		t.eq(ok, false)
		t.eq(reason, "claim_range")
		t.eq(far.hp, Combat.Health.Max)
		t.eq(a.suspicion, Security.Points.HitOutOfRange)
		local okSight, why = w.session:claimHit("A", 7, "N", 0)
		t.eq(okSight, false, "à travers un mur")
		t.eq(why, "claim_sight")
		w.blocked.N = false
		t.ok(w.session:claimHit("A", 7, "N", 0), "annonce valide")
		t.ok(near.hp < Combat.Health.Max)
		local again, whyAgain = w.session:claimHit("A", 7, "N", 0)
		t.eq(again, false, "une fois par activation")
		t.eq(whyAgain, "already_hit")
		local wrong, whyWrong = w.session:claimHit("A", 8, "N", 0)
		t.eq(wrong, false)
		t.eq(whyWrong, "no_attack")
	end)

	t.test("Annonce de coup : refusée après la fenêtre active + grâce bornée par la latence", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		add(w, "D", V(0, 0, -3), { isDummy = true })
		w.blocked.D = true
		w.session:intentM1("A", 1)
		w.now = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery * Combat.Tech.Half
		local ok, reason = w.session:claimHit("A", 1, "D", 0)
		t.eq(ok, false)
		t.eq(reason, "not_active")
		w.blocked.D = false
		t.ok(w.session:claimHit("A", 1, "D", Combat.Tech.ClaimLateGrace), "dans la grâce de latence")
	end)

	t.test("CA-CBT-003-2 : la garde de face est déduite des positions ; coup de dos = dégâts pleins", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		add(w, "D", V(0, 0, -3))
		w.matches.A, w.matches.D = "m", "m"
		w.look.D = V(0, 0, 1) -- face à A
		w.session:intentBlock("D", true, 0)
		w.now = 1
		local front = w.session:applyHit("A", "D", { attackId = "test", damage = 3, guardDamage = 15 })
		t.eq(front.outcome, "blocked")
		w.look.D = FORWARD -- dos à A
		w.now = 2
		local back = w.session:applyHit("A", "D", { attackId = "test2", damage = 3 })
		t.eq(back.outcome, "hit")
		t.ok(math.abs(back.final - 3) < EPS, "dégâts pleins")
	end)

	t.test(
		"TA-CBT-005-2 : finisher, mouvement de knockback de 25 studs, impact de mur une seule fois : 7 PV",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local d = add(w, "D", V(0, 0, -3), { isDummy = true })
			local motions = record(w.session.Motion)
			local attack = { kind = "M1", step = Combat.M1.HitCount }
			w.session:applyHit("A", "D", Fighter.hitSpecFor(attack, 1))
			t.eq(#motions, 1)
			local motion = motions[1][2]
			t.eq(motion.kind, "Knockback")
			t.eq(motion.distance, Combat.M1.Finisher.KnockbackDistance, "CA-CBT-005-1")
			t.ok(math.abs(motion.direction.Z + 1) < EPS, "dans l'axe attaquant -> cible")
			w.now = 0.2
			t.ok(w.session:wallImpact("A", "D", motion.knockbackId) ~= nil, "impact de mur")
			t.eq(w.session:wallImpact("A", "D", motion.knockbackId), nil, "une seule fois par knockback")
			t.ok(math.abs(Combat.Health.Max - d.hp - 7) < EPS, "5 + 2 = 7 PV")
			local journal = w.session:getJournal()
			t.eq(journal[#journal].attackId, "WallImpact")
		end
	)

	t.test("Parade : signal Parried(défenseur, attaquant) ; DamageDealt à 0 avec dégâts empêchés", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		add(w, "D", V(0, 0, -3))
		w.matches.A, w.matches.D = "m", "m"
		w.look.D = V(0, 0, 1)
		local parried = record(w.session.Parried)
		local dealt = record(w.session.DamageDealt)
		w.session:intentM1("A", 1)
		w.now = Combat.M1.Startup - 0.15
		w.session:intentBlock("D", true, 0)
		advance(w, Combat.M1.Startup + DT)
		t.eq(#parried, 1)
		t.eq(parried[1][1], "D")
		t.eq(parried[1][2], "A")
		t.eq(dealt[1][3], 0)
		t.eq(dealt[1][4].prevented, Combat.M1.Damage[1])
		t.eq(w.session:get("A").state, "Stunned")
	end)

	t.test(
		"KO : signal KO(victime, tueur) ; CA-CBT-007-2 : chute sans coup depuis 10 s = KO environnemental",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local d = add(w, "D", V(0, 0, -3))
			w.matches.A, w.matches.D = "m", "m"
			local kos = record(w.session.KO)
			d.hp = 2
			local r = w.session:applyHit("A", "D", { attackId = "x", damage = 3 })
			t.ok(r.ko)
			t.eq(kos[1][1], "D")
			t.eq(kos[1][2], "A")
			local e = add(w, "E", V(0, 0, -10))
			w.matches.E = "m"
			w.session:applyHit("A", "E", { attackId = "x", damage = 3 })
			w.now = Combat.Credit.KOWindow + 1
			t.ok(w.session:environmentalKO("E"))
			t.eq(kos[2][1], "E")
			t.eq(kos[2][2], nil, "personne n'est crédité")
			t.eq(e.state, "Dead")
			t.eq(w.session:environmentalKO("E"), false, "pas de double KO")
			add(w, "F", V(0, 0, -12))
			w.matches.F = "m"
			w.session:applyHit("A", "F", { attackId = "x", damage = 3 })
			w.now += 1
			w.session:environmentalKO("F")
			t.eq(kos[3][2], "A", "chute moins de 10 s après un coup : crédité")
		end
	)

	t.test("CA-CBT-010-1 : infliger 40 et subir 40 remplit la jauge d'Éveil (60 + 40)", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		add(w, "B", V(0, 0, -3))
		w.matches.A, w.matches.B = "m", "m"
		for index = 1, 4 do
			w.now = index * 2 -- pause anti-combo entre les coups : pas d'atténuation
			w.session:applyHit("A", "B", { attackId = "d" .. index, damage = 10 })
			w.session:applyHit("B", "A", { attackId = "t" .. index, damage = 10 })
		end
		t.ok(math.abs(a.awakening - Combat.Awakening.Max) < EPS, "jauge " .. a.awakening)
	end)

	-- AN-01 (contrôle AG-09) : contrôle de cible propre à applyHit, appelé directement (chemin de T-010),
	-- sans passer par step ni claimHit qui refont le contrôle.
	t.test("applyHit direct : hub joueur contre joueur refusé ; autre match refusé ; même match accepté", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local b = add(w, "B", V(0, 0, -3))
		local dealt = record(w.session.DamageDealt)
		local spec = { attackId = "ability", damage = 5 }
		local hub = w.session:applyHit("A", "B", spec)
		t.eq(hub.outcome, "ignored", "hub : pas de PvP")
		t.eq(hub.reason, "not_target")
		t.eq(b.hp, Combat.Health.Max)
		w.matches.A, w.matches.B = "m1", "m2"
		local other = w.session:applyHit("A", "B", spec)
		t.eq(other.reason, "not_target", "autre match")
		t.eq(b.hp, Combat.Health.Max)
		w.matches.A = nil
		t.eq(w.session:applyHit("A", "B", spec).reason, "not_target", "hub vers un joueur en match")
		t.eq(#dealt, 0, "aucun DamageDealt ni journal pour un coup refusé")
		t.eq(#w.session:getJournal(), 0)
		w.matches.A = "m2"
		local same = w.session:applyHit("A", "B", spec)
		t.eq(same.outcome, "hit", "même match")
		t.ok(math.abs(b.hp - (Combat.Health.Max - 5)) < EPS)
		t.eq(#dealt, 1)
	end)

	t.test("applyHit direct : mannequin d'un autre match refusé ; mannequin du hub touché depuis le hub", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local d = add(w, "D", V(0, 0, -3), { isDummy = true })
		w.matches.D = "m1"
		local r = w.session:applyHit("A", "D", { attackId = "ability", damage = 4 })
		t.eq(r.reason, "not_target", "mannequin d'un match, attaquant du hub")
		t.eq(d.hp, Combat.Health.Max)
		w.matches.D = nil
		t.eq(w.session:applyHit("A", "D", { attackId = "ability", damage = 4 }).outcome, "hit", "mannequin du hub")
		t.ok(math.abs(d.hp - (Combat.Health.Max - 4)) < EPS)
		t.eq(
			w.session:applyHit(nil, "D", { attackId = "env", damage = 1 }).outcome,
			"hit",
			"environnement : sans attaquant"
		)
	end)

	t.test("applyHit : spécification invalide, auto-dégât et activation déjà comptée sont ignorés", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		local d = add(w, "D", V(0, 0, -3), { isDummy = true })
		t.eq(w.session:applyHit("A", "D", { attackId = "x", damage = 0 / 0 } :: any).reason, "invalid_spec")
		t.eq(w.session:applyHit("A", "D", { attackId = "x", damage = -1 }).reason, "invalid_spec")
		t.eq(w.session:applyHit("A", "A", { attackId = "x", damage = 1 }).reason, "self")
		local activation = {}
		t.eq(w.session:applyHit("A", "D", { attackId = "x", damage = 1, activationId = activation }).outcome, "hit")
		local again = w.session:applyHit("A", "D", { attackId = "x", damage = 1, activationId = activation })
		t.eq(again.reason, "already_hit")
		t.eq(a.hp, Combat.Health.Max)
		t.ok(math.abs(d.hp - (Combat.Health.Max - 1)) < EPS)
	end)

	t.test("Changed : état, PV et cooldowns publiés (attributs) seulement quand ils changent", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local changes = record(w.session.Changed)
		w.session:intentHeavy("A", 1)
		local fields = {}
		for _, call in changes do
			fields[call[2]] = call[3]
		end
		t.eq(fields.State, "AttackActive")
		local before = #changes
		w.session:step()
		t.eq(#changes, before, "aucun envoi sans changement")
		advance(w, Combat.Heavy.Startup + Combat.Heavy.Active + Combat.Heavy.Recovery + DT)
		local cooldown
		for _, call in changes do
			if call[2] == "Cooldown:" .. Combat.Tech.HeavyCooldownKey then
				cooldown = call[3]
			end
		end
		t.ok(cooldown ~= nil and cooldown > Combat.Heavy.Cooldown, "fin de cooldown publiée")
	end)

	t.test("setEnabled / reset (contrat T-011) : intentions refusées ; reset garde la jauge d'Éveil", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		w.session:setEnabled("A", false)
		local ok, reason = w.session:intentM1("A", 1)
		t.eq(ok, false)
		t.eq(reason, "disabled")
		t.eq((w.session:intentDash("A", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })), false)
		w.session:setEnabled("A", true)
		a.hp = 10
		w.session:setAwakening("A", 42)
		w.session:reset("A", true)
		t.eq(a.hp, Combat.Health.Max)
		t.eq(a.awakening, 42)
		w.session:reset("A", false)
		t.eq(a.awakening, 0)
	end)

	t.test(
		"Actions T-010 : capacité acceptée en récupération de M1, refusée en récupération de lourde (IC-08)",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local spec =
				{ kind = "SlingFist", startup = 0.35, active = 0.1, recovery = 0.35, cooldownKey = "A1", cooldown = 7 }
			w.session:intentM1("A", 1)
			advance(w, Combat.M1.Startup + Combat.M1.Active + DT)
			t.eq(w.session:get("A").state, "AttackRecovery")
			local ok = w.session:startAction("A", spec)
			t.ok(ok, "annulation de récupération M1")
			advance(w, w.now + 1)
			local cd = w.session:get("A").cooldowns.A1
			t.ok(cd ~= nil and cd > 7, "cooldown démarré à la fin (RG-CHR-09)")
			local refused, why = w.session:startAction("A", spec)
			t.eq(refused, false)
			t.eq(why, "cooldown")
			local b = add(w, "B", V(10, 0, 0))
			w.session:intentHeavy("B", 1)
			advance(w, w.now + Combat.Heavy.Startup + Combat.Heavy.Active + DT)
			t.eq(b.state, "AttackRecovery")
			local okHeavy, whyHeavy = w.session:canAct("B", "Ability")
			t.eq(okHeavy, false)
			t.eq(whyHeavy, "state")
			local okUlt, whyUlt = w.session:canAct("A", "Ultimate")
			t.eq(okUlt, false)
			t.eq(whyUlt, "awakening")
		end
	)

	t.test("Cinématique (CA-ULT-001-1, partie pure) : seul le partenaire touche, par l'ultime", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		local b = add(w, "B", V(0, 0, -3))
		add(w, "C", V(3, 0, 0))
		for _, key in { "A", "B", "C" } do
			w.matches[key] = "m"
		end
		w.session:setCinematic("A", true, "B")
		w.session:setCinematic("B", true, "A")
		t.eq(w.session:applyHit("C", "B", { attackId = "x", damage = 5 }).outcome, "ignored", "tiers")
		t.eq(w.session:applyHit("A", "B", { attackId = "x", damage = 5 }).outcome, "ignored", "hors ultime")
		local ult =
			w.session:applyHit("A", "B", { attackId = "Ult", damage = 30, isUltimate = true, unblockable = true })
		t.eq(ult.outcome, "hit")
		t.ok(math.abs(b.hp - (Combat.Health.Max - 30)) < EPS, "TA-ULT-001-2 : 30 PV")
		w.session:setCinematic("B", false, nil, "GettingUp")
		w.session:setCinematic("A", false)
		t.eq(b.state, "GettingUp")
		t.eq(w.session:get("A").state, "Neutral")
		t.eq(w.session:get("A").awakening, 0, "UltDamageGivesCasterGauge = false")
	end)

	t.test(
		"TA-DSH-001-2 (serveur) : dash latéral 0,3 s après la fin d'un offensif refusé, accepté à 0,45 s",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local ok, _, start = w.session:intentDash("A", { kind = "Offensive", direction = FORWARD, aerial = false })
			t.ok(ok)
			t.eq(start.refKey, nil, "CA-DSH-001-2 : sans cible, offensif sans aimantation")
			advance(w, start.plan.duration)
			local endAt = w.now
			t.eq(w.session:get("A").state, "Neutral")
			w.now = endAt + 0.3
			local refused, reason =
				w.session:intentDash("A", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })
			t.eq(refused, false)
			t.eq(reason, "lock")
			w.now = endAt + 0.45
			t.ok((w.session:intentDash("A", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })))
		end
	)

	t.test(
		"Dash : le serveur reclasse un type annoncé hors tolérance (A1) et vise la cible de référence",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			add(w, "D", V(0, 0, -15), { isDummy = true })
			local ok, _, start =
				w.session:intentDash("A", { kind = "Offensive", direction = V(0, 0, 1), aerial = false })
			t.ok(ok)
			t.eq(start.kind, "Defensive", "type imposé par le serveur")
			t.eq(start.refKey, "D")
		end
	)

	t.test("CA-DSH-004-2 / TA-DSH-004-1 : un seul dash aérien ; latéral aérien = 16 × 0,8 studs", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		w.air.A = true
		local ok, _, start = w.session:intentDash("A", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })
		t.ok(ok)
		t.ok(start.plan.aerial, "le serveur fait foi pour « aérien »")
		t.ok(math.abs(start.plan.distance - Dash.Lateral.Distance * Dash.Aerial.DistanceFactor) < EPS, "12,8")
		advance(w, Dash.Offensive.Cooldown + Dash.Lateral.Cooldown)
		local again, reason = w.session:intentDash("A", { kind = "Offensive", direction = FORWARD, aerial = true })
		t.eq(again, false)
		t.eq(reason, "air_used")
		w.session:land("A")
		t.ok(
			(w.session:intentDash("A", { kind = "Offensive", direction = FORWARD, aerial = true })),
			"après l'atterrissage"
		)
	end)

	t.test(
		"CA-DSH-004-1 : une lourde qui tombe dans les 0,12 s d'invulnérabilité du latéral ne touche pas",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local d = add(w, "D", V(0, 0, -3))
			w.matches.A, w.matches.D = "m", "m"
			w.session:intentHeavy("A", 1)
			w.now = Combat.Heavy.Startup - DT
			t.ok((w.session:intentDash("D", { kind = "Lateral", direction = V(1, 0, 0), aerial = false })))
			-- Le monde de test ne déplace pas la cible : on observe toute la fenêtre d'invulnérabilité.
			advance(w, Combat.Heavy.Startup - DT + Dash.Lateral.Invulnerability - DT)
			t.eq(d.hp, Combat.Health.Max)
		end
	)

	t.test("CA-DSH-002-2 : frappe d'élan après un dash offensif près d'une cible : démarrage nul", function()
		local w = newWorld()
		add(w, "A", V(0, 0, 0))
		add(w, "D", V(0, 0, -4), { isDummy = true })
		local ok, _, start = w.session:intentDash("A", { kind = "Offensive", direction = FORWARD, aerial = false })
		t.ok(ok)
		advance(w, start.plan.duration + DT)
		t.ok(w.session:intentM1("A", 1))
		local a = w.session:get("A")
		t.eq(a.attack.momentum, true)
		t.eq(a.attack.phase, "Active", "actif tout de suite")
	end)

	t.test("Dash : fin de dash au-delà de 1,2 × la distance prévue : suspicion SpeedExceeded (E2)", function()
		local w = newWorld()
		local a = add(w, "A", V(0, 0, 0))
		t.ok(w.session:reportDashEnd("A", 16 * Dash.ServerDistanceFactorMax, 16), "à la limite : conforme")
		t.eq(w.session:reportDashEnd("A", 16 * Dash.ServerDistanceFactorMax + 1, 16), false)
		t.eq(a.suspicion, Security.Points.SpeedExceeded)
	end)

	t.test(
		"Libération pendant un ragdoll : passage obligatoire par le relevé (10.0.3), invulnérable 1,0 s",
		function()
			local w = newWorld()
			add(w, "A", V(0, 0, 0))
			local d = add(w, "D", V(0, 0, -3), { isDummy = true })
			local motions = record(w.session.Motion)
			local ragdoll = {
				attackId = "r",
				damage = 0.5,
				reaction = { Type = "Ragdoll", Duration = Combat.AntiCombo.ReleaseThreshold * 2 },
				hitStop = 0,
			}
			w.session:applyHit("A", "D", ragdoll)
			t.eq(d.state, "Ragdoll")
			advance(w, Combat.AntiCombo.ReleaseThreshold + DT)
			t.eq(d.state, "GettingUp", "relevé après la libération")
			local release = motions[#motions][2]
			t.eq(release.kind, "Release")
			t.eq(release.distance, Combat.AntiCombo.ReleasePushDistance)
			advance(w, w.now + Combat.Reactions.WakeUpDuration + DT)
			t.eq(d.state, "Neutral")
			local r = w.session:applyHit("A", "D", { attackId = "x", damage = 1 })
			t.eq(r.reason, "invulnerable")
			for _, message in w.logs do
				t.ok(not string.find(message, "hors diagramme", 1, true), message)
			end
		end
	)
end
