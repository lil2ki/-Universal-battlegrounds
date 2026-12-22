# Configuration d'équilibrage de l'Alpha (`[EQ]`)

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` |
| Date | 15/12/2026 (révision du 20/12/2026) |
| Destination | `src/shared/Config/` (un module par bloc ci-dessous) |
| Règles liées | `alpha-gameplay.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md`, `alpha-assets.md` |

## 0. Conventions

- Chaque valeur porte l'un des marqueurs suivants :
  - `-- [EQ] <réf.>` : valeur reprise telle quelle du CdCF ;
  - `-- [EQ-proposé]` : valeur absente du CdCF et proposée par AG-02, à confirmer en playtest ;
  - `-- [EQ-proposé IC-xx]` : la valeur diffère du CdCF pour lever une incohérence (voir `alpha-gameplay.md` §11).
- Unités : secondes (s), studs, points de vie (PV), degrés (°), studs/s. Pas de frames dans la configuration. Les équivalences en frames (60 FPS) sont données dans les fiches, pour l'animation seulement.
- Les vecteurs sont des tables simples `{ X =, Y =, Z = }`, sans `Vector3`, pour que les tests Lune puissent les charger. Convention : X = largeur, Y = hauteur, Z = profondeur vers l'avant.
- `AngleDeg` d'un cône est l'ouverture **totale** (le demi-angle de chaque côté de l'axe vaut 0,5 × `AngleDeg`). Les portées de capacité sont mesurées au centre de la cible (`Fighters.Tech.AbilityHurtboxMargin = 0`, bord inclus).
- `OffsetForward` / `OffsetUp` sont des décalages en studs depuis le `HumanoidRootPart` de l'attaquant, selon son `LookVector` et l'axe vertical.
- Les références d'assets sont des **clés** du manifeste (`UB_<Type>_<Nom>_<Variante>`), résolues via `ReplicatedStorage.Shared.Assets`. Jamais de `rbxassetid://` (plan accéléré §5.2).
- Le code ne contient aucune de ces valeurs en dur (RG-CHR-06, ENF-MNT-004). Un test Lune doit vérifier que les modules se chargent et que toutes les clés listées existent.
- **Correspondance avec le code (AN-06).** Les blocs de ce document sont rangés par thème ; le code les range ainsi (valeurs identiques, contrôle AG-09 CT-07) :

| Bloc du document | Fichier du code | Écart de forme |
|---|---|---|
| §1 `Combat` | `src/shared/Config/Combat.luau` | Aucun ; clés techniques ajoutées (§8) |
| §2 `Dash` | `src/shared/Config/Dash.luau` | Clés techniques `Tech.*` ajoutées (§8) |
| §3 et §4 `Fighters/<Id>` | `src/shared/Config/Fighters.luau` : registre unique, `Roster` (Status, vitesses, `M1DamageMultiplier`), `Kits.<Id>` (Identity, Dash, Abilities, Ultimate) | `Id`, `Status` et `Stats` déplacés dans `Roster` ; statuts `active` / `soon` / `retired` ; ajout de `ChangeCooldown`, `Bounds`, `Tech` |
| §5 `Match1v1` | `src/shared/Config/Pvp.luau` : `Disc` devient `Discs`, `Arena` devient `Arenas`, `Rounds`, `Rewards` et `Forfeit` sont sous `Modes.Duel` | `RingColors` à 6 états en anglais (`Free`, `Waiting`, `Countdown`, `ArenaWait`, `Launch`, `Soon`) ; l'état `Soon` (gris) s'ajoute aux 5 états de §5 |
| §6 `MVP` | `src/shared/Config/Mvp.luau` | `Ceremony.SkipAvailableAfter` devient `Ceremony.SkipAfter` ; ajout de `CameraDistance` et `CameraHeight` |

  Les chemins `Match1v1.lua`, `MVP.lua` et `Fighters/<Id>.lua` des blocs de code ci-dessous sont des chemins de rédaction ; le code fait foi pour les noms. Les extensions `.lua` des blocs sont en réalité `.luau`.
- **Identifiants d'assets.** Casse du manifeste : `UB_Vfx_`, `UB_Sfx_`, `UB_Texture_` (décisions du 15 et du 16/12/2026).

## 1. `Combat.lua`

