--!strict
-- MatchService : disques, files, arènes, match 1v1, MVP simple, Training (FON-HUB-001/002/004, FON-PVP-001 à 006,
-- FON-MVP-001/002 ; T-011). Adaptateur Roblox : la logique est dans Shared/Match (Matchmaker, MatchFlow, Registry,
-- Executor, Survey, Respawn, CombatLink, Layout, Training : pure, testée sous Lune). Ce service relève les positions,
-- fournit le monde à Match/Executor (événements, combat, gel, placement, cérémonie, retour au hub) et réplique les
-- attributs.
-- Remotes possédés : MatchClientReady, MvpSkip (payloads validés par Net/Guard : type, bornes, débit ; le serveur
-- revérifie l'appartenance au match). Émet : MatchEvent, Notify ; CombatApi.Suspicion (S-03, catégorie Teleport).
-- Attributs du Player : UB_MatchId, UB_Team, UB_Context, UB_DiscId. Attributs des disques : contrat UX §1.9.
-- Combat (T-009) : CombatApi.KO / DamageDealt via CombatLink ; setCombatEnabled, resetCombatant.
-- Combattants (T-010) : FighterService.clearFor (appel protégé) au début de round, à la fin du match et au retour ;
-- inCinematic avant l'évaluation de fin de round. Gel : uniquement par Fighters/Pin, motif MatchFreeze (S-04).
-- Réapparitions (S-07) : Players.CharacterAutoLoads = false ; ce service est le seul à appeler LoadCharacter.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MatchFolder = Shared:WaitForChild("Match")
local Config = require(Shared:WaitForChild("Config")) :: any
local Assets = require(Shared:WaitForChild("Assets")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any
local CombatLink = require(MatchFolder:WaitForChild("CombatLink")) :: any
local Executor = require(MatchFolder:WaitForChild("Executor")) :: any
local Layout = require(MatchFolder:WaitForChild("Layout")) :: any
local MatchFlow = require(MatchFolder:WaitForChild("MatchFlow")) :: any
local Matchmaker = require(MatchFolder:WaitForChild("Matchmaker")) :: any
local Registry = require(MatchFolder:WaitForChild("Registry")) :: any
local Respawn = require(MatchFolder:WaitForChild("Respawn")) :: any
local Rewards = require(MatchFolder:WaitForChild("Rewards")) :: any
local Survey = require(MatchFolder:WaitForChild("Survey")) :: any
local Training = require(MatchFolder:WaitForChild("Training")) :: any

local Services = script.Parent.Parent
local ServerRoot = Services.Parent
local CombatApi = require(Services:WaitForChild("Combat"):WaitForChild("CombatApi")) :: any
-- S-04 : point d'ancrage unique (T-010, contrat docs/03-Suivi/rapports/T-010-preuves.md §9.9).
local Pin = require(Services:WaitForChild("Fighters"):WaitForChild("Pin")) :: any
local GreyMap = require(ServerRoot:WaitForChild("World"):WaitForChild("GreyMap")) :: any

local Pvp = Config.Pvp
local MvpConfig = Config.Mvp
local Tech = Pvp.Tech
local Hub = Pvp.World.Hub
local HALF = Pvp.World.HalfFactor
local DUMMY_TAG = Config.Combat.Tech.DummyTag

local MatchService = {}

local built: any = nil
local matchmaker: any = nil
local registry: any = nil
local history: any = nil
local respawner: any = nil
local world: any = nil
local fighterService: any = nil
local meter: any = nil
local mobiles: { { model: Model, origin: CFrame, mobile: any } } = {}
local frozen: { [Player]: boolean } = {}
local discLayout: { any } = {}
local arenaList: { any } = {}
local arenaIndex: { [string]: any } = {}
local hubSpawns: { any } = {}
local trainingZone: any = nil

local function now(): number
	return workspace:GetServerTimeNow()
end

local function log(message: string)
	warn(Tech.LogPrefix .. " " .. message)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- S-07 : mort = personnage absent ou incomplet, état Dead, ou PV à 0 (lu AVANT toute remise à neuf).
local function isDead(player: Player): boolean
	local humanoid = humanoidOf(player)
	if humanoid == nil or rootOf(player) == nil then
		return true
	end
	return humanoid:GetState() == Enum.HumanoidStateType.Dead or humanoid.Health <= 0
end

local function toVector3(v: any): Vector3
	return Vector3.new(v.X, v.Y, v.Z)
end

local function toVec(v: Vector3): any
	return { X = v.X, Y = v.Y, Z = v.Z }
end

local function playerById(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function notify(userId: number, key: string, args: { [string]: any }?)
	local player = playerById(userId)
	if player then
		NetServer.fire("Notify", player, { key = key, args = args })
	end
end

-- Combattants (T-010), chargé à la demande : absent -> sans effet.
local function fighters(): any
	if fighterService == nil then
		local folder = Services:FindFirstChild("Fighters")
		local module = folder and folder:FindFirstChild("FighterService")
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			fighterService = if ok then result else false
		else
			fighterService = false
		end
	end
	return if fighterService then fighterService else nil
end

-- S-01 : appels à FighterService toujours protégés (une erreur est journalisée, jamais propagée).
local function fighterCall(name: string, ...: any): (boolean, any)
	local f = fighters()
	if f == nil then
		return false, nil
	end
	local ok, result = pcall(f[name], ...)
	if not ok then
		log(string.format("FighterService.%s : %s", name, tostring(result)))
	end
	return ok, result
end

local function combatCall(name: string, ...: any)
	if CombatApi.isReady() then
		local ok, err = pcall(CombatApi[name], ...)
		if not ok then
			log(string.format("CombatApi.%s : %s", name, tostring(err)))
		end
	end
end

local function combatState(player: Player): string?
	if not CombatApi.isReady() then
		return nil
	end
	local ok, state = pcall(CombatApi.getState, player)
	return if ok then state else nil
end

-- Placement --------------------------------------------------------------------------------------------------

-- S-04 : gel du match par Fighters/Pin (motif MatchFreeze), une demande par gel ; plus aucune écriture directe
-- d'Anchored. Le désancrage final (toutes demandes rendues) remet la propriété réseau au joueur (Pin, S-03 T-010).
-- Clé de Pin : toujours le Player (jamais son Model), comme FighterService pour les joueurs (contrat 3, AG-00
-- du 22/12/2026).

-- Tout placement passe par ici. Contrat 1 (AG-00 du 22/12/2026) : un personnage figé (MatchFreeze) est réancré
-- par Pin.refresh après CHAQUE placement, y compris celui d'un personnage réapparu pendant le gel.
local function pivot(player: Player, position: Vector3, look: Vector3)
	local character = player.Character
	if character == nil or rootOf(player) == nil then
		return
	end
	local flat = Vector3.new(look.X, position.Y, look.Z)
	if (flat - position).Magnitude == 0 then
		character:PivotTo(CFrame.new(position))
	else
		character:PivotTo(CFrame.lookAt(position, flat))
	end
	if frozen[player] then
		Pin.refresh(player)
	end
end

local function setFrozen(player: Player, value: boolean)
	if value and not frozen[player] then
		frozen[player] = true
		Pin.acquire(player, Pin.Reasons.MatchFreeze)
	elseif not value and frozen[player] then
		frozen[player] = nil
		Pin.release(player, Pin.Reasons.MatchFreeze)
	end
end

local function teamSpawnOf(flow: any, userId: number): (Vector3?, Vector3?)
	local arena = arenaIndex[flow.arenaId]
	local team = flow:teamOf(userId)
	if arena == nil or team == nil then
		return nil, nil
	end
	local position, look = Layout.teamSpawn(Pvp, arena, team, 1)
	return toVector3(position), toVector3(look)
end

local function placeInArena(flow: any, player: Player)
	local position, look = teamSpawnOf(flow, player.UserId)
	if position and look then
		pivot(player, position, look)
	end
end

local function hubSpawnFor(player: Player): (Vector3, Vector3)
	local index = (player.UserId % #hubSpawns) + 1
	local spot = hubSpawns[index]
	local y = Pvp.Flow.SpawnHeight
	return Vector3.new(spot.X, y, spot.Z), Vector3.new(spot.X / HALF, y, spot.Z / HALF)
end

local function placeInHub(player: Player)
	local position, look = hubSpawnFor(player)
	pivot(player, position, look)
end

local function setContext(player: Player, context: string)
	if player:GetAttribute(Tech.ContextAttribute) ~= context then
		player:SetAttribute(Tech.ContextAttribute, context)
	end
end

-- Réapparitions (S-07) ----------------------------------------------------------------------------------------

-- LoadCharacter hors de toute boucle (task.spawn) ; un échec programme un nouvel essai (Respawn.failed).
local function spawnCharacter(player: Player)
	task.spawn(function()
		local ok, err = pcall(player.LoadCharacter, player)
		if not ok then
			log(string.format("LoadCharacter %d : %s", player.UserId, tostring(err)))
			respawner:failed(player.UserId, now())
		end
	end)
end

-- Demande immédiate (arrivée, début de round, retour au hub) : une seule à la fois par joueur.
local function requestRespawn(player: Player)
	if respawner:request(player.UserId) then
		spawnCharacter(player)
	end
end

-- Échéances des morts hors match (Respawn.OutOfMatchDelay), relevées à chaque relevé.
local function spawnDue(t: number)
	for _, userId in respawner:due(t) do
		local player = playerById(userId)
		if player == nil then
			respawner:forget(userId)
		elseif not isDead(player) then
			respawner:done(userId) -- déjà revenu par un autre chemin
		else
			spawnCharacter(player)
		end
	end
end

-- S-03 : membre du match hors des limites de l'arène : signal de suspicion destiné à la fiche ADM.
local function suspect(player: Player, flow: any)
	local S = Tech.BoundsSuspicion
	local points = Config.Security.Points[S.Category] or 0
	log(string.format("suspicion %s (%s) : joueur %d, match %s", S.Category, S.Reason, player.UserId, flow.matchId))
	if CombatApi.isReady() then
		CombatApi.Suspicion:Fire(player, S.Category, points, S.Reason)
	end
end

-- Disques ----------------------------------------------------------------------------------------------------

local function refreshDisc(discId: string)
	local model = built.discs[discId]
	if model == nil then
		return
	end
	local view = matchmaker:view(discId)
	local A = Tech.DiscAttributes
	model:SetAttribute(A.State, view.state)
	model:SetAttribute(A.Count, view.count)
	model:SetAttribute(A.Max, view.max)
	model:SetAttribute(A.CountdownEnd, view.countdownEnd)
	model:SetAttribute(A.QueuePos, view.queuePos)
	local ring = built.discRings[discId]
	local c = GreyMap.ringColor(view.state)
	if ring and c then
		ring.Color = c
	end
end

local function discAt(position: Vector3): string?
	local p = toVec(position)
	for _, disc in discLayout do
		if Layout.inCylinder(p, disc.center, disc.radius, disc.height) then
			return disc.id
		end
	end
	return nil
end

-- Poussée douce hors d'un disque complet (FullDiscPushSpeed × PollInterval à chaque relevé).
local function pushOut(player: Player, discId: string)
	local root = rootOf(player)
	if root == nil then
		return
	end
	for _, disc in discLayout do
		if disc.id == discId then
			local offset = Vector3.new(root.Position.X - disc.center.X, 0, root.Position.Z - disc.center.Z)
			local direction = if offset.Magnitude > 0 then offset.Unit else Vector3.xAxis
			local step = direction * Pvp.Discs.FullDiscPushSpeed * Pvp.Discs.PollInterval
			local character = player.Character
			if character then
				character:PivotTo(character:GetPivot() + step)
			end
			return
		end
	end
end

-- Monde fourni à Match/Executor (S-01) : chaque primitive résout le joueur et ne fait rien s'il est parti.
-- Executor appelle chacune sous pcall, joueur par joueur et commande par commande.

local function runCeremony(flow: any, command: any)
	local arena = arenaIndex[flow.arenaId]
	local mvp = playerById(command.mvpUserId)
	if arena == nil or mvp == nil then
		return
	end
	local others = {}
	for _, userId in flow:presentIds() do
		if userId ~= command.mvpUserId then
			table.insert(others, userId)
		end
	end
	local mvpSpot, spots = Layout.ceremonySpots(Pvp, MvpConfig, arena, #others)
	pivot(mvp, toVector3(mvpSpot.position), toVector3(mvpSpot.look))
	for i, userId in others do
		local player = playerById(userId)
		if player then
			pivot(player, toVector3(spots[i].position), toVector3(spots[i].look))
		end
	end
	local animationId = Assets.get(MvpConfig.Ceremony.DefaultAnimation)
	if animationId ~= "" then
		task.delay(math.max(0, command.timeline.bannerAt - now()), function()
			local humanoid = humanoidOf(mvp)
			local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
			if animator and flow.phase == "MvpCeremony" then
				local animation = Instance.new("Animation")
				animation.AnimationId = animationId
				animator:LoadAnimation(animation):Play()
			end
		end)
	end
end

local function withPlayer(fn: (Player, ...any) -> any): (number, ...any) -> any
	return function(userId: number, ...: any): any
		local player = playerById(userId)
		if player then
			return fn(player, ...)
		end
		return nil
	end
end

local function newWorld(): any
	return {
		fire = withPlayer(function(player: Player, payload: any)
			NetServer.fire("MatchEvent", player, payload)
		end),
		setCombat = withPlayer(function(player: Player, enabled: boolean)
			combatCall("setCombatEnabled", player, enabled)
		end),
		setFrozen = withPlayer(setFrozen),
		clearAbilities = withPlayer(function(player: Player)
			fighterCall("clearFor", player)
		end),
		resetCombatant = withPlayer(function(player: Player)
			combatCall("resetCombatant", player)
		end),
		isDead = function(userId: number): boolean
			local player = playerById(userId)
			return player ~= nil and isDead(player)
		end,
		respawn = withPlayer(requestRespawn),
		placeInArena = function(flow: any, userId: number)
			local player = playerById(userId)
			if player then
				placeInArena(flow, player)
			end
		end,
		leaveMatch = withPlayer(function(player: Player)
			player:SetAttribute(Tech.MatchIdAttribute, nil)
			player:SetAttribute(Tech.TeamAttribute, nil)
			setContext(player, Tech.Contexts.Hub)
		end),
		placeInHub = withPlayer(placeInHub),
		ceremony = runCeremony,
		log = function(record: any)
			-- P-04 : gains calculés et journalisés seulement (attribution en vague B).
			local ok, encoded = pcall(HttpService.JSONEncode, HttpService, record)
			print(Tech.LogPrefix .. " " .. (if ok then encoded else tostring(record.matchId)))
		end,
		detach = function(userId: number)
			registry:detach(userId)
		end,
		release = function(arenaId: string)
			matchmaker:releaseArena(arenaId)
		end,
		warn = log,
	}
end

-- Match ------------------------------------------------------------------------------------------------------

local function fighterIdOf(player: Player): any
	local ok, id = fighterCall("fighterOf", player)
	if ok then
		return id
	end
	return player:GetAttribute(Config.Combat.Tech.FighterIdAttribute)
end

local function setupLaunched(flow: any, player: Player)
	player:SetAttribute(Tech.DiscIdAttribute, nil)
	player:SetAttribute(Tech.MatchIdAttribute, flow.matchId)
	player:SetAttribute(Tech.TeamAttribute, flow:teamOf(player.UserId))
	setContext(player, Tech.Contexts.Match)
	combatCall("setCombatEnabled", player, false)
	combatCall("resetCombatant", player)
	placeInArena(flow, player)
	setFrozen(player, true)
end

local function launch(event: any)
	local t = now()
	local infos = {}
	local players = {}
	for _, userId in event.userIds do
		local player = playerById(userId)
		if player then
			table.insert(infos, { userId = userId, name = player.DisplayName, fighterId = fighterIdOf(player) })
			table.insert(players, player)
		end
	end
	local prior = 0
	if #infos > 1 then
		local a, b = infos[1].userId, infos[#infos].userId
		prior = history:count(a, b, t, Pvp.AntiFarm.SameOpponentWindow)
		history:record(a, b, t)
	end
	local ok, flow = pcall(function()
		local created = MatchFlow.new({
			matchId = event.matchId,
			mode = event.mode,
			arenaId = event.arenaId,
			players = infos,
			priorMatches = prior,
		}, {
			duel = Pvp.Modes.Duel,
			arenas = Pvp.Arenas,
			forfeit = Pvp.Forfeit,
			antiFarm = Pvp.AntiFarm,
			flow = Pvp.Flow,
			mvp = MvpConfig,
		}, t)
		registry:add(created)
		return created
	end)
	if not ok then
		-- S-01 : match non créé : l'arène réservée est rendue tout de suite.
		log(string.format("lancement %s : %s", tostring(event.matchId), tostring(flow)))
		matchmaker:releaseArena(event.arenaId)
		return
	end
	-- Un joueur parti entre l'inscription et le lancement : forfait au premier pas.
	for _, userId in event.userIds do
		if playerById(userId) == nil then
			flow:onLeave(userId)
		end
	end
	for _, player in players do
		local okSetup, err = pcall(setupLaunched, flow, player)
		if not okSetup then
			log(string.format("lancement %s, joueur %d : %s", flow.matchId, player.UserId, tostring(err)))
		end
	end
end

-- Évènements de file (Config.UI.MatchEvents, T-012) : MatchEvent aux seuls joueurs concernés.
local function queueEvent(userIds: { number }, payload: { [string]: any })
	for _, userId in userIds do
		local player = playerById(userId)
		if player then
			NetServer.fire("MatchEvent", player, payload)
		end
	end
end

local function handleQueueEvent(event: any)
	local N = Tech.Notify
	local kind = event.type
	if kind == "Registered" then
		local player = playerById(event.userId)
		if player then
			player:SetAttribute(Tech.DiscIdAttribute, event.discId)
		end
	elseif kind == "Unregistered" then
		local player = playerById(event.userId)
		if player then
			player:SetAttribute(Tech.DiscIdAttribute, nil)
		end
		if event.reason == "not_ready" then
			notify(event.userId, N.NotReady) -- S-08 : inscrit mort ou en apparition, désinscrit ou exclu
		end
	elseif kind == "CountdownStarted" then
		queueEvent(event.userIds, { type = "CountdownStarted", discId = event.discId, endsAt = event.endsAt })
	elseif kind == "CountdownCancelled" then
		queueEvent(event.userIds, { type = "CountdownCancelled", discId = event.discId })
	elseif kind == "NotReady" then
		notify(event.userId, N.NotReady)
	elseif kind == "Full" then
		if event.first then
			notify(event.userId, N.Full)
		end
		local player = playerById(event.userId)
		if player then
			pushOut(player, event.discId)
		end
	elseif kind == "LongWait" then
		notify(event.userId, N.LongWait)
	elseif kind == "ArenaWait" then
		queueEvent(event.userIds, { type = "ArenaWait", discId = event.discId, position = event.position })
	elseif kind == "Launch" then
		queueEvent(event.userIds, {
			type = "Launch",
			discId = event.discId,
			matchId = event.matchId,
			arenaId = event.arenaId,
		})
		launch(event)
	elseif kind == "DiscChanged" then
		refreshDisc(event.discId)
	end
end

-- S-01 : chaque évènement est isolé (un lancement en erreur ne fait pas perdre le suivant).
local function handleQueueEvents(events: { any })
	for _, event in events do
		local ok, err = pcall(handleQueueEvent, event)
		if not ok then
			log(string.format("évènement de file %s : %s", tostring(event.type), tostring(err)))
		end
	end
end

-- Relevé d'un joueur : limites de l'arène (S-03), rattrapages (RG-HUB-03, RG-HUB-09), disques et éligibilité
-- (AN-06, S-08), contexte. Les décisions viennent de Match/Survey (pur).
local function pollPlayer(player: Player, t: number)
	local userId = player.UserId
	local flow = Survey.memberFlow(registry, userId) -- S-05 : membre présent seulement
	local root = rootOf(player)
	local humanoid = humanoidOf(player)
	local eligible, alive = Survey.status({
		inMatch = flow ~= nil,
		hasCharacter = root ~= nil and humanoid ~= nil,
		health = if humanoid then humanoid.Health else 0,
		state = combatState(player),
		combatReady = CombatApi.isReady(),
		respawning = respawner:isPending(userId),
	})
	if root == nil or humanoid == nil then
		handleQueueEvents(matchmaker:observe(userId, nil, t, false, false))
		return
	end
	local position = root.Position
	local p = toVec(position)
	local action = Survey.bounds(Pvp, arenaList, {
		member = flow ~= nil,
		arena = if flow then arenaIndex[flow.arenaId] else nil,
		alive = alive,
		position = p,
	})
	if action == "ReturnToArena" then
		placeInArena(flow, player)
		suspect(player, flow)
	elseif action == "CatchArena" then
		placeInArena(flow, player)
	elseif action == "Evict" or action == "CatchHub" then
		placeInHub(player)
	end
	local discId = if flow == nil then discAt(position) else nil
	handleQueueEvents(matchmaker:observe(userId, discId, t, eligible, alive))

	local inTraining = Layout.inRect(p, trainingZone.center, trainingZone.size, HALF)
	local queued = matchmaker:queuedDisc(userId) ~= nil
	setContext(player, Training.context(flow ~= nil, queued, inTraining, Tech.Contexts))
end

-- Relevé périodique (PollInterval). S-01 : un pcall par joueur, puis pour le pas des disques.
local function poll()
	local t = now()
	spawnDue(t)
	for _, player in Players:GetPlayers() do
		local ok, err = pcall(pollPlayer, player, t)
		if not ok then
			log(string.format("relevé du joueur %d : %s", player.UserId, tostring(err)))
		end
	end
	local ok, events = pcall(matchmaker.step, matchmaker, t)
	if ok then
		handleQueueEvents(events)
	else
		log("pas des disques : " .. tostring(events))
	end
end

local function probeFor(flow: any): any
	return {
		hp = function(userId: number): number
			local player = playerById(userId)
			local humanoid = player and humanoidOf(player)
			return if humanoid then humanoid.Health else 0
		end,
		cinematic = function(): boolean
			for _, userId in flow:presentIds() do
				local player = playerById(userId)
				if player then
					local ok, active = fighterCall("inCinematic", player)
					if ok and active then
						return true
					end
					if combatState(player) == "Cinematic" then
						return true
					end
				end
			end
			return false
		end,
	}
end

-- S-01 : chaque match avance et exécute ses commandes sous son propre pcall (Match/Executor).
local function stepMatches()
	Executor.stepAll(registry, now(), probeFor, world)
end

-- Training ---------------------------------------------------------------------------------------------------

local function isDummy(value: any): boolean
	return typeof(value) == "Instance" and value:IsA("Model") and CollectionService:HasTag(value, DUMMY_TAG)
end

local function stepTraining()
	local t = now()
	for _, model in meter:step(t) do
		if model.Parent then
			model:SetAttribute(Tech.DummyDamageAttribute, 0)
		end
	end
	for _, entry in mobiles do
		local offset = entry.mobile:step(t)
		if offset and entry.model.PrimaryPart then
			entry.model:PivotTo(entry.origin * CFrame.new(offset, 0, 0))
		end
	end
end

-- Cycle de vie -----------------------------------------------------------------------------------------------

-- S-07 : mort hors match -> réapparition après Respawn.OutOfMatchDelay ; en match, le match décide.
local function onDied(player: Player, character: Model)
	if player.Parent == nil or player.Character ~= character then
		return
	end
	respawner:onDied(player.UserId, Survey.memberFlow(registry, player.UserId) ~= nil, now())
end

local function placeCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", Tech.CharacterPartWait)
	if root == nil or player.Parent == nil or player.Character ~= character then
		return
	end
	local flow = Survey.memberFlow(registry, player.UserId) -- S-05 : membre présent seulement
	if flow then
		placeInArena(flow, player)
		if frozen[player] then
			Pin.refresh(player) -- S-04 : gel réappliqué au nouveau personnage, après placement (§9.9 règle 3)
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Connect(function()
			onDied(player, character)
		end)
	end
	-- RG-PVP-15 : la mort par « Reset » en match est refusée côté client (MatchController) ; ici, rien d'autre.
end

local function onCharacterAdded(player: Player, character: Model)
	local ok, err = pcall(placeCharacter, player, character)
	if not ok then
		log(string.format("apparition du joueur %d : %s", player.UserId, tostring(err)))
	end
	respawner:done(player.UserId) -- la réapparition demandée est terminée (personnage placé)
end

local function onPlayerAdded(player: Player)
	setContext(player, Tech.Contexts.Hub)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character == nil then
		requestRespawn(player) -- S-07 : arrivée (CharacterAutoLoads = false)
	end
end

local function onPlayerRemoving(player: Player)
	frozen[player] = nil -- Pin oublie lui-même les demandes du joueur (Pin.clear à PlayerRemoving)
	handleQueueEvents(matchmaker:removePlayer(player.UserId, now(), "disconnect"))
	registry:routeLeave(player.UserId) -- forfait au pas suivant (<= MaxResolveDelay)
	registry:detach(player.UserId) -- S-05 : un retour sur le serveur ne le rattache pas à l'ancien match
	respawner:forget(player.UserId)
end

local function resolveUserId(value: any): number?
	if typeof(value) ~= "Instance" then
		return nil
	end
	if value:IsA("Player") then
		return value.UserId
	end
	if value:IsA("Model") then
		local player = Players:GetPlayerFromCharacter(value)
		return if player then player.UserId else nil
	end
	return nil
end

function MatchService.Init(_self: any)
	-- S-07 : aucune réapparition automatique de Roblox ; ce service décide de toutes (Match/Respawn).
	Players.CharacterAutoLoads = false
	built = GreyMap.build()
	discLayout = Layout.discs(Pvp)
	arenaList = Layout.arenas(Pvp)
	for _, arena in arenaList do
		arenaIndex[arena.id] = arena
	end
	hubSpawns = Layout.hubSpawns(Pvp)
	trainingZone = Layout.training(Pvp)
	local defs = {}
	for _, disc in discLayout do
		table.insert(defs, { id = disc.id, mode = disc.mode })
	end
	matchmaker = Matchmaker.new(defs, Pvp, function()
		return HttpService:GenerateGUID(false)
	end)
	registry = Registry.new()
	history = Rewards.newHistory()
	respawner = Respawn.new(Pvp.Respawn)
	world = newWorld()
	meter = Training.newMeter(Hub.Training.DummyResetAfter)
	for _, dummy in built.dummies do
		if dummy.kind == "Mobile" then
			table.insert(mobiles, {
				model = dummy.model,
				origin = dummy.origin,
				mobile = Training.newMobile(Hub.Training.MobileStep, Hub.Training.MobileInterval),
			})
		end
	end
	for _, disc in discLayout do
		built.discs[disc.id]:SetAttribute(Tech.DiscAttributes.Mode, disc.mode)
		refreshDisc(disc.id)
	end

	-- RG-PVP-08 : confirmation de chargement, seulement pour son propre match.
	NetServer.on("MatchClientReady", function(player: Player, payload: any)
		local flow = registry:matchOf(player.UserId)
		if flow and flow.matchId == payload.matchId then
			flow:markReady(player.UserId)
		end
	end)
	-- FON-MVP-002 A1 : « Passer », pour ce joueur seul, après SkipAfter (vérifié par MatchFlow).
	NetServer.on("MvpSkip", function(player: Player, payload: any)
		local flow = registry:matchOf(player.UserId)
		if flow and flow.matchId == payload.matchId then
			local commands = flow:skip(player.UserId, now())
			Executor.run(flow, commands, world)
		end
	end)
end

function MatchService.Start(_self: any)
	local waited = 0
	while not CombatApi.isReady() and waited < Tech.CombatApiWait do
		waited += task.wait()
	end
	if not CombatApi.isReady() then
		warn(Tech.LogPrefix .. " CombatApi indisponible : KO et dégâts non suivis")
	end
	-- Contrat 2 (AG-00 du 22/12/2026, N-03) : les abonnés aux signaux de CombatApi ne font que transmettre au
	-- registre (pur : KO et dégâts notés dans le match). Les commandes qui en découlent (ClearAbilities,
	-- ResetRound, etc.) ne sont exécutées qu'au pas suivant des matchs (Heartbeat), jamais dans l'abonné :
	-- FighterService.clearFor n'est donc jamais appelé depuis un signal de CombatApi.
	CombatLink.connect(if CombatApi.isReady() then CombatApi else nil, resolveUserId, {
		onKO = function(victimId: number, killerId: number?)
			registry:routeKO(victimId, killerId, now())
		end,
		onDamage = function(attackerId: number, targetId: number, amount: number, prevented: number?)
			registry:routeDamage(attackerId, targetId, amount, prevented)
		end,
	})
	-- Training : dégâts cumulés des mannequins (hors match par construction : les mannequins n'ont pas d'UB_MatchId).
	if CombatApi.isReady() then
		CombatApi.DamageDealt:Connect(function(_attacker: any, target: any, amount: any)
			if isDummy(target) and type(amount) == "number" then
				target:SetAttribute(Tech.DummyDamageAttribute, meter:hit(target, amount, now()))
			end
		end)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		onPlayerAdded(player)
		if character then
			task.spawn(onCharacterAdded, player, character)
		end
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(stepMatches)
		if not ok then
			log("pas des matchs : " .. tostring(err))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Pvp.Discs.PollInterval)
			local ok, err = pcall(poll)
			if not ok then
				log("relevé : " .. tostring(err))
			end
			local okTraining, errTraining = pcall(stepTraining)
			if not okTraining then
				log("training : " .. tostring(errTraining))
			end
		end
	end)
end

return MatchService
