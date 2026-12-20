--!strict
-- Lecteur d'animations côté client (T-014, FON-CHR-001, ENF-VIS-002).
-- L'animation SUIT le gameplay : elle ne décide jamais d'un impact ni d'un dégât (serveur, AG-04).
-- Les marqueurs servent aux VFX et aux sons seulement.
--
-- Contenu absent (id sans identifiant publié, Animator manquant, chargement refusé) : repli PH-A
-- (alpha-assets.md §0) = pose R6 par défaut, durée de l'action conservée, marqueurs et fin émis par minuterie.
-- Les durées, priorités et instants de marqueurs viennent de l'appelant (valeurs Config), jamais d'ici.
-- Les dépendances sont injectées : le module est testable sous Lune. Branchement réel : Runtime.luau.

export type Scheduler = {
	delay: (seconds: number, fn: () -> ()) -> any,
	cancel: (token: any) -> (),
	now: () -> number,
}

export type Deps = {
	assets: { get: (id: string) -> string, has: (id: string) -> boolean },
	createAnimation: (content: string) -> any,
	scheduler: Scheduler,
}

export type Options = {
	duration: number?, -- secondes : durée de l'action (Config). Ajuste la vitesse du clip réel ; durée du repli PH-A
	looped: boolean?,
	priority: any?, -- Enum.AnimationPriority
	fadeTime: number?, -- nil : valeur par défaut de Roblox
	weight: number?,
	speed: number?,
	markerTimes: { [string]: number }?, -- instants (s) des marqueurs, utilisés seulement pour le repli PH-A
	onMarker: { [string]: () -> () }?,
	onEnd: ((completed: boolean) -> ())?,
}

export type Handle = {
	animId: string,
	placeholder: boolean,
	isPlaying: () -> boolean,
	stop: (fadeTime: number?) -> (),
	pause: () -> (), -- hit-stop : fige le clip ou la minuterie
	resume: () -> (),
}

local AnimationPlayer = {}
AnimationPlayer.__index = AnimationPlayer

export type Player = typeof(setmetatable(
	{} :: {
		deps: Deps,
		active: { [any]: { [string]: Handle } },
	},
	AnimationPlayer
))

function AnimationPlayer.new(deps: Deps): Player
	return setmetatable({ deps = deps, active = setmetatable({}, { __mode = "k" }) }, AnimationPlayer)
end

local function sortedMarkers(options: Options, duration: number): { { time: number, fn: () -> () } }
	local list = {}
	local callbacks = options.onMarker
	local times = options.markerTimes
	if callbacks and times then
		for name, fn in callbacks do
			local at = times[name]
			if at ~= nil then
				table.insert(list, { time = math.clamp(at, 0, duration), fn = fn })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.time < b.time
	end)
	return list
end

function AnimationPlayer._placeholder(self: Player, animId: string, options: Options, finish: (boolean) -> ()): Handle
	local scheduler = self.deps.scheduler
	local duration = math.max(options.duration or 0, 0)
	local looped = options.looped == true
	local over = false
	local events: { { time: number, fn: () -> (), fired: boolean?, token: any? } } = {}
	for _, marker in sortedMarkers(options, duration) do
		table.insert(events, { time = marker.time, fn = marker.fn })
	end
	if not looped then
		table.insert(events, {
			time = duration,
			fn = function()
				over = true
				finish(true)
			end,
		})
	end
	local elapsed, startedAt, running = 0, scheduler.now(), true

	local function disarm()
		for _, event in events do
			if event.token ~= nil then
				scheduler.cancel(event.token)
				event.token = nil
			end
		end
	end
	local function arm()
		startedAt = scheduler.now()
		for _, event in events do
			if not event.fired then
				event.token = scheduler.delay(math.max(event.time - elapsed, 0), function()
					event.token = nil
					event.fired = true
					event.fn()
				end)
			end
		end
	end
	arm()

	return {
		animId = animId,
		placeholder = true,
		isPlaying = function()
			return not over
		end,
		stop = function()
			over = true
			disarm()
			finish(false)
		end,
		pause = function()
			if running and not over then
				running = false
				elapsed += scheduler.now() - startedAt
				disarm()
			end
		end,
		resume = function()
			if not running and not over then
				running = true
				arm()
			end
		end,
	}