```lua
-- src/shared/Config/Combat.lua
return {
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
		InputBuffer = 0.2, -- [EQ] 10.4.1 (fenêtre ouverte à la fin NOMINALE de la récupération moins InputBuffer, fermée à sa fin RÉELLE, hit-stop compris : V-04, alpha-gameplay.md §2.3. Un appui mémorisé qui ne peut plus s'exécuter est abandonné en silence : V-02)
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
		PushbackStuds = 1, -- [EQ] FON-CBT-003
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
		-- [EQ-proposé IC-11, PROPOSITION NON APPLIQUÉE : absente du code, retenue par AG-00 le 20/12/2026 (HYP-T006-02), à appliquer sous T-018]
		-- Anti-spam par nombre d'appuis (comble le trou de AN-03) : un appui est une entrée en Blocage acceptée par le serveur,
		-- datée à son arrivée. Au-delà de 3 appuis dans une fenêtre glissante de 1,0 s, appuis faits pendant le verrou compris,
		-- la fenêtre est ]t − 1,0 s ; t] (un appui antérieur p compte si t − p < AntiSpamPressWindow, V-01, AG-00 le 22/12/2026),
		-- ParryLockoutUntil = max(valeur actuelle ; appui + AntiSpamLockout), quelle que soit la durée de maintien.
		-- Le verrou bloque la parade, jamais le blocage.
		AntiSpamMaxPresses = 3,
		AntiSpamPressWindow = 1.0,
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
		-- [IC-08, CLÉ NON CRÉÉE : la règle reste codée dans Fighter.canAct, code inchangé]
		-- Récupérations qui acceptent une annulation par une capacité, l'ultime ou un dash : M1 seulement.
		-- Règle tranchée par la décision du propriétaire du 20/12/2026 (HYP-T006-04), inscrite au CdCF v0.2 (10.0.3).
		RecoveryCancelableFrom = { "M1" },
	},
}
```

## 2. `Dash.lua`

```lua
-- src/shared/Config/Dash.lua
return {
	GlobalLock = 0.4, -- [EQ] 10.5.1 (compté depuis la FIN du dash précédent : IC-09)
	RefTargetMaxDistance = 40, -- [EQ] FON-DSH-001 / RG-DSH-03
	RefTargetConeDeg = 90, -- [EQ] FON-DSH-001 (cône total devant la caméra)
	OffensiveMaxAngleDeg = 50, -- [EQ] RG-DSH-03
	DefensiveMinAngleDeg = 130, -- [EQ] RG-DSH-03
	ServerAngleToleranceDeg = 10, -- [EQ] FON-DSH-001
	ServerDistanceFactorMax = 1.2, -- [EQ] FON-DSH-001 E2
	ObstacleProbeRadius = 1.5, -- [EQ-proposé]
	InterruptOnHit = true, -- [EQ] RG-DSH-04 (étendu aux 3 types, hors invulnérabilité : [EQ-proposé])
	CancelableFrom = { "M1Recovery" }, -- [EQ] FON-DSH-001 (IC-08)

	Offensive = {
		Distance = 24, -- [EQ] 10.5.1
		Duration = 0.35, -- [EQ] 10.5.1
		Cooldown = 4.0, -- [EQ] 10.5.1
		Invulnerability = 0, -- [EQ] 10.5.1
		StopDistance = 3, -- [EQ] 10.5.1
		MaxHomingDeg = 15, -- [EQ] FON-DSH-002 (sur toute la durée)
		MomentumStrikeWindow = 0.3, -- [EQ] FON-DSH-002
		MomentumStrikeMaxDistance = 5, -- [EQ] FON-DSH-002
		MomentumStrikeStartup = 0.0, -- [EQ] CA-DSH-002-2 (M1 raccourci de 0,10 s)
	},

	Defensive = {
		Distance = 20, -- [EQ] 10.5.1
		Duration = 0.30, -- [EQ] 10.5.1
		Cooldown = 3.0, -- [EQ] 10.5.1
		Invulnerability = 0, -- [EQ] RG-DSH-06
		KeepFacingTarget = true, -- [EQ] FON-DSH-003
	},

	Lateral = {
		Distance = 16, -- [EQ] 10.5.1
		Duration = 0.25, -- [EQ] 10.5.1
		Cooldown = 2.0, -- [EQ] 10.5.1
		Invulnerability = 0.12, -- [EQ] RG-DSH-07 (depuis le début du dash)
	},

	Aerial = {
		DistanceFactor = 0.8, -- [EQ] RG-DSH-08
		MaxPerJump = 1, -- [EQ] RG-DSH-08
		SharesTypeCooldown = true, -- [EQ] 10.5.1 (« idem »)
	},
}
```

## 3. `Fighters/RubberBrawler.lua`

