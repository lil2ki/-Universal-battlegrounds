--!strict
-- Profile/Settings : règles métier des paramètres joueur (FON-NAV-006, D-01 langue, D-13 touche de dash).
-- Module pur (testé sous Lune). Net/Schema valide déjà le type et les bornes du payload SettingsUpdate ;
-- ce module vérifie la cohérence clé / valeur (le serveur ne fait pas confiance au client, RG-GEN-01).
-- Clés alignées sur Net/Remotes (SettingsUpdate) ; liste provisoire, à compléter avec T-007.

local NetConfig = require("../Config/Net")

type Rule = { field: string, kind: "enum" | "volume" | "boolean", values: { string }? }

local Settings = {}

Settings.Rules = table.freeze({
	DashKey = { field = "dashKey", kind = "enum", values = { "E", "Q" } }, -- D-13
	Language = { field = "language", kind = "enum", values = { "en", "fr" } }, -- D-01
	MusicVolume = { field = "musicVolume", kind = "volume" },
	SfxVolume = { field = "sfxVolume", kind = "volume" },
	MvpMusicVolume = { field = "mvpMusicVolume", kind = "volume" },
	ScreenShake = { field = "screenShake", kind = "enum", values = { "On", "Reduced", "Off" } },
	ReducedFlashes = { field = "reducedFlashes", kind = "boolean" },
	VfxQuality = { field = "vfxQuality", kind = "enum", values = { "Auto", "Low", "Medium", "High" } },
}) :: { [string]: Rule }

local function valueMatches(rule: Rule, value: any): boolean
	if rule.kind == "boolean" then
		return type(value) == "boolean"
	elseif rule.kind == "volume" then
		return type(value) == "number" and value == value and value >= 0 and value <= NetConfig.Bounds.SettingVolumeMax
	elseif rule.kind == "enum" then
		return type(value) == "string" and table.find(rule.values :: { string }, value) ~= nil
	end
	return false
end

-- Retourne (true, champ du profil) si la valeur est cohérente avec la clé, sinon (false, nil).
function Settings.validate(key: any, value: any): (boolean, string?)
	if type(key) ~= "string" then
		return false, nil
	end
	local rule = Settings.Rules[key]
	if rule == nil or not valueMatches(rule, value) then
		return false, nil
	end
	return true, rule.field
end

-- Applique un paramètre validé au bloc `settings` du profil. Retourne false si refusé.
function Settings.apply(settings: { [string]: any }, key: any, value: any): boolean
	local ok, field = Settings.validate(key, value)
	if not ok then
		return false
	end
	settings[field :: string] = value
	return true
end

-- Au chargement : retire les champs inconnus ou invalides (données corrompues). Retourne les champs retirés.
function Settings.sanitize(settings: { [string]: any }): { string }
	local byField: { [string]: Rule } = {}
	for _, rule in Settings.Rules do
		byField[rule.field] = rule
	end
	local removed = {}
	for field, value in settings do
		local rule = byField[field]
		if rule == nil or not valueMatches(rule, value) then
			table.insert(removed, tostring(field))
		end
	end
	for _, field in removed do
		settings[field] = nil
	end
	return removed
end

return Settings
