--!strict
-- LoadingController : E-01 écran de chargement (alpha-ux.md §3.1, FON-NAV-001, MQ-01).
-- Étape 1 : préchargement de l'UI (ContentProvider:PreloadAsync, callback). Étape 2 : profil (ProfileSync reçu
-- ou attribut UB_ProfileReady). Passer visible à 10 s (CA-NAV-001-3) ; JOUER + départ auto 3 s ; à 15 s sans
-- profil : panneau d'erreur (n = tentative). Puis E-02 si besoin (DashKeyController). Fin : fondu et Destroy.

local ContentProvider = game:GetService("ContentProvider")

local Kit = require("./Kit")
local ProfileController = require("../Profile/ProfileController") :: any

local LoadingController = {}

local C = Kit.C
local L = C.Loading
local finishedListeners: { () -> () } = {}
local finished = false

-- Appelé quand l'écran de chargement est fermé (DashKeyController s'y abonne).
function LoadingController.onFinished(listener: () -> ())
	if finished then
		task.spawn(listener)
		return
	end
	table.insert(finishedListeners, listener)
end

function LoadingController.isFinished(): boolean
	return finished
end

local function preloadList(): { string }
	local list = {}
	for name, id in C.Icons do
		if type(id) == "string" and not string.find(name, "Prefix") then
			local content = Kit.image(id)
			if content ~= "" and table.find(list, content) == nil then
				table.insert(list, content)
			end
		end
	end
	return list
end

function LoadingController.Start()
	local gui = Kit.screenGui("UB_LoadingGui")
	gui.Enabled = true
	local canvas = Kit.new("CanvasGroup", {
		Name = "Canvas",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Kit.new("ImageLabel", {
		Name = "Background",
		AnchorPoint = Vector2.new(C.Half, C.Half),
		Position = UDim2.fromScale(C.Half, C.Half),
		Size = UDim2.fromScale(1, 1),
		Image = Kit.icon("LoadingBackground"),
		ScaleType = Enum.ScaleType.Crop,
		BackgroundColor3 = Kit.color("Backdrop"),
		ZIndex = C.ZIndex.Background,
		Parent = canvas,
	})
	local veil = Kit.backdrop(canvas)
	veil.ZIndex = C.ZIndex.Panel
	local safe = Kit.safeArea(gui)
	safe.Parent = canvas
	safe.ZIndex = C.ZIndex.Content

	Kit.imageLabel(safe, "Logo", L.Logo, "Logo")
	local stepLabel = Kit.label(safe, "StepLabel", L.Step, nil, nil, { align = Enum.TextXAlignment.Left })
	local percentLabel = Kit.label(safe, "PercentLabel", L.Percent, "loading.percent", { p = 0 })
	percentLabel.TextXAlignment = Enum.TextXAlignment.Right
	local _, fill = Kit.bar(safe, "ProgressTrack", L.Track, "Accent")
	fill.Size = UDim2.fromScale(0, 1)
	local tip = Kit.label(safe, "Tip", L.Tip, "loading.tip_" .. tostring(math.random(1, L.TipCount)), nil, {
		secondary = true,
	})
	tip.Name = "Tip"
	local play = Kit.button(safe, "PlayButton", L.Play, "loading.play", "accent")
	play.Visible = false
	local autoStart = Kit.label(play, "AutoStartLabel", L.AutoStart)
	local skip = Kit.button(safe, "SkipButton", L.Skip, "loading.skip", "secondary")
	skip.Visible = false
	local status = Kit.panel(safe, "StatusPanel", L.Status)
	status.Visible = false
	Kit.imageLabel(status, "Icon", L.StatusIcon, "Warning")
	local statusText = Kit.label(status, "Text", L.StatusText)

	local step = 1
	local assetsDone = false
	local profileDone = false
	local skipped = false
	local closing = false

	local function showStep()
		local stepKey = if step == 1 then "loading.step_assets" else "loading.step_profile"
		Kit.setTextFn(stepLabel, function()
			return Kit.S.format("loading.step_counter", { n = step }) .. Kit.F.Separator .. Kit.S.get(stepKey)
		end)
	end

	local function setProgress(p: number)
		Kit.setText(percentLabel, "loading.percent", { p = math.floor(p * C.Percent) })
		Kit.tween(fill, L.ProgressTween, { Size = UDim2.fromScale(p, 1) })
	end

	local function close()
		if closing then
			return
		end
		closing = true
		local tween = Kit.tween(canvas, L.FadeOut, { GroupTransparency = 1 })
		tween.Completed:Wait()
		gui:Destroy()
		finished = true
		for _, listener in finishedListeners do
			task.spawn(listener)
		end
	end

	local function checkReady()
		if not profileDone or not (assetsDone or skipped) or play.Visible then
			return
		end
		status.Visible = false
		skip.Visible = false
		play.Visible = true
		Kit.focus(play)
		task.spawn(function()
			for remaining = L.AutoStartSeconds, 1, -1 do
				if closing then
					return
				end
				Kit.setText(autoStart, "loading.auto_start", { s = remaining })
				task.wait(1)
			end
			close()
		end)
	end

	play.Activated:Connect(close)
	skip.Activated:Connect(function()
		-- RG-NAV-05 : Passer saute la fin de l'étape 1, mais n'entre pas avant le profil.
		skipped = true
		skip.Visible = false
		step = L.StepCount
		showStep()
		checkReady()
	end)

	local function onProfile()
		if profileDone then
			return
		end
		profileDone = true
		checkReady()
	end
	if ProfileController.get() ~= nil or Kit.player:GetAttribute("UB_ProfileReady") == true then
		onProfile()
	end
	ProfileController.onChanged(onProfile)
	Kit.player:GetAttributeChangedSignal("UB_ProfileReady"):Connect(function()
		if Kit.player:GetAttribute("UB_ProfileReady") == true then
			onProfile()
		end
	end)

	showStep()
	setProgress(0)
	task.delay(L.SkipAfter, function()
		if not assetsDone and not closing then
			skip.Visible = true
		end
	end)
	task.spawn(function()
		local attempt = 0
		while not profileDone and not closing do
			task.wait(L.ProfileWarnAfter)
			if profileDone or closing then
				break
			end
			attempt = math.min(attempt + 1, L.ProfileRetryMax)
			status.Visible = true
			Kit.setText(statusText, "loading.profile_retry", { n = attempt })
		end
	end)

	-- Étape 1 : ressources (erreurs ignorées, E2 ; liste vide = 100 %).
	local list = preloadList()
	local total = #list
	if total == 0 then
		setProgress(1)
	else
		local count = 0
		pcall(function()
			ContentProvider:PreloadAsync(list, function()
				count += 1
				setProgress(count / total)
			end)
		end)
		setProgress(1)
	end
	assetsDone = true
	if not skipped then
		step = L.StepCount
		showStep()
	end
	checkReady()
end

return LoadingController
