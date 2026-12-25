--!strict
-- T-010 : kits Rubber Brawler et Void Sorcerer, cadre d'ultime (FON-CHR-002, FON-CHR-003, FON-ULT-001).
-- La doublure CombatApi s'appuie sur la VRAIE logique de combat de T-009 (Combat/Session) : états, cooldowns,
-- garde, parade, anti-combo, jauge et journal sont ceux du serveur. Le monde (positions, sol, murs) est simulé.
local Combat = require("../src/shared/Config/Combat")
local Damage = require("../src/shared/Combat/Damage")
local Fighters = require("../src/shared/Config/Fighters")
local PinCounter = require("../src/shared/Fighters/PinCounter")
local Runtime = require("../src/shared/Fighters/Runtime")
local Session = require("../src/shared/Combat/Session")

local DT = 1 / 60
local EPS = 1e-6
local ROOT_Y = Fighters.Tech.RootHeightAboveGround
local FORWARD = { X = 0, Y = 0, Z = -1 }

local function V(x: number, y: number, z: number): any
	return { X = x, Y = y, Z = z }
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in value do
		out[k] = deepCopy(v)
	end
	return out
end

-- Murs : plans infinis x = at ou z = at.
local function crossing(walls: { any }, a: any, b: any): number?
	local best = nil
	local length = math.sqrt((b.X - a.X) ^ 2 + (b.Y - a.Y) ^ 2 + (b.Z - a.Z) ^ 2)
	for _, wall in walls do
		local p, q = a[wall.axis], b[wall.axis]
		if (p - wall.at) * (q - wall.at) < 0 then
			local dist = (wall.at - p) / (q - p) * length
			if best == nil or dist < best then
				best = dist
			end
		end
	end
	return best
end

local function newWorld(config: any?): any
	local w = {
		now = 0,
		pos = {},
		look = {},
		matches = {},
		fighter = {},
		walls = {},
		holes = {},
		air = {},
		events = {},
		motions = {},
		pinned = {},
		broken = {}, -- S-06 : personnages dont le déplacement scripté lève une erreur
		logs = {},
	}
	-- Même compteur que le module serveur Services/Fighters/Pin (S-04) : `pinned` reflète l'ancrage réel.
	local reasons = Fighters.Tech.PinReasons
	w.pins = PinCounter.new({
		apply = function(key, pinned)
			w.pinned[key] = pinned
		end,
		reasons = reasons,
	})
	w.session = Session.new({
		now = function()
			return w.now
		end,
		position = function(key)
			return w.pos[key]
		end,
		look = function(key)
			return w.look[key] or FORWARD
		end,
		info = function(key)
			return { matchId = w.matches[key] }
		end,
		lineOfSight = function(from, key)
			return crossing(w.walls, from, w.pos[key]) == nil
		end,
		grounded = function(key)
			return not w.air[key]
		end,
		log = function() end,
	})
	w.session.Motion:Connect(function(key, motion)
		table.insert(w.motions, { key = key, motion = motion })
	end)
	local s = w.session
	w.api = {
		applyHit = function(a, target, spec)
			return s:applyHit(a, target, spec)
		end,
		startAction = function(key, spec)
			return s:startAction(key, spec)
		end,
		endAction = function(key, interrupted)
			s:endAction(key, interrupted)
		end,
		setCinematic = function(key, active, partner, exit)
			s:setCinematic(key, active, partner, exit)
		end,
		getState = function(key)
			local f = s:get(key)
			return if f then f.state else nil
		end,
		setAwakening = function(key, value)
			s:setAwakening(key, value)
		end,
		setBackstab = function(key, untilT, mult)
			s:setBackstab(key, untilT, mult)
		end,
		setInvulnerable = function(key, untilT)
			s:setInvulnerable(key, untilT)
		end,
		isTarget = function(a, target)
			return s:isTarget(a, target)
		end,
		now = function()
			return w.now
		end,
	}
	w.runtime = Runtime.new({
		api = w.api,
		config = config,
		world = {
			combatants = function()
				return table.clone(s.order)
			end,
			position = function(key)
				return w.pos[key]
			end,
			look = function(key)
				return w.look[key] or FORWARD
			end,
			fighterId = function(key)
				return w.fighter[key]
			end,
			grounded = function(key)
				return not w.air[key]
			end,
			obstacle = function(from, to)
				return crossing(w.walls, from, to)
			end,
			lineOfSight = function(from, key)
				return crossing(w.walls, from, w.pos[key]) == nil
			end,
			groundBelow = function(pos, maxDrop)
				for _, hole in w.holes do
					if math.abs(pos.X - hole.X) <= hole.R and math.abs(pos.Z - hole.Z) <= hole.R then
						return nil
					end
				end
				local drop = pos.Y - ROOT_Y
				if drop > maxDrop or drop < -Fighters.Tech.GroundProbeUp then
					return nil
				end
				return 0
			end,
			moveTo = function(key, pos, look)
				if w.broken[key] then
					error("moveTo en panne (doublure S-06) : " .. tostring(key))
				end
				w.pos[key] = pos
				if look then
					w.look[key] = look
				end
			end,
			-- Adaptateur identique à FighterService : une demande d'épinglage d'action = motif FighterPin.
			setPinned = function(key, pinned)
				if pinned then
					w.pins:acquire(key, reasons.FighterPin)
				else
					w.pins:release(key, reasons.FighterPin)
				end
			end,
			emit = function(key, event, data)
				table.insert(w.events, { key = key, event = event, data = data, at = w.now })
			end,
			log = function(message)
				table.insert(w.logs, message)
			end,
		},
	})
	return w
end

local function addFighter(w: any, key: string, fighterId: string, x: number, z: number, opts: any?)
	w.pos[key] = V(x, ROOT_Y, z)
	w.look[key] = (opts and opts.look) or FORWARD
	w.fighter[key] = fighterId
	w.matches[key] = opts and opts.match
	w.session:add(key, { isDummy = opts and opts.dummy })
end

local function run(w: any, duration: number)
	local steps = math.floor(duration / DT + 0.5)
	for _ = 1, steps do
		w.now += DT
		w.session:step()
		w.runtime:step()
	end
end

-- Avance jusqu'à l'instant absolu `t` (première frame telle que now ≥ t).
local function runUntil(w: any, t: number)
	while w.now < t - EPS do
		run(w, DT)
	end
end

local function hp(w: any, key: string): number
	return w.session:get(key).hp
end

local function state(w: any, key: string): string
	return w.session:get(key).state
end

local function firstEvent(w: any, name: string): any
	for _, e in w.events do
		if e.event == name then
			return e
		end
	end
	return nil
end

local function eventsOf(w: any, name: string): { any }
	local out = {}
	for _, e in w.events do
		if e.event == name then
			table.insert(out, e)
		end
	end
	return out
end

local function journalFor(w: any, attackId: string): { any }
	local out = {}
	for _, entry in w.session:getJournal() do
		if entry.attackId == attackId then
			table.insert(out, entry)
		end
	end
	return out
end

local function near(a: number, b: number, tol: number): boolean
	return math.abs(a - b) <= tol
end

-- Duel en match (deux joueurs) : gains d'Éveil réels.
local function duel(fighterA: string, fighterB: string, distance: number): any
	local w = newWorld()
	addFighter(w, "A", fighterA, 0, 0, { match = "m" })
	addFighter(w, "B", fighterB, 0, -distance, { match = "m", look = V(0, 0, 1) })
	return w
end

local function vsDummy(fighterId: string, x: number, z: number, look: any?): any
	local w = newWorld()
	addFighter(w, "A", fighterId, 0, 0)
	addFighter(w, "D", "RubberBrawler", x, z, { dummy = true, look = look or V(0, 0, 1) })
	return w
end

local function cast(w: any, key: string, slot: string, aim: any?, point: any?): (boolean, string?)
	return w.runtime:cast(key, slot, { aim = aim or FORWARD, point = point, seq = 1 })
end

-- Chaîne de M1 jouée comme un joueur : le M1 suivant est envoyé une cadence (démarrage + actif + récupération)
-- après le DÉBUT RÉEL du précédent. Le hit-stop (FON-CBT-005) décale ce début : un rythme fixe de 0,35 s
-- enverrait le 4e M1 trop tôt (refus « m1_interval », ServerMinInterval). Même assistant que T-009 (combo).
local function m1Chain(w: any, key: string, hits: number)
	local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
	local f = w.session:get(key)
	local sent = 1
	assert(w.session:intentM1(key, sent), "M1 1 accepté")
	local sentFor = nil
	local limit = w.now + hits * (cadence + Combat.M1.EndLag)
	while sent < hits and w.now < limit do
		run(w, DT)
		local last = f.m1.lastStartAt
		if last ~= sentFor and w.now - last >= cadence - EPS then
			sentFor = last
			sent += 1
			w.session:intentM1(key, sent)
		end
	end
end

