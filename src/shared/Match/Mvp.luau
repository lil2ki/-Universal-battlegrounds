--!strict
-- Match/Mvp : score et choix du MVP, chronologie de la cérémonie (FON-MVP-001, FON-MVP-002 ; RG-MVP-01 à 07). Pur.
-- 1v1 : MVP = vainqueur, forfait compris (Rule1v1 = "Winner") ; nul ou abandon : pas de MVP (P-03).
-- Le score RG-MVP-02 est calculé pour l'affichage (RG-MVP-05) avec Config.Mvp.ScoreWeights, jamais en dur.

export type Stats = {
	ko: number,
	assists: number,
	damageDealt: number,
	damageBlocked: number,
	deaths: number,
	victory: boolean,
	survived: boolean,
	firstKOAt: number?,
}
export type Weights = {
	KO: number,
	Assist: number,
	DamageDealt: number,
	DamageBlocked: number,
	Victory: number,
	Survival: number,
}
export type Timeline = {
	startAt: number,
	bannerAt: number,
	skipAt: number,
	endAt: number,
	duration: number,
}

local Mvp = {}

local function flag(value: boolean): number
	return if value then 1 else 0
end

-- Score = KO + assistances + dégâts infligés + dégâts empêchés + victoire + survie, pondérés (RG-MVP-02).
function Mvp.score(stats: Stats, weights: Weights): number
	return weights.KO * stats.ko
		+ weights.Assist * stats.assists
		+ weights.DamageDealt * stats.damageDealt
		+ weights.DamageBlocked * stats.damageBlocked
		+ weights.Victory * flag(stats.victory)
		+ weights.Survival * flag(stats.survived)
end

-- MVP d'un match 1v1 selon la règle configurée. kind : "Win" | "Forfeit" | "Draw" | "Abandoned".
function Mvp.pick1v1(rule: string, kind: string, winnerUserId: number?): number?
	if rule ~= "Winner" then
		return nil
	end
	if (kind == "Win" or kind == "Forfeit") and winnerUserId ~= nil then
		return winnerUserId
	end
	return nil
end

-- MVP au score (FFA / 2v2, vague B) avec départage RG-MVP-03 ; égalité parfaite : pas de MVP.
function Mvp.pickByScore(rows: { { userId: number, stats: Stats } }, weights: Weights): number?
	local best: { userId: number, stats: Stats }? = nil
	local tied = false
	local function compare(a: { userId: number, stats: Stats }, b: { userId: number, stats: Stats }): number
		local sa, sb = Mvp.score(a.stats, weights), Mvp.score(b.stats, weights)
		if sa ~= sb then
			return if sa > sb then 1 else -1
		end
		if a.stats.damageDealt ~= b.stats.damageDealt then
			return if a.stats.damageDealt > b.stats.damageDealt then 1 else -1
		end
		if a.stats.deaths ~= b.stats.deaths then
			return if a.stats.deaths < b.stats.deaths then 1 else -1
		end
		local ka, kb = a.stats.firstKOAt, b.stats.firstKOAt
		if ka ~= nil and (kb == nil or ka < kb) then
			return 1
		end
		if kb ~= nil and (ka == nil or kb < ka) then
			return -1
		end
		return 0
	end
	for _, row in rows do
		if best == nil then
			best = row
		else
			local c = compare(row, best :: any)
			if c > 0 then
				best, tied = row, false
			elseif c == 0 then
				tied = true
			end
		end
	end
	if best == nil or tied then
		return nil
	end
	return (best :: any).userId
end

-- Chronologie commune (RG-MVP-07) : T0 = envoi + StartDelay ; bandeau et animation à T0 + CameraTravel ;
-- « Passer » à T0 + SkipAfter ; fin à T0 + CameraTravel + DefaultAnimationDuration + OutroDuration,
-- bornée par MaxDuration (RG-MVP-06).
function Mvp.timeline(ceremony: any, sentAt: number): Timeline
	local startAt = sentAt + ceremony.StartDelay
	local duration = ceremony.CameraTravel + ceremony.DefaultAnimationDuration + ceremony.OutroDuration
	duration = math.min(duration, ceremony.MaxDuration)
	return {
		startAt = startAt,
		bannerAt = startAt + ceremony.CameraTravel,
		skipAt = startAt + ceremony.SkipAfter,
		endAt = startAt + duration,
		duration = duration,
	}
end

return Mvp
