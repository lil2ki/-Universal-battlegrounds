--!strict
-- UI/Layout : calculs purs de disposition et d'affichage de l'UI (T-012 ; alpha-ux.md §3.3, §3.4, §3.9, §3.10).
-- Aucun accès à `game` : la configuration (Config.UI) et les tailles d'écran sont passées en paramètre.
-- Testé sous Lune (tests/UILayout.spec.luau) sur 3 tailles mobiles et 6 tailles PC.
-- Corrections du contrôle AG-09 (T-007) : AN-01 hubTouchMenuBar, AN-02 fightersGrid / GAP px, AN-03 fightersDetail,
-- AN-05 mobileHud (fil des KO masqué si le bloc tactile le recouvrirait). AN-04 : Kit.screenGui.

export type Rect = { left: number, top: number, right: number, bottom: number }
export type Button = Rect & { id: string, cx: number, cy: number, d: number }
export type Cluster = Rect & { S: number, width: number, buttons: { [string]: Button }, order: { string } }

local Layout = {}

function Layout.clamp(value: number, low: number, high: number): number
	return math.min(math.max(value, low), high)
end

local function rect(left: number, top: number, width: number, height: number): Rect
	return { left = left, top = top, right = left + width, bottom = top + height }
end

function Layout.overlaps(a: Rect, b: Rect): boolean
	return a.left < b.right and b.left < a.right and a.top < b.bottom and b.top < a.bottom
end

-- Rectangle d'un élément { AP, Pos, Size, YY } dans un parent de taille (w, h), en px.
function Layout.elementRect(spec: any, w: number, h: number, ui: any): Rect
	local X, Y = ui.Axis.X, ui.Axis.Y
	local width = if spec.YY then spec.Size[X] * h else spec.Size[X] * w
	local height = spec.Size[Y] * h
	if spec.Min then
		width = math.max(width, spec.Min[X])
		height = math.max(height, spec.Min[Y])
	end
	if spec.Max then
		width = math.min(width, spec.Max[X])
		height = math.min(height, spec.Max[Y])
	end
	local left = spec.Pos[X] * w - spec.AP[X] * width
	local top = spec.Pos[Y] * h - spec.AP[Y] * height
	return rect(left, top, width, height)
end

-- §3.10 : bloc tactile. S = clamp(0,66 × H, 240, 340) ; largeur 1,30 × S ; ancre (1, 1) en (0,985 ; 0,97).
function Layout.touchCluster(w: number, h: number, ui: any): Cluster
	local touch = ui.Touch
	local cluster = touch.Cluster
	local S = Layout.clamp(cluster.HeightScale * h, touch.ClusterMin[ui.Axis.Y], touch.ClusterMax[ui.Axis.Y])
	local width = S * cluster.Aspect
	local right = cluster.Pos[ui.Axis.X] * w
	local bottom = cluster.Pos[ui.Axis.Y] * h
	local left = right - width
	local top = bottom - S
	local buttons: { [string]: Button } = {}
	local order = {}
	for _, spec in touch.Buttons do
		local cx = left + spec.X * S
		local cy = top + spec.Y * S
		local d = spec.D * S
		local radius = d * ui.Half
		buttons[spec.Id] = {
			id = spec.Id,
			cx = cx,
			cy = cy,
			d = d,
			left = cx - radius,
			top = cy - radius,
			right = cx + radius,
			bottom = cy + radius,
		}
		table.insert(order, spec.Id)
	end
	return {
		S = S,
		width = width,
		left = left,
		top = top,
		right = right,
		bottom = bottom,
		buttons = buttons,
		order = order,
	}
end

-- Écart bord à bord minimal entre deux boutons ronds du bloc (px) et la paire concernée.
function Layout.minButtonGap(cluster: Cluster): (number, string)
	local two = 1 + 1
	local best = math.huge
	local pair = ""
	for i, a in cluster.order do
		for j = i + 1, #cluster.order do
			local b = cluster.order[j]
			local A, B = cluster.buttons[a], cluster.buttons[b]
			local distance = math.sqrt((A.cx - B.cx) ^ two + (A.cy - B.cy) ^ two)
			local gap = distance - (A.d + B.d) / two
			if gap < best then
				best = gap
				pair = a .. "-" .. b
			end
		end
	end
	return best, pair
end

