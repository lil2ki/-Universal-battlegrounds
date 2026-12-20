--!strict
-- Match/Training : contexte du joueur et logique pure de la zone d'entraînement (FON-HUB-002 ; alpha-ux.md §1.9).
-- Contexte (attribut UB_Context) : Match > Queue > Training > Hub. Compteur de dégâts cumulés par mannequin,
-- remis à 0 après DummyResetAfter sans coup. Pas latéraux du mannequin Mobile. Aucun accès à `game`.

export type Contexts = { Hub: string, Training: string, Queue: string, Match: string }

local Training = {}

function Training.context(inMatch: boolean, inQueue: boolean, inTraining: boolean, names: Contexts): string
	if inMatch then
		return names.Match
	elseif inQueue then
		return names.Queue
	elseif inTraining then
		return names.Training
	end
	return names.Hub
end

-- Compteur de dégâts cumulés (barre du mannequin, PV « infinis » côté affichage).
export type Meter = {
	hit: (self: Meter, key: any, amount: number, now: number) -> number,
	total: (self: Meter, key: any) -> number,
	step: (self: Meter, now: number) -> { any },
	forget: (self: Meter, key: any) -> (),
	_resetAfter: number,
	_totals: { [any]: number },
	_lastHit: { [any]: number },
}

local Meter = {}
Meter.__index = Meter

function Training.newMeter(resetAfter: number): Meter
	return setmetatable({ _resetAfter = resetAfter, _totals = {}, _lastHit = {} }, Meter) :: any
end

function Meter.hit(self: Meter, key: any, amount: number, now: number): number
	if amount ~= amount or amount <= 0 then
		return self._totals[key] or 0
	end
	local total = (self._totals[key] or 0) + amount
	self._totals[key] = total
	self._lastHit[key] = now
	return total
end

function Meter.total(self: Meter, key: any): number
	return self._totals[key] or 0
end

-- Clés remises à 0 à ce pas (aucun coup depuis au moins resetAfter).
function Meter.step(self: Meter, now: number): { any }
	local reset = {}
	for key, at in self._lastHit do
		if now - at >= self._resetAfter then
			table.insert(reset, key)
		end
	end
	for _, key in reset do
		self._lastHit[key] = nil
		self._totals[key] = 0
	end
	return reset
end

function Meter.forget(self: Meter, key: any)
	self._totals[key] = nil
	self._lastHit[key] = nil
end

-- Mannequin Mobile : décalage latéral alterné (+amplitude, -amplitude) toutes les `interval` secondes.
export type Mobile = {
	step: (self: Mobile, now: number) -> number?,
	_amplitude: number,
	_interval: number,
	_nextAt: number?,
	_sign: number,
}

local Mobile = {}
Mobile.__index = Mobile

function Training.newMobile(amplitude: number, interval: number): Mobile
	return setmetatable({ _amplitude = amplitude, _interval = interval, _nextAt = nil, _sign = 1 }, Mobile) :: any
end

-- Nouveau décalage à appliquer (studs, par rapport à la position d'origine), ou nil si rien ne change.
function Mobile.step(self: Mobile, now: number): number?
	if self._nextAt == nil then
		self._nextAt = now + self._interval
		return nil
	end
	if now < (self._nextAt :: number) then
		return nil
	end
	self._nextAt = now + self._interval
	local offset = self._sign * self._amplitude
	self._sign = -self._sign
	return offset
end

return Training
