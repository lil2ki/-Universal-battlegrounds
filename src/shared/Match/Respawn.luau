--!strict
-- Match/Respawn : politique de réapparition des joueurs (S-07 ; décision AG-00 du 20/12/2026 sur T-011). Pur,
-- horloge injectée, testé sous Lune. Avec Players.CharacterAutoLoads = false, MatchService est le seul à appeler
-- LoadCharacter ; ce module décide QUAND, et garantit une seule demande à la fois par joueur.
--   * arrivée, début de round (mort lue avant resetCombatant), retour au hub : demande immédiate (request) ;
--   * mort hors match (hub, Training, file) : demande après Respawn.OutOfMatchDelay (onDied, puis due) ;
--   * mort en match : rien ici, le match décide (ResetRound du round suivant, ou retour au hub).
-- Une demande reste « en cours » jusqu'à ce que le nouveau personnage soit placé (done) ; un échec de
-- LoadCharacter (failed) programme un nouvel essai après le même délai.

export type Respawn = {
	request: (self: Respawn, userId: number) -> boolean,
	onDied: (self: Respawn, userId: number, inMatch: boolean, now: number) -> number?,
	due: (self: Respawn, now: number) -> { number },
	done: (self: Respawn, userId: number) -> (),
	failed: (self: Respawn, userId: number, now: number) -> (),
	isPending: (self: Respawn, userId: number) -> boolean,
	scheduledAt: (self: Respawn, userId: number) -> number?,
	forget: (self: Respawn, userId: number) -> (),
	_delay: number,
	_pending: { [number]: boolean },
	_dueAt: { [number]: number },
}

local Respawn = {}
Respawn.__index = Respawn

-- cfg = Config.Pvp.Respawn
function Respawn.new(cfg: { OutOfMatchDelay: number }): Respawn
	return setmetatable({ _delay = cfg.OutOfMatchDelay, _pending = {}, _dueAt = {} }, Respawn) :: any
end

-- Demande immédiate. Vrai si l'appelant doit lancer LoadCharacter maintenant ; faux si une demande est déjà en
-- cours (LoadCharacter n'est jamais lancé deux fois pour la même réapparition).
function Respawn.request(self: Respawn, userId: number): boolean
	if self._pending[userId] then
		return false
	end
	self._pending[userId] = true
	self._dueAt[userId] = nil
	return true
end

-- Mort constatée (Humanoid.Died). Hors match : réapparition programmée, renvoie l'échéance. En match, ou si une
-- réapparition est déjà en cours : rien (nil).
function Respawn.onDied(self: Respawn, userId: number, inMatch: boolean, now: number): number?
	if inMatch or self._pending[userId] then
		return nil
	end
	local at = now + self._delay
	self._dueAt[userId] = at
	return at
end

-- Échéances atteintes (triées) : chacune devient une demande en cours, LoadCharacter est à lancer.
function Respawn.due(self: Respawn, now: number): { number }
	local out = {}
	for userId, at in self._dueAt do
		if now >= at and not self._pending[userId] then
			table.insert(out, userId)
		end
	end
	table.sort(out)
	for _, userId in out do
		self._dueAt[userId] = nil
		self._pending[userId] = true
	end
	return out
end

-- Nouveau personnage placé (fin de CharacterAdded) : la demande est terminée.
function Respawn.done(self: Respawn, userId: number)
	self._pending[userId] = nil
end

-- LoadCharacter a échoué : nouvel essai après le délai hors match.
function Respawn.failed(self: Respawn, userId: number, now: number)
	self._pending[userId] = nil
	self._dueAt[userId] = now + self._delay
end

function Respawn.isPending(self: Respawn, userId: number): boolean
	return self._pending[userId] == true
end

function Respawn.scheduledAt(self: Respawn, userId: number): number?
	return self._dueAt[userId]
end

-- Départ du joueur : plus rien en cours ni programmé.
function Respawn.forget(self: Respawn, userId: number)
	self._pending[userId] = nil
	self._dueAt[userId] = nil
end

return Respawn
