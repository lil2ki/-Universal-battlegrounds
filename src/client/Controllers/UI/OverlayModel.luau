--!strict
-- UI/OverlayModel : logique pure de UB_OverlayGui (T-012 ; alpha-ux.md §3.7 bannière de file et grand décompte,
-- §3.8 E-08 chargement d'arène, préparation, annonces de fin de round, forfait ; FON-PVP-001 à 003, FON-PVP-005,
-- CA-PVP-002-2, CA-PVP-003-2, RG-PVP-08). Aucun accès à `game` : configuration (Config.UI, Config.Pvp), horloge
-- serveur et résolution des noms passées en paramètre. Testé sous Lune (tests/UIOverlay.spec.luau).
-- OverlayController n'y ajoute que les instances et les abonnements. Le client ne décide de rien : il affiche les
-- attributs du disque et les MatchEvent reçus du serveur.
-- RC-07 (recontrôle AG-09 de T-011) : un inscrit exclu au lancement ne déclenche pas CountdownCancelled ; seuls les
-- attributs du disque changent. La bannière et le décompte suivent donc l'état du disque (attributs) ; les évènements
-- CountdownStarted et ArenaWait ne servent que de repli tant que les attributs manquent, et ce repli est effacé dès
-- que les attributs sont lus (onDisc) ou que le joueur quitte la file (onContext).
-- Lot 3 de T-011 (décision AG-00 du 25/12/2026) : le serveur émet aussi CountdownCancelled depuis ArenaWait. Les deux
-- voies coexistent : l'évènement efface le repli et donne le toast, l'attribut fait foi pour l'affichage ; le
-- résultat est le même dans les deux ordres d'arrivée (tests/UIOverlay).

local Layout = require("./Layout")

export type Step = { key: string, args: { [string]: any }, duration: number }
export type Context = {
	ui: any, -- Config.UI
	pvp: any, -- Config.Pvp
	localUserId: number,
	nameOf: (userId: number?) -> string,
}
export type State = {
	launchedAt: number?, -- Launch reçu, première préparation pas encore reçue (ArenaLoading)
	matchId: string?, -- UB_MatchId courant
	finished: boolean, -- Results ou ReturnToHub reçu pour ce match
	prepEndsAt: number?, -- préparation en cours (PrepCount), jusqu'à RoundStart
	fightUntil: number?, -- « COMBAT ! » affiché jusqu'à
	steps: { Step }?, -- annonce de fin de round en cours
	stepsAt: number?,
	forfeitUntil: number?, -- ForfeitBanner affiché jusqu'à
	countdown: { discId: string?, endsAt: number }?, -- repli : CountdownStarted (attributs du disque absents)
	arenaWait: { discId: string?, position: number }?, -- repli : ArenaWait (attributs du disque absents)
}

local OverlayModel = {}

function OverlayModel.new(): State
	return { finished = false }
end

-- Efface l'état du match (chargement, préparation, annonces). Le bandeau de forfait peut survivre à MvpStart : le
-- serveur envoie Forfeit puis MvpStart dans le même pas (MatchFlow.step), et le bandeau doit durer BannerDuration.
local function clearMatch(state: State, keepForfeit: boolean)
	state.launchedAt = nil
	state.prepEndsAt = nil
	state.fightUntil = nil
	state.steps = nil
	state.stepsAt = nil
	if not keepForfeit then
		state.forfeitUntil = nil
	end
end

local function clearQueue(state: State)
	state.countdown = nil
	state.arenaWait = nil
end

-- §3.8 RoundBanner : annonce d'un MatchEvent RoundEnd { round, winnerUserId?, reason }. Sans vainqueur :
-- match.round_draw. Fin du chrono (Config.UI.RoundEndTimeUp) : « TEMPS ! » (Arena.TimeUpShow) puis le gagnant ou
-- l'égalité sur le reste de Arena.BannerDuration (« match.time_up puis gagnant »).
function OverlayModel.roundSteps(payload: any, winnerName: string?, ui: any): { Step }
	local data = if type(payload) == "table" then payload else {}
	local arena = ui.Arena
	local round = if type(data.round) == "number" then data.round else nil
	local final: Step
	if type(data.winnerUserId) == "number" then
		final = {
			key = "match.round_winner",
			args = { n = round, name = winnerName or "" },
			duration = arena.BannerDuration,
		}
	else
		final = { key = "match.round_draw", args = { n = round }, duration = arena.BannerDuration }
	end
	if type(data.reason) == "string" and table.find(ui.RoundEndTimeUp, data.reason) ~= nil then
		final.duration = math.max(arena.BannerDuration - arena.TimeUpShow, 0)
		return { { key = "match.time_up", args = {}, duration = arena.TimeUpShow }, final }
	end
	return { final }
