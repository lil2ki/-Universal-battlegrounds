# Configuration d'équilibrage de l'Alpha (`[EQ]`)

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | NON TESTÉ, proposé pour validation AG-00 |
| Date | 15/12/2026 |
| Destination | `src/shared/Config/` (un module par bloc ci-dessous) |
| Règles liées | `alpha-gameplay.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md`, `alpha-assets.md` |

## 0. Conventions

- Chaque valeur porte l'un des marqueurs suivants :
  - `-- [EQ] <réf.>` : valeur reprise telle quelle du CdCF ;
  - `-- [EQ-proposé]` : valeur absente du CdCF et proposée par AG-02, à confirmer en playtest ;
  - `-- [EQ-proposé IC-xx]` : la valeur diffère du CdCF pour lever une incohérence (voir `alpha-gameplay.md` §11).
- Unités : secondes (s), studs, points de vie (PV), degrés (°), studs/s. Pas de frames dans la configuration. Les équivalences en frames (60 FPS) sont données dans les fiches, pour l'animation seulement.
- Les vecteurs sont des tables simples `{ X =, Y =, Z = }`, sans `Vector3`, pour que les tests Lune puissent les charger. Convention : X = largeur, Y = hauteur, Z = profondeur vers l'avant.
- `OffsetForward` / `OffsetUp` sont des décalages en studs depuis le `HumanoidRootPart` de l'attaquant, selon son `LookVector` et l'axe vertical.
- Les références d'assets sont des **clés** du manifeste (`UB_<Type>_<Nom>_<Variante>`), résolues via `ReplicatedStorage.Shared.Assets`. Jamais de `rbxassetid://` (plan accéléré §5.2).
- Le code ne contient aucune de ces valeurs en dur (RG-CHR-06, ENF-MNT-004). Un test Lune doit vérifier que les modules se chargent et que toutes les clés listées existent.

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
			DamagePerTick = 1.25, -- [EQ] (total 10)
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
		Activation = 0.60, -- [EQ]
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

Toute valeur chiffrée citée dans `alpha-gameplay.md` et dans les fiches combattants renvoie à une clé ci-dessus, par son chemin (par exemple `Combat.Guard.BreakStun`). Les seules constantes non configurables sont structurelles : le nombre d'états, le nombre de slots de capacités (4) et l'ordre de résolution (§10 de `alpha-gameplay.md`).
