--!strict
-- FighterService : combattants, capacités et ultimes côté serveur (FON-CHR-001 à 003, FON-ULT-001 ; T-010).
-- La logique est dans Shared/Fighters (Registry, Runtime, Rules, Shapes : pure, testée sous Lune). Ce service
-- fournit le monde Roblox (positions, sol, obstacles, ligne de vue, déplacements scriptés), les Remotes et la
-- diffusion des événements. TOUS les dégâts passent par CombatApi.applyHit (contrat T-009), via Runtime.
-- Remotes possédés : AbilityCast, UltimateCast, FighterSelect (payloads déjà validés par Net/Guard : type,
-- bornes, débit). Le serveur revalide ensuite slot, sol, direction (Runtime), état, cooldown et jauge (CombatApi),
-- portées, cônes, zones et obstacles avec ses propres positions. Le point visé n'est qu'une préférence, borné.
-- Émet : IntentResult (refus), CombatEvent { type = Tech.EventKind, event, source, castId, slot, ... }.
-- Attributs posés sur le Player : UB_FighterId (combattant équipé), UB_FighterSwapReadyAt (RG-CHR-03).
-- API pour T-011 : FighterService.inCinematic(player) -> boolean (A4) ; FighterService.clearFor(player)
-- (début de round RG-PVP-01, à appeler avec CombatApi.resetCombatant) ; FighterService.fighterOf(player).
-- Ancrage : uniquement par le module Pin (motif FighterPin, compté ; propriété réseau rendue au désancrage final).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any
local FightersFolder = Shared:WaitForChild("Fighters")
local Registry = require(FightersFolder:WaitForChild("Registry")) :: any
local Runtime = require(FightersFolder:WaitForChild("Runtime")) :: any

local Services = script.Parent.Parent
local CombatApi = require(Services:WaitForChild("Combat"):WaitForChild("CombatApi")) :: any
local ProfileService = require(Services:WaitForChild("Profile"):WaitForChild("ProfileService")) :: any
local Pin = require(script.Parent:WaitForChild("Pin")) :: any

local Fighters = Config.Fighters
local Tech = Fighters.Tech

local FighterService = {}

local runtime: any = nil

-- Combattants : Player (son personnage) ou Model d'un mannequin (même convention que CombatService).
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

local function toVector3(p: any): Vector3
	return Vector3.new(p.X, p.Y, p.Z)
end

local function combatants(): { any }
	local list = {}
	if not CombatApi.isReady() then
		return list
	end
	for _, player in Players:GetPlayers() do
		if CombatApi.getState(player) ~= nil then
			table.insert(list, player)
		end
	end
	for _, model in CollectionService:GetTagged(Tech.DummyTag) do
		if CombatApi.getState(model) ~= nil then
			table.insert(list, model)
		end
	end
	return list
end

-- Géométrie statique seulement : les personnages et mannequins sont exclus des rayons.
local function excludeParams(): RaycastParams
	local list = {}
	for _, key in combatants() do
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

-- Destinataires : même match, sinon à moins de FxRange (comme CombatService).
local function recipients(key: any): { Player }
	local matchId = if typeof(key) == "Instance" then key:GetAttribute(Tech.MatchIdAttribute) else nil
	local root = rootOf(key)
	local list = {}
	for _, player in Players:GetPlayers() do
		if matchId ~= nil then
			if player:GetAttribute(Tech.MatchIdAttribute) == matchId then
				table.insert(list, player)
			end
		else
			local other = rootOf(player)
			if root and other and (other.Position - root.Position).Magnitude <= Tech.FxRange then
				table.insert(list, player)
			end
		end
	end
	return list
end

-- Données diffusées : vecteurs -> Vector3, combattants -> leur Model ; le reste (nombres, textes) tel quel.
local function encode(value: any): any
	if typeof(value) == "Instance" then
		return characterOf(value)
	end
	if type(value) == "table" then
		if type(value.X) == "number" and type(value.Y) == "number" and type(value.Z) == "number" then
			return toVector3(value)
		end
		return nil -- tables internes (activations) : jamais diffusées
	end
	return value
end

