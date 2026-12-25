--!strict
-- Config/Combat : valeurs [EQ] du combat (CdCF 10.4.1, FON-CBT-001 à 010), reportées de
-- docs/05-Design/alpha-config.md §1 (T-006) par T-009. Durées en secondes, distances en studs.
-- Les clés marquées « T-009 » sont techniques (pas d'équilibrage) ou précisent une règle de alpha-gameplay.md.
-- Les alias en fin de fichier pointent vers les mêmes valeurs (compatibilité T-005, aucune duplication).

local Combat = {
	Features = {
		ParryEnabled = true, -- défaut A-05 (plan accéléré §6)
		AirCombosEnabled = false, -- défaut A-05 : FON-CBT-009 en vague B
	},

	Health = {
		Max = 100, -- [EQ] 10.4.1
		RegenPerSecondInMatch = 0, -- [EQ] 10.4.1
		DamageRounding = 0.1, -- [EQ] FON-CBT-007 (arrondi à 0,1)
	},

	Movement = {
		WalkSpeed = 16, -- [EQ] FON-CTL-001
		RunSpeed = 24, -- [EQ] FON-CTL-001
		GuardWalkSpeed = 8, -- [EQ] FON-CBT-003
		JumpHeight = 7.2, -- [EQ] FON-CTL-001 (saut standard Roblox ≈ 7)
		FighterModifierMin = 0.85, -- [EQ] RG-CHR-05
		FighterModifierMax = 1.15, -- [EQ] RG-CHR-05
		M1DamageMultiplierMin = 0.9, -- [EQ] RG-CHR-05
		M1DamageMultiplierMax = 1.1, -- [EQ] RG-CHR-05
	},

	M1 = {
		HitCount = 4, -- [EQ] 10.4.1
		Damage = { 3, 3, 3, 5 }, -- [EQ] 10.4.1 (total 14)
		Startup = 0.10, -- [EQ] 10.4.1
		Active = 0.10, -- [EQ] 10.4.1
		Recovery = 0.15, -- [EQ] 10.4.1
		ChainWindow = 0.5, -- [EQ] 10.4.1 (après la fin de récupération du coup précédent)
		InputBuffer = 0.2, -- [EQ] 10.4.1
		EndLag = 1.0, -- [EQ] 10.4.1 (après la récupération du 4e coup)
		HitStun = 0.45, -- [EQ] 10.4.1 (coups 1 à 3)
		ServerMinInterval = 0.30, -- [EQ-proposé] cadence 0,35 s moins 0,05 s de gigue réseau
		StepForward = 1.0, -- [EQ-proposé] avancement scripté par coup, pendant le démarrage
		LockOnMaxTurnDeg = 45, -- [EQ] RG-CBT-03
		MaxTargets = 3, -- [EQ] RG-CBT-02
		Range = 5, -- [EQ] CA-CBT-006-2 (portée M1 = 5)
		Hitbox = { Shape = "Box", Size = { X = 4, Y = 5, Z = 5 }, OffsetForward = 2.5, OffsetUp = 0 }, -- [EQ-proposé]
		GuardDamage = 15, -- [EQ] 10.4.1
		Parryable = true, -- [EQ] FON-CBT-004
		HitStop = 0.05, -- [EQ] FON-CBT-005
		FinisherHitStop = 0.10, -- [EQ] FON-CBT-005
		Finisher = { -- 4e coup
			KnockbackDistance = 25, -- [EQ] 10.4.1
			KnockbackDuration = 0.4, -- [EQ] 10.4.1
			RagdollDuration = 1.0, -- [EQ] 10.4.1
		},
		ContinueChainOnWhiff = true, -- [EQ-proposé] la chaîne avance même si le coup rate
	},

	Heavy = {
		Startup = 0.45, -- [EQ] FON-CBT-002
		Active = 0.15, -- [EQ] FON-CBT-002
		Recovery = 0.40, -- [EQ-proposé]
		Damage = 8, -- [EQ] 10.4.1
		Range = 6, -- [EQ] FON-CBT-002
		Hitbox = { Shape = "Box", Size = { X = 5, Y = 5, Z = 6 }, OffsetForward = 3, OffsetUp = 0 }, -- [EQ-proposé]
		MaxTargets = 3, -- [EQ-proposé] aligné sur RG-CBT-02
		Cooldown = 5, -- [EQ] 10.4.1
		KnockbackDistance = 15, -- [EQ] 10.4.1
		KnockbackDuration = 0.30, -- [EQ-proposé]
		StunAfterKnockback = 0.25, -- [EQ-proposé]
		BreaksGuard = true, -- [EQ] RG-CBT-04
		KnockbackOnGuardBreak = false, -- [EQ-proposé IC-05] garde brisée = stun sur place
		Parryable = false, -- [EQ] RG-CBT-04
		HitStop = 0.10, -- [EQ-proposé] traité comme un finisher
		CooldownStartsOnInterrupt = true, -- [EQ] CA-CBT-002-2
	},

	Guard = {
		Max = 100, -- [EQ] 10.4.1
		DamageM1 = 15, -- [EQ] 10.4.1
		DamageAbility = 25, -- [EQ] 10.4.1 (par coup, sauf mention dans la capacité)
		RegenPerSecond = 20, -- [EQ] 10.4.1
		RegenDelay = 1.5, -- [EQ] 10.4.1 (sans coup bloqué)
		DamageMultiplier = 0.2, -- [EQ] 10.4.1 (réduction de 80 %)
		FrontHalfAngleDeg = 90, -- [EQ] FON-CBT-003 (demi-cercle avant)
		FrontCenterRadius = 1, -- [EQ] alpha-gameplay §3.3.2 (source à moins de 1 stud = de face) (T-009)
		PushbackStuds = 1, -- [EQ] FON-CBT-003
		PushbackDuration = 0.1, -- technique T-009 : durée du recul de 1 stud d'un coup bloqué
		BreakStun = 1.5, -- [EQ] 10.4.1
		RestoreAfterBreak = 100, -- [EQ-proposé IC-06] garde rendue pleine à la fin du stun
	},

	Parry = {
		Window = 0.20, -- [EQ] 10.4.1
		AttackerStun = 1.0, -- [EQ] 10.4.1
		AntiSpamMinHold = 0.3, -- [EQ] RG-CBT-07
		AntiSpamLockout = 1.0, -- [EQ] RG-CBT-07
		LatencyCompensationMax = 0.15, -- [EQ-proposé] borne de la correction de latence (détail CdCT)
		RequiresFront = true, -- [EQ-proposé]
		OneWayLatencyFactor = 0.5, -- technique T-009 : latence aller = ping aller-retour × facteur
		-- [EQ-proposé IC-11, retenue par AG-00 le 20/12/2026 (HYP-T006-02), appliquée sous T-018]
		-- Anti-spam par nombre d'appuis (comble le trou de AN-03) : un appui est une entrée en Blocage acceptée par le serveur,
		-- datée à son arrivée. Au-delà de 3 appuis dans une fenêtre glissante de 1,0 s, appuis faits pendant le verrou compris,
		-- la fenêtre est ]t − 1,0 s ; t] (un appui antérieur p compte si t − p < AntiSpamPressWindow, V-01, AG-00 le 22/12/2026),
		-- ParryLockoutUntil = max(valeur actuelle ; appui + AntiSpamLockout), quelle que soit la durée de maintien.
		-- Le verrou bloque la parade, jamais le blocage.
		AntiSpamMaxPresses = 3, -- [EQ-proposé IC-11]
		AntiSpamPressWindow = 1.0, -- [EQ-proposé IC-11]
	},

	Reactions = {
		RagdollDamageMultiplier = 0.5, -- [EQ] RG-CBT-08
		WakeUpDuration = 0.4, -- [EQ] 10.4.1
		WakeUpInvulnerability = 0.5, -- [EQ] 10.4.1
		AntiReRagdollWindow = 2.0, -- [EQ] RG-CBT-19
		AntiReRagdollFlinch = 0.2, -- [EQ-proposé] « flinch court » de RG-CBT-19
		WallImpactDamage = 2, -- [EQ] RG-CBT-09
		KnockbackServerCorrection = 4, -- [EQ] RG-CBT-10 (studs)
		KnockbackProbeRadius = 1.5, -- [EQ-proposé] rayon du test de collision du knockback
	},

	AntiCombo = {
		PauseReset = 0.8, -- [EQ] RG-CBT-17/18
		AttenuationStartHit = 7, -- [EQ] RG-CBT-17
		AttenuationStep = 0.10, -- [EQ] RG-CBT-17 (−10 % par coup, additif : IC-07)
		AttenuationMin = 0.5, -- [EQ] RG-CBT-17
		ReleaseThreshold = 3.0, -- [EQ] RG-CBT-18 (stun + knockback + ragdoll cumulés)
		ReleasePushDistance = 10, -- [EQ] RG-CBT-18
		ReleasePushDuration = 0.2, -- [EQ-proposé]
		ReleaseInvulnerability = 1.0, -- [EQ] RG-CBT-18
		CountBlockedHits = false, -- [EQ-proposé] un coup bloqué n'incrémente pas le compteur
	},

	Hitbox = {
		HurtboxMargin = 0.5, -- [EQ] FON-CBT-006
		ClaimRangeTolerance = 4, -- [EQ] RG-CBT-12
		TradeWindow = 0.05, -- [EQ] FON-CBT-006 (échange de coups)
	},

	Credit = {
		KOWindow = 10, -- [EQ] RG-CBT-14
		AssistWindow = 10, -- [EQ] RG-CBT-15
		AssistMinDamage = 15, -- [EQ] RG-CBT-15
	},

	Awakening = {
		Max = 100, -- [EQ] FON-CBT-010
		PerDamageDealt = 1.5, -- [EQ] RG-CBT-21 (dégâts finaux)
		PerDamageTaken = 1.0, -- [EQ] RG-CBT-21 (dégâts finaux)
		PerDamageDummy = 0, -- [EQ] RG-CBT-21
		AfterMiss = 25, -- [EQ] RG-CBT-23
		AfterHit = 0, -- [EQ] RG-CBT-23
		KeepBetweenRounds = true, -- [EQ] RG-CBT-22
		ResetOnMatchStart = true, -- [EQ] RG-CBT-22
		ResetOnPitExit = true, -- [EQ] RG-CBT-22
		UltDamageGivesCasterGauge = false, -- [EQ-proposé] les 30 PV de l'ultime ne rechargent pas le lanceur
	},

	Ultimate = {
		TelegraphMin = 0.6, -- [EQ] RG-ULT-01
		TelegraphMax = 0.8, -- [EQ] RG-ULT-01
		CinematicMax = 3.0, -- [EQ] RG-ULT-02
		MissRecovery = 1.0, -- [EQ] FON-CHR-002/003
		SecondaryTargetDamage = 10, -- [EQ] FON-ULT-001 A1
		SecondaryKnockbackDistance = 12, -- [EQ-proposé] A1
		SecondaryKnockbackDuration = 0.30, -- [EQ-proposé] A1
		VictimWakeUpInvulnerability = 0.5, -- [EQ] FON-ULT-001
		Cooldown = 0, -- [EQ-proposé] la jauge est la seule limite
		CanCastInAir = false, -- [EQ-proposé]
		Unblockable = true, -- [EQ] RG-ULT-05
	},

	Abilities = {
		MinTelegraphForHeavyOrUnblockable = 0.35, -- [EQ] RG-CHR-08 / RG-CBT-06
		HeavyDamageThreshold = 10, -- [EQ] RG-CHR-08
		CooldownStartsAtEnd = true, -- [EQ] RG-CHR-09
		CooldownStartsOnInterrupt = true, -- [EQ] RG-CHR-09
		DefaultHitStop = 0.05, -- [EQ] FON-CBT-005
	},

	-- Verrouillage de cible (FON-CTL-001) : utilisé par la visée M1 (RG-CBT-03) et la cible de référence du dash.
	LockOn = {
		MaxDistance = 60, -- [EQ] FON-CTL-001
		ConeDeg = 90, -- [EQ] FON-CTL-001 (cône total devant la caméra)
		LineOfSightBreak = 2, -- [EQ] FON-CTL-001 (rupture après 2 s hors de vue)
	},

	-- Effets du combat commun (alpha-assets.md §1) : identifiants du manifeste, jamais d'id Roblox (Assets.get).
	Fx = {
		Hit = { Vfx = "UB_Vfx_CommonHitSpark_Light", Sfx = "UB_Sfx_CommonHit_Light" },
		HitHeavy = { Vfx = "UB_Vfx_CommonHitSpark_Heavy", Sfx = "UB_Sfx_CommonHit_Heavy" },
		Blocked = { Vfx = "UB_Vfx_CommonGuardSpark_Default", Sfx = "UB_Sfx_CommonBlock_Default" },
		GuardBreak = { Vfx = "UB_Vfx_CommonGuardBreak_Default", Sfx = "UB_Sfx_CommonGuardBreak_Default" },
		Parry = { Vfx = "UB_Vfx_CommonParryFlash_Default", Sfx = "UB_Sfx_CommonParry_Default" },
		Release = { Vfx = "UB_Vfx_CommonReleaseWave_Default", Sfx = "UB_Sfx_CommonRelease_Default" },
		WallImpact = { Vfx = "UB_Vfx_CommonCrater_Default", Sfx = "UB_Sfx_CommonWallImpact_Default" },
		KO = { Vfx = "UB_Vfx_CommonHitSpark_Heavy", Sfx = "UB_Sfx_CommonKO_Default" },
		Whiff = { Sfx = "UB_Sfx_CommonWhiff_Default" },
		HeavyCharge = { Vfx = "UB_Vfx_%sHeavy_Charge", Sfx = "UB_Sfx_%sHeavy_Charge" }, -- %s = Id du combattant
		Anim = {
			M1 = "UB_Anim_%sM1_Hit%d", -- %s = Id du combattant, %d = coup
			Heavy = "UB_Anim_%sHeavy_Strike",
			Guard = "UB_Anim_%sGuard_Idle",
			Dash = "UB_Anim_%sDash_%s", -- second %s = type de dash
			HitFront = "UB_Anim_CommonHitReact_Front",
			HitBack = "UB_Anim_CommonHitReact_Back",
			Knockback = "UB_Anim_CommonKnockback_Default",
			WakeUp = "UB_Anim_CommonWakeUp_Default",
			GuardBreak = "UB_Anim_CommonGuardBreak_Default",
		},
		PlaceholderColors = { -- PH-V (alpha-assets.md §0) : couleurs BrickColor des effets de remplacement
			Hit = "Institutional white",
			HitHeavy = "Bright orange",
			Blocked = "White",
			GuardBreak = "Really red",
			Parry = "Institutional white",
			Release = "Institutional white",
			WallImpact = "Dark stone grey",
			KO = "Really red",
			HeavyCharge = "Bright orange",
		},
		PlaceholderScale = { HitHeavy = 2, Release = 10, GuardBreak = 3 }, -- tailles PH-V (studs), défaut PlaceholderFxSize
	},

	-- Technique T-009 (pas d'équilibrage) : constantes de calcul et de réplication.
	Tech = {
		Half = 0.5, -- moitié d'une dimension (boîtes, ping)
		GuardAttributeStep = 1, -- pas de réplication de UB_Guard (évite un envoi par image pendant la régénération)
		AwakeningAttributeStep = 0.1, -- pas de réplication de UB_Awakening
		ClaimVerticalTolerance = 6, -- écart vertical max accepté pour une annonce de coup (studs)
		ClaimFrontHalfAngleDeg = 90, -- annonce de coup : cible dans le demi-espace avant de l'attaquant (AG-10 S-04.5)
		ClaimLateGrace = 0.25, -- annonce acceptée jusqu'à fin de fenêtre active + min(ping, 0,25 s) (AG-10 S-04.4)
		StateAttribute = "UB_State",
		GuardAttribute = "UB_Guard",
		AwakeningAttribute = "UB_Awakening",
		MatchIdAttribute = "UB_MatchId", -- écrit par T-011 sur le Player (ou sur le mannequin)
		FighterIdAttribute = "UB_FighterId", -- écrit par la fiche Combattants sur le Player
		CooldownAttributePrefix = "UB_CdEnd_",
		HeavyCooldownKey = "Heavy",
		DummyTag = "UB_Dummy", -- mannequins (T-011)
		WallCraterMinDistance = 0.05, -- en deçà, le knockback est considéré comme bloqué d'emblée
		HubPvpEnabled = false, -- hors match, un joueur ne touche que les mannequins ; true pour un test Studio sans T-011
		MotionEndGrace = 0.15, -- délai avant le contrôle de position de fin de knockback (réplication)
		FxRange = 150, -- rayon de diffusion de CombatFx hors match (studs), S-13
		JournalMax = 5000, -- entrées de journal gardées en mémoire (toutes parties confondues)
		MaxEventsPerUpdate = 64, -- garde-fou de la boucle d'expiration des minuteurs d'un combattant
		-- Technique T-018 : marge (s) dont le filtre M1 du client (M1Gate) est plus strict que le serveur aux bornes
		-- qu'ils comparent tous deux (ouverture de la fenêtre du buffer, EndLag, ServerMinInterval). Une égalité d'instants
		-- arrondie différemment de part et d'autre (virgule flottante) ne produit ainsi aucun refus serveur. 0 = règle exacte.
		M1GateMargin = 0.001,
		BindKeys = true, -- T-009 lie clavier et souris (ContextActionService) et publie sur Input/Actions ; tactile : T-012
		FallbackKeys = { -- 10.0.2 (CdCF) : touches PC ; Dash = défaut si Preferences.dashKey est absent (D-13)
			M1 = "MouseButton1",
			Heavy = "R",
			Block = "F",
			Dash = "E",
			LockOn = "T",
		},
		BindPriority = 2000, -- priorité ContextActionService des actions de combat (au-dessus des défauts Roblox)
		HurtboxBodyRadius = 1, -- demi-largeur du torse R6 ajoutée à HurtboxMargin (test point dans boîte)
		KnockbackLaunchFactor = 2, -- vitesse verticale initiale = LaunchHeight × facteur / durée (parabole)
		CharacterPartWait = 5, -- attente max du Humanoid d'un personnage ou d'un mannequin (s)
		DummyResetDelay = 3, -- mannequin KO : remis à neuf après ce délai (s), Training et hub
		MoverName = "UB_CombatMover", -- LinearVelocity posée par le serveur (knockback, libération, recul)
		SuspicionReasons = { -- motif de refus serveur -> catégorie de Config.Security.Points (FON-ADM-002)
			m1_interval = "IntentRefused",
			claim_range = "HitOutOfRange",
			claim_vertical = "HitOutOfRange",
			claim_angle = "HitOutOfRange",
			claim_sight = "HitOutOfRange",
			dash_distance = "SpeedExceeded",
		},
		ParryFlashReducedLifetime = 0.05, -- flash de parade raccourci si « flashs réduits » (ENF-ACC-002)
		PlaceholderFxLifetime = 0.25, -- durée d'affichage d'un effet de remplacement (s)
		PlaceholderFxSize = 1.5, -- taille d'un effet de remplacement (studs)
	},
}

-- Alias (T-005 : tests/Config.spec.luau, Net/Remotes.luau) : mêmes valeurs, aucune duplication.
local M1 = Combat.M1 :: any
M1.Stun = Combat.M1.HitStun
local Root = Combat :: any
Root.MaxHealth = Combat.Health.Max

return Combat
