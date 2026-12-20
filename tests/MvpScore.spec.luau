--!strict
-- T-011 critère 2 : score MVP et règle d'égalité (FON-MVP-001, RG-MVP-01 à 03, P-03 : nul = pas de MVP).
local Mvp = require("../src/shared/Match/Mvp")
local MvpConfig = require("../src/shared/Config/Mvp")

local W = MvpConfig.ScoreWeights

local function stats(overrides: { [string]: any }): any
	local s = {
		ko = 0,
		assists = 0,
		damageDealt = 0,
		damageBlocked = 0,
		deaths = 0,
		victory = false,
		survived = false,
		firstKOAt = nil,
	}
	for k, v in overrides do
		s[k] = v
	end
	return s
end

return function(t)
	t.test("TA-MVP-001-2 : le score se recalcule à la main depuis le journal (poids de la configuration)", function()
		local s = stats({ ko = 2, assists = 1, damageDealt = 96, damageBlocked = 18, victory = true, survived = true })
		local expected = W.KO * 2 + W.Assist * 1 + W.DamageDealt * 96 + W.DamageBlocked * 18 + W.Victory + W.Survival
		t.eq(Mvp.score(s, W), expected)
		t.eq(Mvp.score(stats({}), W), 0)
	end)

	t.test("TA-MVP-001-1 : en 1v1, le MVP est le vainqueur, y compris par forfait", function()
		t.eq(Mvp.pick1v1(MvpConfig.Rule1v1, "Win", 7), 7)
		t.eq(Mvp.pick1v1(MvpConfig.Rule1v1, "Forfeit", 9), 9)
	end)

	t.test("P-03 : match nul ou abandonné -> pas de MVP", function()
		t.eq(Mvp.pick1v1(MvpConfig.Rule1v1, "Draw", nil), nil)
		t.eq(Mvp.pick1v1(MvpConfig.Rule1v1, "Abandoned", nil), nil)
		t.eq(MvpConfig.Ceremony.OnDraw, "SkipToEndScreen")
	end)

	t.test("RG-MVP-03 : départage au score, puis dégâts, puis moins de morts, puis KO le plus ancien", function()
		local a = { userId = 1, stats = stats({ ko = 1, damageDealt = 10 }) }
		local b = { userId = 2, stats = stats({ ko = 1, damageDealt = 10 }) }
		t.eq(Mvp.pickByScore({ a, b }, W), nil, "égalité parfaite : pas de MVP")
		b.stats.firstKOAt = 5
		a.stats.firstKOAt = 3
		t.eq(Mvp.pickByScore({ a, b }, W), 1, "KO le plus ancien")
		b.stats.deaths, a.stats.deaths = 0, 1
		t.eq(Mvp.pickByScore({ a, b }, W), 2, "moins de morts")
		local c = { userId = 3, stats = stats({ ko = 3 }) }
		t.eq(Mvp.pickByScore({ a, b, c }, W), 3, "meilleur score")
	end)

	t.test(
		"chronologie de la cérémonie : T0 = envoi + StartDelay, Passer à SkipAfter, durée <= MaxDuration",
		function()
			local c = MvpConfig.Ceremony
			local tl = Mvp.timeline(c, 100)
			t.eq(tl.startAt, 100 + c.StartDelay)
			t.eq(tl.bannerAt, tl.startAt + c.CameraTravel)
			t.eq(tl.skipAt, tl.startAt + c.SkipAfter)
			t.ok(tl.duration <= c.MaxDuration, "RG-MVP-06")
			t.eq(tl.endAt, tl.startAt + tl.duration)
			local long = table.clone(c)
			long.DefaultAnimationDuration = c.MaxDuration * 2
			t.eq(Mvp.timeline(long, 0).duration, c.MaxDuration, "bornée")
		end
	)
end