local function emit(key: any, event: string, data: { [string]: any })
	local payload: { [string]: any } = {}
	for field, value in data do
		payload[field] = encode(value)
	end
	payload.type = Tech.EventKind
	payload.event = event
	payload.source = characterOf(key)
	payload.serverTime = workspace:GetServerTimeNow()
	NetServer.fireList("CombatEvent", recipients(key), payload)
end

local function buildWorld(): any
	return {
		combatants = combatants,
		position = function(key)
			local root = rootOf(key)
			return if root then root.Position else nil
		end,
		look = function(key)
			local root = rootOf(key)
			return if root then root.CFrame.LookVector else nil
		end,
		fighterId = function(key)
			local id = if typeof(key) == "Instance" then key:GetAttribute(Tech.FighterIdAttribute) else nil
			return if type(id) == "string" then id else nil
		end,
		grounded = function(key)
			local humanoid = humanoidOf(key)
			return humanoid == nil or humanoid.FloorMaterial ~= Enum.Material.Air
		end,
		obstacle = function(from, to)
			local origin = toVector3(from)
			local delta = toVector3(to) - origin
			if delta.Magnitude <= 0 then
				return nil
			end
			local hit = workspace:Raycast(origin, delta, excludeParams())
			return if hit then (hit.Position - origin).Magnitude else nil
		end,
		lineOfSight = function(from, key)
			local root = rootOf(key)
			if root == nil then
				return false
			end
			local origin = toVector3(from)
			return workspace:Raycast(origin, root.Position - origin, excludeParams()) == nil
		end,
		groundBelow = function(pos, maxDrop)
			-- Pieds de la racine (pos − RootHeightAboveGround), sondés de GroundProbeUp au-dessus à maxDrop dessous.
			local feet = toVector3(pos) - Vector3.yAxis * Tech.RootHeightAboveGround
			local origin = feet + Vector3.yAxis * Tech.GroundProbeUp
			local hit = workspace:Raycast(origin, -Vector3.yAxis * (Tech.GroundProbeUp + maxDrop), excludeParams())
			return if hit then hit.Position.Y else nil
		end,
		moveTo = function(key, pos, look)
			local character = characterOf(key)
			local root = rootOf(key)
			if character == nil or root == nil then
				return
			end
			local p = toVector3(pos)
			local facing = if look then Vector3.new(look.X, 0, look.Z) else root.CFrame.LookVector
			if facing.Magnitude <= 0 then
				facing = root.CFrame.LookVector
			end
			character:PivotTo(CFrame.lookAt(p, p + facing.Unit))
		end,
		-- S-04 / S-03 : une demande par action, comptée par Pin (désancrage et propriété réseau à la dernière).
		setPinned = function(key, pinned)
			if pinned then
				Pin.acquire(key, Pin.Reasons.FighterPin)
			else
				Pin.release(key, Pin.Reasons.FighterPin)
			end
		end,
		emit = emit,
		log = warn,
	}
end

local function refuse(player: Player, remote: string, seq: number?, reason: string?)
	NetServer.fire("IntentResult", player, { remote = remote, seq = seq, reason = reason or "refused" })
end

local function onAbility(player: Player, payload: any)
	local slotName = Fighters.SlotNames[payload.slot]
	if runtime == nil or not CombatApi.isReady() or slotName == nil then
		refuse(player, "AbilityCast", payload.seq, Tech.Refusals.NotReady)
		return
	end
	local ok, reason = runtime:cast(player, slotName, { aim = payload.aim, point = payload.point, seq = payload.seq })
	if not ok then
		refuse(player, "AbilityCast", payload.seq, reason)
	end
end

local function onUltimate(player: Player, payload: any)
	if runtime == nil or not CombatApi.isReady() then
		refuse(player, "UltimateCast", payload.seq, Tech.Refusals.NotReady)
		return
	end
	local ok, reason = runtime:cast(player, Fighters.UltimateSlotName, { aim = payload.aim, seq = payload.seq })
	if not ok then
		refuse(player, "UltimateCast", payload.seq, reason)
	end
end

local function equip(player: Player, id: string)
	player:SetAttribute(Tech.FighterIdAttribute, id)
end

