--!strict
-- Critère 4 de T-016 : repli PH-S0 / PH-S1, boucles arrêtées, catégorie de volume appliquée, polyphonie.
local AudioConfig = require("../src/shared/Config/Audio")
local AudioPlayer = require("../src/client/Audio/AudioPlayer")

local HIT = "UB_Sfx_CommonHit_Heavy"
local LIGHT = "UB_Sfx_CommonHit_Light"
local WALL = "UB_Sfx_CommonWallImpact_Default"
local WHIFF = "UB_Sfx_CommonWhiff_Default"
local ULT = "UB_Sfx_RubberBrawlerColossusFist_Inflate"
local LOOP = "UB_Sfx_VoidSorcererPullOrb_Hum"
local BLIP = AudioConfig.Placeholder.Blip
local TICK = "UB_Sfx_MatchCountdown_Tick"
local STEP = AudioConfig.Polyphony.DefaultMinInterval + AudioConfig.Polyphony.DefaultMinInterval -- marge flottante

-- Contenus simulés : table id -> contenu ("" ou absent = non publié).
local function newRig(content: { [string]: string }, distances: { [any]: number }?)
	local rig = { time = 0, created = {} :: { any }, volumes = {} :: { [string]: number }, pending = {} :: { any } }
	local deps = {
		config = AudioConfig,
		assets = {
			get = function(id: string)
				return content[id] or ""
			end,
			has = function(id: string)
				return content[id] ~= nil
			end,
		},
		createSound = function(spec: any)
			local sound = { spec = spec, playing = false, destroyed = false, endedFn = nil :: (() -> ())? }
			table.insert(rig.created, sound)
			return {
				play = function()
					sound.playing = true
				end,
				stop = function()
					sound.playing = false
				end,
				destroy = function()
					sound.destroyed = true
				end,
				onEnded = function(fn: () -> ())
					sound.endedFn = fn
					return function()
						sound.endedFn = nil
					end
				end,
			}
		end,
		applyGroupVolume = function(group: string, volume: number)
			rig.volumes[group] = volume
		end,
		scheduler = {
			now = function()
				return rig.time
			end,
			delay = function(seconds: number, fn: () -> ())
				local token = { at = rig.time + seconds, fn = fn, live = true }
				table.insert(rig.pending, token)
				return token
			end,
			cancel = function(token: any)
				token.live = false
			end,
		},
		distanceTo = function(target: any)
			return if distances ~= nil then distances[target] else nil
		end,
	}
	rig.player = AudioPlayer.new(deps)
	function rig.advance(seconds: number)
		rig.time += seconds
		for _, token in rig.pending do
			if token.live and token.at <= rig.time then
				token.live = false
				token.fn()
			end
		end
	end
	return rig
end