end

-- Étape affichée à l'instant `now` (nil avant le début ou après la dernière).
function OverlayModel.currentStep(steps: { Step }?, startedAt: number?, now: number): Step?
	if steps == nil or startedAt == nil or now < startedAt then
		return nil
	end
	local finish = startedAt
	for _, step in steps do
		finish += step.duration
		if now < finish then
			return step
		end
	end
	return nil
end

-- MatchEvent reçu. Renvoie les clés de toasts à afficher.
function OverlayModel.onEvent(state: State, payload: any, now: number, ctx: Context): { string }
	local toasts: { string } = {}
	if type(payload) ~= "table" then
		return toasts
	end
	local E = ctx.ui.MatchEvents
	local kind = payload.type
	if kind == E.CountdownStarted then
		if type(payload.endsAt) == "number" then
			state.countdown = { discId = payload.discId, endsAt = payload.endsAt }
		end
		state.arenaWait = nil
	elseif kind == E.CountdownCancelled then
		-- Émis depuis Countdown, et depuis ArenaWait à partir du lot 3 de T-011 (RC-07) : décompte et attente d'arène
		-- de repli effacés. Un seul toast par évènement ; l'attribut d'état du disque n'en ajoute pas (pas de doublon,
		-- quel que soit l'ordre d'arrivée).
		clearQueue(state)
		table.insert(toasts, "queue.countdown_cancelled") -- §3.7 « Erreur »
	elseif kind == E.ArenaWait then
		state.countdown = nil
		if type(payload.position) == "number" then
			state.arenaWait = { discId = payload.discId, position = payload.position }
		end
	elseif kind == E.Launch then
		clearQueue(state)
		clearMatch(state, false)
		state.launchedAt = now -- §3.8 ArenaLoading : téléportation demandée, avant Prep
	elseif kind == E.Prep then
		clearMatch(state, true)
		state.prepEndsAt = if type(payload.endsAt) == "number" then payload.endsAt else nil
	elseif kind == E.RoundStart then
		state.launchedAt = nil
		state.prepEndsAt = nil
		state.fightUntil = now + ctx.ui.Arena.FightShow
	elseif kind == E.RoundEnd then
		state.prepEndsAt = nil
		state.fightUntil = nil
		local winner = if type(payload.winnerUserId) == "number" then payload.winnerUserId else nil
		state.steps = OverlayModel.roundSteps(payload, if winner then ctx.nameOf(winner) else nil, ctx.ui)
		state.stepsAt = now
	elseif kind == E.Forfeit then
		clearMatch(state, false)
		if payload.winnerUserId == ctx.localUserId then
			state.forfeitUntil = now + ctx.ui.Arena.BannerDuration -- match.opponent_left
		end
	elseif kind == E.MvpStart then
		clearMatch(state, true)
	elseif kind == E.Results or kind == E.ReturnToHub then
		state.finished = true
		clearMatch(state, false)
		clearQueue(state)
	end
	return toasts
end

-- RC-07 : attributs du disque du joueur lus (UB_State présent) : ils font foi, le repli par évènements est effacé.
function OverlayModel.onDisc(state: State, attrs: { [string]: any }?, ui: any)
	if attrs ~= nil and attrs[ui.Attributes.DiscState] ~= nil then
		clearQueue(state)
	end
end

-- Contexte du joueur (UB_Context) : hors de la file, plus aucun décompte ni attente d'arène de repli.
function OverlayModel.onContext(state: State, context: string?, ui: any)
	if context ~= ui.Contexts.Queue then
		clearQueue(state)
	end
end

-- Attribut UB_MatchId du Player. Effacé sans Results ni ReturnToHub reçu : le serveur a retiré le joueur
-- (RG-PVP-08, client non chargé à LoadKickAfter, renvoyé au hub) : toast common.error_generic (§3.8 « Erreur »).
function OverlayModel.onMatchId(state: State, value: any): { string }
	local toasts: { string } = {}
	if type(value) == "string" and value ~= "" then
		if value ~= state.matchId then
			state.matchId = value
			state.finished = false
		end
		return toasts
	end
	if state.matchId ~= nil and not state.finished then
		table.insert(toasts, "common.error_generic")
	end
	state.matchId = nil
	state.finished = false
	clearMatch(state, false)
	return toasts
end

