--!strict
-- DashKeyController : E-02 choix de la touche de dash (alpha-ux.md §3.2, D-13). Après E-01, si `settings.dashKey`
-- est absent du profil : écran de choix au clavier ; sur mobile ou manette, E est enregistrée d'office.
-- Touches E / Q du clavier = raccourcis. La touche est appliquée localement tout de suite (Input/Preferences) ;
-- envoi SettingsUpdate { DashKey } ; succès : toast dashkey.saved ; refus ou délai : toast settings.save_error.

local UserInputService = game:GetService("UserInputService")

local Kit = require("./Kit")
local UIState = require("./UIState")
local HudModel = require("./HudModel")
local Requests = require("./Requests")
local LoadingController = require("./LoadingController")
local Actions = require("../../Input/Actions")
local Preferences = require("../../Input/Preferences")
local ProfileController = require("../Profile/ProfileController") :: any

local DashKeyController = {}

local C = Kit.C
local D = C.DashKey
local REASON = "DashKey"
local REMOTE_KEY = "DashKey" -- Profile/Settings.Rules

local function save(key: string, toast: boolean)
	Preferences.set("dashKey", key)
	Requests.settings({ { key = REMOTE_KEY, value = key } }, function(ok: boolean)
		if toast then
			UIState.toast(if ok then "dashkey.saved" else "settings.save_error", { key = key })
		end
	end)
end

local function showModal()
	local gui = Kit.screenGui("UB_ModalGui")
	local root = Kit.new("Frame", { Name = "DashKey", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	Kit.backdrop(root, C.Transparency.Dim)
	local safe = Kit.safeArea(gui)
	safe.Parent = root
	local panel = Kit.panel(safe, "Panel", D.Panel)
	Kit.label(panel, "Title", D.Title, "dashkey.title", nil, { bold = true })
	Kit.label(panel, "Body", D.Body, "dashkey.body", nil, { secondary = true })
	local options = {}
	for _, key in C.DashKeys do
		local spec = if key == "Q" then D.OptionQ else D.OptionE
		local suffix = string.lower(key)
		local button = Kit.button(panel, "Option" .. key, spec, nil, "secondary")
		Kit.label(button, "Key", D.OptionKey, "dashkey.option_" .. suffix, nil, { bold = true })
		Kit.label(button, "Hint", D.OptionHint, "dashkey.option_" .. suffix .. "_hint", nil, { secondary = true })
		options[key] = button
	end
	root.Parent = gui
	gui.Enabled = true
	Actions.setBlocked(REASON, true)
	UIState.setReason(REASON, true)
	Kit.focus(options[D.Default])

	local chosen = false
	local keyConnection: RBXScriptConnection? = nil
	local function choose(key: string)
		if chosen then
			return
		end
		chosen = true
		if keyConnection then
			keyConnection:Disconnect()
		end
		local finish = Kit.busy(options[key], "common.please_wait")
		Preferences.set("dashKey", key)
		Requests.settings({ { key = REMOTE_KEY, value = key } }, function(ok: boolean)
			finish()
			UIState.toast(if ok then "dashkey.saved" else "settings.save_error", { key = key })
			root:Destroy()
			gui.Enabled = false
			Actions.setBlocked(REASON, false)
			UIState.setReason(REASON, false)
		end)
	end
	for key, button in options do
		button.Activated:Connect(function()
			choose(key)
		end)
	end
	keyConnection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		for _, key in C.DashKeys do
			if input.KeyCode == (Enum.KeyCode :: any)[key] then
				choose(key)
			end
		end
	end)
end

local function decide(view: any)
	local current = if type(view) == "table" and type(view.settings) == "table" then view.settings.dashKey else nil
	local plan = HudModel.dashKeyPlan(Kit.profile(), current, C)
	if plan == "ask" then
		showModal()
	elseif plan == "default" then
		save(D.Default, false)
	end
end

function DashKeyController.Start()
	LoadingController.onFinished(function()
		local view = ProfileController.get()
		if view ~= nil then
			decide(view)
			return
		end
		local unsubscribe: (() -> ())? = nil
		unsubscribe = ProfileController.onChanged(function(nextView: any)
			if unsubscribe then
				unsubscribe()
				unsubscribe = nil
				decide(nextView)
			end
		end)
	end)
end

return DashKeyController
