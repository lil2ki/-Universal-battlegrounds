--!strict
-- Match/Matchmaker : présence sur les disques, files, compte à rebours et allocation d'arène (FON-PVP-001 à 003). Pur.
-- États d'un disque (contrat UX alpha-ux.md §1.9) : Free, Waiting, Countdown, ArenaWait, Launch ; Soon si mode inactif.
-- Le service lui transmet, à chaque relevé (Discs.PollInterval), le disque dont le cylindre contient le joueur
-- et son éligibilité (vivant, hors apparition, hors match : RG-PVP-03). Aucun accès à `game`, horloge injectée.

local ArenaPool = require("./ArenaPool")

export type Event = { [string]: any }
export type DiscDef = { id: string, mode: string }
export type DiscView = {
	id: string,
	mode: string,
	state: string,
	count: number,
	max: number,
	countdownEnd: number?,
	queuePos: number?,
}

type Disc = {
	id: string,
	mode: string,
	enabled: boolean,
	required: number,
	max: number,
	countdown: number,
	compatible: { string },
	members: { number },
	state: string,
	countdownEnd: number?,
	aloneSince: number?,
	hinted: boolean,
	launchedAt: number?,
	queuePos: number?,
}

type Presence = {
	candidate: string?,
	since: number?,
	notified: boolean,
	disc: string?,
	outsideSince: number?,
	alive: boolean?, -- dernier état « vivant » relevé (S-08)
	downSince: number?, -- inscrit qui n'est plus vivant depuis (S-08)
}

local Matchmaker = {}
Matchmaker.__index = Matchmaker

local function defaultIdFactory(): () -> string
	local counter = 0
	return function()
		counter += 1
		return "M" .. tostring(counter)
	end
end

-- discDefs : { { id, mode } } ; pvp : Config.Pvp ; newId : fabrique d'identifiants de match (GUID en jeu).
function Matchmaker.new(discDefs: { DiscDef }, pvp: any, newId: (() -> string)?, arenaIds: { string }?)
	local ids = arenaIds
	if ids == nil then
		local list = {}
		for _, arena in pvp.Arenas.List do
			table.insert(list, arena.Id)
		end
		ids = list
	end
	local self = setmetatable({
		_pvp = pvp,
		_pool = ArenaPool.new(ids :: { string }),
		_discs = {} :: { [string]: Disc },
		_order = {} :: { string },
		_presence = {} :: { [number]: Presence },
		_waitQueue = {} :: { string },
		_newId = newId or defaultIdFactory(),
	}, Matchmaker)
	for _, def in discDefs do
		local mode = pvp.Modes[def.mode] or {}
		local enabled = mode.Enabled == true
		self._discs[def.id] = {
			id = def.id,
			mode = def.mode,
			enabled = enabled,
			required = mode.MinPlayers or 0,
			max = mode.MaxPlayers or 0,
			countdown = mode.Countdown or 0,
			compatible = mode.CompatibleArenas or {},
			members = {},
			state = if enabled then "Free" else "Soon",
			hinted = false,
		}
		table.insert(self._order, def.id)
	end
	return self
end

function Matchmaker._presenceOf(self: any, userId: number): Presence
	local p = self._presence[userId]
	if p == nil then
		p = { notified = false }
		self._presence[userId] = p
	end
	return p
end

local function accepting(disc: Disc): boolean
	return disc.enabled and (disc.state == "Free" or disc.state == "Waiting") and #disc.members < disc.max
end

local function removeValue<T>(list: { T }, value: T): boolean
	local index = table.find(list, value)
	if index then
		table.remove(list, index)
		return true
	end
	return false
end

function Matchmaker._register(self: any, userId: number, disc: Disc, now: number, events: { Event })
	local p = self:_presenceOf(userId)
	table.insert(disc.members, userId)
	p.disc, p.outsideSince, p.candidate, p.since, p.notified = disc.id, nil, nil, nil, false
	p.downSince = nil
	table.insert(events, { type = "Registered", userId = userId, discId = disc.id })
	if #disc.members >= disc.required then
		disc.state = "Countdown"
		disc.countdownEnd = now + disc.countdown
		disc.aloneSince = nil
		table.insert(events, {
			type = "CountdownStarted",
			discId = disc.id,
			endsAt = disc.countdownEnd,
			userIds = table.clone(disc.members),
		})
	else
		disc.state = "Waiting"
		if #disc.members == 1 then
			disc.aloneSince, disc.hinted = now, false
		end
	end
	table.insert(events, { type = "DiscChanged", discId = disc.id })