```lua
-- src/shared/Config/Fighters/RubberBrawler.lua
return {
	Identity = {
		Id = "RubberBrawler",
		DisplayNameKey = "Fighter.RubberBrawler.Name", -- nom de travail (D-06), revue PI avant publication
		Archetype = "ElasticBrawler",
		Difficulty = 1, -- [EQ] FON-CHR-002 (★)
		Status = "actif", -- RG-CHR-02
		Free = true, -- RG-CHR-01 [HYP] D-02, défaut appliqué
	},

	Stats = {
		WalkSpeedMultiplier = 1.0, -- [EQ-proposé]
		RunSpeedMultiplier = 1.0, -- [EQ-proposé]
		M1DamageMultiplier = 1.0, -- [EQ-proposé]
	},

	Dash = {
		Style = "ElasticSling",
		OffensiveDistanceMultiplier = 1.15, -- [EQ] 10.5.3 (24 × 1,15 = 27,6 studs)
		DefensiveDistanceMultiplier = 1.0,
		LateralDistanceMultiplier = 1.0,
		OffensiveDurationMultiplier = 1.0,
		DefensiveDurationMultiplier = 1.0,
		LateralDurationMultiplier = 1.0,
	},

	Abilities = {
		Ability1 = {
			Id = "SlingFist", -- « Poing Fronde »
			Behavior = "ExtendingStrike",
			CanCastInAir = true, -- [EQ] FON-CHR-002
			Activation = 0.35, -- [EQ]
			Duration = 0.80, -- [EQ] (activation incluse)
			Cooldown = 7, -- [EQ]
			Damage = 9, -- [EQ]
			Range = 30, -- [EQ]
			ExtendTime = 0.25, -- [EQ-proposé] 120 studs/s
			RetractTime = 0.20, -- [EQ-proposé]
			Hitbox = { Shape = "MovingBox", Size = { X = 2, Y = 2, Z = 2 } }, -- [EQ]
			MaxTargets = 1, -- [EQ-proposé]
			Reaction = { Type = "Knockback", Distance = 12, Duration = 0.25, StunAfter = 0.20 }, -- [EQ] distance ; [EQ-proposé] durées
			Blockable = true, -- [EQ]
			Parryable = true, -- [EQ]
			Unblockable = false,
			GuardDamage = 25, -- [EQ] 10.4.1
			CancelOnHit = "Activation", -- [EQ]
			StopsOnObstacle = true, -- [EQ] (ligne de vue)
			HitStop = 0.05,
		},
		Ability2 = {
			Id = "SpringBarrage", -- « Rafale Caoutchouc »
			Behavior = "ChanneledCone",
			CanCastInAir = false, -- [EQ]
			Activation = 0.35, -- [EQ-proposé IC-02] CdCF : 0,25 (contraire à RG-CHR-08)
			TickInterval = 0.15, -- [EQ]
			TickCount = 8, -- [EQ]
			DamagePerTick = 1.25, -- [EQ] (total 10 avant arrondi ; 10,4 après arrondi à 0,1 par application : 8 × 1,3)
			Duration = 1.55, -- [EQ-proposé IC-03] CdCF : 1,2 (8 coups / 0,15 s impossibles en 1,2 s)
			Cooldown = 10, -- [EQ]
			Hitbox = { Shape = "Cone", Range = 10, AngleDeg = 60 }, -- [EQ]
			MaxTargets = 3, -- [EQ-proposé]
			TickReaction = { Type = "Stun", Duration = 0.25 }, -- [EQ-proposé] > intervalle : stun maintenu
			FinalReaction = { Type = "Knockback", Distance = 8, Duration = 0.20, StunAfter = 0.20 }, -- [EQ] distance ; [EQ-proposé] durées
			Blockable = true, -- [EQ]
			Parryable = false, -- [EQ]
			Unblockable = false,
			GuardDamagePerTick = 25, -- [EQ]
			ContinuesOnTargetGuardBreak = true, -- [EQ]
			CancelOnHit = "Whole", -- [EQ] « coup reçu »
			CasterRooted = true, -- [EQ-proposé]
			CasterTurnRateDeg = 180, -- [EQ-proposé] degrés par seconde
			TickHitStop = 0, -- [EQ-proposé]
			FinalHitStop = 0.05,
		},
		Ability3 = {
			Id = "ElasticGrapple", -- « Grappin Élastique »
			Behavior = "GrabLine",
			CanCastInAir = false, -- [EQ]
			Activation = 0.40, -- [EQ]
			Duration = 1.10, -- [EQ]
			Cooldown = 13, -- [EQ]
			Damage = 7, -- [EQ] (coup de tête)
			Range = 25, -- [EQ]
			ExtendTime = 0.20, -- [EQ-proposé] 125 studs/s
			RetractTime = 0.20, -- [EQ-proposé] en cas d'échec
			Hitbox = { Shape = "MovingBox", Size = { X = 3, Y = 3, Z = 3 } }, -- [EQ]
			MaxTargets = 1, -- [EQ] 1re cible
			PullDuration = 0.25, -- [EQ-proposé]
			PullEndDistance = 2.5, -- [EQ-proposé] studs devant le lanceur
			HeadbuttDelay = 0.05, -- [EQ-proposé] après la fin de la traction
			Reaction = { Type = "Stun", Duration = 0.8 }, -- [EQ]
			Blockable = false,
			Parryable = false,
			Unblockable = true, -- [EQ] saisie (RG-CBT-06)
			IsGrab = true, -- RG-CBT-18 : cibles libérées non saisissables
			CancelOnHit = "Activation", -- [EQ]
			StopsOnObstacle = true, -- [EQ]
			HitStop = 0.05,
		},
		Ability4 = {
			Id = "MeteorSpring", -- « Ressort Météore »
			Behavior = "LeapSlam",
			CanCastInAir = false, -- [EQ]
			Activation = 0.50, -- [EQ]
			Duration = 1.30, -- [EQ]
			Cooldown = 15, -- [EQ]
			Damage = 10, -- [EQ]
			LeapMaxDistance = 20, -- [EQ]
			LeapAirTime = 0.50, -- [EQ-proposé] impact à t = 1,00 s
			LeapArcHeight = 8, -- [EQ-proposé]
			Hitbox = { Shape = "Sphere", Radius = 10 }, -- [EQ] à l'impact
			ActiveDuration = 0.05, -- [EQ-proposé] une évaluation à l'impact
			MaxTargets = 3, -- [EQ-proposé]
			Reaction = { Type = "Ragdoll", Duration = 1.0, KnockbackDistance = 0 }, -- [EQ] ragdoll ; [EQ-proposé] sans recul
			Blockable = true, -- [EQ]
			Parryable = false, -- [EQ]
			Unblockable = false,
			GuardDamage = 25, -- [EQ] 10.4.1
			CancelOnHit = "Activation", -- [EQ] non annulable en l'air
			GroundImpact = true, -- [EQ] cratère (FON-HUB-005)
			HitStop = 0.10, -- [EQ-proposé]
		},
	},

	Ultimate = {
		Id = "ColossusFist", -- « Poing Colosse »
		Activation = 0.70, -- [EQ] CdCF v0.2, décision du propriétaire du 20/12/2026 (HYP-T006-03) ; 0.60 avant
		Hitbox = { Shape = "Cone", Range = 18, AngleDeg = 70 }, -- [EQ]
		MaxTargets = 1, -- [EQ]
		CinematicDuration = 2.5, -- [EQ]
		Damage = 30, -- [EQ]
		MissRecovery = 1.0, -- [EQ]
		VictimEndOffsetForward = 6, -- [EQ-proposé] position de la cible à la fin
		TrackTarget = false,
	},
}
```

