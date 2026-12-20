--!strict
-- Config/Dash : valeurs [EQ] du dash (CdCF 10.5.1, FON-DSH-001 à 004), reportées de
-- docs/05-Design/alpha-config.md §2 (T-006) par T-009. Les alias en fin de fichier pointent vers les mêmes valeurs.

local Dash = {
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

	-- Technique T-009 (pas d'équilibrage).
	Tech = {
		CooldownKeyPrefix = "Dash", -- clés de cooldown : DashOffensive, DashDefensive, DashLateral (UB_CdEnd_*)
		LockAttribute = "UB_DashLockEnd",
		AirDashAttribute = "UB_AirDashUsed",
		EndCheckGrace = 0.15, -- délai après la fin du dash avant le contrôle de position (réplication)
		ServerAerialProbe = 3.5, -- longueur du rayon vers le sol pour classer un dash comme aérien (studs)
	},
}

-- Alias (T-005 : tests/Config.spec.luau) : mêmes tables et mêmes valeurs.
local Root = Dash :: any
Root.Types = { Offensive = Dash.Offensive, Defensive = Dash.Defensive, Lateral = Dash.Lateral }
Root.OffensiveMaxAngle = Dash.OffensiveMaxAngleDeg
Root.DefensiveMinAngle = Dash.DefensiveMinAngleDeg

return Dash
