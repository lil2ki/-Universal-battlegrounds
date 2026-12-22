--!strict
-- T-012 (E-10, FON-NAV-010, RG-NAV-11, RG-NAV-12, PO-08, PO-09) : logique pure du bloc tactile
-- (src/client/Controllers/UI/TouchModel.luau), traduction des appuis (src/client/Input/TouchBehavior.luau) et
-- livraison sur le bus d'actions (src/client/Input/Actions.luau) auquel sont abonnés Combat, Dash et Fighters.
local C = require("../src/shared/Config/UI")
local Fighters = require("../src/shared/Config/Fighters")
local Assets = require("../src/shared/Assets")
local Table = require("../src/shared/Strings/Table")
local TouchModel = require("../src/client/Controllers/UI/TouchModel")
local TouchBehavior = require("../src/client/Input/TouchBehavior")
local Actions = require("../src/client/Input/Actions")

local T = C.Touch

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or 1e-6)
end

local function specOf(id: string): any
	for _, spec in T.Buttons do
		if spec.Id == id then
			return spec
		end
	end
	error("bouton inconnu : " .. id)
end

local function phases(events: { any }): string
	local parts = {}
	for _, event in events do
		table.insert(parts, event.action .. ":" .. event.phase)
	end
	return table.concat(parts, ",")
end

