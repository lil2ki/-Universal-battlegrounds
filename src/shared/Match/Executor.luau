--!strict
-- Match/Executor : exécution protégée des commandes de MatchFlow (S-01, S-04, S-07 ; revue AG-10 et décision AG-00
-- du 20/12/2026 sur T-011). Pur : le monde Roblox est injecté (`World`, construit par MatchService), testable sous
-- Lune avec une doublure.
-- Règles :
--   * chaque primitive du monde est appelée sous pcall, joueur par joueur et commande par commande : une erreur est
--     journalisée (world.warn) et n'interrompt ni les autres joueurs, ni les autres commandes, ni les autres matchs ;
--   * le détachement des joueurs (Remove, ReturnToHub) et la libération de l'arène (Release) sont toujours exécutés,
--     même après une erreur : Release est traité en dernier, hors de la boucle des commandes ;
--   * début de round et retour au hub : l'état de mort est lu AVANT resetCombatant (S-07). Un joueur mort réapparaît
--     (world.respawn : une seule demande, LoadCharacter lancé hors de cette boucle) ; un vivant est replacé.

export type World = {
	fire: (userId: number, payload: { [string]: any }) -> (), -- MatchEvent à ce joueur
	setCombat: (userId: number, enabled: boolean) -> (), -- CombatApi.setCombatEnabled
	setFrozen: (userId: number, frozen: boolean) -> (), -- gel : Fighters/Pin, motif MatchFreeze (S-04)
	clearAbilities: (userId: number) -> (), -- FighterService.clearFor (appel protégé)
	resetCombatant: (userId: number) -> (), -- CombatApi.resetCombatant (jauge d'Éveil conservée, RG-PVP-01)
	isDead: (userId: number) -> boolean, -- personnage absent, état Dead ou PV <= 0
	respawn: (userId: number) -> (), -- réapparition (Respawn.request, LoadCharacter dans un task.spawn)
	placeInArena: (flow: any, userId: number) -> (),
	leaveMatch: (userId: number) -> (), -- UB_MatchId et UB_Team effacés, UB_Context = Hub
	placeInHub: (userId: number) -> (),
	ceremony: (flow: any, command: { [string]: any }) -> (),
	log: (record: { [string]: any }) -> (), -- journal du match (P-04 : gains calculés seulement)
	detach: (userId: number) -> (), -- Registry.detach
	release: (arenaId: string) -> (), -- Matchmaker.releaseArena
	warn: (message: string) -> (),
}

type Run = { world: World, errors: number }

local Executor = {}

local function report(run: Run, message: string)
	run.errors += 1
	pcall(run.world.warn, message)
end

-- Appel protégé d'une primitive du monde. Renvoie (ok, résultat).
local function call(run: Run, name: string, ...: any): (boolean, any)
	local ok, result = pcall((run.world :: any)[name], ...)
	if not ok then
		report(run, string.format("exécution : %s : %s", name, tostring(result)))
	end
	return ok, result
end

-- Retour au hub d'un joueur : gel rendu, attributs effacés, capacités coupées, combat réactivé ; mort lue avant la
-- remise à neuf ; réapparition (mort, ou état illisible) ou placement sur la place (vivant).
local function sendToHub(run: Run, userId: number)
	call(run, "setFrozen", userId, false)
	call(run, "leaveMatch", userId)
	call(run, "clearAbilities", userId)
	call(run, "setCombat", userId, true)
	local okDead, dead = call(run, "isDead", userId)
	call(run, "resetCombatant", userId)
	if not okDead or dead then
		call(run, "respawn", userId)
	else
		call(run, "placeInHub", userId)
	end
end

-- Début de round (RG-PVP-01) : mort lue d'abord, puis capacités coupées (T-010) et remise à neuf ; réapparition
-- (mort) ou placement sur le point d'équipe (vivant).
local function resetForRound(run: Run, flow: any, userId: number)
	local okDead, dead = call(run, "isDead", userId)
	call(run, "clearAbilities", userId)
	call(run, "resetCombatant", userId)
	if not okDead or dead then
		call(run, "respawn", userId)
	else
		call(run, "placeInArena", flow, userId)
	end
end

local function presentIds(run: Run, flow: any): { number }
	local ok, ids = pcall(flow.presentIds, flow)
	if not ok then
		report(run, "exécution : presentIds : " .. tostring(ids))
		return {}
	end
	return ids
end

local function runOne(run: Run, flow: any, command: { [string]: any }, releases: { any })
	local kind = command.kind
	if kind == "Event" then
		for _, userId in command.to do
			call(run, "fire", userId, command.payload)
		end
	elseif kind == "Combat" then
		for _, userId in presentIds(run, flow) do
			call(run, "setCombat", userId, command.enabled)
		end
	elseif kind == "Freeze" then
		for _, userId in presentIds(run, flow) do
			call(run, "setFrozen", userId, command.frozen)
		end
	elseif kind == "ClearAbilities" then
		for _, userId in command.userIds do
			call(run, "clearAbilities", userId)
		end
	elseif kind == "ResetRound" then
		for _, userId in command.userIds do
			resetForRound(run, flow, userId)
		end
	elseif kind == "Ceremony" then
		call(run, "ceremony", flow, command)
	elseif kind == "Log" then
		call(run, "log", command.record)
	elseif kind == "Warn" then
		call(
			run,
			"warn",
			string.format(
				"match %s : %s (phase %s, round %s)",
				tostring(command.matchId),
				tostring(command.code),
				tostring(command.phase),
				tostring(command.round)
			)
		)
	elseif kind == "Remove" then
		-- RG-PVP-08 : client non chargé retiré du match (traité comme un départ), renvoyé au hub (I-3).
		call(run, "detach", command.userId)
		sendToHub(run, command.userId)
	elseif kind == "ReturnToHub" then
		for _, userId in command.userIds do
			call(run, "detach", userId)
		end
		for _, userId in command.userIds do
			sendToHub(run, userId)
		end
	elseif kind == "Release" then
		table.insert(releases, command)
	else
		report(run, "exécution : commande inconnue " .. tostring(kind))
	end
end

-- Exécute les commandes d'un match. Renvoie le nombre d'erreurs rencontrées (journalisées).
function Executor.run(flow: any, commands: { { [string]: any } }, world: World): number
	local run: Run = { world = world, errors = 0 }
	local releases = {}
	for _, command in commands do
		local ok, err = pcall(runOne, run, flow, command, releases)
		if not ok then
			report(run, "exécution : " .. tostring(command.kind) .. " : " .. tostring(err))
		end
	end
	for _, command in releases do
		call(run, "release", command.arenaId)
	end
	return run.errors
end

-- Pas de tous les matchs (chaque Heartbeat) : Registry.stepAll avance chaque match sous son propre pcall, puis les
-- commandes de chaque match sont exécutées dans leur propre pcall. Renvoie le nombre total d'erreurs.
function Executor.stepAll(registry: any, now: number, probe: any, world: World): number
	local errors = 0
	for _, result in registry:stepAll(now, probe) do
		if result.error ~= nil then
			errors += 1
			pcall(world.warn, string.format("pas du match %s : %s", tostring(result.flow.matchId), result.error))
		end
		if #result.commands > 0 then
			local ok, count = pcall(Executor.run, result.flow, result.commands, world)
			if ok then
				errors += count
			else
				errors += 1
				pcall(world.warn, string.format("match %s : %s", tostring(result.flow.matchId), tostring(count)))
			end
		end
	end
	return errors
end

return Executor
