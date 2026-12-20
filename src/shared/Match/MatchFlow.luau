--!strict
-- Match/MatchFlow : gestionnaire d'un match 1v1 (FON-PVP-003 à 006, FON-MVP-001/002 ; alpha-gameplay.md §7.3 à §8).
-- Machine : Loading -> Preparation -> Fighting -> RoundEnd -> (Preparation | fin) -> MvpCeremony -> EndScreen -> Done.
-- Reçoit un MatchContext (mode, joueurs, arène) et ne connaît ni les disques ni le hub (ENF-EVO-004). Pur : step()
-- renvoie des commandes que le service exécute (Event, Combat, Freeze, ResetRound, Ceremony, Log, Remove,
-- ReturnToHub, Release). Fin idempotente : drapeau `ended` posé avant tout calcul de gains (RG-PVP-10).

local Mvp = require("./Mvp")
local Rewards = require("./Rewards")
local Round = require("./Round")

export type PlayerInfo = { userId: number, name: string, fighterId: string? }
export type Context = {
	matchId: string,
	mode: string,
	arenaId: string,
	players: { PlayerInfo },
	priorMatches: number?,
}
-- duel = Config.Pvp.Modes.Duel ; arenas = Config.Pvp.Arenas ; forfeit, antiFarm, flow = Config.Pvp.* ; mvp = Config.Mvp
export type Rules = { duel: any, arenas: any, forfeit: any, antiFarm: any, flow: any, mvp: any }
export type Probe = { hp: (userId: number) -> number, cinematic: (() -> boolean)? }
export type Command = { [string]: any }

type Member = {
	userId: number,
	name: string,
	fighterId: string?,
	team: number,
	present: boolean,
	ready: boolean,
	resultsSent: boolean,
	stats: Mvp.Stats,
}

local MatchFlow = {}
MatchFlow.__index = MatchFlow

function MatchFlow.new(ctx: Context, rules: Rules, now: number)
	local self = setmetatable({
		ctx = ctx,
		rules = rules,
		matchId = ctx.matchId,
		arenaId = ctx.arenaId,
		phase = "Loading",
		createdAt = now,
		round = 0,
		wins = {} :: { number },
		members = {} :: { Member },
		byId = {} :: { [number]: Member },
		ended = false,
		result = nil :: any,
		summary = nil :: any,
		ceremony = nil :: Mvp.Timeline?,
		phaseEndsAt = 0,
		roundEndsAt = 0,
		fightStartedAt = nil :: number?,
		pendingKO = {} :: { [number]: boolean },
		lastRoundKO = {} :: { [number]: boolean },
		outbox = {} :: { Command },
	}, MatchFlow)
	for team, info in ctx.players do
		local member: Member = {
			userId = info.userId,
			name = info.name,
			fighterId = info.fighterId,
			team = team,
			present = true,
			ready = false,
			resultsSent = false,
			stats = {
				ko = 0,
				assists = 0,
				damageDealt = 0,
				damageBlocked = 0,
				deaths = 0,
				victory = false,
				survived = false,
				firstKOAt = nil,
			},
		}
		table.insert(self.members, member)
		self.byId[info.userId] = member
		self.wins[team] = 0
	end
	return self
end

function MatchFlow.userIds(self: any): { number }
	local out = {}
	for _, m in self.members do
		table.insert(out, m.userId)
	end
	return out
end

function MatchFlow.presentIds(self: any): { number }
	local out = {}
	for _, m in self.members do
		if m.present then
			table.insert(out, m.userId)
		end
	end
	return out
end

function MatchFlow.teamOf(self: any, userId: number): number?
	local m = self.byId[userId]
	return if m then m.team else nil
end

function MatchFlow.isMember(self: any, userId: number): boolean
	local m = self.byId[userId]
	return m ~= nil and m.present
end

function MatchFlow._event(self: any, out: { Command }, payload: { [string]: any }, to: { number }?)
	payload.matchId = self.matchId
	table.insert(out, { kind = "Event", to = to or self:presentIds(), payload = payload })
end

