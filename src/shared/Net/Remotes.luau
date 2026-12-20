--!strict
-- Net/Remotes : déclaration centralisée et unique de tous les Remotes (contrats : architecture-v1.md §4).
-- Ajouter un Remote = une entrée ici + une limite dans Config/Net.RateLimits (si ToServer). Rien d'autre.
-- Convention : un seul argument par envoi (table `payload`), validé par Net/Schema avant tout traitement.
-- Les valeurs d'état continues (PV, garde, Éveil, état du combattant) ne passent pas par un Remote :
-- elles sont répliquées par attributs serveur sur le Player (voir architecture-v1.md §5).

local Schema = require("./Schema")
local NetConfig = require("../Config/Net")
local CombatConfig = require("../Config/Combat")
local FightersConfig = require("../Config/Fighters")

export type Direction = "ToServer" | "ToClient"
export type RemoteDef = {
	name: string,
	direction: Direction,
	class: "RemoteEvent" | "UnreliableRemoteEvent",
	schema: Schema.Spec?,
	doc: string,
}

local B = NetConfig.Bounds
local MIN_INDEX = 1

local aim = Schema.vector3({ minMagnitude = B.UnitVectorMinMagnitude, maxMagnitude = B.UnitVectorTolerance })
local position = Schema.vector3({ maxCoordinate = B.WorldCoordinateMax })
local seq = Schema.integer(0, B.AttackSequenceMax)
local id = Schema.string(B.IdMaxLength)
local shortString = Schema.string(B.ShortStringMax)

local list: { RemoteDef } = {
	-- Client -> serveur : intentions (RG-GEN-01). Le serveur revalide état, cooldown, portée.
	{
		name = "CombatM1",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ step = Schema.integer(MIN_INDEX, #CombatConfig.M1.Damage), aim = aim, seq = seq }),
		doc = "FON-CBT-001 : coup M1 n° step vers aim",
	},
	{
		name = "CombatHeavy",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ aim = aim, seq = seq }),
		doc = "FON-CBT-002 : attaque lourde",
	},
	{
		name = "CombatBlock",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ active = Schema.boolean() }),
		doc = "FON-CBT-003/004 : début (true) ou fin (false) de garde",
	},
	{
		name = "CombatHitClaim",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ seq = seq, target = Schema.instance("Model") }),
		doc = "FON-CBT-006 : annonce de coup (hit claim) pour l'attaque seq ; acceptée si portée + tolérance",
	},
	{
		name = "AbilityCast",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({
			slot = Schema.integer(MIN_INDEX, FightersConfig.AbilitySlots),
			aim = aim,
			point = Schema.optional(position),
			seq = seq,
		}),
		doc = "FON-CHR-001 : capacité du slot, direction, point visé optionnel",
	},
	{
		name = "UltimateCast",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ aim = aim, seq = seq }),
		doc = "FON-ULT-001 : ultime (jauge d'Éveil pleine, vérifiée serveur)",
	},
	{
		name = "Dash",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({
			kind = Schema.enum({ "Offensive", "Defensive", "Lateral" }),
			direction = aim,
			target = Schema.optional(Schema.instance("Model")),
			aerial = Schema.boolean(),
		}),
		doc = "FON-DSH-001 : type proposé par le client, reclassé par le serveur (tolérance Config.Dash)",
	},
	{
		name = "FighterSelect",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ fighterId = Schema.string(FightersConfig.IdMaxLength) }),
		doc = "FON-NAV-003 / RG-CHR-03 : équiper un combattant (hub, hors file)",
	},
	{
		name = "MatchClientReady",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ matchId = id }),
		doc = "RG-PVP-08 : le client a chargé l'arène",
	},
	{
		name = "MvpSkip",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({ matchId = id }),
		doc = "FON-MVP-002 A1 : passer la cérémonie",
	},
	{
		name = "SettingsUpdate",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({
			key = Schema.enum({
				"DashKey",
				"Language",
				"MusicVolume",
				"SfxVolume",
				"MvpMusicVolume",
				"ScreenShake",
				"ReducedFlashes",
				"VfxQuality",
			}),
			value = Schema.union({
				Schema.number({ min = 0, max = B.SettingVolumeMax }),
				Schema.boolean(),
				shortString,
			}),
		}),
		doc = "FON-NAV-006 : un paramètre ; liste des clés provisoire, alignée sur T-007",
	},
	{
		name = "ProfileRequest",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({}),
		doc = "FON-PRG-001 : le client demande sa vue complète (ProfileSync) ; lecture seule, payload vide",
	},
	{
		name = "AdminCommand",
		direction = "ToServer",
		class = "RemoteEvent",
		schema = Schema.struct({
			command = shortString,
			args = Schema.array(Schema.union({ shortString, Schema.number() }), B.AdminArgsMax),
		}),
		doc = "FON-ADM-001 : commande admin ; UserId vérifié serveur (RG-ADM-01)",
	},

	-- Serveur -> client : payloads construits par le serveur. Pas de validation d'entrée ;
	-- tout envoi client sur ces Remotes est refusé (wrong_direction).
	{
		name = "IntentResult",
		direction = "ToClient",
		class = "RemoteEvent",
		doc = "Réponse à une intention refusée : { remote, seq?, reason } -> le client annule (RG-GEN-02)",
	},
	{
		name = "CombatFx",
		direction = "ToClient",
		class = "UnreliableRemoteEvent",
		doc = "Effets visuels/sonores : { kind, source, target?, position?, fxId } ; perte tolérée, < 900 octets",
	},
	{
		name = "CombatEvent",
		direction = "ToClient",
		class = "RemoteEvent",
		doc = "Événements de combat fiables : impact, KO, knockback (position finale), libération anti-combo",
	},
	{
		name = "MatchEvent",
		direction = "ToClient",
		class = "RemoteEvent",
		doc = "Disques, décompte, préparation, rounds, MVP (instant de départ serveur), fin de match",
	},
	{
		name = "ProfileSync",
		direction = "ToClient",
		class = "RemoteEvent",
		doc = "Vue du profil pour son propriétaire (complète au chargement, partielle ensuite)",
	},
	{
		name = "Notify",
		direction = "ToClient",
		class = "RemoteEvent",
		doc = "Message court : { key, args? } ; key = clé de traduction (RG-GEN-08)",
	},
}

local byName: { [string]: RemoteDef } = {}
for _, def in list do
	assert(byName[def.name] == nil, "Remote en double : " .. def.name)
	byName[def.name] = def
end

return {
	list = list,
	byName = byName,
}