return function(t: any)
	local RB = Fighters.Kits.RubberBrawler
	local VS = Fighters.Kits.VoidSorcerer

	-- Cadre commun (FON-CHR-001, RG-CHR-07) -------------------------------------------------------------------

	t.test("RG-CHR-07 : cooldown et état vérifiés par le serveur ; slot inconnu refusé", function()
		local w = vsDummy("RubberBrawler", 0, -10)
		t.ok((cast(w, "A", "Ability1")), "1re Poing Fronde acceptée")
		local ok, reason = cast(w, "A", "Ability2")
		t.ok(not ok and reason == "state", "pendant l'action : " .. tostring(reason))
		run(w, 1.0)
		ok, reason = cast(w, "A", "Ability1")
		t.ok(not ok and reason == "cooldown", "cooldown : " .. tostring(reason))
		ok, reason = cast(w, "A", "Ability9")
		t.ok(not ok and reason == "unknown_slot", tostring(reason))
		run(w, RB.Abilities.Ability1.Cooldown)
		t.ok((cast(w, "A", "Ability1")), "après le cooldown")
		-- UB_CdEnd_<slot> publié pour le HUD (T-012)
		t.ok(w.session.published.A["Cooldown:Ability1"] ~= nil, "cooldown publié")
	end)

	t.test("RG-CHR-07 : capacité refusée en Stun ; au sol seulement si CanCastInAir = false", function()
		local w = vsDummy("RubberBrawler", 0, -10)
		w.air.A = true
		local ok, reason = cast(w, "A", "Ability2")
		t.ok(not ok and reason == "air", tostring(reason))
		t.ok((cast(w, "A", "Ability1")), "Poing Fronde autorisé en l'air (CanCastInAir)")
		local w2 = vsDummy("RubberBrawler", 0, -10)
		w2.session:applyHit(nil, "A", { attackId = "Test", damage = 1, reaction = { Type = "Stun", Duration = 1 } })
		ok, reason = cast(w2, "A", "Ability1")
		t.ok(not ok and reason == "state", tostring(reason))
	end)

	t.test("CA-CHR-001-1 : combattant « Mannequin » créé uniquement par configuration, jouable", function()
		local cfg = deepCopy(Fighters)
		cfg.Roster.Mannequin = { Status = cfg.Tech.StatusActive, SpeedModifier = 1, M1DamageMultiplier = 1 }
		local kit = deepCopy(cfg.Kits.VoidSorcerer)
		kit.Abilities.Ability2.Id = "MannequinBurst"
		kit.Abilities.Ability2.Damage = 5
		cfg.Kits.Mannequin = kit
		local w = newWorld(cfg)
		addFighter(w, "A", "Mannequin", 0, 0)
		addFighter(w, "D", "RubberBrawler", 0, -5, { dummy = true })
		t.ok((cast(w, "A", "Ability2")), "capacité acceptée")
		run(w, 0.5)
		t.eq(hp(w, "D"), Combat.Health.Max - 5)
		t.eq(#journalFor(w, "MannequinBurst"), 1)
	end)

	-- Rubber Brawler (FON-CHR-002) --------------------------------------------------------------------------------

	t.test("TA-CHR-002-1 : Poing Fronde touche à 29 studs, pas à 31 ; 9 dégâts, knockback 12", function()
		local w = vsDummy("RubberBrawler", 0, -29)
		cast(w, "A", "Ability1")
		run(w, 0.9)
		t.eq(hp(w, "D"), Combat.Health.Max - RB.Abilities.Ability1.Damage)
		local kb = w.motions[#w.motions]
		t.ok(kb and kb.motion.kind == "Knockback" and kb.motion.distance == 12, "knockback de 12 studs")
		local w2 = vsDummy("RubberBrawler", 0, -31)
		cast(w2, "A", "Ability1")
		run(w2, 0.9)
		t.eq(hp(w2, "D"), Combat.Health.Max)
	end)

	t.test("Poing Fronde : s'arrête au premier obstacle ; une seule cible ; parable (lanceur en stun 1 s)", function()
		local w = vsDummy("RubberBrawler", 0, -20)
		table.insert(w.walls, { axis = "Z", at = -10 })
		cast(w, "A", "Ability1")
		run(w, 0.9)
		t.eq(hp(w, "D"), Combat.Health.Max)
		local w2 = vsDummy("RubberBrawler", 0, -20)
		cast(w2, "A", "Ability1")
		-- impact à 0,35 + 20/120 ≈ 0,517 s : garde levée 0,1 s avant
		run(w2, 0.42)
		w2.session:intentBlock("D", true, 0)
		run(w2, 0.2)
		t.eq(hp(w2, "D"), Combat.Health.Max)
		t.eq(state(w2, "A"), "Stunned")
	end)

	t.test(
		"Poing Fronde annulé par un coup reçu pendant l'activation (CancelOnHit = Activation), cooldown lancé",
		function()
			local w = vsDummy("RubberBrawler", 0, -20)
			cast(w, "A", "Ability1")
			run(w, 0.2)
			w.session:applyHit(
				nil,
				"A",
				{ attackId = "Test", damage = 1, reaction = { Type = "Stun", Duration = 0.3 } }
			)
			run(w, 0.8)
			t.eq(hp(w, "D"), Combat.Health.Max)
			t.ok(firstEvent(w, "Cancel") ~= nil, "annulation diffusée")
			t.ok(w.session:get("A").cooldowns.Ability1 ~= nil, "cooldown démarré à l'interruption (RG-CHR-09)")
		end
	)

	t.test("TA-CHR-002-2 : Rafale sur un Bloqueur : garde brisée au 4e coup, coups 5 à 8 pleins", function()
		local w = vsDummy("RubberBrawler", 0, -5)
		w.session:intentBlock("D", true, 0)
		run(w, 0.5)
		cast(w, "A", "Ability2")
		local brokenAt = nil
		w.session.Changed:Connect(function(key, field, value)
			if key == "D" and field == "State" and value == "Stunned" and brokenAt == nil then
				brokenAt = #journalFor(w, "SpringBarrage")
			end
		end)
		run(w, 1.7)
		local entries = journalFor(w, "SpringBarrage")
		t.eq(#entries, 8)
		t.eq(brokenAt, 4)
		local total = 0
		for index, entry in entries do
			total += entry.final
			t.eq(entry.blocked, index <= 4, "coup " .. index)
		end
		-- La spécification écrit 4 × 0,25 + 4 × 1,25 = 6,0 ; l'arrondi à 0,1 de FON-CBT-007 donne 0,3 et 1,3.
		local tick = RB.Abilities.Ability2.DamagePerTick
		local expected = 4 * Damage.round(tick * Combat.Guard.DamageMultiplier) + 4 * Damage.round(tick)
		t.ok(near(total, expected, EPS), string.format("total %.2f, attendu %.2f", total, expected))
		t.ok(near(Combat.Health.Max - hp(w, "D"), expected, EPS), "PV perdus = journal")
	end)

	t.test(
		"Rafale : 8 coups non bloqués = 10 dégâts avant arrondi, stun maintenu, recul final de 8 studs",
		function()
			local w = vsDummy("RubberBrawler", 0, -5)
			cast(w, "A", "Ability2")
			local states = {}
			for _ = 1, 90 do
				run(w, DT)
				if w.now > 0.4 and w.now < 1.35 then
					states[state(w, "D")] = true
				end
			end
			t.eq(#journalFor(w, "SpringBarrage"), 8)
			t.ok(states.Neutral == nil, "jamais Neutre entre deux coups")
			local last = w.motions[#w.motions]
			t.ok(last and last.motion.distance == RB.Abilities.Ability2.FinalReaction.Distance, "recul final")
		end
	)

	t.test("Rafale : un coup reçu à tout moment l'arrête (CancelOnHit = Whole)", function()
		local w = vsDummy("RubberBrawler", 0, -5)
		cast(w, "A", "Ability2")
		run(w, 0.75) -- coups à 0,35 ; 0,50 ; 0,65
		w.session:applyHit(nil, "A", { attackId = "Test", damage = 1, reaction = { Type = "Stun", Duration = 0.2 } })
		run(w, 1.0)
		t.eq(#journalFor(w, "SpringBarrage"), 3)
	end)

	t.test("CA-CHR-002-3 / TA-CBT-003-3 : le Grappin traverse la garde ; esquivé par l'invulnérabilité", function()
		local w = vsDummy("RubberBrawler", 0, -20)
		w.session:intentBlock("D", true, 0)
		run(w, 0.5)
		cast(w, "A", "Ability3")
		run(w, 1.2)
		t.eq(hp(w, "D"), Combat.Health.Max - RB.Abilities.Ability3.Damage)
		t.ok(near(w.pos.D.Z, -RB.Abilities.Ability3.PullEndDistance, 0.01), "tiré à 2,5 studs devant le lanceur")
		t.ok(not w.pinned.D, "cible libérée après le coup de tête")
		local w2 = vsDummy("RubberBrawler", 0, -20)
		cast(w2, "A", "Ability3")
		run(w2, 0.45)
		w2.session:setInvulnerable("D", w2.now + Combat.Hitbox.TradeWindow * 4) -- invulnérabilité du dash latéral
		run(w2, 0.9)
		t.eq(hp(w2, "D"), Combat.Health.Max)
		t.ok(firstEvent(w2, "Retract") ~= nil, "bras rétractés")
	end)

	t.test("Grappin : sans effet sur une cible libérée (UngrabbableUntil), échec sur obstacle", function()
		local w = vsDummy("RubberBrawler", 0, -10)
		w.session:get("D").ungrabbableUntil = 10
		cast(w, "A", "Ability3")
		run(w, 1.2)
		t.eq(hp(w, "D"), Combat.Health.Max)
		local w2 = vsDummy("RubberBrawler", 0, -20)
		table.insert(w2.walls, { axis = "Z", at = -10 })
		cast(w2, "A", "Ability3")
		run(w2, 1.2)
		t.eq(hp(w2, "D"), Combat.Health.Max)
	end)

	t.test("TA-CHR-002-3 : Ressort Météore sur un mannequin à 30 studs : arrivée à 20 ± 1 studs", function()
		local w = vsDummy("RubberBrawler", 0, -30)
		cast(w, "A", "Ability4")
		run(w, 1.4)
		local moved = math.sqrt(w.pos.A.X ^ 2 + w.pos.A.Z ^ 2)
		t.ok(near(moved, 20, 1), tostring(moved))
		-- La cible est alors exactement au bord de la sphère (10 studs) : la limite n'est pas tranchée par les
		-- documents (I-1 des preuves). Rayon vérifié de part et d'autre : à 29 studs (9 de l'impact) touchée,
		-- à 31 studs (11 de l'impact) épargnée.
		local radius = RB.Abilities.Ability4.Hitbox.Radius
		local reach = RB.Abilities.Ability4.LeapMaxDistance
		local wIn = vsDummy("RubberBrawler", 0, -(reach + radius - 1))
		cast(wIn, "A", "Ability4")
		run(wIn, 1.4)
		t.eq(hp(wIn, "D"), Combat.Health.Max - RB.Abilities.Ability4.Damage, "9 studs de l'impact : touchée")
		local wOut = vsDummy("RubberBrawler", 0, -(reach + radius + 1))
		cast(wOut, "A", "Ability4")
		run(wOut, 1.4)
		t.eq(hp(wOut, "D"), Combat.Health.Max, "11 studs de l'impact : épargnée")
	end)

	t.test("Ressort Météore : cible à 15 studs -> atterrissage sur elle, 10 dégâts, ragdoll sans recul", function()
		local w = vsDummy("RubberBrawler", 0, -15)
		cast(w, "A", "Ability4")
		run(w, 0.99)
		t.eq(hp(w, "D"), Combat.Health.Max, "pas avant l'impact")
		run(w, 0.1)
		t.eq(hp(w, "D"), Combat.Health.Max - RB.Abilities.Ability4.Damage)
		t.eq(state(w, "D"), "Ragdoll")
		t.ok(not w.pinned.A, "lanceur libéré à l'atterrissage")
		local w2 = vsDummy("RubberBrawler", 0, -30)
		table.insert(w2.walls, { axis = "Z", at = -10 })
		cast(w2, "A", "Ability4")
		run(w2, 1.4)
		t.ok(w2.pos.A.Z > -10, "arrêt devant l'obstacle (dernier point libre)")
	end)

	t.test(
		"TA-CHR-002-4 : Poing Colosse : 17 studs à 30° -> touché, 30 dégâts ; 19 studs -> manqué, jauge 25",
		function()
			-- Instants lus dans la configuration (activation 0,7 s depuis le 20/12/2026, aucune valeur en dur).
			local ult = RB.Ultimate
			local r = math.rad(30)
			local w = vsDummy("RubberBrawler", math.sin(r) * 17, -math.cos(r) * 17)
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			run(w, ult.Activation + ult.CinematicDuration + 0.1)
			t.eq(hp(w, "D"), Combat.Health.Max - ult.Damage)
			t.eq(w.session:get("A").awakening, Combat.Awakening.AfterHit)
			local w2 = vsDummy("RubberBrawler", 0, -19)
			w2.session:setAwakening("A", Combat.Awakening.Max)
			cast(w2, "A", "Ultimate")
			run(w2, ult.Activation + 0.05)
			t.eq(hp(w2, "D"), Combat.Health.Max)
			t.eq(w2.session:get("A").awakening, Combat.Awakening.AfterMiss)
			t.ok(firstEvent(w2, "UltWhiff") ~= nil, "échec diffusé")
			runUntil(w2, ult.Activation + ult.MissRecovery - 0.05)
			t.ok(state(w2, "A") ~= "Neutral", "encore en récupération juste avant la fin")
			run(w2, 0.1)
			t.eq(state(w2, "A"), "Neutral", "récupération d'1,0 s terminée")
		end
	)

	t.test(
		"TA-ULT-001-2 : dégâts exactement à la fin de la cinématique, pas avant ; cible relevée puis invulnérable",
		function()
			local w = vsDummy("RubberBrawler", 0, -10)
			w.session:setAwakening("A", Combat.Awakening.Max)
			cast(w, "A", "Ultimate")
			run(w, RB.Ultimate.Activation + 0.05)
			t.eq(state(w, "A"), "Cinematic")
			t.eq(state(w, "D"), "Cinematic")
			run(w, RB.Ultimate.CinematicDuration - 0.15)
			t.eq(hp(w, "D"), Combat.Health.Max, "aucun dégât pendant la cinématique")
			run(w, 0.2)
			t.eq(hp(w, "D"), Combat.Health.Max - RB.Ultimate.Damage)
			t.eq(state(w, "D"), "GettingUp")
			t.eq(state(w, "A"), "Neutral")
			t.ok(near(w.pos.D.Z, -RB.Ultimate.VictimEndOffsetForward, 0.01), "cible posée 6 studs devant")
			t.ok(not w.pinned.A and not w.pinned.D, "libérés")
		end
	)

	t.test("TA-ULT-001-1 : ultime annulé par un M1 pendant l'activation : jauge 25, aucune cinématique", function()
		local w = duel("RubberBrawler", "RubberBrawler", 3)
		w.session:setAwakening("A", Combat.Awakening.Max)
		t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
		run(w, 0.1)
		w.look.B = V(0, 0, 1)
		t.ok((w.session:intentM1("B", 1)), "M1 de B")
		run(w, RB.Ultimate.Activation + 0.1)
		local m1 = journalFor(w, "M1_1")
		t.eq(#m1, 1, "M1 porté")
		t.ok(m1[1].t < RB.Ultimate.Activation, "M1 reçu pendant l'activation (lue dans la configuration)")
		t.eq(w.session:get("A").awakening, Combat.Awakening.AfterMiss)
		t.ok(firstEvent(w, "UltCinematic") == nil, "pas de cinématique")
		t.ok(firstEvent(w, "Cancel") ~= nil, "annulation diffusée")
	end)

	t.test("FON-ULT-001 A1 : plusieurs cibles -> la plus proche en cinématique, les autres 10 dégâts", function()
		local w = vsDummy("RubberBrawler", 0, -6)
		addFighter(w, "E", "RubberBrawler", 2, -12, { dummy = true })
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		run(w, RB.Ultimate.Activation + 0.05)
		t.eq(state(w, "D"), "Cinematic")
		t.eq(hp(w, "E"), Combat.Health.Max - Combat.Ultimate.SecondaryTargetDamage)
	end)

	t.test("CA-ULT-001-1 : un tiers ne touche pas les participants de la cinématique", function()
		local w = vsDummy("RubberBrawler", 0, -6)
		addFighter(w, "E", "VoidSorcerer", 6, -6, { dummy = true })
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		run(w, RB.Ultimate.Activation + 0.05)
		local result = w.session:applyHit("E", "D", { attackId = "Test", damage = 5 })
		t.eq(result.outcome, "ignored")
		result = w.session:applyHit("E", "A", { attackId = "Test", damage = 5 })
		t.eq(result.outcome, "ignored")
	end)

	t.test(
		"FON-ULT-001 A3 : deux ultimes qui se touchent : le premier lancé s'applique, l'autre récupère 100",
		function()
			-- AN-01 (contrôle AG-09) : le test doit distinguer l'ultime qui s'applique. A (Implosion) est lancé en
			-- premier ; B (Poing Colosse, activation plus courte) est lancé après. Deux départs de B, lus dans la
			-- configuration : B évalue AVANT A (conflit constaté par B), puis au MÊME instant que A (départage par
			-- l'ordre de lancement). Dans les deux cas : seul A inflige des dégâts, jauge de A à 0 à la fin, jauge de
			-- B à 100 après la fin, aucun dégât de B.
			local implosion, colossus = VS.Ultimate, RB.Ultimate
			local gap = implosion.Activation - colossus.Activation
			for _, delay in { gap / 2, gap } do
				local label = string.format("départ de B à %.2f s : ", delay)
				local w = duel("VoidSorcerer", "RubberBrawler", 6)
				w.session:setAwakening("A", Combat.Awakening.Max)
				w.session:setAwakening("B", Combat.Awakening.Max)
				t.ok((cast(w, "A", "Ultimate")), label .. "Implosion de A")
				run(w, delay)
				t.ok((cast(w, "B", "Ultimate", V(0, 0, 1))), label .. "Poing Colosse de B, lancé après")
				run(w, colossus.Activation + DT) -- B a évalué
				t.eq(w.session:get("B").awakening, Combat.Awakening.Max, label .. "B garde sa jauge")
				runUntil(w, implosion.Activation + 0.05)
				t.eq(state(w, "B"), "Cinematic", label .. "B pris")
				t.eq(state(w, "A"), "Cinematic", label .. "A lanceur")
				runUntil(w, implosion.Activation + implosion.CinematicDuration + 0.2)
				t.eq(hp(w, "B"), Combat.Health.Max - implosion.Damage, label .. "seul A inflige des dégâts")
				t.eq(hp(w, "A"), Combat.Health.Max, label .. "B n'inflige aucun dégât")
				t.eq(#journalFor(w, implosion.Id), 1, label .. "dégâts finaux de A")
				local fromB = 0
				for _, entry in w.session:getJournal() do
					if string.sub(entry.attackId, 1, #colossus.Id) == colossus.Id then
						fromB += 1
					end
				end
				t.eq(fromB, 0, label .. "aucun coup du Poing Colosse au journal")
				t.ok(firstEvent(w, "UltEnd") ~= nil and firstEvent(w, "UltEnd").key == "A", label .. "fin de A")
				t.eq(w.session:get("A").awakening, Combat.Awakening.AfterHit, label .. "jauge de A à 0")
				t.eq(w.session:get("B").awakening, Combat.Awakening.Max, label .. "jauge de B à 100")
			end
		end
	)

	t.test("RB-C1 / RB-C3 : M1 × 4 = 14 dégâts ; Grappin puis M1 × 4 -> libération anti-combo", function()
		local w = vsDummy("RubberBrawler", 0, -3)
		local releasedC1 = false
		w.session.Fx:Connect(function(key, kind)
			if key == "D" and kind == "Release" then
				releasedC1 = true
			end
		end)
		m1Chain(w, "A", 4)
		run(w, 0.3)
		t.eq(hp(w, "D"), Combat.Health.Max - 14)
		t.eq(#journalFor(w, "M1_4"), 1, "finisher porté")
		run(w, 2.5)
		t.ok(not releasedC1, "RB-C1 : pas de libération")
		local w2 = vsDummy("RubberBrawler", 0, -10)
		local released = false
		w2.session.Fx:Connect(function(key, kind)
			if key == "D" and kind == "Release" then
				released = true
			end
		end)
		cast(w2, "A", "Ability3")
		run(w2, RB.Abilities.Ability3.Duration)
		while state(w2, "A") ~= "Neutral" and w2.now < 2 do
			run(w2, DT)
		end
		m1Chain(w2, "A", 4)
		run(w2, 2.0)
		t.ok(released, "libération (RG-CBT-18) atteinte pendant le combo")
	end)

	t.test(
		"RB-C2 : M1 × 3 -> Rafale (annulation de récupération) : 9 + 10 avant atténuation, coups 7 à 11 atténués",
		function()
			local w = vsDummy("RubberBrawler", 0, -3)
			local released = false
			w.session.Fx:Connect(function(key, kind)
				if key == "D" and kind == "Release" then
					released = true
				end
			end)
			m1Chain(w, "A", 3)
			local accepted, from = false, nil
			while not accepted and w.now < 3 do
				run(w, DT)
				if #journalFor(w, "M1_3") == 1 then
					local before = state(w, "A")
					accepted = (cast(w, "A", "Ability2"))
					if accepted then
						from = before
					end
				end
			end
			t.ok(accepted, "Rafale acceptée après le 3e M1")
			t.eq(from, "AttackRecovery", "lancée depuis la récupération du M1 (IC-08)")
			run(w, RB.Abilities.Ability2.Duration + 0.1)
			local entries = w.session:getJournal()
			t.eq(#entries, 11, "3 M1 + 8 coups de Rafale")
			local ac = Combat.AntiCombo
			local base = 0
			for index, entry in entries do
				base += entry.base
				local mult = 1
				if index >= ac.AttenuationStartHit then
					mult = math.max(ac.AttenuationMin, 1 - (index - ac.AttenuationStartHit + 1) * ac.AttenuationStep)
				end
				t.ok(
					near(entry.final, Damage.round(entry.base * mult), EPS),
					string.format("coup %d : %.2f", index, entry.final)
				)
			end
			t.ok(near(base, 9 + 10, EPS), "base " .. base)
			t.ok(not released, "temps bloqué < 3,0 s : pas de libération")
		end
	)

	t.test("VS-C1 : Orbe (zone) -> M1 × 4 pendant l'attraction : libération anti-combo", function()
		local w = vsDummy("VoidSorcerer", 0, -10)
		local released = false
		w.session.Fx:Connect(function(key, kind)
			if key == "D" and kind == "Release" then
				released = true
			end
		end)
		cast(w, "A", "Ability1")
		while firstEvent(w, "Zone") == nil and w.now < 2 do
			run(w, DT)
		end
		t.ok(firstEvent(w, "Zone") ~= nil, "zone sur la cible")
		while state(w, "A") ~= "Neutral" and w.now < 3 do
			run(w, DT)
		end
		-- Le lanceur marche jusqu'à la cible (10 -> 3 studs à WalkSpeed) avant le 1er M1 (I-2 des preuves).
		local gap = w.pos.A.Z - w.pos.D.Z - 3
		run(w, gap / Combat.Movement.WalkSpeed)
		w.pos.A = V(w.pos.D.X, ROOT_Y, w.pos.D.Z + 3)
		w.look.A = FORWARD
		m1Chain(w, "A", 4)
		run(w, 2.0)
		t.ok(released, "libération (RG-CBT-18)")
	end)

	t.test("VS-C3 : Onde -> la cible redevient libre 0,65 s après l'impact (pas de vrai combo)", function()
		local w = vsDummy("VoidSorcerer", 0, -6)
		cast(w, "A", "Ability2")
		while #journalFor(w, "RepulseWave") == 0 and w.now < 1 do
			run(w, DT)
		end
		local impact = journalFor(w, "RepulseWave")[1].t
		local reaction = VS.Abilities.Ability2.Reaction
		local free = impact + reaction.Duration + reaction.StunAfter
		while w.now < free - 0.05 do
			run(w, DT)
		end
		t.ok(state(w, "D") ~= "Neutral", "encore bloquée avant 0,65 s : " .. state(w, "D"))
		while w.now < free + VS.Abilities.Ability2.HitStop + 0.05 do
			run(w, DT)
		end
		t.eq(state(w, "D"), "Neutral", "libre (hit-stop compris)")
	end)

	t.test(
		"RB-C4 : Ressort Météore puis M1 × 4 dans la fenêtre anti-re-ragdoll : flinch au lieu du ragdoll",
		function()
			local w = vsDummy("RubberBrawler", 0, -15)
			cast(w, "A", "Ability4")
			-- impact à 1,00 s, ragdoll, relevé, puis invulnérabilité de relevé (le dash offensif du combo la couvre) :
			-- le 1er M1 part quand la cible redevient touchable.
			local meteor = RB.Abilities.Ability4
			local r = Combat.Reactions
			run(
				w,
				meteor.Activation
					+ meteor.LeapAirTime
					+ meteor.Reaction.Duration
					+ r.WakeUpDuration
					+ r.WakeUpInvulnerability
					+ DT
			)
			w.pos.A = V(0, ROOT_Y, w.pos.D.Z + 3)
			w.look.A = FORWARD
			m1Chain(w, "A", 4)
			run(w, 0.2)
			t.eq(#journalFor(w, "M1_1"), 1, "coup 1 porté (cible touchable)")
			t.eq(#journalFor(w, "M1_4"), 1, "finisher porté")
			t.ok(w.now < w.session:get("D").antiRagdollUntil, "finisher dans la fenêtre anti-re-ragdoll")
			t.ok(state(w, "D") ~= "Ragdoll", "pas de nouveau ragdoll : " .. state(w, "D"))
		end
	)

	-- Void Sorcerer (FON-CHR-003) ---------------------------------------------------------------------------------

	t.test("TA-CHR-003-1 : Orbe sur un mannequin à 40 studs : zone à 0,89 ± 0,05 s, 6 dégâts au total", function()
		local w = vsDummy("VoidSorcerer", 0, -40)
		cast(w, "A", "Ability1")
		run(w, 3.0)
		local launch = firstEvent(w, "Projectile")
		local zone = firstEvent(w, "Zone")
		t.ok(launch and zone, "projectile et zone")
		t.ok(near(zone.at - launch.at, 40 / VS.Abilities.Ability1.ProjectileSpeed, 0.05), tostring(zone.at - launch.at))
		t.eq(hp(w, "D"), Combat.Health.Max - 6)
		local damage = 0
		for _, entry in w.session:getJournal() do
			damage += entry.final
		end
		t.eq(damage, 6, "journal = PV perdus (maintiens à 0 dégât)")
	end)

	t.test(
		"CA-CHR-003-1 : une cible en garde dans l'Orbe est attirée au centre, sans stun, garde −25 une fois",
		function()
			-- Cible à 6 studs du bout de course (40 studs), hors de la ligne du projectile (rayon 2) : la zone naît en
			-- fin de course et la contient (rayon 8).
			local orb = VS.Abilities.Ability1
			local w = vsDummy("VoidSorcerer", 6, -orb.ProjectileMaxRange, V(0, 0, 1))
			w.session:intentBlock("D", true, 0)
			cast(w, "A", "Ability1")
			local stunned = false
			for _ = 1, math.floor(3.0 / DT + 0.5) do
				run(w, DT)
				if state(w, "D") == "Stunned" then
					stunned = true
				end
			end
			local zone = firstEvent(w, "Zone")
			t.ok(zone ~= nil, "zone créée (fin de course)")
			t.ok(near(zone.data.position.Z, -orb.ProjectileMaxRange, 0.01), "zone en fin de course")
			t.ok(not stunned, "jamais en stun pendant la zone")
			local dx = w.pos.D.X - zone.data.position.X
			local dz = w.pos.D.Z - zone.data.position.Z
			t.ok(math.sqrt(dx * dx + dz * dz) < 6 - 1, "rapprochée du centre")
			t.eq(state(w, "D"), "Blocking")
			t.eq(w.session:get("D").guard < Combat.Guard.Max, true)
		end
	)

	t.test(
		"TA-CHR-003-2 : Onde : recul de 22 studs ; parée par une garde levée 0,15 s avant -> lanceur en stun 1,0 s",
		function()
			local w = vsDummy("VoidSorcerer", 0, -6)
			cast(w, "A", "Ability2")
			run(w, 0.4)
			t.eq(hp(w, "D"), Combat.Health.Max - VS.Abilities.Ability2.Damage)
			local kb = w.motions[#w.motions]
			t.ok(kb and near(kb.motion.distance, 22, 3), "recul 22")
			local w2 = vsDummy("VoidSorcerer", 0, -6)
			cast(w2, "A", "Ability2")
			run(w2, VS.Abilities.Ability2.Activation - 0.15)
			w2.session:intentBlock("D", true, 0)
			run(w2, 0.17)
			t.eq(hp(w2, "D"), Combat.Health.Max)
			t.eq(state(w2, "A"), "Stunned")
			local stunEnd = w2.session:get("A").stateEnd
			t.ok(near(stunEnd - w2.now, Combat.Parry.AttackerStun, 0.05), "stun de 1,0 s")
		end
	)

	t.test(
		"TA-CHR-003-3 : Pas du Néant en terrain dégagé : 30 ± 0,5 studs ; bonus de dos expiré après 1,0 s",
		function()
			local w = vsDummy("VoidSorcerer", 0, -60)
			cast(w, "A", "Ability3")
			run(w, 0.35)
			t.ok(near(-w.pos.A.Z, 30, 0.5), tostring(w.pos.A.Z))
			t.ok(firstEvent(w, "Backstab") == nil, "pas de bonus loin de la cible")
			-- bonus de dos : arrivée à ≤ 4 studs dans le dos, M1 après la fenêtre -> dégâts normaux
			local w2 = vsDummy("VoidSorcerer", 0, -32, FORWARD)
			cast(w2, "A", "Ability3")
			run(w2, 0.35)
			t.ok(firstEvent(w2, "Backstab") ~= nil, "bonus accordé")
			run(w2, 1.0)
			w2.look.A = FORWARD
			w2.pos.A = V(0, ROOT_Y, w2.pos.D.Z + 2)
			w2.session:intentM1("A", 1)
			run(w2, 0.3)
			t.eq(hp(w2, "D"), Combat.Health.Max - Combat.M1.Damage[1])
		end
	)

	t.test("VS-C2 : Pas du Néant dans le dos puis M1 × 4 : coup 1 = 4,5 ; total 15,5", function()
		local w = vsDummy("VoidSorcerer", 0, -32, FORWARD)
		cast(w, "A", "Ability3")
		run(w, 0.35)
		w.look.A = FORWARD
		m1Chain(w, "A", 4)
		run(w, 0.2)
		local m1 = {}
		for _, entry in w.session:getJournal() do
			table.insert(m1, entry.final)
		end
		t.eq(m1[1], 4.5)
		t.ok(near(Combat.Health.Max - hp(w, "D"), 15.5, EPS), tostring(Combat.Health.Max - hp(w, "D")))
	end)

	t.test("CA-CHR-003-2 : Pas du Néant contre un mur : devant le mur, jamais dedans (20 essais)", function()
		for trial = 1, 20 do
			local w = vsDummy("VoidSorcerer", 50, 50)
			local wallAt = -(trial + 2)
			table.insert(w.walls, { axis = "Z", at = wallAt })
			cast(w, "A", "Ability3")
			run(w, 0.35)
			t.ok(w.pos.A.Z >= wallAt + VS.Abilities.Ability3.WallMargin - EPS, "essai " .. trial)
		end
		-- vide devant : dernier point posé au sol
		local w = vsDummy("VoidSorcerer", 50, 50)
		table.insert(w.holes, { X = 0, Z = -25, R = 6 })
		cast(w, "A", "Ability3")
		run(w, 0.35)
		t.ok(-w.pos.A.Z <= 19 + EPS, "recul hors du vide : " .. tostring(w.pos.A.Z))
	end)

	t.test("TA-CHR-003-4 : Fracture : marquage diffusé à 0,40 s ; cible sortie avant 1,20 s non touchée", function()
		local w = vsDummy("VoidSorcerer", 0, -12)
		cast(w, "A", "Ability4", FORWARD, V(0, ROOT_Y, -12))
		run(w, 0.5)
		local marking = firstEvent(w, "Marking")
		t.ok(marking and near(marking.at, 0.40, 0.02), "marquage à 0,40 s")
		w.pos.D = V(0, ROOT_Y, -25)
		run(w, 1.0)
		t.eq(hp(w, "D"), Combat.Health.Max)
		local w2 = vsDummy("VoidSorcerer", 0, -12)
		cast(w2, "A", "Ability4", FORWARD, V(0, ROOT_Y, -40)) -- point ramené à 15 studs
		run(w2, 1.25)
		t.eq(hp(w2, "D"), Combat.Health.Max - VS.Abilities.Ability4.Damage)
		t.eq(state(w2, "D"), "Ragdoll")
	end)

	t.test("Fracture : le marquage persiste si le lanceur est touché après l'activation", function()
		local w = vsDummy("VoidSorcerer", 0, -10)
		cast(w, "A", "Ability4", FORWARD, V(0, ROOT_Y, -10))
		run(w, 0.5)
		w.session:applyHit(nil, "A", { attackId = "Test", damage = 1, reaction = { Type = "Stun", Duration = 0.5 } })
		run(w, 0.8)
		t.eq(hp(w, "D"), Combat.Health.Max - VS.Abilities.Ability4.Damage)
	end)

	t.test("VS-C4 : Fracture puis M1 sur la cible en ragdoll : 50 % des dégâts, ragdoll non prolongé", function()
		local w = vsDummy("VoidSorcerer", 0, -10)
		cast(w, "A", "Ability4", FORWARD, V(0, ROOT_Y, -10))
		run(w, 1.25)
		local ragdollEnd = w.session:get("D").stateEnd
		w.pos.A = V(0, ROOT_Y, w.pos.D.Z + 3)
		w.session:intentM1("A", 1)
		run(w, 0.3)
		local last = w.session:getJournal()
		t.eq(last[#last].final, Combat.M1.Damage[1] * Combat.Reactions.RagdollDamageMultiplier)
		t.ok(near(w.session:get("D").stateEnd, ragdollEnd, EPS), "fin du ragdoll inchangée")
	end)

	t.test("TA-CHR-003-5 : Implosion : la cible sort du cercle pendant l'activation -> manqué, jauge 25", function()
		local w = vsDummy("VoidSorcerer", 0, -20)
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		local castEvent = firstEvent(w, "Cast")
		t.ok(
			castEvent and castEvent.data.position and near(castEvent.data.position.Z, -20, EPS),
			"point figé sur la cible"
		)
		t.ok(castEvent.data.radius == VS.Ultimate.Hitbox.Radius, "cercle diffusé dès t = 0 (CA-CHR-003-3)")
		run(w, 0.4)
		w.pos.D = V(16, ROOT_Y, -20) -- dash latéral de 16 studs
		run(w, 0.5)
		t.eq(hp(w, "D"), Combat.Health.Max)
		t.eq(w.session:get("A").awakening, Combat.Awakening.AfterMiss)
	end)

	t.test("Implosion réussie : 30 dégâts à 3,30 s, cible posée au point de l'implosion", function()
		local w = vsDummy("VoidSorcerer", 0, -20)
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		run(w, 3.2)
		t.eq(hp(w, "D"), Combat.Health.Max)
		run(w, 0.15)
		t.eq(hp(w, "D"), Combat.Health.Max - VS.Ultimate.Damage)
		t.ok(near(w.pos.D.Z, -20, 0.01), "au point")
	end)

	t.test("FON-ULT-001 E1 : lanceur parti pendant la cinématique -> dégâts appliqués, cible libérée", function()
		local w = vsDummy("VoidSorcerer", 0, -10)
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		run(w, 1.0)
		w.session:remove("A")
		run(w, 0.1)
		t.eq(hp(w, "D"), Combat.Health.Max - VS.Ultimate.Damage)
		t.eq(state(w, "D"), "Neutral")
		t.ok(not w.pinned.D, "cible libérée")
	end)

	t.test("Aucune capacité ne touche hors du match ni un joueur du hub (ciblage T-009)", function()
		local w = newWorld()
		addFighter(w, "A", "VoidSorcerer", 0, 0)
		addFighter(w, "B", "RubberBrawler", 0, -5) -- joueur du hub, pas de match
		cast(w, "A", "Ability2")
		run(w, 0.5)
		t.eq(hp(w, "B"), Combat.Health.Max)
	end)
	t.test(
		"RG-PVP-01 (contrat T-011) : clearFor supprime orbe et marquage, coupe l'ultime sans toucher à la jauge",
		function()
			local w = vsDummy("VoidSorcerer", 0, -12)
			cast(w, "A", "Ability4", FORWARD, V(0, ROOT_Y, -12))
			run(w, VS.Abilities.Ability4.Activation + 0.05)
			t.eq(#w.runtime:activeEffects(), 1, "marquage posé")
			w.runtime:clearFor("A")
			run(w, 1.0)
			t.eq(#w.runtime:activeEffects(), 0)
			t.eq(hp(w, "D"), Combat.Health.Max, "pas de rupture après la remise à zéro")
			local w2 = vsDummy("VoidSorcerer", 0, -10)
			w2.session:setAwakening("A", Combat.Awakening.Max)
			cast(w2, "A", "Ultimate")
			run(w2, 0.2)
			w2.runtime:clearFor("A")
			run(w2, 0.1)
			t.eq(#w2.runtime:activeCasts(), 0)
			t.eq(w2.session:get("A").awakening, Combat.Awakening.Max, "jauge conservée")
		end
	)

	-- Corrections du 20/12/2026 (revue AG-10 S-01 à S-07, contrôle AG-09 AN-01, décision HYP-T006-03) ------------

	t.test("S-07 : Orbe contre un mur fin : la cible derrière n'est ni attirée, ni frappée, ni maintenue", function()
		local orb = VS.Abilities.Ability1
		local wallAt = -10
		-- Cible à 4 studs derrière le point d'impact (dans le rayon de 8 d'une zone posée sur la surface).
		local w = vsDummy("VoidSorcerer", 0, wallAt - 4)
		table.insert(w.walls, { axis = "Z", at = wallAt })
		local start = w.pos.D
		cast(w, "A", "Ability1")
		local stunned = false
		for _ = 1, math.floor(3.0 / DT + 0.5) do
			run(w, DT)
			if state(w, "D") ~= "Neutral" then
				stunned = true
			end
		end
		local zone = firstEvent(w, "Zone")
		t.ok(zone ~= nil, "zone créée au mur")
		t.ok(near(zone.data.position.Z, wallAt + orb.ProjectileRadius, EPS), "centre reculé du rayon du projectile")
		t.eq(hp(w, "D"), Combat.Health.Max, "aucun coup de zone à travers le mur")
		t.eq(#journalFor(w, orb.Id), 0, "aucun coup de zone au journal")
		t.eq(#journalFor(w, orb.Id .. Fighters.Tech.HoldSuffix), 0, "aucun maintien")
		t.ok(not stunned, "jamais en stun")
		t.ok(near(w.pos.D.X, start.X, EPS) and near(w.pos.D.Z, start.Z, EPS), "pas attirée")
		-- Témoin : une cible du même côté que le lanceur, hors de la ligne du projectile, est attirée et frappée.
		local w2 = vsDummy("VoidSorcerer", 5, wallAt + 1)
		table.insert(w2.walls, { axis = "Z", at = wallAt })
		cast(w2, "A", "Ability1")
		run(w2, 3.0)
		t.eq(#journalFor(w2, orb.Id), #orb.ZoneTickTimes, "témoin frappé à chaque coup de zone")
		t.ok(w2.pos.D.X < 5 - 1, "témoin attiré vers le centre")
		t.ok(w2.pos.D.Z > wallAt, "témoin toujours devant le mur")
	end)

	t.test("S-07 : le pas d'attraction s'arrête devant un obstacle (ligne de vue forcée)", function()
		-- Ligne de vue forcée à vrai (mur bas, par exemple) : seul l'arrêt du pas empêche la traversée.
		local wallAt = -10
		local w = vsDummy("VoidSorcerer", 0, wallAt - 4)
		table.insert(w.walls, { axis = "Z", at = wallAt })
		w.runtime.world.lineOfSight = function()
			return true
		end
		cast(w, "A", "Ability1")
		local crossed = false
		for _ = 1, math.floor(3.0 / DT + 0.5) do
			run(w, DT)
			if w.pos.D.Z > wallAt then
				crossed = true
			end
		end
		t.ok(firstEvent(w, "Zone") ~= nil, "zone créée")
		t.ok(not crossed, "jamais de l'autre côté du mur")
		t.ok(w.pos.D.Z <= wallAt - Combat.Tech.HurtboxBodyRadius + EPS, "arrêt à une demi-largeur du mur")
		t.ok(w.pos.D.Z > wallAt - 4 + EPS, "attirée jusqu'au mur")
	end)

	t.test(
		"S-05 : Implosion : cible derrière un mur : ni verrou ni dégâts ; point droit devant, borné au mur",
		function()
			local wallAt = -10
			local w = vsDummy("VoidSorcerer", 0, -30)
			table.insert(w.walls, { axis = "Z", at = wallAt })
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			local castEvent = firstEvent(w, "Cast")
			t.ok(castEvent and castEvent.data.position, "point diffusé")
			t.ok(
				near(castEvent.data.position.Z, wallAt + Fighters.Tech.AimWallMargin, EPS),
				"point reculé devant le mur : " .. tostring(castEvent.data.position.Z)
			)
			run(w, VS.Ultimate.Activation + VS.Ultimate.CinematicDuration + 0.2)
			t.ok(firstEvent(w, "UltCinematic") == nil, "aucune cinématique à travers le mur")
			t.ok(firstEvent(w, "UltWhiff") ~= nil, "échec diffusé")
			t.eq(hp(w, "D"), Combat.Health.Max, "aucun dégât")
			t.eq(w.session:get("A").awakening, Combat.Awakening.AfterMiss)
		end
	)

	t.test("S-05 : Implosion : la cible la plus proche est cachée -> verrou sur la cible visible suivante", function()
		local w = vsDummy("VoidSorcerer", 5, -15) -- D : la plus proche, derrière le mur x = 3
		addFighter(w, "E", "RubberBrawler", 0, -25, { dummy = true }) -- E : visible, plus loin
		table.insert(w.walls, { axis = "X", at = 3 })
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		local castEvent = firstEvent(w, "Cast")
		t.ok(near(castEvent.data.position.X, 0, EPS) and near(castEvent.data.position.Z, -25, EPS), "verrou sur E")
		run(w, VS.Ultimate.Activation + 0.05)
		t.eq(state(w, "E"), "Cinematic")
		t.ok(state(w, "D") ~= "Cinematic", "D (cachée) épargnée")
		run(w, VS.Ultimate.CinematicDuration + 0.1)
		t.eq(hp(w, "E"), Combat.Health.Max - VS.Ultimate.Damage)
		t.eq(hp(w, "D"), Combat.Health.Max)
	end)

	t.test("S-05 : Fracture : point derrière un mur -> rupture devant le mur, cible derrière épargnée", function()
		local frac = VS.Abilities.Ability4
		local wallAt = -8
		local w = vsDummy("VoidSorcerer", 0, -12)
		table.insert(w.walls, { axis = "Z", at = wallAt })
		cast(w, "A", "Ability4", FORWARD, V(0, ROOT_Y, -12))
		run(w, frac.Activation + 0.05)
		local marking = firstEvent(w, "Marking")
		t.ok(marking ~= nil, "marquage diffusé")
		t.ok(near(marking.data.position.Z, wallAt + Fighters.Tech.AimWallMargin, EPS), "marquage devant le mur")
		run(w, frac.MarkingDuration + 0.1)
		local rupture = firstEvent(w, "Rupture")
		t.ok(rupture ~= nil and rupture.data.position.Z > wallAt, "rupture devant le mur")
		t.eq(hp(w, "D"), Combat.Health.Max, "cible derrière le mur épargnée")
		t.eq(#journalFor(w, frac.Id), 0)
		-- Témoin : un point devant le mur (au-delà de la marge) n'est pas déplacé.
		local w2 = vsDummy("VoidSorcerer", 0, -5)
		table.insert(w2.walls, { axis = "Z", at = wallAt })
		cast(w2, "A", "Ability4", FORWARD, V(0, ROOT_Y, -5))
		run(w2, frac.Activation + frac.MarkingDuration + 0.1)
		t.ok(near(firstEvent(w2, "Marking").data.position.Z, -5, EPS), "point inchangé")
		t.eq(hp(w2, "D"), Combat.Health.Max - frac.Damage, "témoin touché")
	end)

	t.test(
		"S-06 : une action qui lève une erreur est isolée : les autres continuent au même pas, tout est désépinglé",
		function()
			local grapple = RB.Abilities.Ability3
			local w = newWorld()
			addFighter(w, "A", "RubberBrawler", 0, 0)
			addFighter(w, "D", "RubberBrawler", 0, -10, { dummy = true, look = V(0, 0, 1) })
			addFighter(w, "B", "RubberBrawler", 40, 0)
			addFighter(w, "E", "RubberBrawler", 40, -10, { dummy = true, look = V(0, 0, 1) })
			w.broken.D = true -- tout déplacement scripté de D lève une erreur (world.moveTo)
			t.ok((cast(w, "A", "Ability3")), "Grappin de A sur D")
			t.ok((cast(w, "B", "Ability3")), "Grappin de B sur E, même chronologie, lancé après")
			local startZ = w.pos.E.Z
			local sameStep = nil
			for _ = 1, math.floor(1.5 / DT + 0.5) do
				local before = #w.logs
				run(w, DT) -- l'erreur ne doit pas sortir du pas
				if sameStep == nil and #w.logs > before then
					sameStep = w.pos.E.Z ~= startZ
				end
			end
			t.eq(sameStep, true, "B tire E au pas même de l'erreur de A")
			t.ok(string.find(w.logs[1], grapple.Id, 1, true) ~= nil, "erreur journalisée : " .. tostring(w.logs[1]))
			t.ok(not w.pinned.D, "D désépinglé")
			t.eq(w.pins:count("D"), 0, "aucune demande d'épinglage restante")
			t.eq(hp(w, "D"), Combat.Health.Max, "pas de coup de tête sur D")
			t.eq(hp(w, "E"), Combat.Health.Max - grapple.Damage, "le Grappin de B va au bout")
			t.eq(#w.runtime:activeCasts(), 0, "action fautive retirée")
			local cancelled = false
			for _, e in eventsOf(w, "Cancel") do
				if e.key == "A" and e.data.reason == "error" then
					cancelled = true
				end
			end
			t.ok(cancelled, "annulation diffusée (le client coupe animation et caméra)")
		end
	)

	t.test(
		"S-06 : un effet qui lève une erreur est retiré seul ; les autres effets continuent au même pas",
		function()
			local orb = VS.Abilities.Ability1
			local w = newWorld()
			table.insert(w.walls, { axis = "Z", at = -12 }) -- les deux orbes s'arrêtent au mur, zones à z = −10
			addFighter(w, "C", "VoidSorcerer", 0, 0)
			addFighter(w, "D", "RubberBrawler", 4, -10, { dummy = true, look = V(0, 0, 1) })
			addFighter(w, "B", "VoidSorcerer", 40, 0)
			addFighter(w, "E", "RubberBrawler", 44, -10, { dummy = true, look = V(0, 0, 1) })
			w.broken.D = true
			t.ok((cast(w, "C", "Ability1")), "Orbe de C (attire D, en panne)")
			t.ok((cast(w, "B", "Ability1")), "Orbe de B (attire E), lancée après")
			local startX = w.pos.E.X
			local sameStep = nil
			for _ = 1, math.floor(3.0 / DT + 0.5) do
				local before = #w.logs
				run(w, DT)
				if sameStep == nil and #w.logs > before then
					sameStep = w.pos.E.X ~= startX
				end
			end
			t.eq(sameStep, true, "l'Orbe de B attire E au pas même de l'erreur")
			t.ok(string.find(w.logs[1], orb.Id, 1, true) ~= nil, "erreur journalisée : " .. tostring(w.logs[1]))
			t.eq(hp(w, "D"), Combat.Health.Max, "effet fautif retiré avant tout coup")
			t.eq(hp(w, "E"), Combat.Health.Max - #orb.ZoneTickTimes * orb.DamagePerTick, "l'autre zone va au bout")
			t.eq(#w.runtime:activeEffects(), 0)
			local despawned = false
			for _, e in eventsOf(w, "ZoneEnd") do
				if e.key == "C" and e.data.despawn then
					despawned = true
				end
			end
			t.ok(despawned, "fin de zone diffusée")
		end
	)

	t.test("S-06 : une cinématique dont la fin lève une erreur : participants libérés, inCinematic faux", function()
		local implosion = VS.Ultimate
		local w = vsDummy("VoidSorcerer", 0, -10)
		w.broken.D = true -- la pose finale de la cible lève une erreur
		w.session:setAwakening("A", Combat.Awakening.Max)
		cast(w, "A", "Ultimate")
		run(w, implosion.Activation + 0.1)
		t.ok(w.runtime:inCinematic("D") and w.pinned.D and w.pinned.A, "cinématique en cours, épinglés")
		run(w, implosion.CinematicDuration + 0.1)
		t.ok(#w.logs > 0, "erreur journalisée")
		t.ok(not w.runtime:inCinematic("A") and not w.runtime:inCinematic("D"), "inCinematic faux")
		t.eq(w.runtime:cinematicCount(), 0)
		t.ok(state(w, "A") ~= "Cinematic", "lanceur sorti : " .. state(w, "A"))
		t.ok(state(w, "D") ~= "Cinematic", "cible sortie : " .. state(w, "D"))
		t.ok(not w.pinned.A and not w.pinned.D, "désépinglés")
	end)

	t.test("S-06 : clearFor pendant une cinématique libère les deux participants (lanceur ou cible)", function()
		for _, who in { "A", "D" } do
			local w = vsDummy("VoidSorcerer", 0, -10)
			w.session:setAwakening("A", Combat.Awakening.Max)
			cast(w, "A", "Ultimate")
			run(w, VS.Ultimate.Activation + 0.2)
			t.eq(state(w, "D"), "Cinematic", who .. " : cinématique en cours")
			w.runtime:clearFor(who)
			t.eq(state(w, "A"), "Neutral", who .. " : lanceur libéré")
			t.eq(state(w, "D"), "Neutral", who .. " : cible libérée")
			t.ok(not w.runtime:inCinematic("A") and not w.runtime:inCinematic("D"), who .. " : inCinematic faux")
			t.ok(not w.pinned.A and not w.pinned.D, who .. " : désépinglés")
			t.eq(w.session:get("A").awakening, Combat.Awakening.Max, who .. " : jauge conservée")
			run(w, VS.Ultimate.CinematicDuration)
			t.eq(hp(w, "D"), Combat.Health.Max, who .. " : aucun dégât après la remise à zéro")
		end
	end)

	t.test(
		"S-06 : clearFor sous panne (sortie du lanceur, diffusion) : cible libérée, orbe retirée, aucune erreur levée",
		function()
			local w = vsDummy("VoidSorcerer", 0, -10)
			-- Orbe tirée à l'écart (+X, aucune cible) : son effet vit encore pendant la cinématique.
			t.ok((cast(w, "A", "Ability1", V(1, 0, 0))), "Orbe de A")
			while state(w, "A") ~= "Neutral" and w.now < 2 do
				run(w, DT)
			end
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "Implosion de A sur D")
			while state(w, "D") ~= "Cinematic" and w.now < 3 do
				run(w, DT)
			end
			t.ok(w.runtime:inCinematic("D") and #w.runtime:activeEffects() == 1, "cinématique et orbe en cours")
			-- Pannes : la sortie de cinématique du lanceur et la diffusion de l'annulation lèvent une erreur.
			local setCinematic, emitEvent = w.api.setCinematic, w.runtime.world.emit
			w.api.setCinematic = function(key, active, partner, exit)
				if key == "A" and not active then
					error("setCinematic en panne (doublure S-06)")
				end
				setCinematic(key, active, partner, exit)
			end
			w.runtime.world.emit = function(key, event, data)
				if event == "Cancel" then
					error("diffusion en panne (doublure S-06)")
				end
				emitEvent(key, event, data)
			end
			local ok, err = pcall(w.runtime.clearFor, w.runtime, "A")
			t.ok(ok, "clearFor ne lève pas : " .. tostring(err))
			t.eq(state(w, "D"), "Neutral", "cible libérée malgré la panne du lanceur")
			t.ok(not w.runtime:inCinematic("A") and not w.runtime:inCinematic("D"), "inCinematic faux")
			t.ok(not w.pinned.A and not w.pinned.D, "désépinglés")
			t.eq(w.pins:count("D"), 0, "aucune demande d'épinglage restante")
			t.ok(#w.logs >= 2, "pannes journalisées : " .. #w.logs)
			run(w, DT)
			t.eq(#w.runtime:activeCasts(), 0, "action retirée")
			t.eq(#w.runtime:activeEffects(), 0, "orbe retirée après l'action en erreur")
			run(w, VS.Ultimate.CinematicDuration)
			t.eq(hp(w, "D"), Combat.Health.Max, "aucun dégât après la remise à zéro")
		end
	)

	t.test(
		"S-04 (a) : Grappin puis Implosion d'un tiers sur la même cible : saisie arrêtée, épinglage maintenu",
		function()
			local grapple, implosion = RB.Abilities.Ability3, VS.Ultimate
			local w = newWorld()
			addFighter(w, "A", "RubberBrawler", 0, 0) -- saisit D
			addFighter(w, "D", "RubberBrawler", 0, -6, { dummy = true, look = V(0, 0, 1) })
			addFighter(w, "C", "VoidSorcerer", 10, -6, { look = V(-1, 0, 0) }) -- tiers : Implosion sur D
			w.session:setAwakening("C", Combat.Awakening.Max)
			t.ok((cast(w, "C", "Ultimate", V(-1, 0, 0))), "Implosion de C (verrou sur D)")
			-- Grappin lancé pour que la capture de C tombe au milieu de la traction.
			local reachTime = 6 / (grapple.Range / grapple.ExtendTime)
			run(w, implosion.Activation - grapple.PullDuration / 2 - grapple.Activation - reachTime)
			t.ok((cast(w, "A", "Ability3")), "Grappin de A")
			local caughtPos, pinnedAll, still, frames = nil, true, true, 0
			for _ = 1, math.floor((implosion.Activation + implosion.CinematicDuration + 0.2) / DT + 0.5) do
				run(w, DT)
				if state(w, "D") == "Cinematic" then
					frames += 1
					caughtPos = caughtPos or w.pos.D
					pinnedAll = pinnedAll and w.pinned.D == true
					still = still and w.pos.D == caughtPos
				end
			end
			local grab, catch = firstEvent(w, "Grab"), firstEvent(w, "UltCinematic")
			t.ok(grab ~= nil and catch ~= nil and grab.at < catch.at, "saisie puis capture pendant la traction")
			t.ok(catch.at < grab.at + grapple.PullDuration, "capture avant la fin de la traction")
			t.ok(frames > 0, "cinématique observée")
			t.ok(pinnedAll, "D reste épinglé pendant toute la cinématique")
			t.ok(still, "le Grappin ne déplace plus D pendant la cinématique")
			t.ok(firstEvent(w, "Headbutt") == nil, "pas de coup de tête")
			t.eq(#journalFor(w, grapple.Id), 0, "aucun dégât du Grappin")
			local stopped = false
			for _, e in eventsOf(w, "Cancel") do
				if e.key == "A" and e.data.reason == "target_cinematic" then
					stopped = true
				end
			end
			t.ok(stopped, "saisie arrêtée (motif target_cinematic)")
			t.eq(hp(w, "D"), Combat.Health.Max - implosion.Damage, "dégâts de l'Implosion seulement")
			t.ok(not w.pinned.D and not w.pinned.C, "désépinglés à la fin")
			t.eq(w.pins:count("D"), 0)
		end
	)

	t.test(
		"S-04 (b) : Ressort Météore capturé en l'air par un ultime : épinglage maintenu, saut arrêté",
		function()
			local meteor, implosion = RB.Abilities.Ability4, VS.Ultimate
			-- Deux ordres de lancement (ordre des actions dans le pas) : l'ultime puis le saut (capture à 20 % du
			-- vol), puis le saut puis l'ultime (capture à 80 % du vol). A est un mannequin (aucune cible de référence
			-- pour son saut) et un mur est juste devant lui : saut vertical, toujours dans la sphère de l'Implosion.
			local plans = {
				{ first = "C", delay = implosion.Activation - meteor.Activation - meteor.LeapAirTime * 0.2 },
				{ first = "A", delay = meteor.Activation + meteor.LeapAirTime * 0.8 - implosion.Activation },
			}
			for _, plan in plans do
				local label = "ordre " .. plan.first .. " : "
				local w = newWorld()
				table.insert(w.walls, { axis = "Z", at = -1.5 })
				addFighter(w, "A", "RubberBrawler", 0, 0, { dummy = true, look = FORWARD })
				addFighter(w, "C", "VoidSorcerer", 0, 10)
				w.session:setAwakening("C", Combat.Awakening.Max)
				local second = if plan.first == "C" then "A" else "C"
				local function launch(key: string)
					if key == "C" then
						t.ok((cast(w, "C", "Ultimate")), label .. "Implosion de C (verrou sur A)")
					else
						t.ok((cast(w, "A", "Ability4")), label .. "Ressort Météore de A")
					end
				end
				launch(plan.first)
				run(w, plan.delay)
				launch(second)
				local caughtPos, pinnedAll, still, frames = nil, true, true, 0
				for _ = 1, math.floor((implosion.Activation + implosion.CinematicDuration + 0.4) / DT + 0.5) do
					run(w, DT)
					if state(w, "A") == "Cinematic" then
						frames += 1
						caughtPos = caughtPos or w.pos.A
						pinnedAll = pinnedAll and w.pinned.A == true
						still = still and w.pos.A == caughtPos
					end
				end
				t.ok(firstEvent(w, "Leap") ~= nil and frames > 0, label .. "saut puis capture")
				t.ok(caughtPos.Y > ROOT_Y + 1, label .. "capturé en l'air")
				t.ok(pinnedAll, label .. "A reste épinglé pendant toute la cinématique")
				t.ok(still, label .. "le saut ne déplace plus A")
				t.ok(firstEvent(w, "Impact") == nil, label .. "pas d'atterrissage du saut")
				t.eq(hp(w, "A"), Combat.Health.Max - implosion.Damage, label .. "dégâts de l'Implosion")
				t.ok(near(w.pos.A.Y, ROOT_Y, EPS), label .. "posé au sol au point de l'Implosion")
				t.ok(not w.pinned.A and not w.pinned.C, label .. "désépinglés à la fin")
			end
		end
	)

	t.test("S-04 (c) : l'Orbe n'attire pas une cible tenue par le Grappin (déplacement d'une autre action)", function()
		local grapple = RB.Abilities.Ability3
		local w = newWorld()
		addFighter(w, "A", "RubberBrawler", 0, 0)
		addFighter(w, "D", "RubberBrawler", 0, -6, { dummy = true, look = V(0, 0, 1) })
		addFighter(w, "C", "VoidSorcerer", 0, -30, { look = V(0, 0, 1) })
		t.ok((cast(w, "C", "Ability1", V(0, 0, 1))), "Orbe de C sur D")
		while firstEvent(w, "Zone") == nil and w.now < 2 do
			run(w, DT)
		end
		t.ok(firstEvent(w, "Zone") ~= nil, "zone posée sur D")
		t.ok((cast(w, "A", "Ability3")), "Grappin de A sur D, dans la zone")
		local holds = 0
		for _ = 1, math.floor(1.5 / DT + 0.5) do
			run(w, DT)
			local grab = firstEvent(w, "Grab")
			if grab and firstEvent(w, "Headbutt") == nil and w.now >= grab.at + grapple.PullDuration then
				holds += 1
				t.ok(near(w.pos.D.Z, -grapple.PullEndDistance, EPS), "tenue par le Grappin : " .. tostring(w.pos.D.Z))
			end
		end
		t.ok(holds > 0, "phase de maintien observée")
		t.ok(firstEvent(w, "Headbutt") ~= nil, "coup de tête porté")
	end)

	t.test(
		"S-01 : Poing Colosse : dérive de 5 studs pendant l'activation, la cible à 19 studs n'est pas prise",
		function()
			local ult = RB.Ultimate
			local w = vsDummy("RubberBrawler", 0, -19)
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			run(w, ult.Activation / 2)
			w.pos.A = V(0, ROOT_Y, -5) -- client modifié : la racine avance de 5 studs malgré l'immobilisation
			run(w, ult.Activation)
			t.ok(firstEvent(w, "UltCinematic") == nil, "pas de cinématique")
			t.ok(firstEvent(w, "UltWhiff") ~= nil, "échec")
			t.eq(hp(w, "D"), Combat.Health.Max)
			t.eq(w.session:get("A").awakening, Combat.Awakening.AfterMiss)
		end
	)

	t.test("S-01 : Grappin : dérive de 5 studs pendant l'activation, la cible à 28 studs n'est pas saisie", function()
		local grapple = RB.Abilities.Ability3
		local w = vsDummy("RubberBrawler", 0, -28)
		t.ok((cast(w, "A", "Ability3")), "Grappin accepté")
		run(w, grapple.Activation / 2)
		w.pos.A = V(0, ROOT_Y, -5)
		run(w, grapple.Duration)
		t.ok(firstEvent(w, "Grab") == nil, "pas de saisie")
		t.eq(hp(w, "D"), Combat.Health.Max)
		-- Témoin : sans dérive, une cible à portée est saisie.
		local w2 = vsDummy("RubberBrawler", 0, -(grapple.Range - 1))
		cast(w2, "A", "Ability3")
		run(w2, grapple.Duration + 0.1)
		t.ok(firstEvent(w2, "Grab") ~= nil, "témoin saisi")
	end)

	t.test("S-01 : Grappin : portée de saisie mesurée depuis le point figé, même si le lanceur recule", function()
		local grapple = RB.Abilities.Ability3
		local w = vsDummy("RubberBrawler", 0, -(grapple.Range - 1))
		t.ok((cast(w, "A", "Ability3")), "Grappin accepté")
		run(w, grapple.Activation / 2)
		-- Recul au-delà de la tolérance de portée : ligne et portée restent celles du point de lancement.
		w.pos.A = V(0, ROOT_Y, grapple.GrabRangeTolerance + 2)
		run(w, grapple.Duration)
		t.ok(firstEvent(w, "Grab") ~= nil, "saisie évaluée depuis le point de lancement")
	end)

	t.test(
		"S-01 : conflit A3 évalué depuis le point figé : une dérive pendant l'activation n'y échappe pas",
		function()
			local implosion, colossus = VS.Ultimate, RB.Ultimate
			local w = duel("VoidSorcerer", "RubberBrawler", 6)
			w.session:setAwakening("A", Combat.Awakening.Max)
			w.session:setAwakening("B", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "Implosion de A (verrou sur B)")
			run(w, (implosion.Activation - colossus.Activation) / 2)
			t.ok((cast(w, "B", "Ultimate", V(0, 0, 1))), "Poing Colosse de B, lancé après, dans la sphère de A")
			-- Client modifié : B sort latéralement de la sphère de A malgré l'immobilisation ; A reste dans son cône.
			w.pos.B = V(implosion.Hitbox.Radius + 3, ROOT_Y, -6)
			runUntil(w, implosion.Activation + implosion.CinematicDuration + 0.2)
			local conflict = firstEvent(w, "UltConflict")
			t.ok(conflict ~= nil and conflict.key == "B", "conflit constaté par B depuis son point de lancement")
			t.ok(firstEvent(w, "UltCinematic") == nil, "aucune cinématique")
			t.eq(hp(w, "A"), Combat.Health.Max, "le Poing Colosse de B ne s'applique pas")
			t.eq(w.session:get("B").awakening, Combat.Awakening.Max, "B récupère sa jauge (A3)")
			t.eq(hp(w, "B"), Combat.Health.Max, "B, sorti de la sphère, n'est pas pris (position de la victime)")
		end
	)

	t.test(
		"Poing Colosse : activation à 0,70 s (décision du propriétaire du 20/12/2026, HYP-T006-03, CA-ULT-001-3)",
		function()
			-- Instants de la décision, écrits en clair : ce test contrôle la configuration elle-même.
			local w = vsDummy("RubberBrawler", 0, -10)
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			local announce = firstEvent(w, "Cast")
			t.ok(announce ~= nil and announce.at == 0, "annonce Cast diffusée à t = 0")
			runUntil(w, 0.65)
			t.ok(firstEvent(w, "UltCinematic") == nil and state(w, "D") ~= "Cinematic", "rien n'est évalué à 0,60 s")
			runUntil(w, 0.70 + DT)
			local impact = firstEvent(w, "UltCinematic")
			t.ok(
				impact ~= nil and impact.at >= 0.70 - EPS and impact.at <= 0.70 + DT + EPS,
				"impact évalué à 0,70 s : " .. tostring(impact and impact.at)
			)
			local lead = impact.at - announce.at
			t.ok(lead >= 0.70 - EPS, "au moins 0,7 s entre l'annonce et l'impact")
			t.ok(
				lead - 0.20 >= 0.40 + 0.10 - EPS,
				"CA-ULT-001-3 : 0,5 s après 200 ms de latence (0,4 s + marge 0,1 s)"
			)
			runUntil(w, 3.15)
			t.eq(hp(w, "D"), Combat.Health.Max, "pas de dégâts avant 3,20 s")
			runUntil(w, 3.25)
			local finals = journalFor(w, RB.Ultimate.Id)
			t.eq(#finals, 1, "dégâts finaux")
			t.ok(finals[1].t >= 3.20 - EPS and finals[1].t <= 3.20 + 2 * DT, "dégâts à 3,20 s : " .. finals[1].t)
			t.eq(finals[1].final, 30)
			-- Échec : évalué à 0,70 s, récupération d'1,0 s jusqu'à 1,70 s.
			local w2 = vsDummy("RubberBrawler", 0, -19)
			w2.session:setAwakening("A", Combat.Awakening.Max)
			cast(w2, "A", "Ultimate")
			runUntil(w2, 0.70 + DT)
			local whiff = firstEvent(w2, "UltWhiff")
			t.ok(
				whiff ~= nil and whiff.at >= 0.70 - EPS and whiff.at <= 0.70 + DT + EPS,
				"échec évalué à 0,70 s : " .. tostring(whiff and whiff.at)
			)
			runUntil(w2, 1.65)
			t.ok(state(w2, "A") ~= "Neutral", "récupération en cours à 1,65 s")
			runUntil(w2, 1.75)
			t.eq(state(w2, "A"), "Neutral", "récupération terminée à 1,70 s")
		end
	)

	-- Lot 2 bis du 22/12/2026 (revue ciblée AG-10 N-01 à N-04, recontrôle AG-09 AN-09) ---------------------------

	local function flatFrom(origin: any, pos: any): number
		return math.sqrt((pos.X - origin.X) ^ 2 + (pos.Z - origin.Z) ^ 2)
	end

	t.test(
		"N-01 P2 : Poing Colosse, victime à 2,5 studs devant un mur à 3,5 : posée devant le mur, 30 dégâts",
		function()
			-- Jeu légitime, sans triche (sonde P2 de la revue AG-10) : avant N-01, la victime était posée à 6 studs,
			-- derrière le mur.
			local ult = RB.Ultimate
			local wallAt = -3.5
			local w = vsDummy("RubberBrawler", 0, -2.5)
			table.insert(w.walls, { axis = "Z", at = wallAt })
			w.session:setAwakening("A", Combat.Awakening.Max)
			local origin = w.pos.A
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			local behind = false
			for _ = 1, math.floor((ult.Activation + ult.CinematicDuration + 0.2) / DT + 0.5) do
				run(w, DT)
				if w.pos.D.Z <= wallAt then
					behind = true
				end
			end
			t.ok(firstEvent(w, "UltCinematic") ~= nil, "victime prise")
			t.eq(hp(w, "D"), Combat.Health.Max - ult.Damage, "30 dégâts")
			t.ok(not behind, "jamais derrière le mur : " .. tostring(w.pos.D.Z))
			t.ok(
				flatFrom(origin, w.pos.D) <= math.abs(wallAt) - Fighters.Tech.AimWallMargin + EPS,
				"au plus 3,5 − AimWallMargin du point figé : " .. tostring(flatFrom(origin, w.pos.D))
			)
			t.ok(near(w.pos.D.Y, ROOT_Y, EPS), "posée au sol")
		end
	)

	t.test(
		"N-01 P2b : Poing Colosse, dérive de 40 studs pendant l'activation, mur au milieu : pose depuis le point figé",
		function()
			local ult = RB.Ultimate
			local wallX = 20
			local w = vsDummy("RubberBrawler", 0, -10)
			table.insert(w.walls, { axis = "X", at = wallX })
			w.session:setAwakening("A", Combat.Awakening.Max)
			local origin = w.pos.A
			t.ok((cast(w, "A", "Ultimate")), "ultime accepté")
			run(w, ult.Activation / 2)
			w.pos.A = V(40, ROOT_Y, 0) -- client modifié : la racine passe derrière le mur malgré l'immobilisation
			local behind = false
			for _ = 1, math.floor((ult.Activation + ult.CinematicDuration + 0.2) / DT + 0.5) do
				run(w, DT)
				if w.pos.D.X >= wallX then
					behind = true
				end
			end
			t.ok(firstEvent(w, "UltCinematic") ~= nil, "victime prise (cône depuis le point figé)")
			t.eq(hp(w, "D"), Combat.Health.Max - ult.Damage, "30 dégâts")
			t.ok(not behind, "jamais derrière le mur : x = " .. tostring(w.pos.D.X))
			t.ok(
				near(w.pos.D.X, origin.X, EPS) and near(w.pos.D.Z, origin.Z - ult.VictimEndOffsetForward, EPS),
				string.format(
					"posée à VictimEndOffsetForward devant le point figé : (%.2f ; %.2f)",
					w.pos.D.X,
					w.pos.D.Z
				)
			)
		end
	)

	t.test(
		"N-01 P1 : Grappin, lanceur déplacé de 30 studs derrière un mur pendant l'activation : cible jamais au-delà",
		function()
			local grapple = RB.Abilities.Ability3
			local wallX = 10
			local w = vsDummy("RubberBrawler", 0, -10)
			table.insert(w.walls, { axis = "X", at = wallX })
			local origin = w.pos.A
			t.ok((cast(w, "A", "Ability3")), "Grappin accepté")
			run(w, grapple.Activation / 2)
			w.pos.A = V(30, ROOT_Y, 0) -- client modifié : la racine passe derrière le mur (x = 10)
			local crossed = false
			for _ = 1, math.floor((grapple.Duration + 0.2) / DT + 0.5) do
				run(w, DT)
				if w.pos.D.X >= wallX then
					crossed = true
				end
			end
			local grab = firstEvent(w, "Grab")
			t.ok(grab ~= nil, "saisie validée depuis le point figé")
			t.ok(not crossed, "la cible ne dépasse jamais le mur : x = " .. tostring(w.pos.D.X))
			local to = grab.data.to
			t.ok(
				near(flatFrom(origin, to), grapple.PullEndDistance, EPS) and near(to.X, origin.X, EPS),
				string.format("destination à PullEndDistance du point figé : (%.2f ; %.2f)", to.X, to.Z)
			)
			t.ok(
				near(w.pos.D.X, origin.X, EPS) and near(w.pos.D.Z, origin.Z - grapple.PullEndDistance, EPS),
				"cible tirée devant le point figé"
			)
			t.eq(hp(w, "D"), Combat.Health.Max - grapple.Damage, "coup de tête porté")
		end
	)

	t.test(
		"N-01 : traction du Grappin contre un obstacle forcé sur le segment : arrêt à une demi-largeur de corps",
		function()
			-- Muret bas : le bras et la vue passent au-dessus (rayon du lancement et ligne de vue forcés), le corps
			-- tiré non. Seule la sonde de traction empêche la traversée (comme le test S-07 « ligne de vue forcée »).
			local grapple = RB.Abilities.Ability3
			local wallAt = -6
			local w = vsDummy("RubberBrawler", 0, -10)
			table.insert(w.walls, { axis = "Z", at = wallAt })
			local launch = w.pos.A
			local obstacle = w.runtime.world.obstacle
			w.runtime.world.obstacle = function(from, to)
				if from.X == launch.X and from.Z == launch.Z then
					return nil
				end
				return obstacle(from, to)
			end
			w.runtime.world.lineOfSight = function()
				return true
			end
			t.ok((cast(w, "A", "Ability3")), "Grappin accepté")
			local crossed = false
			for _ = 1, math.floor((grapple.Duration + 0.2) / DT + 0.5) do
				run(w, DT)
				if w.pos.D.Z > wallAt then
					crossed = true
				end
			end
			local grab = firstEvent(w, "Grab")
			t.ok(grab ~= nil, "saisie")
			t.ok(not crossed, "jamais de l'autre côté de l'obstacle")
			local stop = wallAt - Combat.Tech.HurtboxBodyRadius
			t.ok(near(grab.data.to.Z, stop, EPS), "destination raccourcie : " .. tostring(grab.data.to.Z))
			t.ok(near(w.pos.D.Z, stop, EPS), "arrêt à HurtboxBodyRadius de l'obstacle : " .. tostring(w.pos.D.Z))
			t.ok(w.pos.D.Z > -10 + EPS, "tirée jusqu'à l'obstacle")
		end
	)

	t.test(
		"AN-09 : panne d'épinglage au début de la cinématique de l'Implosion : participants Neutral et désépinglés",
		function()
			-- Sonde du recontrôle AG-09 : setPinned du lanceur lève une erreur dès que la cible est en Cinematic.
			local implosion = VS.Ultimate
			local w = vsDummy("VoidSorcerer", 0, -10)
			local setPinned = w.runtime.world.setPinned
			w.runtime.world.setPinned = function(key, pinned)
				if key == "A" and pinned and state(w, "D") == "Cinematic" then
					error("setPinned en panne (sonde AN-09)")
				end
				setPinned(key, pinned)
			end
			w.session:setAwakening("A", Combat.Awakening.Max)
			t.ok((cast(w, "A", "Ultimate")), "Implosion acceptée")
			run(w, implosion.Activation + implosion.CinematicDuration + 1)
			t.ok(#w.logs >= 1, "panne journalisée")
			t.eq(state(w, "A"), "Neutral", "lanceur sorti de la cinématique")
			t.eq(state(w, "D"), "Neutral", "cible sortie de la cinématique")
			t.ok(not w.runtime:inCinematic("A") and not w.runtime:inCinematic("D"), "inCinematic faux")
			t.ok(not w.pinned.A and not w.pinned.D, "désépinglés")
			t.eq(w.pins:count("A"), 0, "aucune demande pour le lanceur")
			t.eq(w.pins:count("D"), 0, "aucune demande pour la cible")
			t.eq(#w.runtime:activeCasts(), 0, "action retirée")
			t.eq(hp(w, "D"), Combat.Health.Max, "aucun dégât")
		end
	)

	t.test(
		"N-02 (b) : panne après les dégâts finaux de l'ultime : jauge du lanceur à AfterHit, nouvel ultime refusé",
		function()
			-- Panne 1 (consigne) : la sortie de cinématique de la cible lève une erreur juste après les dégâts finaux.
			-- Panne 2 : l'applyHit final lève une erreur après avoir appliqué les dégâts (abonné d'un signal).
			local ult = RB.Ultimate
			for _, mode in { "sortie de la cible", "applyHit final" } do
				local label = mode .. " : "
				local w = vsDummy("RubberBrawler", 0, -10)
				w.session:setAwakening("A", Combat.Awakening.Max)
				local setCinematic, applyHit = w.api.setCinematic, w.api.applyHit
				if mode == "sortie de la cible" then
					w.api.setCinematic = function(key, active, partner, exit)
						if key == "D" and not active and exit == "GettingUp" then
							error("sortie de cinématique en panne (doublure N-02)")
						end
						setCinematic(key, active, partner, exit)
					end
				else
					w.api.applyHit = function(a, target, spec)
						local result = applyHit(a, target, spec)
						if spec.attackId == ult.Id then
							error("panne après les dégâts finaux (doublure N-02)")
						end
						return result
					end
				end
				t.ok((cast(w, "A", "Ultimate")), label .. "ultime accepté")
				run(w, ult.Activation + ult.CinematicDuration + 0.2)
				t.ok(#w.logs >= 1, label .. "panne journalisée")
				t.eq(hp(w, "D"), Combat.Health.Max - ult.Damage, label .. "dégâts finaux appliqués")
				t.eq(w.session:get("A").awakening, Combat.Awakening.AfterHit, label .. "jauge réconciliée")
				t.ok(state(w, "A") ~= "Cinematic" and state(w, "D") ~= "Cinematic", label .. "participants libérés")
				local ok, reason = cast(w, "A", "Ultimate")
				t.ok(not ok and reason == "awakening", label .. "nouvel ultime refusé : " .. tostring(reason))
			end
		end
	)

	t.test(
		"N-03 : clearFor appelé pendant un applyHit ou un épinglage (ré-entrance) : aucun épinglage résiduel",
		function()
			-- 1. Consigne : une doublure d'api.applyHit appelle clearFor sur le lanceur pendant la capture de l'ultime
			--    (evaluateUlt). 2. Pendant le coup d'une cible secondaire (boucle d'evaluateUlt). 3. Pendant
			--    l'épinglage du lanceur, au début de la cinématique (garde de pin). 4. et 5. Grappin : pendant le coup
			--    de saisie, puis pendant le coup de tête (gardes de GrabLine).
			local tech, grapple = Fighters.Tech, RB.Abilities.Ability3
			local plans = {
				{ name = "capture", fighter = "RubberBrawler", slot = "Ultimate", suffix = tech.CatchSuffix },
				{
					name = "cible secondaire",
					fighter = "RubberBrawler",
					slot = "Ultimate",
					suffix = tech.SecondarySuffix,
					secondary = true,
				},
				{ name = "épinglage", fighter = "VoidSorcerer", slot = "Ultimate", onPin = true },
				{ name = "saisie", fighter = "RubberBrawler", slot = "Ability3", suffix = tech.GrabSuffix },
				{ name = "coup de tête", fighter = "RubberBrawler", slot = "Ability3", id = grapple.Id },
			}
			for _, plan in plans do
				local label = plan.name .. " : "
				local w = vsDummy(plan.fighter, 0, -6)
				-- Cible secondaire seulement pour le scénario 2 : ailleurs, la garde qui suit le coup secondaire
				-- masquerait celle du scénario testé.
				local keys = { "A", "D" }
				if plan.secondary then
					addFighter(w, "E", "RubberBrawler", 2, -12, { dummy = true })
					table.insert(keys, "E")
				end
				w.session:setAwakening("A", Combat.Awakening.Max)
				local reentered = false
				local function reenter()
					if not reentered then
						reentered = true
						w.runtime:clearFor("A")
					end
				end
				if plan.onPin then
					local setPinned = w.runtime.world.setPinned
					w.runtime.world.setPinned = function(key, pinned)
						setPinned(key, pinned)
						if key == "A" and pinned then
							reenter()
						end
					end
				else
					local applyHit = w.api.applyHit
					w.api.applyHit = function(a, target, spec)
						local result = applyHit(a, target, spec)
						local id = spec.attackId
						local suffix = plan.suffix
						if a == "A" and (id == plan.id or (suffix and string.sub(id, -#suffix) == suffix)) then
							reenter()
						end
						return result
					end
				end
				t.ok((cast(w, "A", plan.slot)), label .. "lancement")
				run(w, VS.Ultimate.Activation + VS.Ultimate.CinematicDuration + 0.5)
				t.ok(reentered, label .. "ré-entrance jouée")
				for _, key in keys do
					t.eq(w.pins:count(key), 0, label .. "aucune demande d'épinglage pour " .. key)
					t.ok(not w.pinned[key], label .. key .. " n'est pas ancré")
					t.ok(state(w, key) ~= "Cinematic", label .. key .. " n'est pas en Cinematic")
					t.ok(not w.runtime:inCinematic(key), label .. "inCinematic faux pour " .. key)
				end
				t.eq(#w.runtime:activeCasts(), 0, label .. "aucune action en cours")
				t.ok(firstEvent(w, "UltCinematic") == nil, label .. "aucune cinématique annoncée")
				t.ok(firstEvent(w, "Headbutt") == nil, label .. "aucun coup de tête annoncé après l'annulation")
				if plan.id == nil then
					t.ok(firstEvent(w, "Grab") == nil, label .. "aucune saisie annoncée")
				end
				local cancelled = firstEvent(w, "Cancel")
				t.ok(cancelled ~= nil and cancelled.data.reason == "reset", label .. "annulation diffusée (reset)")
			end
		end
	)
end