-- §3.10 + AN-05 : HUD mobile contre le bloc tactile. Le fil des KO est masqué quand le haut du bloc passe
-- au-dessus de son bas (hauteur logique < 348 px environ) ; Vitals reste à gauche du bloc.
function Layout.mobileHud(w: number, h: number, ui: any, withHub: boolean)
	local hud = ui.Hud
	local cluster = Layout.touchCluster(w, h, ui)
	local killFeed = Layout.elementRect(hud.KillFeedTouch, w, h, ui)
	local vitalsSpec = table.clone(hud.VitalsTouch)
	if withHub then
		vitalsSpec.Pos = { hud.VitalsTouch.Pos[ui.Axis.X], hud.VitalsTouchWithHubY }
	end
	local vitals = Layout.elementRect(vitalsSpec, w, h, ui)
	return {
		cluster = cluster,
		killFeed = killFeed,
		vitals = vitals,
		killFeedVisible = killFeed.bottom <= cluster.top,
		vitalsClear = vitals.right <= cluster.left,
	}
end

-- §3.9 : barre de capacités PC (6 emplacements) : hauteur = clamp(0,09 H, 48, 60), largeur = clamp(0,62 H, 328, 400).
function Layout.pcAbilityBar(w: number, h: number, ui: any)
	local spec = ui.Hud.AbilityBar
	local height = Layout.clamp(spec.Size[ui.Axis.Y] * h, spec.Min[ui.Axis.Y], spec.Max[ui.Axis.Y])
	local width = Layout.clamp(spec.Size[ui.Axis.X] * h, spec.Min[ui.Axis.X], spec.Max[ui.Axis.X])
	local right = spec.Pos[ui.Axis.X] * w
	local slotCount = #ui.Hud.Slots
	local slotsWidth = slotCount * height + (slotCount - 1) * ui.Hud.SlotPaddingPx
	return {
		width = width,
		height = height,
		left = right - width,
		right = right,
		slotsWidth = slotsWidth,
		fits = slotsWidth <= width,
	}
end

-- §3.9 règle « écran étroit » : bord gauche de la barre < 0,65 × largeur + 16 px => Vitals en bas à gauche.
function Layout.isNarrow(barLeft: number, w: number, ui: any): boolean
	return barLeft < ui.Hud.NarrowRatio * w + ui.Hud.NarrowMarginPx
end

function Layout.pcHud(w: number, h: number, ui: any)
	local bar = Layout.pcAbilityBar(w, h, ui)
	local narrow = Layout.isNarrow(bar.left, w, ui)
	local vitals = Layout.elementRect(if narrow then ui.Hud.VitalsNarrow else ui.Hud.VitalsWide, w, h, ui)
	return { bar = bar, narrow = narrow, vitals = vitals, gap = bar.left - vitals.right }
end

-- AN-01 : rangée du hub sur mobile, en px. bouton = clamp(0,13 × H, 44, 64) ; espace 8 px.
function Layout.hubTouchMenuBar(w: number, h: number, ui: any, count: number)
	local hub = ui.Hub
	local button = Layout.clamp(hub.TouchButtonScale * h, hub.TouchButtonMin, hub.TouchButtonMax)
	local gap = ui.MarginPx
	local width = count * button + (count - 1) * gap
	local left = hub.MenuBarTouch.Pos[ui.Axis.X] * w
	local top = hub.MenuBarTouch.Pos[ui.Axis.Y] * h
	return { button = button, gap = gap, width = width, height = button, left = left, top = top, right = left + width }
end

-- AN-02 : grille E-04 à 3 colonnes, espace 8 px fixe, barre de défilement déduite.
function Layout.fightersGrid(gridWidth: number, ui: any)
	local fighters = ui.Fighters
	local gap = ui.MarginPx
	local columns = fighters.Columns
	local cellW = (gridWidth - ui.ScrollBarPx - (columns - 1) * gap) / columns
	cellW = math.max(cellW, fighters.CellMin[ui.Axis.X])
	local cellH = math.max(cellW / fighters.CellAspect, fighters.CellMin[ui.Axis.Y])
	return { cellW = cellW, cellH = cellH, gap = gap, columns = columns }
end

