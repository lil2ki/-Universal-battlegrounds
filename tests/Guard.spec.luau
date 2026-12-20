--!strict
-- Critère 3 de T-005 : rejet d'un payload invalide et d'un dépassement de débit, via l'enveloppe Net réelle.
local roblox = require("@lune/roblox")
local Guard = require("../src/shared/Net/Guard")
local Remotes = require("../src/shared/Net/Remotes")
local NetConfig = require("../src/shared/Config/Net")
local SecurityConfig = require("../src/shared/Config/Security")

local Vector3 = roblox.Vector3

local function m1(step: number, seq: number)
	return { step = step, aim = Vector3.new(0, 0, -1), seq = seq }
end

return function(t)
	t.test("accepte une intention valide", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		t.eq(guard:check(1, "CombatM1", 0, 1, m1(1, 1)), true)
	end)

	t.test("rejette un payload invalide avec le chemin du champ", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local ok, reason, detail = guard:check(1, "CombatM1", 0, 1, m1(9, 1))
		t.eq(ok, false)
		t.eq(reason, "invalid_payload")
		t.eq(detail, "payload.step")
		local ok2, reason2 =
			guard:check(1, "CombatM1", 0, 1, { step = 1, aim = Vector3.new(0, 0, -1), seq = 1, damage = 100 })
		t.eq(ok2, false, "champ « damage » injecté")
		t.eq(reason2, "invalid_payload")
	end)

	t.test("rejette un mauvais nombre d'arguments", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local ok, reason = guard:check(1, "CombatM1", 0, 2, m1(1, 1))
		t.eq(ok, false)
		t.eq(reason, "arg_count")
	end)

	t.test("rejette le dépassement de débit d'un Remote", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local limit = NetConfig.RateLimits.CombatM1
		for i = 1, limit.Capacity do
			t.eq(guard:check(1, "CombatM1", 0, 1, m1(1, i)), true, "rafale " .. i)
		end
		local ok, reason = guard:check(1, "CombatM1", 0, 1, m1(1, 99))
		t.eq(ok, false)
		t.eq(reason, "rate")
		t.eq(guard:check(2, "CombatM1", 0, 1, m1(1, 1)), true, "autre joueur non affecté")
	end)

	t.test("rejette le flot global (> 20 intentions/s) même réparti sur plusieurs Remotes", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local accepted = 0
		local lastReason = nil
		for i = 1, 30 do
			local ok, reason = guard:check(1, "SettingsUpdate", i * 0.001, 1, { key = "SfxVolume", value = 0.5 })
			local ok2, reason2 = guard:check(1, "CombatBlock", i * 0.001, 1, { active = i % 2 == 0 })
			accepted += (if ok then 1 else 0) + (if ok2 then 1 else 0)
			lastReason = reason2 or reason or lastReason
		end
		t.ok(accepted <= NetConfig.Global.Capacity, "accepté " .. accepted)
		t.eq(lastReason, "global_rate")
	end)

	t.test("les payloads invalides consomment aussi le débit", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		for _ = 1, NetConfig.RateLimits.CombatHeavy.Capacity do
			guard:check(1, "CombatHeavy", 0, 1, "garbage")
		end
		local ok, reason = guard:check(1, "CombatHeavy", 0, 1, { aim = Vector3.new(0, 0, 1), seq = 1 })
		t.eq(ok, false)
		t.eq(reason, "rate")
	end)

	t.test("rejette un Remote inconnu et un Remote serveur -> client", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local ok, reason = guard:check(1, "GiveMoney", 0, 1, {})
		t.eq(ok, false)
		t.eq(reason, "unknown_remote")
		local ok2, reason2 = guard:check(1, "ProfileSync", 0, 1, {})
		t.eq(ok2, false)
		t.eq(reason2, "wrong_direction")
	end)

	t.test("AG-10 : un flot d'envois forgés sur un Remote ToClient est borné par le débit global", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local reasons = {}
		for i = 1, NetConfig.Global.Capacity + 5 do
			local _, reason = guard:check(1, "ProfileSync", i * 0.001, 1, {})
			reasons[i] = reason
		end
		t.eq(reasons[1], "wrong_direction")
		t.eq(reasons[NetConfig.Global.Capacity + 1], "global_rate", "flot forgé limité")
	end)

	t.test("AG-10 : direction nulle refusée sur CombatM1 et Dash", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local ok, reason, detail = guard:check(1, "CombatM1", 0, 1, { step = 1, aim = Vector3.new(0, 0, 0), seq = 1 })
		t.eq(ok, false)
		t.eq(reason, "invalid_payload")
		t.eq(detail, "payload.aim")
		local ok2, _, detail2 =
			guard:check(1, "Dash", 0, 1, { kind = "Lateral", direction = Vector3.new(0, 0, 0), aerial = false })
		t.eq(ok2, false)
		t.eq(detail2, "payload.direction")
	end)

	t.test("AG-10 : un épisode de flood global = un seul refus compté (détail penalty non compté)", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		local payloads = {
			{ "CombatBlock", { active = true } },
			{ "SettingsUpdate", { key = "SfxVolume", value = 0.5 } },
			{ "MatchClientReady", { matchId = "m" } },
			{ "CombatM1", m1(1, 1) },
		}
		local scoredGlobal, ignoredGlobal = 0, 0
		for i = 1, 80 do
			local entry = payloads[(i % #payloads) + 1]
			local ok, reason, detail = guard:check(1, entry[1], i * 0.005, 1, entry[2])
			if not ok and reason == "global_rate" then
				if SecurityConfig.NetUnscoredDetails[detail :: string] then
					ignoredGlobal += 1
				else
					scoredGlobal += 1
				end
			end
		end
		t.eq(scoredGlobal, 1, "refus global comptés en 0,4 s de flood")
		t.ok(ignoredGlobal > 0, "refus pendant la pénalité non comptés")
	end)

	t.test("forget remet le joueur à zéro", function()
		local guard = Guard.new(Remotes.list, NetConfig)
		for i = 1, 10 do
			guard:check(1, "CombatM1", 0, 1, m1(1, i))
		end
		guard:forget(1)
		t.eq(guard:check(1, "CombatM1", 0, 1, m1(1, 1)), true)
	end)

	t.test("refuse au démarrage un Remote ToServer sans limite de débit", function()
		t.throws(function()
			Guard.new({ { name = "Unprotected", direction = "ToServer", schema = { kind = "none" } } }, NetConfig)
		end)
	end)
end
