--!strict
-- Strings/Core : sélecteur de langue et accès aux textes EN / FR (T-012 ; RG-GEN-08, D-01 ; strings.md §1).
-- Module pur (testé sous Lune) : reçoit la table générée (Strings/Table) ; aucun accès à `game`.
-- Règles : clé absente en FR => EN => la clé elle-même ; variables {nom} remplacées par format ;
-- séparateur décimal « . » en EN et « , » en FR ; langue initiale depuis LocaleId (« fr* » => FR).

export type Language = "en" | "fr"
export type Tables = { EN: { [string]: string }, FR: { [string]: string }, Keys: { string } }
export type Strings = {
	get: (key: string) -> string,
	format: (key: string, args: { [string]: any }?) -> string,
	has: (key: string) -> boolean,
	keys: () -> { string },
	getLanguage: () -> Language,
	setLanguage: (language: string) -> boolean,
	languageFromLocale: (localeId: string?) -> Language,
	formatNumber: (value: number, decimals: number) -> string,
	onChanged: (listener: (language: Language) -> ()) -> () -> (),
	fighterKey: (fighterId: string, suffix: string) -> string,
}

local Core = {}

local FRENCH_PREFIX = "fr"
local DECIMAL = { en = ".", fr = "," }

-- « RubberBrawler » -> « rubber_brawler » (identifiants de Config.Fighters vers clés de strings.md).
function Core.toSnake(id: string): string
	local snake = string.gsub(id, "(%l)(%u)", "%1_%2")
	return string.lower(snake)
end

-- Remplace {nom} par args.nom (tostring). Une variable absente reste visible (règle 3).
function Core.interpolate(text: string, args: { [string]: any }?): string
	if args == nil then
		return text
	end
	local result = string.gsub(text, "{([%w_]+)}", function(name: string)
		local value = (args :: any)[name]
		if value == nil then
			return nil
		end
		return tostring(value)
	end)
	return result
end

function Core.new(tables: Tables, initialLanguage: string?): Strings
	local language: Language = if initialLanguage == FRENCH_PREFIX then "fr" else "en"
	local listeners: { (language: Language) -> () } = {}
	local self = {} :: Strings

	local function lookup(key: string): string?
		if language == "fr" then
			local fr = tables.FR[key]
			if fr ~= nil then
				return fr
			end
		end
		return tables.EN[key]
	end

	function self.get(key: string): string
		return lookup(key) or key
	end

	function self.format(key: string, args: { [string]: any }?): string
		return Core.interpolate(self.get(key), args)
	end

	function self.has(key: string): boolean
		return tables.EN[key] ~= nil
	end

	function self.keys(): { string }
		return tables.Keys
	end

	function self.getLanguage(): Language
		return language
	end

	function self.setLanguage(value: string): boolean
		local nextLanguage: Language? = if value == "fr" then "fr" elseif value == "en" then "en" else nil
		if nextLanguage == nil or nextLanguage == language then
			return false
		end
		language = nextLanguage
		for _, listener in table.clone(listeners) do
			listener(language)
		end
		return true
	end

	function self.languageFromLocale(localeId: string?): Language
		if type(localeId) == "string" and string.sub(string.lower(localeId), 1, #FRENCH_PREFIX) == FRENCH_PREFIX then
			return "fr"
		end
		return "en"
	end

	-- Nombre avec `decimals` décimales et le séparateur de la langue courante (règle 6).
	function self.formatNumber(value: number, decimals: number): string
		local text = string.format("%." .. tostring(decimals) .. "f", value)
		if language == "fr" then
			text = string.gsub(text, "%.", DECIMAL.fr)
		end
		return text
	end

	function self.onChanged(listener: (language: Language) -> ()): () -> ()
		table.insert(listeners, listener)
		return function()
			local index = table.find(listeners, listener)
			if index then
				table.remove(listeners, index)
			end
		end
	end

	function self.fighterKey(fighterId: string, suffix: string): string
		return "fighter." .. Core.toSnake(fighterId) .. "." .. suffix
	end

	return self
end

return Core
