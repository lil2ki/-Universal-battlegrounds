--!strict
-- SupporterMenuController : E-06 Pass Supporter, contenu réduit A-04 (alpha-ux.md §3.6, FON-SHP-003).
-- Prix lu par MarketplaceService:GetProductInfo (jamais en dur, RG-NAV-08) ; passId lu dans Config.UI.Supporter.
-- Achat : PromptGamePassPurchase ; succès affiché seulement à UB_IsSupporter = true (le serveur vérifie avec
-- UserOwnsGamePassAsync) ; 10 s sans confirmation : supporter.confirm_delayed. Déjà possédé : supporter.owned.

local MarketplaceService = game:GetService("MarketplaceService")

local Kit = require("./Kit")
local UIState = require("./UIState")

local SupporterMenuController = {}

local C = Kit.C
local SP = C.Supporter
local A = C.Attributes
local MENU = "Supporter"

local menu: any = nil
local buy: any = nil
local retry: any = nil
local state = "idle" -- idle | loading | ready | error | pending | owned
local price: number? = nil

local function owned(): boolean
	return Kit.player:GetAttribute(A.IsSupporter) == true
end

local function render()
	if buy == nil then
		return
	end
	retry.Visible = state == "error"
	local active = state == "ready"
	buy.Active = active
	buy.AutoButtonColor = active
	if state == "owned" then
		Kit.setText(buy, "supporter.owned")
	elseif state == "pending" then
		Kit.setText(buy, "supporter.pending")
	elseif state == "error" then
		Kit.setText(buy, "supporter.price_unavailable")
	elseif state == "ready" then
		Kit.setTextFn(buy, function()
			return Kit.S.format("supporter.buy", { price = Kit.S.format(Kit.F.Price, { n = price }) })
		end)
	else
		Kit.setText(buy, "common.loading")
	end
end

local function loadPrice()
	if owned() then
		state = "owned"
		render()
		return
	end
	state = "loading"
	render()
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(SP.PassId, Enum.InfoType.GamePass)
		end)
		if owned() then
			state = "owned"
		elseif ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
			price = info.PriceInRobux
			state = "ready"
		else
			state = "error"
		end
		render()
	end)
end

local function build()
	menu = Kit.menu("SupporterMenu", "supporter.title", SP.Panel, SP.Title, SP.Close)
	local root = menu.root
	Kit.imageLabel(root, "Preview", SP.Preview, "SupporterPreview")
	Kit.label(root, "Body", SP.Body, "supporter.body")
	local benefits = Kit.new("Frame", { Name = "Benefits", BackgroundTransparency = 1 })
	Kit.place(benefits, SP.Benefits)
	Kit.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = benefits })
	for order, key in { "supporter.benefit_title", "supporter.benefit_aura" } do
		local row = Kit.new("Frame", {
			Name = "Benefit" .. order,
			LayoutOrder = order,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, C.Half),
			Parent = benefits,
		})
		Kit.imageLabel(row, "Check", { AP = { 0, 0 }, Pos = { 0, 0 }, Size = { 1, 1 }, YY = true }, "Check")
		local label = Kit.label(
			row,
			"Text",
			{ AP = { 1, 0 }, Pos = { 1, 0 }, Size = { 1, 1 }, MaxText = SP.Benefits.MaxText },
			key
		)
		label.TextXAlignment = Enum.TextXAlignment.Left
		row:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			label.Size = UDim2.new(1, -(row.AbsoluteSize.Y + C.MarginPx), 1, 0)
		end)
	end
	benefits.Parent = root
	Kit.label(root, "Fairness", SP.Fairness, "supporter.no_advantage", nil, { secondary = true })
	buy = Kit.button(root, "BuyButton", SP.Buy, "common.loading", "accent")
	retry = Kit.button(buy, "RetryButton", SP.Retry, "common.retry", "secondary")
	retry.Visible = false
	buy.Activated:Connect(function()
		if state ~= "ready" then
			return
		end
		pcall(function()
			MarketplaceService:PromptGamePassPurchase(Kit.player, SP.PassId)
		end)
	end)
	retry.Activated:Connect(loadPrice)
	menu.close.Activated:Connect(function()
		UIState.closeMenu(MENU)
	end)
end

function SupporterMenuController.Init()
	UIState.registerMenu(MENU, {
		open = function()
			if menu == nil then
				build()
			end
			menu.show()
			if state ~= "pending" then
				loadPrice()
			end
			Kit.focus(buy)
		end,
		close = function()
			if menu then
				menu.hide()
			end
		end,
	})
end

function SupporterMenuController.Start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			if player ~= Kit.player or passId ~= SP.PassId then
				return
			end
			if not purchased then
				if state == "ready" then
					render() -- §3.6 point 3 : retour à l'état initial, sans message
				end
				return
			end
			if owned() then
				state = "owned"
				UIState.toast("supporter.thanks")
				render()
				return
			end
			state = "pending"
			render()
			task.delay(SP.ConfirmWait, function()
				if state == "pending" and not owned() then
					UIState.toast("supporter.confirm_delayed")
				end
			end)
		end
	)
	Kit.player:GetAttributeChangedSignal(A.IsSupporter):Connect(function()
		if owned() then
			if state == "pending" then
				UIState.toast("supporter.thanks")
			end
			state = "owned"
			render()
		end
	end)
end

return SupporterMenuController
