--!strict
-- Match/Survey : décisions du relevé périodique d'un joueur (MatchService.poll), pures et testées sous Lune.
-- Revue AG-10 de T-011 et décisions AG-00 du 20/12/2026 :
--   * memberFlow : le match d'un joueur ne compte que s'il en est membre présent (S-05) ;
--   * status : éligibilité à l'inscription sur un disque (état Neutre, CdCF 10.9 E1, AN-06) et état « vivant »
--     qui garde l'inscription (S-08 : un inscrit qui n'est plus vivant est désinscrit, puis exclu au lancement) ;
--   * bounds : limites de l'arène (S-03) et rattrapages sous la carte (RG-HUB-03, RG-HUB-09).

local Layout = require("./Layout")

-- États de combat (10.0.3, src/shared/FighterState.luau).
local NEUTRAL = "Neutral"
local NOT_ALIVE = { Dead = true, Spawning = true }

export type StatusInput = {
	inMatch: boolean, -- membre présent d'un match (memberFlow)
	hasCharacter: boolean, -- personnage avec HumanoidRootPart et Humanoid
	health: number,
	state: string?, -- CombatApi.getState ; nil si inconnu
	combatReady: boolean, -- CombatApi disponible (T-009)
	respawning: boolean, -- réapparition demandée, nouveau personnage pas encore placé (Respawn.isPending)
}

export type BoundsInput = {
	member: boolean, -- membre présent d'un match
	arena: Layout.Arena?, -- arène de ce match
	alive: boolean, -- second retour de Survey.status
	position: Layout.Vec, -- position du HumanoidRootPart
}

-- Actions du relevé (Survey.bounds) :
--   ReturnToArena : membre hors des limites (côtés ou plafond) : replacé dans l'arène, suspicion émise ;
--   CatchArena    : membre tombé sous le sol de l'arène : replacé, sans suspicion (RG-HUB-09) ;
--   Evict         : joueur sans match dans le volume d'une arène : renvoyé sur la place du hub ;
--   CatchHub      : joueur sans match sous le hub : replacé sur la place (RG-HUB-03).
local Survey = {}

-- Match du joueur s'il en est membre présent, sinon nil (S-05 : un partant, ou un joueur revenu sur le serveur
-- avant la fin de son ancien match, n'y est plus rattaché).
function Survey.memberFlow(registry: any, userId: number): any
	local flow = registry:matchOf(userId)
	if flow ~= nil and flow:isMember(userId) then
		return flow
	end
	return nil
end

-- Renvoie (éligible, vivant).
-- Vivant : personnage présent, PV > 0, ni mort ni en apparition, aucune réapparition en cours.
-- Éligible : vivant, hors match et en état Neutre. Sans CombatApi, l'état est inconnu : vivant suffit.
function Survey.status(input: StatusInput): (boolean, boolean)
	local state = input.state
	local alive = input.hasCharacter
		and input.health > 0
		and not input.respawning
		and not (state ~= nil and NOT_ALIVE[state] == true)
	local neutral = if input.combatReady then state == NEUTRAL else true
	return alive and neutral and not input.inMatch, alive
end

-- Action du relevé pour ce joueur (voir la liste ci-dessus), ou nil. Un joueur qui n'est pas vivant n'est ni
-- replacé ni signalé : sa réapparition (Respawn) le placera.
-- `arenas` = Layout.arenas(pvp), calculé une fois par l'appelant.
function Survey.bounds(pvp: any, arenas: { Layout.Arena }, input: BoundsInput): string?
	if not input.alive then
		return nil
	end
	local p = input.position
	if input.member then
		local arena = input.arena
		if arena == nil then
			return nil
		end
		local inside, below = Layout.inArena(pvp, arena, p)
		if inside then
			return nil
		end
		return if below then "CatchArena" else "ReturnToArena"
	end
	if Layout.arenaAt(pvp, arenas, p) ~= nil then
		return "Evict"
	end
	if p.Y < -pvp.World.Hub.CatchDepth then
		return "CatchHub"
	end
	return nil
end

return Survey
