--!strict
-- Match/Rewards : calcul des gains d'un match 1v1 et anti-farm (RG-PVP-02, RG-PVP-11 ; alpha-gameplay.md §7.6). Pur.
-- Alpha (P-04) : les gains sont calculés, journalisés et affichés ; leur attribution relève de la vague B.
-- Raisons transmises à l'écran de fin : "none" (normal), "antifarm", "halved", "forfeit", "abandon".

export type PlayerInput = { userId: number, ko: number, damageDealt: number, present: boolean }
export type Input = {
	kind: string, -- "Win" | "Forfeit" | "Draw" | "Abandoned"
	winnerUserId: number?,
	mvpUserId: number?,
	duration: number, -- durée de combat (s), depuis le premier « COMBAT ! »
	priorMatches: number, -- matchs déjà joués contre le même adversaire dans la fenêtre AntiFarm
	players: { PlayerInput },
}
export type Reward = { xp: number, shards: number, reason: string }

local Rewards = {}

local function zero(reason: string): Reward
	return { xp = 0, shards = 0, reason = reason }
end

function Rewards.compute(input: Input, rules: { Rewards: any, Forfeit: any, AntiFarm: any }): { [number]: Reward }
	local base, forfeit, antiFarm = rules.Rewards, rules.Forfeit, rules.AntiFarm
	local out: { [number]: Reward } = {}

	if input.kind == "Abandoned" then
		for _, p in input.players do
			out[p.userId] = zero("abandon")
		end
		return out
	end

	-- Anti-farm : match trop court ET perdant(s) sans dégâts significatifs -> aucun gain pour personne.
	local losersDamage = 0
	local hasLoser = false
	for _, p in input.players do
		if p.userId ~= input.winnerUserId then
			hasLoser = true
			losersDamage = math.max(losersDamage, p.damageDealt)
		end
	end
	if hasLoser and input.duration < antiFarm.MinMatchDuration and losersDamage < antiFarm.LoserMinDamage then
		for _, p in input.players do
			out[p.userId] = zero("antifarm")
		end
		return out
	end

	local repeated = input.priorMatches >= antiFarm.SameOpponentMatchLimit
	for _, p in input.players do
		local isWinner = p.userId == input.winnerUserId
		if input.kind == "Forfeit" and not isWinner then
			out[p.userId] = zero("abandon") -- RG-PVP-11 : le partant ne reçoit rien
			continue
		end
		local xp, shards
		if input.kind == "Draw" then
			xp, shards = base.DrawXP, base.DrawShards
		elseif isWinner then
			xp, shards = base.WinXP, base.WinShards
		else
			xp, shards = base.LossXP, base.LossShards
		end
		xp += base.PerKOXP * p.ko
		if p.userId == input.mvpUserId then
			xp += base.MvpXP
			shards += base.MvpShards
		end
		local reason = "none"
		if input.kind == "Forfeit" then
			xp *= forfeit.WinnerRewardMultiplier
			shards *= forfeit.WinnerRewardMultiplier
			reason = "forfeit"
		end
		if repeated then
			xp *= antiFarm.SameOpponentMultiplier
			shards *= antiFarm.SameOpponentMultiplier
			if reason == "none" then
				reason = "halved"
			end
		end
		out[p.userId] = { xp = math.floor(xp), shards = math.floor(shards), reason = reason }
	end
	return out
end

-- Historique des affrontements de l'instance (fenêtre glissante SameOpponentWindow).
export type History = {
	record: (self: History, a: number, b: number, now: number) -> (),
	count: (self: History, a: number, b: number, now: number, window: number) -> number,
	_pairs: { [string]: { number } },
}

local History = {}
History.__index = History

local function pairKey(a: number, b: number): string
	if a < b then
		return tostring(a) .. ":" .. tostring(b)
	end
	return tostring(b) .. ":" .. tostring(a)
end

function Rewards.newHistory(): History
	return setmetatable({ _pairs = {} }, History) :: any
end

function History.record(self: History, a: number, b: number, now: number)
	local key = pairKey(a, b)
	local list = self._pairs[key] or {}
	table.insert(list, now)
	self._pairs[key] = list
end

function History.count(self: History, a: number, b: number, now: number, window: number): number
	local key = pairKey(a, b)
	local list = self._pairs[key]
	if list == nil then
		return 0
	end
	local kept = {}
	for _, at in list do
		if now - at <= window then
			table.insert(kept, at)
		end
	end
	self._pairs[key] = if #kept > 0 then kept else nil
	return #kept
end

return Rewards
