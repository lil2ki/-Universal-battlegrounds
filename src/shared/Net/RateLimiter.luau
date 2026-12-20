--!strict
-- Net/RateLimiter : seau à jetons par clé (joueur), avec pénalité optionnelle (ENF-SEC-002, FON-ADM-002).
-- Module pur : l'horloge est passée en argument (`now`, en secondes), testable sous Lune.

export type BucketConfig = {
	Capacity: number,
	RefillPerSecond: number,
	PenaltySeconds: number?,
}

type Bucket = {
	tokens: number,
	last: number,
	blockedUntil: number,
}

export type RateLimiter = {
	allow: (self: RateLimiter, key: any, now: number) -> (boolean, string?),
	forget: (self: RateLimiter, key: any) -> (),
	_config: BucketConfig,
	_buckets: { [any]: Bucket },
}

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new(config: BucketConfig): RateLimiter
	assert(type(config.Capacity) == "number" and config.Capacity > 0, "RateLimiter: Capacity > 0 requis")
	assert(
		type(config.RefillPerSecond) == "number" and config.RefillPerSecond > 0,
		"RateLimiter: RefillPerSecond > 0 requis"
	)
	local self = setmetatable({ _config = config, _buckets = {} }, RateLimiter)
	return (self :: any) :: RateLimiter
end

-- Consomme un jeton pour `key`. Retourne true si autorisé ; sinon false et le motif ("rate" ou "penalty").
function RateLimiter.allow(self: RateLimiter, key: any, now: number): (boolean, string?)
	local config = self._config
	local bucket = self._buckets[key]
	if bucket == nil then
		bucket = { tokens = config.Capacity, last = now, blockedUntil = -math.huge }
		self._buckets[key] = bucket
	end

	if now < bucket.blockedUntil then
		bucket.last = now
		return false, "penalty"
	end

	local elapsed = math.max(0, now - bucket.last)
	bucket.tokens = math.min(config.Capacity, bucket.tokens + elapsed * config.RefillPerSecond)
	bucket.last = now

	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true, nil
	end

	local penalty = config.PenaltySeconds or 0
	if penalty > 0 then
		bucket.blockedUntil = now + penalty
	end
	return false, "rate"
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self._buckets[key] = nil
end

return RateLimiter
