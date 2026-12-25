--!strict
-- Combat/M1Gate (client) : filtre local des appuis M1 (T-018 ; alpha-gameplay.md §2.3 buffer M1, V-02 et V-04,
-- §3.1 règles 1 et 2). Il applique la règle du serveur (Fighter.tryM1) sur l'horloge locale, avec la chronologie
-- nominale : sans M1 local en cours, l'appui part tout de suite ; pendant un M1 local, un appui arrivé au plus
-- InputBuffer avant la fin nominale du coup est envoyé et mémorisé, et le coup suivant démarre localement à cette fin
-- nominale (son animation part à cet instant, pas à l'appui). Le serveur reste seul juge : ce filtre évite d'envoyer
-- un appui qu'il refuserait (et les points de suspicion d'un client honnête, V-03).
-- Module pur, sans service Roblox ni accès à `game` : la configuration (Config.Combat) est passée à new.
-- Testé sous Lune (tests/CombatM1Gate.spec.luau). CombatController garde l'envoi, l'animation et les annonces de coup.
--
-- Usage (CombatController) :
--   gate = M1Gate.new(Config.Combat)
--   plan, started = M1Gate.press(gate, now, état répliqué)  plan nil = refus local ; started = coup mémorisé démarré
--   M1Gate.commit(gate, plan, seq) -> Started?              après l'envoi réussi ; coup à animer tout de suite
--   M1Gate.update(gate, now) -> Started?                    à chaque image : démarrage local d'un coup mémorisé
--   M1Gate.refused(gate, seq, now) -> ("pending" | "current" | nil, Started?)   IntentResult du serveur
--   M1Gate.cancel(gate, now)                                coup local annulé (coup reçu, refus de la lourde)
--   M1Gate.abandon(gate, now), M1Gate.onState(gate, état, now)        abandon silencieux (V-02)
--   M1Gate.serverStarted(gate, seq, step)                   numéro de coup imposé par le serveur (I-3 de T-009)

export type Plan = { queued: boolean, step: number, startAt: number, at: number }
export type Started = { seq: number, step: number, startAt: number }

local NEVER = -math.huge

-- États répliqués où un appui peut partir (règle client de T-009 ; la fin de dash offensif est jugée par le serveur).
local ALLOWED: { [string]: boolean } = { Neutral = true, AttackActive = true, AttackRecovery = true, Dashing = true }
-- États répliqués compatibles avec un M1 local en cours. Tout autre état (stun, ragdoll, relevé, cinématique, mort,
-- dash, garde...) signifie que le serveur a interrompu ou coupé le coup : l'appui mémorisé est abandonné (V-02).
local KEEP: { [string]: boolean } = { Neutral = true, AttackActive = true, AttackRecovery = true }

local M1Gate = {}

function M1Gate.new(combat: any): any
	local m1 = combat.M1
	return {
		m1 = m1,
		margin = combat.Tech.M1GateMargin,
		cadence = m1.Startup + m1.Active + m1.Recovery, -- même somme que la fin nominale du serveur (Fighter._startM1)
		seq = nil :: number?, -- appui du coup local en cours, ou du dernier coup
		step = 0, -- numéro de ce coup ; 0 = chaîne remise à zéro
		startAt = NEVER, -- début nominal de ce coup (ServerMinInterval depuis le dernier début local)
		endAt = NEVER, -- fin nominale de sa récupération (fenêtre du buffer, index de chaîne)
		endLagUntil = NEVER, -- fin nominale du 4e coup + EndLag
		pending = nil :: any, -- appui mémorisé et envoyé : { seq, step, startAt (= endAt), at (instant d'envoi) }
	}
end

local function begin(g: any, seq: number, step: number, at: number)
	g.seq = seq
	g.step = step
	g.startAt = at
	g.endAt = at + g.cadence
	if step >= g.m1.HitCount then
		g.endLagUntil = g.endAt + g.m1.EndLag
	end
end

-- Règle de chaîne du client (§3.1 règle 2, sur la fin nominale du coup précédent).
local function nextStep(g: any, at: number): number
	local m1 = g.m1
	if g.step > 0 and g.step < m1.HitCount and at <= g.endAt + m1.ChainWindow then
		return g.step + 1
	end
	return 1
end

-- Un M1 local est-il en cours (avant la fin nominale de sa récupération) ?
function M1Gate.inProgress(g: any, now: number): boolean
	return now < g.endAt
end

-- Démarrage local d'un appui mémorisé, à la fin nominale du coup précédent. Retourne le coup à animer, ou nil.
function M1Gate.update(g: any, now: number): Started?
	local p = g.pending
	if p == nil or now < p.startAt then
		return nil
	end
	g.pending = nil
	begin(g, p.seq, p.step, p.startAt)
	return { seq = p.seq, step = p.step, startAt = p.startAt }
end

-- Décision pour un appui à `now` avec l'état répliqué `state`. Retourne le plan (nil = refus local : rien n'est
-- envoyé) et, s'il y en a un, le coup mémorisé qui vient de démarrer (à animer par l'appelant).
function M1Gate.press(g: any, now: number, state: string): (Plan?, Started?)
	local started = M1Gate.update(g, now)
	local m1 = g.m1
	if not ALLOWED[state] then
		return nil, started
	end
	if now < g.endAt then
		-- M1 local en cours : 4e coup, appui déjà mémorisé ou appui trop tôt -> refus ; sinon envoi et mémorisation.
		if g.step >= m1.HitCount or g.pending ~= nil or now < g.endAt - m1.InputBuffer + g.margin then
			return nil, started
		end
		return { queued = true, step = nextStep(g, g.endAt), startAt = g.endAt, at = now }, started
	end
	-- Aucun M1 local en cours : contrôles de T-009 (état, EndLag, ServerMinInterval depuis le dernier début local).
	if now < g.endLagUntil + g.margin or now - g.startAt < m1.ServerMinInterval + g.margin then
		return nil, started
	end
	return { queued = false, step = nextStep(g, now), startAt = now, at = now }, started