-- Avance l'horloge : fin des annonces, et chargement sans préparation au-delà de LoadKickAfter + LoadingGrace
-- (match non créé côté serveur : spinner retiré, common.error_generic). Renvoie les clés de toasts.
function OverlayModel.tick(state: State, now: number, ctx: Context): { string }
	local toasts: { string } = {}
	local limit = ctx.pvp.Arenas.LoadKickAfter + ctx.ui.Arena.LoadingGrace
	if state.launchedAt ~= nil and now - (state.launchedAt :: number) >= limit then
		state.launchedAt = nil
		table.insert(toasts, "common.error_generic")
	end
	if state.fightUntil ~= nil and now >= (state.fightUntil :: number) then
		state.fightUntil = nil
	end
	if state.steps ~= nil and OverlayModel.currentStep(state.steps, state.stepsAt, now) == nil then
		state.steps = nil
		state.stepsAt = nil
	end
	if state.forfeitUntil ~= nil and now >= (state.forfeitUntil :: number) then
		state.forfeitUntil = nil
	end
	if state.countdown ~= nil and now >= (state.countdown :: any).endsAt then
		state.countdown = nil
	end
	return toasts
end

-- Ce que montre UB_OverlayGui pour le match (E-08). `prep` = drapeau du bloc tactile (jusqu'à RoundStart) ;
-- `prepDigit` = 3, 2, 1 (ceil, Layout.countdown), nil à 0 ; `timed` = une horloge doit tourner.
function OverlayModel.view(state: State, now: number)
	local digit: number? = nil
	if state.prepEndsAt ~= nil then
		local value = Layout.countdown(state.prepEndsAt :: number, now)
		digit = if value > 0 then value else nil
	end
	local step = OverlayModel.currentStep(state.steps, state.stepsAt, now)
	local fight = state.fightUntil ~= nil and now < (state.fightUntil :: number)
	local forfeit = state.forfeitUntil ~= nil and now < (state.forfeitUntil :: number)
	local loading = state.launchedAt ~= nil
	return {
		loading = loading,
		prep = state.prepEndsAt ~= nil,
		prepDigit = digit,
		fight = fight,
		banner = step,
		forfeit = forfeit,
		timed = loading or digit ~= nil or fight or step ~= nil or forfeit,
	}
end

-- §3.7 bannière de file (UB_Context = "Queue") depuis les attributs du disque du joueur (UB_DiscId). Repli sur
-- CountdownStarted / ArenaWait seulement si les attributs manquent (RC-07). Décompte = ceil(UB_CountdownEnd −
-- maintenant) (CA-PVP-002-2), nil à 0 ou hors de l'état Countdown. `placeholder` = common.placeholder_value.
function OverlayModel.queueView(
	context: string?,
	attrs: { [string]: any }?,
	now: number,
	state: State,
	ui: any,
	placeholder: string
)
	if context ~= ui.Contexts.Queue then
		return { visible = false, key = nil :: string?, args = nil :: { [string]: any }?, countdown = nil :: number? }
	end
	local a = ui.Attributes
	local stateName = if attrs then attrs[a.DiscState] else nil
	local fallback = stateName == nil
	local wait = if fallback then state.arenaWait else nil
	local key: string, args: { [string]: any }
	if stateName == ui.Discs.ArenaWaitState or wait ~= nil then
		local position = if attrs and type(attrs[a.DiscQueuePos]) == "number"
			then attrs[a.DiscQueuePos]
			elseif wait then wait.position
			else nil
		key, args = "queue.arena_wait", { n = if position ~= nil then position else placeholder }
	else
		local count = if attrs then attrs[a.DiscCount] else nil
		local max = if attrs then attrs[a.DiscMax] else nil
		key = "queue.banner_waiting"
		args = {
			n = if type(count) == "number" then count else placeholder,
			max = if type(max) == "number" then max else placeholder,
		}
	end
	local endsAt: number? = nil
	if stateName == ui.Discs.CountdownState and attrs and type(attrs[a.DiscCountdownEnd]) == "number" then
		endsAt = attrs[a.DiscCountdownEnd]
	elseif fallback and state.countdown ~= nil then
		endsAt = (state.countdown :: any).endsAt
	end
	local digit = if endsAt ~= nil then Layout.countdown(endsAt, now) else 0
	return { visible = true, key = key, args = args, countdown = if digit > 0 then digit else nil }
end

-- §3.7 CountdownBig : animation d'échelle à chaque nouvelle seconde affichée.
function OverlayModel.pulse(previous: number?, digit: number?): boolean
	return digit ~= nil and digit ~= previous
end

return OverlayModel