## 4. `Fighters/VoidSorcerer.lua`

```lua
-- src/shared/Config/Fighters/VoidSorcerer.lua
return {
	Identity = {
		Id = "VoidSorcerer",
		DisplayNameKey = "Fighter.VoidSorcerer.Name", -- nom de travail (D-06), revue PI avant publication
		Archetype = "SpaceManipulator",
		Difficulty = 3, -- [EQ] FON-CHR-003 (★★★)
		Status = "actif",
		Free = true, -- RG-CHR-01 [HYP] D-02, défaut appliqué
	},

	Stats = {
		WalkSpeedMultiplier = 1.0, -- [EQ-proposé]
		RunSpeedMultiplier = 1.0, -- [EQ-proposé]
		M1DamageMultiplier = 1.0, -- [EQ-proposé]
	},

	Dash = {
		Style = "Blink",
		OffensiveTeleportFraction = 0.8, -- [EQ] 10.5.3 (80 % téléporté, 20 % glissé)
		OffensiveDistanceMultiplier = 1.0,
		DefensiveDistanceMultiplier = 1.0,
		LateralDistanceMultiplier = 1.0,
		OffensiveDurationMultiplier = 1.0,
		DefensiveDurationMultiplier = 1.0,
		LateralDurationMultiplier = 0.85, -- [EQ] 10.5.3 (0,25 × 0,85 = 0,2125 s)
	},

	Abilities = {
		Ability1 = {
			Id = "PullOrb", -- « Orbe d'Attraction »
			Behavior = "ProjectileZone",
			CanCastInAir = false, -- [EQ-proposé]
			Activation = 0.35, -- [EQ]
			Duration = 0.60, -- [EQ] occupation du lanceur
			Cooldown = 9, -- [EQ]
			ProjectileRadius = 2, -- [EQ]
			ProjectileSpeed = 45, -- [EQ]
			ProjectileMaxRange = 40, -- [EQ]
			ProjectileDamage = 0, -- [EQ-proposé] seul l'effet de zone blesse
			ZoneRadius = 8, -- [EQ]
			ZoneDuration = 1.5, -- [EQ]
			ZoneTickTimes = { 0.25, 0.75, 1.25 }, -- [EQ-proposé] 3 coups dans la fenêtre de 1,5 s
			DamagePerTick = 2, -- [EQ] (total 6)
			PullSpeed = 12, -- [EQ-proposé] studs/s vers le centre
			PullStopDistance = 1.5, -- [EQ-proposé]
			ZoneStunRefresh = 0.2, -- [EQ-proposé] stun renouvelé tant que la cible est dans la zone
			MaxTargets = 4, -- [EQ-proposé]
			Blockable = true, -- [EQ]
			Parryable = false, -- [EQ]
			Unblockable = false,
			GuardDamageOnce = 25, -- [EQ] (IC-10 : une seule fois par activation)
			PullAppliesWhileGuarding = true, -- [EQ]
			CancelOnHit = "Activation", -- [EQ]
			DespawnOnCasterDeath = true, -- [EQ]
			TickHitStop = 0,
		},
		Ability2 = {
			Id = "RepulseWave", -- « Onde de Répulsion »
			Behavior = "SelfBurst",
			CanCastInAir = false, -- [EQ-proposé]
			Activation = 0.30, -- [EQ]
			ActiveDuration = 0.10, -- [EQ-proposé]
			Duration = 0.60, -- [EQ]
			Cooldown = 8, -- [EQ]
			Damage = 8, -- [EQ]
			Hitbox = { Shape = "Sphere", Radius = 10 }, -- [EQ] centrée sur le lanceur
			MaxTargets = 4, -- [EQ-proposé]
			Reaction = { Type = "Knockback", Distance = 22, Duration = 0.45, StunAfter = 0.20 }, -- [EQ] distance ; [EQ-proposé] durées
			Blockable = true, -- [EQ]
			Parryable = true, -- [EQ]
			Unblockable = false,
			GuardDamage = 25, -- [EQ] 10.4.1
			CancelOnHit = "Activation", -- [EQ]
			HitStop = 0.05,
		},
		Ability3 = {
			Id = "VoidStep", -- « Pas du Néant »
			Behavior = "Teleport",
			CanCastInAir = false, -- [EQ-proposé]
			Activation = 0.15, -- [EQ]
			Duration = 0.30, -- [EQ]
			Cooldown = 7, -- [EQ]
			Damage = 0, -- [EQ]
			MaxDistance = 30, -- [EQ]
			WallMargin = 1.5, -- [EQ-proposé] distance gardée devant un mur
			GroundSnapMaxDrop = 12, -- [EQ-proposé]
			Cancelable = false, -- [EQ]
			Backstab = {
				MaxDistance = 4, -- [EQ]
				MinBackAngleDeg = 120, -- [EQ-proposé] angle entre l'avant de la cible et (cible → lanceur)
				Window = 1.0, -- [EQ]
				M1Multiplier = 1.5, -- [EQ] (+50 %)
				ConsumedOnNextM1Swing = true, -- [EQ-proposé] consommé au premier M1, touché ou non
			},
		},
		Ability4 = {
			Id = "Fracture", -- « Fracture »
			Behavior = "DelayedGroundZone",
			CanCastInAir = false, -- [EQ-proposé]
			Activation = 0.40, -- [EQ]
			Duration = 0.80, -- [EQ] occupation du lanceur (IC-04)
			MarkingDuration = 0.80, -- [EQ] démarre à la fin de l'activation ; rupture à t = 1,20 s
			Cooldown = 13, -- [EQ]
			Damage = 12, -- [EQ]
			TargetPointMaxDistance = 15, -- [EQ]
			Hitbox = { Shape = "Cylinder", Radius = 8, Height = 10 }, -- [EQ]
			ActiveDuration = 0.05, -- [EQ-proposé] une évaluation à la rupture
			MaxTargets = 4, -- [EQ-proposé]
			Reaction = { Type = "Ragdoll", Duration = 1.0, LaunchHeight = 10 }, -- [EQ]
			Blockable = true, -- [EQ]
			Parryable = false, -- [EQ]
			Unblockable = false,
			GuardDamage = 25, -- [EQ] 10.4.1
			CancelOnHit = "Activation", -- [EQ]
			MarkingPersistsAfterCasterHit = true, -- [EQ]
			MarkingPersistsOnCasterDeath = true, -- [EQ-proposé]
			MarkingVisibleToAll = true, -- [EQ]
			GroundImpact = true,
			HitStop = 0.10, -- [EQ-proposé]
		},
	},

	Ultimate = {
		Id = "Implosion", -- « Implosion »
		Activation = 0.80, -- [EQ]
		PointMaxDistance = 40, -- [EQ]
		TrackTarget = false, -- [EQ-proposé] point figé au début de l'activation
		Hitbox = { Shape = "Sphere", Radius = 7 }, -- [EQ]
		MaxCinematicTargets = 1, -- [EQ] A1 : la plus proche du centre
		CinematicDuration = 2.5, -- [EQ]
		Damage = 30, -- [EQ]
		MissRecovery = 1.0, -- [EQ]
		WarningVisibleToAll = true, -- [EQ] CA-CHR-003-3
	},
}
```

