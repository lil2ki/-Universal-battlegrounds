--!strict
-- Config/Audio : catégories, priorités, polyphonie et table des sons de l'Alpha (T-016).
-- Sources : CdCF FON-AUD-001 / 002, RG-AUD-01 / 02, ENF-ACC-001 / 004 ; docs/05-Design/alpha-assets.md (lignes UB_SFX_*).
-- Les identifiants Roblox ne sont jamais ici : le lecteur lit Shared.Assets (généré depuis le manifeste).
-- Module pur : requis par chemin (../Config/Audio) dans les tests et par instance (Shared.Config.Audio) en jeu.
-- Valeurs de mixage [EQ] : réglage à l'écoute par le propriétaire (critère « impacts au-dessus de la musique »).

-- Niveaux de priorité (RG-AUD-02) : plus grand = plus important.
local Priority = {
	UltWarning = 4, -- avertissement d'ultime
	SelfImpact = 3, -- impacts subis par le joueur local
	OwnAction = 2, -- sons de ses propres actions
	OtherAction = 1, -- actions des autres
	Ambience = 0, -- ambiance, musique
}

-- Repli quand le contenu n'est pas publié : "silent" (PH-S0), "blip" (PH-S1) ou l'id d'un autre son.
local function sfx(priority: string, volume: number, fallback: string, extra: { [string]: any }?): { [string]: any }
	local entry: { [string]: any } = {
		Group = "Sfx",
		Priority = priority,
		Volume = volume,
		Fallback = fallback,
		Loop = false,
		BlipPitch = 1,
	}
	for key, value in extra or {} do
		entry[key] = value
	end
	return entry
end

local HIT_HEAVY = "UB_Sfx_CommonHit_Heavy"
local HIT_LIGHT = "UB_Sfx_CommonHit_Light"

