--!strict
-- ProfileService : profil du joueur (FON-PRG-001, -004, -008 stockage ; RG-PRG-01 à 03 ; ENF-SEC-003).
-- SEUL module autorisé à appeler DataStoreService (architecture-v1.md §6). Logique pure : Shared/Profile.
-- API serveur : get(player), update(player, fn, opts?), isReady(player), onReady(callback).
-- Remotes possédés : SettingsUpdate, ProfileRequest. Émet : ProfileSync (vue en lecture seule, au seul propriétaire).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProfileFolder = Shared:WaitForChild("Profile")
local Config = require(Shared:WaitForChild("Config")) :: any
local NetServer = require(Shared:WaitForChild("Net"):WaitForChild("Server")) :: any
local MemoryStore = require(ProfileFolder:WaitForChild("MemoryStore")) :: any
local Sessions = require(ProfileFolder:WaitForChild("Sessions")) :: any
local Settings = require(ProfileFolder:WaitForChild("Settings")) :: any
local Tables = require(ProfileFolder:WaitForChild("Tables")) :: any
local View = require(ProfileFolder:WaitForChild("View")) :: any

local ProfileConfig = Config.Profile
local READY_ATTRIBUTE = "UB_ProfileReady" -- contrat alpha-ux.md §1.9
local PROBE_KEY = "__ub_probe"

-- Textes d'expulsion (docs/06-UX/strings.md §14, server.kick_data_unavailable), langue selon LocaleId (D-01).
local KICK_DATA_UNAVAILABLE = {
	en = "Data unavailable, please try again in a few minutes.",
	fr = "Données indisponibles, réessayez dans quelques minutes.",
}

export type UpdateOptions = { immediate: boolean? }
type ReadyCallback = (player: Player, profile: any) -> ()

local ProfileService = {}

local manager: any = nil
local memoryMode = false
local readyPlayers: { [Player]: any } = {}
local viewCache: { [Player]: any } = {}
local readyCallbacks: { ReadyCallback } = {}

local function log(message: string)
	warn(message)
end

local function kickMessage(player: Player): string
	local locale = string.lower(player.LocaleId)
	if string.sub(locale, 1, #"fr") == "fr" then
		return KICK_DATA_UNAVAILABLE.fr
	end
	return KICK_DATA_UNAVAILABLE.en
end

local function isInGame(player: Player): boolean
	return player.Parent == Players
end

-- Adaptateur DataStore : toutes les écritures par UpdateAsync (lecture-modification atomique).
local function makeDataStoreUpdate(store: GlobalDataStore)
	return function(key: string, userId: number, transform: (current: any) -> any)
		store:UpdateAsync(key, function(current: any)
			local nextValue = transform(current)
			if nextValue == nil then
				return nil
			end
			-- userIds : rattache la clé au joueur (demandes de suppression de données RGPD)
			if userId > 0 then
				return nextValue, { userId }
			end
			return nextValue
		end)
	end
end

local function hasWriteBudget(): boolean
	return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) >= 1
end

local function jobId(): string
	if game.JobId ~= "" then
		return game.JobId
	end
	return HttpService:GenerateGUID(false)
end

-- Studio sans accès aux API : stockage en mémoire et avertissement (aucun plantage).
-- En ligne, un DataStore indisponible fait échouer les lectures : expulsion sans écriture (E1).
local function resolveUpdate(): (any, boolean)
	local ok, storeOrErr = pcall(DataStoreService.GetDataStore, DataStoreService, ProfileConfig.DataStoreName)
	if ok and RunService:IsStudio() then
		local probeOk, probeErr = pcall(function()
			(storeOrErr :: GlobalDataStore):GetAsync(PROBE_KEY)
		end)
		if not probeOk then
			ok, storeOrErr = false, probeErr
		end
	end
	if ok then
		return makeDataStoreUpdate(storeOrErr :: GlobalDataStore), false
	end
	if RunService:IsStudio() then
		warn(
			"[Profile] DataStore inaccessible en Studio ("
				.. tostring(storeOrErr)
				.. ") : profils EN MÉMOIRE, rien n'est sauvegardé. Activer « Enable Studio Access to API Services »."
		)
		local memory = MemoryStore.new()
		return function(key: string, userId: number, transform: (current: any) -> any)
			memory:update(key, userId, transform)
		end,
			true
	end
	warn("[Profile] DataStore indisponible : " .. tostring(storeOrErr))
	return function()
		error("DataStore indisponible")
	end, false
end

local function onLost(userId: number, _reason: string)
	local player = Players:GetPlayerByUserId(userId)
	if player then
		readyPlayers[player] = nil
		viewCache[player] = nil
		player:Kick(kickMessage(player))
	end
end

local function markReady(player: Player, session: any)
	readyPlayers[player] = session
	viewCache[player] = nil
	player:SetAttribute(READY_ATTRIBUTE, true)
	NetServer.fire("ProfileSync", player, { full = true, profile = View.build(session.data) })
	local snapshot = ProfileService.get(player)
	for _, callback in readyCallbacks do
		task.spawn(callback, player, snapshot)
	end
end