## 5. `Match1v1.lua`

```lua
-- src/shared/Config/Match1v1.lua
return {
	Disc = {
		Radius = 6, -- [EQ] FON-PVP-001
		Height = 8, -- [EQ] FON-PVP-001
		PollInterval = 0.25, -- [EQ] FON-PVP-001
		EnterDelay = 0.5, -- [EQ] FON-PVP-001
		ExitDelay = 0.5, -- [EQ] FON-PVP-001
		PlayersRequired = 2, -- [EQ] 10.9.2
		Countdown = 5, -- [EQ] 10.9.2
		CountdownSyncTolerance = 0.3, -- [EQ] CA-PVP-002-2
		LongWaitHint = 120, -- [EQ] FON-PVP-002 A4
		FullDiscPushSpeed = 6, -- [EQ-proposé] studs/s, poussée douce hors du disque
		RingColors = { -- [EQ] FON-PVP-002
			Libre = "White",
			EnAttente = "Yellow",
			CompteARebours = "Green",
			AttenteArene = "Orange",
			Lancement = "Red",
		},
	},

	Arena = {
		Compatible = { "A1", "A2", "A4" }, -- [EQ] FON-HUB-004 (A4 en débordement)
		LoadWaitBeforeStart = 5, -- [EQ] RG-PVP-08
		LoadKickAfter = 15, -- [EQ] RG-PVP-08
		Preparation = 3, -- [EQ] FON-PVP-003
	},

	Rounds = {
		RoundsToWin = 2, -- [EQ] 10.9.2 (BO3)
		RoundDuration = 90, -- [EQ] 10.9.2
		MaxRounds = 5, -- [EQ] 10.9.2 (puis match nul)
		RoundEndAnnounce = 2, -- [EQ] FON-PVP-004 / 006
		TimeoutRule = "HighestHpPercent", -- [EQ] 10.9.2
		HpTieEpsilon = 0.05, -- [EQ-proposé] égalité si |écart| < 0,05 PV (PV arrondis à 0,1)
		TieRule = "Replay", -- [EQ] 10.9.2
		KOPrecedenceOverTimeout = true, -- [EQ-proposé]
	},

	Forfeit = {
		WinnerRewardMultiplier = 0.5, -- [EQ] RG-PVP-11
		MaxResolveDelay = 2, -- [EQ] CA-PVP-005-1
		ResetCharacterDisabled = true, -- [EQ] RG-PVP-15
	},

	Rewards = { -- attribution effective : progression en vague B (voir P-04)
		WinXP = 100, -- [EQ] 10.9.2
		WinShards = 20, -- [EQ] 10.9.2
		LossXP = 40, -- [EQ] 10.9.2
		LossShards = 8, -- [EQ] 10.9.2
		PerKOXP = 10, -- [EQ] 10.9.2
		MvpXP = 30, -- [EQ] 10.9.2
		MvpShards = 5, -- [EQ] 10.9.2
		DrawXP = 40, -- [EQ-proposé] match nul = défaite
		DrawShards = 8, -- [EQ-proposé]
	},

	AntiFarm = {
		MinMatchDuration = 30, -- [EQ] RG-PVP-02
		LoserMinDamage = 10, -- [EQ] RG-PVP-02
		SameOpponentMatchLimit = 5, -- [EQ] RG-PVP-02
		SameOpponentWindow = 3600, -- [EQ] RG-PVP-02 (1 h)
		SameOpponentMultiplier = 0.5, -- [EQ] RG-PVP-02
	},
}
```

