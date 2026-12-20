--!strict
-- Config/Security : score de suspicion [EQ] (FON-ADM-002). Appliqué par la fiche ADM ;
-- Net (Net/Server) remonte les refus avec leur motif, le service ADM les convertit en points.

return {
	DecayPerSecond = 1,
	KickThreshold = 100, -- RG-ADM-03
	KicksBeforeReport = 3, -- RG-ADM-04
	KickReportWindow = 86400,
	Points = {
		IntentRefused = 2,
		IntentFlood = 10, -- cadence > Net.Global
		HitOutOfRange = 15,
		SpeedExceeded = 15,
		Teleport = 40,
		InvalidRequest = 10, -- payload invalide, achat ou équipement invalide
	},
	SpeedTolerance = 1.5,
	TeleportDistance = 30,
	-- Motif de refus Net -> catégorie de points
	NetReasonPoints = {
		global_rate = "IntentFlood",
		rate = "IntentRefused",
		arg_count = "InvalidRequest",
		invalid_payload = "InvalidRequest",
		wrong_direction = "InvalidRequest",
		unknown_remote = "InvalidRequest",
	},
	-- Détails de refus Net qui ne donnent AUCUN point (AG-10) : pendant la pénalité globale de 1 s, chaque
	-- intention ignorée n'est pas recomptée ; un épisode de flood = un seul IntentFlood (RG-ADM-05).
	NetUnscoredDetails = {
		penalty = true,
	},
}
