--!strict
-- EndController : E-12 cérémonie MVP et E-13 écran de fin de partie dans UB_EndGui (T-012 ; alpha-ux.md §3.12,
-- §3.13 ; FON-MVP-002, FON-NAV-009, MQ-10, MQ-11 ; CA-MVP-002-2, CA-NAV-009-2, RG-MVP-06, RG-NAV-12, PO-03).
-- Entrées : MatchEvent MvpStart, Results, Forfeit, ReturnToHub ; attribut UB_MatchId. Sortie : Remote MvpSkip
-- { matchId } (« Passer », visible à startAt + Config.Mvp.Ceremony.SkipAfter en horloge serveur ; le serveur
-- revérifie, MatchFlow.skip). Machine à états et calculs : EndModel (pure, tests/UIEnd).
-- Motifs UIState Mvp.Reason et End.Reason : HUD, hub et bloc tactile masqués (RG-NAV-12).
-- Caméra de la cérémonie : pilotée par MatchController (P-5 de T-011) ; ce contrôleur n'y touche pas.
-- Retour au hub : décidé par le serveur (fin de Flow.EndScreenDuration). Le contrat n'a pas de requête de retour
-- anticipé (Net/Remotes) : avant le retour du serveur, « Retour au hub » passe à l'état « en cours » ; après une fin
-- anticipée (fin forcée, S-02 de T-011), il ferme l'écran.
-- Un seul RenderStepped pendant la cérémonie et l'écran de fin (chronologie, décompte du retour), coupé ensuite.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local UIState = require("./UIState")
local EndModel = require("./EndModel")
local Observe = require("./Observe")
local Requests = require("./Requests")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConfigFolder = Shared:WaitForChild("Config")
local PvpConfig = require(ConfigFolder:WaitForChild("Pvp")) :: any
local MvpConfig = require(ConfigFolder:WaitForChild("Mvp")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local EndController = {}

local C = Kit.C
local M = C.Mvp
local E = C.End
local A = C.Attributes
local X, Y = C.Axis.X, C.Axis.Y
local LEFT = Enum.TextXAlignment.Left

local ctx = { ui = C, pvp = PvpConfig, mvp = MvpConfig, localUserId = Kit.player.UserId }
local state = EndModel.new()
local gui: any = nil
local ui: { [string]: any } = {}
local frame: RBXScriptConnection? = nil
local last: { [string]: any } = {}
local stopBusy: (() -> ())? = nil
local stopSpinner: (() -> ())? = nil
local builtResults: any = nil
local builtNarrow: boolean? = nil
local skeleton = false
local formulaShown = false

local render: () -> ()

local function stopFrame()
	if frame then
		frame:Disconnect()
		frame = nil
	end
end

local function startFrame()
	if frame == nil then
		frame = RunService.RenderStepped:Connect(function()
			render()
		end)
	end
end

-- E-12 -----------------------------------------------------------------------------------------------------------

local function letterbox(parent: Instance, name: string, spec: any): any
	local bar = Kit.new("Frame", { Name = name, BackgroundColor3 = Kit.color("Black"), BorderSizePixel = 0 })
	Kit.place(bar, spec)
	bar.Parent = parent
	return bar
end

-- §3.12 : une bande noire entre par un tween de LetterboxTween depuis l'extérieur de l'écran (side = -1 en haut,
-- 1 en bas).
local function slide(bar: any, spec: any, side: number)
	bar.Position = UDim2.fromScale(spec.Pos[X], spec.Pos[Y] + side * spec.Size[Y])
	Kit.tween(bar, M.LetterboxTween, { Position = UDim2.fromScale(spec.Pos[X], spec.Pos[Y]) })
end

local function onSkip()
	local accepted, matchId = EndModel.skip(state, Kit.now(), ctx)
	if accepted then
		-- Requests.skipMvp : MvpSkip { matchId } par Net/Client (débit et schéma revérifiés par le serveur).
		Requests.skipMvp(matchId or Kit.player:GetAttribute(A.MatchId))
	end
	render()
end

-- E-13 : tableau -------------------------------------------------------------------------------------------------

local function clearTable()
	for _, child in ui.table:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	builtResults = nil
	builtNarrow = nil
	skeleton = false
end

local function line(order: number, height: number, name: string): any
	local frameLine = Kit.new("Frame", {
		Name = name,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, height),
	})
	frameLine.Parent = ui.table
	return frameLine
end

local function cellSpec(column: any): any
	return {
		AP = { 0, 0 },
		Pos = { column.x, 0 },
		Size = { column.w, 1 },
		Z = C.ZIndex.Text,
		MaxText = E.CellMaxText,
	}
end