-- Entrées --------------------------------------------------------------------------------------------------

function MatchFlow.markReady(self: any, userId: number): boolean
	local m = self.byId[userId]
	if m == nil or not m.present then
		return false
	end
	m.ready = true
	return true
end

-- KO signalé par le combat (CombatApi.KO). Compté seulement pendant Fighting, une fois par victime et par round.
function MatchFlow.onKO(self: any, victimId: number, killerId: number?, now: number)
	if self.ended or self.phase ~= "Fighting" then
		return
	end
	local victim = self.byId[victimId]
	if victim == nil or self.pendingKO[victimId] then
		return
	end
	self.pendingKO[victimId] = true
	victim.stats.deaths += 1
	local killer = if killerId then self.byId[killerId] else nil
	if killer and killerId ~= victimId then
		killer.stats.ko += 1
		killer.stats.firstKOAt = killer.stats.firstKOAt or now
	end
	self:_event(self.outbox, {
		type = "KO",
		killerUserId = if killer then killerId else nil,
		victimUserId = victimId,
	})
end

-- Dégâts signalés par le combat (CombatApi.DamageDealt). `prevented` = dégâts empêchés par la garde ou la parade,
-- crédités au défenseur (champ « Bloqués », RG-MVP-02).
function MatchFlow.onDamage(self: any, attackerId: number, targetId: number, amount: number, prevented: number?)
	if self.ended or self.phase ~= "Fighting" or attackerId == targetId then
		return
	end
	local attacker, target = self.byId[attackerId], self.byId[targetId]
	if attacker == nil or target == nil then
		return
	end
	if amount > 0 then
		attacker.stats.damageDealt += amount
	end
	if prevented and prevented > 0 then
		target.stats.damageBlocked += prevented
	end
end

-- Déconnexion ou retrait : résolu au pas suivant (forfait en <= MaxResolveDelay).
function MatchFlow.onLeave(self: any, userId: number)
	local m = self.byId[userId]
	if m then
		m.present = false
	end
end

-- « Passer » (MvpSkip) : écran de fin pour ce joueur seul, après SkipAfter (FON-MVP-002 A1).
function MatchFlow.skip(self: any, userId: number, now: number): ({ Command }, boolean)
	local out: { Command } = {}
	local m = self.byId[userId]
	local tl = self.ceremony
	if self.phase ~= "MvpCeremony" or tl == nil or m == nil or not m.present or m.resultsSent then
		return out, false
	end
	if now < tl.skipAt then
		return out, false
	end
	self:_sendResults(m, out)
	return out, true
end

-- Déroulement ------------------------------------------------------------------------------------------------

function MatchFlow._startRound(self: any, now: number, out: { Command })
	self.round += 1
	self.pendingKO = {}
	self.phase = "Preparation"
	self.phaseEndsAt = now + self.rules.arenas.Preparation
	table.insert(out, { kind = "Combat", enabled = false })
	table.insert(out, { kind = "ResetRound", round = self.round, userIds = self:presentIds() })
	table.insert(out, { kind = "Freeze", frozen = true })
	self:_event(out, { type = "Prep", round = self.round, endsAt = self.phaseEndsAt })
end

function MatchFlow._startFight(self: any, now: number, out: { Command })
	self.phase = "Fighting"
	self.fightStartedAt = self.fightStartedAt or now
	self.roundEndsAt = now + self.rules.duel.RoundDuration
	table.insert(out, { kind = "Freeze", frozen = false })
	table.insert(out, { kind = "Combat", enabled = true })
	self:_event(out, { type = "RoundStart", round = self.round, endsAt = self.roundEndsAt })
end

function MatchFlow._scores(self: any): { { userId: number, wins: number } }
	local scores = {}
	for _, m in self.members do
		table.insert(scores, { userId = m.userId, wins = self.wins[m.team] })
	end
	return scores
end

