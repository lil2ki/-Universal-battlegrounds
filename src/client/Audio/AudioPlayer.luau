--!strict
-- Lecteur sonore client (T-016, FON-AUD-001, RG-AUD-01 / 02, ENF-ACC-001 / 004, CTR-PI-03).
-- Lecture par identifiant logique (UB_Sfx_*) : le contenu vient de Assets.get, jamais d'un identifiant en dur.
-- Contenu absent (son non publié) : repli de Config.Audio.Sounds[id].Fallback :
--   "silent" = PH-S0 (rien n'est joué) ; "blip" = PH-S1 (UB_Sfx_Placeholder_Blip, hauteur BlipPitch du son) ;
--   autre id = autre son (ex. UB_Sfx_CommonHit_Heavy), au plus Placeholder.MaxFallbackDepth renvois.
-- Blip n'est audible qu'une fois publié : avant, le repli effectif est le silence.
-- Anti-spam (RG-AUD-02) : MinInterval et MaxPerSound par son, MaxVoices par groupe et au total ; au-delà, on coupe
-- la voix la moins prioritaire puis la plus éloignée, ou on refuse le nouveau son s'il est moins important.
-- Toutes les valeurs viennent de Config.Audio. Dépendances injectées : testable sous Lune. Branchement : Runtime.luau.

export type Scheduler = {
	delay: (seconds: number, fn: () -> ()) -> any,
	cancel: (token: any) -> (),
	now: () -> number,
}

export type SoundSpec = {
	content: string,
	soundId: string,
	group: string, -- clé de Config.Audio.Groups
	volume: number,
	pitch: number,
	looped: boolean,
	target: any?, -- Instance ou position pour un son spatial ; nil = non spatial (interface, alertes)
	maxDistance: number,
	rollOffMin: number,
	rollOffMax: number,
}

export type SoundObject = {
	play: () -> (),
	stop: () -> (),
	destroy: () -> (),
	onEnded: (fn: () -> ()) -> () -> (), -- retourne la fonction de déconnexion
}

export type Deps = {
	config: any, -- Config.Audio
	assets: { get: (id: string) -> string, has: (id: string) -> boolean },
	createSound: (spec: SoundSpec) -> SoundObject,
	applyGroupVolume: (group: string, volume: number) -> (),
	scheduler: Scheduler,
	distanceTo: (target: any) -> number?, -- distance à l'auditeur ; nil si inconnue
}

export type Options = {
	volume: number?, -- multiplicateur (0 à 1) appliqué au volume du son
	pitch: number?, -- multiplicateur de hauteur
	priority: string?, -- clé de Config.Audio.Priority : remplace celle du son
	spatial: boolean?, -- false : jamais spatialisé même avec une cible (ex. alerte d'ultime sur soi)
	onEnd: ((completed: boolean) -> ())?,
}

export type Handle = {
	soundId: string,
	placeholder: boolean, -- vrai si un repli (blip, silence, autre son) remplace le son demandé
	audible: boolean, -- faux si rien n'est joué (silence, refusé par la polyphonie)
	isPlaying: () -> boolean,
	stop: () -> (),
}

type Voice = {
	soundId: string,
	group: string,
	priorityRank: number,
	distance: number,
	startedAt: number,
	sound: SoundObject,
	stop: (completed: boolean) -> (),
}

local AudioPlayer = {}
AudioPlayer.__index = AudioPlayer

export type Player = typeof(setmetatable(
	{} :: {
		deps: Deps,
		voices: { Voice },
		lastStart: { [string]: number },
		groupVolume: { [string]: number },
	},
	AudioPlayer
))

function AudioPlayer.new(deps: Deps): Player
	local self = setmetatable({
		deps = deps,
		voices = {},
		lastStart = {},
		groupVolume = {},
	}, AudioPlayer)
	for name, group in deps.config.Groups do
		self.groupVolume[name] = group.Volume
	end
	return self
end

local function silentHandle(soundId: string, looped: boolean, onEnd: ((boolean) -> ())?): Handle
	local over = not looped
	return {
		soundId = soundId,
		placeholder = true,
		audible = false,
		isPlaying = function()
			return not over
		end,
		stop = function()
			if not over then
				over = true
				if onEnd then
					onEnd(false)
				end
			end
		end,
	}
end

-- Résout un id en contenu à jouer : (contenu, hauteur relative, repli utilisé). contenu "" = silence.
function AudioPlayer._resolve(self: Player, soundId: string): (string, number, boolean)
	local config = self.deps.config
	local assets = self.deps.assets
	local currentId = soundId
	local blipPitch = 1
	for _ = 0, config.Placeholder.MaxFallbackDepth do
		if assets.has(currentId) then
			local content = assets.get(currentId)
			if content ~= "" then
				return content, blipPitch, currentId ~= soundId
			end
		end
		local definition = config.Sounds[currentId]
		local fallback = if definition ~= nil then definition.Fallback else "silent"
		if fallback == "blip" then
			local blipId = config.Placeholder.Blip
			local content = if assets.has(blipId) then assets.get(blipId) else ""
			local def = config.Sounds[soundId]
			return content, if def ~= nil then def.BlipPitch else 1, true
		elseif fallback == "silent" then
			return "", 1, true
		end
		currentId = fallback
	end
	return "", 1, true
end

-- Ordre d'importance d'une voix : priorité d'abord, puis proximité. Retourne vrai si a est moins importante que b.
local function lessImportant(aRank: number, aDistance: number, bRank: number, bDistance: number): boolean
	if aRank ~= bRank then
		return aRank < bRank
	end
	return aDistance > bDistance
end

function AudioPlayer._findWeakest(self: Player, group: string?): Voice?
	local weakest: Voice? = nil
	for _, voice in self.voices do
		if group == nil or voice.group == group then
			if
				weakest == nil
				or lessImportant(voice.priorityRank, voice.distance, weakest.priorityRank, weakest.distance)
				or (
					voice.priorityRank == weakest.priorityRank
					and voice.distance == weakest.distance
					and voice.startedAt < weakest.startedAt
				)
			then
				weakest = voice
			end
		end
	end
	return weakest
end

function AudioPlayer._count(self: Player, group: string?, soundId: string?): number
	local total = 0
	for _, voice in self.voices do
		if (group == nil or voice.group == group) and (soundId == nil or voice.soundId == soundId) then
			total += 1
		end
	end
	return total
end

function AudioPlayer._oldestOf(self: Player, soundId: string): Voice?
	local oldest: Voice? = nil
	for _, voice in self.voices do
		if voice.soundId == soundId and (oldest == nil or voice.startedAt < oldest.startedAt) then
			oldest = voice
		end
	end
	return oldest
end

-- Libère un emplacement dans la limite (groupe ou total) : vrai si le nouveau son peut jouer.
function AudioPlayer._makeRoom(self: Player, group: string?, limit: number, rank: number, distance: number): boolean
	while self:_count(group, nil) >= limit do
		local weakest = self:_findWeakest(group)
		if weakest == nil or lessImportant(rank, distance, weakest.priorityRank, weakest.distance) then
			return false
		end
		weakest.stop(false)
	end
	return true
end

function AudioPlayer.play(self: Player, soundId: string, target: any?, options: Options?): Handle
	local opts: Options = options or {}
	local config = self.deps.config
	local definition = config.Sounds[soundId]
	if definition == nil then
		warn("[Audio] son inconnu : " .. soundId)
		return silentHandle(soundId, false, opts.onEnd)
	end
	local looped = definition.Loop == true

	local content, blipPitch, usedFallback = self:_resolve(soundId)
	if content == "" then
		return silentHandle(soundId, looped, opts.onEnd) -- PH-S0, ou Blip non publié
	end

	local scheduler = self.deps.scheduler
	local polyphony = config.Polyphony
	local now = scheduler.now()
	local minInterval = definition.MinInterval or polyphony.DefaultMinInterval
	local last = self.lastStart[soundId]
	if last ~= nil and now - last < minInterval then
		return silentHandle(soundId, false, opts.onEnd) -- anti-spam : même son trop rapproché
	end

	local rankName = opts.priority or definition.Priority or config.DefaultPriority
	local rank = config.Priority[rankName] or config.Priority[config.DefaultPriority]
	local spatial = definition.Group ~= "Ui" and target ~= nil and opts.spatial ~= false
	local distance = if spatial then self.deps.distanceTo(target) or 0 else 0
	if spatial and distance > config.Spatial.MaxDistance then
		return silentHandle(soundId, false, opts.onEnd) -- inaudible : pas de voix
	end

	local maxPerSound = definition.MaxPerSound or polyphony.DefaultMaxPerSound
	while self:_count(nil, soundId) >= maxPerSound do
		local oldest = self:_oldestOf(soundId)
		if oldest == nil then
			break
		end
		oldest.stop(false) -- le coup le plus récent prime sur le plus ancien du même son
	end
	local group: string = definition.Group
	local groupLimit = polyphony.MaxVoicesPerGroup[group] or polyphony.MaxVoices
	if
		not self:_makeRoom(group, groupLimit, rank, distance)
		or not self:_makeRoom(nil, polyphony.MaxVoices, rank, distance)
	then
		return silentHandle(soundId, false, opts.onEnd)
	end

	local volume = math.clamp(definition.Volume * (opts.volume or 1), config.VolumeMin, config.VolumeMax)
	local pitch = blipPitch * (opts.pitch or 1)
	local sound = self.deps.createSound({
		content = content,
		soundId = soundId,
		group = group,
		volume = volume,
		pitch = pitch,
		looped = looped,
		target = if spatial then target else nil,
		maxDistance = config.Spatial.MaxDistance,
		rollOffMin = config.Spatial.RollOffMin,
		rollOffMax = config.Spatial.RollOffMax,
	})

	local over = false
	local disconnect: (() -> ())? = nil
	local expiry: any = nil
	local voice: Voice
	local function finish(completed: boolean)
		if over then
			return
		end
		over = true
		if disconnect ~= nil then
			disconnect()
		end
		if expiry ~= nil then
			scheduler.cancel(expiry)
		end
		local index = table.find(self.voices, voice)
		if index ~= nil then
			table.remove(self.voices, index)
		end
		sound.stop()
		sound.destroy()
		if opts.onEnd then
			opts.onEnd(completed)
		end
	end
	voice = {
		soundId = soundId,
		group = group,
		priorityRank = rank,
		distance = distance,
		startedAt = now,
		sound = sound,
		stop = finish,
	}
	table.insert(self.voices, voice)
	self.lastStart[soundId] = now
	disconnect = sound.onEnded(function()
		finish(true)
	end)
	if not looped then
		-- Sécurité : une voix qui n'a jamais signalé sa fin est libérée (RG-AUD-02).
		expiry = scheduler.delay(polyphony.VoiceExpirySeconds, function()
			expiry = nil
			finish(true)
		end)
	end
	sound.play()

	return {
		soundId = soundId,
		placeholder = usedFallback,
		audible = true,
		isPlaying = function()
			return not over
		end,
		stop = function()
			finish(false)
		end,
	}
end

-- Arrête un son (toutes ses voix) ou tous les sons ; group nil = tous les groupes. Les boucles s'arrêtent ici.
function AudioPlayer.stop(self: Player, soundId: string?, group: string?)
	local snapshot = table.clone(self.voices)
	for _, voice in snapshot do
		if (soundId == nil or voice.soundId == soundId) and (group == nil or voice.group == group) then
			voice.stop(false)
		end
	end
end

-- Catégories de volume (ENF-ACC-001) : la valeur est bornée par Config puis appliquée au SoundGroup.
function AudioPlayer.setGroupVolume(self: Player, group: string, volume: number): number
	local config = self.deps.config
	assert(config.Groups[group] ~= nil, "groupe audio inconnu : " .. tostring(group))
	local clamped = math.clamp(volume, config.VolumeMin, config.VolumeMax)
	self.groupVolume[group] = clamped
	self.deps.applyGroupVolume(group, clamped)
	return clamped
end

function AudioPlayer.getGroupVolume(self: Player, group: string): number
	return self.groupVolume[group] or self.deps.config.VolumeMax
end

function AudioPlayer.activeVoices(self: Player): number
	return #self.voices
end

return AudioPlayer
