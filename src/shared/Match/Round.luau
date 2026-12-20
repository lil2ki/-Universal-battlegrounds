--!strict
-- Match/Round : résolution d'un round 1v1 (FON-PVP-004, FON-PVP-006 ; alpha-gameplay.md §7.4 point 3). Module pur.
-- Ordre : KO simultanés -> égalité ; un KO -> le survivant ; chrono à 0 -> plus haut pourcentage de PV,
-- égalité si l'écart est < HpTieEpsilon. Un KO dans le même pas que la fin du chrono l'emporte si
-- KOPrecedenceOverTimeout. Les PV sont exprimés sur le même maximum de référence (Config.Combat.Health.Max).

export type Side = "A" | "B" | "Draw"
export type Reason = "DoubleKO" | "KO" | "Timeout" | "TimeoutDraw"
export type Rules = { HpTieEpsilon: number, KOPrecedenceOverTimeout: boolean }

local Round = {}

function Round.resolve(
	hpA: number,
	hpB: number,
	koA: boolean,
	koB: boolean,
	timeUp: boolean,
	rules: Rules
): (Side?, Reason?)
	if koA and koB then
		return "Draw", "DoubleKO"
	end
	if (koA or koB) and (rules.KOPrecedenceOverTimeout or not timeUp) then
		if koA then
			return "B", "KO"
		end
		return "A", "KO"
	end
	if timeUp then
		local diff = hpA - hpB
		if math.abs(diff) < rules.HpTieEpsilon then
			return "Draw", "TimeoutDraw"
		end
		if diff > 0 then
			return "A", "Timeout"
		end
		return "B", "Timeout"
	end
	return nil, nil
end

-- Fin de match après un round : vainqueur (index d'équipe), "Draw" (MaxRounds atteint) ou nil (round suivant).
function Round.matchOutcome(
	wins: { number },
	roundsPlayed: number,
	rules: { RoundsToWin: number, MaxRounds: number }
): (number | "Draw")?
	for team, count in wins do
		if count >= rules.RoundsToWin then
			return team
		end
	end
	if roundsPlayed >= rules.MaxRounds then
		return "Draw"
	end
	return nil
end

return Round