local function withText(spec: any): any
	local out = table.clone(spec)
	out.MaxText = E.CellMaxText
	return out
end

-- §3.13 « Chargement » : lignes squelettes.
local function buildSkeleton()
	clearTable()
	skeleton = true
	for order = 1, E.SkeletonRows do
		local bar = line(order, E.Row, "Skeleton")
		bar.BackgroundTransparency = 0
		bar.BackgroundColor3 = Kit.color("Skeleton")
		Kit.corner(bar, 0, C.CornerPx)
	end
end

-- Cellule du nom : couronne + end.mvp_tag pour le MVP ; variante étroite : colonnes empilées sous le nom.
local function buildNameCell(parent: any, column: any, cells: any, layout: any)
	local cell = Kit.new("Frame", { Name = column.field, BackgroundTransparency = 1 })
	Kit.place(cell, { AP = { 0, 0 }, Pos = { column.x, 0 }, Size = { column.w, 1 } })
	cell.Parent = parent
	if cells.isMvp then
		Kit.imageLabel(cell, "Crown", E.NameCrown, "Crown")
	end
	local function nameText(): string
		if cells.isMvp then
			return tostring(cells.name) .. Kit.F.Separator .. Kit.S.get("end.mvp_tag")
		end
		return tostring(cells.name)
	end
	local labels = {}
	if layout.narrow and #layout.stacked > 0 then
		local top = Kit.label(cell, "Name", withText(E.NameTop), nil, nil, { bold = true, align = LEFT })
		Kit.setTextFn(top, nameText)
		local sub = Kit.label(cell, "Detail", withText(E.NameSub), nil, nil, { secondary = true, align = LEFT })
		Kit.setTextFn(sub, function()
			local parts = {}
			for _, stacked in layout.stacked do
				local value = tostring(cells[stacked.Field])
				table.insert(parts, Kit.S.format(Kit.F.Prefix, { a = Kit.S.get(stacked.Key), b = value }))
			end
			return table.concat(parts, Kit.F.Separator)
		end)
		labels = { top, sub }
	else
		local label = Kit.label(cell, "Name", withText(E.NameText), nil, nil, { bold = true, align = LEFT })
		Kit.setTextFn(label, nameText)
		labels = { label }
	end
	if cells.isLocal then
		for _, label in labels do
			label.TextColor3 = Kit.color("AccentText")
		end
	end
end

local function buildRow(order: number, cells: any, layout: any)
	local row = line(order, E.Row, "PlayerRow")
	Kit.new("UISizeConstraint", { MinSize = Vector2.new(0, E.RowMin), Parent = row })
	if cells.isLocal then
		-- §3.13 : ligne du joueur local en accent.
		row.BackgroundTransparency = 0
		row.BackgroundColor3 = Kit.color("Accent")
		Kit.corner(row, 0, C.CornerPx)
	end
	for _, column in layout.columns do
		if column.field == E.Columns[1].Field then
			buildNameCell(row, column, cells, layout)
		else
			local label = Kit.label(row, column.field, cellSpec(column))
			if column.field == "fighterId" then
				Kit.setText(label, EndModel.fighterKey(cells.fighterId, Kit.S))
			else
				Kit.setText(label, Kit.F.NumberLine, { n = cells[column.field] })
			end
			if cells.isLocal then
				label.TextColor3 = Kit.color("AccentText")
			end
		end
	end
end

-- Poids de la formule : entiers tels quels, décimaux avec le séparateur de la langue (strings.md règle 6).
local function formulaText(args: { [string]: number }): string
	local shown = {}
	for name, value in args do
		shown[name] = if math.floor(value) == value then tostring(value) else Kit.S.formatNumber(value, C.Hud.Decimals)
	end
	return Kit.S.format("end.mvp_formula", shown)
end

-- MvpDetail : 1v1 (règle « Winner ») => end.mvp_rule_1v1 ; autres modes (vague B) => bouton end.mvp_detail qui
-- affiche end.mvp_formula avec les poids de Results.mvpWeights (RG-MVP-05, CA-NAV-009-1).
local function buildDetail(order: number, results: any)
	local row = line(order, E.MvpDetailRow, "MvpDetail")
	if EndModel.winnerRule(results, ctx) then
		Kit.label(row, "Rule", E.MvpDetailText, "end.mvp_rule_1v1", nil, { secondary = true, align = LEFT })
		return
	end
	local args = EndModel.formulaArgs(results.mvpWeights)
	local button = Kit.button(row, "DetailButton", E.MvpDetailText, "end.mvp_detail")
	if args == nil then
		button.Visible = false
		return
	end
	local formula = args :: { [string]: number }
	button.Activated:Connect(function()
		formulaShown = not formulaShown
		if formulaShown then
			Kit.setTextFn(button, function()
				return formulaText(formula)
			end)
		else
			Kit.setText(button, "end.mvp_detail")
		end
	end)
