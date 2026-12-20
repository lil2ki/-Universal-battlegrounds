--!strict
-- T-010 : registre des combattants (FON-CHR-001, RG-CHR-01 à 03, RG-CHR-05, RG-CHR-08), validation de chargement
-- (TA-CHR-001-1), changement de combattant (RG-CHR-03), règles communes (chronologie, annulation, jauge).
local Combat = require("../src/shared/Config/Combat")
local Dash = require("../src/shared/Combat/DashRules")
local Fighters = require("../src/shared/Config/Fighters")
local Registry = require("../src/shared/Fighters/Registry")
local Rules = require("../src/shared/Fighters/Rules")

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

return function(t: any)
	t.test("la configuration livrée est valide (tous les combattants actifs jouables)", function()
		local ok, errors = Registry.validateAll()
		t.ok(ok, table.concat(errors, " ; "))
		t.ok(Registry.isPlayable("RubberBrawler"), "RubberBrawler jouable")
		t.ok(Registry.isPlayable("VoidSorcerer"), "VoidSorcerer jouable")
		t.ok(not Registry.isPlayable("ShadeLord"), "ShadeLord « bientôt » non jouable (RG-CHR-02)")
	end)

	t.test("TA-CHR-001-1 : Rafale à 0,25 s d'activation et 10 dégâts refusée au chargement (RG-CHR-08)", function()
		local cfg = deepCopy(Fighters)
		cfg.Kits.RubberBrawler.Abilities.Ability2.Activation = 0.25
		local ok, errors = Registry.validateFighter("RubberBrawler", cfg)
		t.ok(not ok, "refus attendu")
		t.ok(string.find(table.concat(errors, " "), "Ability2.Activation", 1, true) ~= nil, table.concat(errors, " ; "))
		-- 9,6 dégâts à 0,25 s : accepté (alternative de IC-02).
		cfg.Kits.RubberBrawler.Abilities.Ability2.DamagePerTick = 1.2
		t.ok((Registry.validateFighter("RubberBrawler", cfg)), "9,6 dégâts à 0,25 s accepté")
	end)

	t.test("RG-CHR-08 : capacité imblocable sous 0,35 s refusée ; comportement inconnu refusé", function()
		local cfg = deepCopy(Fighters)
		cfg.Kits.RubberBrawler.Abilities.Ability3.Activation = 0.3
		t.ok(not (Registry.validateFighter("RubberBrawler", cfg)), "Grappin à 0,3 s refusé")
		local cfg2 = deepCopy(Fighters)
		cfg2.Kits.VoidSorcerer.Abilities.Ability1.Behavior = "Inconnu"
		t.ok(not (Registry.validateFighter("VoidSorcerer", cfg2)), "comportement inconnu refusé")
	end)

	t.test("RG-CHR-05 : multiplicateurs hors bornes refusés ; RG-ULT-01 : activation d'ultime bornée", function()
		local cfg = deepCopy(Fighters)
		cfg.Roster.VoidSorcerer.SpeedModifier = 1.3
		t.ok(not (Registry.validateFighter("VoidSorcerer", cfg)), "vitesse 1,3 refusée")
		local cfg2 = deepCopy(Fighters)
		cfg2.Kits.VoidSorcerer.Ultimate.Activation = 0.5
		t.ok(not (Registry.validateFighter("VoidSorcerer", cfg2)), "ultime à 0,5 s refusé")
		local cfg3 = deepCopy(Fighters)
		cfg3.Kits.VoidSorcerer.Ultimate.CinematicDuration = 3.5
		t.ok(not (Registry.validateFighter("VoidSorcerer", cfg3)), "cinématique de 3,5 s refusée (RG-ULT-02)")
	end)

	t.test("CA-CHR-001-2 : combattant retiré ou inconnu -> combattant par défaut ; retiré absent du menu", function()
		local cfg = deepCopy(Fighters)
		cfg.Roster.VoidSorcerer.Status = cfg.Tech.StatusRetired
		t.eq(Registry.resolve("VoidSorcerer", cfg), cfg.DefaultFighterId)
		t.eq(Registry.resolve("Inconnu", cfg), cfg.DefaultFighterId)
		t.eq(Registry.resolve(nil, cfg), cfg.DefaultFighterId)
		t.eq(Registry.resolve("VoidSorcerer"), "VoidSorcerer")
		t.ok(table.find(Registry.listVisible(cfg), "VoidSorcerer") == nil, "retiré masqué")
		t.ok(table.find(Registry.listVisible(cfg), "ShadeLord") ~= nil, "« bientôt » affiché grisé")
	end)

	t.test("RG-CHR-03 : hub seulement, hors file, hors match, une fois toutes les 5 s", function()
		local R = Fighters.Tech.Refusals
		local base = { requested = "VoidSorcerer", current = "RubberBrawler", now = 100 }
		t.ok((Registry.canSelect(base)), "hub sans contexte : accepté")
		local function reason(overrides: any): string?
			local request = table.clone(base) :: any
			for k, v in overrides do
				request[k] = v
			end
			local _, why = Registry.canSelect(request)
			return why
		end
		t.eq(reason({ context = "Queue" }), R.InQueue)
		t.eq(reason({ context = "Match" }), R.NotInHub)
		t.eq(reason({ inMatch = true }), R.NotInHub)
		t.eq(reason({ readyAt = 100 + Fighters.ChangeCooldown - 0.1 }), R.Cooldown)
		t.eq(reason({ readyAt = 100 }), nil)
		t.eq(reason({ requested = "ShadeLord" }), R.Unavailable)
		t.eq(reason({ requested = "Inconnu" }), R.Unknown)
		t.eq(reason({ requested = "RubberBrawler" }), R.Already)
		t.eq(reason({ context = "Training" }), nil)
	end)

	t.test("RG-CHR-01 : combattants actifs gratuits (défaut D-02, [HYP] non tranché)", function()
		for id, entry in Fighters.Roster do
			if entry.Status == Fighters.Tech.StatusActive then
				t.ok(Fighters.Kits[id].Identity.Free == true, id)
			end
		end
	end)

	t.test(
		"Rules : chronologie = activation + occupation (Duration, P-07) ; ultime = récupération d'échec",
		function()
			local sling = Fighters.Kits.RubberBrawler.Abilities.Ability1
			local tl = Rules.timeline(sling, false)
			t.eq(tl.startup, 0.35)
			t.ok(math.abs(Rules.endsAt(10, tl) - 10.8) < 1e-9, "fin à 0,80 s")
			local spec = Rules.actionSpec(sling, "Ability1", false, 7)
			t.eq(spec.cooldownKey, "Ability1")
			t.eq(spec.cooldown, 7)
			t.eq(spec.action, "Ability")
			local ult = Fighters.Kits.RubberBrawler.Ultimate
			local ultSpec = Rules.actionSpec(ult, "Ultimate", true, 1)
			t.eq(ultSpec.action, "Ultimate")
			t.eq(ultSpec.cooldownKey, nil)
			t.eq(ultSpec.recovery, Combat.Ultimate.MissRecovery)
		end
	)

	t.test("Rules : RG-CHR-10 (Activation / Whole / None) et jauge après l'ultime (RG-CBT-23, A3)", function()
		t.ok(Rules.cancels("Activation", 0.2, 0.35), "coupé pendant l'activation")
		t.ok(not Rules.cancels("Activation", 0.5, 0.35), "engagé après l'activation")
		t.ok(Rules.cancels("Whole", 0.5, 0.35), "Whole : toujours")
		t.ok(not Rules.cancels("None", 0.1, 0.15), "None : jamais")
		t.ok(not Rules.cancels("Activation", nil, 0.35), "pas de coupure")
		t.eq(Rules.gaugeAfter("hit"), Combat.Awakening.AfterHit)
		t.eq(Rules.gaugeAfter("miss"), Combat.Awakening.AfterMiss)
		t.eq(Rules.gaugeAfter("cancel"), Combat.Awakening.AfterMiss)
		t.eq(Rules.gaugeAfter("conflict"), Combat.Awakening.Max)
		t.ok(Rules.cinematicDuration(Fighters.Kits.VoidSorcerer.Ultimate) <= Combat.Ultimate.CinematicMax, "RG-ULT-02")
	end)

	t.test(
		"TA-CHR-002-5 : dash offensif du Rubber Brawler sans cible = 27,6 studs ; Void Sorcerer latéral 0,2125 s",
		function()
			local rb = Dash.plan("Offensive", Fighters.Kits.RubberBrawler.Dash, false)
			t.ok(math.abs(rb.distance - 27.6) < 1e-6, tostring(rb.distance))
			local vs = Dash.plan("Lateral", Fighters.Kits.VoidSorcerer.Dash, false)
			t.ok(math.abs(vs.duration - 0.2125) < 1e-6, tostring(vs.duration))
		end
	)

	t.test("walkSpeed : base × SpeedModifier borné (DE-1, coordination avec CombatService)", function()
		t.eq(Registry.walkSpeed(16, "RubberBrawler"), 16)
		local cfg = deepCopy(Fighters)
		cfg.Roster.RubberBrawler.SpeedModifier = 2
		t.ok(math.abs(Registry.walkSpeed(16, "RubberBrawler", cfg) - 16 * cfg.Bounds.SpeedModifierMax) < 1e-9, "borné")
	end)
end
