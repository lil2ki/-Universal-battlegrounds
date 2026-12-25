--!strict
-- UI/EndModel : logique pure de UB_EndGui (T-012 ; alpha-ux.md §3.12 E-12 cérémonie MVP, §3.13 E-13 fin de partie ;
-- FON-MVP-002, FON-NAV-009, CA-MVP-002-2, CA-NAV-009-2, RG-MVP-06, RG-NAV-12, PO-03).
-- Machine à états du client : Idle -> Mvp (MvpStart) -> End (Results, « Passer » ou fin de cérémonie) -> Idle
-- (retour au hub). Aucun accès à `game` : configuration (Config.UI, Config.Pvp, Config.Mvp) et horloge serveur passées
-- en paramètre. Testé sous Lune (tests/UIEnd.spec.luau). EndController n'y ajoute que les instances, l'envoi de
-- MvpSkip (Requests.skipMvp) et les abonnements. La caméra de la cérémonie reste à MatchController (P-5 de T-011).
-- Le serveur décide de tout (MVP, résultat, gains, instant du retour au hub) ; le client affiche ce qu'il a reçu.
-- Fin anticipée (S-02 de T-011 : fin forcée en nul, Results et ReturnToHub dans le même pas) : l'écran reste ouvert
-- jusqu'à l'échéance du retour automatique ou jusqu'au bouton « Retour au hub ».

local HudModel = require("./HudModel")
local Layout = require("./Layout")

export type Context = {
	ui: any, -- Config.UI
	pvp: any, -- Config.Pvp
	mvp: any, -- Config.Mvp
	localUserId: number,
}
export type Mvp = { userId: number, fighterId: string?, startAt: number, duration: number }
export type State = {
	phase: string, -- "Idle" | "Mvp" | "End"
	matchId: string?,
	mvp: Mvp?,
	skipped: boolean, -- « Passer » envoyé par ce joueur
	forfeitWin: boolean, -- Forfeit reçu avec ce joueur comme vainqueur
	results: any?, -- MatchEvent Results
	resultsAt: number?,
	shownAt: number?, -- E-13 affiché depuis (horloge serveur)
	returned: boolean, -- retour au hub déjà fait par le serveur (fin anticipée)
	waiting: boolean, -- bouton « Retour au hub » pressé avant le retour du serveur
}

local EndModel = {}

local IDLE, MVP, END = "Idle", "Mvp", "End"
EndModel.Phases = table.freeze({ Idle = IDLE, Mvp = MVP, End = END })

function EndModel.new(): State
	return { phase = IDLE, skipped = false, forfeitWin = false, returned = false, waiting = false }
end

local function reset(state: State)
	state.phase = IDLE
	state.matchId = nil
	state.mvp = nil
	state.skipped = false
	state.forfeitWin = false
	state.results = nil
	state.resultsAt = nil
	state.shownAt = nil
	state.returned = false
	state.waiting = false
end

local function enterEnd(state: State, now: number)
	if state.phase ~= END then
		state.phase = END
		state.shownAt = now
	end
end

-- Fin de la cérémonie vue par le client : startAt + min(duration, MaxDuration) (RG-MVP-06 : 8 s au plus).
function EndModel.mvpEndAt(mvp: Mvp, ctx: Context): number
	return mvp.startAt + math.min(mvp.duration, ctx.mvp.Ceremony.MaxDuration)
end

-- §3.12 : chronologie commune (Match/Mvp.timeline) : bandeau à startAt + CameraTravel pendant BannerDuration,
-- « Passer » à startAt + SkipAfter (FON-MVP-002 A1), fin à mvpEndAt.
function EndModel.ceremony(mvp: Mvp, now: number, ctx: Context)
	local c = ctx.mvp.Ceremony
	local phase = HudModel.mvpPhase(now, mvp.startAt, mvp.duration, c.SkipAfter, c.MaxDuration)
	local bannerAt = mvp.startAt + c.CameraTravel
	return {
		skipVisible = phase.skipVisible and not phase.finished,
		finished = phase.finished,
		banner = now >= bannerAt and now < bannerAt + c.BannerDuration and not phase.finished,
	}
