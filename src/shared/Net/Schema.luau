--!strict
-- Net/Schema : validation de type des payloads reçus du client (ENF-SEC-001, RG-GEN-01).
-- Module pur : aucune API Roblox hors typeof(), testable sous Lune.
-- Une spécification est une table de données ; Schema.validate(spec, valeur) -> (ok, chemin_en_erreur?).

export type Spec = {
	kind: string,
	min: number?,
	max: number?,
	integer: boolean?,
	maxLength: number?,
	minMagnitude: number?,
	maxMagnitude: number?,
	maxCoordinate: number?,
	values: { string }?,
	className: string?,
	fields: { [string]: Spec }?,
	item: Spec?,
	inner: Spec?,
	options: { Spec }?,
}

local Schema = {}

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- Constructeurs (lisibilité de Net/Remotes)
function Schema.number(opts: { min: number?, max: number?, integer: boolean? }?): Spec
	local o = opts or {}
	return { kind = "number", min = o.min, max = o.max, integer = o.integer }
end

function Schema.integer(min: number, max: number): Spec
	return { kind = "number", min = min, max = max, integer = true }
end

function Schema.boolean(): Spec
	return { kind = "boolean" }
end

function Schema.string(maxLength: number): Spec
	return { kind = "string", maxLength = maxLength }
end

function Schema.enum(values: { string }): Spec
	return { kind = "enum", values = values }
end

-- minMagnitude : obligatoire pour une direction (un vecteur nul donne .Unit = NaN côté serveur).
function Schema.vector3(opts: { minMagnitude: number?, maxMagnitude: number?, maxCoordinate: number? }): Spec
	return {
		kind = "vector3",
		minMagnitude = opts.minMagnitude,
		maxMagnitude = opts.maxMagnitude,
		maxCoordinate = opts.maxCoordinate,
	}
end

function Schema.instance(className: string?): Spec
	return { kind = "instance", className = className }
end

function Schema.struct(fields: { [string]: Spec }): Spec
	return { kind = "struct", fields = fields }
end

function Schema.array(item: Spec, maxLength: number): Spec
	return { kind = "array", item = item, maxLength = maxLength }
end

function Schema.optional(inner: Spec): Spec
	return { kind = "optional", inner = inner }
end

function Schema.union(options: { Spec }): Spec
	return { kind = "union", options = options }
end

function Schema.none(): Spec
	return { kind = "none" }
end

local validate: (Spec, any, string) -> (boolean, string?)

local validators: { [string]: (Spec, any, string) -> (boolean, string?) } = {
	none = function(_spec, v, path)
		if v ~= nil then
			return false, path
		end
		return true, nil
	end,

	number = function(spec, v, path)
		if not isFiniteNumber(v) then
			return false, path
		end
		if spec.integer and v % 1 ~= 0 then
			return false, path
		end
		if spec.min ~= nil and v < spec.min then
			return false, path
		end
		if spec.max ~= nil and v > spec.max then
			return false, path
		end
		return true, nil
	end,

	boolean = function(_spec, v, path)
		return type(v) == "boolean", if type(v) == "boolean" then nil else path
	end,

	string = function(spec, v, path)
		if type(v) ~= "string" then
			return false, path
		end
		if spec.maxLength ~= nil and #v > spec.maxLength then
			return false, path
		end
		return true, nil
	end,

	enum = function(spec, v, path)
		if type(v) ~= "string" or spec.values == nil then
			return false, path
		end
		if table.find(spec.values, v) == nil then
			return false, path
		end
		return true, nil
	end,

	vector3 = function(spec, v, path)
		if typeof(v) ~= "Vector3" then
			return false, path
		end
		local x, y, z = v.X, v.Y, v.Z
		if not (isFiniteNumber(x) and isFiniteNumber(y) and isFiniteNumber(z)) then
			return false, path
		end
		local magnitude = v.Magnitude
		if spec.minMagnitude ~= nil and not (magnitude >= spec.minMagnitude) then
			return false, path
		end
		if spec.maxMagnitude ~= nil and not (magnitude <= spec.maxMagnitude) then
			return false, path
		end
		local c = spec.maxCoordinate
		if c ~= nil and (math.abs(x) > c or math.abs(y) > c or math.abs(z) > c) then
			return false, path
		end
		return true, nil
	end,

	instance = function(spec, v, path)
		if typeof(v) ~= "Instance" then
			return false, path
		end
		if spec.className ~= nil and not v:IsA(spec.className) then
			return false, path
		end
		return true, nil
	end,

	struct = function(spec, v, path)
		if type(v) ~= "table" or getmetatable(v) ~= nil or spec.fields == nil then
			return false, path
		end
		local fields = spec.fields
		for key in v do
			if type(key) ~= "string" or fields[key] == nil then
				return false, path .. "." .. tostring(key)
			end
		end
		for key, fieldSpec in fields do
			local ok, errPath = validate(fieldSpec, v[key], path .. "." .. key)
			if not ok then
				return false, errPath
			end
		end
		return true, nil
	end,

	array = function(spec, v, path)
		if type(v) ~= "table" or getmetatable(v) ~= nil or spec.item == nil then
			return false, path
		end
		local count = 0
		for _ in v do
			count += 1
		end
		if count ~= #v or (spec.maxLength ~= nil and count > spec.maxLength) then
			return false, path
		end
		for i, item in ipairs(v) do
			local ok, errPath = validate(spec.item, item, path .. "[" .. i .. "]")
			if not ok then
				return false, errPath
			end
		end
		return true, nil
	end,

	optional = function(spec, v, path)
		if v == nil then
			return true, nil
		end
		if spec.inner == nil then
			return false, path
		end
		return validate(spec.inner, v, path)
	end,

	union = function(spec, v, path)
		for _, option in spec.options or {} do
			if validate(option, v, path) then
				return true, nil
			end
		end
		return false, path
	end,
}

validate = function(spec: Spec, value: any, path: string): (boolean, string?)
	local validator = validators[spec.kind]
	if validator == nil then
		return false, path .. "<unknown kind " .. tostring(spec.kind) .. ">"
	end
	return validator(spec, value, path)
end

-- Valide une valeur. Retourne true, ou false et le chemin du premier champ invalide ("payload.aim").
function Schema.validate(spec: Spec, value: any): (boolean, string?)
	return validate(spec, value, "payload")
end

function Schema.isKnownKind(kind: string): boolean
	return validators[kind] ~= nil
end

return Schema
