--!strict
-- Profile/Lock : décision du verrou de session (FON-PRG-001 A2, architecture-v1.md §6).
-- Module pur (testé sous Lune). Verrou stocké avec le profil : { jobId, ts } (ts = os.time() du serveur).
-- Un seul serveur à la fois peut écrire un profil ; un verrou non rafraîchi depuis LockExpiry est périmé.

export type LockRecord = { jobId: string, ts: number }
export type Decision = "free" | "own" | "stale" | "busy"

local Lock = {}

function Lock.new(jobId: string, now: number): LockRecord
	return { jobId = jobId, ts = now }
end

-- free : aucun verrou ; own : verrou de ce serveur ; stale : verrou périmé ou illisible (reprise autorisée) ;
-- busy : verrou valide d'un autre serveur (attendre puis réessayer).
function Lock.decide(lock: any, jobId: string, now: number, expiry: number): Decision
	if type(lock) ~= "table" then
		return "free"
	end
	if lock.jobId == jobId then
		return "own"
	end
	if type(lock.jobId) ~= "string" or type(lock.ts) ~= "number" or lock.ts ~= lock.ts then
		return "stale"
	end
	if now - lock.ts >= expiry then
		return "stale"
	end
	return "busy"
end

function Lock.canAcquire(decision: Decision): boolean
	return decision ~= "busy"
end

-- Avant toute sauvegarde : le verrou doit être celui de ce serveur, sinon aucune écriture.
function Lock.isOwned(lock: any, jobId: string): boolean
	return type(lock) == "table" and lock.jobId == jobId
end

return Lock