-- RG-CHR-03 : hub (ou Training), hors file et hors match, au plus une fois par ChangeCooldown ; RG-CHR-02.
local function onSelect(player: Player, payload: any)
	local now = workspace:GetServerTimeNow()
	local matchId = player:GetAttribute(Tech.MatchIdAttribute)
	local readyAt = player:GetAttribute(Tech.SwapReadyAtAttribute)
	local context = player:GetAttribute(Tech.ContextAttribute)
	local ok, reason = Registry.canSelect({
		requested = payload.fighterId,
		current = player:GetAttribute(Tech.FighterIdAttribute),
		now = now,
		readyAt = if type(readyAt) == "number" then readyAt else nil,
		context = if type(context) == "string" then context else nil,
		inMatch = type(matchId) == "string" and matchId ~= "",
	}, Fighters)
	if ok and CombatApi.isReady() then
		local state = CombatApi.getState(player)
		if state ~= nil and state ~= "Neutral" then
			ok, reason = false, Tech.Refusals.NotReady -- pas de changement en pleine action
		end
	end
	if not ok then
		refuse(player, "FighterSelect", nil, reason)
		return
	end
	if runtime then
		runtime:clearFor(player)
	end
	player:SetAttribute(Tech.SwapReadyAtAttribute, now + Fighters.ChangeCooldown)
	equip(player, payload.fighterId)
	ProfileService.update(player, function(profile)
		profile.fighters.equipped = payload.fighterId
		return true
	end)
end

-- Combattant au chargement du profil : l'équipé s'il est jouable, sinon le défaut (CA-CHR-001-2).
local function onProfileReady(player: Player, profile: any)
	local stored = if profile and profile.fighters then profile.fighters.equipped else nil
	local id = Registry.resolve(stored, Fighters)
	equip(player, id)
	if stored ~= id then
		ProfileService.update(player, function(draft)
			draft.fighters.equipped = id
			return true
		end)
	end
end

-- Combattant en cinématique d'ultime : la fin de round attend (FON-ULT-001 A4, T-011).
function FighterService.inCinematic(player: any): boolean
	return runtime ~= nil and runtime:inCinematic(player)
end

-- Début de round (RG-PVP-01) : capacités coupées, orbes et marquages supprimés ; jauge conservée.
function FighterService.clearFor(player: any)
	if runtime then
		runtime:clearFor(player)
	end
end

function FighterService.fighterOf(player: Player): string
	return Registry.resolve(player:GetAttribute(Tech.FighterIdAttribute), Fighters)
end

function FighterService.Init(_self: any)
	local ok, errors = Registry.validateAll(Fighters)
	if not ok then
		for _, message in errors do
			warn("[Fighters] configuration refusée : " .. message)
		end
	end
	NetServer.on("AbilityCast", onAbility)
	NetServer.on("UltimateCast", onUltimate)
	NetServer.on("FighterSelect", onSelect)
end

function FighterService.Start(_self: any)
	local waited = 0
	while not CombatApi.isReady() and waited < Tech.CombatApiWait do
		waited += task.wait()
	end
	if not CombatApi.isReady() then
		warn("[Fighters] CombatApi indisponible : capacités désactivées")
		return
	end
	runtime = Runtime.new({ api = CombatApi, world = buildWorld(), config = Fighters })

	local default = Registry.resolve(nil, Fighters)
	local function onPlayer(player: Player)
		if player:GetAttribute(Tech.FighterIdAttribute) == nil then
			equip(player, default)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	ProfileService.onReady(onProfileReady)

	-- Un pas par frame, après les connexions de CombatService. Départ d'un joueur (E1) : le Runtime constate
	-- l'état nil au pas suivant, termine la cinématique et retire ses orbes (DespawnOnCasterDeath).
	-- S-06 : chaque action et chaque effet est isolé dans Runtime.step ; ce pcall externe couvre le reste du pas
	-- (horloge, purge) et journalise au plus une fois par StepErrorLogInterval une même erreur répétée.
	local lastError, lastErrorAt = nil, -math.huge
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(runtime.step, runtime)
		if not ok then
			local message = tostring(err)
			local now = os.clock()
			if message ~= lastError or now - lastErrorAt >= Tech.StepErrorLogInterval then
				lastError, lastErrorAt = message, now
				warn("[Fighters] erreur du pas serveur : " .. message)
			end
		end
	end)
end

return FighterService
