--!strict
local FighterState = require("../src/shared/FighterState")

return function(t)
	t.test("aucune action en Stun, Ragdoll, Relevé, Cinématique, Apparition, Mort (RG-DSH-01)", function()
		for _, state in { "Stunned", "Ragdoll", "GettingUp", "Cinematic", "Spawning", "Dead" } do
			for _, action in { "Move", "Attack", "Ability", "Block", "Dash", "Ultimate", "Emote" } do
				t.eq(FighterState.can(state :: any, action :: any), false, state .. "/" .. action)
			end
		end
	end)

	t.test("pas d'attaque ni de dash en garde (RG-CBT-05)", function()
		t.eq(FighterState.can("Blocking", "Attack"), false)
		t.eq(FighterState.can("Blocking", "Dash"), false)
		t.eq(FighterState.can("Blocking", "Move"), true)
	end)

	t.test("intouchable en Relevé, Cinématique, Apparition, Mort", function()
		for _, state in { "GettingUp", "Cinematic", "Spawning", "Dead" } do
			t.eq(FighterState.can(state :: any, "Hittable"), false, state)
		end
	end)

	t.test("chaque état a une ligne complète et des transitions vers des états connus", function()
		for state, row in FighterState.Permissions do
			for _, action in { "Move", "Attack", "Ability", "Block", "Dash", "Ultimate", "Emote", "Hittable" } do
				t.ok(row[action] ~= nil, state .. " sans " .. action)
			end
			for _, target in FighterState.Transitions[state] do
				t.ok(FighterState.Permissions[target] ~= nil, state .. " -> " .. target)
			end
		end
	end)

	t.test("transitions du diagramme 10.0.3", function()
		t.eq(FighterState.canTransition("Blocking", "Stunned"), true, "garde brisée")
		t.eq(FighterState.canTransition("Stunned", "Ragdoll"), true)
		t.eq(FighterState.canTransition("Ragdoll", "Neutral"), false, "relevé obligatoire")
		t.eq(FighterState.canTransition("Dead", "Neutral"), false)
	end)
end
