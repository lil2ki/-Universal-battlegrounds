--!strict
-- Fighters/PinCounter : compteur d'épinglage PUR, par personnage et par motif (T-010 S-04 ; décision AG-00 du
-- 20/12/2026). Utilisé par le module serveur Services/Fighters/Pin (seul point d'ancrage) et par les doublures
-- de test : même comportement sous Lune et en jeu.
-- Règles :
--   * chaque demande `acquire(key, motif)` ajoute 1 au compteur du motif ; `release(key, motif)` retire 1 ;
--   * un `release` sans demande en cours pour ce motif est ignoré (un motif ne libère jamais celui d'un autre) ;
--   * `apply(key, true)` n'est appelé qu'au passage du total de 0 à 1, et `apply(key, false)` qu'au retour à 0
--     (désancrage final, propriété réseau rendue par l'adaptateur serveur, S-03) ;
--   * un motif inconnu est une erreur de programmation (erreur levée, rien n'est compté) ;
--   * N-04 (revue AG-10 du 22/12/2026) : toute clé passe d'abord par `normalize` (facultatif), AVANT le compteur.
--     En jeu, Pin y convertit le Model du personnage d'un joueur en son Player : une demande faite avec le Model et
--     une autre avec le Player tiennent le même compteur, et la première libération ne désancre pas ;
--   * N-04 : `apply` renvoie true s'il a réellement agi (racine présente) ; `refresh` renvoie cette valeur.

local PinCounter = {}
PinCounter.__index = PinCounter

export type Options = {
	-- Effet réel (ancrage) aux seules transitions et à `refresh` ; true s'il a réellement agi (racine présente).
	apply: (key: any, pinned: boolean) -> boolean?,
	reasons: { [string]: string }, -- motifs connus (Config.Fighters.Tech.PinReasons)
	normalize: ((key: any) -> any)?, -- clé canonique d'un personnage (Model d'un joueur -> Player) ; identité sinon
}

local function identity(key: any): any
	return key
end

function PinCounter.new(opts: Options): any
	local known = {}
	for _, reason in opts.reasons do
		known[reason] = true
	end
	return setmetatable({
		apply = opts.apply,
		known = known,
		normalize = opts.normalize or identity,
		entries = {} :: { [any]: { total: number, byReason: { [string]: number } } },
	}, PinCounter)
end

local function checkReason(self: any, reason: string)
	if not self.known[reason] then
		error("[Pin] motif d'épinglage inconnu : " .. tostring(reason))
	end
end

-- Nouvelle demande d'épinglage. Retourne le total des demandes en cours pour ce personnage.
function PinCounter.acquire(self: any, key: any, reason: string): number
	checkReason(self, reason)
	key = self.normalize(key)
	local entry = self.entries[key]
	if entry == nil then
		entry = { total = 0, byReason = {} }
		self.entries[key] = entry
	end
	entry.byReason[reason] = (entry.byReason[reason] or 0) + 1
	entry.total += 1
	if entry.total == 1 then
		self.apply(key, true)
	end
	return entry.total
end

-- Fin d'une demande de ce motif. Retourne le total restant ; désancre au retour à 0.
function PinCounter.release(self: any, key: any, reason: string): number
	checkReason(self, reason)
	key = self.normalize(key)
	local entry = self.entries[key]
	local count = if entry then entry.byReason[reason] or 0 else 0
	if entry == nil or count <= 0 then
		return if entry then entry.total else 0
	end
	entry.byReason[reason] = if count > 1 then count - 1 else nil
	entry.total -= 1
	if entry.total <= 0 then
		self.entries[key] = nil
		self.apply(key, false)
		return 0
	end
	return entry.total
end

function PinCounter.isPinned(self: any, key: any): boolean
	return self.entries[self.normalize(key)] ~= nil
end

-- Nombre de demandes en cours, toutes raisons confondues ou pour un motif.
function PinCounter.count(self: any, key: any, reason: string?): number
	local entry = self.entries[self.normalize(key)]
	if entry == nil then
		return 0
	end
	if reason == nil then
		return entry.total
	end
	return entry.byReason[reason] or 0
end

-- Réapplique l'ancrage au personnage courant s'il reste des demandes (nouveau personnage, CharacterAdded).
-- Retourne true seulement si l'ancrage a réellement été réappliqué (demandes en cours ET racine présente, N-04).
function PinCounter.refresh(self: any, key: any): boolean
	key = self.normalize(key)
	if self.entries[key] == nil then
		return false
	end
	return self.apply(key, true) == true
end

-- Oublie toutes les demandes d'un personnage (départ du joueur) ; désancre s'il était épinglé.
function PinCounter.clear(self: any, key: any): boolean
	key = self.normalize(key)
	if self.entries[key] == nil then
		return false
	end
	self.entries[key] = nil
	self.apply(key, false)
	return true
end

return PinCounter
