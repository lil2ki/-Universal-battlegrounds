--!strict
-- FightersMenuController : E-04 menu Combattants (alpha-ux.md §3.4, FON-NAV-003, MQ-05, RG-CHR-02/03).
-- Grille à 3 colonnes (AN-02 : espace 8 px fixe, Layout.fightersGrid) ; panneau de détail empilé en px et
-- défilant (AN-03, Layout.fightersDetail). Équiper : FighterSelect, confirmé par UB_FighterId (RG-NAV-04) ;
-- refus serveur (IntentResult) : fighters.<motif> si la clé existe, sinon common.error_generic.
-- Combattant « bientôt » (statut soon) : carte grisée + cadenas ; détail = nom + fighters.locked_soon (I-3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require("./Kit")
local UIState = require("./UIState")
local Layout = require("./Layout")
local HudModel = require("./HudModel")
local Requests = require("./Requests")

local FightersConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Fighters")) :: any

local FightersMenuController = {}

local C = Kit.C
local FC = C.Fighters
local A = C.Attributes
local MENU = "Fighters"

type Card = { id: string, button: any, tag: any }

local menu: any = nil
local grid: any = nil
local gridLayout: any = nil
local detail: any = nil
local equipButton: any = nil
local emptyState: any = nil
local cards: { Card } = {}
local selected: string? = nil
local parts: { [string]: any } = {}
local busy = false
local tickScheduled = false

local function roster(): { string }
	local ids = {}
	for id, entry in FightersConfig.Roster do
		if entry.Status ~= FightersConfig.Tech.StatusRetired then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local activeA = FightersConfig.Roster[a].Status == C.FighterActiveStatus
		local activeB = FightersConfig.Roster[b].Status == C.FighterActiveStatus
		if activeA ~= activeB then
			return activeA
		end
		return a < b
	end)
	return ids
end

local function statusOf(id: string?): string?
	local entry = if id then FightersConfig.Roster[id] else nil
	return if entry then entry.Status else nil
end

local function equippedId(): string?
	local value = Kit.player:GetAttribute(A.FighterId)
	return if type(value) == "string" then value else nil
end

local function difficultyOf(id: string): number
	local kit = FightersConfig.Kits[id]
	return if kit and kit.Identity and type(kit.Identity.Difficulty) == "number" then kit.Identity.Difficulty else 0
end

local function stars(n: number): string
	return string.rep(Kit.F.Stars, n)
end

local function slotKey(id: string, slot: string, suffix: string): string
	return Kit.S.fighterKey(id, string.lower(slot) .. "." .. suffix)
end

local function refreshEquip()
	if equipButton == nil or busy then
		return
	end
	local key, active, args = HudModel.equipState(
		selected,
		equippedId(),
		statusOf(selected),
		UIState.getContext(),
		Kit.player:GetAttribute(A.SwapReadyAt),
		Kit.now(),
		C
	)
	Kit.setText(equipButton, key, args)
	equipButton.Active = active
	equipButton.AutoButtonColor = active
	equipButton.BackgroundTransparency = if active then 0 else C.Transparency.Disabled
	-- RG-CHR-03 : décompte rafraîchi chaque seconde tant que le menu est ouvert.
	if key == "fighters.wait_cooldown" and not tickScheduled then
		tickScheduled = true
		task.delay(FC.SwapTick, function()
			tickScheduled = false
			if UIState.currentMenu() == MENU then
				refreshEquip()
			end
		end)
	end
end

local function refreshCards()
	local equipped = equippedId()
	for _, card in cards do
		card.tag.Visible = card.id == equipped
		local stroke = card.button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Enabled = card.id == selected
		end
	end
end

-- AN-03 : disposition en px du détail, sans recouvrement ; défilement si nécessaire.
local function layoutDetail()
	if detail == nil then
		return
	end
	local size = detail.AbsoluteSize
	local rects = Layout.fightersDetail(size.X, size.Y, C)
	local function put(instance: any, r: any)
		instance.AnchorPoint = Vector2.zero
		instance.Position = UDim2.fromOffset(r.left, r.top)
		instance.Size = UDim2.fromOffset(r.right - r.left, r.bottom - r.top)
	end
	put(parts.portrait, rects.portrait)
	put(parts.name, rects.name)
	put(parts.nickname, rects.nickname)
	put(parts.meta, rects.meta)
	put(parts.description, rects.description)
	put(parts.list, rects.list)
	put(equipButton, rects.equip)
	for _, row in parts.list:GetChildren() do
		if row:IsA("Frame") then
			row.Size = UDim2.new(1, 0, 0, rects.rowHeight)
		end
	end
	detail.CanvasSize = UDim2.fromOffset(0, rects.contentHeight)
end

