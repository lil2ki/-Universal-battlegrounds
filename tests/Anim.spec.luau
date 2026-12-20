--!strict
-- Critère 4 de T-014 : repli PH-A quand le contenu est vide, durée conservée, arrêt propre.
local AnimationPlayer = require("../src/client/Animation/AnimationPlayer")

-- Horloge et planificateur simulés.
local function newClock()
	local clock = { time = 0, pending = {} :: { any }, nextId = 0 }
	local scheduler = {
		now = function()
			return clock.time
		end,
		delay = function(seconds: number, fn: () -> ())
			clock.nextId += 1
			local token = { id = clock.nextId, at = clock.time + seconds, fn = fn, live = true }
			table.insert(clock.pending, token)
			return token
		end,
		cancel = function(token: any)
			token.live = false
		end,
	}
	function clock.advance(seconds: number)
		local target = clock.time + seconds
		while true do
			local best = nil
			for _, token in clock.pending do
				if token.live and token.at <= target and (best == nil or token.at < best.at) then
					best = token
				end
			end
			if best == nil then
				break
			end
			clock.time = best.at
			best.live = false
			best.fn()
		end
		clock.time = target
	end
	return clock, scheduler
end

-- Piste simulée.
local function newTrack(length: number)
	local track: any = { Length = length, Speed = 1, played = false, stopped = false, markerHandlers = {} }
	local stoppedHandlers: { () -> () } = {}
	track.Stopped = {
		Connect = function(_, fn: () -> ())
			table.insert(stoppedHandlers, fn)
			return {
				Disconnect = function() end,
			}
		end,
	}
	function track:GetMarkerReachedSignal(name: string)
		return {
			Connect = function(_, fn: () -> ())
				self.markerHandlers[name] = fn
				return { Disconnect = function() end }
			end,
		}
	end
	function track:Play(fade: number?, _weight: number?, speed: number?)
		self.played = true
		self.Speed = speed or 1
		self.fade = fade
	end
	function track:AdjustSpeed(speed: number)
		self.Speed = speed
	end
	function track:Stop(fade: number?)
		self.stopped = true
		self.stopFade = fade
		for _, fn in stoppedHandlers do
			fn()
		end
	end
	return track
end

local function newHumanoid(track: any?)
	return {
		FindFirstChildOfClass = function(_, className: string)
			if className ~= "Animator" or track == nil then
				return nil
			end
			return {
				LoadAnimation = function(_, _animation: any)
					return track
				end,
			}
		end,
	}
end

local function newPlayer(content: { [string]: string })
	local clock, scheduler = newClock()
	local player = AnimationPlayer.new({
		assets = {
			get = function(id: string)
				return content[id] or ""
			end,
			has = function(id: string)
				return content[id] ~= nil
			end,
		},
		createAnimation = function(c: string)
			return { AnimationId = c }
		end,
		scheduler = scheduler,
	})
	return player, clock
end

