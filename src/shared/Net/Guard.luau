--!strict
-- Net/Guard : contrôle d'une réception client -> serveur, sans API Roblox (testable sous Lune).
-- Ordre : Remote connu -> débit global -> sens autorisé -> débit du Remote -> nombre d'arguments -> schéma.
-- Le débit est consommé AVANT la validation : un flot de payloads invalides est aussi limité.
-- Motifs de refus : unknown_remote, wrong_direction, global_rate, rate, arg_count, invalid_payload.
-- Détail de global_rate : "rate" (déclenchement, compté) ou "penalty" (refus pendant la pénalité, non compté :
-- voir Config.Security.NetUnscoredDetails).

local RateLimiter = require("./RateLimiter")
local Schema = require("./Schema")

type RemoteDef = {
	name: string,
	direction: string,
	schema: Schema.Spec?,
}

type NetConfig = {
	Global: RateLimiter.BucketConfig,
	RateLimits: { [string]: RateLimiter.BucketConfig },
}

export type Guard = {
	check: (
		self: Guard,
		playerKey: any,
		remoteName: string,
		now: number,
		argCount: number,
		payload: any
	) -> (boolean, string?, string?),
	forget: (self: Guard, playerKey: any) -> (),
	_remotes: { [string]: RemoteDef },
	_global: RateLimiter.RateLimiter,
	_limiters: { [string]: RateLimiter.RateLimiter },
}

local EXPECTED_ARGS = 1

local Guard = {}
Guard.__index = Guard

-- Échoue au démarrage si un Remote ToServer n'a pas de schéma ou de limite de débit (aucun Remote non protégé).
function Guard.new(remoteList: { RemoteDef }, netConfig: NetConfig): Guard
	local remotes: { [string]: RemoteDef } = {}
	local limiters: { [string]: RateLimiter.RateLimiter } = {}
	for _, def in remoteList do
		remotes[def.name] = def
		if def.direction == "ToServer" then
			assert(def.schema ~= nil, "Net: Remote sans schéma : " .. def.name)
			local limit = netConfig.RateLimits[def.name]
			assert(limit ~= nil, "Net: Remote sans limite de débit (Config.Net.RateLimits) : " .. def.name)
			limiters[def.name] = RateLimiter.new(limit)
		end
	end
	local self = setmetatable({
		_remotes = remotes,
		_global = RateLimiter.new(netConfig.Global),
		_limiters = limiters,
	}, Guard)
	return (self :: any) :: Guard
end

-- Retourne true, ou false + motif + détail (chemin du champ invalide, motif du limiteur).
function Guard.check(
	self: Guard,
	playerKey: any,
	remoteName: string,
	now: number,
	argCount: number,
	payload: any
): (boolean, string?, string?)
	local def = self._remotes[remoteName]
	if def == nil then
		return false, "unknown_remote", remoteName
	end
	-- Débit global AVANT le contrôle de sens : un flot d'envois forgés sur un Remote ToClient est aussi borné.
	local okGlobal, globalWhy = self._global:allow(playerKey, now)
	if not okGlobal then
		return false, "global_rate", globalWhy
	end
	if def.direction ~= "ToServer" then
		return false, "wrong_direction", remoteName
	end
	local okRate, rateWhy = self._limiters[remoteName]:allow(playerKey, now)
	if not okRate then
		return false, "rate", rateWhy
	end

	if argCount ~= EXPECTED_ARGS then
		return false, "arg_count", tostring(argCount)
	end
	local okSchema, path = Schema.validate(def.schema :: Schema.Spec, payload)
	if not okSchema then
		return false, "invalid_payload", path
	end
	return true, nil, nil
end

function Guard.forget(self: Guard, playerKey: any)
	self._global:forget(playerKey)
	for _, limiter in self._limiters do
		limiter:forget(playerKey)
	end
end

return Guard