local Audio = {
	-- Catégories de volume (SoundGroup) : lues par les réglages de T-012 (ENF-ACC-001, CA-AUD-002-1).
	-- Volume = niveau par défaut (0 à 1). Les effets dominent la musique pour garder impacts et alertes audibles.
	GroupOrder = { "Sfx", "Ui", "Music" },
	Groups = {
		Sfx = { Name = "UB_Sfx", Volume = 1 },
		Ui = { Name = "UB_Ui", Volume = 0.8 },
		Music = { Name = "UB_Music", Volume = 0.5 },
	},
	VolumeMin = 0,
	VolumeMax = 1,

	Priority = Priority,
	DefaultPriority = "OtherAction",

	-- Polyphonie (RG-AUD-02 : au-delà de 24 sons, on coupe les plus bas et les plus éloignés).
	Polyphony = {
		MaxVoices = 24,
		MaxVoicesPerGroup = { Sfx = 24, Ui = 6, Music = 2 },
		DefaultMaxPerSound = 4, -- instances simultanées d'un même son
		DefaultMinInterval = 0.04, -- s entre deux départs du même son (anti-spam en combat de groupe)
		VoiceExpirySeconds = 5, -- sécurité : une voix non bouclée plus vieille que ça est libérée
	},

	-- Spatialisation (RG-AUD-01) ; l'interface n'est pas spatialisée.
	Spatial = {
		MaxDistance = 120, -- studs, inaudible au-delà
		RollOffMin = 10,
		RollOffMax = 120,
	},

	-- Durées maximales du pipeline (alpha-assets.md §0), contrôlées par validate_assets.py.
	MaxEffectSeconds = 3,
	MaxLoopSeconds = 8,

	Placeholder = {
		Silent = "UB_Sfx_Placeholder_Silent", -- PH-S0
		Blip = "UB_Sfx_Placeholder_Blip", -- PH-S1 (hauteur différente par usage : BlipPitch de chaque son)
		MaxFallbackDepth = 3,
	},

	Sounds = {
		-- Communs
		UB_Sfx_CommonHit_Light = sfx(
			"OtherAction",
			0.7,
			"blip",
			{ BlipPitch = 1.2, MaxPerSound = 5, MinInterval = 0.05 }
		),
		UB_Sfx_CommonHit_Heavy = sfx("OtherAction", 1, "blip", { BlipPitch = 0.7, MaxPerSound = 3 }),
		UB_Sfx_CommonBlock_Default = sfx("OtherAction", 0.8, "blip", { BlipPitch = 1.5, MaxPerSound = 4 }),
		UB_Sfx_CommonGuardBreak_Default = sfx(
			"SelfImpact",
			1,
			"blip",
			{ BlipPitch = 0.5, MaxPerSound = 4, MinInterval = 0 }
		),
		UB_Sfx_CommonParry_Default = sfx("SelfImpact", 1, "blip", { BlipPitch = 2, MaxPerSound = 4, MinInterval = 0 }),
		UB_Sfx_CommonRelease_Default = sfx(
			"SelfImpact",
			1,
			"blip",
			{ BlipPitch = 1.8, MaxPerSound = 4, MinInterval = 0 }
		),
		UB_Sfx_UltReady_Default = sfx("SelfImpact", 1, "blip", { BlipPitch = 2.4, MaxPerSound = 1, MinInterval = 0 }),
		UB_Sfx_CommonWhiff_Default = sfx("OtherAction", 0.5, "silent", { MaxPerSound = 3 }),
		UB_Sfx_CommonWallImpact_Default = sfx("OtherAction", 0.9, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_CommonKO_Default = sfx("SelfImpact", 1, "blip", { BlipPitch = 0.4, MaxPerSound = 3 }),
		UB_Sfx_MatchCountdown_Tick = sfx("OwnAction", 0.8, "blip", { Group = "Ui", BlipPitch = 1, MaxPerSound = 1 }),
		UB_Sfx_MatchCountdown_Fight = sfx("OwnAction", 1, "blip", { Group = "Ui", BlipPitch = 1.6, MaxPerSound = 1 }),
		UB_Sfx_MatchRound_End = sfx("OwnAction", 1, "blip", { Group = "Ui", BlipPitch = 0.6, MaxPerSound = 1 }),

		-- Rubber Brawler
		UB_Sfx_RubberBrawlerHeavy_Charge = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 0.9, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_RubberBrawlerSlingFist_Stretch = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 1.1, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_RubberBrawlerElasticGrapple_Stretch = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 1.3, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_RubberBrawlerMeteorSpring_Compress = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 0.8, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_RubberBrawlerColossusFist_Inflate = sfx(
			"UltWarning",
			1,
			"blip",
			{ BlipPitch = 0.6, MaxPerSound = 8, MinInterval = 0 }
		),
		UB_Sfx_RubberBrawlerM1_Swing = sfx("OtherAction", 0.5, "silent", { MaxPerSound = 5 }),
		UB_Sfx_RubberBrawlerM1_FinisherTwang = sfx("OtherAction", 0.8, "silent", { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerDash_Twang = sfx("OtherAction", 0.6, "silent", { MaxPerSound = 5 }),
		UB_Sfx_RubberBrawlerSlingFist_Snap = sfx("OtherAction", 0.9, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerElasticGrapple_Snap = sfx("OtherAction", 0.9, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerSpringBarrage_Loop = sfx("OtherAction", 0.6, HIT_LIGHT, { Loop = true, MaxPerSound = 4 }),
		UB_Sfx_RubberBrawlerMeteorSpring_Impact = sfx("OtherAction", 1, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerColossusFist_Impact = sfx("SelfImpact", 1, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerSpawn_Bounce = sfx("OtherAction", 0.6, "silent", { MaxPerSound = 3 }),
		UB_Sfx_RubberBrawlerDeath_Default = sfx("OtherAction", 0.7, "silent", { MaxPerSound = 3 }),

		-- Void Sorcerer
		UB_Sfx_VoidSorcererHeavy_Charge = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 1.4, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_VoidSorcererPullOrb_Hum = sfx(
			"OtherAction",
			0.7,
			"blip",
			{ BlipPitch = 0.5, Loop = true, MaxPerSound = 3, MinInterval = 0 }
		),
		UB_Sfx_VoidSorcererVoidStep_Zip = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 1.7, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_VoidSorcererFracture_Crackle = sfx(
			"OtherAction",
			1,
			"blip",
			{ BlipPitch = 1.9, MaxPerSound = 6, MinInterval = 0 }
		),
		UB_Sfx_VoidSorcererImplosion_Charge = sfx(
			"UltWarning",
			1,
			"blip",
			{ BlipPitch = 0.45, MaxPerSound = 8, MinInterval = 0 }
		),
		UB_Sfx_VoidSorcererM1_Swing = sfx("OtherAction", 0.5, "silent", { MaxPerSound = 5 }),
		UB_Sfx_VoidSorcererDash_Zip = sfx("OtherAction", 0.6, "silent", { MaxPerSound = 5 }),
		UB_Sfx_VoidSorcererRepulseWave_Blast = sfx("OtherAction", 0.9, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_VoidSorcererFracture_Shatter = sfx("OtherAction", 0.9, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_VoidSorcererImplosion_Release = sfx("SelfImpact", 1, HIT_HEAVY, { MaxPerSound = 3 }),
		UB_Sfx_VoidSorcererSpawn_Rift = sfx("OtherAction", 0.6, "silent", { MaxPerSound = 3 }),
		UB_Sfx_VoidSorcererDeath_Default = sfx("OtherAction", 0.7, "silent", { MaxPerSound = 3 }),
	},
}

return Audio