local function loadPlayer(player: Player)
	local session, reason = manager:load(player.UserId, function()
		return isInGame(player)
	end)
	if session == nil then
		if reason ~= "left" and reason ~= "closing" and isInGame(player) then
			log(
				string.format(
					"[Profile] UserId %d : profil non chargé (%s), expulsion",
					player.UserId,
					tostring(reason)
				)
			)
			player:Kick(kickMessage(player))
		end
		return
	end
	if not isInGame(player) then
		manager:release(session)
		return
	end
	markReady(player, session)
end

local function unloadPlayer(player: Player)
	local session = readyPlayers[player]
	readyPlayers[player] = nil
	viewCache[player] = nil
	if session == nil then
		-- Chargement en cours : Sessions.load voit le départ (isActive) et libère le verrou.
		return
	end
	manager:release(session)
end

-- Vue gelée (lecture seule) du profil, ou nil si le profil n'est pas prêt. Aucune écriture possible.
function ProfileService.get(player: Player): any
	local session = readyPlayers[player]
	if session == nil or session.lost then
		return nil
	end
	local cached = viewCache[player]
	if cached == nil then
		cached = Tables.readOnlyCopy(session.data)
		viewCache[player] = cached
	end
	return cached
end

function ProfileService.isReady(player: Player): boolean
	local session = readyPlayers[player]
	return session ~= nil and not session.lost
end

-- Seule voie d'écriture du profil (RG-PRG-01). `fn(profile)` modifie un brouillon, sans céder ;
-- retourner false annule. Invariants vérifiés (RG-PRG-12). `opts.immediate` : sauvegarde immédiate
-- (achat, fin de match). Retourne (succès, motif d'échec).
function ProfileService.update(player: Player, fn: (profile: any) -> boolean?, opts: UpdateOptions?): (boolean, string?)
	local session = readyPlayers[player]
	if session == nil then
		return false, "not_ready"
	end
	local before = session.data
	local ok, why = manager:update(session, fn)
	if not ok then
		return false, why
	end
	viewCache[player] = nil
	local sections = View.changed(before, session.data)
	if sections ~= nil then
		NetServer.fire("ProfileSync", player, { full = false, sections = sections })
	end
	if opts and opts.immediate then
		task.spawn(function()
			manager:save(session)
		end)
	end
	return true, nil
end

-- Signal « profil prêt ». Appelé aussi pour les profils déjà prêts. Retourne une fonction de désabonnement.
function ProfileService.onReady(callback: ReadyCallback): () -> ()
	table.insert(readyCallbacks, callback)
	for player in readyPlayers do
		task.spawn(callback, player, ProfileService.get(player))
	end
	return function()
		local index = table.find(readyCallbacks, callback)
		if index then
			table.remove(readyCallbacks, index)
		end
	end
end

function ProfileService.isMemoryMode(): boolean
	return memoryMode
end

local function onSettingsUpdate(player: Player, payload: any)
	local valid = Settings.validate(payload.key, payload.value)
	if not valid then
		NetServer.fire("IntentResult", player, { remote = "SettingsUpdate", reason = "invalid_value" })
		return
	end
	local ok, why = ProfileService.update(player, function(profile)
		return Settings.apply(profile.settings, payload.key, payload.value)
	end)
	if not ok then
		NetServer.fire("IntentResult", player, { remote = "SettingsUpdate", reason = why or "rejected" })
	end
end

-- AN-01 : le client (re)demande sa vue complète, par exemple s'il a démarré après l'envoi de markReady.
-- Lecture seule ; profil pas encore prêt : rien à envoyer, markReady l'enverra.
local function onProfileRequest(player: Player, _payload: any)
	local session = readyPlayers[player]
	if session == nil or session.lost then
		return
	end
	NetServer.fire("ProfileSync", player, { full = true, profile = View.build(session.data) })
end

function ProfileService.Init()
	NetServer.on("SettingsUpdate", onSettingsUpdate)
	NetServer.on("ProfileRequest", onProfileRequest)
	game:BindToClose(function()
		if manager ~= nil then
			manager:closeAll()
		end
	end)
end

function ProfileService.Start()
	local update, isMemory = resolveUpdate()
	memoryMode = isMemory
	manager = Sessions.new({
		jobId = jobId(),
		update = update,
		now = os.time,
		wait = function(seconds: number?)
			task.wait(seconds)
		end,
		spawn = function(fn: () -> ())
			task.spawn(fn)
		end,
		log = log,
		onLost = onLost,
		hasWriteBudget = if isMemory then nil else hasWriteBudget,
	})

	Players.PlayerAdded:Connect(function(player)
		loadPlayer(player)
	end)
	Players.PlayerRemoving:Connect(unloadPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end

	-- Autosave : vérification toutes les MinWriteSpacing secondes (aucune clé ne peut être écrite plus souvent) ;
	-- chaque profil est écrit au plus toutes les AutosaveInterval secondes (WriteQueue.isAutosaveDue).
	while true do
		task.wait(ProfileConfig.MinWriteSpacing)
		-- AN-04 : une erreur ponctuelle ne doit pas arrêter l'autosave ni le rafraîchissement des verrous.
		local ok, err = pcall(manager.autosaveTick, manager)
		if not ok then
			log("[Profile] autosave en erreur : " .. tostring(err))
		end
	end
end

return ProfileService
