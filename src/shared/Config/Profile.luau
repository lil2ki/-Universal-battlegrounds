--!strict
-- Config/Profile : paramètres de persistance (FON-PRG-001). Conception : docs/04-Architecture/architecture-v1.md §6.
-- Les valeurs marquées « proposition AG-03 » ne viennent pas du CdCF : à confirmer en revue (AG-10).

return {
	SchemaVersion = 1, -- RG-PRG-03 : toute évolution incrémente et fournit une migration
	DataStoreName = "UB_Profiles",
	KeyPrefix = "u_",
	AutosaveInterval = 120,
	ReadAttempts = 3, -- E1
	LockWaitMax = 10, -- A2
	LockRetryInterval = 1, -- proposition AG-03
	LockExpiry = 300, -- proposition AG-03 : verrou périmé après 5 min sans rafraîchissement
	WriteBackoff = { 1, 2, 4, 8 }, -- E2, proposition AG-03
	CloseBudget = 25, -- BindToClose : Roblox accorde 30 s, marge de 5 s
	MinWriteSpacing = 6, -- proposition AG-03 : écart minimal entre deux écritures d'une même clé
	MaxRewardedMatchesKept = 50, -- idempotence RG-PVP-10, file circulaire
	MaxReceiptsKept = 100, -- idempotence RG-SHP-03
}
