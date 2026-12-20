--!strict
-- Profile/Sessions : sessions de profil verrouillées : chargement, modification atomique, sauvegarde,
-- autosave, libération, fermeture (FON-PRG-001, RG-PRG-01 à 03, ENF-SEC-003, architecture-v1.md §6).
-- Module pur : stockage (`update`, sémantique UpdateAsync), horloge, attente et tâches sont injectés.
-- ProfileService fournit l'adaptateur DataStore ; les tests Lune fournissent Profile/MemoryStore.

local Lock = require("./Lock")
local Migrations = require("./Migrations")
local ProfileConfig = require("../Config/Profile")
local Settings = require("./Settings")
local Tables = require("./Tables")
local Template = require("./Template")
local WriteQueue = require("./WriteQueue")

export type Transform = (current: any) -> any
export type UpdateFn = (key: string, userId: number, transform: Transform) -> ()

export type Deps = {
	jobId: string,
	update: UpdateFn,
	now: () -> number,
	wait: (seconds: number?) -> (),
	spawn: (fn: () -> ()) -> (),
	log: (message: string) -> (),
	onLost: ((userId: number, reason: string) -> ())?,
	hasWriteBudget: (() -> boolean)?,
	config: typeof(ProfileConfig)?,
	steps: { Migrations.Step }?,
}

export type Session = {
	userId: number,
	key: string,
	data: Template.Profile,
	isNew: boolean,
	version: number,
	savedVersion: number,
	lastWriteAt: number,
	lastAttemptAt: number,
	lockRefreshedAt: number,
	queue: WriteQueue.State,
	lastResult: boolean,
	lost: boolean,
	released: boolean,
}

-- Motifs d'échec du chargement : read_failed (E1), locked (A2), newer_schema, corrupt, migration_failed,
-- left (joueur parti pendant le chargement), closing (serveur en fermeture).
export type LoadFailure =
	"read_failed"
	| "locked"
	| "newer_schema"
	| "corrupt"
	| "migration_failed"
	| "left"
	| "closing"

export type Manager = typeof(setmetatable(
	{} :: {
		_deps: Deps,
		_config: typeof(ProfileConfig),
		_steps: { Migrations.Step },
		_sessions: { [number]: Session },
		_closing: boolean,
		_loading: number,
	},
	{} :: { __index: any }
))

local Sessions = {}
Sessions.__index = Sessions

function Sessions.new(deps: Deps): Manager
	local self = setmetatable({
		_deps = deps,
		_config = deps.config or ProfileConfig,
		_steps = deps.steps or Migrations.Steps,
		_sessions = {},
		_closing = false,
		_loading = 0,
	}, Sessions)
	return self :: any
end

function Sessions.keyFor(config: typeof(ProfileConfig), userId: number): string
	return config.KeyPrefix .. tostring(userId)
end

