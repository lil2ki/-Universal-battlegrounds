--!strict
-- Config/UI : valeurs de l'interface de l'Alpha (T-012 ; docs/06-UX/alpha-ux.md r2, FON-NAV-001 à 010).
-- Positions et tailles reprises des tableaux §3.x (échelle d'abord, offsets en px logiques seulement pour les
-- marges fixes). Les valeurs [EQ] sont marquées. Corrections AN-01 à AN-05 du contrôle AG-09 (T-007) : voir
-- les champs commentés « AN-0x ». Format d'un élément : AP (AnchorPoint), Pos, Size (échelle), YY (RelativeYY),
-- Min / Max (UISizeConstraint, px), Z (ZIndex), MaxText (UITextSizeConstraint), Aspect (UIAspectRatioConstraint).
-- Module pur : requis par chemin (../Config/UI) dans les tests et par instance (Shared.Config.UI) en jeu.

local UI = {
	ShowProgression = false, -- PO-03 : XP et Éclats en vague B
	DefaultLanguage = "en", -- D-01
	FrenchLocalePrefix = "fr", -- D-01 : LocaleId « fr* » => français
	Languages = { "en", "fr" },
	RequestTimeout = 5, -- RG-NAV-04 : délai d'attente client
	Half = 0.5, -- constante géométrique
	Axis = { X = 1, Y = 2 }, -- indices des paires { x, y } (AP, Pos, Size, Min, Max, px)
	Rgb = { R = 1, G = 2, B = 3 }, -- indices des triplets de Colors
	Percent = 100,
	DecimalBase = 10,
	SecondsPerMinute = 60,
	Margin = 0.02, -- §1.2 marges internes
	MarginPx = 8, -- §1.4 espace minimal entre deux cibles tactiles

	Font = "rbxasset://fonts/families/BuilderSans.json",
	TextMin = { Touch = 14, Pc = 12 }, -- §1.3 point 4
	TextMaxDefault = 32,
	CornerPx = 12,
	ButtonCorner = 0.5, -- UICorner en échelle (boutons ronds)
	ScrollBarPx = 6,
	FocusRingPx = 3,
	SpinnerPx = 48,
	SpinnerTurn = 1, -- s par tour
	FullTurnDeg = 360,
	HalfTurnDeg = 180,
	TooltipHold = 0.4, -- s : appui long (info-bulle mobile, cible suivante)
	TooltipDuration = 1.5,
	FlashDuration = 0.15, -- §3.9.1 fin de cooldown
	ShakePx = 2, -- §3.10 refus serveur
	ShakeDuration = 0.1,
	MenuOpenTween = 0.18, -- §3.4 (≤ 0,2 s)
	MenuOpenOffsetY = 0.05,
	FadeTween = 0.2,

	Colors = { -- §1.6
		Panel = { 20, 24, 36 },
		Backdrop = { 11, 13, 20 },
		Text = { 255, 255, 255 },
		TextSecondary = { 184, 192, 214 },
		Accent = { 255, 201, 77 },
		AccentText = { 20, 17, 10 },
		Health = { 76, 217, 100 },
		HealthLow = { 255, 77, 77 },
		HealthTrail = { 154, 160, 174 },
		Guard = { 90, 200, 250 },
		GuardLow = { 255, 159, 10 },
		Awakening = { 179, 107, 255 },
		Track = { 40, 44, 58 },
		Black = { 0, 0, 0 },
		White = { 255, 255, 255 },
		Skeleton = { 70, 74, 88 },
	},
	Transparency = {
		Panel = 0.15,
		Backdrop = 0.35,
		Dim = 0.4,
		Disabled = 0.5,
		SweepMask = 0.45,
		PrepTouch = 0.5, -- §3.8 CA-PVP-003-2
	},
	Thresholds = {
		HealthLow = 0.3, -- §1.6 PV < 30 %
		GuardLow = 25, -- §1.6 garde < 25
		GaugeFull = 100, -- Éveil et garde pleins
		ComboMinHits = 3, -- §3.9 compteur affiché à partir de 3 coups
	},
	ZIndex = { Background = 1, Panel = 2, Content = 3, Text = 4, Overlay = 5, Focus = 6 },

	-- §1.1 un ScreenGui par couche. AN-04 : seul ScreenInsets fait foi ; IgnoreGuiInset est déduit
	-- (true sauf CoreUISafeInsets) et posé AVANT ScreenInsets.
	Guis = {
		UB_LoadingGui = { DisplayOrder = 100, Insets = "None", Enabled = true },
		UB_ModalGui = { DisplayOrder = 90, Insets = "None", Enabled = false },
		UB_ToastGui = { DisplayOrder = 80, Insets = "CoreUISafeInsets", Enabled = true },
		UB_EndGui = { DisplayOrder = 60, Insets = "None", Enabled = false },
		UB_OverlayGui = { DisplayOrder = 50, Insets = "CoreUISafeInsets", Enabled = true },
		UB_MenuGui = { DisplayOrder = 40, Insets = "None", Enabled = true },
		UB_HubGui = { DisplayOrder = 20, Insets = "CoreUISafeInsets", Enabled = false },
		UB_TouchGui = { DisplayOrder = 15, Insets = "DeviceSafeInsets", Enabled = false },
		UB_HudGui = { DisplayOrder = 10, Insets = "CoreUISafeInsets", Enabled = false },
	},

	Icons = { -- assets-ui.md ; repli : Placeholder puis ImagePlaceholder (manifeste)
		Placeholder = "UB_Icon_Placeholder_Default", -- id du manifeste (assets-ui.md : UB_Icon_Placeholder)
		ImagePlaceholder = "UB_Image_Placeholder_Default",
		Close = "UB_Icon_Action_Close",
		Attack = "UB_Icon_Action_Attack",
		Heavy = "UB_Icon_Action_Heavy",
		Guard = "UB_Icon_Action_Guard",
		Dash = "UB_Icon_Action_Dash",
		Jump = "UB_Icon_Action_Jump",
		Run = "UB_Icon_Action_Run",
		Target = "UB_Icon_Action_Target",
		Ultimate = "UB_Icon_Action_Ultimate",
		DashOffensive = "UB_Icon_Dash_Offensive",
		DashDefensive = "UB_Icon_Dash_Defensive",
		DashLateral = "UB_Icon_Dash_Lateral",
		MenuFighters = "UB_Icon_Menu_Fighters",
		MenuCosmetics = "UB_Icon_Menu_Cosmetics",
		MenuShop = "UB_Icon_Menu_Shop",
		MenuProfile = "UB_Icon_Menu_Profile",
		MenuSettings = "UB_Icon_Menu_Settings",
		MenuSupporter = "UB_Icon_Menu_Supporter",
		MenuTraining = "UB_Icon_Menu_Training",
		Lock = "UB_Icon_Status_Lock",
		Star = "UB_Icon_Status_Star",
		Check = "UB_Icon_Status_Check",
		Crown = "UB_Icon_Status_Crown",
		Info = "UB_Icon_Status_Info",
		Warning = "UB_Icon_Status_Warning",
		FeedKO = "UB_Icon_Feed_KO",
		Shards = "UB_Icon_Currency_Shards",
		DiscFree = "UB_Icon_Disc_Free",
		DiscWaiting = "UB_Icon_Disc_Waiting",
		DiscCountdown = "UB_Icon_Disc_Countdown",
		DiscArenaWait = "UB_Icon_Disc_ArenaWait",
		DiscLaunch = "UB_Icon_Disc_Launch",
		Logo = "UB_UI_Logo_Main",
		LoadingBackground = "UB_UI_Loading_Background",
		Spinner = "UB_UI_Spinner_Default", -- id du manifeste (assets-ui.md : UB_UI_Spinner)
		FocusRing = "UB_UI_Focus_Ring",
		GlowUltimate = "UB_UI_Glow_Ultimate",
		HalfMask = "UB_UI_Cooldown_HalfMask",
		TouchBase = "UB_UI_TouchButton_Base",
		SupporterPreview = "UB_UI_Supporter_Preview",
		BannerMvp = "UB_UI_Banner_Mvp",
		FighterSlotPrefix = "UB_Icon_", -- UB_Icon_<Fighter>_<Slot>
		PortraitPrefix = "UB_UI_Portrait_",
	},

	-- §1.8 toasts. PO-07 : largeur réductible sur mobile (WidthTouch).
	Toast = {
		Stack = { AP = { 0.5, 0 }, Pos = { 0.5, 0.17 }, Size = { 0.5, 0.18 } },
		WidthTouch = 0.5,
		Height = 0.055,
		MinHeight = 32,
		IconPx = 24,
		Duration = 3,
		Max = 3,
		MaxText = 22,
	},

	-- §3.1 E-01
	Loading = {
		Logo = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.30 }, Size = { 0.5, 0.30 }, Z = 4, Aspect = 2 },
		Step = { AP = { 0, 0.5 }, Pos = { 0.2, 0.56 }, Size = { 0.45, 0.05 }, Z = 4, MaxText = 28 },
		Percent = { AP = { 1, 0.5 }, Pos = { 0.8, 0.56 }, Size = { 0.12, 0.05 }, Z = 4, MaxText = 28 },
		Track = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.62 }, Size = { 0.6, 0.025 }, Z = 4, Min = { 0, 8 } },
		Tip = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.70 }, Size = { 0.6, 0.04 }, Z = 4, MaxText = 24 },
		Play = {
			AP = { 0.5, 0.5 },
			Pos = { 0.5, 0.84 },
			Size = { 0.22, 0.10 },
			Z = 4,
			Min = { 160, 56 },
			Max = { 360, 96 },
			MaxText = 40,
		},
		AutoStart = { AP = { 0.5, 0 }, Pos = { 0.5, 1.05 }, Size = { 1, 0.4 }, Z = 4, MaxText = 20 },
		Skip = { AP = { 1, 0.5 }, Pos = { 0.95, 0.84 }, Size = { 0.14, 0.08 }, Z = 4, Min = { 120, 44 } },
		Status = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.62 }, Size = { 0.6, 0.12 }, Z = 6, MaxText = 24 },
		StatusIcon = { AP = { 0, 0.5 }, Pos = { 0.02, 0.5 }, Size = { 0.5, 0.5 }, YY = true, Z = 6 },
		StatusText = { AP = { 1, 0.5 }, Pos = { 0.98, 0.5 }, Size = { 0.8, 0.9 }, Z = 6, MaxText = 24 },
		TipCount = 3,
		SkipAfter = 10, -- CA-NAV-001-3
		ProfileWarnAfter = 15, -- §3.1 erreur profil
		ProfileRetryMax = 3,
		AutoStartSeconds = 3,
		FadeOut = 0.4,
		ProgressTween = 0.15,
		StepCount = 2,
	},

	-- §3.2 E-02 (D-13)
	DashKey = {
		Panel = {
			AP = { 0.5, 0.5 },
			Pos = { 0.5, 0.5 },
			Size = { 0.5, 0.5 },
			Z = 2,
			Aspect = 1.6,
			Min = { 420, 260 },
		},
		Title = { AP = { 0.5, 0 }, Pos = { 0.5, 0.06 }, Size = { 0.9, 0.14 }, Z = 3, MaxText = 32 },
		Body = { AP = { 0.5, 0 }, Pos = { 0.5, 0.22 }, Size = { 0.9, 0.12 }, Z = 3, MaxText = 22 },
		OptionE = { AP = { 0.5, 0.5 }, Pos = { 0.28, 0.66 }, Size = { 0.38, 0.46 }, Z = 3, Min = { 140, 100 } },
		OptionQ = { AP = { 0.5, 0.5 }, Pos = { 0.72, 0.66 }, Size = { 0.38, 0.46 }, Z = 3, Min = { 140, 100 } },
		OptionKey = { AP = { 0.5, 0 }, Pos = { 0.5, 0.05 }, Size = { 0.9, 0.5 }, Z = 4, MaxText = 64 },
		OptionHint = { AP = { 0.5, 0 }, Pos = { 0.5, 0.6 }, Size = { 0.9, 0.35 }, Z = 4, MaxText = 20 },
		Default = "E",
	},

	-- §3.3 E-03. AN-01 : sur mobile, la rangée est dimensionnée en px depuis la hauteur de l'écran
	-- (bouton = clamp(0,13 × H, 44, 64), espace 8 px, largeur = n × bouton + (n − 1) × 8).
	Hub = {
		MenuBarPc = { AP = { 0, 0.5 }, Pos = { 0.01, 0.5 }, Size = { 0.16, 0.62 }, Z = 2 },
		MenuBarPcPadding = 0.015,
		MenuButtonPc = { Size = { 1, 0.15 }, Min = { 160, 44 }, Max = { 260, 64 }, Z = 3, MaxText = 24 },
		MenuBarTouch = { AP = { 0, 0 }, Pos = { 0.01, 0.02 }, Z = 2 },
		TouchButtonScale = 0.13,
		TouchButtonMin = 44,
		TouchButtonMax = 64,
		LockOverlay = { AP = { 0.5, 0.5 }, Pos = { 0.85, 0.5 }, Size = { 0.35, 0.35 }, YY = true, Z = 5 },
		NewBadge = { AP = { 0.5, 0.5 }, Pos = { 0.92, 0.12 }, Size = { 0.22, 0.22 }, YY = true, Z = 5 },
		Tooltip = { AP = { 0, 0 }, Pos = { 0, 1.1 }, Size = { 3, 0.6 }, Z = 6, MaxText = 18 },
		HeaderPc = { AP = { 1, 0 }, Pos = { 0.98, 0.02 }, Size = { 0.30, 0.08 }, Z = 2 },
		HeaderTouch = { AP = { 1, 0 }, Pos = { 0.98, 0.02 }, Size = { 0.34, 0.11 }, Z = 2 },
		Level = { AP = { 0, 0.5 }, Pos = { 0, 0.5 }, Size = { 0.22, 0.8 }, Z = 3, MaxText = 24 },
		XPBar = { AP = { 0, 0.5 }, Pos = { 0.24, 0.5 }, Size = { 0.42, 0.35 }, Z = 3 },
		Shards = { AP = { 1, 0.5 }, Pos = { 1, 0.5 }, Size = { 0.32, 0.8 }, Z = 3, MaxText = 24 },
		Fighter = { AP = { 1, 0.5 }, Pos = { 1, 0.5 }, Size = { 1, 0.8 }, Z = 3, MaxText = 24 },
		Buttons = { -- ordre §3.3
			{ Id = "Fighters", Key = "hub.menu.fighters", Icon = "MenuFighters", Menu = "Fighters" },
			{ Id = "Cosmetics", Key = "hub.menu.cosmetics", Icon = "MenuCosmetics", Disabled = true },
			{ Id = "Shop", Key = "hub.menu.shop", Icon = "MenuShop", Disabled = true },
			{ Id = "Profile", Key = "hub.menu.profile", Icon = "MenuProfile", Disabled = true },
			{ Id = "Settings", Key = "hub.menu.settings", Icon = "MenuSettings", Menu = "Settings" },
			{ Id = "Supporter", Key = "hub.menu.supporter", Icon = "MenuSupporter", Menu = "Supporter" },
		},
		VisibleContexts = { "Hub", "Training", "Pit", "Queue" },
	},

	-- Commun aux menus plein écran (E-04, E-05)
	Menu = {
		Root = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.94, 0.90 }, Z = 2 },
		Title = { AP = { 0, 0 }, Pos = { 0.03, 0.03 }, Size = { 0.5, 0.08 }, Z = 3, MaxText = 36 },
		Close = {
			AP = { 1, 0 },
			Pos = { 0.985, 0.025 },
			Size = { 0.09, 0.09 },
			YY = true,
			Z = 4,
			Min = { 44, 44 },
			Max = { 64, 64 },
		},
	},

	-- §3.4 E-04. AN-02 : espacement de la grille en px fixes (8). AN-03 : panneau de détail empilé en px,
	-- défilant si la hauteur ne suffit pas (aucun recouvrement, lignes de capacité ≥ 40 px).
	Fighters = {
		Grid = { AP = { 0, 0 }, Pos = { 0.03, 0.14 }, Size = { 0.52, 0.82 }, Z = 3 },
		Columns = 3,
		CellAspect = 0.72,
		CellMin = { 120, 166 },
		Card = {
			Portrait = { AP = { 0.5, 0 }, Pos = { 0.5, 0.04 }, Size = { 0.92, 0.62 }, Z = 4 },
			Name = { AP = { 0.5, 0 }, Pos = { 0.5, 0.68 }, Size = { 0.92, 0.12 }, Z = 4, MaxText = 22 },
			Stars = { AP = { 0.5, 0 }, Pos = { 0.5, 0.81 }, Size = { 0.6, 0.08 }, Z = 4 },
			Equipped = { AP = { 0.5, 1 }, Pos = { 0.5, 0.98 }, Size = { 0.8, 0.09 }, Z = 5, MaxText = 18 },
			Lock = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.35 }, Size = { 0.3, 0.3 }, YY = true, Z = 5 },
		},
		Detail = { AP = { 1, 0 }, Pos = { 0.97, 0.14 }, Size = { 0.40, 0.82 }, Z = 3 },
		DetailLayout = {
			PortraitScale = 0.28, -- de la hauteur du détail
			PortraitMaxWidth = 0.3, -- de la largeur du détail
			NameScale = 0.07,
			NicknameScale = 0.05,
			MetaScale = 0.10,
			DescScale = 0.12,
			RowScale = 0.0684, -- 0,19 × 0,36 (spec)
			RowMin = 40,
			Rows = 5, -- Ability1 à 4 + Ultimate
			EquipScale = 0.12,
			EquipMinHeight = 48,
			EquipMinWidth = 160,
			EquipWidth = 0.5,
			TextMinHeight = 20,
			DescMinHeight = 28,
		},
		MaxText = 22,
		SwapTick = 1,
		Slots = { "Ability1", "Ability2", "Ability3", "Ability4", "Ultimate" },
	},

	-- §3.5 E-05. AN-02 : espacement des onglets en px fixes (8).
	Settings = {
		Tabs = { AP = { 0, 0 }, Pos = { 0.03, 0.14 }, Size = { 0.20, 0.82 }, Z = 3 },
		TabButton = { Size = { 1, 0.13 }, Min = { 120, 44 }, Z = 3, MaxText = 22 },
		Rows = { AP = { 1, 0 }, Pos = { 0.97, 0.14 }, Size = { 0.72, 0.82 }, Z = 3 },
		RowScale = 0.13,
		RowMin = 52,
		LabelWidth = 0.42,
		ControlX = 0.44,
		ControlWidth = 0.56,
		ButtonPx = 44,
		HandlePx = 28,
		TogglePx = { 88, 44 },
		ValueWidthPx = 64,
		Step = 5, -- % par appui sur − / +
		MaxText = 22,
		Defaults = { -- FON-NAV-006 (CdCF)
			volumeMaster = 80,
			volumeSfx = 100,
			volumeMusic = 50,
			volumeMvp = 80,
			volumeEmotes = 60,
			vfxQuality = "Auto",
			cameraShake = "On",
			flashReduction = false,
			showDamage = true,
			showPerf = false,
			dashKey = "E",
			touchOpacity = 80,
		},
		TouchOpacityMin = 30,
		SoundGroups = { -- noms des SoundGroup (SoundService) pilotés localement
			volumeSfx = "UB_Sfx",
			volumeMusic = "UB_Music",
			volumeMvp = "UB_MvpMusic",
			volumeEmotes = "UB_Emotes",
		},
	},

	-- §3.6 E-06 (A-04 : cosmétique seulement)
	Supporter = {
		PassId = 0, -- [EQ] id du Pass ; 0 = non configuré => bouton du bandeau masqué (§3.6 « Vide »)
		Panel = {
			AP = { 0.5, 0.5 },
			Pos = { 0.5, 0.5 },
			Size = { 0.48, 0.80 },
			Z = 2,
			Aspect = 0.95,
			Min = { 340, 360 },
		},
		Title = { AP = { 0, 0 }, Pos = { 0.05, 0.03 }, Size = { 0.7, 0.09 }, Z = 3, MaxText = 32 },
		Close = {
			AP = { 1, 0 },
			Pos = { 0.97, 0.025 },
			Size = { 0.1, 0.1 },
			YY = true,
			Z = 4,
			Min = { 44, 44 },
			Max = { 64, 64 },
		},
		Preview = { AP = { 0.5, 0 }, Pos = { 0.5, 0.14 }, Size = { 0.9, 0.32 }, Z = 3 },
		Body = { AP = { 0.5, 0 }, Pos = { 0.5, 0.48 }, Size = { 0.9, 0.08 }, Z = 3, MaxText = 22 },
		Benefits = { AP = { 0.5, 0 }, Pos = { 0.5, 0.57 }, Size = { 0.9, 0.16 }, Z = 3, MaxText = 20 },
		Fairness = { AP = { 0.5, 0 }, Pos = { 0.5, 0.74 }, Size = { 0.9, 0.06 }, Z = 3, MaxText = 18 },
		Buy = {
			AP = { 0.5, 1 },
			Pos = { 0.5, 0.95 },
			Size = { 0.6, 0.12 },
			Z = 3,
			Min = { 200, 52 },
			MaxText = 28,
		},
		Retry = { AP = { 0.5, 0 }, Pos = { 0.5, 1.05 }, Size = { 0.6, 0.6 }, Z = 3, Min = { 120, 44 } },
		ConfirmWait = 10, -- §3.6 point 3
		PricePrefix = "R$ ",
	},

	-- §3.7 E-07
	Discs = {
		Tag = "UB_Disc", -- tag CollectionService des modèles de disque (à poser par T-011)
		Billboard = { Size = { 7, 3 }, MaxDistance = 60, Height = 7 },
		ModeLabel = { AP = { 0, 0 }, Pos = { 0, 0 }, Size = { 0.5, 0.4 } },
		CountLabel = { AP = { 1, 0 }, Pos = { 1, 0 }, Size = { 0.4, 0.4 } },
		StateIcon = { AP = { 0, 0 }, Pos = { 0, 0.45 }, Size = { 0.28, 0.5 }, YY = true },
		StateLabel = { AP = { 0, 0 }, Pos = { 0.3, 0.45 }, Size = { 0.7, 0.5 } },
		States = {
			Free = { Key = "disc.state.free", Icon = "DiscFree" },
			Waiting = { Key = "disc.state.waiting", Icon = "DiscWaiting" },
			Countdown = { Key = "disc.state.countdown", Icon = "DiscCountdown" },
			ArenaWait = { Key = "disc.state.arena_wait", Icon = "DiscArenaWait" },
			Launch = { Key = "disc.state.launch", Icon = "DiscLaunch" },
			Soon = { Key = "disc.state.soon", Icon = "Lock" },
		},
		Modes = {
			Duel = "disc.mode_1v1",
			Duo = "disc.mode_2v2",
			FreeForAll = "disc.mode_ffa",
			Ranked = "disc.mode_ranked",
		},
		Banner = { AP = { 0.5, 0 }, Pos = { 0.5, 0.02 }, Size = { 0.40, 0.08 }, Z = 2, Min = { 0, 40 }, MaxText = 24 },
		-- Texte dans la bannière (non chiffré par §3.7 : cadre plein, marges internes).
		BannerText = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.96, 0.9 }, Z = 3, MaxText = 24 },
		Hint = { AP = { 0.5, 0 }, Pos = { 0.5, 1.05 }, Size = { 1, 0.6 }, Z = 3, MaxText = 18 },
		Countdown = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.40 }, Size = { 0.20, 0.20 }, YY = true, Z = 4, MaxText = 120 },
		PulseScale = 1.2,
		PulseTween = 0.25,
		PanelMaxText = 40, -- textes du BillboardGui (studs) : TextScaled borné
		PanelName = "UB_DiscPanel_", -- préfixe des BillboardGui créés par le client dans PlayerGui (+ nom du disque)
		CountdownState = "Countdown", -- état dont le texte se rafraîchit chaque seconde (disc.state.countdown)
		ArenaWaitState = "ArenaWait", -- état qui fait passer la bannière à queue.arena_wait
	},

	-- §3.8 E-08
	Arena = {
		Loading = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.4, 0.1 }, Z = 3, MaxText = 28 },
		Prep = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.40 }, Size = { 0.22, 0.22 }, YY = true, Z = 4, MaxText = 120 },
		RoundBanner = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.30 }, Size = { 0.7, 0.12 }, Z = 4, MaxText = 48 },
		ForfeitBanner = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.30 }, Size = { 0.7, 0.10 }, Z = 4, MaxText = 36 },
		-- Contenu d'ArenaLoading (non chiffré par §3.8) : spinner à gauche, texte à droite.
		LoadingSpinner = { AP = { 0, 0.5 }, Pos = { 0.03, 0.5 }, Size = { 0.7, 0.7 }, YY = true, Z = 4 },
		LoadingText = { AP = { 0, 0.5 }, Pos = { 0.22, 0.5 }, Size = { 0.74, 0.8 }, Z = 4, MaxText = 28 },
		FightShow = 0.6,
		BannerDuration = 2, -- = Config.Pvp.Modes.Duel.RoundEndAnnounce (contrôlé par tests/UIOverlay)
		-- [proposé] « TEMPS ! » affiché avant le gagnant (§3.8 « match.time_up puis gagnant ») ; le gagnant occupe le
		-- reste de BannerDuration.
		TimeUpShow = 0.8,
		-- [proposé] RG-PVP-08 : sans préparation reçue à LoadKickAfter + LoadingGrace après Launch (match non créé ou
		-- joueur retiré sans message), le spinner est retiré et common.error_generic est affiché.
		LoadingGrace = 2,
		PrepFlag = "Prep", -- drapeau UIState posé pendant la préparation (bloc tactile à 0,5 et sans effet, §3.8)
	},

	-- §3.9 E-09 (PC) et §3.10 E-10 (mobile)
	Hud = {
		VitalsWide = { AP = { 0.5, 1 }, Pos = { 0.5, 0.97 }, Size = { 0.30, 0.12 }, Z = 2, Max = { 600, 140 } },
		VitalsNarrow = { AP = { 0, 1 }, Pos = { 0.02, 0.97 }, Size = { 0.40, 0.12 }, Z = 2, Max = { 600, 140 } },
		VitalsTouch = { AP = { 0, 0 }, Pos = { 0.02, 0.02 }, Size = { 0.34, 0.20 }, Z = 2 },
		VitalsTouchWithHubY = 0.17, -- cohabitation hub (Training, Fosse)
		Awakening = { AP = { 0.5, 0 }, Pos = { 0.5, 0 }, Size = { 0.9, 0.20 }, Z = 3 },
		AwakeningTouch = { AP = { 0.5, 0 }, Pos = { 0.5, 0.5 }, Size = { 0.9, 0.20 }, Z = 3 },
		-- Z 5 : au-dessus du remplissage de la jauge (Kit.bar pose le remplissage à Z + 1 = 4).
		AwakeningKey = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.6, 1.6 }, Z = 5, MaxText = 20 },
		Health = { AP = { 0.5, 0 }, Pos = { 0.5, 0.28 }, Size = { 1, 0.42 }, Z = 3 },
		HealthTouch = { AP = { 0.5, 0 }, Pos = { 0.5, 0 }, Size = { 1, 0.42 }, Z = 3 },
		HealthText = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.5, 0.8 }, Z = 6, MaxText = 24 },
		Guard = { AP = { 0.5, 0 }, Pos = { 0.5, 0.78 }, Size = { 0.7, 0.16 }, Z = 3 },
		Glow = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 1.1, 2.4 }, Z = 2 }, -- lueur d'Éveil plein
		GlowPulse = 0.6, -- s : demi-période de la lueur pulsée
		TrailDelay = 0.5,
		GaugeTween = 0.2,
		BlinkTween = 0.3,
		AbilityBar = {
			AP = { 1, 1 },
			Pos = { 0.98, 0.97 },
			Size = { 0.62, 0.09 },
			YY = true,
			Z = 2,
			Min = { 328, 48 },
			Max = { 400, 60 },
		},
		SlotPaddingPx = 8,
		Slots = { "Heavy", "Ability1", "Ability2", "Ability3", "Ability4", "Dash" },
		DashSlot = "Dash", -- emplacement du dash (3 types, points, touche E ou Q)
		SlotIcon = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.82, 0.82 }, Z = 4 },
		SlotTimer = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.7, 0.5 }, Z = 6, MaxText = 28 },
		SlotKey = { AP = { 1, 1 }, Pos = { 1, 1 }, Size = { 0.38, 0.38 }, Z = 6, MaxText = 16 },
		Pips = { AP = { 0.5, 0 }, Pos = { 0.5, -0.22 }, Size = { 1, 0.2 }, Z = 6 },
		RoundInfo = {
			AP = { 0.5, 0 },
			Pos = { 0.5, 0.02 },
			Size = { 0.20, 0.06 },
			Z = 2,
			Min = { 0, 32 },
			MaxText = 28,
		},
		RoundInfoTouch = { AP = { 0.5, 0 }, Pos = { 0.5, 0.02 }, Size = { 0.24, 0.08 }, Z = 2, MaxText = 24 },
		RoundScore = { AP = { 0.5, 0 }, Pos = { 0.5, 0 }, Size = { 1, 0.6 }, Z = 3, MaxText = 28 }, -- « 1 – 0 · 01:12 »
		RoundLabel = { AP = { 0.5, 0 }, Pos = { 0.5, 0.6 }, Size = { 1, 0.4 }, Z = 3, MaxText = 18 }, -- match.round
		TimerTick = 1, -- s : rafraîchissement du chrono (task.delay en chaîne, pas de boucle par image)
		RoundMode = "Duel", -- Config.Pvp.Modes.<RoundMode>.RoundDuration : chrono affiché pendant la préparation
		KillFeed = { AP = { 1, 0 }, Pos = { 0.98, 0.02 }, Size = { 0.22, 0.16 }, Z = 2, MaxText = 18 },
		KillFeedWithHubY = 0.12,
		KillFeedTouch = { AP = { 1, 0 }, Pos = { 0.98, 0.16 }, Size = { 0.26, 0.12 }, Z = 2, MaxText = 16 },
		KillFeedLines = 4,
		KillFeedLinesTouch = 3,
		KillFeedDuration = 5,
		Combo = { AP = { 1, 0.5 }, Pos = { 0.96, 0.45 }, Size = { 0.12, 0.08 }, Z = 3, MaxText = 40 },
		ComboTouch = { AP = { 0.5, 0 }, Pos = { 0.5, 0.11 }, Size = { 0.16, 0.07 }, Z = 3, MaxText = 32 },
		ComboResetAfter = 1.5, -- [EQ] PO-06
		SettingsButton = {
			AP = { 0, 0 },
			Pos = { 0.01, 0.02 },
			Size = { 0.07, 0.07 },
			YY = true,
			Z = 3,
			Min = { 44, 44 },
		},
		SettingsButtonTouch = {
			AP = { 1, 0 },
			Pos = { 0.98, 0.02 },
			Size = { 0.12, 0.12 },
			YY = true,
			Z = 3,
			Min = { 44, 44 },
		},
		Perf = { AP = { 0, 0 }, Pos = { 0.07, 0.025 }, Size = { 0.12, 0.04 }, Z = 3, MaxText = 16 },
		-- Mobile : §3.10 ne place pas PerfLabel ; proposé sous le compteur de combo (centre haut, hors bloc tactile
		-- et hors Vitals). À confirmer par AG-08.
		PerfTouch = { AP = { 0.5, 0 }, Pos = { 0.5, 0.19 }, Size = { 0.16, 0.05 }, Z = 3, MaxText = 14 },
		PerfInterval = 1,
		MsPerSecond = 1000,
		StatusFlash = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.62 }, Size = { 0.3, 0.06 }, Z = 4, MaxText = 36 },
		StatusFlashDuration = 0.8,
		NarrowRatio = 0.65, -- §3.9 règle « écran étroit » : bord gauche < 0,65 × largeur + 16 px
		NarrowMarginPx = 16,
		SettingsMenu = "Settings", -- menu ouvert par SettingsButton (nom enregistré par SettingsMenuController)
		CinematicReason = "Cinematic", -- motif UIState posé quand UB_State = "Cinematic" (RG-NAV-12)
		VisibleContexts = { "Match", "Pit", "Training" },
		HubContexts = { "Training", "Pit" },
		-- AN-05 : sur mobile, le fil des KO est masqué si le haut du bloc tactile passe au-dessus de son bas.
		EnemyBar = { StudsOffsetY = 3, Size = { 4, 0.5 }, MaxDistance = 60 },
		DamageNumber = { Size = { 2, 1 }, Rise = 1.5, Fade = 0.6, MaxText = 32 },
		Decimals = 1,
	},

	-- §3.10 E-10 : bloc tactile (12 boutons). Unités : côté S = hauteur du bloc.
	Touch = {
		Cluster = { AP = { 1, 1 }, Pos = { 0.985, 0.97 }, HeightScale = 0.66, Aspect = 1.3 },
		ClusterMin = { 312, 240 },
		ClusterMax = { 442, 340 },
		IconScale = 0.6,
		Buttons = { -- centre (x, y) et diamètre d en S ; Action = nom dans Input/Actions
			{ Id = "Attack", Key = "touch.attack", X = 1.08, Y = 0.78, D = 0.34, Icon = "Attack", Action = "M1" },
			{
				Id = "Ability1",
				Key = "hud.slot.ability1",
				X = 0.72,
				Y = 0.78,
				D = 0.24,
				Action = "Ability1",
				Cd = true,
			},
			{
				Id = "Ability2",
				Key = "hud.slot.ability2",
				X = 0.80,
				Y = 0.50,
				D = 0.24,
				Action = "Ability2",
				Cd = true,
			},
			{
				Id = "Ability3",
				Key = "hud.slot.ability3",
				X = 1.08,
				Y = 0.42,
				D = 0.24,
				Action = "Ability3",
				Cd = true,
			},
			{
				Id = "Ability4",
				Key = "hud.slot.ability4",
				X = 0.86,
				Y = 0.20,
				D = 0.24,
				Action = "Ability4",
				Cd = true,
			},
			{ Id = "Ultimate", Key = "touch.ultimate", X = 1.14, Y = 0.14, D = 0.24, Action = "Ultimate" },
			{
				Id = "Heavy",
				Key = "touch.heavy",
				X = 0.44,
				Y = 0.78,
				D = 0.24,
				Icon = "Heavy",
				Action = "Heavy",
				Cd = true,
			},
			{ Id = "Guard", Key = "touch.guard", X = 0.52, Y = 0.50, D = 0.24, Icon = "Guard", Action = "Block" },
			{ Id = "Jump", Key = "touch.jump", X = 0.58, Y = 0.20, D = 0.24, Icon = "Jump", Action = "Jump" },
			{
				Id = "Dash",
				Key = "touch.dash",
				X = 0.30,
				Y = 0.22,
				D = 0.24,
				Icon = "Dash",
				Action = "Dash",
				Cd = true,
			},
			{ Id = "Target", Key = "touch.target", X = 0.24, Y = 0.50, D = 0.24, Icon = "Target", Action = "LockOn" },
			{ Id = "Run", Key = "touch.run", X = 0.16, Y = 0.78, D = 0.24, Icon = "Run", Action = "Sprint" },
		},
		HoldActions = { Block = true }, -- RG-NAV-11 : Garde en maintien
		ToggleActions = { Sprint = true }, -- RG-NAV-11 : Course en bascule
		LongPressActions = { LockOn = "LockOnNext" }, -- appui long 0,4 s = cible suivante
		AttackHoldRepeats = true, -- [EQ] PO-09
		AttackRepeatInterval = 0.35, -- [EQ] cadence M1 (0,10 + 0,10 + 0,15)
		MinButtonPx = 56, -- CA-NAV-010-2
		MinAttackPx = 80,
		UltimateAppear = 0.2,
		UltimateId = "Ultimate", -- bouton visible seulement à Éveil plein (§3.10)
		JumpId = "Jump", -- bouton soumis au plan PO-08
		JumpButtonWait = 5, -- PO-08 : attente du bouton de saut Roblox avant repli
		TouchGuiName = "TouchGui",
		JumpPath = { "TouchControlFrame", "JumpButton" },
		JumpButtonName = "JumpButton", -- PO-08 : recherche par nom dans TouchGui si le chemin exact a changé
		JumpFallbackKeepOurs = true, -- PO-08 repli : bouton Roblox introuvable => notre Saut reste affiché
		ActiveStrokePx = 3, -- Course active : contour accent (§3.10)
		Glow = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 1.4, 1.4 }, Z = 2 }, -- lueur de l'Ultime prêt
		Tooltip = { AP = { 0.5, 1 }, Pos = { 0.5, -0.05 }, Size = { 2.2, 0.45 }, Z = 6, MaxText = 18 },
	},

	-- §3.11 E-11
	Training = {
		Panel = { AP = { 1, 0.5 }, Pos = { 0.98, 0.42 }, Size = { 0.20, 0.36 }, Z = 3, Min = { 220, 240 } },
		PanelTouch = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 0.5, 0.7 }, Z = 5 },
		Toggle = {
			AP = { 1, 0 },
			Pos = { 0.98, 0.16 },
			Size = { 0.12, 0.12 },
			YY = true,
			Z = 3,
			Min = { 44, 44 },
		},
		RowScale = 0.16,
		RowMin = 44,
		CounterScale = 0.12,
		NoteScale = 0.10,
		MaxText = 20,
		-- I-4 : état lu dans l'attribut Player UB_Training_<Name> ; requête SetTrainingOption absente du contrat.
		Options = {
			{ Key = "training.instant_cd", Name = "InstantCooldowns" },
			{ Key = "training.full_awakening", Name = "FullAwakening" },
			{ Key = "training.show_hitboxes", Name = "ShowHitboxes" },
		},
		DummyBillboard = { Size = { 4, 1.2 }, MaxDistance = 60, StudsOffsetY = 4 },
		DummyResetAfter = 5, -- [EQ] FON-HUB-002
	},

	-- §3.12 E-12
	Mvp = {
		LetterboxTop = { AP = { 0, 0 }, Pos = { 0, 0 }, Size = { 1, 0.10 }, Z = 1 },
		LetterboxBottom = { AP = { 0, 1 }, Pos = { 0, 1 }, Size = { 1, 0.12 }, Z = 1 },
		Banner = { AP = { 0.5, 1 }, Pos = { 0.5, 0.86 }, Size = { 0.6, 0.10 }, Z = 2, MaxText = 36 },
		Skip = { AP = { 1, 1 }, Pos = { 0.97, 0.97 }, Size = { 0.14, 0.08 }, Z = 3, Min = { 120, 44 }, MaxText = 24 },
		-- Contenu de MvpBanner (non chiffré par §3.12) : fond UB_UI_Banner_Mvp, couronne à gauche, texte.
		BannerImage = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.5 }, Size = { 1, 1 }, Z = 2 },
		BannerCrown = { AP = { 0, 0.5 }, Pos = { 0.02, 0.5 }, Size = { 0.8, 0.8 }, YY = true, Z = 3 },
		BannerText = { AP = { 0.5, 0.5 }, Pos = { 0.55, 0.5 }, Size = { 0.82, 0.8 }, Z = 3, MaxText = 36 },
		LetterboxTween = 0.3,
		Reason = "Mvp", -- motif UIState (RG-NAV-12 : HUD et bloc tactile masqués)
	},

	-- §3.13 E-13
	End = {
		Result = { AP = { 0.5, 0 }, Pos = { 0.5, 0.04 }, Size = { 0.7, 0.14 }, Z = 3, MaxText = 72 },
		ResultScaleFrom = 1.3,
		ResultTween = 0.3,
		Table = { AP = { 0.5, 0 }, Pos = { 0.5, 0.21 }, Size = { 0.90, 0.44 }, Z = 2 },
		HeaderRow = 0.16,
		Row = 0.20,
		RowMin = 32,
		MvpDetailRow = 0.14,
		Columns = {
			{ Key = "end.col.player", Field = "name", Width = 0.22 },
			{ Key = "end.col.fighter", Field = "fighterId", Width = 0.22 },
			{ Key = "end.col.ko", Field = "ko", Width = 0.08 },
			{ Key = "end.col.assists", Field = "assists", Width = 0.10, Narrow = true },
			{ Key = "end.col.damage_dealt", Field = "damage", Width = 0.12 },
			{ Key = "end.col.damage_blocked", Field = "blocked", Width = 0.12, Narrow = true },
			{ Key = "end.col.mvp_score", Field = "score", Width = 0.14 },
		},
		NarrowTablePx = 640, -- §3.13 : colonnes Assist. et Bloqués sous le nom en dessous
		Rewards = { AP = { 0.5, 0 }, Pos = { 0.5, 0.68 }, Size = { 0.90, 0.14 }, Z = 2, MaxText = 24 },
		RewardNote = { AP = { 0, 1 }, Pos = { 0, 1 }, Size = { 1, 0.3 }, Z = 3, MaxText = 18 },
		Return = {
			AP = { 1, 1 },
			Pos = { 0.95, 0.96 },
			Size = { 0.24, 0.10 },
			Z = 3,
			Min = { 180, 52 },
			MaxText = 28,
		},
		AutoReturn = { AP = { 1, 1 }, Pos = { 0.95, 0.85 }, Size = { 0.24, 0.04 }, Z = 3, MaxText = 18 },
		BannerFirst = 1.5, -- bandeau seul, puis tableau
		ResultsTimeout = 5,
		CellMaxText = 22,
		-- Contenus non chiffrés par §3.13 (cellule du nom, gains, chargement), en échelle du parent.
		NameCrown = { AP = { 0, 0.5 }, Pos = { 0.01, 0.5 }, Size = { 0.7, 0.7 }, YY = true, Z = 4 },
		NameText = { AP = { 0, 0.5 }, Pos = { 0.16, 0.5 }, Size = { 0.82, 0.9 }, Z = 4 },
		NameTop = { AP = { 0, 0 }, Pos = { 0.16, 0 }, Size = { 0.82, 0.55 }, Z = 4 }, -- variante étroite : 2 niveaux
		NameSub = { AP = { 0, 1 }, Pos = { 0.16, 1 }, Size = { 0.82, 0.45 }, Z = 4 },
		RewardsTitle = { AP = { 0, 0 }, Pos = { 0.02, 0.05 }, Size = { 0.2, 0.55 }, Z = 3, MaxText = 24 },
		RewardsXp = { AP = { 0, 0 }, Pos = { 0.24, 0.05 }, Size = { 0.3, 0.55 }, Z = 3, MaxText = 24 },
		RewardsShards = { AP = { 0, 0 }, Pos = { 0.56, 0.05 }, Size = { 0.3, 0.55 }, Z = 3, MaxText = 24 },
		MvpDetailText = { AP = { 0, 0.5 }, Pos = { 0.02, 0.5 }, Size = { 0.96, 0.9 }, Z = 4, MaxText = 20 },
		LoadingSpinner = { AP = { 0.5, 0.5 }, Pos = { 0.5, 0.45 }, Size = { 0.08, 0.08 }, YY = true, Z = 4 },
		LoadingText = { AP = { 0.5, 0 }, Pos = { 0.5, 0.52 }, Size = { 0.6, 0.06 }, Z = 4, MaxText = 24 },
		SkeletonRows = 2, -- §3.13 « Chargement » : lignes squelettes (1v1)
		-- [proposé] Fin anticipée (S-02 de T-011 : fin forcée, Results et ReturnToHub dans le même pas) : un retour au
		-- hub reçu moins de EarlyReturnBelow s après l'affichage laisse l'écran ouvert jusqu'au retour automatique
		-- (ou au bouton). Doit rester < Config.Pvp.Flow.EndScreenDuration (contrôlé par tests/UIEnd).
		EarlyReturnBelow = 2,
		Reason = "End", -- motif UIState (RG-NAV-12)
		RewardReasons = { -- Match/Rewards (T-011) : motif -> clé (« none » et « abandon » : pas de note)
			antifarm = "end.no_rewards_short",
			halved = "end.rewards_halved",
			forfeit = "end.rewards_forfeit",
		},
		ResultKeys = {
			victory = "end.victory",
			defeat = "end.defeat",
			draw = "end.draw",
			forfeit_win = "end.forfeit_win",
			forfeit_loss = "end.forfeit_loss",
		},
	},

	-- §1.9 noms des attributs répliqués (contrat AG-03 ; même valeur que Config.Combat.Tech / Config.Fighters.Tech).
	Attributes = {
		ProfileReady = "UB_ProfileReady",
		FighterId = "UB_FighterId",
		Context = "UB_Context",
		IsSupporter = "UB_IsSupporter",
		Level = "UB_Level",
		XP = "UB_XP",
		XPNext = "UB_XPNext",
		Shards = "UB_Shards",
		SwapReadyAt = "UB_FighterSwapReadyAt",
		MatchId = "UB_MatchId",
		Team = "UB_Team",
		State = "UB_State",
		Guard = "UB_Guard",
		Awakening = "UB_Awakening",
		CdPrefix = "UB_CdEnd_",
		DashLock = "UB_DashLockEnd",
		AirDashUsed = "UB_AirDashUsed",
		DiscMode = "UB_Mode",
		DiscState = "UB_State",
		DiscCount = "UB_Count",
		DiscMax = "UB_Max",
		DiscCountdownEnd = "UB_CountdownEnd",
		DiscQueuePos = "UB_QueuePos",
		DiscId = "UB_DiscId", -- Player : disque où le joueur est inscrit (même valeur que Config.Pvp.Tech, I-1 de T-011)
		TrainingPrefix = "UB_Training_", -- I-4 : état des options Training (attribut serveur, à fixer par AG-03)
	},
	Contexts = { Hub = "Hub", Training = "Training", Pit = "Pit", Queue = "Queue", Match = "Match" },
	States = { Cinematic = "Cinematic", Blocking = "Blocking", Dead = "Dead" },
	FighterActiveStatus = "active", -- Config.Fighters.Roster[*].Status (RG-CHR-02)
	DashKinds = { "Offensive", "Defensive", "Lateral" }, -- clés UB_CdEnd_Dash<Kind> (Config.Dash.Tech)
	DashCooldownPrefix = "Dash",
	DashKeys = { "E", "Q" }, -- D-13
	-- Événements serveur consommés (champ `type`)
	MatchEvents = {
		Prep = "Prep",
		RoundStart = "RoundStart",
		RoundEnd = "RoundEnd",
		Score = "Score",
		KO = "KO",
		MvpStart = "MvpStart",
		Results = "Results",
		ReturnToHub = "ReturnToHub",
		CountdownStarted = "CountdownStarted",
		CountdownCancelled = "CountdownCancelled",
		Launch = "Launch",
		ArenaWait = "ArenaWait",
		Forfeit = "Forfeit",
	},
	-- CombatEvent `type = "Impact"` (T-009, CombatService.onFx) : `kind` parmi ces valeurs.
	CombatEvents = { Impact = "Impact" },
	ImpactKinds = {
		Hits = { "Hit", "HitHeavy", "WallImpact", "KO" }, -- comptent pour le combo
		Blocked = "Blocked",
		GuardBreak = "GuardBreak",
		Parry = "Parry",
	},
	RoundEndTimeUp = { "Timeout", "TimeoutDraw" }, -- motifs RoundEnd « temps écoulé » (Match/Round, T-011)

	-- Résolution des combattants : PascalCase de Config.Fighters -> snake_case de strings.md
	Profiles = { "KeyboardAndMouse", "Touch", "Gamepad" },
}

return UI
