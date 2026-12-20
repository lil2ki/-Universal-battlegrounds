--!strict
-- Combat/Credit : attribution des KO et des assistances (FON-CBT-007 règles 3 et 4, RG-CBT-14/15).
-- Historique par victime des dégâts reçus { source, amount, t }. Pur, testé sous Lune.

local CombatConfig = require("../Config/Combat")

export type Entry = { source: any, amount: number, t: number }
export type History = { Entry }

local Credit = {}

local function horizon(): number
	return math.max(CombatConfig.Credit.KOWindow, CombatConfig.Credit.AssistWindow)
end

-- Ajoute une entrée et retire celles plus anciennes que la plus grande fenêtre.
function Credit.record(history: History, source: any, amount: number, t: number)
	if source == nil or not (amount > 0) then
		return
	end
	table.insert(history, { source = source, amount = amount, t = t })
	local limit = t - horizon()
	while #history > 0 and history[1].t < limit do
		table.remove(history, 1)
	end
end

-- Tueur : dernière source ayant infligé des dégâts dans KOWindow (sinon nil = KO environnemental).
-- Assistances : autres sources ayant infligé au moins AssistMinDamage dans AssistWindow.
function Credit.resolve(history: History, now: number): (any, { any })
	local cfg = CombatConfig.Credit
	local killer = nil
	for index = #history, 1, -1 do
		local entry = history[index]
		if now - entry.t <= cfg.KOWindow then
			killer = entry.source
			break
		end
	end
	local totals: { [any]: number } = {}
	for _, entry in history do
		if now - entry.t <= cfg.AssistWindow and entry.source ~= killer then
			totals[entry.source] = (totals[entry.source] or 0) + entry.amount
		end
	end
	local assists = {}
	for source, total in totals do
		if total >= cfg.AssistMinDamage then
			table.insert(assists, source)
		end
	end
	return killer, assists
end

return Credit