return function(t)
	t.test("son publié : joué avec le contenu, le groupe et le volume de Config", function()
		local rig = newRig({ [HIT] = "content://hit" })
		local handle = rig.player:play(HIT, nil, nil)
		t.ok(handle.audible and not handle.placeholder)
		t.eq(#rig.created, 1)
		local spec = rig.created[1].spec
		t.eq(spec.content, "content://hit")
		t.eq(spec.group, "Sfx")
		t.eq(spec.volume, AudioConfig.Sounds[HIT].Volume)
		t.ok(rig.created[1].playing)
	end)

	t.test("PH-S0 : repli silence, aucun Sound créé", function()
		local rig = newRig({})
		local handle = rig.player:play(WHIFF, nil, nil)
		t.ok(handle.placeholder)
		t.ok(not handle.audible)
		t.eq(#rig.created, 0)
	end)

	t.test("PH-S1 : Blip publié joué avec la hauteur du son", function()
		local rig = newRig({ [BLIP] = "content://blip" })
		local handle = rig.player:play(ULT, nil, nil)
		t.ok(handle.placeholder and handle.audible)
		t.eq(rig.created[1].spec.content, "content://blip")
		t.eq(rig.created[1].spec.pitch, AudioConfig.Sounds[ULT].BlipPitch)
	end)

	t.test("PH-S1 : Blip non publié, le repli effectif est le silence", function()
		local rig = newRig({ [BLIP] = "" })
		local handle = rig.player:play(ULT, nil, nil)
		t.ok(not handle.audible)
		t.eq(#rig.created, 0)
	end)

	t.test("repli vers un autre son : WallImpact joue CommonHit_Heavy, volume de WallImpact", function()
		local rig = newRig({ [HIT] = "content://hit" })
		local handle = rig.player:play(WALL, nil, nil)
		t.ok(handle.placeholder and handle.audible)
		t.eq(rig.created[1].spec.content, "content://hit")
		t.eq(rig.created[1].spec.volume, AudioConfig.Sounds[WALL].Volume)
	end)

	t.test("repli en chaîne : autre son non publié puis Blip", function()
		local rig = newRig({ [BLIP] = "content://blip" })
		local handle = rig.player:play(WALL, nil, nil)
		t.ok(handle.audible)
		t.eq(rig.created[1].spec.content, "content://blip")
		t.eq(rig.created[1].spec.pitch, AudioConfig.Sounds[WALL].BlipPitch)
	end)

	t.test("son inconnu : silence, pas d'erreur", function()
		local rig = newRig({})
		local handle = rig.player:play("UB_Sfx_Inconnu_Default", nil, nil)
		t.ok(not handle.audible)
	end)

	t.test("boucle : tourne jusqu'à stop, puis la voix est libérée", function()
		local rig = newRig({ [LOOP] = "content://hum" })
		local handle = rig.player:play(LOOP, nil, nil)
		t.ok(rig.created[1].spec.looped)
		rig.advance(AudioConfig.Polyphony.VoiceExpirySeconds * 4)
		t.ok(handle.isPlaying(), "une boucle n'expire pas")
		rig.player:stop(LOOP, nil)
		t.ok(not handle.isPlaying())
		t.ok(rig.created[1].destroyed and not rig.created[1].playing)
		t.eq(rig.player:activeVoices(), 0)
	end)

	t.test("boucle en repli silencieux : stop appelle onEnd(false)", function()
		local rig = newRig({})
		local ended: boolean? = nil
		local handle = rig.player:play(LOOP, nil, {
			onEnd = function(completed: boolean)
				ended = completed
			end,
		})
		t.ok(handle.isPlaying())
		handle.stop()
		t.eq(ended, false)
	end)

	t.test("fin naturelle : onEnd(true) et voix libérée", function()
		local rig = newRig({ [HIT] = "content://hit" })
		local ended: boolean? = nil
		rig.player:play(HIT, nil, {
			onEnd = function(completed: boolean)
				ended = completed
			end,
		})
		rig.created[1].endedFn()
		t.eq(ended, true)
		t.eq(rig.player:activeVoices(), 0)
	end)

	t.test("sécurité : une voix qui ne finit jamais est libérée après VoiceExpirySeconds", function()
		local rig = newRig({ [HIT] = "content://hit" })
		rig.player:play(HIT, nil, nil)
		rig.advance(AudioConfig.Polyphony.VoiceExpirySeconds + 1)
		t.eq(rig.player:activeVoices(), 0)
	end)

	t.test("catégorie de volume : bornée par Config et appliquée au SoundGroup", function()
		local rig = newRig({})
		t.eq(rig.player:setGroupVolume("Music", AudioConfig.VolumeMax + AudioConfig.VolumeMax), AudioConfig.VolumeMax)
		t.eq(rig.volumes.Music, AudioConfig.VolumeMax)
		t.eq(rig.player:setGroupVolume("Sfx", AudioConfig.VolumeMin - AudioConfig.VolumeMax), AudioConfig.VolumeMin)
		t.eq(rig.player:getGroupVolume("Sfx"), AudioConfig.VolumeMin)
		t.throws(function()
			rig.player:setGroupVolume("Inconnu", AudioConfig.VolumeMax)
		end)
	end)

	t.test("groupes : l'interface est dans Ui et jamais spatialisée", function()
		local rig = newRig({ [TICK] = "content://tick" })
		rig.player:play(TICK, "cible", nil)
		t.eq(rig.created[1].spec.group, "Ui")
		t.eq(rig.created[1].spec.target, nil)
	end)

	t.test("son spatial : cible transmise, hors portée = pas de voix", function()
		local near, far = "proche", "loin"
		local rig = newRig(
			{ [HIT] = "content://hit" },
			{ [near] = AudioConfig.Spatial.RollOffMin, [far] = AudioConfig.Spatial.MaxDistance + 1 }
		)
		rig.player:play(HIT, near, nil)
		t.eq(rig.created[1].spec.target, near)
		rig.advance(AudioConfig.Polyphony.DefaultMinInterval + 1)
		local handle = rig.player:play(HIT, far, nil)
		t.ok(not handle.audible)
		t.eq(#rig.created, 1)
	end)

	t.test("anti-spam : MinInterval entre deux départs du même son", function()
		local rig = newRig({ [LIGHT] = "content://light" })
		rig.player:play(LIGHT, nil, nil)
		local second = rig.player:play(LIGHT, nil, nil)
		t.ok(not second.audible)
		rig.advance(AudioConfig.Sounds[LIGHT].MinInterval + AudioConfig.Sounds[LIGHT].MinInterval)
		t.ok(rig.player:play(LIGHT, nil, nil).audible)
	end)

	t.test("MaxPerSound : le plus ancien du même son est coupé", function()
		local rig = newRig({ [HIT] = "content://hit" })
		local max = AudioConfig.Sounds[HIT].MaxPerSound
		for _ = 1, max + 1 do
			rig.advance(STEP)
			rig.player:play(HIT, nil, nil)
		end
		t.eq(rig.player:activeVoices(), max)
		t.ok(rig.created[1].destroyed)
	end)

	t.test("polyphonie : le total ne dépasse jamais MaxVoices ; une alerte coupe un son mineur", function()
		local content: { [string]: string } = { [ULT] = "content://ult" }
		local ids = {}
		for id, definition in AudioConfig.Sounds do
			if definition.Group == "Sfx" and definition.Priority == "OtherAction" and not definition.Loop then
				content[id] = "content://" .. id
				table.insert(ids, id)
			end
		end
		local rig = newRig(content)
		local started = 0
		for _, id in ids do
			for _ = 1, AudioConfig.Sounds[id].MaxPerSound or AudioConfig.Polyphony.DefaultMaxPerSound do
				rig.advance(STEP)
				rig.player:play(id, nil, nil)
				started += 1
				t.ok(rig.player:activeVoices() <= AudioConfig.Polyphony.MaxVoices)
			end
		end
		t.ok(started > AudioConfig.Polyphony.MaxVoices, "le test doit dépasser la limite")
		t.eq(rig.player:activeVoices(), AudioConfig.Polyphony.MaxVoices)
		-- Une alerte d'ultime (UltWarning) passe toujours : elle remplace une voix de priorité inférieure.
		local alert = rig.player:play(ULT, nil, nil)
		t.ok(alert.audible and alert.isPlaying())
		t.eq(rig.player:activeVoices(), AudioConfig.Polyphony.MaxVoices)
	end)

	t.test(
		"polyphonie : un son moins prioritaire est refusé quand le groupe est plein de voix plus importantes",
		function()
			local content: { [string]: string } = {}
			local ids = {}
			for id, definition in AudioConfig.Sounds do
				if definition.Group == "Sfx" and not definition.Loop then
					content[id] = "content://" .. id
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			local rig = newRig(content)
			local limit = AudioConfig.Polyphony.MaxVoicesPerGroup.Sfx
			for _, id in ids do
				for _ = 1, AudioConfig.Sounds[id].MaxPerSound or AudioConfig.Polyphony.DefaultMaxPerSound do
					rig.advance(STEP)
					rig.player:play(id, nil, { priority = "UltWarning" })
				end
			end
			t.eq(rig.player:activeVoices(), limit)
			rig.advance(STEP)
			local refused = rig.player:play("UB_Sfx_CommonWhiff_Default", nil, { priority = "Ambience" })
			t.ok(not refused.audible)
			t.eq(rig.player:activeVoices(), limit)
		end
	)

	t.test("stop par groupe : coupe seulement ce groupe", function()
		local rig = newRig({ [HIT] = "content://hit", [TICK] = "content://tick" })
		rig.player:play(HIT, nil, nil)
		rig.player:play(TICK, nil, nil)
		rig.player:stop(nil, "Ui")
		t.eq(rig.player:activeVoices(), 1)
		rig.player:stop(nil, nil)
		t.eq(rig.player:activeVoices(), 0)
	end)

	t.test("volume d'option : multiplicateur borné", function()
		local rig = newRig({ [HIT] = "content://hit" })
		rig.player:play(HIT, nil, { volume = AudioConfig.VolumeMax + AudioConfig.VolumeMax })
		t.eq(rig.created[1].spec.volume, AudioConfig.VolumeMax)
	end)
end