return function(t)
	t.test("E-10 : 12 boutons, identifiants uniques, actions connues du bus Input/Actions", function()
		t.eq(#T.Buttons, 12, "12 boutons")
		local seen = {}
		for _, spec in T.Buttons do
			t.ok(not seen[spec.Id], "identifiant en double : " .. spec.Id)
			seen[spec.Id] = true
			t.ok(Actions.isKnown(spec.Action), "action inconnue : " .. spec.Action)
		end
		for action, longName in T.LongPressActions do
			t.ok(Actions.isKnown(action) and Actions.isKnown(longName), "appui long " .. action)
		end
		for _, id in { "Attack", "Ability1", "Ability2", "Ability3", "Ability4", "Ultimate" } do
			t.ok(seen[id], "bouton " .. id)
		end
		for _, id in { "Heavy", "Guard", "Dash", "Jump", "Target", "Run" } do
			t.ok(seen[id], "bouton " .. id)
		end
	end)

	t.test("E-10 : emplacements à temps de recharge : Lourd, 4 capacités et Dash (pas Attaque ni Ultime)", function()
		local withCd = {}
		for _, spec in T.Buttons do
			if spec.Cd then
				withCd[spec.Id] = true
			end
		end
		for _, id in { "Heavy", "Ability1", "Ability2", "Ability3", "Ability4", "Dash" } do
			t.ok(withCd[id], id .. " porte son temps de recharge")
		end
		t.ok(not withCd.Attack and not withCd.Ultimate, "Attaque et Ultime sans balayage")
	end)

	t.test("§3.10 : cadre du bloc 0,858 × 0,66 (RelativeYY), ancré (1, 1) en (0,985 ; 0,97)", function()
		local s = TouchModel.clusterScale(C)
		t.ok(near(s.sizeX, 0.858, 1e-9), "largeur " .. s.sizeX)
		t.ok(near(s.sizeY, 0.66, 1e-9), "hauteur " .. s.sizeY)
		t.ok(near(s.posX, 0.985) and near(s.posY, 0.97), "position")
	end)

	t.test("§3.10 : exemple de la spec : Ability2 => Position (0,615 ; 0,50), Size (0,185 ; 0,24)", function()
		local s = TouchModel.buttonScale(specOf("Ability2"), C)
		t.ok(near(s.posX, 0.615, 1e-3), "x " .. s.posX)
		t.ok(near(s.posY, 0.50), "y " .. s.posY)
		t.ok(near(s.sizeX, 0.185, 1e-3), "largeur " .. s.sizeX)
		t.ok(near(s.sizeY, 0.24), "hauteur " .. s.sizeY)
	end)

	t.test("§3.10 « Vide » : l'Ultime n'apparaît qu'à Éveil plein", function()
		local ult = specOf("Ultimate")
		t.eq(TouchModel.buttonVisible(ult, false, nil, true, C, Fighters.SlotNames), false, "jauge non pleine")
		t.eq(TouchModel.buttonVisible(ult, true, nil, true, C, Fighters.SlotNames), true, "jauge pleine")
		t.eq(TouchModel.buttonVisible(specOf("Attack"), false, nil, true, C, Fighters.SlotNames), true, "Attaque")
	end)

	t.test(
		"§3.10 « Vide » : capacité absente du kit masquée, les autres restent ; kit inconnu : tout affiché",
		function()
			local kit = { Ability1 = true, Ability2 = true, Ability4 = true }
			local names = Fighters.SlotNames
			t.eq(TouchModel.buttonVisible(specOf("Ability3"), false, kit, true, C, names), false, "Ability3 absente")
			t.eq(TouchModel.buttonVisible(specOf("Ability1"), false, kit, true, C, names), true, "Ability1 présente")
			t.eq(TouchModel.buttonVisible(specOf("Heavy"), false, kit, true, C, names), true, "Lourd non concerné")
			t.eq(TouchModel.buttonVisible(specOf("Ability3"), false, nil, true, C, names), true, "kit inconnu")
		end
	)

	t.test("PO-08 : bouton de saut Roblox trouvé => masqué, notre Saut affiché ; introuvable => repli", function()
		local found = TouchModel.jumpPlan(true, C)
		t.ok(found.hideRoblox and found.showOurs and not found.fallback, "trouvé")
		local lost = TouchModel.jumpPlan(false, C)
		t.ok(not lost.hideRoblox and lost.fallback, "introuvable : bouton Roblox laissé tel quel")
		t.eq(lost.showOurs, T.JumpFallbackKeepOurs == true, "notre Saut selon Touch.JumpFallbackKeepOurs")
		local strict = table.clone(C)
		strict.Touch = table.clone(T)
		strict.Touch.JumpFallbackKeepOurs = false
		t.eq(TouchModel.jumpPlan(false, strict).showOurs, false, "repli sans notre Saut si la config le dit")
		local jump = specOf("Jump")
		t.eq(TouchModel.buttonVisible(jump, false, nil, false, C, Fighters.SlotNames), false, "Saut masqué")
		t.eq(TouchModel.buttonVisible(jump, false, nil, true, C, Fighters.SlotNames), true, "Saut affiché")
	end)

	t.test("PO-08 : chemin du bouton Roblox et délai d'attente lus en configuration", function()
		t.eq(T.TouchGuiName, "TouchGui")
		t.eq(table.concat(T.JumpPath, "."), "TouchControlFrame.JumpButton")
		t.ok(type(T.JumpButtonWait) == "number" and T.JumpButtonWait > 0, "JumpButtonWait")
	end)

	t.test("§3.10 : opacité réglable : 80 % => transparence 0,2 ; défaut ; bornes 30 à 100 %", function()
		t.ok(near(TouchModel.transparency(80, C), 0.2), "80 %")
		local default = C.Settings.Defaults.touchOpacity
		t.ok(near(TouchModel.transparency(nil, C), 1 - default / 100), "défaut")
		t.ok(near(TouchModel.transparency("x", C), 1 - default / 100), "valeur invalide => défaut")
		t.ok(near(TouchModel.transparency(10, C), 1 - C.Settings.TouchOpacityMin / 100), "bornée au minimum")
		t.ok(near(TouchModel.transparency(150, C), 0), "bornée à 100 %")
	end)

	t.test("§3.10 « Erreur » : un refus serveur désigne le bon bouton (LockOnNext => Cible)", function()
		local map = TouchModel.buttonsByAction(C)
		t.eq(map.M1, "Attack")
		t.eq(map.Block, "Guard")
		t.eq(map.LockOn, "Target")
		t.eq(map.LockOnNext, "Target")
		t.eq(map.Sprint, "Run")
		t.eq(map.Ability3, "Ability3")
		t.eq(map.Ultimate, "Ultimate")
	end)

	t.test("Icônes : action ou UB_Icon_<Fighter>_<Slot>, toutes présentes dans le manifeste d'assets", function()
		t.eq(TouchModel.iconId(specOf("Attack"), nil, C), "UB_Icon_Action_Attack")
		t.eq(TouchModel.iconId(specOf("Ability1"), nil, C), nil, "sans combattant : placeholder")
		t.eq(TouchModel.iconId(specOf("Ultimate"), "RubberBrawler", C), "UB_Icon_RubberBrawler_Ultimate")
		for fighterId in Fighters.Kits do
			for _, spec in T.Buttons do
				local id = TouchModel.iconId(spec, fighterId, C)
				t.ok(id ~= nil and Assets.has(id), "icône absente du manifeste : " .. tostring(id))
			end
		end
		for _, name in { "TouchBase", "HalfMask", "GlowUltimate", "DashOffensive", "DashDefensive", "DashLateral" } do
			t.ok(Assets.has(C.Icons[name]), "asset " .. name)
		end
	end)

	t.test(
		"§3.10 « Chargement » / RG-NAV-12 : bloc actif seulement avec la couche visible et le personnage",
		function()
			t.eq(TouchModel.enabled(true, true), true)
			t.eq(TouchModel.enabled(true, false), false, "personnage absent")
			t.eq(TouchModel.enabled(false, true), false, "couche masquée (menu, cinématique, profil non tactile)")
		end
	)

	t.test("Textes : clés des 12 boutons présentes et non vides en EN et en FR", function()
		for _, spec in T.Buttons do
			t.ok(type(Table.EN[spec.Key]) == "string" and Table.EN[spec.Key] ~= "", "EN " .. spec.Key)
			t.ok(type(Table.FR[spec.Key]) == "string" and Table.FR[spec.Key] ~= "", "FR " .. spec.Key)
		end
	end)

	-- Input/TouchBehavior ----------------------------------------------------------------------------------------
	t.test("RG-NAV-11 : Garde en maintien : Begin à l'appui, End au relâchement", function()
		local b = TouchBehavior.new(T, C.TooltipHold)
		t.eq(phases(b:press("Block", 0)), "Block:Begin")
		t.eq(phases(b:release("Block", 2)), "Block:End")
	end)

	t.test("RG-NAV-11 : Course en bascule : Begin au 1er appui, End au 2e, rien au relâchement", function()
		local b = TouchBehavior.new(T, C.TooltipHold)
		t.eq(phases(b:press("Sprint", 0)), "Sprint:Begin")
		t.ok(b:isToggled("Sprint"), "active")
		t.eq(phases(b:release("Sprint", 0.1)), "", "relâchement sans effet")
		t.eq(phases(b:press("Sprint", 1)), "Sprint:End")
		t.ok(not b:isToggled("Sprint"), "inactive")
		t.eq(phases(b:release("Sprint", 1.1)), "")
	end)

	t.test("§3.10 Cible : appui court => LockOn ; appui long (≥ 0,4 s) => LockOnNext", function()
		local b = TouchBehavior.new(T, C.TooltipHold)
		t.eq(phases(b:press("LockOn", 0)), "", "rien à l'appui")
		t.eq(phases(b:release("LockOn", C.TooltipHold * 0.9)), "LockOn:Begin,LockOn:End", "court")
		b:press("LockOn", 0)
		t.eq(phases(b:release("LockOn", C.TooltipHold)), "LockOnNext:Begin,LockOnNext:End", "long (au seuil)")
	end)

	t.test(
		"PO-09 : Attaque maintenue : End puis Begin à chaque cadence, rien avant ; Lourd jamais répété",
		function()
			local b = TouchBehavior.new(T, C.TooltipHold)
			t.eq(TouchBehavior.RepeatAction, "M1")
			t.eq(phases(b:press("M1", 0)), "M1:Begin")
			local step = T.AttackRepeatInterval
			t.eq(phases(b:repeatDue("M1", step * 0.5)), "", "avant la cadence")
			t.eq(phases(b:repeatDue("M1", step)), "M1:End,M1:Begin", "à la cadence")
			t.eq(phases(b:repeatDue("M1", step * 1.5)), "", "cadence suivante pas encore due")
			t.eq(phases(b:release("M1", step * 1.6)), "M1:End")
			t.eq(phases(b:repeatDue("M1", step * 3)), "", "doigt levé : plus rien")
			b:press("Heavy", 10)
			t.eq(phases(b:repeatDue("Heavy", 10 + step * 2)), "", "Lourd non répété")
		end
	)

	t.test("PO-09 : répétition coupée si Touch.AttackHoldRepeats = false", function()
		local config = table.clone(T)
		config.AttackHoldRepeats = false
		local b = TouchBehavior.new(config, C.TooltipHold)
		b:press("M1", 0)
		t.eq(phases(b:repeatDue("M1", T.AttackRepeatInterval * 2)), "")
	end)

	t.test(
		"RG-NAV-03 / RG-NAV-12 : clear relâche les maintiens et les bascules, pas l'appui long en attente",
		function()
			local b = TouchBehavior.new(T, C.TooltipHold)
			b:press("Block", 0)
			b:press("Sprint", 0)
			b:press("LockOn", 0)
			local events = b:clear()
			local got = {}
			for _, event in events do
				got[event.action .. ":" .. event.phase] = true
			end
			t.ok(got["Block:End"] and got["Sprint:End"], "Garde et Course relâchées")
			t.ok(not got["LockOn:End"], "Cible : rien à relâcher")
			t.eq(#events, 2)
			t.ok(not b:isToggled("Sprint"), "bascule remise à zéro")
			t.eq(phases(b:release("Block", 1)), "", "plus rien à relâcher")
		end
	)

	t.test("Multi-touch : un second appui sur un bouton déjà enfoncé est ignoré", function()
		local b = TouchBehavior.new(T, C.TooltipHold)
		t.eq(phases(b:press("Ability1", 0)), "Ability1:Begin")
		t.eq(phases(b:press("Ability1", 0.1)), "")
		t.eq(phases(b:release("Ability1", 0.2)), "Ability1:End")
	end)

	-- Bus Input/Actions (abonnés : Combat, Dash, Fighters) ---------------------------------------------------------
	t.test(
		"Bus : Garde maintenue livrée aux abonnés, relâchée d'office à l'ouverture d'un menu (RG-NAV-03)",
		function()
			Actions._reset()
			Actions.setLogger(function() end)
			local received = {}
			Actions.bind("Block", function(phase, source)
				table.insert(received, phase .. "/" .. source)
			end)
			local b = TouchBehavior.new(T, C.TooltipHold)
			for _, event in b:press("Block", 0) do
				t.ok(Actions.fire(event.action, event.phase, "Touch"), "livré")
			end
			t.ok(Actions.isHeld("Block"), "maintenue")
			Actions.setBlocked("Menu", true, "Touch")
			t.eq(table.concat(received, ","), "Begin/Touch,End/Touch", "End envoyé à l'ouverture du menu")
			for _, event in b:clear() do
				Actions.fire(event.action, event.phase, "Touch")
			end
			t.eq(#received, 2, "pas de second End")
			for _, event in b:press("Block", 1) do
				t.eq(Actions.fire(event.action, event.phase, "Touch"), false, "Begin ignoré, menu ouvert")
			end
			Actions._reset()
		end
	)

	t.test("Bus : cible suivante livrée sous le nom LockOnNext, refus renvoyé à l'UI (vibration)", function()
		Actions._reset()
		local got = {}
		Actions.bind("LockOnNext", function(phase)
			table.insert(got, phase)
		end)
		local rejected = nil
		Actions.onRejected(function(name)
			rejected = name
		end)
		local b = TouchBehavior.new(T, C.TooltipHold)
		b:press("LockOn", 0)
		for _, event in b:release("LockOn", C.TooltipHold * 2) do
			Actions.fire(event.action, event.phase, "Touch")
		end
		t.eq(table.concat(got, ","), "Begin,End")
		Actions.reject("LockOnNext")
		t.eq(TouchModel.buttonsByAction(C)[rejected], "Target", "le bouton Cible vibre")
		Actions._reset()
	end)
end