end

-- Retour au hub signalé par le serveur (MatchEvent ReturnToHub ou UB_MatchId effacé). Écran de fin affiché depuis
-- moins de End.EarlyReturnBelow : fin anticipée, l'écran reste (returned) ; sinon tout est refermé.
function EndModel.returned(state: State, now: number, ctx: Context)
	if state.phase == END then
		if state.returned then
			return
		end
		if state.shownAt ~= nil and now - (state.shownAt :: number) < ctx.ui.End.EarlyReturnBelow then
			state.returned = true
			return
		end
	end
	reset(state)
end

-- MatchEvent reçu (MvpStart, Results, Forfeit, ReturnToHub ; les autres sont ignorés).
function EndModel.onEvent(state: State, payload: any, now: number, ctx: Context)
	if type(payload) ~= "table" then
		return
	end
	local E = ctx.ui.MatchEvents
	local kind = payload.type
	if kind == E.Forfeit then
		if payload.winnerUserId == ctx.localUserId then
			state.forfeitWin = true
		end
	elseif kind == E.MvpStart then
		local valid = type(payload.userId) == "number"
			and type(payload.startAt) == "number"
			and type(payload.duration) == "number"
		if state.phase == IDLE and valid then
			state.phase = MVP
			state.mvp = {
				userId = payload.userId,
				fighterId = if type(payload.fighterId) == "string" then payload.fighterId else nil,
				startAt = payload.startAt,
				duration = payload.duration,
			}
			if type(payload.matchId) == "string" then
				state.matchId = payload.matchId
			end
		end
	elseif kind == E.Results then
		-- §3.12 « Vide » (nul : pas de MVP) et « Erreur » (MVP parti) : E-13 direct.
		state.results = payload
		state.resultsAt = now
		if state.matchId == nil and type(payload.matchId) == "string" then
			state.matchId = payload.matchId
		end
		enterEnd(state, now)
	elseif kind == E.ReturnToHub then
		EndModel.returned(state, now, ctx)
	end
end

-- Attribut UB_MatchId effacé : le serveur a renvoyé le joueur au hub. Posé à un autre match que celui affiché : le
-- joueur est reparti (écran gardé après une fin anticipée) ; l'ancien écran est refermé pour ne pas masquer le
-- nouveau match (préparation, HUD, bloc tactile).
function EndModel.onMatchId(state: State, value: any, now: number, ctx: Context)
	if type(value) ~= "string" or value == "" then
		EndModel.returned(state, now, ctx)
	elseif state.phase ~= IDLE and state.matchId ~= nil and value ~= state.matchId then
		reset(state)
	end
end