end

function AnimationPlayer._real(
	_self: Player,
	animId: string,
	track: any,
	options: Options,
	finish: (boolean) -> ()
): (Handle, { any })
	local looped = options.looped
	if looped ~= nil then
		track.Looped = looped
	end
	if options.priority ~= nil then
		track.Priority = options.priority
	end
	local connections = {}
	if options.onMarker then
		for name, fn in options.onMarker do
			table.insert(connections, track:GetMarkerReachedSignal(name):Connect(fn))
		end
	end
	local manualStop, over = false, false
	table.insert(
		connections,
		track.Stopped:Connect(function()
			over = true
			finish(not manualStop)
		end)
	)
	-- Aligne la durée du clip sur la durée de l'action : l'animation suit le gameplay, pas l'inverse.
	local speed = options.speed or 1
	local duration = options.duration
	if duration ~= nil and duration > 0 and track.Length > 0 and not (looped == true) then
		speed *= track.Length / duration
	end
	track:Play(options.fadeTime, options.weight, speed)
	local pausedSpeed = speed
	return {
		animId = animId,
		placeholder = false,
		isPlaying = function()
			return not over
		end,
		stop = function(fadeTime: number?)
			manualStop = true
			track:Stop(fadeTime or options.fadeTime)
		end,
		pause = function()
			if not over then
				pausedSpeed = track.Speed
				track:AdjustSpeed(0)
			end
		end,
		resume = function()
			if not over then
				track:AdjustSpeed(pausedSpeed)
			end
		end,
	},
		connections
end

function AnimationPlayer.play(self: Player, humanoid: any, animId: string, options: Options?): Handle
	local opts: Options = options or {}
	local perHumanoid = self.active[humanoid]
	if perHumanoid == nil then
		perHumanoid = {}
		self.active[humanoid] = perHumanoid
	end
	local registry = perHumanoid :: { [string]: Handle }
	local previous = registry[animId]
	if previous ~= nil then
		previous.stop(opts.fadeTime) -- même id relancé : le précédent est arrêté proprement
	end

	local connections: { any } = {}
	local handle: Handle? = nil
	local finished = false
	local function finish(completed: boolean)
		if finished then
			return
		end
		finished = true
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
		if registry[animId] == handle then
			registry[animId] = nil
		end
		if opts.onEnd then
			opts.onEnd(completed)
		end
	end

	local track: any = nil
	local animator = if humanoid ~= nil then humanoid:FindFirstChildOfClass("Animator") else nil
	local content = if self.deps.assets.has(animId) then self.deps.assets.get(animId) else ""
	if animator ~= nil and content ~= "" then
		local loaded, result = pcall(function()
			return animator:LoadAnimation(self.deps.createAnimation(content))
		end)
		if loaded then
			track = result
		end
	end

	local created: Handle
	if track ~= nil then
		created, connections = self:_real(animId, track, opts, finish)
	else
		created = self:_placeholder(animId, opts, finish)
	end
	handle = created
	if not finished then
		registry[animId] = created
	end
	return created
end

-- Arrête une animation (animId) ou toutes celles du humanoid (animId nil).
function AnimationPlayer.stop(self: Player, humanoid: any, animId: string?, fadeTime: number?)
	local registry = self.active[humanoid]
	if registry == nil then
		return
	end
	if animId ~= nil then
		local handle = registry[animId]
		if handle ~= nil then
			handle.stop(fadeTime)
		end
		return
	end
	local snapshot = {}
	for _, handle in registry do
		table.insert(snapshot, handle)
	end
	for _, handle in snapshot do
		handle.stop(fadeTime)
	end
end

-- Hit-stop (alpha-gameplay.md, réactions, point 7) : met en pause toutes les animations d'un humanoid.
function AnimationPlayer.setPaused(self: Player, humanoid: any, paused: boolean)
	local registry = self.active[humanoid]
	if registry == nil then
		return
	end
	for _, handle in registry do
		if paused then
			handle.pause()
		else
			handle.resume()
		end
	end
end

return AnimationPlayer
