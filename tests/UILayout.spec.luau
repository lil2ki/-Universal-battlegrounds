--!strict
-- T-012 (critère 3) : calculs de disposition de l'UI (src/client/Controllers/UI/Layout.luau) sur les 3 tailles
-- mobiles et les 6 tailles PC de alpha-ux.md (§3.9, §3.10), plus le texte et le balayage des temps de recharge
-- (§3.9.1), le dash, le décompte et la rangée du hub mobile. Logique pure : aucune instance Roblox.
local C = require("../src/shared/Config/UI")
local Layout = require("../src/client/Controllers/UI/Layout")
local Core = require("../src/shared/Strings/Core")
local Table = require("../src/shared/Strings/Table")

local MOBILE = { { 800, 360 }, { 844, 390 }, { 1024, 768 } }
local PC = {
	-- largeur, hauteur, bord gauche attendu de la barre (px), étroit, écart Vitals-barre attendu (px), largeur barre
	{ w = 1920, h = 1080, left = 1481.6, narrow = false, gap = 233.6, bar = 400 },
	{ w = 1366, h = 768, left = 938.68, narrow = false, gap = 50.78, bar = 400 },
	{ w = 1280, h = 720, left = 854.4, narrow = false, gap = 22.4, bar = 400 },
	{ w = 1280, h = 1024, left = 854.4, narrow = false, gap = 22.4, bar = 400 },
	{ w = 1024, h = 576, left = 646.4, narrow = true, gap = 216.32, bar = 357.12 },
	{ w = 1024, h = 768, left = 603.52, narrow = true, gap = 173.44, bar = 400 },
}

local function near(a: number, b: number, tol: number?): boolean
	return math.abs(a - b) <= (tol or 1e-6)
end

local function formatEn(value: number, decimals: number): string
	return string.format("%." .. tostring(decimals) .. "f", value)
end