local function backoff(config: typeof(ProfileConfig), attempt: number): number
	local delays = config.WriteBackoff
	return delays[math.min(attempt, #delays)]
end

-- Décision de chargement prise DANS la transformation atomique (aucune attente, aucun effet externe).
-- Retourne (issue, nouvel enregistrement à écrire ou nil, nouveau profil, verrou décidé).
function Sessions.evaluateLoad(
	current: any,
	userId: number,
	jobId: string,
	now: number,
	config: typeof(ProfileConfig),
	steps: { Migrations.Step }
): (string, any, boolean, string?)
	if current == nil then
		return "acquired", { lock = Lock.new(jobId, now), data = Template.create(userId, now) }, true, "free"
	end
	if type(current) ~= "table" then
		return "corrupt", nil, false, nil
	end
	local decision = Lock.decide(current.lock, jobId, now, config.LockExpiry)
	if not Lock.canAcquire(decision) then
		return "busy", nil, false, decision
	end
	local data = current.data
	if data == nil then
		return "acquired", { lock = Lock.new(jobId, now), data = Template.create(userId, now) }, true, decision
	end
	if type(data) ~= "table" then
		return "corrupt", nil, false, decision
	end
	local version = data.schema
	if version == nil then
		version = 0 -- v0 : format antérieur au versionnage
	end
	if type(version) ~= "number" or version ~= version or version < 0 or version % 1 ~= 0 then
		return "corrupt", nil, false, decision
	end
	if version > config.SchemaVersion then
		-- Profil écrit par une version plus récente du jeu : ne jamais le rétrograder ni l'écraser.
		return "newer_schema", nil, false, decision
	end
	local ok, migrated = pcall(function()
		local result = Migrations.run(Tables.deepCopy(data), version, config.SchemaVersion, steps, userId, now)
		Template.reconcile(result, userId, now)
		Settings.sanitize(result.settings)
		return result
	end)
	if not ok then
		return "migration_failed", nil, false, decision
	end
	migrated.userId = userId
	migrated.lastLogin = now
	return "acquired", { lock = Lock.new(jobId, now), data = migrated }, false, decision
end

-- AN-05 : avant une requête, attend un crédit UpdateAsync (au plus `maxWait` s, par pas de LockRetryInterval).
-- Au-delà, la requête part quand même (file d'attente Roblox) : l'attente reste bornée. Rien en fermeture.
function Sessions._waitForBudget(self: Manager, maxWait: number)
	local deps = self._deps
	local hasBudget = deps.hasWriteBudget
	if hasBudget == nil or self._closing or hasBudget() then
		return
	end
	local start = deps.now()
	repeat
		deps.wait(self._config.LockRetryInterval)
	until self._closing or hasBudget() or deps.now() - start >= maxWait
end

-- Charge et verrouille le profil. `isActive` indique si le joueur est toujours présent.
-- Ne retourne une session que si le chargement a réussi (RG-PRG-02 : sinon, aucune écriture possible).
-- Les chargements en cours sont comptés : closeAll les attend (AN-02).
function Sessions.load(self: Manager, userId: number, isActive: () -> boolean): (Session?, LoadFailure?)
	self._loading += 1
	local ok, session, reason = pcall(Sessions._load, self, userId, isActive)
	self._loading -= 1
	if not ok then
		self._deps.log(string.format("[Profile] UserId %d : chargement en erreur : %s", userId, tostring(session)))
		return nil, "read_failed"
	end
	return session, reason
end

function Sessions._load(self: Manager, userId: number, isActive: () -> boolean): (Session?, LoadFailure?)
	local deps, config = self._deps, self._config
	local key = Sessions.keyFor(config, userId)

	-- Session précédente du même joueur encore en cours de libération dans ce serveur (reconnexion rapide).
	local waitStart = deps.now()
	while self._sessions[userId] ~= nil do
		if self._closing then
			return nil, "closing"
		end
		if deps.now() - waitStart >= config.LockWaitMax then
			return nil, "locked"
		end
		deps.wait(config.LockRetryInterval)
	end

	local lockStart = deps.now()
	local failures = 0
	while true do
		if self._closing then
			return nil, "closing"
		end
		if not isActive() then
			return nil, "left"
		end
		self:_waitForBudget(config.LockWaitMax)
		local t = deps.now()
		local outcome: string? = nil
		local committed: any = nil
		local isNew = false
		local decision: string? = nil
		local ok, err = pcall(deps.update, key, userId, function(current: any): any
			outcome, committed, isNew, decision =
				Sessions.evaluateLoad(current, userId, deps.jobId, t, config, self._steps)
			return committed
		end)

		if not ok or outcome == nil then
			failures += 1
			deps.log(
				string.format(
					"[Profile] lecture %s : échec %d/%d : %s",
					key,
					failures,
					config.ReadAttempts,
					tostring(err)
				)
			)
			if failures >= config.ReadAttempts then
				return nil, "read_failed"
			end
			deps.wait(backoff(config, failures))
		elseif outcome == "acquired" then
			if decision == "stale" then
				deps.log(string.format("[Profile] %s : verrou périmé repris", key))
			end
			local session: Session = {
				userId = userId,
				key = key,
				data = Tables.deepCopy(committed.data),
				isNew = isNew,
				version = 0,
				savedVersion = 0,
				lastWriteAt = t,
				lastAttemptAt = t,
				lockRefreshedAt = t,
				queue = WriteQueue.new(),
				lastResult = true,
				lost = false,
				released = false,
			}
			self._sessions[userId] = session
			if self._closing then
				-- AN-02 : fermeture commencée pendant l'UpdateAsync : libérer aussitôt, pas de verrou orphelin.
				self:release(session)
				return nil, "closing"
			end
			return session, nil
		elseif outcome == "busy" then
			if deps.now() - lockStart >= config.LockWaitMax then
				deps.log(string.format("[Profile] %s : verrou détenu par un autre serveur, abandon", key))
				return nil, "locked"
			end
			deps.wait(config.LockRetryInterval)
		else
			deps.log(string.format("[Profile] %s : chargement refusé (%s), aucune écriture", key, outcome))
			return nil, outcome :: any
		end
	end
end

function Sessions.get(self: Manager, userId: number): Session?
	return self._sessions[userId]
end

function Sessions.list(self: Manager): { Session }
	local result = {}
	for _, session in self._sessions do
		table.insert(result, session)
	end
	return result
end

function Sessions.isDirty(session: Session): boolean
	return session.version ~= session.savedVersion
end

-- Modification atomique : `fn` reçoit un brouillon (copie) ; il est validé puis appliqué en une fois.
-- `fn` ne doit pas céder (yield) : sinon la modification est refusée. Retourner false annule la modification.
function Sessions.update(
	self: Manager,
	session: Session,
	fn: (profile: Template.Profile) -> boolean?
): (boolean, string?)
	if session.lost or session.released or self._sessions[session.userId] ~= session then
		return false, "inactive"
	end
	local draft = Tables.deepCopy(session.data)
	local co = coroutine.create(fn)
	local ok, result = coroutine.resume(co, draft)
	if not ok then
		self._deps.log(string.format("[Profile] %s : modification en erreur : %s", session.key, tostring(result)))
		return false, "error"
	end
	if coroutine.status(co) ~= "dead" then
		self._deps.log(string.format("[Profile] %s : modification refusée (la fonction a cédé)", session.key))
		return false, "yielded"
	end
	if result == false then
		return false, "rejected"
	end
	-- AN-06 : l'identité et la version du profil ne se modifient pas par update.
	if draft.userId ~= session.data.userId or draft.schema ~= session.data.schema then
		return false, "invalid_identity"
	end
	local valid, why = Template.validate(draft)
	if not valid then
		return false, "invalid_" .. tostring(why)
	end
	session.data = draft
	session.version += 1
	return true, nil
end

-- Une écriture, avec réessais à délais croissants (E2). Vérifie le verrou dans la transformation atomique :
-- si un autre serveur le détient, aucune écriture et la session est perdue (expulsion).
function Sessions._write(self: Manager, session: Session, release: boolean): boolean
	local deps, config = self._deps, self._config
	local delays = config.WriteBackoff
	for attempt = 1, #delays + 1 do
		if attempt > 1 then
			deps.wait(delays[attempt - 1])
		end
		self:_waitForBudget(config.LockWaitMax)
		local snapshot = Tables.deepCopy(session.data)
		local snapshotVersion = session.version
		local t = deps.now()
		local outcome: string? = nil
		local ok, err = pcall(deps.update, session.key, session.userId, function(current: any): any
			if type(current) ~= "table" or not Lock.isOwned(current.lock, deps.jobId) then
				-- AN-03 : libération « écrite puis erreur » : la tentative précédente a déjà écrit cet instantané
				-- et retiré le verrou. Rien à réécrire, ce n'est pas une perte de verrou.
				if
					release
					and attempt > 1
					and type(current) == "table"
					and current.lock == nil
					and Tables.deepEqual(current.data, snapshot)
				then
					outcome = "written_before"
					return nil
				end
				outcome = "lost"
				return nil
			end
			outcome = "written"
			return { lock = if release then nil else Lock.new(deps.jobId, t), data = snapshot }
		end)
		session.lastAttemptAt = t
		if ok and (outcome == "written" or outcome == "written_before") then
			session.savedVersion = snapshotVersion
			session.lastWriteAt = deps.now()
			session.lockRefreshedAt = t
			return true
		elseif ok and outcome == "lost" then
			session.lost = true
			if self._sessions[session.userId] == session then
				self._sessions[session.userId] = nil
			end
			deps.log(string.format("[Profile] %s : verrou perdu, écriture annulée", session.key))
			local onLost = deps.onLost
			if onLost then
				deps.spawn(function()
					onLost(session.userId, "lost")
				end)
			end
			return false
		end
		deps.log(
			string.format(
				"[Profile] écriture %s : tentative %d/%d échouée : %s",
				session.key,
				attempt,
				#delays + 1,
				tostring(err or outcome)
			)
		)
	end
	return false
end

-- Sauvegarde (et libère le verrou si `release`). Les demandes concurrentes sont fusionnées par la file.
function Sessions.save(self: Manager, session: Session, release: boolean?): boolean
	local deps = self._deps
	if session.released or session.lost then
		return false
	end
	if not WriteQueue.request(session.queue, release == true) then
		while session.queue.writing do
			deps.wait()
		end
		return session.lastResult and (release ~= true or session.released)
	end
	local result = session.lastResult
	while not session.lost do
		local hasWork, releaseNow = WriteQueue.take(session.queue)
		if not hasWork then
			break
		end
		local delay = WriteQueue.spacingDelay(session.lastWriteAt, deps.now(), self._config.MinWriteSpacing)
		if delay > 0 then
			deps.wait(delay)
		end
		result = self:_write(session, releaseNow)
		session.lastResult = result
		if result and releaseNow then
			session.released = true
			break
		end
	end
	WriteQueue.finish(session.queue)
	return result
end

-- Départ du joueur : sauvegarde finale et libération du verrou, puis oubli de la session.
function Sessions.release(self: Manager, session: Session): boolean
	if session.released then
		-- Déjà libérée (PlayerRemoving et BindToClose sur la même session) : rien à réécrire.
		return session.lastResult
	end
	local ok = self:save(session, true)
	if not ok and not session.lost then
		self._deps.log(
			string.format("[Profile] %s : libération impossible, modifications non sauvegardées perdues", session.key)
		)
	end
	session.released = true
	if self._sessions[session.userId] == session then
		self._sessions[session.userId] = nil
	end
	return ok
end

-- Un passage de l'autosave : lance la sauvegarde des sessions dont l'échéance est atteinte.
-- Reporté si le budget de requêtes DataStore du serveur est épuisé. Retourne le nombre de sauvegardes lancées.
function Sessions.autosaveTick(self: Manager): number
	local deps, config = self._deps, self._config
	if self._closing then
		return 0
	end
	if deps.hasWriteBudget and not deps.hasWriteBudget() then
		deps.log("[Profile] autosave reporté : budget DataStore épuisé")
		return 0
	end
	local launched = 0
	local t = deps.now()
	for _, session in self:list() do
		local due = WriteQueue.isAutosaveDue({
			now = t,
			lastAttemptAt = session.lastAttemptAt,
			lockRefreshedAt = session.lockRefreshedAt,
			dirty = Sessions.isDirty(session),
		}, config)
		if due and not session.queue.writing then
			launched += 1
			deps.spawn(function()
				self:save(session)
			end)
		end
	end
	return launched
end

-- BindToClose : libère toutes les sessions en parallèle, attente bornée à CloseBudget.
-- Retourne true si toutes les sessions ont été traitées dans le délai.
function Sessions.closeAll(self: Manager): boolean
	local deps = self._deps
	self._closing = true
	local pending = 0
	for _, session in self:list() do
		pending += 1
		deps.spawn(function()
			-- AN-06 : une erreur ne doit pas bloquer l'attente jusqu'à CloseBudget.
			local ok, err = pcall(self.release, self, session)
			if not ok then
				deps.log(string.format("[Profile] %s : libération en erreur : %s", session.key, tostring(err)))
			end
			pending -= 1
		end)
	end
	local deadline = deps.now() + self._config.CloseBudget
	-- AN-02 : attendre aussi les chargements en cours (ils se libèrent d'eux-mêmes en voyant _closing).
	while (pending > 0 or self._loading > 0) and deps.now() < deadline do
		deps.wait()
	end
	if pending > 0 or self._loading > 0 then
		deps.log(
			string.format(
				"[Profile] fermeture : %d profil(s) non sauvegardé(s), %d chargement(s) en cours, dans le délai",
				pending,
				self._loading
			)
		)
	end
	return pending == 0 and self._loading == 0
end

return Sessions