-- « Passer » (CA-MVP-002-2) : seulement pendant la cérémonie, après SkipAfter, une fois. Passe à E-13 pour ce
-- joueur seul (chargement tant que Results n'est pas arrivé). Renvoie (accepté, matchId à envoyer dans MvpSkip).
function EndModel.skip(state: State, now: number, ctx: Context): (boolean, string?)
	if state.phase ~= MVP or state.skipped or state.mvp == nil then
		return false, nil
	end
	if not EndModel.ceremony(state.mvp :: Mvp, now, ctx).skipVisible then
		return false, nil
	end
	state.skipped = true
	enterEnd(state, now)
	return true, state.matchId
end

-- Bouton « Retour au hub ». Le contrat n'a pas de requête de retour anticipé : avant le retour du serveur, le bouton
-- passe à l'état « en cours » (waiting) ; après une fin anticipée (returned), il ferme l'écran. Renvoie vrai si
-- l'écran se ferme.
function EndModel.pressReturn(state: State): boolean
	if state.phase ~= END then
		return false
	end
	if state.returned then
		reset(state)
		return true
	end
	state.waiting = true
	return false
end

-- Échéance du retour automatique (CA-NAV-009-2) : début de l'écran de fin côté serveur + Flow.EndScreenDuration.
-- Après « Passer », l'écran de fin du serveur ne commence qu'à la fin de la cérémonie (MatchFlow).
function EndModel.returnAt(state: State, ctx: Context): number?
	if state.shownAt == nil then
		return nil
	end
	local base = state.shownAt :: number
	if state.skipped and state.mvp ~= nil then
		base = math.max(base, EndModel.mvpEndAt(state.mvp :: Mvp, ctx))
	end
	return base + ctx.pvp.Flow.EndScreenDuration
end

-- Avance l'horloge : fin de cérémonie (RG-MVP-06, passage forcé à E-13) ; fin anticipée arrivée à échéance.
function EndModel.tick(state: State, now: number, ctx: Context)
	if state.phase == MVP and state.mvp ~= nil and now >= EndModel.mvpEndAt(state.mvp :: Mvp, ctx) then
		enterEnd(state, now)
	elseif state.phase == END and state.returned then
		local at = EndModel.returnAt(state, ctx)
		if at ~= nil and now >= at then
			reset(state)
		end
	end
end

-- §3.13 « Chargement » : bandeau connu avant Results (1v1, MVP = vainqueur selon Config.Mvp.Rule1v1).
function EndModel.provisionalResult(state: State, ctx: Context): string?
	if state.forfeitWin then
		return "forfeit_win"
	end
	local mvp = state.mvp
	if mvp ~= nil and ctx.mvp.Rule1v1 == "Winner" then
		return if mvp.userId == ctx.localUserId then "victory" else "defeat"
	end
	return nil
end

-- Bandeau 1,5 s, puis tableau (§3.13 « Déroulé ») ; Results arrivé plus tard : tableau dès son arrivée.
function EndModel.tableAt(state: State, ui: any): number
	return math.max((state.shownAt or 0) + ui.End.BannerFirst, state.resultsAt or 0)
end

-- Ce que montre UB_EndGui. `timed` : une horloge doit tourner (cérémonie, décompte du retour).
function EndModel.view(state: State, now: number, ctx: Context)
	local ui = ctx.ui
	local out = {
		mvpReason = state.phase == MVP,
		endReason = state.phase == END,
		letterbox = false,
		banner = false,
		skip = false,
		endVisible = state.phase == END,
		loading = false,
		error = false,
		resultKey = nil :: string?,
		table = false,
		autoReturn = nil :: number?,
		returnWaiting = false,
		timed = state.phase ~= IDLE,
	}
	if state.phase == MVP and state.mvp ~= nil then
		local c = EndModel.ceremony(state.mvp :: Mvp, now, ctx)
		out.letterbox = true
		out.banner = c.banner
		out.skip = c.skipVisible and not state.skipped
	elseif state.phase == END then
		local results = state.results
		out.loading = results == nil
		out.error = results == nil and state.shownAt ~= nil and now - (state.shownAt :: number) >= ui.End.ResultsTimeout
		if results ~= nil then
			out.resultKey = HudModel.resultKey(results.result, ui)
		else
			local provisional = EndModel.provisionalResult(state, ctx)
			out.resultKey = if provisional then ui.End.ResultKeys[provisional] else nil
		end
		out.table = results ~= nil and now >= EndModel.tableAt(state, ui)
		local at = EndModel.returnAt(state, ctx)
		out.autoReturn = if at ~= nil then Layout.countdown(at, now) else nil
		out.returnWaiting = state.waiting and not state.returned
	end
	return out
end

-- Tableau ----------------------------------------------------------------------------------------------------

-- 1v1 : au plus Modes.Duel.MaxPlayers lignes (seul mode de l'Alpha).
function EndModel.isDuel(rows: any, pvp: any): boolean
	local count = if type(rows) == "table" then #rows else 0
	return count <= pvp.Modes.Duel.MaxPlayers
end

-- 1v1 avec Config.Mvp.Rule1v1 = "Winner" : le MVP est le vainqueur (RG-MVP-01) ; pas de score à détailler.
function EndModel.winnerRule(results: any, ctx: Context): boolean
	local rows = if type(results) == "table" then results.rows else nil
	return EndModel.isDuel(rows, ctx.pvp) and ctx.mvp.Rule1v1 == "Winner"
end

local function number(value: any, placeholder: string): any
	return if type(value) == "number" then math.round(value) else placeholder
end

-- §3.13 lignes (joueur local d'abord, puis score décroissant : HudModel.endRows). En 1v1 avec la règle « Winner »,
-- la colonne Score MVP affiche « — » (maquette §3.13 ; le MVP est le vainqueur, MvpDetail = end.mvp_rule_1v1).
function EndModel.rows(results: any, ctx: Context, placeholder: string): { { [string]: any } }
	local data = if type(results) == "table" then results else {}
	local list = HudModel.endRows(data.rows, ctx.localUserId)
	local duel = EndModel.winnerRule(data, ctx)
	local mvpId = if type(data.mvpUserId) == "number" then data.mvpUserId else nil
	local out = {}
	for _, row in list do
		table.insert(out, {
			name = if type(row.name) == "string" then row.name else placeholder,
			fighterId = if type(row.fighterId) == "string" then row.fighterId else nil,
			ko = number(row.ko, placeholder),
			assists = number(row.assists, placeholder),
			damage = number(row.damage, placeholder),
			blocked = number(row.blocked, placeholder),
			score = if duel then placeholder else number(row.score, placeholder),
			isLocal = row.userId == ctx.localUserId,
			isMvp = row.mvp == true or (mvpId ~= nil and row.userId == mvpId),
		})
	end
	return out
end

-- §3.13 colonnes (largeurs de Config.UI.End.Columns) ; sous NarrowTablePx, Assist. et Bloqués passent sous le nom
-- (HudModel.endColumns) et les autres colonnes se partagent toute la largeur. x et w en échelle de la ligne.
function EndModel.columns(tableWidthPx: number, ui: any)
	local layout = HudModel.endColumns(tableWidthPx, ui)
	local total = 0
	for _, column in layout.columns do
		total += column.Width
	end
	local x = 0
	local out = {}
	for _, column in layout.columns do
		local w = if total > 0 then column.Width / total else 0
		table.insert(out, { key = column.Key, field = column.Field, x = x, w = w })
		x += w
	end
	return { narrow = layout.narrow, columns = out, stacked = layout.stacked }
end

-- §3.13 Rewards : masqué si UI.ShowProgression = false (PO-03) ; note selon Results.rewards.reason.
function EndModel.rewards(results: any, ui: any)
	local rewards = if type(results) == "table" then results.rewards else nil
	local valid = type(rewards) == "table"
	return {
		visible = ui.ShowProgression == true and valid,
		xp = if valid and type(rewards.xp) == "number" then rewards.xp else 0,
		shards = if valid and type(rewards.shards) == "number" then rewards.shards else 0,
		noteKey = HudModel.rewardNoteKey(rewards, ui),
	}
end

-- end.mvp_formula (modes autres que le 1v1, vague B) : poids reçus dans Results.mvpWeights, jamais en dur (RG-MVP-05).
function EndModel.formulaArgs(weights: any): { [string]: number }?
	if type(weights) ~= "table" then
		return nil
	end
	local names = {
		ko = "KO",
		assist = "Assist",
		dmg = "DamageDealt",
		block = "DamageBlocked",
		win = "Victory",
		surv = "Survival",
	}
	local out: { [string]: number } = {}
	for arg, field in names do
		local value = weights[field]
		if type(value) ~= "number" then
			return nil
		end
		out[arg] = value
	end
	return out
end

-- Clé du nom d'un combattant (fighter.<id>.name), sinon common.placeholder_value. `strings` = module Strings.
function EndModel.fighterKey(fighterId: any, strings: any): string
	if type(fighterId) == "string" then
		local key = strings.fighterKey(fighterId, "name")
		if strings.has(key) then
			return key
		end
	end
	return "common.placeholder_value"
end

-- §3.12 MvpBanner : mvp.banner { name, fighter }.
function EndModel.bannerArgs(mvp: Mvp?, name: string, strings: any): { [string]: any }
	local fighterId = if mvp then mvp.fighterId else nil
	return { name = name, fighter = strings.get(EndModel.fighterKey(fighterId, strings)) }
end

return EndModel