end

function Matchmaker._unregister(self: any, userId: number, reason: string, now: number, events: { Event })
	local p = self._presence[userId]
	if p == nil or p.disc == nil then
		return
	end
	local disc: Disc = self._discs[p.disc]
	p.disc, p.outsideSince, p.downSince = nil, nil, nil
	removeValue(disc.members, userId)
	table.insert(events, { type = "Unregistered", userId = userId, discId = disc.id, reason = reason })
	if disc.state == "Countdown" or disc.state == "ArenaWait" then
		if disc.state == "Countdown" then
			table.insert(events, {
				type = "CountdownCancelled",
				discId = disc.id,
				userIds = table.clone(disc.members),
			})
		end
		removeValue(self._waitQueue, disc.id)
		disc.countdownEnd, disc.queuePos = nil, nil
	end
	if #disc.members == 0 then
		disc.state = "Free"
		disc.aloneSince = nil
	else
		disc.state = "Waiting"
		if #disc.members == 1 then
			disc.aloneSince, disc.hinted = now, false
		end
	end
	table.insert(events, { type = "DiscChanged", discId = disc.id })
end

-- Relevé d'un joueur : `discId` = disque dont le cylindre contient son HumanoidRootPart (nil sinon).
-- `eligible` : peut s'inscrire (vivant, hors match, état Neutre : CdCF 10.9 E1, décision AG-00 AN-06).
-- `alive` : vivant, ni mort ni en apparition (S-08) ; par défaut = `eligible`.
-- Inscription : deux relevés dans le cylindre séparés d'au moins EnterDelay, sans relevé dehors entre les deux.
-- Désinscription : deux relevés hors du cylindre séparés de plus de ExitDelay (motif « left »), ou deux relevés
-- « pas vivant » séparés de plus de ExitDelay (motif « not_ready », S-08).
function Matchmaker.observe(
	self: any,
	userId: number,
	discId: string?,
	now: number,
	eligible: boolean,
	alive: boolean?
): { Event }
	local events: { Event } = {}
	local cfg = self._pvp.Discs
	local p = self:_presenceOf(userId)
	local isAlive = if alive == nil then eligible else alive
	p.alive = isAlive

	if p.disc ~= nil then
		if isAlive then
			p.downSince = nil
		elseif p.downSince == nil then
			p.downSince = now
		elseif now - (p.downSince :: number) > cfg.ExitDelay then
			self:_unregister(userId, "not_ready", now, events)
			return events
		end
		if discId == p.disc then
			p.outsideSince = nil
		elseif p.outsideSince == nil then
			p.outsideSince = now
		elseif now - (p.outsideSince :: number) > cfg.ExitDelay then
			self:_unregister(userId, "left", now, events)
		end
		return events
	end

	if discId == nil or self._discs[discId] == nil then
		p.candidate, p.since, p.notified = nil, nil, false
		return events
	end
	if p.candidate ~= discId then
		p.candidate, p.since, p.notified = discId, now, false
		return events
	end
	if now - (p.since :: number) < cfg.EnterDelay then
		return events
	end
	local disc: Disc = self._discs[discId]
	if not disc.enabled then
		return events
	end
	if not eligible then
		if not p.notified then
			p.notified = true
			table.insert(events, { type = "NotReady", userId = userId, discId = discId })
		end
		return events
	end
	if not accepting(disc) then
		-- Disque complet : poussée douce à chaque relevé, message une seule fois.
		table.insert(events, { type = "Full", userId = userId, discId = discId, first = not p.notified })
		p.notified = true
		return events
	end
	self:_register(userId, disc, now, events)
	return events
end

-- Déconnexion ou passage en match : désinscription immédiate (FON-PVP-002 point 5).
function Matchmaker.removePlayer(self: any, userId: number, now: number, reason: string?): { Event }
	local events: { Event } = {}
	self:_unregister(userId, reason or "disconnect", now, events)
	self._presence[userId] = nil
	return events