end

-- Enregistre un appui envoyé. Retourne le coup à animer tout de suite (appui immédiat), ou nil (appui mémorisé).
function M1Gate.commit(g: any, plan: Plan, seq: number): Started?
	if plan.queued then
		g.pending = { seq = seq, step = plan.step, startAt = plan.startAt, at = plan.at }
		return nil
	end
	begin(g, seq, plan.step, plan.startAt)
	return { seq = seq, step = plan.step, startAt = plan.startAt }
end

-- Annulation du coup local (coup reçu, refus de la lourde) : la chaîne repart à 1, l'appui mémorisé est abandonné.
function M1Gate.cancel(g: any, now: number)
	g.pending = nil
	g.step = 0
	if now < g.endAt then
		g.endAt = now
	end
end

-- Abandon silencieux (V-02) : l'appui mémorisé est effacé et le coup local en cours s'arrête (index de chaîne gardé,
-- comme le serveur pour un coup coupé pendant sa récupération). Retourne true si quelque chose était en cours.
function M1Gate.abandon(g: any, now: number): boolean
	local had = g.pending ~= nil or now < g.endAt
	g.pending = nil
	if now < g.endAt then
		g.endAt = now
	end
	return had
end

-- Changement de l'état répliqué : abandon si l'état quitte l'attaque (V-02).
function M1Gate.onState(g: any, state: string, now: number): boolean
	if KEEP[state] then
		return false
	end
	return M1Gate.abandon(g, now)
end

-- Refus serveur (IntentResult) de l'appui `seq` : "pending" si c'était l'appui mémorisé (rien n'a démarré),
-- "current" si c'était le coup local en cours ou le dernier coup (annulé, chaîne remise à 1), nil sinon.
-- Coup en cours refusé alors qu'un appui mémorisé est déjà envoyé : le serveur n'a jamais démarré le coup refusé, il
-- reçoit donc cet appui comme un appui immédiat (§3.1 règle 1, rien à abandonner côté serveur). L'appui devient le
-- coup local en cours, daté de son envoi comme tout appui immédiat ; il est retourné s'il est encore en cours (à
-- animer). L'abandonner désynchroniserait le client d'un coup : refus m1_interval d'un client honnête (V-03, T-018).
function M1Gate.refused(g: any, seq: number, now: number): (string?, Started?)
	local p = g.pending
	if p ~= nil and p.seq == seq then
		g.pending = nil
		return "pending", nil
	end
	if g.seq == seq then
		M1Gate.cancel(g, now)
		if p == nil then
			return "current", nil
		end
		begin(g, p.seq, nextStep(g, p.at), p.at)
		if now < g.endAt then
			return "current", { seq = p.seq, step = g.step, startAt = p.at }
		end
		return "current", nil
	end
	return nil, nil
end

-- Le serveur fait foi pour le numéro de coup (I-3 de T-009, CombatEvent AttackStarted).
function M1Gate.serverStarted(g: any, seq: number, step: number)
	local p = g.pending
	if g.seq == seq then
		g.step = step
		if step >= g.m1.HitCount then
			g.endLagUntil = math.max(g.endLagUntil, g.endAt + g.m1.EndLag)
		end
	elseif p ~= nil and p.seq == seq then
		p.step = step
	end
end

return M1Gate