-- AN-03 : panneau de détail E-04 empilé en px (portrait | nom ; méta ; description ; 5 lignes ; Équiper).
-- Aucun recouvrement ; si le contenu dépasse, le panneau défile (canvas = contenu).
function Layout.fightersDetail(w: number, h: number, ui: any)
	local d = ui.Fighters.DetailLayout
	local gap = ui.MarginPx
	local portrait = math.min(d.PortraitScale * h, d.PortraitMaxWidth * w)
	local textX = portrait + gap
	local nameH = math.max(d.NameScale * h, d.TextMinHeight)
	local nickH = math.max(d.NicknameScale * h, d.TextMinHeight)
	local out = {}
	out.portrait = rect(0, 0, portrait, portrait)
	out.name = rect(textX, 0, w - textX, nameH)
	out.nickname = rect(textX, nameH, w - textX, nickH)
	local y = math.max(portrait, nameH + nickH) + gap
	local metaH = math.max(d.MetaScale * h, d.TextMinHeight)
	out.meta = rect(0, y, w, metaH)
	y += metaH + gap
	local descH = math.max(d.DescScale * h, d.DescMinHeight)
	out.description = rect(0, y, w, descH)
	y += descH + gap
	local rowH = math.max(d.RowScale * h, d.RowMin)
	out.rowHeight = rowH
	out.list = rect(0, y, w, rowH * d.Rows)
	y = out.list.bottom + gap
	local equipH = math.max(d.EquipScale * h, d.EquipMinHeight)
	local equipW = math.min(math.max(d.EquipWidth * w, d.EquipMinWidth), w)
	out.equip = rect(w - equipW, y, equipW, equipH)
	out.contentHeight = out.equip.bottom
	out.scrolls = out.contentHeight > h
	return out
end

-- §3.5 : hauteur d'une ligne de paramètres (min 52 px).
function Layout.settingsRowHeight(rowsHeight: number, ui: any): number
	return math.max(ui.Settings.RowScale * rowsHeight, ui.Settings.RowMin)
end

-- §3.9.1 : texte du cooldown. ceil au-dessus de 1 s ; une décimale en dessous ; vide à 0.
-- formatNumber(value, decimals) est fourni par Strings (séparateur de la langue).
function Layout.cooldownText(remaining: number, ui: any, formatNumber: (number, number) -> string): string
	if remaining <= 0 then
		return ""
	end
	if remaining > 1 then
		return tostring(math.ceil(remaining))
	end
	local decimals = ui.Hud.Decimals
	local factor = ui.DecimalBase ^ decimals
	local rounded = math.ceil(remaining * factor) / factor
	return formatNumber(rounded, decimals)
end

-- Fraction restante (0..1). Sans durée totale connue (config absente), la plus grande valeur observée sert de total.
function Layout.cooldownFraction(remaining: number, total: number?): number
	if remaining <= 0 then
		return 0
	end
	if total == nil or total <= 0 then
		return 1
	end
	return Layout.clamp(remaining / total, 0, 1)
end

-- §3.9.1 balayage en deux moitiés : angle sombre (0..180°) de la moitié droite puis gauche.
function Layout.sweep(fraction: number, ui: any)
	local half = ui.Half
	local f = Layout.clamp(fraction, 0, 1)
	local right = math.min(f, half) / half * ui.HalfTurnDeg
	local left = math.max(f - half, 0) / half * ui.HalfTurnDeg
	return { rightAngle = right, leftAngle = left, rightVisible = right > 0, leftVisible = left > 0 }
end

-- §3.9.1 dash : trois types ; slot grisé si les trois rechargent ou pendant le verrou global ;
-- balayage sur le type prêt le plus tôt ; un point par type.
function Layout.dashSummary(ends: { [string]: number? }, lockEnd: number?, now: number, kinds: { string })
	local soonest = math.huge
	local pips = {}
	local cooling = 0
	for _, kind in kinds do
		local finish = ends[kind]
		local remaining = if finish then finish - now else 0
		local ready = remaining <= 0
		pips[kind] = ready
		if not ready then
			cooling += 1
		end
		soonest = math.min(soonest, math.max(remaining, 0))
	end
	local lockRemaining = if lockEnd then math.max(lockEnd - now, 0) else 0
	local allCooling = cooling == #kinds and #kinds > 0
	return {
		pips = pips,
		soonest = if allCooling then soonest else 0,
		greyed = allCooling or lockRemaining > 0,
		lockRemaining = lockRemaining,
	}
end

-- Décompte entier affiché (CA-PVP-002-2) : ceil(fin − maintenant), jamais négatif.
function Layout.countdown(endsAt: number, now: number): number
	return math.max(math.ceil(endsAt - now), 0)
end

-- Minutes et secondes d'une durée (chrono du round).
function Layout.minutesSeconds(seconds: number, ui: any): (number, number)
	local total = math.max(math.ceil(seconds), 0)
	return total // ui.SecondsPerMinute, total % ui.SecondsPerMinute
end

-- Zone sûre d'un fond plein écran (§1.2) : insets en px (haut-gauche, bas-droite).
function Layout.safeArea(w: number, h: number, minX: number, minY: number, maxX: number, maxY: number): Rect
	return rect(minX, minY, w - (minX + maxX), h - (minY + maxY))
end

-- Contexte visible ? (listes de Config.UI)
function Layout.contextIn(context: string?, list: { string }): boolean
	return context ~= nil and table.find(list, context) ~= nil
end

return Layout
