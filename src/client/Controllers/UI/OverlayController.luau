--!strict
-- OverlayController : UB_OverlayGui (T-012). E-07 : bannière de file et grand décompte (alpha-ux.md §3.7 ; FON-PVP-002,
-- CA-PVP-002-2). E-08 : chargement d'arène, préparation « 3, 2, 1, COMBAT ! », annonces de fin de round, forfait
-- (§3.8 ; FON-PVP-003, FON-PVP-005, CA-PVP-003-2, RG-PVP-08). Logique : OverlayModel (pure, tests/UIOverlay).
-- Entrées : UB_Context (UIState), UB_DiscId et UB_MatchId (Player), attributs du disque du joueur (UB_State, UB_Count,
-- UB_Max, UB_CountdownEnd, UB_QueuePos ; ils font foi, RC-07), MatchEvent (CountdownStarted, CountdownCancelled,
-- ArenaWait, Launch, Prep, RoundStart, RoundEnd, Forfeit, MvpStart, Results, ReturnToHub).
-- Un seul RenderStepped tant qu'un décompte, une annonce ou le chargement est en cours ; coupé ensuite.
-- Préparation : drapeau UIState Arena.PrepFlag (bloc tactile à 0,5 et sans effet, TouchController).
-- Toasts : queue.countdown_cancelled (MatchEvent), common.error_generic (retiré ou match non créé) ; disc.full,
-- queue.not_ready et queue.long_wait arrivent par Notify (ToastController), sans doublon ici (I-2 de T-011).
-- Le score (RoundInfo) et le fil des KO restent dans HudController (E-09).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = require("./Kit")
local UIState = require("./UIState")
local OverlayModel = require("./OverlayModel")
local Observe = require("./Observe")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PvpConfig = require(Shared:WaitForChild("Config"):WaitForChild("Pvp")) :: any
local NetClient = require(Shared:WaitForChild("Net"):WaitForChild("Client")) :: any

local OverlayController = {}

local C = Kit.C
local D = C.Discs
local AR = C.Arena
local A = C.Attributes
local DISC_ATTRIBUTES = { A.DiscMode, A.DiscState, A.DiscCount, A.DiscMax, A.DiscCountdownEnd, A.DiscQueuePos }

local ctx = { ui = C, pvp = PvpConfig, localUserId = Kit.player.UserId, nameOf = Observe.nameOf }
local state = OverlayModel.new()
local gui: any = nil
local ui: { [string]: any } = {}
local frame: RBXScriptConnection? = nil
local discId: string? = nil
local disc: Instance? = nil
local discConnection: RBXScriptConnection? = nil
local lastDigit: number? = nil
local stopSpinner: (() -> ())? = nil

local function toast(keys: { string })
	for _, key in keys do
		UIState.toast(key)
	end
end

local function discAttrs(): { [string]: any }?
	if disc == nil or disc.Parent == nil then
		return nil
	end
	local out = {}
	for _, name in DISC_ATTRIBUTES do
		out[name] = (disc :: Instance):GetAttribute(name)
	end
	return out
end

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

-- Panneau de bannière (fond de panneau) sous une étiquette déjà placée.
local function bannerStyle(label: any)
	label.BackgroundColor3 = Kit.color("Panel")
	label.BackgroundTransparency = C.Transparency.Panel
	Kit.corner(label, 0, C.CornerPx)
end