end

-- Lancement d'un disque en attente d'arène. Renvoie "launched", "waiting" (aucune arène libre) ou "cancelled"
-- (S-08 : un inscrit qui n'est pas vivant au dernier relevé est exclu, motif « not_ready » ; le disque repasse en
-- attente de joueurs et rien n'est réservé).
function Matchmaker._launch(self: any, disc: Disc, now: number, events: { Event }): string
	local excluded = {}
	for _, userId in disc.members do
		local p = self._presence[userId]
		if p == nil or p.alive == false then
			table.insert(excluded, userId)
		end
	end
	if #excluded > 0 then
		for _, userId in excluded do
			self:_unregister(userId, "not_ready", now, events)
		end
		return "cancelled"
	end
	local matchId = self._newId()
	local arenaId = self._pool:reserve(disc.compatible, matchId)
	if arenaId == nil then
		return "waiting"
	end
	local userIds = table.clone(disc.members)
	for _, userId in userIds do
		local p = self._presence[userId]
		if p then
			p.disc, p.outsideSince = nil, nil
		end
	end
	disc.members = {}
	disc.state = "Launch"
	disc.launchedAt = now
	disc.countdownEnd = nil
	disc.aloneSince = nil
	disc.queuePos = nil
	table.insert(events, {
		type = "Launch",
		discId = disc.id,
		mode = disc.mode,
		matchId = matchId,
		arenaId = arenaId,
		userIds = userIds,
	})
	table.insert(events, { type = "DiscChanged", discId = disc.id })
	return "launched"
end

-- Pas de temps : fin de décompte, file d'attente d'arène (ordre d'arrivée), retour à Free, conseil d'attente.
function Matchmaker.step(self: any, now: number): { Event }
	local events: { Event } = {}
	for _, id in self._order do
		local disc: Disc = self._discs[id]
		if disc.state == "Launch" and now > (disc.launchedAt :: number) then
			disc.state = "Free"
			disc.launchedAt = nil
			table.insert(events, { type = "DiscChanged", discId = id })
		elseif disc.state == "Countdown" and now >= (disc.countdownEnd :: number) then
			table.insert(self._waitQueue, id)
			disc.state = "ArenaWait"
			disc.countdownEnd = nil
		elseif
			disc.state == "Waiting"
			and #disc.members == 1
			and not disc.hinted
			and disc.aloneSince ~= nil
			and now - (disc.aloneSince :: number) >= self._pvp.Discs.LongWaitHint
		then
			disc.hinted = true
			table.insert(events, { type = "LongWait", userId = disc.members[1], discId = id })
		end
	end

	local stillWaiting = {}
	for _, id in table.clone(self._waitQueue) do
		local disc: Disc = self._discs[id]
		if self:_launch(disc, now, events) == "waiting" then
			table.insert(stillWaiting, id)
		end
	end
	self._waitQueue = stillWaiting
	for position, id in stillWaiting do
		local disc: Disc = self._discs[id]
		if disc.queuePos == position then
			continue -- annonce seulement à l'entrée en attente ou quand la position change
		end
		disc.queuePos = position
		table.insert(events, {
			type = "ArenaWait",
			discId = id,
			position = position,
			userIds = table.clone(disc.members),
		})
		table.insert(events, { type = "DiscChanged", discId = id })
	end
	return events
end

function Matchmaker.releaseArena(self: any, arenaId: string): boolean
	return self._pool:release(arenaId)
end

function Matchmaker.pool(self: any): ArenaPool.ArenaPool
	return self._pool
end

function Matchmaker.queuedDisc(self: any, userId: number): string?
	local p = self._presence[userId]
	return if p then p.disc else nil
end

function Matchmaker.view(self: any, discId: string): DiscView
	local disc: Disc = self._discs[discId]
	return {
		id = disc.id,
		mode = disc.mode,
		state = disc.state,
		count = #disc.members,
		max = disc.max,
		countdownEnd = disc.countdownEnd,
		queuePos = table.find(self._waitQueue, discId),
	}
end

function Matchmaker.discIds(self: any): { string }
	return table.clone(self._order)
end

return Matchmaker
