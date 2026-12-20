--!strict
-- MatchService : disques, files, arènes, match 1v1, MVP simple, Training (FON-HUB-001/002/004, FON-PVP-001 à 006,
-- FON-MVP-001/002 ; T-011). Adaptateur Roblox : la logique est dans Shared/Match (Matchmaker, MatchFlow, Registry,
-- CombatLink, Layout, Training : pure, testée sous Lune). Ce service relève les positions, exécute les commandes
-- de MatchFlow (événements, combat, gel, placement, cérémonie, retour au hub) et réplique les attributs.
-- Remotes possédés : MatchClientReady, MvpSkip (payloads validés par Net/Guard : type, bornes, débit ; le serveur
-- revérifie l'appartenance au match). Émet : MatchEvent, Notify.
-- Attributs du Player : UB_MatchId, UB_Team, UB_Context, UB_DiscId. Attributs des disques : contrat UX §1.9.
-- Combat (T-009) : CombatApi.KO / DamageDealt via CombatLink ; setCombatEnabled, resetCombatant.
-- Combattants (T-010) : FighterService.clearFor au début de round, inCinematic avant l'évaluation de fin de round.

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
local Layout = require(MatchFolder:WaitForChild("Layout")) :: any
local MatchFlow = require(MatchFolder:WaitForChild("MatchFlow")) :: any
local Matchmaker = require(MatchFolder:WaitForChild("Matchmaker")) :: any
local Registry = require(MatchFolder:WaitForChild("Registry")) :: any
local Rewards = require(MatchFolder:WaitForChild("Rewards")) :: any
local Training = require(MatchFolder:WaitForChild("Training")) :: any

local Services = script.Parent.Parent
local ServerRoot = Services.Parent
local CombatApi = require(Services:WaitForChild("Combat"):WaitForChild("CombatApi")) :: any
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
local fighterService: any = nil
local meter: any = nil
local mobiles: { { model: Model, origin: CFrame, mobile: any } } = {}
local frozen: { [Player]: boolean } = {}
local discLayout: { any } = {}
local hubSpawns: { any } = {}
local trainingZone: any = nil

local function now(): number
	return workspace:GetServerTimeNow()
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

local function toVector3(v: any): Vector3
	return Vector3.new(v.X, v.Y, v.Z)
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

local function combatCall(name: string, ...: any)
	if CombatApi.isReady() then
		local ok, err = pcall(CombatApi[name], ...)
		if not ok then
			warn(string.format("%s CombatApi.%s : %s", Tech.LogPrefix, name, tostring(err)))
		end
	end
end

-- Placement --------------------------------------------------------------------------------------------------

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
end

local function setFrozen(player: Player, value: boolean)
	frozen[player] = if value then true else nil
	local root = rootOf(player)
	if root then
		root.Anchored = value
	end
end

local function teamSpawnOf(flow: any, userId: number): (Vector3?, Vector3?)
	local arena = Layout.arenaById(Pvp, flow.arenaId)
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

local function setContext(player: Player, context: string)
	if player:GetAttribute(Tech.ContextAttribute) ~= context then
		player:SetAttribute(Tech.ContextAttribute, context)
	end
end

-- Retour au hub (fin de match ou retrait) : attributs effacés, combat réactivé, personnage remis à neuf.
local function sendToHub(player: Player)
	setFrozen(player, false)
	player:SetAttribute(Tech.MatchIdAttribute, nil)
	player:SetAttribute(Tech.TeamAttribute, nil)
	setContext(player, Tech.Contexts.Hub)
	local f = fighters()
	if f then
		f.clearFor(player)
	end
	combatCall("setCombatEnabled", player, true)
	combatCall("resetCombatant", player)
	local humanoid = humanoidOf(player)
	if humanoid == nil or humanoid.Health <= 0 then
		player:LoadCharacter()
		return
	end
	local position, look = hubSpawnFor(player)
	pivot(player, position, look)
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
	local p = { X = position.X, Y = position.Y, Z = position.Z }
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

-- Match ------------------------------------------------------------------------------------------------------

local function executeCommands(flow: any, commands: { any })
	for _, command in commands do
		local kind = command.kind
		if kind == "Event" then
			for _, userId in command.to do
				local player = playerById(userId)
				if player then
					NetServer.fire("MatchEvent", player, command.payload)
				end
			end
		elseif kind == "Combat" then
			for _, userId in flow:presentIds() do
				local player = playerById(userId)
				if player then
					combatCall("setCombatEnabled", player, command.enabled)
				end
			end
		elseif kind == "Freeze" then
			for _, userId in flow:presentIds() do
				local player = playerById(userId)
				if player then
					setFrozen(player, command.frozen)
				end
			end
		elseif kind == "ResetRound" then
			-- RG-PVP-01 : capacités coupées (T-010), PV, garde, cooldowns, drapeaux ; jauge d'Éveil conservée.
			for _, userId in command.userIds do
				local player = playerById(userId)
				if player then
					local f = fighters()
					if f then
						f.clearFor(player)
					end
					combatCall("resetCombatant", player)
					local humanoid = humanoidOf(player)
					if humanoid == nil or humanoid.Health <= 0 then
						player:LoadCharacter() -- placé par CharacterAdded
					else
						placeInArena(flow, player)
					end
				end
			end
		elseif kind == "Ceremony" then
			local arena = Layout.arenaById(Pvp, flow.arenaId)
			local mvp = playerById(command.mvpUserId)
			if arena and mvp then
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
		elseif kind == "Log" then
			-- P-04 : gains calculés et journalisés seulement (attribution en vague B).
			local ok, encoded = pcall(HttpService.JSONEncode, HttpService, command.record)
			print(Tech.LogPrefix .. " " .. (if ok then encoded else tostring(command.record.matchId)))
		elseif kind == "Remove" then
			-- RG-PVP-08 : client non chargé retiré du match (traité comme un départ), renvoyé au hub (I-3).
			registry:detach(command.userId)
			local player = playerById(command.userId)
			if player then
				sendToHub(player)
			end
		elseif kind == "ReturnToHub" then
			for _, userId in command.userIds do
				registry:detach(userId)
				local player = playerById(userId)
				if player then
					sendToHub(player)
				end
			end
		elseif kind == "Release" then
			matchmaker:releaseArena(command.arenaId)
		end
	end
end

local function launch(event: any)
	local t = now()
	local infos = {}
	local players = {}
	for _, userId in event.userIds do
		local player = playerById(userId)
		if player then
			local f = fighters()
			table.insert(infos, {
				userId = userId,
				name = player.DisplayName,
				fighterId = if f
					then f.fighterOf(player)
					else player:GetAttribute(Config.Combat.Tech.FighterIdAttribute),
			})
			table.insert(players, player)
		end
	end
	local prior = 0
	if #infos > 1 then
		local a, b = infos[1].userId, infos[#infos].userId
		prior = history:count(a, b, t, Pvp.AntiFarm.SameOpponentWindow)
		history:record(a, b, t)
	end
	local flow = MatchFlow.new({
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
	registry:add(flow)
	-- Un joueur parti entre l'inscription et le lancement : forfait au premier pas.
	for _, userId in event.userIds do
		if playerById(userId) == nil then
			flow:onLeave(userId)
		end
	end
	for _, player in players do
		player:SetAttribute(Tech.DiscIdAttribute, nil)
		player:SetAttribute(Tech.MatchIdAttribute, flow.matchId)
		player:SetAttribute(Tech.TeamAttribute, flow:teamOf(player.UserId))
		setContext(player, Tech.Contexts.Match)
		combatCall("setCombatEnabled", player, false)
		combatCall("resetCombatant", player)
		placeInArena(flow, player)
		setFrozen(player, true)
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

local function handleQueueEvents(events: { any })
	local N = Tech.Notify
	for _, event in events do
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
end

-- Relevé périodique (PollInterval) : disques, contexte, rattrapage sous la carte (RG-HUB-03, RG-HUB-09).
local function poll()
	local t = now()
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local humanoid = humanoidOf(player)
		local flow = registry:matchOf(player.UserId)
		if root == nil or humanoid == nil then
			continue
		end
		local position = root.Position
		if flow then
			local arena = Layout.arenaById(Pvp, flow.arenaId)
			if arena and position.Y < arena.center.Y - Pvp.Arenas.CatchDepth then
				placeInArena(flow, player)
			end
		elseif position.Y < -Hub.CatchDepth then
			local spot, look = hubSpawnFor(player)
			pivot(player, spot, look)
		end
		local state = if CombatApi.isReady() then CombatApi.getState(player) else nil
		local eligible = flow == nil and humanoid.Health > 0 and state ~= "Spawning" and state ~= "Dead"
		local discId = if flow == nil then discAt(position) else nil
		handleQueueEvents(matchmaker:observe(player.UserId, discId, t, eligible))

		local inTraining = Layout.inRect(
			{ X = position.X, Y = position.Y, Z = position.Z },
			trainingZone.center,
			trainingZone.size,
			HALF
		)
		local queued = matchmaker:queuedDisc(player.UserId) ~= nil
		setContext(player, Training.context(flow ~= nil, queued, inTraining, Tech.Contexts))
	end
	handleQueueEvents(matchmaker:step(t))
end

local function probeFor(flow: any): any
	return {
		hp = function(userId: number): number
			local player = playerById(userId)
			local humanoid = player and humanoidOf(player)
			return if humanoid then humanoid.Health else 0
		end,
		cinematic = function(): boolean
			local f = fighters()
			for _, userId in flow:presentIds() do
				local player = playerById(userId)
				if player then
					if f and f.inCinematic(player) then
						return true
					end
					if CombatApi.isReady() and CombatApi.getState(player) == "Cinematic" then
						return true
					end
				end
			end
			return false
		end,
	}
end

local function stepMatches()
	for _, result in registry:stepAll(now(), probeFor) do
		if #result.commands > 0 then
			executeCommands(result.flow, result.commands)
		end
	end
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

local function onCharacterAdded(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", Tech.CharacterPartWait)
	if root == nil or player.Parent == nil then
		return
	end
	local flow = registry:matchOf(player.UserId)
	if flow then
		placeInArena(flow, player)
		if frozen[player] then
			(root :: BasePart).Anchored = true
		end
	end
	-- RG-PVP-15 : la mort par « Reset » en match est refusée côté client (MatchController) ; ici, rien d'autre.
end

local function onPlayerAdded(player: Player)
	setContext(player, Tech.Contexts.Hub)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
end

local function onPlayerRemoving(player: Player)
	frozen[player] = nil
	handleQueueEvents(matchmaker:removePlayer(player.UserId, now(), "disconnect"))
	registry:routeLeave(player.UserId) -- forfait au pas suivant (<= MaxResolveDelay)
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
	built = GreyMap.build()
	discLayout = Layout.discs(Pvp)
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
			executeCommands(flow, commands)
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
		onPlayerAdded(player)
		if player.Character then
			task.spawn(onCharacterAdded, player, player.Character)
		end
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(stepMatches)
		if not ok then
			warn(Tech.LogPrefix .. " pas des matchs : " .. tostring(err))
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Pvp.Discs.PollInterval)
			local ok, err = pcall(poll)
			if not ok then
				warn(Tech.LogPrefix .. " relevé : " .. tostring(err))
			end
			local okTraining, errTraining = pcall(stepTraining)
			if not okTraining then
				warn(Tech.LogPrefix .. " training : " .. tostring(errTraining))
			end
		end
	end)
end

return MatchService
