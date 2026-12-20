--!strict
local RateLimiter = require("../src/shared/Net/RateLimiter")
local NetConfig = require("../src/shared/Config/Net")

return function(t)
	t.test("autorise la rafale puis refuse le dépassement", function()
		local limiter = RateLimiter.new({ Capacity = 3, RefillPerSecond = 1 })
		for i = 1, 3 do
			t.eq(limiter:allow("p1", 0), true, "jeton " .. i)
		end
		local ok, why = limiter:allow("p1", 0)
		t.eq(ok, false, "4e appel instantané")
		t.eq(why, "rate", "motif")
	end)

	t.test("recharge les jetons avec le temps", function()
		local limiter = RateLimiter.new({ Capacity = 2, RefillPerSecond = 2 })
		limiter:allow("p1", 0)
		limiter:allow("p1", 0)
		t.eq(limiter:allow("p1", 0), false, "seau vide")
		t.eq(limiter:allow("p1", 0.5), true, "un jeton rechargé après 0,5 s")
		t.eq(limiter:allow("p1", 0.5), false, "un seul jeton rechargé")
	end)

	t.test("ne dépasse jamais la capacité", function()
		local limiter = RateLimiter.new({ Capacity = 2, RefillPerSecond = 10 })
		local allowed = 0
		for _ = 1, 5 do
			if limiter:allow("p1", 100) then
				allowed += 1
			end
		end
		t.eq(allowed, 2, "rafale bornée après longue inactivité")
	end)

	t.test("isole les joueurs", function()
		local limiter = RateLimiter.new({ Capacity = 1, RefillPerSecond = 1 })
		t.eq(limiter:allow("p1", 0), true)
		t.eq(limiter:allow("p1", 0), false)
		t.eq(limiter:allow("p2", 0), true, "p2 a son propre seau")
	end)

	t.test("applique la pénalité puis reprend", function()
		local limiter = RateLimiter.new({ Capacity = 1, RefillPerSecond = 100, PenaltySeconds = 1 })
		t.eq(limiter:allow("p1", 0), true)
		t.eq(limiter:allow("p1", 0), false, "dépassement")
		local ok, why = limiter:allow("p1", 0.5)
		t.eq(ok, false, "toujours pénalisé à 0,5 s")
		t.eq(why, "penalty")
		t.eq(limiter:allow("p1", 1.2), true, "pénalité terminée")
	end)

	t.test("plafond global : 20 intentions/s acceptées, la 21e refusée et 1 s d'ignorance", function()
		local limiter = RateLimiter.new(NetConfig.Global)
		for i = 1, NetConfig.Global.Capacity do
			t.eq(limiter:allow("p1", i * 0.001), true, "intention " .. i)
		end
		t.eq(limiter:allow("p1", 0.03), false, "21e intention dans la même seconde")
		t.eq(limiter:allow("p1", 0.5), false, "ignoré pendant la pénalité")
		t.eq(limiter:allow("p1", 1.2), true, "accepté après la pénalité")
	end)

	t.test("forget libère l'état du joueur", function()
		local limiter = RateLimiter.new({ Capacity = 1, RefillPerSecond = 1 })
		limiter:allow("p1", 0)
		limiter:forget("p1")
		t.eq(limiter:allow("p1", 0), true)
	end)

	t.test("refuse une configuration invalide", function()
		t.throws(function()
			RateLimiter.new({ Capacity = 0, RefillPerSecond = 1 })
		end)
	end)
end