end

local function buildTable(results: any)
	clearTable()
	local layout = EndModel.columns(ui.table.AbsoluteSize.X, C)
	builtResults = results
	builtNarrow = layout.narrow
	formulaShown = false
	local order = 1
	local header = line(order, E.HeaderRow, "HeaderRow")
	for _, column in layout.columns do
		Kit.label(header, column.field, cellSpec(column), column.key, nil, { secondary = true, bold = true })
	end
	local placeholder = Kit.S.get("common.placeholder_value")
	for _, cells in EndModel.rows(results, ctx, placeholder) do
		order += 1
		buildRow(order, cells, layout)
	end
	order += 1
	buildDetail(order, results)
end

-- §3.13 mobile : sous NarrowTablePx, reconstruction en 2 niveaux (signal AbsoluteSize, pas de boucle).
local function onTableResized()
	if builtResults ~= nil and EndModel.columns(ui.table.AbsoluteSize.X, C).narrow ~= builtNarrow then
		buildTable(builtResults)
	end
end

local function onReturn()
	EndModel.pressReturn(state)
	render()
end

-- Rendu -----------------------------------------------------------------------------------------------------------

local function renderRewards(results: any)
	local view = EndModel.rewards(results, C)
	ui.rewards.Visible = view.visible
	if view.visible then
		Kit.setTextIfChanged(ui.rewardsXp, "end.xp", { n = view.xp })
		Kit.setTextIfChanged(ui.rewardsShards, "end.shards", { n = view.shards })
		Kit.setTextIfChanged(ui.rewardNote, view.noteKey)
	end
end

local function resetEnd()
	if builtResults ~= nil or skeleton then
		clearTable()
	end
	if stopSpinner then
		stopSpinner()
		stopSpinner = nil
	end
	if stopBusy then
		stopBusy()
		stopBusy = nil
	end
	ui.rewards.Visible = false
	ui.status.Visible = false
end

local function renderEnd(view: any)
	-- Bandeau : connu avant Results (« Chargement ») ou donné par Results ; entrée en échelle 1,3 -> 1.
	ui.result.Visible = view.resultKey ~= nil
	if view.resultKey ~= last.resultKey or not last.endVisible then
		Kit.setTextIfChanged(ui.result, view.resultKey)
		if view.resultKey ~= nil then
			ui.resultScale.Scale = E.ResultScaleFrom
			Kit.tween(ui.resultScale, E.ResultTween, { Scale = 1 })
		end
	end
	-- Chargement : spinner si le bandeau n'est pas connu ; erreur après ResultsTimeout.
	local spinnerOn = view.loading and not view.error and view.resultKey == nil
	if spinnerOn and stopSpinner == nil then
		local _, stop = Kit.spinner(ui.safeEnd, E.LoadingSpinner)
		stopSpinner = stop
	elseif not spinnerOn and stopSpinner ~= nil then
		(stopSpinner :: () -> ())()
		stopSpinner = nil
	end
	local statusKey = if view.error then "end.results_error" elseif spinnerOn then "end.results_loading" else nil
	ui.status.Visible = statusKey ~= nil
	Kit.setTextIfChanged(ui.status, statusKey)
	-- Tableau : squelettes pendant le chargement, puis les lignes après BannerFirst.
	if view.table then
		if state.results ~= builtResults then
			buildTable(state.results)
		end
	elseif view.loading and not skeleton then
		buildSkeleton()
	end
	ui.table.Visible = view.table or skeleton
	if view.table then
		renderRewards(state.results)
	else
		ui.rewards.Visible = false
	end
	-- Retour automatique (CA-NAV-009-2) et bouton.
	ui.autoReturn.Visible = view.autoReturn ~= nil
	if view.autoReturn ~= nil then
		Kit.setTextIfChanged(ui.autoReturn, "end.auto_return", { s = view.autoReturn })
	end
	if view.returnWaiting and stopBusy == nil then
		stopBusy = Kit.busy(ui.returnButton, "common.please_wait")
	elseif not view.returnWaiting and stopBusy ~= nil then
		(stopBusy :: () -> ())()
		stopBusy = nil
	end
end

