--!strict
-- Profile/Template : schéma du profil v1, profil par défaut, fusion et invariants (FON-PRG-001, -004, -008).
-- Module pur (testé sous Lune). Toute évolution du schéma incrémente Config.Profile.SchemaVersion
-- et ajoute une étape dans Profile/Migrations (RG-PRG-03). Structure : architecture-v1.md §6.

local FightersConfig = require("../Config/Fighters")
local ProfileConfig = require("../Config/Profile")
local Tables = require("./Tables")

-- FON-PRG-004 : statistiques globales et par combattant (mises à jour par le gestionnaire de match).
export type Stats = {
	matches: number,
	wins: number,
	losses: number,
	abandons: number,
	kos: number,
	assists: number,
	deaths: number,
	damageDealt: number,
	damageBlocked: number,
	mvps: number,
	winStreak: number,
	bestWinStreak: number,
}

export type Profile = {
	schema: number,
	userId: number,
	createdAt: number,
	lastLogin: number,
	fighters: { equipped: string, mastery: { [string]: any } },
	inventory: { skins: { string }, emotes: { string }, mvp: { string }, titles: { string } },
	-- emoteSlots : liste d'identifiants (8 emplacements, "" = vide), remplie par la fiche cosmétiques (vague B)
	equipment: { skinByFighter: { [string]: string }, emoteSlots: { string }, mvpAnimation: string, title: string },
	progression: {
		xp: number,
		level: number,
		shards: number,
		dailyStreak: number,
		lastDailyDay: number,
		tutorialDone: boolean,
	},
	stats: { global: Stats, byFighter: { [string]: Stats } },
	-- Paramètres (FON-NAV-006) : seules les valeurs choisies par le joueur sont stockées ; une clé absente
	-- signifie « valeur par défaut du client » (ex. dashKey absent => écran E-02, alpha-ux.md §3.2).
	settings: { [string]: any },
	purchases: { receipts: { string }, passes: { [string]: boolean } },
	rewardedMatches: { string },
}

local Template = {}

Template.STAT_FIELDS = table.freeze({
	"matches",
	"wins",
	"losses",
	"abandons",
	"kos",
	"assists",
	"deaths",
	"damageDealt",
	"damageBlocked",
	"mvps",
	"winStreak",
	"bestWinStreak",
})

function Template.newStats(): Stats
	local stats = {}
	for _, field in Template.STAT_FIELDS do
		stats[field] = 0
	end
	return (stats :: any) :: Stats
end

-- Profil par défaut d'un nouveau joueur (aucun cosmétique à l'Alpha, combattant par défaut de la configuration).
function Template.create(userId: number, now: number): Profile
	return {
		schema = ProfileConfig.SchemaVersion,
		userId = userId,
		createdAt = now,
		lastLogin = now,
		fighters = { equipped = FightersConfig.DefaultFighterId, mastery = {} },
		inventory = { skins = {}, emotes = {}, mvp = {}, titles = {} },
		equipment = { skinByFighter = {}, emoteSlots = {}, mvpAnimation = "", title = "" },
		progression = { xp = 0, level = 1, shards = 0, dailyStreak = 0, lastDailyDay = 0, tutorialDone = false },
		stats = { global = Template.newStats(), byFighter = {} },
		settings = {},
		purchases = { receipts = {}, passes = {} },
		rewardedMatches = {},
	}
end

-- Une table de gabarit vide ({}) est une liste ou un dictionnaire libre : on ne la parcourt pas.
local function isRecord(value: any): boolean
	return type(value) == "table" and next(value) ~= nil
end

local function reconcileInto(data: { [any]: any }, template: { [any]: any }, path: string, fixed: { string })
	for key, default in template do
		local current = data[key]
		local childPath = path .. "." .. tostring(key)
		-- Champ absent (nil) ou de mauvais type : remplacé par la valeur par défaut.
		if type(current) ~= type(default) then
			data[key] = Tables.deepCopy(default)
			table.insert(fixed, childPath)
		elseif isRecord(default) then
			reconcileInto(current, default, childPath, fixed)
		end
	end
end

-- Fusion : complète les champs absents (ou de mauvais type) avec le profil par défaut, sans écraser
-- les valeurs existantes ni supprimer les champs inconnus. Retourne la liste des chemins corrigés.
function Template.reconcile(data: { [any]: any }, userId: number, now: number): { string }
	local fixed = {}
	reconcileInto(data, Template.create(userId, now) :: any, "profile", fixed)
	for fighterId, stats in data.stats.byFighter do
		if type(stats) == "table" then
			reconcileInto(stats, Template.newStats() :: any, "profile.stats.byFighter." .. tostring(fighterId), fixed)
		end
	end
	return fixed
end

local function isNonNegativeInteger(value: any): boolean
	return type(value) == "number" and value == value and value >= 0 and value % 1 == 0 and value ~= math.huge
end

-- Invariants vérifiés après chaque modification (RG-PRG-12 : solde jamais négatif).
function Template.validate(profile: any): (boolean, string?)
	if type(profile) ~= "table" or type(profile.progression) ~= "table" then
		return false, "structure"
	end
	local progression = profile.progression
	if not isNonNegativeInteger(progression.shards) then
		return false, "shards"
	end
	if not isNonNegativeInteger(progression.xp) then
		return false, "xp"
	end
	if not isNonNegativeInteger(progression.level) or progression.level < 1 then
		return false, "level"
	end
	if type(profile.fighters) ~= "table" or type(profile.fighters.equipped) ~= "string" then
		return false, "fighters"
	end
	if type(profile.settings) ~= "table" then
		return false, "settings"
	end
	return true, nil
end

-- Statistiques d'un combattant, créées à la demande (à appeler dans ProfileService.update).
function Template.fighterStats(profile: Profile, fighterId: string): Stats
	local stats = profile.stats.byFighter[fighterId]
	if stats == nil then
		stats = Template.newStats()
		profile.stats.byFighter[fighterId] = stats
	end
	return stats
end

-- Idempotence (rewardedMatches RG-PVP-10, receipts RG-SHP-03) : ajoute `id` à une liste bornée
-- (les plus anciens sortent). Retourne false si `id` était déjà présent (gain déjà accordé).
function Template.markOnce(list: { string }, id: string, maxKept: number): boolean
	if table.find(list, id) ~= nil then
		return false
	end
	table.insert(list, id)
	while #list > maxKept do
		table.remove(list, 1)
	end
	return true
end

return Template
