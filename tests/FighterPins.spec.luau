--!strict
-- T-010 S-04 / S-03 : compteur d'épinglage par personnage et par motif (Fighters/PinCounter), cœur du module
-- serveur Services/Fighters/Pin (seul point d'ancrage, partagé avec le gel du match T-011).
-- N-04 (lot 2 bis, 22/12/2026) : normalisation de la clé, retour de refresh, contrôle statique de Pin.
local fs = require("@lune/fs")
local Fighters = require("../src/shared/Config/Fighters")
local PinCounter = require("../src/shared/Fighters/PinCounter")

local REASONS = Fighters.Tech.PinReasons
local PIN_SOURCE = "src/server/Services/Fighters/Pin.luau"

-- Compteur avec un journal des effets réels (ancrage, désancrage) : seules les transitions doivent y figurer.
-- `opts.noRoot[key]` : racine absente (apply sans effet, renvoie false) ; `opts.normalize` : clé canonique.
local function newCounter(opts: any?): (any, { any })
	local calls = {}
	local noRoot = (opts and opts.noRoot) or {}
	local counter = PinCounter.new({
		apply = function(key, pinned)
			if noRoot[key] then
				return false
			end
			table.insert(calls, { key = key, pinned = pinned })
			return true
		end,
		reasons = REASONS,
		normalize = opts and opts.normalize,
	})
	return counter, calls
end

-- Pin.luau sans commentaires (contrôle statique : le module demande Roblox, il ne s'exécute pas sous Lune).
local function pinCode(): string
	local out = {}
	for line in string.gmatch(fs.readFile(PIN_SOURCE) .. "\n", "([^\n]*)\n") do
		local cut = string.find(line, "--", 1, true)
		table.insert(out, if cut then string.sub(line, 1, cut - 1) else line)
	end
	return table.concat(out, "\n")
end

-- Corps de la fonction locale `name` (de sa déclaration à la ligne « end » en début de ligne).
local function body(code: string, name: string): string
	local start = string.find(code, "local function " .. name .. "(", 1, true)
	assert(start ~= nil, "fonction introuvable : " .. name)
	local stop = string.find(code, "\nend\n", start, true)
	return string.sub(code, start, stop or #code)
end

return function(t: any)
	t.test("motifs connus : FighterPin (capacités T-010) et MatchFreeze (gel du match T-011)", function()
		t.eq(REASONS.FighterPin, "FighterPin")
		t.eq(REASONS.MatchFreeze, "MatchFreeze")
	end)

	t.test("ancrage au 1er épinglage, désancrage seulement quand le compteur revient à 0", function()
		local counter, calls = newCounter()
		t.eq(counter:acquire("P", REASONS.FighterPin), 1)
		t.eq(counter:acquire("P", REASONS.FighterPin), 2)
		t.eq(#calls, 1, "un seul ancrage")
		t.ok(calls[1].key == "P" and calls[1].pinned == true)
		t.eq(counter:release("P", REASONS.FighterPin), 1)
		t.eq(#calls, 1, "toujours ancré : une demande reste")
		t.ok(counter:isPinned("P"))
		t.eq(counter:release("P", REASONS.FighterPin), 0)
		t.eq(#calls, 2, "désancrage final")
		t.ok(calls[2].pinned == false)
		t.ok(not counter:isPinned("P"))
	end)

	t.test("un motif ne libère jamais celui d'un autre (gel du match pendant une capacité, et l'inverse)", function()
		local counter, calls = newCounter()
		counter:acquire("P", REASONS.MatchFreeze)
		counter:acquire("P", REASONS.FighterPin)
		-- Fin de la capacité : le gel du match tient toujours.
		t.eq(counter:release("P", REASONS.FighterPin), 1)
		t.ok(counter:isPinned("P"), "gel maintenu")
		-- Libération en trop d'un motif sans demande : ignorée.
		t.eq(counter:release("P", REASONS.FighterPin), 1)
		t.ok(counter:isPinned("P"), "libération sans demande ignorée")
		t.eq(counter:count("P", REASONS.MatchFreeze), 1)
		t.eq(counter:count("P", REASONS.FighterPin), 0)
		-- Inverse : le match dégèle pendant qu'une capacité tient le personnage.
		counter:acquire("P", REASONS.FighterPin)
		t.eq(counter:release("P", REASONS.MatchFreeze), 1)
		t.ok(counter:isPinned("P"), "capacité maintenue")
		t.eq(counter:release("P", REASONS.FighterPin), 0)
		t.eq(#calls, 2, "un ancrage, un désancrage")
	end)

	t.test("libération sans demande en cours : sans effet ; personnages indépendants", function()
		local counter, calls = newCounter()
		t.eq(counter:release("P", REASONS.FighterPin), 0)
		t.eq(#calls, 0)
		counter:acquire("P", REASONS.FighterPin)
		counter:acquire("Q", REASONS.FighterPin)
		counter:release("Q", REASONS.FighterPin)
		t.ok(counter:isPinned("P") and not counter:isPinned("Q"))
		t.eq(counter:count("P"), 1)
		t.eq(counter:count("Q"), 0)
	end)

	t.test("motif inconnu : erreur, rien n'est compté", function()
		local counter, calls = newCounter()
		local ok = pcall(function()
			counter:acquire("P", "Inconnu")
		end)
		t.ok(not ok, "acquire refusé")
		ok = pcall(function()
			counter:release("P", "Inconnu")
		end)
		t.ok(not ok, "release refusé")
		t.ok(not counter:isPinned("P"))
		t.eq(#calls, 0)
	end)

	t.test("refresh réapplique l'ancrage au nouveau personnage ; clear oublie tout et désancre", function()
		local counter, calls = newCounter()
		t.eq(counter:refresh("P"), false, "rien à réappliquer")
		counter:acquire("P", REASONS.MatchFreeze)
		t.eq(counter:refresh("P"), true)
		t.eq(#calls, 2)
		t.ok(calls[2].pinned == true, "réancré (CharacterAdded)")
		counter:acquire("P", REASONS.FighterPin)
		t.eq(counter:clear("P"), true)
		t.ok(not counter:isPinned("P"))
		t.ok(calls[#calls].pinned == false, "désancré au départ")
		t.eq(counter:release("P", REASONS.FighterPin), 0, "libération après clear ignorée")
		t.eq(counter:clear("P"), false)
	end)

	t.test(
		"N-04 : deux clés de la même personne (normalisation) : un seul compteur, 1re libération sans effet",
		function()
			-- Normalisation factice : « P_model » (Model du personnage) est la même personne que « P » (Player).
			local counter, calls = newCounter({
				normalize = function(key)
					return if key == "P_model" then "P" else key
				end,
			})
			t.eq(counter:acquire("P", REASONS.MatchFreeze), 1, "gel du match, clé Player")
			t.eq(counter:acquire("P_model", REASONS.FighterPin), 2, "capacité, clé Model : même compteur")
			t.eq(#calls, 1, "un seul ancrage")
			t.ok(calls[1].key == "P", "effet réel sur la clé canonique")
			t.eq(counter:count("P_model"), 2)
			t.eq(counter:count("P", REASONS.FighterPin), 1)
			t.eq(counter:release("P_model", REASONS.FighterPin), 1, "première libération")
			t.ok(counter:isPinned("P") and counter:isPinned("P_model"), "toujours ancré : le gel tient")
			t.eq(#calls, 1, "aucun désancrage à la première libération")
			t.eq(counter:release("P_model", REASONS.MatchFreeze), 0, "dégel demandé sous l'autre clé")
			t.eq(#calls, 2, "désancrage final")
			t.ok(calls[2].key == "P" and calls[2].pinned == false)
			-- refresh et clear passent aussi par la normalisation.
			counter:acquire("P", REASONS.MatchFreeze)
			t.eq(counter:refresh("P_model"), true, "refresh sous la clé Model")
			t.eq(counter:clear("P_model"), true, "clear sous la clé Model")
			t.ok(not counter:isPinned("P"))
			-- Sans normalisation (témoin) : deux clés, deux compteurs.
			local plain = newCounter()
			plain:acquire("P", REASONS.MatchFreeze)
			plain:acquire("P_model", REASONS.FighterPin)
			t.eq(plain:count("P"), 1)
			t.eq(plain:count("P_model"), 1)
		end
	)

	t.test("N-04 : refresh renvoie false sans racine, true seulement si l'ancrage est réappliqué", function()
		local noRoot = {}
		local counter, calls = newCounter({ noRoot = noRoot })
		t.eq(counter:refresh("P"), false, "aucune demande")
		counter:acquire("P", REASONS.MatchFreeze)
		noRoot.P = true -- personnage retiré (mort, réapparition en attente) : plus de HumanoidRootPart
		t.eq(counter:refresh("P"), false, "demandes en cours mais aucune racine : rien de réappliqué")
		t.eq(#calls, 1, "aucun effet réel")
		t.ok(counter:isPinned("P"), "la demande reste comptée")
		noRoot.P = nil -- nouveau personnage placé
		t.eq(counter:refresh("P"), true, "réappliqué")
		t.eq(#calls, 2)
		t.ok(calls[2].pinned == true)
	end)

	t.test(
		"N-04 : Pin normalise par GetPlayerFromCharacter ; apply renvoie false sans racine (contrôle statique)",
		function()
			local code = pinCode()
			t.ok(
				string.find(code, "PinCounter%.new%(%s*{[^}]*normalize%s*=%s*normalize[^}]*}%s*%)") ~= nil,
				"la normalisation est passée au compteur"
			)
			local normalize = body(code, "normalize")
			t.ok(string.find(normalize, 'key:IsA("Model")', 1, true) ~= nil, "seul un Model est converti")
			t.ok(
				string.find(normalize, "Players:GetPlayerFromCharacter(key)", 1, true) ~= nil,
				"Model d'un joueur -> Player"
			)
			t.ok(string.find(normalize, "return key", 1, true) ~= nil, "mannequin : clé inchangée")
			local apply = body(code, "apply")
			t.ok(
				string.find(apply, "^local function apply%(key: any, pinned: boolean%): boolean") ~= nil,
				"apply renvoie un booléen"
			)
			t.ok(
				string.find(apply, "if root == nil then%s*return false%s*end") ~= nil,
				"apply renvoie false sans HumanoidRootPart"
			)
			local _, trues = string.gsub(apply, "return true", "")
			t.eq(trues, 2, "apply renvoie true après l'ancrage et après le désancrage")
			t.ok(
				string.find(code, "function Pin%.refresh%(key: any%): boolean%s*return counter:refresh%(key%)") ~= nil,
				"Pin.refresh renvoie le résultat du compteur"
			)
		end
	)
end
