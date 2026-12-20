--!strict
-- CombatService : adaptateur Roblox du combat de base (FON-CBT-001 à 008, FON-CBT-010 ; architecture-v1.md §3).
-- La logique est dans Shared/Combat/Session (pure, testée sous Lune) ; ce service fournit le monde (positions,
-- ligne de vue, sol, match), les Remotes, la réplication (attributs, Humanoid.Health), les déplacements forcés
-- (knockback, libération, recul de garde, impact de mur) et la diffusion des effets. Publie CombatApi.
-- Remotes possédés : CombatM1, CombatHeavy, CombatBlock, CombatHitClaim. Émet : IntentResult, CombatEvent, CombatFx.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatFolder = Shared:WaitForChild("Combat")
local Config = require(Shared:WaitForChild("Config")) :: any
local FighterState = require(Shared:WaitForChild("FighterState")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any
local Session = require(CombatFolder:WaitForChild("Session")) :: any

local CombatApi = require(script.Parent:WaitForChild("CombatApi")) :: any

local Combat = Config.Combat
local DashConfig = Config.Dash
local Fighters = Config.Fighters
local T = Combat.Tech

local CombatService = {}

local session: any = nil
local baseMovement: { [Humanoid]: { walk: number, jump: number } } = {}
local connections: { [any]: { RBXScriptConnection } } = {}

local LOCKED_MOVEMENT = { Stunned = true, Ragdoll = true, GettingUp = true, Cinematic = true, Dead = true }

-- Combattants : Player (son personnage) ou Model d'un mannequin.
local function characterOf(key: any): Model?
	if typeof(key) ~= "Instance" then
		return nil
	end
	if key:IsA("Player") then
		return key.Character
	end
	return if key:IsA("Model") then key else nil
end

local function rootOf(key: any): BasePart?
	local character = characterOf(key)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function humanoidOf(key: any): Humanoid?
	local character = characterOf(key)
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- Instance reçue (Player, personnage, mannequin) -> clé de combattant enregistrée, ou nil.
local function keyOf(value: any): any
	if typeof(value) ~= "Instance" or session == nil then
		return nil
	end
	if value:IsA("Player") then
		return if session:get(value) then value else nil
	end
	if value:IsA("Model") then
		local player = Players:GetPlayerFromCharacter(value)
		if player and session:get(player) then
			return player
		end
		return if session:get(value) then value else nil
	end
	return nil
end

local function excludeParams(): RaycastParams
	local list = {}
	for _, key in session.order do
		local character = characterOf(key)
		if character then
			table.insert(list, character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = list
	return params
end

local function fighterIdOf(key: any): string
	local id = if typeof(key) == "Instance" then key:GetAttribute(T.FighterIdAttribute) else nil
	return if type(id) == "string" and Fighters.Roster[id] then id else Fighters.DefaultFighterId
end

local function fighterOptions(key: any, isDummy: boolean): any
	local id = fighterIdOf(key)
	local kit = Fighters.Kits[id]
	return {
		isDummy = isDummy,
		m1Multiplier = Fighters.Roster[id].M1DamageMultiplier,
		fighterDash = kit and kit.Dash,
	}
end

-- Joueurs destinataires des effets : même match, sinon à moins de FxRange (S-13).
local function recipients(key: any): { Player }
	local matchId = if typeof(key) == "Instance" then key:GetAttribute(T.MatchIdAttribute) else nil
	local root = rootOf(key)
	local list = {}
	for _, player in Players:GetPlayers() do
		if matchId ~= nil then
			if player:GetAttribute(T.MatchIdAttribute) == matchId then
				table.insert(list, player)
			end
		else
			local other = rootOf(player)
			if root and other and (other.Position - root.Position).Magnitude <= T.FxRange then
				table.insert(list, player)
			end
		end
	end
	return list
end

local function refuse(player: Player, remote: string, seq: number?, reason: string?)
	NetServer.fire("IntentResult", player, { remote = remote, seq = seq, reason = reason or "refused" })
end

-- Vitesse et saut selon l'état (10.0.3 colonne « Bouger ») ; ragdoll = PlatformStand.
local function applyMovement(key: any, state: string)
	local humanoid = humanoidOf(key)
	if humanoid == nil then
		return
	end
	local base = baseMovement[humanoid]
	if base == nil then
		base = { walk = humanoid.WalkSpeed, jump = humanoid.JumpHeight }
		baseMovement[humanoid] = base
	end
	local move = FighterState.permission(state, "Move")
	if state == "Blocking" then
		humanoid.WalkSpeed = Combat.Movement.GuardWalkSpeed
	elseif move == false or move == "scriptedStep" then
		humanoid.WalkSpeed = 0
	else
		humanoid.WalkSpeed = base.walk
	end
	humanoid.JumpHeight = if LOCKED_MOVEMENT[state] then 0 else base.jump
	humanoid.PlatformStand = state == "Ragdoll"
end

local function onChanged(key: any, field: string, value: any)
	if typeof(key) ~= "Instance" then
		return
	end
	if field == "State" then
		key:SetAttribute(T.StateAttribute, value)
		applyMovement(key, value)
	elseif field == "Hp" then
		local humanoid = humanoidOf(key)
		if humanoid then
			humanoid.Health = value
		end
	elseif field == "Guard" then
		key:SetAttribute(T.GuardAttribute, value)
	elseif field == "Awakening" then
		key:SetAttribute(T.AwakeningAttribute, value)
	elseif field == "DashLockEnd" then
		key:SetAttribute(DashConfig.Tech.LockAttribute, value)
	elseif field == "AirDashUsed" then
		key:SetAttribute(DashConfig.Tech.AirDashAttribute, value)
	elseif string.sub(field, 1, #"Cooldown:") == "Cooldown:" then
		key:SetAttribute(T.CooldownAttributePrefix .. string.sub(field, #"Cooldown:" + 1), value)
	end
end

-- Déplacement forcé (§3.5 règles 2 et 3, RG-CBT-18) : LinearVelocity horizontale posée par le serveur
-- (simulée par le propriétaire réseau), arrêt devant un mur, contrôle de position à la fin (RG-CBT-10).
local function runMotion(key: any, motion: any)
	local root = rootOf(key)
	local dir = motion.direction
	if root == nil or dir == nil or not (motion.duration > 0) or not (motion.distance > 0) then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude <= 0 then
		return
	end
	flat = flat.Unit
	local speed = motion.distance / motion.duration
	local travel = motion.distance
	local hitWall = false
	local cast = workspace:Spherecast(
		root.Position,
		Combat.Reactions.KnockbackProbeRadius,
		flat * motion.distance,
		excludeParams()
	)
	if cast then
		travel = math.max(0, cast.Distance)
		hitWall = true
	end
	local duration = travel / speed
	local start = root.Position
	local expected = start + flat * travel

	local old = root:FindFirstChild(T.MoverName)
	if old then
		old:Destroy()
	end
	if travel > T.WallCraterMinDistance then
		local attachment = Instance.new("Attachment")
		attachment.Name = T.MoverName
		local mover = Instance.new("LinearVelocity")
		mover.Attachment0 = attachment
		mover.RelativeTo = Enum.ActuatorRelativeTo.World
		mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		mover.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
		mover.VectorVelocity = flat * speed
		mover.Parent = attachment
		attachment.Parent = root
		if motion.launchHeight then
			local up = motion.launchHeight * T.KnockbackLaunchFactor / motion.duration
			root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, up, root.AssemblyLinearVelocity.Z)
		end
		task.delay(duration, function()
			attachment:Destroy()
		end)
	end
	if hitWall and motion.kind == "Knockback" and motion.knockbackId then
		task.delay(duration, function()
			if session:get(key) then
				session:wallImpact(motion.attackerKey, key, motion.knockbackId)
			end
		end)
	end
	task.delay(duration + T.MotionEndGrace, function()
		local now = rootOf(key)
		if now == nil then
			return
		end
		local delta = Vector3.new(now.Position.X - expected.X, 0, now.Position.Z - expected.Z)
		if delta.Magnitude > Combat.Reactions.KnockbackServerCorrection then
			local character = characterOf(key)
			if character then
				local rotation = now.CFrame - now.CFrame.Position
				character:PivotTo(CFrame.new(expected.X, now.Position.Y, expected.Z) * rotation)
			end
		end
	end)
	NetServer.fireList("CombatEvent", recipients(key), {
		type = "Motion",
		kind = motion.kind,
		target = characterOf(key),
		finalPosition = expected,
		duration = duration,
	})
end

local function fxFor(kind: string, key: any): string?
	local entry = Combat.Fx[kind]
	if entry == nil or entry.Vfx == nil then
		return nil
	end
	if string.find(entry.Vfx, "%s", 1, true) then
		return string.format(entry.Vfx, fighterIdOf(key))
	end
	return entry.Vfx
end

local function onFx(key: any, kind: string, data: any)
	local character = characterOf(key)
	local list = recipients(key)
	if kind == "AttackStarted" or kind == "DashStarted" then
		NetServer.fireList("CombatEvent", list, {
			type = kind,
			source = character,
			kind = data.kind,
			step = data.step,
			seq = data.seq,
			momentum = data.momentum,
			aerial = data.aerial,
			fighterId = fighterIdOf(key),
		})
		return
	end
	if kind == "DashEnded" then
		return
	end
	local source = if data.source ~= nil then characterOf(data.source) else nil
	local position = data.position
	if kind ~= "HeavyCharge" and kind ~= "Release" then
		NetServer.fireList("CombatEvent", list, {
			type = "Impact",
			kind = kind,
			source = source,
			target = character,
			hitStop = data.hitStop,
			fromFront = data.fromFront,
			final = data.final,
		})
	end
	NetServer.fireList("CombatFx", list, {
		kind = kind,
		source = if kind == "HeavyCharge" then character else source,
		target = character,
		position = if position then Vector3.new(position.X, position.Y, position.Z) else nil,
		fxId = fxFor(kind, key),
		fighterId = fighterIdOf(key),
	})
end

local function disconnect(key: any)
	for _, connection in connections[key] or {} do
		connection:Disconnect()
	end
	connections[key] = nil
end

local function track(key: any, connection: RBXScriptConnection)
	local list = connections[key] or {}
	table.insert(list, connection)
	connections[key] = list
end

-- Prépare un personnage : PV serveur, pas de régénération (10.4.1), mort physique = KO environnemental.
local function prepareCharacter(key: any, character: Model, isDummy: boolean)
	local humanoid = character:WaitForChild("Humanoid", T.CharacterPartWait) :: Humanoid?
	if humanoid == nil then
		return
	end
	local regen = character:FindFirstChild("Health")
	if regen and regen:IsA("Script") then
		regen:Destroy()
	end
	humanoid.MaxHealth = Combat.Health.Max
	humanoid.Health = Combat.Health.Max
	if isDummy then
		humanoid.BreakJointsOnDeath = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end
	track(
		key,
		humanoid.Died:Connect(function()
			if session:get(key) then
				session:environmentalKO(key)
			end
		end)
	)
end

local function addPlayerCharacter(player: Player, character: Model)
	if session:get(player) then
		session:reset(player, true)
		local f = session:get(player)
		local opts = fighterOptions(player, false)
		f.m1Multiplier = opts.m1Multiplier
		f.fighterDash = opts.fighterDash
	else
		session:add(player, fighterOptions(player, false))
	end
	disconnect(player)
	track(
		player,
		player:GetAttributeChangedSignal(T.FighterIdAttribute):Connect(function()
			local f = session:get(player)
			if f then
				local opts = fighterOptions(player, false)
				f.m1Multiplier = opts.m1Multiplier
				f.fighterDash = opts.fighterDash
			end
		end)
	)
	prepareCharacter(player, character, false)
end

local function addDummy(model: Instance)
	if not model:IsA("Model") then
		return
	end
	session:add(model, fighterOptions(model, true))
	prepareCharacter(model, model, true)
end

local function removeKey(key: any)
	disconnect(key)
	if session:get(key) then
		session:remove(key)
	end
end

-- Implémentation attachée à CombatApi (contrat T-009).
local function buildImplementation(): any
	local impl = {}
	function impl.applyHit(attacker: any, target: any, spec: any): any
		local attackerKey = if attacker ~= nil then keyOf(attacker) else nil
		local targetKey = keyOf(target)
		if targetKey == nil then
			return session:applyHit(nil, {}, spec) -- résultat « ignored » (cible inconnue)
		end
		return session:applyHit(attackerKey, targetKey, spec)
	end
	function impl.setCombatEnabled(player: any, enabled: boolean)
		local key = keyOf(player)
		if key then
			session:setEnabled(key, enabled)
		end
	end
	function impl.resetCombatant(player: any, opts: any)
		local key = keyOf(player)
		if key == nil then
			return
		end
		local root = rootOf(key)
		local mover = root and root:FindFirstChild(T.MoverName)
		if mover then
			mover:Destroy()
		end
		local resetAwakening = type(opts) == "table" and opts.resetAwakening == true
		session:reset(key, not resetAwakening)
	end
	function impl.canAct(player: any, action: string): (boolean, string?)
		local key = keyOf(player)
		if key == nil then
			return false, "unknown"
		end
		return session:canAct(key, action)
	end
	function impl.startAction(player: any, spec: any): (boolean, string?, any)
		local key = keyOf(player)
		if key == nil then
			return false, "unknown", nil
		end
		return session:startAction(key, spec)
	end
	function impl.endAction(player: any, interrupted: boolean)
		local key = keyOf(player)
		if key then
			session:endAction(key, interrupted)
		end
	end
	function impl.setCinematic(player: any, active: boolean, partner: any, exitState: string?)
		local key = keyOf(player)
		if key then
			session:setCinematic(key, active, keyOf(partner), exitState)
		end
	end
	function impl.getState(player: any): string?
		local f = session:get(keyOf(player))
		return if f then f.state else nil
	end
	function impl.getAwakening(player: any): number
		local f = session:get(keyOf(player))
		return if f then f.awakening else 0
	end
	function impl.setAwakening(player: any, value: number)
		local key = keyOf(player)
		if key and type(value) == "number" and value == value then
			session:setAwakening(key, value)
		end
	end
	function impl.setBackstab(player: any, untilT: number, multiplier: number)
		local key = keyOf(player)
		if key then
			session:setBackstab(key, untilT, multiplier)
		end
	end
	function impl.setInvulnerable(player: any, untilT: number)
		local key = keyOf(player)
		if key then
			session:setInvulnerable(key, untilT)
		end
	end
	function impl.isTarget(attacker: any, target: any): boolean
		local a, t = keyOf(attacker), keyOf(target)
		return a ~= nil and t ~= nil and session:isTarget(a, t)
	end
	function impl.getJournal(matchId: string?): { any }
		return session:getJournal(matchId)
	end
	function impl.intentDash(player: any, claim: any): (boolean, string?, any)
		local key = keyOf(player)
		if key == nil then
			return false, "unknown", nil
		end
		claim.targetKey = keyOf(claim.target)
		return session:intentDash(key, claim)
	end
	function impl.reportDashEnd(player: any, displacement: number, plannedDistance: number): boolean
		local key = keyOf(player)
		return key == nil or session:reportDashEnd(key, displacement, plannedDistance)
	end
	function impl.land(player: any)
		local key = keyOf(player)
		if key then
			session:land(key)
		end
	end
	return impl
end

function CombatService.Init(_self: any)
	session = Session.new({
		now = function()
			return workspace:GetServerTimeNow()
		end,
		position = function(key)
			local root = rootOf(key)
			return if root then root.Position else nil
		end,
		look = function(key)
			local root = rootOf(key)
			return if root then root.CFrame.LookVector else nil
		end,
		info = function(key)
			if typeof(key) ~= "Instance" then
				return {}
			end
			local matchId = key:GetAttribute(T.MatchIdAttribute)
			return {
				userId = if key:IsA("Player") then key.UserId else nil,
				matchId = if type(matchId) == "string" and matchId ~= "" then matchId else nil,
			}
		end,
		lineOfSight = function(from, key)
			local root = rootOf(key)
			if root == nil then
				return false
			end
			local origin = Vector3.new(from.X, from.Y, from.Z)
			return workspace:Raycast(origin, root.Position - origin, excludeParams()) == nil
		end,
		grounded = function(key)
			local humanoid = humanoidOf(key)
			return humanoid == nil or humanoid.FloorMaterial ~= Enum.Material.Air
		end,
		log = warn,
	})

	session.Changed:Connect(onChanged)
	session.Motion:Connect(runMotion)
	session.Fx:Connect(onFx)
	session.KO:Connect(function(victim, killer, assists)
		CombatApi.KO:Fire(victim, killer, assists)
		if typeof(victim) == "Instance" and victim:IsA("Model") then
			task.delay(T.DummyResetDelay, function()
				if session:get(victim) then
					session:reset(victim, false)
				end
			end)
		end
	end)
	session.DamageDealt:Connect(function(attacker, target, amount, info)
		CombatApi.DamageDealt:Fire(attacker, target, amount, info)
	end)
	session.Parried:Connect(function(defender, attacker)
		CombatApi.Parried:Fire(defender, attacker)
	end)
	session.Suspicion:Connect(function(key, category, points, reason)
		CombatApi.Suspicion:Fire(key, category, points, reason)
	end)
	CombatApi._bind(buildImplementation())

	-- Intentions (payloads déjà validés par Net/Guard : types, bornes, débit). Le serveur revalide l'état.
	NetServer.on("CombatM1", function(player: Player, payload: any)
		local ok, reason = session:intentM1(player, payload.seq)
		if not ok then
			refuse(player, "CombatM1", payload.seq, reason)
		end
	end)
	NetServer.on("CombatHeavy", function(player: Player, payload: any)
		local ok, reason = session:intentHeavy(player, payload.seq)
		if not ok then
			refuse(player, "CombatHeavy", payload.seq, reason)
		end
	end)
	NetServer.on("CombatBlock", function(player: Player, payload: any)
		local latency = player:GetNetworkPing() * Combat.Parry.OneWayLatencyFactor
		local ok, reason = session:intentBlock(player, payload.active, latency)
		if not ok and payload.active then
			refuse(player, "CombatBlock", nil, reason)
		end
	end)
	NetServer.on("CombatHitClaim", function(player: Player, payload: any)
		local target = keyOf(payload.target)
		if target == nil then
			return
		end
		session:claimHit(player, payload.seq, target, player:GetNetworkPing())
	end)
end

function CombatService.Start(_self: any)
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			addPlayerCharacter(player, character)
		end)
		if player.Character then
			addPlayerCharacter(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(removeKey)

	CollectionService:GetInstanceAddedSignal(T.DummyTag):Connect(addDummy)
	CollectionService:GetInstanceRemovedSignal(T.DummyTag):Connect(removeKey)
	for _, model in CollectionService:GetTagged(T.DummyTag) do
		addDummy(model)
	end

	-- Pas de simulation (§10) : minuteurs, puis hitboxes actives. Les intentions arrivent entre deux pas.
	RunService.Heartbeat:Connect(function()
		session:step()
	end)
end

return CombatService
