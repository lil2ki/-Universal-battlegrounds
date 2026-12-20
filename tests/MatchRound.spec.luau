--!strict
-- T-011 critère 2 : résolution des rounds et fin de match (TA-PVP-006-1, TA-PVP-006-2, CA-PVP-006-1).
local Pvp = require("../src/shared/Config/Pvp")
local Round = require("../src/shared/Match/Round")

local duel = Pvp.Modes.Duel

return function(t)
	t.test("TA-PVP-006-1 : (50, 50, temps) égalité ; (0, 30, KO A, temps) B ; (0, 0, double KO) égalité", function()
		t.eq(Round.resolve(50, 50, false, false, true, duel), "Draw")
		t.eq(Round.resolve(0, 30, true, false, true, duel), "B")
		local side, reason = Round.resolve(0, 0, true, true, false, duel)
		t.eq(side, "Draw")
		t.eq(reason, "DoubleKO")
	end)

	t.test("CA-PVP-006-1 : au temps, le plus haut pourcentage de PV gagne", function()
		local side, reason = Round.resolve(72, 40, false, false, true, duel)
		t.eq(side, "A")
		t.eq(reason, "Timeout")
		t.eq(Round.resolve(10, 11, false, false, true, duel), "B")
	end)

	t.test("écart sous HpTieEpsilon : égalité ; au-delà : vainqueur", function()
		t.eq(Round.resolve(50, 50 + duel.HpTieEpsilon * 0.5, false, false, true, duel), "Draw")
		t.eq(Round.resolve(50, 50 + duel.HpTieEpsilon * 2, false, false, true, duel), "B")
	end)

	t.test("pas de résultat sans KO ni fin du chrono", function()
		t.eq(Round.resolve(10, 90, false, false, false, duel), nil)
	end)

	t.test("KO dans le même pas que la fin du chrono : le KO l'emporte", function()
		local side, reason = Round.resolve(0, 1, true, false, true, duel)
		t.eq(side, "B")
		t.eq(reason, "KO")
	end)

	t.test("BO3 : 2 rounds gagnés terminent le match", function()
		t.eq(Round.matchOutcome({ 1, 0 }, 1, duel), nil)
		t.eq(Round.matchOutcome({ 1, 1 }, 2, duel), nil)
		t.eq(Round.matchOutcome({ 0, duel.RoundsToWin }, 2, duel), 2)
	end)

	t.test("TA-PVP-006-2 : A, égalité, B, égalité, égalité -> match nul après le round 5", function()
		local wins = { 0, 0 }
		local sequence = { "A", "Draw", "B", "Draw", "Draw" }
		local outcome = nil
		for round, side in sequence do
			if side == "A" then
				wins[1] += 1
			elseif side == "B" then
				wins[2] += 1
			end
			outcome = Round.matchOutcome(wins, round, duel)
			if round < #sequence then
				t.eq(outcome, nil, "round " .. round)
			end
		end
		t.eq(#sequence, duel.MaxRounds)
		t.eq(outcome, "Draw")
	end)
end
