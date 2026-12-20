--!strict
-- Config/Mvp : score et cérémonie MVP [EQ] (FON-MVP-001, FON-MVP-002). Source : alpha-config.md §6 (T-006).
-- Alpha : MVP simple = animation par défaut (A-06) ; 1v1 : MVP = vainqueur (RG-MVP-01) ; nul = pas de MVP (P-03).
-- Écart de nom : SkipAvailableAfter (alpha-config) = Ceremony.SkipAfter ici.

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
		SkipAfter = 2.0, -- [EQ] FON-MVP-002 A1
		SyncTolerance = 0.2, -- [EQ] RG-MVP-07
		StartDelay = 0.3, -- [EQ-proposé] marge entre l'envoi serveur et l'instant de départ commun
		OthersArcRadius = 8, -- [EQ-proposé] studs entre le podium et les autres participants
		BannerDuration = 2.0, -- [EQ-proposé]
		DefaultAnimation = "UB_Anim_MvpVictoryPose_Default", -- A-06 : animation par défaut seule
		DefaultAnimationDuration = 5.0, -- [EQ] FON-MVP-004 (« Pose de victoire », 5 s)
		OutroDuration = 0.5, -- [EQ-proposé] 1,0 + 5,0 + 0,5 = 6,5 s ≤ 8 s
		MusicEnabled = false, -- [EQ-proposé] P-05
		OnDraw = "SkipToEndScreen", -- [EQ-proposé] P-03
		OnMvpDisconnect = "SkipToEndScreen", -- [EQ] FON-MVP-002 A2
		CameraDistance = 12, -- [EQ-proposé] client : caméra face au MVP
		CameraHeight = 3, -- [EQ-proposé]
	},
}