function MatchFlow._evaluate(self: any, now: number, probe: Probe, out: { Command })
	if probe.cinematic and probe.cinematic() then
		return -- une cinématique d'ultime retarde l'évaluation jusqu'à sa fin
	end
	local a, b = self.members[1], self.members[#self.members]
	local koA, koB = self.pendingKO[a.userId] == true, self.pendingKO[b.userId] == true
	local timeUp = now >= self.roundEndsAt
	local side, reason = Round.resolve(probe.hp(a.userId), probe.hp(b.userId), koA, koB, timeUp, self.rules.duel)
	if side == nil then
		return
	end
	self.lastRoundKO = { [a.userId] = koA, [b.userId] = koB }
	self.pendingKO = {}
	local winner: Member? = if side == "A" then a elseif side == "B" then b else nil
	if winner then
		self.wins[winner.team] += 1
	end
	table.insert(out, { kind = "Combat", enabled = false })
	self:_event(out, {
		type = "RoundEnd",
		round = self.round,
		winnerUserId = if winner then winner.userId else nil,
		reason = reason,
	})
	self:_event(out, { type = "Score", scores = self:_scores() })
	self.phase = "RoundEnd"
	self.phaseEndsAt = now + self.rules.duel.RoundEndAnnounce
end

local function resultKey(kind: string, isWinner: boolean): string
	if kind == "Draw" then
		return "draw"
	elseif kind == "Forfeit" then
		return if isWinner then "forfeit_win" else "forfeit_loss"
	end
	return if isWinner then "victory" else "defeat"
end

function MatchFlow._sendResults(self: any, m: Member, out: { Command })
	m.resultsSent = true
	local summary = self.summary
	self:_event(out, {
		type = "Results",
		result = resultKey(self.result.kind, self.result.winnerUserId == m.userId),
		rows = summary.rows,
		rewards = summary.rewards[m.userId],
		mvpUserId = summary.mvpUserId,
		mvpWeights = self.rules.mvp.ScoreWeights,
	}, { m.userId })
end

function MatchFlow._enterEndScreen(self: any, now: number, out: { Command })
	self.phase = "EndScreen"
	self.phaseEndsAt = now + self.rules.flow.EndScreenDuration
	for _, m in self.members do
		if m.present and not m.resultsSent then
			self:_sendResults(m, out)
		end
	end
end

-- Fin de match. kind : "Win" | "Forfeit" | "Draw" | "Abandoned". Idempotent.
function MatchFlow._finish(self: any, now: number, kind: string, winnerUserId: number?, out: { Command })
	if self.ended then
		return
	end
	self.ended = true
	self.result = { kind = kind, winnerUserId = winnerUserId, endedAt = now }
	table.insert(out, { kind = "Combat", enabled = false })
	table.insert(out, { kind = "Freeze", frozen = true })

	local rules = self.rules
	for _, m in self.members do
		m.stats.victory = m.userId == winnerUserId
		m.stats.survived = m.present and not self.lastRoundKO[m.userId]
	end
	local mvpUserId = Mvp.pick1v1(rules.mvp.Rule1v1, kind, winnerUserId)
	local duration = if self.fightStartedAt then now - self.fightStartedAt else 0
	local inputs = {}
	for _, m in self.members do
		table.insert(inputs, {
			userId = m.userId,
			ko = m.stats.ko,
			damageDealt = m.stats.damageDealt,
			present = m.present,
		})
	end
	local rewards = Rewards.compute({
		kind = kind,
		winnerUserId = winnerUserId,
		mvpUserId = mvpUserId,
		duration = duration,
		priorMatches = self.ctx.priorMatches or 0,
		players = inputs,
	}, { Rewards = rules.duel.Rewards, Forfeit = rules.forfeit, AntiFarm = rules.antiFarm })

	local rows = {}
	for _, m in self.members do
		table.insert(rows, {
			userId = m.userId,
			name = m.name,
			fighterId = m.fighterId,
			team = m.team,
			ko = m.stats.ko,
			assists = m.stats.assists,
			damage = m.stats.damageDealt,
			blocked = m.stats.damageBlocked,
			deaths = m.stats.deaths,
			score = Mvp.score(m.stats, rules.mvp.ScoreWeights),
			mvp = m.userId == mvpUserId,
			abandoned = not m.present,
		})
	end
	self.summary = { rows = rows, rewards = rewards, mvpUserId = mvpUserId }
	table.insert(out, {
		kind = "Log",
		record = {
			matchId = self.matchId,
			mode = self.ctx.mode,
			arenaId = self.arenaId,
			result = kind,
			winnerUserId = winnerUserId,
			mvpUserId = mvpUserId,
			rounds = self.round,
			duration = duration,
			rows = rows,
			rewards = rewards,
		},
	})

	if kind == "Abandoned" then
		table.insert(out, { kind = "Release", arenaId = self.arenaId })
		self.phase = "Done"
		return
	end
	local mvpMember = if mvpUserId then self.byId[mvpUserId] else nil
	if mvpMember and mvpMember.present then
		local tl = Mvp.timeline(rules.mvp.Ceremony, now)
		self.ceremony = tl
		self.phase = "MvpCeremony"
		table.insert(out, { kind = "Ceremony", mvpUserId = mvpUserId, timeline = tl })
		self:_event(out, {
			type = "MvpStart",
			userId = mvpUserId,
			fighterId = mvpMember.fighterId,
			startAt = tl.startAt,
			duration = tl.duration,
		})
	else
		-- Nul (P-03, Ceremony.OnDraw) ou MVP parti (OnMvpDisconnect) : écran de fin direct.
		self:_enterEndScreen(now, out)
	end
end

function MatchFlow.step(self: any, now: number, probe: Probe): { Command }
	if self.phase == "Done" then
		return {}
	end
	local out: { Command } = self.outbox
	self.outbox = {}
	local rules = self.rules

	if not self.ended then
		-- RG-PVP-08 : client non chargé retiré après LoadKickAfter (traité comme un départ).
		if now >= self.createdAt + rules.arenas.LoadKickAfter then
			for _, m in self.members do
				if m.present and not m.ready then
					m.present = false
					table.insert(out, { kind = "Remove", userId = m.userId, reason = "load_timeout" })
				end
			end
		end
		local present = self:presentIds()
		if #present == 0 then
			self:_finish(now, "Abandoned", nil, out)
			return out
		elseif #present < #self.members then
			-- Annonce au restant (Config.UI.MatchEvents.Forfeit, strings match.opponent_left), avant la fin.
			self:_event(out, { type = "Forfeit", winnerUserId = present[1] })
			self:_finish(now, "Forfeit", present[1], out)
			return out
		end
	end

	local phase = self.phase
	if phase == "Loading" then
		local allReady = true
		for _, m in self.members do
			if m.present and not m.ready then
				allReady = false
			end
		end
		if allReady or now >= self.createdAt + rules.arenas.LoadWaitBeforeStart then
			self:_startRound(now, out)
		end
	elseif phase == "Preparation" then
		if now >= self.phaseEndsAt then
			self:_startFight(now, out)
		end
	elseif phase == "Fighting" then
		self:_evaluate(now, probe, out)
	elseif phase == "RoundEnd" then
		if now >= self.phaseEndsAt then
			local outcome = Round.matchOutcome(self.wins, self.round, rules.duel)
			if outcome == "Draw" then
				self:_finish(now, "Draw", nil, out)
			elseif outcome ~= nil then
				local winner = self.members[outcome :: number]
				self:_finish(now, "Win", winner.userId, out)
			else
				self:_startRound(now, out)
			end
		end
	elseif phase == "MvpCeremony" then
		local tl = self.ceremony :: Mvp.Timeline
		local mvp = self.byId[self.summary.mvpUserId]
		if not mvp.present or now >= tl.endAt then
			self:_enterEndScreen(now, out)
		end
	elseif phase == "EndScreen" then
		if now >= self.phaseEndsAt then
			table.insert(out, { kind = "ReturnToHub", userIds = self:presentIds() })
			self:_event(out, { type = "ReturnToHub" })
			table.insert(out, { kind = "Release", arenaId = self.arenaId })
			self.phase = "Done"
		end
	end
	return out
end

return MatchFlow