local function showDetail(id: string?)
	selected = id
	refreshCards()
	if id == nil then
		detail.Visible = false
		emptyState.Visible = true
		Kit.setText(emptyState.Text, "fighters.select_hint")
		return
	end
	detail.Visible = true
	emptyState.Visible = false
	local active = statusOf(id) == C.FighterActiveStatus
	parts.portrait.Image = Kit.image(C.Icons.PortraitPrefix .. id)
	Kit.setText(parts.name, Kit.S.fighterKey(id, "name"))
	if active then
		Kit.setText(parts.nickname, Kit.S.fighterKey(id, "nickname"))
		Kit.setTextFn(parts.meta, function()
			return Kit.S.get("fighters.archetype")
				.. Kit.F.Separator
				.. Kit.S.get(Kit.S.fighterKey(id, "archetype"))
				.. Kit.F.Separator
				.. Kit.S.get("fighters.difficulty")
				.. Kit.F.Separator
				.. stars(difficultyOf(id))
		end)
		Kit.setText(parts.description, Kit.S.fighterKey(id, "description"))
	else
		Kit.clearText(parts.nickname)
		Kit.clearText(parts.meta)
		Kit.setText(parts.description, "fighters.locked_soon")
	end
	parts.list.Visible = active
	for _, row in parts.list:GetChildren() do
		if row:IsA("Frame") then
			local slot = row.Name
			row.Icon.Image = Kit.image(C.Icons.FighterSlotPrefix .. id .. "_" .. slot)
			row.KeyTag.Visible = not Kit.isTouch()
			Kit.setText(row.KeyTag, Kit.F.KeyTag, { key = Kit.F.KeyNames[slot] })
			Kit.setTextFn(row.Text, function()
				return Kit.S.get(slotKey(id, slot, "name")) .. Kit.F.Separator .. Kit.S.get(slotKey(id, slot, "desc"))
			end)
		end
	end
	layoutDetail()
	refreshEquip()
end

local function equip()
	local id = selected
	if id == nil or busy or not equipButton.Active then
		return
	end
	busy = true
	local finish = Kit.busy(equipButton, "fighters.equipping")
	Requests.fighter(id, function(ok: boolean, reason: string?)
		busy = false
		finish()
		if ok then
			UIState.toast("fighters.equip_success", { name = Kit.S.get(Kit.S.fighterKey(id, "name")) })
			UIState.closeMenu(MENU)
			return
		end
		local swap = Kit.player:GetAttribute(A.SwapReadyAt)
		local args = { s = if type(swap) == "number" then math.max(math.ceil(swap - Kit.now()), 0) else 0 }
		if reason == "timeout" then
			UIState.toast("common.request_timeout")
		elseif reason and Kit.S.has("fighters." .. reason) then
			UIState.toast("fighters." .. reason, args)
		else
			UIState.toast("common.error_generic")
		end
		refreshEquip()
	end)
end

local function buildCard(id: string, order: number): Card
	local button = Kit.new("ImageButton", {
		Name = id,
		LayoutOrder = order,
		BackgroundColor3 = Kit.color("Track"),
		BorderSizePixel = 0,
	})
	Kit.corner(button, 0, C.CornerPx)
	Kit.new("UIStroke", { Color = Kit.color("Accent"), Thickness = C.FocusRingPx, Enabled = false, Parent = button })
	button.SelectionImageObject = Kit.focusRing()
	local active = statusOf(id) == C.FighterActiveStatus
	local portrait = Kit.imageLabel(button, "Portrait", FC.Card.Portrait, "Placeholder")
	portrait.Image = Kit.image(C.Icons.PortraitPrefix .. id)
	Kit.label(button, "Name", FC.Card.Name, Kit.S.fighterKey(id, "name"), nil, { bold = true })
	local starRow = Kit.new("Frame", { Name = "Stars", BackgroundTransparency = 1 })
	Kit.place(starRow, FC.Card.Stars)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Parent = starRow,
	})
	for _ = 1, difficultyOf(id) do
		Kit.new("ImageLabel", {
			BackgroundTransparency = 1,
			Image = Kit.icon("Star"),
			Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Parent = starRow,
		})
	end
	starRow.Parent = button
	local tag = Kit.label(button, "EquippedTag", FC.Card.Equipped, "fighters.equipped", nil, { bold = true })
	tag.TextColor3 = Kit.color("Accent")
	tag.Visible = false
	if not active then
		Kit.imageLabel(button, "Lock", FC.Card.Lock, "Lock")
		portrait.ImageTransparency = C.Transparency.Disabled
		button.BackgroundTransparency = C.Transparency.Disabled
	end
	button.Activated:Connect(function()
		showDetail(id)
	end)
	button.Parent = grid
	return { id = id, button = button, tag = tag }
end

local function layoutGrid()
	if grid == nil then
		return
	end
	local cell = Layout.fightersGrid(grid.AbsoluteSize.X, C)
	gridLayout.CellSize = UDim2.fromOffset(cell.cellW, cell.cellH)
	gridLayout.CellPadding = UDim2.fromOffset(cell.gap, cell.gap)
end