render = function()
	if gui == nil then
		return
	end
	local now = Kit.now()
	toast(OverlayModel.tick(state, now, ctx))

	-- E-07 : bannière de file et grand décompte.
	local placeholder = Kit.S.get("common.placeholder_value")
	local queue = OverlayModel.queueView(UIState.getContext(), discAttrs(), now, state, C, placeholder)
	ui.queue.Visible = queue.visible
	if queue.visible then
		Kit.setTextIfChanged(ui.queueText, queue.key, queue.args)
	end
	local digit = queue.countdown
	ui.countdown.Visible = digit ~= nil
	if digit ~= nil then
		Kit.setTextIfChanged(ui.countdown, Kit.F.NumberLine, { n = digit })
		if OverlayModel.pulse(lastDigit, digit) then
			ui.countdownScale.Scale = D.PulseScale
			Kit.tween(ui.countdownScale, D.PulseTween, { Scale = 1 })
		end
	end
	lastDigit = digit

	-- E-08.
	local view = OverlayModel.view(state, now)
	ui.loading.Visible = view.loading
	if view.loading and stopSpinner == nil then
		local _, stop = Kit.spinner(ui.loading, AR.LoadingSpinner)
		stopSpinner = stop
	elseif not view.loading and stopSpinner ~= nil then
		(stopSpinner :: () -> ())()
		stopSpinner = nil
	end
	if view.fight then
		Kit.setTextIfChanged(ui.prep, "match.fight")
		ui.prep.Visible = true
	elseif view.prepDigit ~= nil then
		Kit.setTextIfChanged(ui.prep, Kit.F.NumberLine, { n = view.prepDigit })
		ui.prep.Visible = true
	else
		ui.prep.Visible = false
	end
	local step = view.banner
	ui.round.Visible = step ~= nil
	if step ~= nil then
		Kit.setTextIfChanged(ui.round, step.key, step.args)
	end
	ui.forfeit.Visible = view.forfeit
	UIState.setFlag(AR.PrepFlag, view.prep)

	if view.timed or digit ~= nil then
		startFrame()
	else
		stopFrame()
	end
end

-- Disque du joueur (UB_DiscId) : attributs suivis par signal (AttributeChanged), pas de lecture en boucle.
local function bindDisc()
	if discConnection then
		discConnection:Disconnect()
		discConnection = nil
	end
	disc = nil
	if discId ~= nil then
		for _, model in CollectionService:GetTagged(D.Tag) do
			if model.Name == discId then
				disc = model
				break
			end
		end
	end
	if disc ~= nil then
		discConnection = (disc :: Instance).AttributeChanged:Connect(function()
			OverlayModel.onDisc(state, discAttrs(), C)
			render()
		end)
	end
	OverlayModel.onDisc(state, discAttrs(), C)
	render()
end

local function build()
	gui = Kit.screenGui("UB_OverlayGui")

	local banner = Kit.panel(gui, "QueueBanner", D.Banner)
	banner.Visible = false
	ui.queue = banner
	ui.queueText = Kit.label(banner, "Text", D.BannerText, nil, nil, { bold = true })
	Kit.label(banner, "QueueHint", D.Hint, "queue.leave_hint", nil, { secondary = true })

	ui.countdown = Kit.label(gui, "CountdownBig", D.Countdown, nil, nil, { bold = true })
	ui.countdown.Visible = false
	ui.countdownScale = Kit.new("UIScale", { Scale = 1, Parent = ui.countdown })

	local loading = Kit.panel(gui, "ArenaLoading", AR.Loading)
	loading.Visible = false
	Kit.label(loading, "Text", AR.LoadingText, "match.loading_arena", nil, { align = Enum.TextXAlignment.Left })
	ui.loading = loading

	ui.prep = Kit.label(gui, "PrepCount", AR.Prep, nil, nil, { bold = true })
	ui.prep.Visible = false
	ui.round = Kit.label(gui, "RoundBanner", AR.RoundBanner, nil, nil, { bold = true })
	bannerStyle(ui.round)
	ui.round.Visible = false
	ui.forfeit = Kit.label(gui, "ForfeitBanner", AR.ForfeitBanner, "match.opponent_left", nil, { bold = true })
	bannerStyle(ui.forfeit)
	ui.forfeit.Visible = false
end

function OverlayController.Start()
	build()
	UIState.onContextChanged(function(context: string?)
		OverlayModel.onContext(state, context, C)
		render()
	end)
	Observe.player(A.DiscId, function(value: any)
		discId = if type(value) == "string" and value ~= "" then value else nil
		bindDisc()
	end)
	CollectionService:GetInstanceAddedSignal(D.Tag):Connect(function(model: Instance)
		if discId ~= nil and model.Name == discId then
			bindDisc() -- disque arrivé après l'inscription (streaming)
		end
	end)
	Observe.player(A.MatchId, function(value: any)
		toast(OverlayModel.onMatchId(state, value))
		render()
	end)
	render()

	-- Événements serveur en dernier : NetClient.on attend la réplication des Remotes.
	NetClient.on("MatchEvent", function(payload: any)
		toast(OverlayModel.onEvent(state, payload, Kit.now(), ctx))
		render()
	end)
end

return OverlayController
