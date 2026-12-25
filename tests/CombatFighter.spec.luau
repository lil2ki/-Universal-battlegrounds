--!strict
-- T-009 : machine d'états et règles du combat de base (alpha-gameplay.md §2, §3, §10), logique pure.
-- Couvre TA-ETAT-1/2, FON-CBT-001 à 008 et 010 (critères automatisables), en simulation à 60 FPS.
local Combat = require("../src/shared/Config/Combat")
local Dash = require("../src/shared/Config/Dash")
local Fighter = require("../src/shared/Combat/Fighter")
local FighterState = require("../src/shared/FighterState")

local DT = 1 / 60
local EPS = 1e-6

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or EPS)
end

local function new(key: string, now: number?, dummy: boolean?): any
	return Fighter.new(key, now or 0, { isDummy = dummy })
end

-- Avance un ou plusieurs combattants jusqu'à t, image par image ; retourne tous les événements.
local function run(fighters: { any }, from: number, to: number, onFrame: ((t: number) -> ())?): { any }
	local events = {}
	local t = from
	while t < to - EPS do
		t = math.min(to, t + DT)
		for _, f in fighters do
			Fighter.update(f, t, events)
		end
		if onFrame then
			onFrame(t)
		end
	end
	return events
end

-- Frappe immédiate de l'attaque en cours de `a` sur `d` (si l'attaque est active et la cible non touchée).
local function strike(a: any, d: any, t: number, front: boolean?): any
	if not Fighter.isAttackLive(a, t) or not Fighter.registerTarget(a.attack, d.key) then
		return nil
	end
	local hit = Fighter.hitSpecFor(a.attack, 1)
	hit.fromFront = front ~= false
	return Fighter.receiveHit(a, d, hit, t)
end

-- Scénario de garde (IC-11, T-018) : un défenseur et un attaquant neufs. `actions` : { at, kind, latency? } avec
-- kind = "down" (intention de garde), "up" (relâchement) ou une fonction(d, at). Elles sont jouées dans l'ordre
-- chronologique jusqu'à l'impact (exclu), puis un M1 de face de l'attaquant touche le défenseur à `impact`.
local function guardScenario(actions: { any }, impact: number): (any, any)
	local a, d = new("A"), new("D")
	local list = table.clone(actions)
	for index, action in list do
		action.index = index
	end
	table.sort(list, function(x, y)
		return x.at < y.at or (x.at == y.at and x.index < y.index)
	end)
	Fighter.tryM1(a, impact - Combat.M1.Startup, 1) -- impact au début de la fenêtre active
	for _, action in list do
		if action.at < impact then
			if action.kind == "down" then
				Fighter.setBlock(d, action.at, true, action.latency or 0)
			elseif action.kind == "up" then
				Fighter.setBlock(d, action.at, false, 0)
			else
				action.kind(d, action.at)
			end
		end
	end
	Fighter.update(a, impact)
	Fighter.update(d, impact)
	return strike(a, d, impact, true), d
end

