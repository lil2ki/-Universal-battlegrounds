--!strict
-- Net/ClientThrottle : limiteur miroir côté client (ENF-SEC-002, FON-ADM-002, RG-ADM-05).
-- Le client s'auto-limite un peu sous les limites serveur (Config.Net.ClientThrottle) pour qu'un joueur légitime,
-- même avec de la gigue réseau, ne déclenche jamais un refus serveur ni des points de suspicion.
-- Module pur : l'horloge est passée en argument (`now`), testable sous Lune. Aucune décision de jeu ici.

local RateLimiter = require("./RateLimiter")

type RemoteDef = {
	name: string,
	direction: string,
}

type ThrottleConfig = {
	RefillRatio: number,
	JitterAllowance: number,
}

type NetConfig = {
	Global: RateLimiter.BucketConfig,
	RateLimits: { [string]: RateLimiter.BucketConfig },
	ClientThrottle: ThrottleConfig,
}

export type ClientThrottle = {
	allow: (self: ClientThrottle, remoteName: string, now: number) -> boolean,
	_global: RateLimiter.RateLimiter,
	_limiters: { [string]: RateLimiter.RateLimiter },
}

local KEY = "local"
local MIN_CAPACITY = 1

local ClientThrottle = {}
ClientThrottle.__index = ClientThrottle

-- Dérive la limite client d'une limite serveur. Sans pénalité côté client : le client refuse localement, c'est tout.
function ClientThrottle.derive(server: RateLimiter.BucketConfig, throttle: ThrottleConfig): RateLimiter.BucketConfig
	local refill = server.RefillPerSecond * throttle.RefillRatio
	local capacity = math.max(MIN_CAPACITY, math.floor(server.Capacity - refill * throttle.JitterAllowance))
	return { Capacity = capacity, RefillPerSecond = refill, PenaltySeconds = 0 }
end

function ClientThrottle.new(remoteList: { RemoteDef }, netConfig: NetConfig): ClientThrottle
	local throttle = netConfig.ClientThrottle
	assert(throttle ~= nil, "Net: Config.Net.ClientThrottle manquant")
	assert(throttle.RefillRatio > 0 and throttle.RefillRatio <= 1, "Net: ClientThrottle.RefillRatio dans ]0, 1]")
	assert(throttle.JitterAllowance >= 0, "Net: ClientThrottle.JitterAllowance >= 0")
	local limiters: { [string]: RateLimiter.RateLimiter } = {}
	for _, def in remoteList do
		if def.direction == "ToServer" then
			local limit = netConfig.RateLimits[def.name]
			assert(limit ~= nil, "Net: Remote sans limite de débit (Config.Net.RateLimits) : " .. def.name)
			limiters[def.name] = RateLimiter.new(ClientThrottle.derive(limit, throttle))
		end
	end
	local self = setmetatable({
		_global = RateLimiter.new(ClientThrottle.derive(netConfig.Global, throttle)),
		_limiters = limiters,
	}, ClientThrottle)
	return (self :: any) :: ClientThrottle
end

-- true = l'envoi peut partir ; false = à ne pas envoyer (le contrôleur annule son retour local).
-- Le jeton du Remote est vérifié avant le global, pour ne pas gaspiller le budget global sur un refus local.
function ClientThrottle.allow(self: ClientThrottle, remoteName: string, now: number): boolean
	local limiter = self._limiters[remoteName]
	if limiter == nil then
		return false
	end
	-- Vérification sans consommation impossible avec RateLimiter : on consomme le Remote, puis le global ;
	-- si le global refuse, le jeton du Remote est perdu (cas rare, plus restrictif donc sûr).
	if not limiter:allow(KEY, now) then
		return false
	end
	return (self._global:allow(KEY, now))
end

return ClientThrottle