## 6. `MVP.lua`

```lua
-- src/shared/Config/MVP.lua
return {
	Rule1v1 = "Winner", -- [EQ] RG-MVP-01

	ScoreWeights = { -- [EQ] RG-MVP-02 (FFA / 2v2, vague B ; calculé et affiché dès l'Alpha)
		KO = 100,
		Assist = 40,
		DamageDealt = 1,
		DamageBlocked = 0.3,
		Victory = 50,
		Survival = 20,
	},
	TieBreak = { "DamageDealt", "FewerDeaths", "EarliestKO" }, -- [EQ] RG-MVP-03

	Ceremony = {
		CameraTravel = 1.0, -- [EQ] FON-MVP-002
		MaxDuration = 8.0, -- [EQ] RG-MVP-06
		SkipAvailableAfter = 2.0, -- [EQ] FON-MVP-002 A1
		SyncTolerance = 0.2, -- [EQ] RG-MVP-07
		StartDelay = 0.3, -- [EQ-proposé] marge entre l'envoi serveur et l'instant de départ commun
		OthersArcRadius = 8, -- [EQ-proposé] studs entre le podium et les autres participants
		BannerDuration = 2.0, -- [EQ-proposé]
		DefaultAnimation = "UB_Anim_MvpVictoryPose_Default", -- A-06 : animation par défaut seule
		DefaultAnimationDuration = 5.0, -- [EQ] FON-MVP-004 (« Pose de victoire », 5 s)
		OutroDuration = 0.5, -- [EQ-proposé] 1,0 + 5,0 + 0,5 = 6,5 s ≤ 8 s
		MusicEnabled = false, -- [EQ-proposé] Alpha sans musique MVP (FON-AUD-002 hors Alpha)
		OnDraw = "SkipToEndScreen", -- [EQ-proposé] P-03
		OnMvpDisconnect = "SkipToEndScreen", -- [EQ] FON-MVP-002 A2
	},
}
```