return function(t)
	-- §3.10 bloc tactile ---------------------------------------------------------------------------------------
	t.test("E-10 : côté S du bloc = clamp(0,66 × H, 240, 340) sur 800×360, 844×390, 1024×768", function()
		local expected = { 240, 257.4, 340 }
		for i, size in MOBILE do
			local cluster = Layout.touchCluster(size[1], size[2], C)
			t.ok(near(cluster.S, expected[i], 1e-9), "S " .. size[1] .. "x" .. size[2] .. " : " .. cluster.S)
			t.ok(near(cluster.width, expected[i] * C.Touch.Cluster.Aspect, 1e-9), "largeur 1,30 × S")
		end
	end)

	t.test(
		"E-10 : bord droit du bloc à 0,985 × L, bas à 0,97 × H, bord gauche ≥ 0,55 × L (joystick libre)",
		function()
			for _, size in MOBILE do
				local w, h = size[1], size[2]
				local cluster = Layout.touchCluster(w, h, C)
				t.ok(near(cluster.right, 0.985 * w, 1e-9), "bord droit " .. w)
				t.ok(near(cluster.bottom, 0.97 * h, 1e-9), "bas " .. h)
				t.ok(cluster.left >= 0.55 * w, "bord gauche " .. cluster.left / w)
			end
		end
	)

	t.test("CA-NAV-010-2 : boutons ≥ 56 px, Attaque ≥ 80 px, sur les 3 tailles mobiles", function()
		for _, size in MOBILE do
			local cluster = Layout.touchCluster(size[1], size[2], C)
			for id, button in cluster.buttons do
				local min = if id == "Attack" then C.Touch.MinAttackPx else C.Touch.MinButtonPx
				t.ok(button.d >= min, id .. " " .. button.d .. " px sur " .. size[1] .. "x" .. size[2])
			end
		end
	end)

	t.test("§1.4 : écart bord à bord ≥ 8 px entre deux boutons (9,6 / 10,3 / 13,6 px attendus)", function()
		local expected = { 9.6, 10.296, 13.6 }
		for i, size in MOBILE do
			local cluster = Layout.touchCluster(size[1], size[2], C)
			local gap, pair = Layout.minButtonGap(cluster)
			t.ok(gap >= C.MarginPx, "écart " .. gap .. " (" .. pair .. ")")
			t.ok(near(gap, expected[i], 1e-6), "écart attendu " .. expected[i] .. ", obtenu " .. gap)
		end
	end)

	t.test("§3.10 : les 12 boutons tiennent dans le cadre du bloc", function()
		for _, size in MOBILE do
			local cluster = Layout.touchCluster(size[1], size[2], C)
			t.eq(#cluster.order, 12, "12 boutons")
			for id, b in cluster.buttons do
				local eps = 1e-9
				t.ok(b.left >= cluster.left - eps and b.right <= cluster.right + eps, id .. " horizontal")
				t.ok(b.top >= cluster.top - eps and b.bottom <= cluster.bottom + eps, id .. " vertical")
			end
		end
	end)

	t.test("PO-07 : aucun bouton tactile sous la pile de toasts (x 0,25 à 0,75 ; y 0,17 à 0,35)", function()
		for _, size in MOBILE do
			local w, h = size[1], size[2]
			local toasts = Layout.elementRect(C.Toast.Stack, w, h, C)
			local cluster = Layout.touchCluster(w, h, C)
			for id, button in cluster.buttons do
				t.ok(not Layout.overlaps(button, toasts), id .. " recouvre les toasts sur " .. w .. "x" .. h)
			end
		end
	end)

	-- §3.10 HUD mobile et AN-05 (T-007) ----------------------------------------------------------------------------
	t.test("E-10 : fil des KO visible et Vitals à gauche du bloc sur les 3 tailles mobiles", function()
		for _, size in MOBILE do
			for _, withHub in { false, true } do
				local m = Layout.mobileHud(size[1], size[2], C, withHub)
				t.ok(m.killFeedVisible, "fil des KO " .. size[1] .. "x" .. size[2])
				t.ok(m.vitalsClear, "Vitals dégagés")
				t.ok(not Layout.overlaps(m.killFeed, m.cluster), "fil des KO hors du bloc")
			end
		end
	end)

	t.test(
		"AN-05 : écran bas (800×340, 640×300) : le fil des KO est masqué (le bloc remonterait dessus)",
		function()
			for _, size in { { 800, 340 }, { 640, 300 } } do
				t.ok(not Layout.mobileHud(size[1], size[2], C, false).killFeedVisible, size[1] .. "x" .. size[2])
			end
		end
	)

	t.test("E-10 cohabitation hub : Vitals descend à y 0,17", function()
		local m = Layout.mobileHud(800, 360, C, true)
		t.ok(near(m.vitals.top, 0.17 * 360, 1e-9), "haut des Vitals " .. m.vitals.top)
		t.ok(near(Layout.mobileHud(800, 360, C, false).vitals.top, 0.02 * 360, 1e-9), "sans hub : 0,02")
	end)

	-- §3.9 HUD PC, règle « écran étroit » ---------------------------------------------------------------------------
	t.test("E-09 : barre de capacités et règle « écran étroit » sur les 6 tailles PC (tableau §3.9)", function()
		for _, case in PC do
			local hud = Layout.pcHud(case.w, case.h, C)
			local label = case.w .. "x" .. case.h
			t.ok(near(hud.bar.left, case.left, 0.01), label .. " bord gauche " .. hud.bar.left)
			t.ok(near(hud.bar.width, case.bar, 0.01), label .. " largeur " .. hud.bar.width)
			t.eq(hud.narrow, case.narrow, label .. " variante étroite")
			t.ok(near(hud.gap, case.gap, 0.01), label .. " écart " .. hud.gap)
			t.ok(hud.gap > 0, label .. " Vitals et barre ne se touchent pas")
			t.ok(hud.bar.fits, label .. " 6 emplacements tiennent")
		end
	end)

	t.test("Règle « écran étroit » : seuil strict 0,65 × L + 16 px (1280 px : 848)", function()
		t.eq(Layout.isNarrow(847.99, 1280, C), true, "juste sous le seuil")
		t.eq(Layout.isNarrow(848, 1280, C), false, "au seuil : large")
		t.eq(Layout.isNarrow(900, 1280, C), false, "au-dessus : large")
	end)

	t.test(
		"E-09 : variante étroite : Vitals en bas à gauche (x 0,02 à 0,42), large : centrée (0,35 à 0,65)",
		function()
			local narrow = Layout.pcHud(1024, 768, C).vitals
			t.ok(near(narrow.left, 0.02 * 1024, 1e-9) and near(narrow.right, 0.42 * 1024, 1e-9), "étroite")
			local wide = Layout.pcHud(1920, 1080, C).vitals
			t.ok(near(wide.left, 0.35 * 1920, 1e-9) and near(wide.right, 0.65 * 1920, 1e-9), "large")
		end
	)

	-- §3.9.1 temps de recharge -------------------------------------------------------------------------------------
	t.test(
		"§3.9.1 : texte du temps de recharge : entier arrondi au-dessus de 1 s, une décimale en dessous",
		function()
			t.eq(Layout.cooldownText(3.2, C, formatEn), "4")
			t.eq(Layout.cooldownText(1.5, C, formatEn), "2")
			t.eq(Layout.cooldownText(1, C, formatEn), "1.0")
			t.eq(Layout.cooldownText(0.42, C, formatEn), "0.5")
			t.eq(Layout.cooldownText(0.05, C, formatEn), "0.1")
			t.eq(Layout.cooldownText(0, C, formatEn), "")
			t.eq(Layout.cooldownText(-1, C, formatEn), "")
		end
	)

	t.test("§3.9.1 : décimale à la française (« 0,5 ») avec Strings en FR", function()
		local strings = Core.new(Table, "fr")
		t.eq(Layout.cooldownText(0.42, C, strings.formatNumber), "0,5")
		t.eq(Layout.cooldownText(0.42, C, Core.new(Table, "en").formatNumber), "0.5")
	end)

	t.test("§3.9.1 : fraction restante bornée, sans durée connue = 1", function()
		t.ok(near(Layout.cooldownFraction(2, 8), 0.25), "2 / 8")
		t.eq(Layout.cooldownFraction(0, 8), 0)
		t.eq(Layout.cooldownFraction(3, nil), 1)
		t.eq(Layout.cooldownFraction(10, 5), 1)
	end)

	t.test("§3.9.1 : balayage en deux moitiés (25 % : droite 90° ; 75 % : droite 180°, gauche 90°)", function()
		local q = Layout.sweep(0.25, C)
		t.ok(near(q.rightAngle, 90) and q.leftAngle == 0 and q.rightVisible and not q.leftVisible, "25 %")
		local tq = Layout.sweep(0.75, C)
		t.ok(near(tq.rightAngle, 180) and near(tq.leftAngle, 90) and tq.leftVisible, "75 %")
		local none = Layout.sweep(0, C)
		t.ok(not none.rightVisible and not none.leftVisible, "0 % : rien")
	end)

	t.test(
		"§3.9.1 dash : grisé si les 3 types rechargent ou pendant le verrou ; balayage sur le plus tôt",
		function()
			local kinds = C.DashKinds
			local all = Layout.dashSummary({ Offensive = 13, Defensive = 12, Lateral = 15 }, nil, 10, kinds)
			t.ok(all.greyed and near(all.soonest, 2), "3 en recharge : grisé, 2 s")
			t.ok(not all.pips.Offensive and not all.pips.Defensive and not all.pips.Lateral, "3 points vides")
			local one = Layout.dashSummary({ Offensive = 13, Defensive = 12 }, nil, 10, kinds)
			t.ok(not one.greyed and one.soonest == 0 and one.pips.Lateral, "latéral prêt : pas grisé")
			local locked = Layout.dashSummary({}, 10.3, 10, kinds)
			t.ok(locked.greyed and near(locked.lockRemaining, 0.3), "verrou global")
		end
	)

	t.test("CA-PVP-002-2 : décompte entier arrondi au-dessus, jamais négatif ; chrono mm:ss", function()
		t.eq(Layout.countdown(10.2, 5), 6)
		t.eq(Layout.countdown(10, 5), 5)
		t.eq(Layout.countdown(4, 5), 0)
		local m, s = Layout.minutesSeconds(71.2, C)
		t.eq(m, 1)
		t.eq(s, 12)
	end)

	t.test("§1.4 (AN-01 / AN-02 de T-007) : rangée du hub mobile 800×360 : boutons 46,8 px, espace 8 px", function()
		local row = Layout.hubTouchMenuBar(800, 360, C, 6)
		t.ok(near(row.button, 46.8, 1e-9), "bouton " .. row.button)
		t.eq(row.gap, C.MarginPx)
		t.ok(near(row.width, 6 * 46.8 + 5 * 8, 1e-9), "largeur " .. row.width)
		t.ok(row.button >= 44, "≥ 44 px")
	end)
end
