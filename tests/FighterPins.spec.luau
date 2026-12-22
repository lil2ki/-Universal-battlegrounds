--!strict
-- T-010 S-04 / S-03 : compteur d'épinglage par personnage et par motif (Fighters/PinCounter), cœur du module
-- serveur Services/Fighters/Pin (seul point d'ancrage, partagé avec le gel du match T-011).
local Fighters = require("../src/shared/Config/Fighters")
local PinCounter = require("../src/shared/Fighters/PinCounter")

local REASONS = Fighters.Tech.PinReasons

-- Compteur avec un journal des effets réels (ancrage, désancrage) : seules les transitions doivent y figurer.
local function newCounter(): (any, { any })
	local calls = {}
	local counter = PinCounter.new({
		apply = function(key, pinned)
			table.insert(calls, { key = key, pinned = pinned })
		end,
		reasons = REASONS,
	})
	return counter, calls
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
end
