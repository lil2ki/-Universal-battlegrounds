--!strict
-- Config/Fighters : registre des combattants et kits (FON-CHR-001 à 003, FON-ULT-001).
-- Un combattant = une entrée de Roster + un kit (Kits.<Id>) + des clés d'assets du manifeste.
-- Valeurs reportées de docs/05-Design/alpha-config.md §3 et §4 (T-006) par T-010. Aucun code ne teste un Id.
-- Les clés techniques (pas d'équilibrage) sont dans Tech.

local Fighters = {
	DefaultFighterId = "RubberBrawler",
	ChangeCooldown = 5, -- [EQ] RG-CHR-03
	IdMaxLength = 32,

	Bounds = { -- [EQ] RG-CHR-05
		SpeedModifierMin = 0.85,
		SpeedModifierMax = 1.15,
		M1DamageMultiplierMin = 0.9,
		M1DamageMultiplierMax = 1.1,
	},

	-- statut : "active" | "soon" | "retired" (RG-CHR-02, CA-CHR-001-2)
	-- SpeedModifier = Stats.WalkSpeedMultiplier / RunSpeedMultiplier de alpha-config.md (même valeur).
	Roster = {
		RubberBrawler = { Status = "active", SpeedModifier = 1.0, M1DamageMultiplier = 1.0 },
		VoidSorcerer = { Status = "active", SpeedModifier = 1.0, M1DamageMultiplier = 1.0 },
		ShadeLord = { Status = "soon", SpeedModifier = 1.0, M1DamageMultiplier = 1.0 }, -- vague B
	},

	AbilitySlots = 4,
	SlotNames = { "Ability1", "Ability2", "Ability3", "Ability4" }, -- touches 1 à 4 (structurel)
	UltimateSlotName = "Ultimate", -- touche G

	-- Comportements connus (alpha-gameplay.md §5.2) : une capacité = un comportement + des paramètres.
	Behaviors = {
		Abilities = {
			"ExtendingStrike",
			"ChanneledCone",
			"GrabLine",
			"LeapSlam",
			"ProjectileZone",
			"SelfBurst",
			"Teleport",
			"DelayedGroundZone",
		},
		Ultimates = { "ConeCinematic", "PointCinematic" },
	},

	Kits = {
		-- alpha-config.md §3 ; fiche docs/05-Design/fighters/rubber-brawler.md
		RubberBrawler = {
			Identity = {
				DisplayNameKey = "Fighter.RubberBrawler.Name", -- nom de travail (D-06), revue PI avant publication
				Archetype = "ElasticBrawler",
				Difficulty = 1, -- [EQ] FON-CHR-002
				Free = true, -- RG-CHR-01 [HYP] D-02, défaut appliqué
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
					Reaction = { Type = "Knockback", Distance = 12, Duration = 0.25, StunAfter = 0.20 }, -- [EQ] / [EQ-proposé]
					Blockable = true, -- [EQ]
					Parryable = true, -- [EQ]
					Unblockable = false,
					GuardDamage = 25, -- [EQ] 10.4.1
					CancelOnHit = "Activation", -- [EQ]
					StopsOnObstacle = true, -- [EQ] (ligne de vue)
					HitStop = 0.05,
					Assets = {
						Anim = "UB_Anim_RubberBrawlerSlingFist_Cast",
						Vfx = { "UB_Vfx_RubberBrawlerSlingFist_Trail", "UB_Vfx_CommonHitSpark_Heavy" },
						Sfx = { "UB_Sfx_RubberBrawlerSlingFist_Stretch", "UB_Sfx_RubberBrawlerSlingFist_Snap" },
						Arm = "UB_Mesh_RubberBrawlerArm_Stretch", -- branché après la levée de R3 (T-013)
						Fist = "UB_Mesh_RubberBrawlerFist_Default",
					},
				},
				Ability2 = {
					Id = "SpringBarrage", -- « Rafale Caoutchouc »
					Behavior = "ChanneledCone",
					CanCastInAir = false, -- [EQ]
					Activation = 0.35, -- [EQ-proposé IC-02] CdCF : 0,25 (contraire à RG-CHR-08)
					TickInterval = 0.15, -- [EQ]
					TickCount = 8, -- [EQ]
					DamagePerTick = 1.25, -- [EQ] (total 10)
					Duration = 1.55, -- [EQ-proposé IC-03] CdCF : 1,2
					Cooldown = 10, -- [EQ]
					Hitbox = { Shape = "Cone", Range = 10, AngleDeg = 60 }, -- [EQ]
					MaxTargets = 3, -- [EQ-proposé]
					TickReaction = { Type = "Stun", Duration = 0.25 }, -- [EQ-proposé] > intervalle : stun maintenu
					FinalReaction = { Type = "Knockback", Distance = 8, Duration = 0.20, StunAfter = 0.20 }, -- [EQ] / [EQ-proposé]
					Blockable = true, -- [EQ]
					Parryable = false, -- [EQ]
					Unblockable = false,
					GuardDamagePerTick = 25, -- [EQ]
					ContinuesOnTargetGuardBreak = true, -- [EQ]
					CancelOnHit = "Whole", -- [EQ]
					CasterRooted = true, -- [EQ-proposé]
					CasterTurnRateDeg = 180, -- [EQ-proposé] degrés par seconde
					TickHitStop = 0, -- [EQ-proposé]
					FinalHitStop = 0.05,
					Assets = {
						Anim = "UB_Anim_RubberBrawlerSpringBarrage_Start",
						LoopAnim = "UB_Anim_RubberBrawlerSpringBarrage_Loop",
						EndAnim = "UB_Anim_RubberBrawlerSpringBarrage_End",
						Vfx = { "UB_Vfx_RubberBrawlerSpringBarrage_Pistons" },
						Sfx = { "UB_Sfx_RubberBrawlerSpringBarrage_Loop", "UB_Sfx_CommonHit_Light" },
					},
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
					GrabRangeTolerance = 4, -- [EQ] validation serveur : saisie à ≤ Range + 4 studs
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
					Assets = {
						Anim = "UB_Anim_RubberBrawlerElasticGrapple_Cast",
						PullAnim = "UB_Anim_RubberBrawlerElasticGrapple_Pull",
						HeadbuttAnim = "UB_Anim_RubberBrawlerElasticGrapple_Headbutt",
						VictimAnim = "UB_Anim_CommonGrabbed_Default",
						Vfx = { "UB_Vfx_RubberBrawlerElasticGrapple_Snap", "UB_Vfx_CommonHitSpark_Heavy" },
						Sfx = {
							"UB_Sfx_RubberBrawlerElasticGrapple_Stretch",
							"UB_Sfx_RubberBrawlerElasticGrapple_Snap",
						},
						Arm = "UB_Mesh_RubberBrawlerArm_Stretch",
						Fist = "UB_Mesh_RubberBrawlerFist_Default",
					},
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
					Reaction = { Type = "Ragdoll", Duration = 1.0, KnockbackDistance = 0 }, -- [EQ] / [EQ-proposé]
					Blockable = true, -- [EQ]
					Parryable = false, -- [EQ]
					Unblockable = false,
					GuardDamage = 25, -- [EQ] 10.4.1
					CancelOnHit = "Activation", -- [EQ] non annulable en l'air
					GroundImpact = true, -- [EQ] cratère (FON-HUB-005)
					HitStop = 0.10, -- [EQ-proposé]
					Assets = {
						Anim = "UB_Anim_RubberBrawlerMeteorSpring_Crouch",
						AirAnim = "UB_Anim_RubberBrawlerMeteorSpring_Air",
						LandAnim = "UB_Anim_RubberBrawlerMeteorSpring_Land",
						Vfx = {
							"UB_Vfx_RubberBrawlerMeteorSpring_Coil",
							"UB_Vfx_RubberBrawlerMeteorSpring_Shockwave",
							"UB_Vfx_CommonCrater_Default",
							"UB_Vfx_CommonDust_Impact",
						},
						Sfx = { "UB_Sfx_RubberBrawlerMeteorSpring_Compress", "UB_Sfx_RubberBrawlerMeteorSpring_Impact" },
					},
				},
			},
			Ultimate = {
				Id = "ColossusFist", -- « Poing Colosse »
				Behavior = "ConeCinematic",
				-- [EQ] CdCF v0.2, FON-CHR-002 : décision du propriétaire du 20/12/2026 (HYP-T006-03), 0.60 avant.
				-- Marge de 0,1 s pour CA-ULT-001-3 : 0,7 s d'annonce, soit 0,5 s après 200 ms de latence aller.
				Activation = 0.70,
				Hitbox = { Shape = "Cone", Range = 18, AngleDeg = 70 }, -- [EQ]
				MaxTargets = 1, -- [EQ]
				CinematicDuration = 2.5, -- [EQ]
				Damage = 30, -- [EQ]
				MissRecovery = 1.0, -- [EQ]
				VictimEndOffsetForward = 6, -- [EQ-proposé] position de la cible à la fin
				TrackTarget = false,
				CancelOnHit = "Activation", -- [EQ] FON-ULT-001 A2
				Assets = {
					Anim = "UB_Anim_RubberBrawlerColossusFist_Cast",
					CasterAnim = "UB_Anim_RubberBrawlerColossusFist_Caster",
					VictimAnim = "UB_Anim_RubberBrawlerColossusFist_Victim",
					WhiffAnim = "UB_Anim_RubberBrawlerColossusFist_Whiff",
					CameraAnim = "UB_Anim_RubberBrawlerColossusFist_Camera",
					Vfx = {
						"UB_Vfx_RubberBrawlerColossusFist_Aura",
						"UB_Vfx_RubberBrawlerColossusFist_Shockwave",
						"UB_Vfx_CommonCrater_Default",
					},
					Sfx = { "UB_Sfx_RubberBrawlerColossusFist_Inflate", "UB_Sfx_RubberBrawlerColossusFist_Impact" },
					Arm = "UB_Mesh_RubberBrawlerArm_Colossus",
				},
			},
		},

		-- alpha-config.md §4 ; fiche docs/05-Design/fighters/void-sorcerer.md
		VoidSorcerer = {
			Identity = {
				DisplayNameKey = "Fighter.VoidSorcerer.Name",
				Archetype = "SpaceManipulator",
				Difficulty = 3, -- [EQ] FON-CHR-003
				Free = true, -- RG-CHR-01 [HYP] D-02, défaut appliqué
			},
			Dash = {
				Style = "Blink",
				OffensiveTeleportFraction = 0.8, -- [EQ] 10.5.3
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
					ZoneTickTimes = { 0.25, 0.75, 1.25 }, -- [EQ-proposé]
					DamagePerTick = 2, -- [EQ] (total 6)
					PullSpeed = 12, -- [EQ-proposé] studs/s vers le centre
					PullStopDistance = 1.5, -- [EQ-proposé]
					ZoneStunRefresh = 0.2, -- [EQ-proposé] stun renouvelé tant que la cible est dans la zone
					ZoneStunDuration = 0.25, -- [EQ-proposé T-010] > ZoneStunRefresh : stun continu entre deux renouvellements
					MaxTargets = 4, -- [EQ-proposé]
					Blockable = true, -- [EQ]
					Parryable = false, -- [EQ]
					Unblockable = false,
					GuardDamageOnce = 25, -- [EQ] (IC-10 : une seule fois par activation et par cible)
					PullAppliesWhileGuarding = true, -- [EQ]
					CancelOnHit = "Activation", -- [EQ]
					DespawnOnCasterDeath = true, -- [EQ]
					TickHitStop = 0,
					Assets = {
						Anim = "UB_Anim_VoidSorcererPullOrb_Cast",
						Vfx = { "UB_Vfx_VoidSorcererPullOrb_Projectile", "UB_Vfx_VoidSorcererPullOrb_Zone" },
						Sfx = { "UB_Sfx_VoidSorcererPullOrb_Hum" },
					},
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
					Reaction = { Type = "Knockback", Distance = 22, Duration = 0.45, StunAfter = 0.20 }, -- [EQ] / [EQ-proposé]
					Blockable = true, -- [EQ]
					Parryable = true, -- [EQ]
					Unblockable = false,
					GuardDamage = 25, -- [EQ] 10.4.1
					CancelOnHit = "Activation", -- [EQ]
					HitStop = 0.05,
					Assets = {
						Anim = "UB_Anim_VoidSorcererRepulseWave_Cast",
						Vfx = { "UB_Vfx_VoidSorcererRepulseWave_Wave" },
						Sfx = { "UB_Sfx_VoidSorcererRepulseWave_Blast" },
					},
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
					CancelOnHit = "None", -- [EQ] « non annulable une fois lancée » (= Cancelable false)
					Backstab = {
						MaxDistance = 4, -- [EQ]
						MinBackAngleDeg = 120, -- [EQ-proposé]
						Window = 1.0, -- [EQ]
						M1Multiplier = 1.5, -- [EQ] (+50 %)
						ConsumedOnNextM1Swing = true, -- [EQ-proposé] consommé au premier M1 (T-009)
					},
					Assets = {
						Anim = "UB_Anim_VoidSorcererVoidStep_Cast",
						Vfx = {
							"UB_Vfx_VoidSorcererVoidStep_Vanish",
							"UB_Vfx_VoidSorcererVoidStep_Appear",
							"UB_Vfx_VoidSorcererVoidStep_Backstab",
						},
						Sfx = { "UB_Sfx_VoidSorcererVoidStep_Zip" },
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
					Assets = {
						Anim = "UB_Anim_VoidSorcererFracture_Cast",
						Vfx = {
							"UB_Vfx_VoidSorcererFracture_Marking",
							"UB_Vfx_VoidSorcererFracture_Rupture",
							"UB_Vfx_CommonCrater_Default",
						},
						Sfx = { "UB_Sfx_VoidSorcererFracture_Crackle", "UB_Sfx_VoidSorcererFracture_Shatter" },
					},
				},
			},
			Ultimate = {
				Id = "Implosion", -- « Implosion »
				Behavior = "PointCinematic",
				Activation = 0.80, -- [EQ]
				PointMaxDistance = 40, -- [EQ]
				TrackTarget = false, -- [EQ-proposé] point figé au début de l'activation
				Hitbox = { Shape = "Sphere", Radius = 7 }, -- [EQ]
				MaxCinematicTargets = 1, -- [EQ] A1 : la plus proche du centre
				CinematicDuration = 2.5, -- [EQ]
				Damage = 30, -- [EQ]
				MissRecovery = 1.0, -- [EQ]
				WarningVisibleToAll = true, -- [EQ] CA-CHR-003-3
				CancelOnHit = "Activation", -- [EQ] FON-ULT-001 A2
				Assets = {
					Anim = "UB_Anim_VoidSorcererImplosion_Cast",
					CasterAnim = "UB_Anim_VoidSorcererImplosion_Caster",
					VictimAnim = "UB_Anim_VoidSorcererImplosion_Victim",
					WhiffAnim = "UB_Anim_VoidSorcererImplosion_Whiff",
					CameraAnim = "UB_Anim_VoidSorcererImplosion_Camera",
					Vfx = {
						"UB_Vfx_VoidSorcererImplosion_WarningCircle",
						"UB_Vfx_VoidSorcererImplosion_Sphere",
						"UB_Vfx_VoidSorcererImplosion_Fold",
						"UB_Vfx_VoidSorcererImplosion_Release",
					},
					Sfx = { "UB_Sfx_VoidSorcererImplosion_Charge", "UB_Sfx_VoidSorcererImplosion_Release" },
				},
			},
		},
	},

	-- Technique T-010 (pas d'équilibrage) : simulation, attributs répliqués, refus, entrées, placeholders.
	Tech = {
		Half = 0.5, -- moitié (demi-angle d'un cône, demi-largeur d'une boîte)
		SimulationStep = 0.05, -- échantillonnage de l'arc du Ressort Météore (s)
		AbilityHurtboxMargin = 0, -- marge ajoutée aux formes des capacités (portées mesurées au centre de la cible)
		VerticalTolerance = 6, -- écart vertical max entre la forme et la racine de la cible (studs)
		RootHeightAboveGround = 3, -- hauteur du HumanoidRootPart R6 au-dessus du sol (studs)
		GroundProbeUp = 4, -- départ du rayon de sol au-dessus du point testé (studs)
		GroundSearchDepth = 12, -- recherche du sol sous un point d'arrivée ou un point visé (studs)
		TeleportSearchStep = 1, -- recul par pas lors de la recherche d'un point d'arrivée valide (studs)
		-- [EQ-proposé T-010] S-05 (revue AG-10, décision AG-00 du 20/12/2026) : le point visé de la Fracture et de
		-- l'Implosion s'arrête au premier obstacle, reculé de cette marge (même valeur que VoidStep.WallMargin).
		AimWallMargin = 1.5,
		-- S-03 / S-04 (décision AG-00 du 20/12/2026) : motifs des demandes d'épinglage comptées par
		-- Services/Fighters/Pin, seul point d'ancrage serveur (capacités T-010, gel du match T-011).
		PinReasons = { FighterPin = "FighterPin", MatchFreeze = "MatchFreeze" },
		StepErrorLogInterval = 5, -- S-06 : intervalle min entre deux journaux d'une même erreur du pas serveur (s)
		GrabHoldMargin = 0.1, -- marge du stun de saisie au-delà de traction + délai du coup de tête (s)
		GrabSuffix = "_Grab", -- attackId du coup de saisie (0 dégât) dans le journal
		HoldSuffix = "_Hold", -- attackId du maintien du stun de zone (0 dégât)
		CatchSuffix = "_Catch", -- attackId de la capture d'ultime (0 dégât)
		SecondarySuffix = "_Secondary", -- attackId des cibles secondaires d'un ultime (A1)
		StatusActive = "active",
		StatusRetired = "retired",
		RequiredAbilityFields = { "Activation", "Duration", "Cooldown" }, -- champs 10.6.1 numériques obligatoires
		CancelOnHitValues = { "Activation", "Whole", "None" },
		-- RG-CHR-03 : contextes (attribut UB_Context, alpha-ux.md §1.9) où le changement est permis ; nil = hub.
		SwapContexts = { "Hub", "Training" },
		QueueContext = "Queue",
		Refusals = { -- motifs renvoyés par IntentResult (clés fighters.<motif> côté UI)
			Unknown = "unknown_fighter",
			Unavailable = "not_available",
			NotInHub = "not_in_hub",
			InQueue = "locked_queue",
			Already = "already_equipped",
			Cooldown = "wait_cooldown",
			NotReady = "not_ready",
		},
		ContextAttribute = "UB_Context",
		SwapReadyAtAttribute = "UB_FighterSwapReadyAt",
		FighterIdAttribute = "UB_FighterId", -- même valeur que Config.Combat.Tech.FighterIdAttribute
		MatchIdAttribute = "UB_MatchId",
		StateAttribute = "UB_State",
		AwakeningAttribute = "UB_Awakening",
		CooldownAttributePrefix = "UB_CdEnd_", -- même convention que Config.Combat.Tech (HUD T-012)
		DummyTag = "UB_Dummy",
		FxRange = 150, -- rayon de diffusion des événements hors match (studs), comme Config.Combat.Tech.FxRange
		EventKind = "Fighter", -- champ `type` des CombatEvent émis par T-010
		CombatApiWait = 10, -- attente max de CombatApi au démarrage (s)
		-- Client
		BindKeys = true, -- false si T-012 lie lui-même les touches sur Input/Actions
		BindPriority = 2000, -- priorité ContextActionService (comme Config.Combat.Tech.BindPriority)
		Keys = { Ability1 = "One", Ability2 = "Two", Ability3 = "Three", Ability4 = "Four", Ultimate = "G" },
		AimRayLength = 500, -- rayon souris -> monde pour le point visé (studs)
		-- Caméra cinématique P2 (alpha-assets.md : « orbite lente scriptée », AG-00 18/12/2026), lanceur et cible
		-- seulement (RG-ULT-04) ; option « secousses réduites » : zoom simple (Placeholder.CinematicFieldOfView).
		CinematicCamera = {
			OrbitRadius = 16, -- distance horizontale au centre de la scène (studs)
			OrbitHeight = 7, -- hauteur de la caméra au-dessus du centre (studs)
			OrbitDegPerSecond = 24, -- vitesse angulaire (60° sur 2,5 s)
			LookHeight = 2, -- point regardé au-dessus du centre (studs)
		},
		ArmUseMesh = false, -- réserve R3 (T-013) : maillage du bras branché seulement après confirmation Studio
		Placeholder = {
			ArmThickness = 0.8, -- PH-M Block : longueur portée par Size.Z
			ArmColor = "Bright orange",
			FistSize = 1.4,
			ArmShoulderOffset = 1, -- décalage latéral de l'épaule par rapport à la racine (studs)
			TelegraphThickness = 0.2,
			TelegraphTransparency = 0.6,
			TelegraphColor = "Toothpaste",
			WarningColor = "Really red",
			ImpactColor = "Institutional white",
			OrbColor = "Black",
			AuraColor = "Bright orange",
			FxLifetime = 0.35,
			FxSize = 2,
			CinematicFieldOfView = 50, -- zoom simple (option « secousses réduites » et placeholder caméra)
			ProjectileSizeFactor = 2, -- diamètre visuel de l'orbe = facteur × rayon
			BackstabStarSize = 0.6,
			DiscRollDeg = 90, -- cylindre Roblox couché à plat (axe X vertical) pour les marquages au sol
			FolderName = "UB_FighterFx", -- dossier local des placeholders (jamais répliqué, CanQuery = false)
		},
	},
}

return Fighters