local function build()
	menu = Kit.menu("FightersMenu", "fighters.title")
	grid = Kit.new("ScrollingFrame", {
		Name = "Grid",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = C.ScrollBarPx,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	})
	Kit.place(grid, FC.Grid)
	gridLayout = Kit.new("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	grid.Parent = menu.root
	grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutGrid)

	detail = Kit.new("ScrollingFrame", {
		Name = "Detail",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = C.ScrollBarPx,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(),
	})
	Kit.place(detail, FC.Detail)
	detail.Parent = menu.root
	local text = { Z = C.ZIndex.Text, MaxText = FC.MaxText }
	parts.portrait = Kit.imageLabel(detail, "Portrait", { Z = C.ZIndex.Text }, "Placeholder")
	parts.name = Kit.label(detail, "Name", text, nil, nil, { bold = true, align = Enum.TextXAlignment.Left })
	parts.nickname = Kit.label(detail, "Nickname", text, nil, nil, {
		secondary = true,
		align = Enum.TextXAlignment.Left,
	})
	parts.meta = Kit.label(detail, "Meta", text, nil, nil, { align = Enum.TextXAlignment.Left })
	parts.description = Kit.label(detail, "Description", text, nil, nil, {
		secondary = true,
		align = Enum.TextXAlignment.Left,
	})
	local list = Kit.new("Frame", { Name = "AbilityList", BackgroundTransparency = 1, Parent = detail })
	Kit.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	parts.list = list
	for order, slot in FC.Slots do
		local row = Kit.new("Frame", { Name = slot, LayoutOrder = order, BackgroundTransparency = 1, Parent = list })
		Kit.new("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			ZIndex = C.ZIndex.Text,
			Parent = row,
		})
		local keyTag = Kit.label(row, "KeyTag", { AP = { 0, 0 }, Pos = { 0, 0 }, Size = { 1, 1 }, YY = true }, nil)
		keyTag.Position = UDim2.fromScale(1, 0)
		local label = Kit.label(row, "Text", { AP = { 1, 0 }, Pos = { 1, 0 }, Size = { 1, 1 }, MaxText = FC.MaxText })
		label.TextXAlignment = Enum.TextXAlignment.Left
		-- icône (h) + touche (h) à gauche, texte à droite
		row:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local h = row.AbsoluteSize.Y
			keyTag.Position = UDim2.fromOffset(h + C.MarginPx, 0)
			label.Size = UDim2.new(1, -(h + h + C.MarginPx + C.MarginPx), 1, 0)
		end)
	end
	equipButton =
		Kit.button(detail, "EquipButton", { Z = C.ZIndex.Text, MaxText = FC.MaxText }, "fighters.equip", "accent")
	equipButton.Activated:Connect(equip)
	detail:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutDetail)

	emptyState = Kit.new("Frame", { Name = "EmptyState", BackgroundTransparency = 1, Visible = false })
	Kit.place(emptyState, FC.Detail)
	Kit.imageLabel(emptyState, "Icon", { AP = { C.Half, 0 }, Pos = { C.Half, 0 }, Size = { 1, 1 }, YY = true }, "Info")
	local emptyText =
		Kit.label(emptyState, "Text", { AP = { C.Half, 0 }, Pos = { C.Half, C.Half }, Size = { 1, C.Half } })
	emptyText.Name = "Text"
	emptyState.Parent = menu.root
	emptyState:FindFirstChild("Icon").Size = UDim2.fromOffset(C.SpinnerPx, C.SpinnerPx)

	local ids = roster()
	for order, id in ids do
		table.insert(cards, buildCard(id, order))
	end
	local anyActive = false
	for _, id in ids do
		if statusOf(id) == C.FighterActiveStatus then
			anyActive = true
		end
	end
	if not anyActive then
		-- §3.4 « Vide » : aucun combattant actif.
		grid.Visible = false
		detail.Visible = false
		emptyState.Visible = true
		Kit.setText(emptyText, "fighters.empty")
	end
	menu.close.Activated:Connect(function()
		UIState.closeMenu(MENU)
	end)
	layoutGrid()
end

function FightersMenuController.Init()
	UIState.registerMenu(MENU, {
		open = function()
			if menu == nil then
				local ok = pcall(build)
				if not ok then
					UIState.toast("fighters.error_load") -- §3.4 « Erreur » : configuration illisible
					return
				end
			end
			menu.show()
			local equipped = equippedId()
			if grid.Visible then
				showDetail(equipped)
			end
			for _, card in cards do
				if card.id == equipped then
					Kit.focus(card.button)
				end
			end
		end,
		close = function()
			if menu then
				menu.hide()
			end
		end,
	})
end

function FightersMenuController.Start()
	local function refresh()
		if UIState.currentMenu() == MENU then
			refreshCards()
			refreshEquip()
		end
	end
	Kit.player:GetAttributeChangedSignal(A.FighterId):Connect(refresh)
	Kit.player:GetAttributeChangedSignal(A.SwapReadyAt):Connect(refresh)
	UIState.onContextChanged(function(context: string?)
		-- RG-NAV-02 : en match, le menu se ferme.
		if context == C.Contexts.Match and UIState.currentMenu() == MENU then
			UIState.closeMenu(MENU)
		end
		refresh()
	end)
end

return FightersMenuController
