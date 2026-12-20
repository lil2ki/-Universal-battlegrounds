--!strict
-- Cohérence des tables [EQ] avec le CdCF (valeurs initiales). T-006 pourra modifier les valeurs ;
-- ces tests vérifient les invariants, pas l'équilibrage.
local Combat = require("../src/shared/Config/Combat")
local Dash = require("../src/shared/Config/Dash")
local Fighters = require("../src/shared/Config/Fighters")
local Pvp = require("../src/shared/Config/Pvp")
local Mvp = require("../src/shared/Config/Mvp")
local Profile = require("../src/shared/Config/Profile")
local Security = require("../src/shared/Config/Security")

return function(t)
	t.test("vrai combo : cadence M1 < stun M1 (10.4.1)", function()
		local cadence = Combat.M1.Startup + Combat.M1.Active + Combat.M1.Recovery
		t.ok(cadence < Combat.M1.Stun, "cadence " .. cadence)
	end)

	t.test("CA-CBT-001-1 : le combo complet totalise 14 dégâts avec les valeurs initiales", function()
		local total = 0
		for _, damage in Combat.M1.Damage do
			total += damage
		end
		t.eq(total, 14)
	end)

	t.test("dash : seuils cohérents et trois types", function()
		t.ok(Dash.OffensiveMaxAngle < Dash.DefensiveMinAngle)
		for _, kind in { "Offensive", "Defensive", "Lateral" } do
			t.ok(Dash.Types[kind] ~= nil, kind)
		end
	end)

	t.test("combattants : défaut actif, statistiques dans les bornes RG-CHR-05", function()
		local default = Fighters.Roster[Fighters.DefaultFighterId]
		t.ok(default ~= nil and default.Status == "active", "combattant par défaut")
		for id, fighter in Fighters.Roster do
			t.ok(#id <= Fighters.IdMaxLength, id)
			t.ok(fighter.SpeedModifier >= Fighters.Bounds.SpeedModifierMin, id)
			t.ok(fighter.SpeedModifier <= Fighters.Bounds.SpeedModifierMax, id)
			t.ok(fighter.M1DamageMultiplier >= Fighters.Bounds.M1DamageMultiplierMin, id)
			t.ok(fighter.M1DamageMultiplier <= Fighters.Bounds.M1DamageMultiplierMax, id)
		end
	end)

	t.test("PVP, MVP, profil, sécurité : invariants", function()
		local duel = Pvp.Modes.Duel
		t.ok(duel.MinPlayers <= duel.MaxPlayers)
		t.ok(duel.RoundsToWin * 2 - 1 <= duel.MaxRounds)
		t.ok(Mvp.Ceremony.SkipAfter < Mvp.Ceremony.MaxDuration)
		t.ok(Profile.SchemaVersion >= 1)
		t.ok(Profile.CloseBudget < 30, "BindToClose : 30 s max côté Roblox")
		for _, category in Security.NetReasonPoints do
			t.ok(Security.Points[category] ~= nil, category)
		end
	end)
end
