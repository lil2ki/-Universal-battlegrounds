--!strict
-- Profile/WriteQueue : file d'écriture d'un profil (une écriture à la fois, demandes fusionnées,
-- écart minimal entre deux écritures, échéance de l'autosave). Module pur (testé sous Lune).
-- Paramètres : Config.Profile (AutosaveInterval, MinWriteSpacing, LockExpiry).

export type State = {
	writing: boolean,
	requested: boolean,
	release: boolean,
}

export type AutosaveInput = {
	now: number,
	lastAttemptAt: number,
	lockRefreshedAt: number,
	dirty: boolean,
}

type Config = { AutosaveInterval: number, MinWriteSpacing: number, LockExpiry: number }

local WriteQueue = {}

function WriteQueue.new(): State
	return { writing = false, requested = false, release = false }
end

-- Enregistre une demande. Retourne true si l'appelant doit lancer la boucle d'écriture,
-- false si une écriture est déjà en cours (elle traitera la demande à la suite).
function WriteQueue.request(state: State, release: boolean): boolean
	state.requested = true
	if release then
		state.release = true
	end
	if state.writing then
		return false
	end
	state.writing = true
	return true
end

-- Prend la prochaine demande : (il y a du travail, c'est une libération du verrou).
-- Les demandes reçues pendant une écriture sont fusionnées en une seule écriture suivante.
function WriteQueue.take(state: State): (boolean, boolean)
	if not state.requested then
		return false, false
	end
	state.requested = false
	return true, state.release
end

function WriteQueue.finish(state: State)
	state.writing = false
end

-- Attente avant d'écrire pour respecter l'écart minimal entre deux écritures d'une même clé.
function WriteQueue.spacingDelay(lastWriteAt: number?, now: number, minSpacing: number): number
	if lastWriteAt == nil then
		return 0
	end
	return math.max(0, lastWriteAt + minSpacing - now)
end

-- Autosave dû : AutosaveInterval écoulé depuis la dernière tentative, et profil modifié
-- ou verrou à rafraîchir avant qu'il ne devienne périmé pour les autres serveurs.
function WriteQueue.isAutosaveDue(input: AutosaveInput, config: Config): boolean
	if input.now - input.lastAttemptAt < config.AutosaveInterval then
		return false
	end
	if input.dirty then
		return true
	end
	return input.now - input.lockRefreshedAt + config.AutosaveInterval >= config.LockExpiry
end

return WriteQueue
