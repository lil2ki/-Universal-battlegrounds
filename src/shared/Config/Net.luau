--!strict
-- Config/Net : limites de débit par joueur et bornes des payloads (ENF-SEC-001, ENF-SEC-002, FON-ADM-002).
-- Seau à jetons : Capacity = rafale autorisée, RefillPerSecond = débit soutenu, PenaltySeconds = blocage
-- après épuisement (0 = simple refus). Chaque Remote client -> serveur DOIT avoir une entrée dans RateLimits
-- (vérifié au démarrage par Net/Guard et par tests/Remotes.spec.luau).

return {
	-- Plafond global toutes intentions confondues : > 20/s => intentions ignorées 1 s (FON-ADM-002)
	Global = { Capacity = 20, RefillPerSecond = 20, PenaltySeconds = 1 },

	RateLimits = {
		CombatM1 = { Capacity = 5, RefillPerSecond = 4, PenaltySeconds = 0 }, -- cadence 0,35 s ≈ 2,9/s
		CombatHeavy = { Capacity = 2, RefillPerSecond = 1, PenaltySeconds = 0 },
		CombatBlock = { Capacity = 8, RefillPerSecond = 6, PenaltySeconds = 0 }, -- appui + relâchement
		CombatHitClaim = { Capacity = 6, RefillPerSecond = 12, PenaltySeconds = 0 }, -- ≤ 3 cibles par coup
		AbilityCast = { Capacity = 4, RefillPerSecond = 3, PenaltySeconds = 0 },
		UltimateCast = { Capacity = 2, RefillPerSecond = 1, PenaltySeconds = 0 },
		Dash = { Capacity = 3, RefillPerSecond = 3, PenaltySeconds = 0 },
		FighterSelect = { Capacity = 2, RefillPerSecond = 1, PenaltySeconds = 0 },
		MatchClientReady = { Capacity = 3, RefillPerSecond = 2, PenaltySeconds = 0 },
		MvpSkip = { Capacity = 2, RefillPerSecond = 1, PenaltySeconds = 0 },
		SettingsUpdate = { Capacity = 10, RefillPerSecond = 5, PenaltySeconds = 0 },
		ProfileRequest = { Capacity = 2, RefillPerSecond = 0.1, PenaltySeconds = 0 }, -- T-008 AN-01 : 1 par 10 s
		AdminCommand = { Capacity = 5, RefillPerSecond = 2, PenaltySeconds = 0 },
	},

	Bounds = {
		UnitVectorTolerance = 1.01, -- norme max d'une direction « unitaire »
		UnitVectorMinMagnitude = 0.99, -- norme min (AG-10) : vecteur nul refusé, sinon .Unit = NaN côté serveur
		WorldCoordinateMax = 100000, -- borne des positions envoyées par le client
		IdMaxLength = 64, -- identifiants (match, attaque...) en chaîne
		ShortStringMax = 32,
		AttackSequenceMax = 1000000, -- numéro de séquence d'attaque (bouclé par le client)
		AdminArgsMax = 4,
		SettingVolumeMax = 1,
	},

	-- Limiteur miroir côté client (AG-10) : le client n'envoie jamais plus que ce que le serveur acceptera,
	-- même si les paquets arrivent groupés (gigue réseau). Par Remote et pour le plafond global :
	--   débit client = RefillPerSecond × RefillRatio ;
	--   rafale client = plancher(Capacity − débit client × JitterAllowance), au moins 1.
	-- Garantie : un flux conforme côté client reste conforme côté serveur si la gigue ≤ JitterAllowance
	-- (tests/ClientThrottle.spec.luau). 0,3 s couvre le cas « 300 ms de latence » de RG-ADM-05.
	ClientThrottle = {
		RefillRatio = 0.8,
		JitterAllowance = 0.3,
	},

	ClientRemoteWait = 30, -- attente max des Remotes côté client au démarrage
}