return function(t)
	t.test("repli PH-A : id sans contenu, durée conservée et fin émise", function()
		local player, clock = newPlayer({ UB_Anim_Placeholder_Default = "" })
		local humanoid = newHumanoid(newTrack(1))
		local ended: { boolean } = {}
		local handle = player:play(humanoid, "UB_Anim_Inconnu_Default", {
			duration = 0.35,
			onEnd = function(completed)
				table.insert(ended, completed)
			end,
		})
		t.eq(handle.placeholder, true)
		t.eq(handle.isPlaying(), true)
		clock.advance(0.34)
		t.eq(#ended, 0, "pas fini avant la durée")
		clock.advance(0.02)
		t.eq(#ended, 1)
		t.eq(ended[1], true, "fin naturelle")
		t.eq(handle.isPlaying(), false)
	end)

	t.test("repli PH-A : id connu mais contenu vide (non publié)", function()
		local player, clock = newPlayer({ UB_Anim_RubberBrawlerM1_Hit1 = "" })
		local humanoid = newHumanoid(newTrack(1))
		local done = false
		local handle = player:play(humanoid, "UB_Anim_RubberBrawlerM1_Hit1", {
			duration = 0.35,
			onEnd = function()
				done = true
			end,
		})
		t.eq(handle.placeholder, true)
		clock.advance(0.35)
		t.eq(done, true)
	end)

	t.test("repli PH-A : Animator absent", function()
		local player = newPlayer({ UB_Anim_X_Y = "content" })
		local handle = player:play(newHumanoid(nil), "UB_Anim_X_Y", { duration = 1 })
		t.eq(handle.placeholder, true)
	end)

	t.test("repli PH-A : chargement refusé (pcall)", function()
		local player = newPlayer({ UB_Anim_X_Y = "content" })
		local humanoid = {
			FindFirstChildOfClass = function()
				return {
					LoadAnimation = function()
						error("refusé")
					end,
				}
			end,
		}
		t.eq(player:play(humanoid, "UB_Anim_X_Y", { duration = 1 }).placeholder, true)
	end)

	t.test("marqueurs simulés aux instants de la configuration, dans l'ordre", function()
		local player, clock = newPlayer({})
		local order: { string } = {}
		player:play(newHumanoid(nil), "UB_Anim_A_B", {
			duration = 0.35,
			markerTimes = { Impact = 0.1, RecoveryEnd = 0.2 },
			onMarker = {
				RecoveryEnd = function()
					table.insert(order, "RecoveryEnd")
				end,
				Impact = function()
					table.insert(order, "Impact")
				end,
			},
		})
		clock.advance(0.15)
		t.eq(table.concat(order, ","), "Impact")
		clock.advance(0.1)
		t.eq(table.concat(order, ","), "Impact,RecoveryEnd")
	end)

	t.test("arrêt propre : onEnd(false), plus aucun évènement ensuite", function()
		local player, clock = newPlayer({})
		local humanoid = newHumanoid(nil)
		local results: { boolean } = {}
		local markers = 0
		player:play(humanoid, "UB_Anim_A_B", {
			duration = 1,
			markerTimes = { Impact = 0.5 },
			onMarker = {
				Impact = function()
					markers += 1
				end,
			},
			onEnd = function(completed)
				table.insert(results, completed)
			end,
		})
		clock.advance(0.2)
		player:stop(humanoid, "UB_Anim_A_B")
		clock.advance(2)
		t.eq(#results, 1)
		t.eq(results[1], false)
		t.eq(markers, 0)
		player:stop(humanoid, "UB_Anim_A_B") -- double arrêt sans effet
		t.eq(#results, 1)
	end)

	t.test("stop sans id arrête toutes les animations du humanoid", function()
		local player, clock = newPlayer({})
		local humanoid = newHumanoid(nil)
		local count = 0
		local function onEnd()
			count += 1
		end
		player:play(humanoid, "UB_Anim_A_B", { duration = 1, onEnd = onEnd })
		player:play(humanoid, "UB_Anim_C_D", { duration = 1, onEnd = onEnd })
		player:stop(humanoid)
		clock.advance(2)
		t.eq(count, 2)
	end)

	t.test("relancer le même id arrête le précédent", function()
		local player = newPlayer({})
		local humanoid = newHumanoid(nil)
		local first: { boolean } = {}
		player:play(humanoid, "UB_Anim_A_B", {
			duration = 1,
			onEnd = function(c)
				table.insert(first, c)
			end,
		})
		player:play(humanoid, "UB_Anim_A_B", { duration = 1 })
		t.eq(first[1], false)
	end)

	t.test("hit-stop : pause et reprise prolongent la durée du repli", function()
		local player, clock = newPlayer({})
		local humanoid = newHumanoid(nil)
		local done = false
		player:play(humanoid, "UB_Anim_A_B", {
			duration = 0.5,
			onEnd = function()
				done = true
			end,
		})
		clock.advance(0.3)
		player:setPaused(humanoid, true)
		clock.advance(1)
		t.eq(done, false, "figé")
		player:setPaused(humanoid, false)
		clock.advance(0.19)
		t.eq(done, false)
		clock.advance(0.02)
		t.eq(done, true)
	end)

	t.test("clip réel : vitesse alignée sur la durée de l'action, marqueur relayé", function()
		local track = newTrack(0.7)
		local player = newPlayer({ UB_Anim_RubberBrawlerM1_Hit1 = "content" })
		local hit = 0
		local handle = player:play(newHumanoid(track), "UB_Anim_RubberBrawlerM1_Hit1", {
			duration = 0.35,
			onMarker = {
				Impact = function()
					hit += 1
				end,
			},
		})
		t.eq(handle.placeholder, false)
		t.eq(track.played, true)
		t.ok(math.abs(track.Speed - 2) < 1e-9, "vitesse = longueur / durée")
		track.markerHandlers.Impact()
		t.eq(hit, 1)
	end)

	t.test("clip réel : arrêt déclenche onEnd(false) ; fin naturelle onEnd(true)", function()
		local results: { boolean } = {}
		local track = newTrack(0.35)
		local player = newPlayer({ UB_Anim_A_B = "content" })
		local humanoid = newHumanoid(track)
		local handle = player:play(humanoid, "UB_Anim_A_B", {
			onEnd = function(c)
				table.insert(results, c)
			end,
		})
		handle.stop(0)
		t.eq(track.stopped, true)
		t.eq(results[1], false)
		local track2 = newTrack(0.35)
		local humanoid2 = newHumanoid(track2)
		player:play(humanoid2, "UB_Anim_A_B", {
			onEnd = function(c)
				table.insert(results, c)
			end,
		})
		track2:Stop(0) -- fin naturelle simulée (pas passée par handle.stop)
		t.eq(results[2], true)
	end)

	t.test("clip réel en boucle : pas d'ajustement de vitesse, pause et reprise", function()
		local track = newTrack(0.15)
		local player = newPlayer({ UB_Anim_A_B = "content" })
		local humanoid = newHumanoid(track)
		player:play(humanoid, "UB_Anim_A_B", { looped = true, duration = 5 })
		t.eq(track.Speed, 1)
		player:setPaused(humanoid, true)
		t.eq(track.Speed, 0)
		player:setPaused(humanoid, false)
		t.eq(track.Speed, 1)
	end)
end