-- Appuis de garde aux instants `presses`, chacun tenu `hold` secondes (relâchement omis s'il tombe après `cut`).
local function held(presses: { number }, hold: number, cut: number?): { any }
	local actions = {}
	for _, at in presses do
		table.insert(actions, { at = at, kind = "down" })
		if cut == nil or at + hold < cut then
			table.insert(actions, { at = at + hold, kind = "up" })
		end
	end
	return actions
end

-- Série (b) de CA-CBT-004-1 (réglage d'essai de T-018) : 10 appuis aux instants k × 0,32 s, maintien de 0,305 s,
-- relâchement de 0,015 s (0,305 s évite une égalité en virgule flottante avec AntiSpamMinHold = 0,3).
local SERIES_B_CYCLE = 0.32
local SERIES_B_HOLD = 0.305
local function seriesB(): { number }
	local presses = {}
	for k = 0, 9 do
		table.insert(presses, k * SERIES_B_CYCLE)
	end
	return presses
end

local function isBlockedHit(r: any): boolean
	return r ~= nil
		and r.outcome == "blocked"
		and math.abs(r.final - Combat.M1.Damage[1] * Combat.Guard.DamageMultiplier) < EPS
end

-- Combo M1 « client optimal » : le client envoie le M1 suivant 0,35 s après le début du précédent
-- (fin de sa récupération locale, sans hit-stop) ; le serveur le met en attente si besoin.
local function combo(a: any, d: any, t0: number, hits: number): (number, { number }, boolean, { any })
	local impacts = {}
	local results = {}
	local freeBetween = false
	local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
	-- sentFor[début d'un coup] = true quand le M1 suivant a déjà été envoyé pour ce coup.
	local sentFor: { [number]: boolean } = {}
	Fighter.tryM1(a, t0, 1)
	local t = t0
	while #impacts < hits and t < t0 + 10 do
		t += DT
		Fighter.update(a, t)
		Fighter.update(d, t)
		if #impacts >= 1 and #impacts < hits and d.state ~= "Stunned" then
			freeBetween = true
		end
		local r = strike(a, d, t)
		if r then
			table.insert(impacts, t)
			table.insert(results, r)
		end
		local last = a.m1.lastStartAt
		if #impacts < hits and not sentFor[last] and t - last >= cadence - EPS then
			sentFor[last] = true
			Fighter.tryM1(a, t, #impacts + 1)
		end
	end
	return t, impacts, freeBetween, results
end

return function(t)
	t.test("CA-CBT-001-1 : le combo complet inflige 14 dégâts à un mannequin statique (vrai combo)", function()
		local a, d = new("A"), new("D", 0, true)
		local _, impacts, freeBetween, results = combo(a, d, 0, 4)
		t.eq(#impacts, 4, "4 impacts")
		t.ok(near(d.hp, Combat.Health.Max - 14), "PV " .. d.hp)
		t.eq(freeBetween, false, "la cible reste en Stun entre les coups 1 et 4")
		t.ok(results[4].knockback ~= nil and results[4].ragdoll, "finisher : knockback puis ragdoll")
		t.eq(results[4].knockback.distance, Combat.M1.Finisher.KnockbackDistance, "CA-CBT-005-1 distance 25")
		for index = 2, 4 do
			local gap = impacts[index] - impacts[index - 1]
			t.ok(gap < Combat.M1.HitStun + Combat.M1.HitStop, "écart " .. gap .. " < stun prolongé")
		end
	end)

	t.test("TA-CBT-001-1 : un appui 0,6 s après la fin de récupération du coup 2 relance le coup 1", function()
		local a, d = new("A"), new("D", 0, true)
		local tEnd = combo(a, d, 0, 2)
		run({ a, d }, tEnd, tEnd + 1)
		t.eq(a.state, "Neutral")
		local recoveryEnd = a.m1.lastRecoveryEnd
		t.eq(a.m1.chain, 2)
		local ok = Fighter.tryM1(a, recoveryEnd + 0.6, 9)
		t.ok(ok, "accepté")
		t.eq(a.attack.step, 1, "retour de chaîne")
		local b = new("B")
		Fighter.tryM1(b, 0, 1)
		run({ b }, 0, 0.5)
		Fighter.tryM1(b, b.m1.lastRecoveryEnd + 0.4, 2)
		t.eq(b.attack.step, 2, "dans la fenêtre de 0,5 s : coup 2")
	end)

	t.test("TA-CBT-001-2 : après le coup 4, M1 refusé à +0,9 s et accepté à +1,1 s", function()
		local a, d = new("A"), new("D", 0, true)
		local tEnd = combo(a, d, 0, 4)
		run({ a, d }, tEnd, tEnd + 0.5)
		local recoveryEnd = a.m1.lastRecoveryEnd
		local ok, reason = Fighter.tryM1(a, recoveryEnd + 0.9, 10)
		t.eq(ok, false)
		t.eq(reason, "endlag")
		ok = Fighter.tryM1(a, recoveryEnd + 1.1, 11)
		t.ok(ok, "accepté à 1,1 s")
		t.eq(a.attack.step, 1)
	end)

	-- T-018 (critère 8) : ce test attendait le refus « m1_interval » d'un appui à 0,2 s (règle appliquée à l'arrivée).
	-- HYP-T006-02 : l'intervalle s'applique au début du coup ; l'appui à 0,2 s est mémorisé (alpha-gameplay.md §2.3).
	t.test("TA-CBT-001-3 (a) : M1 à 0 puis à 0,20 s : mémorisé, 2e coup à 0,35 s, jamais avant 0,30 s", function()
		local a = new("A")
		t.ok(Fighter.tryM1(a, 0, 1))
		local ok, reason = Fighter.tryM1(a, 0.2, 2)
		t.eq(ok, true)
		t.eq(reason, "queued")
		local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
		local startedAt
		run({ a }, 0.2, 0.6, function(time)
			if startedAt == nil and a.attack and a.attack.step == 2 then
				startedAt = time
				t.ok(time >= Combat.M1.ServerMinInterval, "jamais avant 0,30 s")
			end
		end)
		t.ok(startedAt ~= nil, "2e coup démarré")
		t.ok(near(a.attack.startAt, cadence), "démarre à 0,35 s : " .. tostring(a.attack.startAt))
		t.ok(startedAt - cadence <= DT + EPS, "observé au pas de simulation suivant")
		t.eq(a.attack.seq, 2)
	end)

	t.test(
		"TA-CBT-001-6 (V-04) : fenêtre du buffer sur la fin nominale, exécution à la fin réelle (hit-stop)",
		function()
			local a, d = new("A"), new("D", 0, true)
			local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
			local stop = Combat.M1.HitStop
			t.ok(Fighter.tryM1(a, 0, 1))
			local impact1 = Combat.M1.Startup
			Fighter.update(a, impact1)
			Fighter.update(d, impact1)
			t.eq(strike(a, d, impact1).outcome, "hit", "le coup 1 touche")
			t.ok(near(a.attack.recoveryEnd, cadence + stop), "fin réelle à 0,40 s")
			t.ok(near(a.attack.nominalRecoveryEnd, cadence), "fin nominale à 0,35 s, non prolongée")
			local ok, reason = Fighter.tryM1(a, 0.16, 2)
			t.ok(ok and reason == "queued", "0,16 s : mémorisé (fenêtre ouverte à 0,15 s) : " .. tostring(reason))
			run({ a, d }, 0.16, cadence + stop)
			t.eq(a.attack.step, 2)
			t.ok(near(a.attack.startAt, cadence + stop), "2e coup démarré à 0,40 s : " .. tostring(a.attack.startAt))
			t.ok(near(a.attack.nominalRecoveryEnd, 2 * cadence), "début nominal 0,35 s, fin nominale 0,70 s")
			-- Le 2e coup touche aussi : sa fin réelle passe à 0,80 s.
			local impact2 = a.attack.activeAt
			Fighter.update(a, impact2)
			Fighter.update(d, impact2)
			t.eq(strike(a, d, impact2).outcome, "hit", "le coup 2 touche")
			local realEnd2 = a.attack.recoveryEnd
			t.ok(near(realEnd2, 2 * (cadence + stop)), "fin réelle du 2e à 0,80 s")
			local ok2, reason2 = Fighter.tryM1(a, 0.51, 3)
			t.ok(
				ok2 and reason2 == "queued",
				"0,51 s : mémorisé (fenêtre nominale ouverte à 0,50 s) : " .. tostring(reason2)
			)
			run({ a, d }, 0.51, realEnd2 + DT)
			t.eq(a.attack.step, 3)
			t.ok(near(a.attack.startAt, realEnd2), "3e coup à la fin réelle du 2e")
			t.ok(near(a.attack.nominalRecoveryEnd, 3 * cadence), "fin nominale du 3e : 1,05 s")
		end
	)

	-- Garantie AG-10 (fiche T-018, risques) : jamais moins de ServerMinInterval entre deux débuts de coup, y compris
	-- après une frappe d'élan (démarrage nul, récupération finie 0,25 s après le début) : l'appui mémorisé est abandonné.
	t.test(
		"Exécution d'un appui mémorisé : ServerMinInterval vérifié au début du coup (frappe d'élan)",
		function()
			local f = new("F")
			Fighter.startDash(f, 0, "Offensive", Dash.Offensive.Duration, 0, false)
			Fighter.update(f, Dash.Offensive.Duration)
			local t0 = Dash.Offensive.Duration
			t.ok((Fighter.tryM1(f, t0, 1, true)), "frappe d'élan acceptée")
			t.eq(f.attack.momentum, true)
			local length = Dash.Offensive.MomentumStrikeStartup + Combat.M1.Active + Combat.M1.Recovery
			t.ok(length < Combat.M1.ServerMinInterval, "précondition : coup plus court que l'intervalle minimal")
			t.ok(near(f.attack.nominalRecoveryEnd, t0 + length), "fin nominale de la frappe d'élan")
			local ok, reason = Fighter.tryM1(f, t0 + length - Combat.M1.InputBuffer + 0.01, 2)
			t.ok(ok and reason == "queued", "mémorisé : " .. tostring(reason))
			local events = run({ f }, t0 + length - Combat.M1.InputBuffer + 0.01, t0 + 1)
			for _, e in events do
				t.ok(e.type ~= "AttackStarted", "aucun coup démarré à " .. tostring(e.at))
			end
			t.eq(f.attack, nil)
			t.eq(f.pendingM1, nil, "abandon silencieux (V-02)")
			t.eq(f.state, "Neutral")
		end
	)

	t.test("Buffer M1 : un appui pendant la récupération démarre à la fin de celle-ci (pas avant)", function()
		local a = new("A")
		Fighter.tryM1(a, 0, 1)
		local ok, reason = Fighter.tryM1(a, 0.31, 2)
		t.ok(ok and reason == "queued", "mis en attente")
		local events = run({ a }, 0.31, 0.36)
		t.eq(a.attack.step, 2, "coup 2 démarré")
		t.ok(near(a.attack.startAt, Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery), "démarre à 0,35")
		local started = false
		for _, e in events do
			if e.type == "AttackStarted" then
				started = true
			end
		end
		t.ok(started, "événement AttackStarted pour le service")
	end)

	t.test("TA-CBT-001-4 / RG-CBT-02 : une activation touche au plus MaxTargets cibles, une fois chacune", function()
		local a = new("A")
		Fighter.tryM1(a, 0, 1)
		local count = 0
		for _, key in { "d1", "d2", "d3", "d4", "d1" } do
			if Fighter.registerTarget(a.attack, key) then
				count += 1
			end
		end
		t.eq(count, Combat.M1.MaxTargets)
	end)

	t.test("Interruption (A5) : un coup reçu pendant le démarrage annule le M1 et remet la chaîne à 1", function()
		local a, b = new("A"), new("B")
		Fighter.tryM1(a, 0, 1)
		run({ a }, 0, 0.5)
		Fighter.tryM1(a, 0.5, 2)
		t.eq(a.attack.step, 2)
		Fighter.tryM1(b, 0.45, 1)
		run({ a, b }, 0.45, 0.56)
		local r = strike(b, a, 0.56)
		t.ok(r and r.outcome == "hit", "touché")
		t.eq(a.attack, nil, "M1 annulé")
		t.eq(a.m1.chain, 0, "chaîne remise à zéro")
		t.eq(a.state, "Stunned")
	end)

	t.test("TA-CBT-002-1 : lourde sur mannequin statique : 8 dégâts et knockback de 15 studs", function()
		local a, d = new("A"), new("D", 0, true)
		t.ok(Fighter.tryHeavy(a, 0, 1))
		local result
		run({ a, d }, 0, 1, function(time)
			result = result or strike(a, d, time)
		end)
		t.ok(result ~= nil, "impact")
		t.ok(near(Combat.Health.Max - d.hp, Combat.Heavy.Damage), "8 dégâts")
		t.eq(result.knockback.distance, Combat.Heavy.KnockbackDistance)
		t.ok(near(result.knockback.duration, Combat.Heavy.KnockbackDuration), "durée")
	end)

	t.test("TA-CBT-002-2 : seconde lourde refusée 4,5 s après la fin de la première, acceptée à 5,1 s", function()
		local a = new("A")
		Fighter.tryHeavy(a, 0, 1)
		local endAt
		run({ a }, 0, 2, function(time)
			if endAt == nil and a.state == "Neutral" then
				endAt = a.cooldowns[Combat.Tech.HeavyCooldownKey] - Combat.Heavy.Cooldown
			end
		end)
		local ok, reason = Fighter.tryHeavy(a, endAt + 4.5, 2)
		t.eq(ok, false)
		t.eq(reason, "cooldown")
		t.ok(Fighter.tryHeavy(a, endAt + 5.1, 3), "acceptée")
	end)

	t.test("CA-CBT-002-1 : une lourde sur une cible en garde de face brise la garde (20 essais sur 20)", function()
		for trial = 1, 20 do
			local a, d = new("A"), new("D")
			local t0 = trial * 0.01
			Fighter.setBlock(d, t0, true, 0)
			Fighter.tryHeavy(a, t0, 1)
			local result
			run({ a, d }, t0, t0 + 1, function(time)
				result = result or strike(a, d, time, true)
			end)
			t.ok(result and result.outcome == "guardBreak", "essai " .. trial)
			t.eq(d.guard, 0)
			t.eq(d.sub, "GuardBreak")
			t.ok(near(Combat.Health.Max - d.hp, Combat.Heavy.Damage), "8 dégâts non réduits")
			t.eq(result.knockback, nil, "IC-05 : pas de knockback")
		end
	end)

	t.test("CA-CBT-002-2 : un M1 reçu pendant le démarrage annule la lourde ; son cooldown démarre", function()
		local a, b = new("A"), new("B")
		Fighter.tryHeavy(a, 0, 1)
		Fighter.tryM1(b, 0.1, 1)
		local result
		run({ a, b }, 0.1, 0.3, function(time)
			result = result or strike(b, a, time)
		end)
		t.ok(result and result.outcome == "hit", "touché pendant le démarrage")
		t.eq(a.attack, nil, "lourde annulée")
		t.ok(a.cooldowns[Combat.Tech.HeavyCooldownKey] ~= nil, "cooldown démarré")
		t.ok(a.cooldowns[Combat.Tech.HeavyCooldownKey] > 0.2 + Combat.Heavy.Cooldown - 0.1, "depuis l'interruption")
	end)

	t.test(
		"CA-CBT-003-1 : 7 M1 bloqués consécutifs brisent la garde ; TA-CBT-003-1 : 0,6 PV et 15 de garde",
		function()
			local d = new("D")
			Fighter.setBlock(d, 0, true, 0)
			local hit = Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1)
			hit.fromFront = true
			local first = Fighter.receiveHit(nil, d, hit, 1)
			t.eq(first.outcome, "blocked")
			t.ok(near(Combat.Health.Max - d.hp, 0.6), "0,6 PV")
			t.eq(d.guard, Combat.Guard.Max - Combat.Guard.DamageM1)
			t.eq(first.prevented, 2.4, "dégâts empêchés journalisés")
			local broken = false
			for index = 2, 7 do
				local r = Fighter.receiveHit(nil, d, hit, 1 + index * 0.1)
				if index < 7 then
					t.eq(r.outcome, "blocked", "coup " .. index)
				end
				broken = r.guardBroken
			end
			t.ok(broken, "garde brisée au 7e coup")
			t.eq(d.state, "Stunned")
			run({ d }, 1.7, 1.7 + Combat.Guard.BreakStun + 0.1)
			t.eq(d.guard, Combat.Guard.RestoreAfterBreak, "IC-06 : garde rendue à 100")
		end
	)

	t.test("CA-CBT-003-2 : un coup de dos sur un joueur en garde inflige des dégâts pleins", function()
		local d = new("D")
		Fighter.setBlock(d, 0, true, 0)
		local hit = Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1)
		hit.fromFront = false
		local r = Fighter.receiveHit(nil, d, hit, 1)
		t.eq(r.outcome, "hit")
		t.ok(near(Combat.Health.Max - d.hp, 3), "3 PV")
		t.eq(d.state, "Stunned")
	end)

	t.test("TA-CBT-003-2 : garde à 40, après 1,5 s sans coup puis 2,0 s, la garde vaut 80 ± 2", function()
		local d = new("D")
		d.guard = 40
		d.lastBlockedHitAt = 0
		d.guardAt = 0
		Fighter.update(d, 1.5)
		t.ok(near(d.guard, 40, 0.01), "pas de régénération pendant le délai")
		Fighter.update(d, 3.5)
		t.ok(math.abs(d.guard - 80) <= 2, "garde " .. d.guard)
	end)

	t.test("TA-CBT-004-1 : garde levée 0,15 s avant l'impact d'un M1 : parade, 0 dégât, attaquant 1,0 s", function()
		local a, d = new("A"), new("D")
		Fighter.tryM1(a, 0, 1)
		local impact = Combat.M1.Startup
		Fighter.setBlock(d, impact - 0.15, true, 0)
		local result
		run({ a, d }, 0, 0.2, function(time)
			result = result or strike(a, d, time)
		end)
		t.eq(result.outcome, "parried")
		t.eq(d.hp, Combat.Health.Max)
		t.eq(d.guard, Combat.Guard.Max, "pas de perte de garde")
		t.eq(d.state, "Blocking", "le défenseur reste en garde")
		t.eq(a.state, "Stunned")
		t.eq(a.attack, nil, "action de l'attaquant annulée")
		t.ok(math.abs((a.stateEnd - impact) - Combat.Parry.AttackerStun) <= 0.05 + DT, "stun 1,0 s ± 0,05")
		t.eq(result.prevented, Combat.M1.Damage[1], "dégâts empêchés")
	end)

	t.test("TA-CBT-004-2 : garde levée 0,30 s avant l'impact : blocage normal", function()
		local a, d = new("A"), new("D")
		Fighter.setBlock(d, 0, true, 0)
		Fighter.tryM1(a, 0.2, 1)
		local result
		run({ a, d }, 0.2, 0.4, function(time)
			result = result or strike(a, d, time)
		end)
		t.eq(result.outcome, "blocked")
		t.ok(near(Combat.Health.Max - d.hp, 0.6))
		t.eq(d.guard, Combat.Guard.Max - Combat.Guard.DamageM1)
	end)

	t.test("TA-CBT-004-3 : garde levée 0,10 s avant une lourde : garde brisée, pas de parade", function()
		local a, d = new("A"), new("D")
		Fighter.tryHeavy(a, 0, 1)
		Fighter.setBlock(d, Combat.Heavy.Startup - 0.1, true, 0)
		local result
		run({ a, d }, 0, 0.7, function(time)
			result = result or strike(a, d, time)
		end)
		t.eq(result.outcome, "guardBreak")
	end)

	t.test("CA-CBT-004-1 : marteler Garde (> 3 fois/s) ne produit aucune parade (10 attaques)", function()
		local d = new("D")
		local parries = 0
		local time = 0
		local attacks = 0
		local nextAttack = 1
		while attacks < 10 do
			Fighter.setBlock(d, time, true, 0)
			if time >= nextAttack then
				attacks += 1
				nextAttack += 1
				local hit = Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1)
				hit.fromFront = true
				local r = Fighter.receiveHit(nil, d, hit, time + 0.05)
				if r.outcome == "parried" then
					parries += 1
				end
			end
			Fighter.setBlock(d, time + 0.1, false, 0)
			time += 0.25 -- 4 appuis par seconde
		end
		t.eq(parries, 0)
	end)

	t.test("CA-CBT-004-1 série (b) et TA-CBT-004-4 : maintien 0,305 s, relâchement 0,015 s (IC-11)", function()
		local presses = seriesB()
		for k = 0, 9 do
			local impact = k * SERIES_B_CYCLE + Combat.M1.Startup
			local r, d = guardScenario(held(presses, SERIES_B_HOLD), impact)
			t.ok(r ~= nil, "impact k = " .. k)
			if k <= 2 then
				t.eq(r.outcome, "parried", "k = " .. k .. " : paré")
			else
				t.ok(isBlockedHit(r), "k = " .. k .. " : bloqué (dégâts × 0,2) et non paré : " .. r.outcome)
				t.eq(d.state, "Blocking", "k = " .. k .. " : la garde protège pendant le verrou")
			end
		end
		local late = guardScenario(held(presses, SERIES_B_HOLD), 1.96)
		t.ok(isBlockedHit(late), "impact à 1,96 s : bloqué, non paré : " .. late.outcome)
	end)

	t.test("CA-CBT-004-1 série (b), témoin : sans la règle du nombre d'appuis, la parade revient", function()
		local saved = Combat.Parry.AntiSpamMaxPresses
		Combat.Parry.AntiSpamMaxPresses = math.huge
		local ok, err = pcall(function()
			local parriedLate = 0
			for k = 3, 9 do
				local r = guardScenario(held(seriesB(), SERIES_B_HOLD), k * SERIES_B_CYCLE + Combat.M1.Startup)
				if r and r.outcome == "parried" then
					parriedLate += 1
				end
			end
			local late = guardScenario(held(seriesB(), SERIES_B_HOLD), 1.96)
			if late and late.outcome == "parried" then
				parriedLate += 1
			end
			t.ok(parriedLate >= 1, "au moins une parade après 0,96 s sans la règle : " .. parriedLate)
		end)
		Combat.Parry.AntiSpamMaxPresses = saved
		t.eq(Combat.Parry.AntiSpamMaxPresses, saved, "valeur restaurée")
		if not ok then
			error(err, 0)
		end
	end)

	t.test("TA-CBT-004-5 (V-01) : fenêtre glissante ]t − 1,0 s ; t], appuis tenus 0,31 s", function()
		local hold = 0.31
		local a = guardScenario(held({ 0.00, 0.33, 0.66, 1.00 }, hold), 1.10)
		t.eq(a.outcome, "parried", "(a) 4e appui à 1,00 s pile du 1er : aucun verrou, paré")
		local b = guardScenario(held({ 0.00, 0.33, 0.66, 0.99 }, hold), 1.09)
		t.ok(isBlockedHit(b), "(b) 4 appuis en moins de 1,0 s : bloqué, non paré : " .. b.outcome)
	end)

	t.test("IC-11 : définition et datation de l'appui de garde ; début de round", function()
		local hold = 0.31
		-- (c) Garde déjà tenue : les intentions répétées ne comptent pas.
		local c = held({ 0.00, 0.33, 0.66 }, hold)
		table.insert(c, { at = 0.70, kind = "down" })
		table.insert(c, { at = 0.72, kind = "down" })
		t.eq(guardScenario(c, 0.76).outcome, "parried", "(c) intentions reçues garde tenue : non comptées")
		-- (d) Intention refusée (« disabled ») : non comptée. Elle est relâchée à 0,74 s, pendant la désactivation.
		local refusedReason
		local dCase = held({ 0.00, 0.33, 0.99 }, hold)
		table.insert(dCase, {
			at = 0.65,
			kind = function(f, at)
				Fighter.setEnabled(f, false, at)
			end,
		})
		table.insert(dCase, {
			at = 0.70,
			kind = function(f, at)
				local _, why = Fighter.setBlock(f, at, true, 0)
				refusedReason = why
			end,
		})
		table.insert(dCase, { at = 0.74, kind = "up" })
		table.insert(dCase, {
			at = 0.75,
			kind = function(f, at)
				Fighter.setEnabled(f, true, at)
			end,
		})
		t.eq(guardScenario(dCase, 1.09).outcome, "parried", "(d) intention refusée : non comptée")
		t.eq(refusedReason, "disabled")
		-- (e) Début de round : Fighter.reset vide l'historique des appuis (et le verrou).
		local resetAt = 3.00
		local eCase = held(seriesB(), SERIES_B_HOLD, resetAt)
		local cleared
		table.insert(eCase, {
			at = resetAt,
			kind = function(f, at)
				Fighter.reset(f, at, true)
				cleared = #f.guardPresses
			end,
		})
		table.insert(eCase, { at = 3.10, kind = "down" })
		t.eq(guardScenario(eCase, 3.20).outcome, "parried", "(e) appui après le début de round : paré")
		t.eq(cleared, 0, "(e) historique vidé par Fighter.reset")
		-- (f) Datation : l'appui compte à son arrivée (1,05 s), pas à t_g compensé de la latence (0,95 s).
		local fCase = held({ 0.00, 0.33, 0.66 }, hold)
		table.insert(fCase, { at = 1.05, kind = "down", latency = 0.10 })
		local r, d = guardScenario(fCase, 1.10)
		t.ok(near(d.blockStart, 0.95), "t_g compensé : " .. tostring(d.blockStart))
		t.eq(r.outcome, "parried", "(f) appui daté à son arrivée : hors fenêtre de l'appui de 0,00 s")
	end)

	t.test("Parade : compensation de latence bornée à LatencyCompensationMax", function()
		local d = new("D")
		Fighter.setBlock(d, 1, true, 10)
		t.ok(near(d.blockStart, 1 - Combat.Parry.LatencyCompensationMax), "t_g borné")
	end)

	t.test("TA-CBT-005-1 : un M1 sur un ragdoll inflige 50 % ; le ragdoll se termine à l'heure prévue", function()
		local d = new("D", 0, true)
		local finisher = Fighter.hitSpecFor({ kind = "M1", step = 4 }, 1)
		finisher.hitStop = 0
		local r = Fighter.receiveHit(nil, d, finisher, 0)
		t.ok(r.ragdoll)
		local ragdollStart
		run({ d }, 0, 1, function(time)
			if ragdollStart == nil and d.state == "Ragdoll" then
				ragdollStart = time
			end
		end)
		local expectedEnd = d.stateEnd
		local hp = d.hp
		local light = Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1)
		local r2 = Fighter.receiveHit(nil, d, light, 1)
		t.ok(near(hp - d.hp, 1.5), "3 x 0,5 = 1,5")
		t.eq(r2.outcome, "hit")
		t.eq(d.state, "Ragdoll", "le ragdoll n'est pas remplacé")
		t.eq(d.stateEnd, expectedEnd, "ni prolongé")
		t.ok(near(expectedEnd, Combat.M1.Finisher.KnockbackDuration + Combat.M1.Finisher.RagdollDuration), "fin")
	end)

	t.test("TA-CBT-005-2 (partie pure) : finisher puis impact de mur : 5 + 2 = 7 PV", function()
		local a, d = new("A"), new("D", 0, true)
		local finisher = Fighter.hitSpecFor({ kind = "M1", step = 4 }, 1)
		Fighter.receiveHit(a, d, finisher, 0)
		local wall = {
			attackId = "WallImpact",
			damage = Combat.Reactions.WallImpactDamage,
			environmental = true,
			unblockable = true,
		}
		local r = Fighter.receiveHit(a, d, wall, 0.2)
		t.eq(r.outcome, "hit")
		t.ok(near(Combat.Health.Max - d.hp, 7), "7 PV")
		t.eq(d.sub, "Knockback", "la réaction en cours continue")
	end)

	t.test("TA-CBT-005-3 : un finisher reçu 1,0 s après un relevé produit un flinch de 0,2 s", function()
		local d = new("D", 0, true)
		local finisher = Fighter.hitSpecFor({ kind = "M1", step = 4 }, 1)
		finisher.hitStop = 0
		Fighter.receiveHit(nil, d, finisher, 0)
		local wakeEnd
		run({ d }, 0, 3, function(time)
			if wakeEnd == nil and d.state == "Neutral" then
				wakeEnd = time
			end
		end)
		t.ok(wakeEnd ~= nil, "relevé terminé")
		local r = Fighter.receiveHit(nil, d, finisher, wakeEnd + 1.0)
		t.ok(r.flinch, "flinch")
		t.eq(r.knockback, nil, "sans knockback")
		t.eq(r.ragdoll, false)
		t.eq(d.sub, "Flinch")
		t.ok(near(d.stateEnd - (wakeEnd + 1.0), Combat.Reactions.AntiReRagdollFlinch), "0,2 s")
	end)

	t.test("Relevé : intouchable, puis Neutre avec invulnérabilité de 0,5 s", function()
		local d = new("D", 0, true)
		local finisher = Fighter.hitSpecFor({ kind = "M1", step = 4 }, 1)
		finisher.hitStop = 0
		Fighter.receiveHit(nil, d, finisher, 0)
		local sawGettingUp = false
		local tNeutral
		run({ d }, 0, 3, function(time)
			if d.state == "GettingUp" then
				sawGettingUp = true
				local r = Fighter.receiveHit(nil, d, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), time)
				t.eq(r.outcome, "ignored")
			elseif tNeutral == nil and d.state == "Neutral" then
				tNeutral = time
			end
		end)
		t.ok(sawGettingUp)
		local r = Fighter.receiveHit(nil, d, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), tNeutral + 0.3)
		t.eq(r.reason, "invulnerable")
	end)

	t.test("Stun : nouvelle durée = max(reste, durée du coup) ; hit-stop prolonge le stun", function()
		local d = new("D")
		local stun = { attackId = "x", damage = 1, reaction = { Type = "Stun", Duration = 1.0 }, hitStop = 0 }
		Fighter.receiveHit(nil, d, stun, 0)
		local short = { attackId = "y", damage = 1, reaction = { Type = "Stun", Duration = 0.2 }, hitStop = 0 }
		Fighter.receiveHit(nil, d, short, 0.1)
		t.ok(near(d.stateEnd, 1.0), "max conservé")
		local withStop = { attackId = "z", damage = 1, reaction = { Type = "Stun", Duration = 1.0 }, hitStop = 0.05 }
		Fighter.receiveHit(nil, d, withStop, 0.5)
		t.ok(near(d.stateEnd, 1.55), "1,5 + 0,05")
	end)

	t.test("Échange de coups (§3.6 règle 6) : attaque active de B encore évaluée 0,05 s, puis annulée", function()
		local a, b = new("A"), new("B")
		Fighter.tryM1(a, 0, 1)
		Fighter.tryM1(b, 0, 1)
		run({ a, b }, 0, Combat.M1.Startup + DT)
		local r = strike(a, b, Combat.M1.Startup + DT)
		t.eq(r.outcome, "hit")
		local tHit = Combat.M1.Startup + DT
		t.ok(Fighter.isAttackLive(b, tHit + 0.03), "encore évaluée")
		local back = strike(b, a, tHit + 0.03)
		t.ok(back and back.outcome == "hit", "CA-CBT-006-3 : les deux reçoivent des dégâts")
		run({ a, b }, tHit, tHit + Combat.Hitbox.TradeWindow + DT)
		t.eq(b.attack, nil, "annulée après la fenêtre")
	end)

	t.test("CA-CBT-008-1 / RG-CBT-18 : libération à 3,0 s de temps verrouillé, invulnérable 1,0 s", function()
		local a, d = new("A"), new("D")
		local stun = { attackId = "s", damage = 0.5, reaction = { Type = "Stun", Duration = 0.45 }, hitStop = 0 }
		local released
		local firstLocked
		local time = 0
		while time < 6 and released == nil do
			Fighter.receiveHit(a, d, stun, time)
			if firstLocked == nil and d.state == "Stunned" then
				firstLocked = time
			end
			local events = run({ d }, time, time + 0.3)
			for _, e in events do
				if e.type == "Released" then
					released = e
				end
			end
			time += 0.3
		end
		t.ok(released ~= nil, "libération")
		t.ok(math.abs(released.at - firstLocked - Combat.AntiCombo.ReleaseThreshold) <= 0.05, "à 3,0 s ± 0,05")
		t.eq(released.from, "A", "repoussée à l'opposé du dernier attaquant")
		t.eq(d.state, "Neutral")
		t.eq(d.combo.hits, 0)
		local r = Fighter.receiveHit(a, d, stun, released.at + 0.9)
		t.eq(r.reason, "invulnerable")
		local grab = { attackId = "g", damage = 1, isGrab = true, unblockable = true }
		t.eq(Fighter.receiveHit(a, d, grab, released.at + 0.95).outcome, "ignored", "insaisissable")
	end)

	t.test("Anti-combo : 0,8 s hors stun remettent les compteurs à 0 ; coups bloqués non comptés", function()
		local d = new("D")
		local stun = { attackId = "s", damage = 1, reaction = { Type = "Stun", Duration = 0.2 }, hitStop = 0 }
		Fighter.receiveHit(nil, d, stun, 0)
		Fighter.receiveHit(nil, d, stun, 0.1)
		t.eq(d.combo.hits, 2)
		run({ d }, 0.1, 1.2)
		Fighter.receiveHit(nil, d, stun, 1.2)
		t.eq(d.combo.hits, 1, "remis à zéro puis 1")
		local e = new("E")
		Fighter.setBlock(e, 0, true, 0)
		local m1 = Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1)
		Fighter.receiveHit(nil, e, m1, 1)
		t.eq(e.combo.hits, 0, "bloqué : non compté")
	end)

	t.test("Atténuation appliquée au 7e coup non bloqué de la chaîne (CA-CBT-008-2)", function()
		local d = new("D")
		local hit = { attackId = "h", damage = 10, reaction = { Type = "Stun", Duration = 0.4 }, hitStop = 0 }
		local finals = {}
		for index = 1, 8 do
			local r = Fighter.receiveHit(nil, d, hit, index * 0.1)
			finals[index] = r.final
		end
		t.eq(finals[6], 10)
		t.eq(finals[7], 9)
		t.eq(finals[8], 8)
	end)

	t.test("KO : PV ≤ 0 -> Mort, crédité au dernier attaquant ; intouchable ensuite", function()
		local a, d = new("A"), new("D")
		d.hp = 2
		local r = Fighter.receiveHit(a, d, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), 1)
		t.ok(r.ko)
		t.eq(r.killer, "A")
		t.eq(d.state, "Dead")
		t.eq(d.hp, 0)
		t.eq(Fighter.receiveHit(a, d, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), 1.1).outcome, "ignored")
	end)

	t.test("Éveil : +1,5 par dégât infligé, +1,0 par dégât subi, rien contre un mannequin", function()
		local a, b, dummy = new("A"), new("B"), new("M", 0, true)
		Fighter.receiveHit(a, b, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), 1)
		t.ok(near(a.awakening, 4.5))
		t.ok(near(b.awakening, 3))
		Fighter.receiveHit(a, dummy, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), 2)
		t.ok(near(a.awakening, 4.5), "aucun gain contre un mannequin")
	end)

	t.test("TA-CBT-010-1 : reset de round : PV, garde, cooldowns remis, jauge d'Éveil conservée", function()
		local a = new("A")
		a.awakening = 42
		a.hp = 10
		a.guard = 5
		a.cooldowns.Heavy = 99
		Fighter.reset(a, 10, true)
		t.eq(a.awakening, 42)
		t.eq(a.hp, Combat.Health.Max)
		t.eq(a.guard, Combat.Guard.Max)
		t.eq(a.cooldowns.Heavy, nil)
		Fighter.reset(a, 11, false)
		t.eq(a.awakening, 0, "début de match")
	end)

	t.test("setEnabled(false) : intentions refusées et coups ignorés (préparation, cérémonie)", function()
		local a = new("A")
		Fighter.setEnabled(a, false, 0)
		local ok, reason = Fighter.tryM1(a, 1, 1)
		t.eq(ok, false)
		t.eq(reason, "disabled")
		t.eq(Fighter.receiveHit(nil, a, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), 1).outcome, "ignored")
	end)

	t.test("TA-ETAT-1 : une intention interdite par 10.0.3 est refusée sans effet (12 états)", function()
		local function inState(state: string): any
			local f = new("F", 0)
			if state == "AttackActive" then
				Fighter.tryHeavy(f, 0, 1)
			elseif state == "AttackRecovery" then
				Fighter.tryHeavy(f, 0, 1)
				Fighter.update(f, Combat.Heavy.Startup + Combat.Heavy.Active + 0.01)
			elseif state == "Blocking" then
				Fighter.setBlock(f, 0, true, 0)
			elseif state == "Dashing" then
				Fighter.startDash(f, 0, "Lateral", 10, 0, false)
			elseif state ~= "Neutral" then
				f.state = state
				f.stateEnd = 100
			end
			assert(f.state == state, "préparation " .. state)
			return f
		end
		local DashRules = require("../src/shared/Combat/DashRules")
		local checked = 0
		for _, state in FighterState.States do
			local now = 0.02
			if FighterState.permission(state :: any, "Attack") == false then
				local f = inState(state)
				local before = f.state
				t.eq((Fighter.tryM1(f, now, 1)), false, state .. "/M1")
				t.eq((Fighter.tryHeavy(f, now, 1)), false, state .. "/Heavy")
				t.eq(f.state, before, state .. " inchangé")
				checked += 1
			end
			if FighterState.permission(state :: any, "Dash") == false then
				local f = inState(state)
				t.eq((DashRules.canDash(f, now, "Lateral", false)), false, state .. "/Dash")
				checked += 1
			end
			if FighterState.permission(state :: any, "Block") == false and state ~= "Blocking" then
				local f = inState(state)
				t.eq((Fighter.setBlock(f, now, true, 0)), false, state .. "/Block")
				t.eq(f.state, state, state .. " inchangé (garde)")
				checked += 1
			end
			for _, action in { "Ability", "Ultimate" } do
				if FighterState.permission(state :: any, action :: any) == false then
					local f = inState(state)
					f.awakening = Combat.Awakening.Max -- seul l'état peut motiver le refus
					local spec = { action = action, startup = 0.35, active = 0.1, recovery = 0.2 }
					local ok, reason = Fighter.startAction(f, now, spec)
					t.eq(ok, false, state .. "/" .. action)
					t.eq(reason, "state", state .. "/" .. action .. " motif")
					t.eq(f.state, state, state .. " inchangé (" .. action .. ")")
					checked += 1
				end
			end
			if FighterState.permission(state :: any, "Hittable") == false then
				local f = inState(state)
				local r = Fighter.receiveHit(nil, f, Fighter.hitSpecFor({ kind = "M1", step = 1 }, 1), now)
				t.eq(r.outcome, "ignored", state .. "/Hittable")
				checked += 1
			end
		end
		t.ok(checked >= 30, "combinaisons vérifiées : " .. checked)
		-- IC-08 : ni M1 ni dash depuis la récupération d'une lourde.
		local f = inState("AttackRecovery")
		t.eq((Fighter.tryM1(f, 0.7, 2)), false, "M1 depuis récupération de lourde")
		t.eq((DashRules.canDash(f, 0.7, "Lateral", false)), false, "dash depuis récupération de lourde")
	end)

	t.test("TA-ETAT-2 : aucune transition hors du diagramme pendant un combat simulé", function()
		local a, b = new("A"), new("B")
		local all = {}
		for step = 0, 40 do
			local time = step * 0.37
			for _, e in Fighter.update(a, time) do
				table.insert(all, e)
			end
			Fighter.tryM1(a, time, step)
			Fighter.setBlock(b, time, step % 3 == 0, 0)
			if Fighter.isAttackLive(a, time + 0.12) then
				local r = strike(a, b, time + 0.12)
				if r then
					for _, e in r.events do
						table.insert(all, e)
					end
				end
			end
			for _, e in Fighter.update(b, time + 0.2) do
				table.insert(all, e)
			end
		end
		for _, e in all do
			t.ok(e.type ~= "InvalidTransition", "transition " .. tostring(e.from) .. " -> " .. tostring(e.to))
		end
	end)
end
