--!strict
-- T-015 : logique pure des VFX (catalogue, paramètres, accessibilité, plafonds et nettoyage).
-- Les builders (instances Roblox) ne sont pas exécutables sous Lune : revue Studio par le propriétaire (ENF-VIS-003).
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Cfg = require("../src/shared/Config/Effects")
local Fighters = require("../src/shared/Config/Fighters")
local Catalog = require("../src/client/Effects/Catalog")
local Params = require("../src/client/Effects/Params")
local Registry = require("../src/client/Effects/Registry")

local FAMILIES = { Burst = true, Wave = true, Zone = true, Cone = true, Orb = true, Trail = true, Highlight = true }
local QUALITIES = { "Auto", "Low", "Medium", "High" }
local EXPECTED_TOTAL, EXPECTED_P1 = 45, 19

local function resolveAll(settings: any, fn: (id: string, resolved: any) -> ())
	for _, id in Catalog.ids(Cfg) do
		local def = Cfg.Catalog[id]
		fn(id, Params.resolve(Cfg, id, def, nil, settings))
	end
end

local function readManifestIds(path: string): { string }
	local ids = {}
	if not fs.isFile(path) then
		return ids
	end
	local data = serde.decode("json", fs.readFile(path))
	local list = data.assets or data
	for _, entry in list do
		if entry.type == "vfx" and entry.tache == "T-015" then
			table.insert(ids, entry.id)
		end
	end
	return ids
end

