--!strict
-- T-012 (E-09, E-10 ; FON-NAV-008, RG-NAV-02, RG-NAV-12) : logique pure du HUD de combat
-- (src/client/Controllers/UI/HudModel.luau) utilisée par HudController et TouchController.
local C = require("../src/shared/Config/UI")
local Combat = require("../src/shared/Config/Combat")
local Fighters = require("../src/shared/Config/Fighters")
local Pvp = require("../src/shared/Config/Pvp")
local Table = require("../src/shared/Strings/Table")
local Core = require("../src/shared/Strings/Core")
local Formats = require("../src/shared/Strings/Formats")
local HudModel = require("../src/client/Controllers/UI/HudModel")
local Layout = require("../src/client/Controllers/UI/Layout")

local HUD = C.Hud
local PC_SIZES = { { 1920, 1080 }, { 1366, 768 }, { 1280, 720 }, { 1280, 1024 }, { 1024, 576 }, { 1024, 768 } }

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or 1e-6)
end

return function(t)
	-- Couches et visibilité --------------------------------------------------------------------------------------
	t.test("§3.9 : HUD visible en Match, Fosse et Training ; RoundInfo en Match seulement", function()
		local match = HudModel.layers("Match", false, false, false, C)
		t.ok(match.hud and match.roundInfo and match.killFeed and match.combo and match.settingsButton, "Match")
		t.ok(not match.withHub, "Match sans hub")
		local pit = HudModel.layers("Pit", false, false, false, C)
		t.ok(pit.hud and pit.withHub and not pit.roundInfo and pit.killFeed, "Fosse")
		t.ok(not pit.settingsButton, "Fosse : Paramètres déjà dans le bandeau du hub")
		local training = HudModel.layers("Training", false, false, false, C)
		t.ok(training.hud and not training.killFeed and not training.combo and not training.roundInfo, "Training")
		t.ok(not HudModel.layers("Hub", false, false, false, C).hud, "Hub : pas de HUD de combat")
		t.ok(not HudModel.layers("Queue", false, false, false, C).hud, "file : pas de HUD de combat")
		t.ok(not HudModel.layers(nil, false, false, false, C).hud, "contexte inconnu")
	end)

	t.test("RG-NAV-12 : cinématique, MVP, fin : HUD masqué ; bloc tactile masqué pour tout motif", function()
		t.ok(not HudModel.layers("Match", true, true, true, C).hud, "HUD masqué")
		t.ok(not HudModel.layers("Match", false, true, true, C).touch, "bloc tactile masqué (menu)")
		t.ok(HudModel.layers("Hub", false, false, true, C).touch, "bloc tactile actif au hub (RG-HUB-01)")
		t.ok(not HudModel.layers("Match", false, false, false, C).touch, "profil clavier : pas de bloc")
		t.ok(not HudModel.layers(nil, false, false, true, C).touch, "contexte inconnu : pas de bloc")
		t.eq(HudModel.isCinematic("Cinematic", C), true)
		t.eq(HudModel.isCinematic("Neutral", C), false)
		t.eq(HudModel.isCinematic(nil, C), false)
		t.eq(HUD.CinematicReason, "Cinematic", "motif masquant aussi le HUD (UIState)")
	end)

	t.test("§3.9.1 « Chargement » : HUD masqué tant que le personnage n'est pas chargé", function()
		t.eq(HudModel.hudEnabled(true, true), true)
		t.eq(HudModel.hudEnabled(true, false), false)
		t.eq(HudModel.hudEnabled(false, true), false)
	end)

	-- Disposition --------------------------------------------------------------------------------------------------
	t.test("E-09 : disposition PC large / étroite ; barre de capacités et touches affichées", function()
		local wide = HudModel.hudLayout(false, false, false, C)
		t.eq(wide.vitals, HUD.VitalsWide)
		t.eq(wide.health, HUD.Health)
		t.eq(wide.awakening, HUD.Awakening)
		t.ok(wide.abilityBar and wide.showKeys and not wide.narrow, "barre et touches")
		t.eq(wide.killFeed, HUD.KillFeed)
		t.eq(wide.killFeedLines, HUD.KillFeedLines)
		t.eq(wide.roundInfo, HUD.RoundInfo)
		t.eq(wide.settings, HUD.SettingsButton)
		local narrow = HudModel.hudLayout(false, true, false, C)
		t.eq(narrow.vitals, HUD.VitalsNarrow)
		t.ok(narrow.narrow, "drapeau étroit")
	end)

	t.test("E-10 : disposition mobile : Vitals en haut à gauche, barre masquée, fil des KO 3 lignes", function()
		local touch = HudModel.hudLayout(true, true, false, C)
		t.eq(touch.vitals, HUD.VitalsTouch)
		t.eq(touch.health, HUD.HealthTouch, "ordre PV, Éveil, garde")
		t.eq(touch.awakening, HUD.AwakeningTouch)
		t.ok(not touch.abilityBar, "barre masquée : les boutons tactiles portent les recharges")
		t.ok(not touch.narrow and not touch.showKeys, "ni variante étroite ni touches")
		t.eq(touch.killFeed, HUD.KillFeedTouch)
		t.eq(touch.killFeedLines, HUD.KillFeedLinesTouch)
		t.eq(touch.roundInfo, HUD.RoundInfoTouch)
		t.eq(touch.combo, HUD.ComboTouch)
		t.eq(touch.settings, HUD.SettingsButtonTouch)
		t.eq(touch.perf, HUD.PerfTouch)
	end)

	t.test(
		"Cohabitation avec le hub : Vitals mobile à y 0,17, fil des KO PC à y 0,12 (config non modifiée)",
		function()
			local touch = HudModel.hudLayout(true, false, true, C)
			t.ok(near(touch.vitals.Pos[2], HUD.VitalsTouchWithHubY), "Vitals mobile")
			t.ok(near(HUD.VitalsTouch.Pos[2], 0.02), "spec d'origine intacte")
			local pc = HudModel.hudLayout(false, false, true, C)
			t.ok(near(pc.killFeed.Pos[2], HUD.KillFeedWithHubY), "fil des KO PC")
			t.ok(near(HUD.KillFeed.Pos[2], 0.02), "spec d'origine intacte")
		end
	)

	t.test(
		"Règle « écran étroit » de bout en bout sur les 6 tailles PC : étroite seulement en 1024 px",
		function()
			for _, size in PC_SIZES do
				local hud = Layout.pcHud(size[1], size[2], C)
				local layout = HudModel.hudLayout(false, hud.narrow, false, C)
				local expected = size[1] == 1024
				t.eq(hud.narrow, expected, size[1] .. "x" .. size[2])
				t.eq(layout.vitals, if expected then HUD.VitalsNarrow else HUD.VitalsWide, "Vitals " .. size[1])
			end
		end
	)

	t.test("AN-05 : fil des KO : PC toujours selon la couche ; mobile seulement s'il est dégagé du bloc", function()
		t.eq(HudModel.killFeedVisible(true, false, false), true, "PC")
		t.eq(HudModel.killFeedVisible(true, true, true), true, "mobile dégagé")
		t.eq(HudModel.killFeedVisible(true, true, false), false, "mobile recouvert")
		t.eq(HudModel.killFeedVisible(false, false, true), false, "couche masquée (Training)")
		local short = Layout.mobileHud(800, 340, C, false).killFeedVisible
		t.eq(HudModel.killFeedVisible(true, true, short), false, "800×340")
		local phone = Layout.mobileHud(800, 360, C, false).killFeedVisible
		t.eq(HudModel.killFeedVisible(true, true, phone), true, "800×360")
	end)

	-- Vitals -----------------------------------------------------------------------------------------------------
	t.test(
		"§3.9 PV : fraction, texte « 72 / 100 » arrondi au-dessus, « — » si inconnu, rouge sous 30 %",
		function()
			t.ok(near(HudModel.healthFraction(72, 100), 0.72), "72 %")
			t.eq(HudModel.healthFraction(nil, 100), 1, "inconnu : barre pleine")
			t.eq(HudModel.healthFraction(150, 100), 1, "bornée")
			local cur, max = HudModel.healthText(71.2, 100)
			t.eq(cur, 72)
			t.eq(max, 100)
			local none = HudModel.healthText(nil, 100)
			t.eq(none, nil, "« — »")
			t.eq(HudModel.healthText(0.1, 100), 1, "un combattant vivant n'affiche jamais 0")
			t.eq(HudModel.healthColor(0.29, 1, C), "HealthLow")
			t.eq(HudModel.healthColor(0.3, 1, C), "Health")
		end
	)

	t.test("§3.9 HealthTrail : traînée qui rattrape après une perte, recalée sur un soin", function()
		t.eq(HudModel.healthTrail(0.8, 0.5), "drop")
		t.eq(HudModel.healthTrail(0.5, 0.8), "snap")
		t.eq(HudModel.healthTrail(0.5, 0.5), "snap")
	end)

	t.test("§3.9 garde : visible en garde ou si non pleine, clignote sous 25 ; maximum de Config.Combat", function()
		local max = Combat.Guard.Max
		local full = HudModel.guard("Neutral", nil, C, max)
		t.ok(not full.visible and near(full.fraction, 1), "pleine, hors garde : masquée")
		t.ok(HudModel.guard("Blocking", max, C, max).visible, "en garde : visible")
		t.ok(HudModel.guard("Neutral", max - 1, C, max).visible, "entamée : visible")
		t.ok(HudModel.guard("Neutral", 24, C, max).low, "24 : basse")
		t.ok(not HudModel.guard("Neutral", 25, C, max).low, "25 : normale")
		t.ok(near(HudModel.guard("Neutral", 75, C, 150).fraction, 0.5), "maximum lu en paramètre")
	end)

	t.test("§3.9 Éveil : « G » et lueur seulement à plein ; maximum de Config.Combat", function()
		local max = Combat.Awakening.Max
		t.ok(HudModel.awakening(max, C, max).full, "pleine")
		t.ok(not HudModel.awakening(max - 0.1, C, max).full, "presque pleine")
		t.ok(near(HudModel.awakening(nil, C, max).fraction, 0), "inconnue : vide")
		local doubled = HudModel.awakening(100, C, 200)
		t.ok(not doubled.full and near(doubled.fraction, 0.5), "maximum lu en paramètre")
	end)

	-- Barre de capacités PC ----------------------------------------------------------------------------------------
	t.test("§3.9 : 6 emplacements dans l'ordre Heavy, Ability1 à 4, Dash ; touches [R] [1] à [4] [E]/[Q]", function()
		t.eq(table.concat(HUD.Slots, ","), "Heavy,Ability1,Ability2,Ability3,Ability4,Dash")
		local keys = {}
		for _, slot in HUD.Slots do
			table.insert(keys, HudModel.slotKeyName(slot, "Q", Formats.KeyNames, C) or "?")
		end
		t.eq(table.concat(keys, ","), "R,1,2,3,4,Q")
		t.eq(HudModel.slotKeyName("Dash", "E", Formats.KeyNames, C), "E")
		t.eq(HudModel.slotKeyName("Dash", "X", Formats.KeyNames, C), C.Settings.Defaults.dashKey, "invalide")
		t.eq(HudModel.slotKeyName("Dash", nil, Formats.KeyNames, C), C.Settings.Defaults.dashKey, "absente")
		t.eq(Formats.KeyNames[Fighters.UltimateSlotName], "G", "ultime sur la jauge d'Éveil")
	end)

	t.test("§3.9 Slot.Icon : action pour Heavy et Dash, sinon UB_Icon_<Fighter>_<Slot>", function()
		t.eq(HudModel.slotIconId("VoidSorcerer", "Heavy", C), "UB_Icon_Action_Heavy")
		t.eq(HudModel.slotIconId("VoidSorcerer", "Dash", C), "UB_Icon_Action_Dash")
		t.eq(HudModel.slotIconId("VoidSorcerer", "Ability2", C), "UB_Icon_VoidSorcerer_Ability2")
		t.eq(HudModel.slotIconId(nil, "Ability2", C), nil, "combattant inconnu : placeholder")
	end)

	t.test("§3.9.1 « Vide » : kits réels complets ; capacité absente retirée, la barre se resserre", function()
		for fighterId in Fighters.Kits do
			local set = HudModel.abilitySet(fighterId, Fighters.Kits, Fighters.SlotNames)
			t.ok(set ~= nil, fighterId)
			t.eq(#HudModel.pcSlots(set, C, Fighters.SlotNames), 6, fighterId .. " : 6 emplacements")
		end
		t.eq(HudModel.abilitySet("Inconnu", Fighters.Kits, Fighters.SlotNames), nil)
		local partial = { Ability1 = true, Ability2 = true, Ability4 = true }
		t.eq(
			table.concat(HudModel.pcSlots(partial, C, Fighters.SlotNames), ","),
			"Heavy,Ability1,Ability2,Ability4,Dash"
		)
		t.eq(#HudModel.pcSlots(nil, C, Fighters.SlotNames), 6, "kit inconnu : tout affiché")
	end)

	-- RoundInfo, fil des KO, combo, annonces -----------------------------------------------------------------------
	t.test(
		"§3.9 RoundInfo : score local d'abord, chrono restant, durée d'un round pendant la préparation",
		function()
			local scores = { { userId = 7, wins = 1 }, { userId = 9, wins = 0 } }
			local running = HudModel.roundInfo(scores, 7, 172, 100, C)
			t.ok(running.mine == 1 and running.other == 0, "score")
			t.ok(running.minutes == 1 and running.seconds == 12 and running.running, "01:12")
			local prep = HudModel.roundInfo(scores, 9, nil, 100, C, Pvp.Modes[HUD.RoundMode].RoundDuration)
			t.ok(prep.mine == 0 and prep.other == 1, "vu par l'adversaire")
			t.ok(prep.minutes == 1 and prep.seconds == 30 and not prep.running, "préparation : 01:30 arrêté")
			local over = HudModel.roundInfo(nil, 7, 90, 100, C)
			t.ok(over.minutes == 0 and over.seconds == 0 and not over.running and over.mine == 0, "terminé")
		end
	)

	t.test("§3.9 RoundInfo : gabarit « 1 – 0 · 01:12 » et ligne « ROUND 2 » (EN, FR)", function()
		local time = string.format(Formats.Timer, 1, 12)
		t.eq(Core.interpolate(Formats.ScoreLine, { a = 1, b = 0, time = time }), "1 – 0 · 01:12")
		t.eq(Core.new(Table, "en").format("match.round", { n = 2 }), "ROUND 2")
		t.eq(Core.new(Table, "fr").format("match.round", { n = 2 }), "ROUND 2")
		t.eq(Core.interpolate(Formats.Fraction, { cur = 72, max = 100 }), "72 / 100")
	end)

	t.test("§3.9 fil des KO : ligne valide, KO sans auteur, entrée invalide ; 4 lignes au plus", function()
		local entry = HudModel.feedEntry({ killerUserId = 1, victimUserId = 2 })
		t.ok(entry and entry.killer == 1 and entry.victim == 2, "A ⚔ B")
		local env = HudModel.feedEntry({ victimUserId = 2 })
		t.ok(env and env.killer == nil, "hud.ko_env")
		t.eq(HudModel.feedEntry({ killerUserId = 1 }), nil, "victime absente")
		t.eq(HudModel.feedEntry("KO"), nil, "charge invalide")
		local lines = {}
		for i = 1, 6 do
			HudModel.pushFeed(lines, i, HUD.KillFeedLines)
		end
		t.eq(#lines, HUD.KillFeedLines)
		t.eq(lines[1], 3, "les plus anciennes sortent")
	end)

	t.test(
		"§3.9 combo : affiché à partir de 3 coups, remis à 0 après ComboResetAfter sans coup (PO-06)",
		function()
			local combo = HudModel.newCombo()
			HudModel.comboHit(combo, 0, C)
			HudModel.comboHit(combo, 0.5, C)
			t.ok(not HudModel.comboVisible(combo.count, C), "2 coups : masqué")
			t.eq(HudModel.comboHit(combo, 1, C), 3)
			t.ok(HudModel.comboVisible(combo.count, C), "3 coups : affiché")
			t.ok(not HudModel.comboExpired(combo, 1 + HUD.ComboResetAfter, C), "au délai exact : pas encore")
			t.ok(HudModel.comboExpired(combo, 1.01 + HUD.ComboResetAfter, C), "après le délai : expiré")
			t.eq(HudModel.comboHit(combo, 1.01 + HUD.ComboResetAfter, C), 1, "nouveau combo")
		end
	)

	t.test("§3.9 StatusFlash et combo : impacts reconnus, annonce seulement si le joueur est concerné", function()
		t.ok(HudModel.isHit("Hit", C) and HudModel.isHit("HitHeavy", C) and HudModel.isHit("KO", C), "coups")
		t.ok(not HudModel.isHit("Blocked", C) and not HudModel.isHit(nil, C), "bloqué : pas un coup")
		t.eq(HudModel.flashFor("GuardBreak", true, C), "hud.guard_broken")
		t.eq(HudModel.flashFor("Parry", true, C), "hud.parry")
		t.eq(HudModel.flashFor("GuardBreak", false, C), nil, "autre joueur")
		t.eq(HudModel.flashFor("Hit", true, C), nil, "coup simple : pas d'annonce")
	end)

	t.test("Textes du HUD présents et non vides en EN et en FR", function()
		local keys = {
			"hud.ultimate_ready",
			"hud.guard_broken",
			"hud.parry",
			"hud.combo",
			"hud.ko_env",
			"hud.perf",
			"hud.slot.heavy",
			"hud.slot.dash",
			"hud.slot.ultimate",
			"match.round",
			"common.placeholder_value",
		}
		for _, key in keys do
			t.ok(type(Table.EN[key]) == "string" and Table.EN[key] ~= "", "EN " .. key)
			t.ok(type(Table.FR[key]) == "string" and Table.FR[key] ~= "", "FR " .. key)
		end
	end)
end
