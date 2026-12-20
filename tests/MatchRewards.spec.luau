--!strict
-- T-011 : gains calculés et journalisés (P-04), forfait (RG-PVP-11), anti-farm (RG-PVP-02).
local Pvp = require("../src/shared/Config/Pvp")
local Rewards = require("../src/shared/Match/Rewards")

local R = Pvp.Modes.Duel.Rewards
local AF = Pvp.AntiFarm
local RULES = { Rewards = R, Forfeit = Pvp.Forfeit, AntiFarm = AF }

local function input(kind: string, overrides: { [string]: any }?): any
	local base = {
		kind = kind,
		winnerUserId = if kind == "Draw" then nil else 1,
		mvpUserId = if kind == "Draw" then nil else 1,
		duration = AF.MinMatchDuration * 2,
		priorMatches = 0,
		players = {
			{ userId = 1, ko = 2, damageDealt = 120, present = true },
			{ userId = 2, ko = 1, damageDealt = 80, present = true },
		},
	}
	for k, v in overrides or {} do
		base[k] = v
	end
	return base
end

return function(t)
	t.test("victoire et défaite : base + KO + bonus MVP", function()
		local out = Rewards.compute(input("Win"), RULES)
		t.eq(out[1].xp, R.WinXP + R.PerKOXP * 2 + R.MvpXP)
		t.eq(out[1].shards, R.WinShards + R.MvpShards)
		t.eq(out[1].reason, "none")
		t.eq(out[2].xp, R.LossXP + R.PerKOXP)
		t.eq(out[2].shards, R.LossShards)
	end)

	t.test("match nul : gains de nul, sans MVP", function()
		local out = Rewards.compute(input("Draw"), RULES)
		t.eq(out[1].shards, R.DrawShards)
		t.eq(out[2].xp, R.DrawXP + R.PerKOXP)
	end)

	t.test("RG-PVP-11 : forfait -> gains du vainqueur × WinnerRewardMultiplier, rien pour le partant", function()
		local out = Rewards.compute(input("Forfeit"), RULES)
		local mult = Pvp.Forfeit.WinnerRewardMultiplier
		t.eq(out[1].xp, math.floor((R.WinXP + R.PerKOXP * 2 + R.MvpXP) * mult))
		t.eq(out[1].reason, "forfeit")
		t.eq(out[2].xp, 0)
		t.eq(out[2].reason, "abandon")
	end)

	t.test("RG-PVP-02 : match court ET perdant sans dégâts -> aucun gain", function()
		local players = {
			{ userId = 1, ko = 2, damageDealt = 120, present = true },
			{ userId = 2, ko = 0, damageDealt = AF.LoserMinDamage - 1, present = true },
		}
		local out = Rewards.compute(input("Win", { duration = AF.MinMatchDuration - 1, players = players }), RULES)
		t.eq(out[1].xp, 0)
		t.eq(out[1].reason, "antifarm")
		local long = Rewards.compute(input("Win", { players = players }), RULES)
		t.ok(long[1].xp > 0, "match assez long")
	end)

	t.test(
		"RG-PVP-02 : après SameOpponentMatchLimit matchs contre le même adversaire, gains × multiplicateur",
		function()
			local out = Rewards.compute(input("Win", { priorMatches = AF.SameOpponentMatchLimit }), RULES)
			t.eq(out[1].xp, math.floor((R.WinXP + R.PerKOXP * 2 + R.MvpXP) * AF.SameOpponentMultiplier))
			t.eq(out[1].reason, "halved")
		end
	)

	t.test("historique des adversaires : fenêtre glissante, ordre des joueurs indifférent", function()
		local h = Rewards.newHistory()
		h:record(1, 2, 0)
		h:record(2, 1, 10)
		h:record(1, 3, 10)
		t.eq(h:count(1, 2, 20, AF.SameOpponentWindow), 2)
		t.eq(h:count(2, 1, AF.SameOpponentWindow + 5, AF.SameOpponentWindow), 1, "le plus ancien est sorti")
		t.eq(h:count(1, 4, 0, AF.SameOpponentWindow), 0)
	end)

	t.test("match abandonné par tous : aucun gain", function()
		local out = Rewards.compute(input("Abandoned", { winnerUserId = nil, mvpUserId = nil }), RULES)
		t.eq(out[1].xp + out[2].xp, 0)
	end)
end
