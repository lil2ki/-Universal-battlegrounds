--!strict
-- Config/Pvp : disques, files, arènes, match 1v1, récompenses et carte grise [EQ] (CdCF 10.9, FON-PVP-001 à 006,
-- FON-HUB-001/002/004). Source : docs/05-Design/alpha-config.md §5 « Match1v1 » (T-006), reporté par T-011.
-- Correspondance : Match1v1.Disc -> Discs (+ Modes.Duel pour le nombre de joueurs et le décompte),
-- Match1v1.Arena -> Arenas, Match1v1.Rounds / Rewards -> Modes.Duel, Forfeit, AntiFarm.
-- Joueurs par instance (20 [HYP], D-03) : réglage de la place Roblox, pas du code.

return {
	Discs = {
		PollInterval = 0.25, -- [EQ] FON-PVP-001 (RG-PVP-04 : positions, pas Touched)
		EnterDelay = 0.5, -- [EQ] FON-PVP-001 (RG-PVP-05)
		ExitDelay = 0.5, -- [EQ] FON-PVP-001
		Height = 8, -- [EQ] FON-PVP-001
		Radius = { Duel = 6, Duo = 8, FreeForAll = 10, Ranked = 6 }, -- [EQ] FON-PVP-001 (1v1 = 6)
		CountdownSyncTolerance = 0.3, -- [EQ] CA-PVP-002-2
		LongWaitHint = 120, -- [EQ] FON-PVP-002 A4
		FullDiscPushSpeed = 6, -- [EQ-proposé] studs/s, poussée douce hors du disque
		RingColors = { -- [EQ] FON-PVP-002 (états du contrat UX : Free, Waiting, Countdown, ArenaWait, Launch, Soon)
			Free = "White",
			Waiting = "Yellow",
			Countdown = "Green",
			ArenaWait = "Orange",
			Launch = "Red",
			Soon = "Grey",
		},
	},

	Arenas = {
		LoadWaitBeforeStart = 5, -- [EQ] RG-PVP-08
		LoadKickAfter = 15, -- [EQ] RG-PVP-08
		Preparation = 3, -- [EQ] FON-PVP-003
		CeilingHeight = 80, -- [EQ] FON-HUB-004
		CatchDepth = 40, -- [EQ-proposé] zone de rattrapage sous le sol (RG-HUB-09)
		-- [EQ-proposé] S-03 (revue AG-10 de T-011) : marge (studs) autour du carré du sol et au-dessus du plafond ;
		-- un membre du match au-delà est replacé dans l'arène et signalé (suspicion Teleport).
		BoundsMargin = 6,
		SpawnsPerTeam = 4, -- [EQ] FON-HUB-004 (2 × 4)
		TeamSpawnDistance = 30, -- [EQ-proposé] distance du centre aux points d'une équipe
		TeamSpawnSpacing = 6, -- [EQ-proposé]
		Podium = { Forward = 0, Side = -40, Height = 2, Size = 8 }, -- [EQ-proposé] point de podium MVP
		Designs = {
			Plateau = { -- A1, A2 : plateau rocheux, quelques couvertures
				Size = 120, -- [EQ] FON-HUB-004
				Covers = {
					{ X = -20, Z = 18, W = 8, H = 6, D = 6 },
					{ X = 22, Z = -16, W = 6, H = 5, D = 8 },
					{ X = 0, Z = 30, W = 10, H = 4, D = 4 },
				},
			},
			Carrefour = { -- A3, A4 : intersection urbaine (version grise : blocs en bordure, caisses)
				Size = 160, -- [EQ] FON-HUB-004
				Covers = {
					{ X = -50, Z = -50, W = 40, H = 24, D = 40 },
					{ X = 50, Z = -50, W = 40, H = 24, D = 40 },
					{ X = -50, Z = 50, W = 40, H = 24, D = 40 },
					{ X = 50, Z = 50, W = 40, H = 24, D = 40 },
					{ X = 12, Z = 10, W = 4, H = 4, D = 4 },
					{ X = -14, Z = -8, W = 4, H = 4, D = 4 },
				},
			},
		},
		-- Ordre = ordre d'allocation. Distances ≥ 1 000 studs du hub et entre arènes (FON-HUB-004, CA-HUB-004-1).
		List = {
			{ Id = "A1", Design = "Plateau", Offset = { X = 1500, Z = 0 } },
			{ Id = "A2", Design = "Plateau", Offset = { X = -1500, Z = 0 } },
			{ Id = "A3", Design = "Carrefour", Offset = { X = 0, Z = 1500 } },
			{ Id = "A4", Design = "Carrefour", Offset = { X = 0, Z = -1500 } },
		},
	},

	Modes = {
		Duel = { -- 1v1, FON-PVP-006
			Enabled = true,
			MinPlayers = 2, -- [EQ] 10.9.2 (PlayersRequired)
			MaxPlayers = 2, -- [EQ] 10.9.2
			Countdown = 5, -- [EQ] 10.9.2
			CompatibleArenas = { "A1", "A2", "A4" }, -- [EQ] FON-HUB-004 (A4 en débordement)
			RoundsToWin = 2, -- [EQ] 10.9.2 (BO3)
			RoundDuration = 90, -- [EQ] 10.9.2
			MaxRounds = 5, -- [EQ] 10.9.2 (puis match nul)
			RoundEndAnnounce = 2, -- [EQ] FON-PVP-004 / 006
			TimeoutRule = "HighestHpPercent", -- [EQ] 10.9.2
			HpTieEpsilon = 0.05, -- [EQ-proposé] égalité si |écart| < 0,05 PV
			TieRule = "Replay", -- [EQ] 10.9.2
			KOPrecedenceOverTimeout = true, -- [EQ-proposé]
			Rewards = { -- calculées et journalisées en Alpha, attribution en vague B (P-04)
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
		},
		FreeForAll = { Enabled = false }, -- vague B (A-07)
		Duo = { Enabled = false }, -- vague C
		Ranked = { Enabled = false }, -- V2 (disque « Bientôt »)
	},

	Forfeit = {
		WinnerRewardMultiplier = 0.5, -- [EQ] RG-PVP-11
		MaxResolveDelay = 2, -- [EQ] CA-PVP-005-1
		ResetCharacterDisabled = true, -- [EQ] RG-PVP-15
	},

	AntiFarm = { -- RG-PVP-02
		MinMatchDuration = 30, -- [EQ]
		LoserMinDamage = 10, -- [EQ]
		SameOpponentMatchLimit = 5, -- [EQ]
		SameOpponentWindow = 3600, -- [EQ] (1 h)
		SameOpponentMultiplier = 0.5, -- [EQ]
	},

	Flow = {
		EndScreenDuration = 10, -- [EQ] CA-NAV-009-2 (retour automatique au hub)
		ReadyProbeInterval = 0.25, -- [EQ-proposé] client : test du sol de l'arène avant MatchClientReady
		ReadyProbeDepth = 20, -- [EQ-proposé] studs sous le personnage
		SpawnHeight = 4, -- [EQ-proposé] hauteur du HumanoidRootPart au-dessus du sol au placement
		-- [EQ-proposé] S-02 (revue AG-10 de T-011) : attente maximale d'une fin de cinématique d'ultime quand le round
		-- doit être résolu (KO ou fin du chrono) ; = plus longue CinematicDuration de Config.Fighters (2,5 s) + 2 s.
		-- Au-delà, la sonde de cinématique est ignorée (journalisé). Contrôlé par tests/MatchSafety.
		CinematicHoldMax = 4.5,
		-- [EQ-proposé] S-02 : durée de vie maximale d'un match (chien de garde), depuis sa création. Au-delà : fin
		-- forcée (nul), retour au hub et libération de l'arène. Pire cas normal : LoadWaitBeforeStart + MaxRounds ×
		-- (Preparation + RoundDuration + CinematicHoldMax + RoundEndAnnounce) + Ceremony.MaxDuration + EndScreenDuration
		-- = 5 + 5 × 99,5 + 8 + 10 = 520,5 s (contrôlé par tests/MatchSafety).
		MatchMaxDuration = 540,
	},

	-- S-07 (décision AG-00 du 20/12/2026) : Players.CharacterAutoLoads = false ; MatchService décide seul de toutes
	-- les réapparitions (arrivée, mort hors match, fin de round, retour au hub).
	Respawn = {
		OutOfMatchDelay = 3, -- [EQ-proposé] mort au hub, au Training ou en file (aligné sur la Fosse, FON-HUB-003)
	},

	-- Clés techniques de MatchService et MatchController (T-011, pas de valeur d'équilibrage).
	Tech = {
		MatchIdAttribute = "UB_MatchId", -- même nom que Config.Combat.Tech.MatchIdAttribute (architecture §5)
		TeamAttribute = "UB_Team",
		ContextAttribute = "UB_Context", -- alpha-ux.md §1.9
		DiscIdAttribute = "UB_DiscId", -- I-1 (T-011) : disque où le joueur est inscrit (bandeau de file)
		Contexts = { Hub = "Hub", Training = "Training", Queue = "Queue", Match = "Match" },
		DiscAttributes = { -- alpha-ux.md §1.9 (modèle du disque)
			Mode = "UB_Mode",
			State = "UB_State",
			Count = "UB_Count",
			Max = "UB_Max",
			CountdownEnd = "UB_CountdownEnd",
			QueuePos = "UB_QueuePos",
		},
		DiscTag = "UB_Disc", -- tag CollectionService des modèles de disque (Config.UI.Discs.Tag, T-012)
		DummyKindAttribute = "UB_DummyKind",
		DummyDamageAttribute = "UB_DummyDamage", -- dégâts cumulés (training.dummy.damage)
		Notify = { -- clés de docs/06-UX/strings.md
			Full = "disc.full",
			LongWait = "queue.long_wait",
			NotReady = "queue.not_ready",
		},
		-- S-03 : signal de suspicion d'un membre du match hors de l'arène (CombatApi.Suspicion, fiche ADM).
		BoundsSuspicion = { Category = "Teleport", Reason = "arena_bounds" }, -- catégorie de Config.Security.Points
		CombatApiWait = 10, -- attente max de CombatApi au démarrage (s)
		CharacterPartWait = 5, -- attente max du HumanoidRootPart d'un personnage (s)
		LogPrefix = "[Match]",
		ResetCoreRetries = 10, -- client : essais de SetCore("ResetButtonCallback") (RG-PVP-15)
		ResetCoreRetryDelay = 0.5,
	},

	-- Carte grise générée par code (src/server/World), remplacée plus tard par les meshes d'AG-13 (Assets).
	World = {
		FolderName = "UB_World",
		ClockTime = 17.8, -- D-12 : « cité-arène, fin de journée » (éclairage seul)
		HalfFactor = 0.5, -- constante géométrique (demi-dimension)
		FullTurnDeg = 360,
		Hub = {
			Size = 400, -- [EQ] FON-HUB-001 (≈ 400 × 400)
			FloorThickness = 4,
			WallHeight = 24,
			WallThickness = 4,
			CatchDepth = 60, -- RG-HUB-03 : sous ce niveau, replacé à un point d'apparition
			Spawns = { Count = 8, Radius = 24, Size = 6, ForceFieldDuration = 0 }, -- [EQ] FON-HUB-001 (8 en cercle)
			PlazaRadius = 44,
			MarkerThickness = 0.4,
			DiscRingRadius = 80, -- CA-HUB-001-1 : premier disque à ≤ 10 s de course
			DiscRingWidth = 1,
			ReachMaxSeconds = 10, -- CA-HUB-001-1 : premier disque en <= 10 s de marche (Combat.Movement.WalkSpeed)
			Discs = { -- [EQ] FON-HUB-001 : 3 × 1v1, 1 × 2v2, 1 × FFA, 1 × Ranked
				{ Id = "Duel1", Mode = "Duel" },
				{ Id = "Duel2", Mode = "Duel" },
				{ Id = "Duel3", Mode = "Duel" },
				{ Id = "Duo1", Mode = "Duo" },
				{ Id = "Ffa1", Mode = "FreeForAll" },
				{ Id = "Ranked1", Mode = "Ranked" },
			},
			Training = {
				Center = { X = 130, Z = -130 },
				Size = { X = 100, Z = 90 },
				DummySpacing = 14,
				-- [EQ] FON-HUB-002 : 6 mannequins (comportements Blocker, Counter, Dodger : API combat requise)
				Dummies = { "Static", "Static", "Blocker", "Counter", "Mobile", "Dodger" },
				DummyResetAfter = 5, -- [EQ] FON-HUB-002 (dégâts cumulés remis à 0)
				MobileStep = 6, -- [EQ-proposé] amplitude des pas latéraux
				MobileInterval = 1.5, -- [EQ-proposé]
				DummySize = { Body = 2, Height = 5, Head = 1.2 },
			},
		},
		Palette = { -- couleurs neutres (gris), lisibilité minimale
			Floor = { R = 163, G = 162, B = 165 },
			Wall = { R = 99, G = 95, B = 98 },
			Plaza = { R = 199, G = 199, B = 199 },
			Training = { R = 134, G = 145, B = 155 },
			Disc = { R = 120, G = 120, B = 120 },
			Arena = { R = 140, G = 136, B = 130 },
			Cover = { R = 105, G = 102, B = 100 },
			Podium = { R = 210, G = 190, B = 140 },
			Dummy = { R = 180, G = 170, B = 150 },
			White = { R = 242, G = 243, B = 243 },
			Yellow = { R = 245, G = 205, B = 48 },
			Green = { R = 75, G = 151, B = 75 },
			Orange = { R = 218, G = 133, B = 65 },
			Red = { R = 196, G = 40, B = 28 },
			Grey = { R = 91, G = 93, B = 105 },
		},
	},
}