## 7. Contrôle « aucune valeur absente » (critère 2 de T-006)

Toute valeur chiffrée citée dans `alpha-gameplay.md` et dans les fiches combattants renvoie à une clé de ce document, par son chemin (par exemple `Combat.Guard.BreakStun`), y compris les clés du §8. Les seules constantes non configurables sont structurelles : le nombre d'états, le nombre de slots de capacités (4) et l'ordre de résolution (§10 de `alpha-gameplay.md`).

## 8. Clés ajoutées par le code (T-009 à T-012), reportées ici (AN-04)

Ces clés existent déjà dans `src/shared/Config/`. Elles étaient absentes du document : il redevient la source unique des valeurs. Marqueur `[proposé]` : défaut réversible gardé par le propriétaire le 17/12/2026 (I-4 de T-009), à régler après l'essai Studio. « Technique » : pas d'équilibrage.

### 8.1 Valeurs qui précisent une règle de la spec

| Clé (chemin du code) | Valeur | Marqueur | Règle de la spec qui l'utilise |
|---|---|---|---|
| `Combat.Guard.FrontCenterRadius` | 1 stud | `[EQ]` précise `alpha-gameplay.md` §3.3 règle 2 | Source d'une zone à moins de 1 stud du défenseur : comptée de face |
| `Combat.Guard.PushbackDuration` | 0,1 s | technique, `[proposé]` | Durée du recul de 1 stud d'un coup bloqué (§3.3 règle 3) |
| `Fighters.ChangeCooldown` | 5 s | `[EQ]` RG-CHR-03 | Changement de combattant au plus toutes les 5 s (§5 point 6) |
| `Fighters.Kits.RubberBrawler.Abilities.Ability3.GrabRangeTolerance` | 4 studs | `[EQ]` RG-CBT-12 | Saisie du Grappin acceptée jusqu'à 25 + 4 studs |
| `Fighters.Kits.VoidSorcerer.Abilities.Ability1.ZoneStunDuration` | 0,25 s | `[EQ-proposé]` T-010 | Durée de chaque stun renouvelé de l'Orbe (supérieure à `ZoneStunRefresh` = 0,2 s pour un stun continu) |
| `Fighters.Tech.AbilityHurtboxMargin` | 0 stud | `[EQ-proposé]` I-1 de T-010 | Portées de capacité mesurées au centre de la cible (§3.6) |
| `Fighters.Tech.VerticalTolerance` | 6 studs | technique | Écart vertical maximal entre une forme de capacité et la racine de la cible (AN-08) |
| `Fighters.Tech.AimWallMargin` | 1,5 stud | `[EQ-proposé T-010]` (décision S-05 d'AG-00, 20/12/2026) | Le point visé de la Fracture et de l'Implosion s'arrête au premier obstacle, reculé de cette marge (§3.6 règle 4 ; `fighters/void-sorcerer.md` §2.4 et §3) |
| `Security.Points.IntentRefused` | 2 points | `[EQ]` FON-ADM-002 | Points de suspicion d'un refus d'intention dont l'intervalle est inférieur à 0,30 s (§3.1 règle 1, TA-CBT-001-3) |
| `Combat.Tech.ClaimVerticalTolerance` | 6 studs | technique | Écart vertical maximal accepté pour une annonce de coup |
| `Combat.Tech.ClaimFrontHalfAngleDeg` | 90° | technique (AG-10 S-04.5) | Annonce de coup : cible dans le demi-espace avant de l'attaquant |
| `Combat.Tech.ClaimLateGrace` | 0,25 s | technique (AG-10 S-04.4) | Annonce acceptée jusqu'à la fin de la fenêtre active + min(ping, 0,25 s) |
| `Combat.Parry.OneWayLatencyFactor` | 0,5 | technique | Latence aller = ping aller-retour × 0,5 (§3.4 règle 1) |
| `Combat.LockOn.MaxDistance`, `ConeDeg`, `LineOfSightBreak` | 60 studs, 90°, 2 s | `[EQ]` FON-CTL-001 | Verrouillage de cible (cible de référence du dash, visée M1) |

### 8.2 Clés techniques de I-4 (T-009), `[proposé]`

| Clé | Valeur | Rôle |
|---|---|---|
| `Combat.Tech.HurtboxBodyRadius` | 1 stud | Demi-largeur du torse R6 ajoutée à `Hitbox.HurtboxMargin` (hurtbox des M1 = corps + 0,5) ; sert aussi au « point libre » du Ressort Météore |
| `Combat.Tech.KnockbackLaunchFactor` | 2 | Vitesse verticale initiale = `LaunchHeight` × facteur / durée (parabole de la Fracture) |
| `Combat.Tech.DummyResetDelay` | 3 s | Mannequin KO : remis à neuf après ce délai (Training, hub) |
| `Combat.Tech.CharacterPartWait` | 5 s | Attente maximale du Humanoid d'un personnage ou d'un mannequin |
| `Combat.Tech.ParryFlashReducedLifetime` | 0,05 s | Flash de parade raccourci si « flashs réduits » (ENF-ACC-002) |
| `Combat.Tech.BindPriority` | 2000 | Priorité des actions de combat dans ContextActionService |
| `Combat.Tech.WallCraterMinDistance` | 0,05 stud | En deçà, le knockback est considéré comme bloqué d'emblée |
| `Combat.Tech.MotionEndGrace` | 0,15 s | Délai avant le contrôle de position de fin de knockback |
| `Dash.Tech.EndCheckGrace` | 0,15 s | Délai avant le contrôle de position de fin de dash |
| `Dash.Tech.ServerAerialProbe` | 3,5 studs | Longueur du rayon vers le sol qui classe un dash comme aérien |
| `Fighters.Tech.SwapContexts` | `{ "Hub", "Training" }` | Contextes où le changement de combattant est autorisé (§5 point 6 : le Training est une zone du hub ; FON-HUB-001, FON-NAV-003 A2) |

Les autres clés de `Combat.Tech`, `Dash.Tech`, `Fighters.Tech` et `Pvp` (noms d'attributs, touches de repli, pas de réplication, plafonds de journal, bornes de boucle, paramètres de caméra d'orbite et de placeholders, `Combat.Fx`) sont purement techniques ou d'affichage : elles n'ont aucune valeur d'équilibrage. Le fichier de code fait foi pour elles.

### 8.3 Propositions non appliquées au code (à valider)

`Combat.Parry.AntiSpamMaxPresses`, `Combat.Parry.AntiSpamPressWindow` (IC-11, AN-03) et `Combat.Abilities.RecoveryCancelableFrom` (IC-08, AN-05) sont ci-dessus marquées « proposition non appliquée ». Elles n'existent pas dans le code. Décisions du 20/12/2026 : les deux clés d'anti-spam sont retenues par AG-00 comme défauts réversibles (HYP-T006-02) et seront créées par AG-04 sous T-018 ; pour `RecoveryCancelableFrom`, le propriétaire a gardé la règle du code (HYP-T006-04, CdCF v0.2), la clé n'est pas créée.