render = function()
	if gui == nil then
		return
	end
	local now = Kit.now()
	EndModel.tick(state, now, ctx)
	local view = EndModel.view(state, now, ctx)
	UIState.setReason(M.Reason, view.mvpReason)
	UIState.setReason(E.Reason, view.endReason)
	gui.Enabled = view.mvpReason or view.endReason

	-- E-12 : bandes noires, bandeau MVP (BannerDuration), « Passer » après SkipAfter.
	ui.mvp.Visible = view.letterbox
	if view.letterbox and not last.letterbox then
		slide(ui.top, M.LetterboxTop, -1)
		slide(ui.bottom, M.LetterboxBottom, 1)
	end
	ui.banner.Visible = view.banner
	local mvp = state.mvp
	if view.banner and mvp ~= nil then
		local args = EndModel.bannerArgs(mvp, Observe.nameOf(mvp.userId), Kit.S)
		Kit.setTextIfChanged(ui.bannerText, "mvp.banner", args)
	end
	ui.skip.Visible = view.skip
	if view.skip and not last.skip then
		Kit.focus(ui.skip) -- §3.12 : focus sur « Passer » dès qu'il apparaît
	end

	-- E-13.
	ui.finish.Visible = view.endVisible
	if view.endVisible then
		if not last.endVisible then
			Kit.focus(ui.returnButton) -- §3.13 : focus par défaut
		end
		renderEnd(view)
	elseif last.endVisible then
		resetEnd()
	end

	last = view
	if view.timed then
		startFrame()
	else
		stopFrame()
	end
end

local function build()
	gui = Kit.screenGui("UB_EndGui")

	-- E-12
	local mvp = Kit.new("Frame", {
		Name = "Mvp",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = gui,
	})
	ui.mvp = mvp
	ui.top = letterbox(mvp, "LetterboxTop", M.LetterboxTop)
	ui.bottom = letterbox(mvp, "LetterboxBottom", M.LetterboxBottom)
	local safe = Kit.safeArea(gui)
	safe.Parent = mvp
	local banner = Kit.new("Frame", { Name = "MvpBanner", BackgroundTransparency = 1, Visible = false })
	Kit.place(banner, M.Banner)
	Kit.imageLabel(banner, "Background", M.BannerImage, "BannerMvp")
	Kit.imageLabel(banner, "Crown", M.BannerCrown, "Crown")
	ui.bannerText = Kit.label(banner, "Text", M.BannerText, nil, nil, { bold = true })
	banner.Parent = safe
	ui.banner = banner
	ui.skip = Kit.button(safe, "SkipButton", M.Skip, "mvp.skip")
	ui.skip.Visible = false
	ui.skip.Activated:Connect(onSkip)

	-- E-13
	local finish = Kit.new("Frame", {
		Name = "End",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = gui,
	})
	ui.finish = finish
	Kit.backdrop(finish)
	local safeEnd = Kit.safeArea(gui)
	safeEnd.Parent = finish
	ui.safeEnd = safeEnd
	ui.result = Kit.label(safeEnd, "ResultBanner", E.Result, nil, nil, { bold = true })
	ui.result.Visible = false
	ui.resultScale = Kit.new("UIScale", { Scale = 1, Parent = ui.result })
	ui.table = Kit.panel(safeEnd, "ScoreTable", E.Table)
	ui.table.Visible = false
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, C.MarginPx),
		Parent = ui.table,
	})
	ui.status = Kit.label(safeEnd, "Status", E.LoadingText, nil, nil, { secondary = true })
	ui.status.Visible = false
	local rewards = Kit.panel(safeEnd, "Rewards", E.Rewards)
	rewards.Visible = false
	Kit.label(rewards, "Title", E.RewardsTitle, "end.rewards", nil, { bold = true, align = LEFT })
	ui.rewardsXp = Kit.label(rewards, "Xp", E.RewardsXp, nil, nil, { align = LEFT })
	ui.rewardsShards = Kit.label(rewards, "Shards", E.RewardsShards, nil, nil, { align = LEFT })
	ui.rewardNote = Kit.label(rewards, "RewardNote", E.RewardNote, nil, nil, { secondary = true, align = LEFT })
	ui.rewards = rewards
	ui.returnButton = Kit.button(safeEnd, "ReturnButton", E.Return, "end.return", "accent")
	ui.returnButton.Activated:Connect(onReturn)
	ui.autoReturn = Kit.label(safeEnd, "AutoReturn", E.AutoReturn, nil, nil, {
		secondary = true,
		align = Enum.TextXAlignment.Right,
	})
	ui.autoReturn.Visible = false
	ui.table:GetPropertyChangedSignal("AbsoluteSize"):Connect(onTableResized)
end

function EndController.Start()
	build()
	Observe.player(A.MatchId, function(value: any)
		EndModel.onMatchId(state, value, Kit.now(), ctx)
		render()
	end)
	render()

	-- Événements serveur en dernier : NetClient.on attend la réplication des Remotes.
	NetClient.on("MatchEvent", function(payload: any)
		EndModel.onEvent(state, payload, Kit.now(), ctx)
		render()
	end)
end

return EndController