return function(t)
	t.test("45 effets : 19 P1 et 26 P2, tous au format UB_Vfx_", function()
		t.eq(#Catalog.ids(Cfg), EXPECTED_TOTAL)
		t.eq(#Catalog.idsByPriority(Cfg, Cfg.Budget.Priority.Critical), EXPECTED_P1)
		t.eq(#Catalog.idsByPriority(Cfg, Cfg.Budget.Priority.Normal), EXPECTED_TOTAL - EXPECTED_P1)
		for _, id in Catalog.ids(Cfg) do
			t.ok(
				string.match(id, "^UB_Vfx_[A-Z][A-Za-z0-9]*_[A-Z][A-Za-z0-9]*$") ~= nil,
				"nom hors convention : " .. id
			)
			t.ok(FAMILIES[Cfg.Catalog[id].Family] == true, "famille inconnue : " .. id)
		end
	end)

	t.test(
		"chaque identifiant VFX du manifeste (ajouts T-015 et manifeste) a un module d'effet, et réciproquement",
		function()
			local additions = readManifestIds("docs/03-Suivi/rapports/T-015-manifest-ajouts.json")
			t.ok(#additions > 0, "fichier d'ajouts absent ou vide")
			local merged = readManifestIds("assets/manifest.json")
			local inManifest = {}
			for _, id in additions do
				inManifest[id] = true
				if id ~= Cfg.Placeholder.Id and not string.find(id, "^UB_Vfx_Particle_") then
					t.ok(Cfg.Catalog[id] ~= nil, "pas de module pour " .. id)
				end
			end
			for _, id in merged do
				if id ~= Cfg.Placeholder.Id and not string.find(id, "^UB_Vfx_Particle_") then
					t.ok(Cfg.Catalog[id] ~= nil, "pas de module pour " .. id)
				end
				inManifest[id] = true
			end
			for id in Cfg.Catalog do
				t.ok(inManifest[id] == true, "effet absent du manifeste : " .. id)
			end
			t.ok(inManifest[Cfg.Placeholder.Id] == true, "placeholder absent")
		end
	)

	t.test("identifiant inconnu : repli PH-V, jamais d'erreur ; ancien préfixe UB_VFX_ normalisé", function()
		local unknown = Catalog.resolve(Cfg, "UB_Vfx_Nope_Nothing", nil)
		t.ok(unknown.fallback)
		t.eq(unknown.id, Cfg.Placeholder.Id)
		t.ok(Catalog.resolve(Cfg, nil, nil).fallback)
		t.ok(Catalog.resolve(Cfg, 12, nil).fallback)
		local legacy = Catalog.resolve(Cfg, "UB_VFX_CommonHitSpark_Light", nil)
		t.ok(not legacy.fallback)
		t.eq(legacy.id, "UB_Vfx_CommonHitSpark_Light")
		local fallbackParams = Params.resolve(Cfg, unknown.id, unknown.def, nil, {})
		t.ok(fallbackParams ~= nil and fallbackParams.transparency >= Cfg.Safety.MinTransparency)
	end)

	t.test("évènements de combat -> effets existants ; %s remplacé par l'Id du combattant", function()
		for kind in Cfg.Kinds do
			for _, fighter in { "RubberBrawler", "VoidSorcerer" } do
				local id = Catalog.forKind(Cfg, kind, fighter)
				t.ok(id ~= nil and Cfg.Catalog[id] ~= nil, "évènement sans effet : " .. kind .. " " .. fighter)
			end
		end
		t.eq(Catalog.forKind(Cfg, "HeavyCharge", "VoidSorcerer"), "UB_Vfx_VoidSorcererHeavy_Charge")
		t.eq(Catalog.forKind(Cfg, "Whiff", nil), nil)
	end)

	t.test("tailles des zones alignées sur Config.Fighters (RG-ULT-01, CA-CHR-003-3)", function()
		local rb = Fighters.Kits.RubberBrawler
		local vs = Fighters.Kits.VoidSorcerer
		local barrage = Cfg.Catalog.UB_Vfx_RubberBrawlerSpringBarrage_Pistons
		t.eq(barrage.Radius, rb.Abilities.Ability2.Hitbox.Range)
		t.eq(barrage.Angle, rb.Abilities.Ability2.Hitbox.AngleDeg)
		local aura = Cfg.Catalog.UB_Vfx_RubberBrawlerColossusFist_Aura
		t.eq(aura.Radius, rb.Ultimate.Hitbox.Range)
		t.eq(aura.Angle, rb.Ultimate.Hitbox.AngleDeg)
		t.eq(Cfg.Catalog.UB_Vfx_RubberBrawlerMeteorSpring_Shockwave.Radius, rb.Abilities.Ability4.Hitbox.Radius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererPullOrb_Zone.Radius, vs.Abilities.Ability1.ZoneRadius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererPullOrb_Projectile.Radius, vs.Abilities.Ability1.ProjectileRadius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererRepulseWave_Wave.Radius, vs.Abilities.Ability2.Hitbox.Radius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererFracture_Marking.Radius, vs.Abilities.Ability4.Hitbox.Radius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererFracture_Rupture.Height, vs.Abilities.Ability4.Hitbox.Height)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererImplosion_WarningCircle.Radius, vs.Ultimate.Hitbox.Radius)
		t.eq(Cfg.Catalog.UB_Vfx_VoidSorcererImplosion_Sphere.Radius, vs.Ultimate.Hitbox.Radius)
	end)

	t.test("télégraphies et P1 : jamais décoratifs, jamais ignorés, même en qualité Low", function()
		for _, id in Catalog.ids(Cfg) do
			local def = Cfg.Catalog[id]
			if def.Prio == Cfg.Budget.Priority.Critical or def.Telegraph then
				t.ok(def.Decorative ~= true, "P1 ou télégraphie décoratif : " .. id)
				t.ok(Params.resolve(Cfg, id, def, nil, { vfxQuality = "Low" }) ~= nil, "ignoré en Low : " .. id)
			end
		end
	end)

	t.test("aucun effet ne cache le combat : transparence >= plancher PH-V, quelle que soit la qualité", function()
		for _, quality in QUALITIES do
			for _, reduce in { true, false } do
				resolveAll({ vfxQuality = quality, flashReduction = reduce }, function(id, resolved)
					if resolved then
						t.ok(resolved.transparency >= Cfg.Safety.MinTransparency, "trop opaque : " .. id)
						t.ok(resolved.transparency <= 1, "transparence > 1 : " .. id)
						t.ok(resolved.duration > 0, "durée nulle : " .. id)
					end
				end)
			end
		end
		t.eq(Cfg.Safety.CanCollide, false)
		t.eq(Cfg.Safety.CanQuery, false)
		t.eq(Cfg.Safety.CanTouch, false)
	end)

	t.test(
		"réduction des flashs : durée raccourcie, effet plus transparent, moins de particules (ENF-ACC-002)",
		function()
			local id = "UB_Vfx_CommonParryFlash_Default"
			local def = Cfg.Catalog[id]
			local normal = Params.resolve(Cfg, id, def, nil, { flashReduction = false })
			local reduced = Params.resolve(Cfg, id, def, nil, { flashReduction = true })
			t.ok(normal ~= nil and reduced ~= nil)
			if normal and reduced then
				t.ok(reduced.duration <= Cfg.Accessibility.FlashReducedLifetime)
				t.ok(reduced.transparency > normal.transparency)
				t.ok(reduced.particles <= normal.particles)
			end
			for _, flashId in Catalog.ids(Cfg) do
				local flashDef = Cfg.Catalog[flashId]
				if flashDef.Flash then
					local r = Params.resolve(Cfg, flashId, flashDef, { duration = 5 }, { flashReduction = true })
					t.ok(
						r ~= nil and r.duration <= Cfg.Accessibility.FlashReducedLifetime,
						"flash non réduit : " .. flashId
					)
				end
			end
			local plain =
				Params.resolve(Cfg, "UB_Vfx_CommonHitSpark_Light", Cfg.Catalog.UB_Vfx_CommonHitSpark_Light, nil, {})
			local plainReduced = Params.resolve(
				Cfg,
				"UB_Vfx_CommonHitSpark_Light",
				Cfg.Catalog.UB_Vfx_CommonHitSpark_Light,
				nil,
				{ flashReduction = true }
			)
			t.ok(
				plain ~= nil and plainReduced ~= nil and plain.duration == plainReduced.duration,
				"un effet non flash ne change pas"
			)
		end
	)

	t.test("secousse de caméra : <= 0,3 s hors ultime, plafonnée en ultime, désactivable (ENF-VIS-005)", function()
		local count = 0
		for _, quality in QUALITIES do
			resolveAll({ vfxQuality = quality, cameraShake = "On" }, function(id, resolved)
				local def = Cfg.Catalog[id]
				if resolved and resolved.shake then
					count += 1
					local level = Cfg.Camera.Levels[def.Shake]
					local cap = if level.Ultimate then Cfg.Camera.UltimateMaxDuration else Cfg.Camera.MaxDuration
					t.ok(resolved.shake.duration <= cap, "secousse trop longue : " .. id)
					if not level.Ultimate then
						t.ok(resolved.shake.duration <= Cfg.Camera.MaxDuration, "secousse > 0,3 s hors ultime : " .. id)
					end
				end
			end)
		end
		t.ok(count > 0)
		resolveAll({ cameraShake = Cfg.Accessibility.ShakeOffValue }, function(id, resolved)
			t.ok(resolved == nil or resolved.shake == nil, "secousse non désactivée : " .. id)
		end)
		for name, level in Cfg.Camera.Levels do
			if not level.Ultimate then
				t.ok(level.Duration <= Cfg.Camera.MaxDuration, "niveau trop long : " .. name)
			end
		end
	end)

	t.test("variante allégée : Low réduit les particules et ignore les décoratifs ; Auto = Medium", function()
		local id = "UB_Vfx_CommonHitSpark_Heavy"
		local low = Params.resolve(Cfg, id, Cfg.Catalog[id], nil, { vfxQuality = "Low" })
		local high = Params.resolve(Cfg, id, Cfg.Catalog[id], nil, { vfxQuality = "High" })
		t.ok(low ~= nil and high ~= nil and low.particles < high.particles)
		t.eq(
			Params.resolve(
				Cfg,
				"UB_Vfx_CommonDust_Impact",
				Cfg.Catalog.UB_Vfx_CommonDust_Impact,
				nil,
				{ vfxQuality = "Low" }
			),
			nil
		)
		t.eq((Params.level(Cfg, "Auto")), "Medium")
		t.eq((Params.level(Cfg, "inconnu")), "Medium")
		t.eq((Params.level(Cfg, nil)), "Medium")
	end)

	t.test("durée serveur : options.duration remplace la durée du catalogue", function()
		local id = "UB_Vfx_VoidSorcererImplosion_WarningCircle"
		local resolved = Params.resolve(Cfg, id, Cfg.Catalog[id], { duration = 1.25 }, {})
		t.ok(resolved ~= nil and resolved.duration == 1.25)
	end)

	t.test("couleurs : orange Rubber Brawler, cyan Void Sorcerer, blanc commun (PH-V)", function()
		local function colorOf(id: string)
			local r = Params.resolve(Cfg, id, Cfg.Catalog[id], nil, {})
			return if r then r.color else nil
		end
		t.eq(colorOf("UB_Vfx_RubberBrawlerHeavy_Charge"), Cfg.Palette.Owner.RubberBrawler)
		t.eq(colorOf("UB_Vfx_VoidSorcererHeavy_Charge"), Cfg.Palette.Owner.VoidSorcerer)
		t.eq(colorOf("UB_Vfx_CommonHitSpark_Light"), Cfg.Palette.Owner.Common)
		t.eq(colorOf("UB_Vfx_CommonGuardBreak_Default"), Cfg.Palette.Tint.Danger)
	end)

	-- Registre : planificateur factice (temps simulé).
	local function newRegistry(budget: any)
		local timers: { { delay: number, fn: () -> () } } = {}
		local registry = Registry.new(budget, function(delay, fn)
			table.insert(timers, { delay = delay, fn = fn })
		end)
		local function flush()
			local pending = timers
			timers = {}
			for _, timer in pending do
				timer.fn()
			end
		end
		return registry, flush
	end
	local function newHandle(id: string, prio: number, cost: number, destroyed: { string })
		return {
			id = id,
			prio = prio,
			cost = cost,
			alive = false,
			destroy = function()
				table.insert(destroyed, id)
			end,
		}
	end

	t.test("nettoyage : aucun effet ne reste vivant après sa durée, chaque instance détruite une fois", function()
		local registry, flush = newRegistry(Cfg.Budget)
		local destroyed: { string } = {}
		local total = 0
		for index, id in Catalog.ids(Cfg) do
			if index <= Cfg.Budget.MaxLiveEffects then
				total += 1
				t.ok(registry:admit(newHandle(id, Cfg.Catalog[id].Prio, 0, destroyed), Cfg.Catalog[id].Duration))
			end
		end
		t.eq(registry:count(), total)
		flush()
		t.eq(registry:count(), 0)
		t.eq(registry:cost(), 0)
		t.eq(#destroyed, total)
	end)

	t.test("stop est idempotent ; clear nettoie tout", function()
		local registry, flush = newRegistry(Cfg.Budget)
		local destroyed: { string } = {}
		local a = newHandle("A", Cfg.Budget.Priority.Normal, 1, destroyed)
		registry:admit(a, 1)
		registry:remove(a)
		registry:remove(a)
		t.eq(#destroyed, 1)
		registry:admit(newHandle("B", Cfg.Budget.Priority.Normal, 1, destroyed), 1)
		registry:admit(newHandle("C", Cfg.Budget.Priority.Normal, 1, destroyed), 1)
		registry:clear()
		t.eq(registry:count(), 0)
		flush() -- les minuteurs tardifs ne détruisent rien une seconde fois
		t.eq(#destroyed, 3)
	end)

	t.test("plafonds : un P2 est refusé, un P1 évince un P2 ancien et n'est jamais refusé", function()
		local small = {
			Priority = Cfg.Budget.Priority,
			MaxLiveEffects = 2,
			MaxLiveParticleCost = 10,
			HardMaxLiveEffects = 3,
			CleanupGrace = 0,
		}
		local registry = newRegistry(small)
		local destroyed: { string } = {}
		local normal, critical = small.Priority.Normal, small.Priority.Critical
		t.ok(registry:admit(newHandle("n1", normal, 1, destroyed), 1))
		t.ok(registry:admit(newHandle("n2", normal, 1, destroyed), 1))
		t.ok(not registry:admit(newHandle("n3", normal, 1, destroyed), 1), "P2 admis au-delà du plafond")
		t.ok(registry:admit(newHandle("c1", critical, 1, destroyed), 1))
		t.eq(destroyed[1], "n1")
		t.ok(registry:admit(newHandle("c2", critical, 1, destroyed), 1))
		t.ok(registry:admit(newHandle("c3", critical, 1, destroyed), 1), "P1 refusé")
		t.ok(registry:count() <= small.HardMaxLiveEffects)
	end)

	t.test("plafond de particules : un effet trop coûteux est refusé (P2)", function()
		local budget = {
			Priority = Cfg.Budget.Priority,
			MaxLiveEffects = 10,
			MaxLiveParticleCost = 10,
			HardMaxLiveEffects = 20,
			CleanupGrace = 0,
		}
		local registry = newRegistry(budget)
		local destroyed: { string } = {}
		t.ok(registry:admit(newHandle("a", budget.Priority.Normal, budget.MaxLiveParticleCost, destroyed), 1))
		t.ok(not registry:admit(newHandle("b", budget.Priority.Normal, 1, destroyed), 1))
	end)

	t.test("configuration : budget cohérent et coût maximal d'un effet inférieur au plafond", function()
		t.ok(Cfg.Budget.HardMaxLiveEffects >= Cfg.Budget.MaxLiveEffects)
		for id, def in Cfg.Catalog do
			t.ok((def.Count or 0) <= Cfg.Budget.MaxLiveParticleCost, "effet trop coûteux : " .. id)
			t.ok(def.Duration > 0 and def.Radius > 0, "valeurs invalides : " .. id)
		end
	end)
end
