--!strict
-- UI/SettingsModel : lignes de E-05 (alpha-ux.md §3.5, FON-NAV-006) et correspondance avec SettingsUpdate.
-- Module pur (testé sous Lune, tests/UISettings.spec.luau). `remote` = clé de Net/Remotes SettingsUpdate et de
-- Profile/Settings.Rules ; `profileField` = champ du bloc settings du profil. Les lignes sans `remote` restent
-- locales à la session (clé absente du contrat serveur T-005 : point ouvert signalé à AG-03).

export type Option = { value: any, key: string }
export type Row = {
	field: string,
	tab: string,
	key: string,
	kind: "slider" | "choice" | "toggle",
	remote: string?,
	profileField: string?,
	volume: boolean?,
	options: { Option }?,
	minField: string?,
	keyboardOnly: boolean?,
	touchOnly: boolean?,
}

local SettingsModel = {}

SettingsModel.Tabs = table.freeze({
	{ id = "audio", key = "settings.tab.audio" },
	{ id = "video", key = "settings.tab.video" },
	{ id = "controls", key = "settings.tab.controls" },
	{ id = "language", key = "settings.tab.language" },
})

SettingsModel.Rows = table.freeze({
	{ field = "volumeMaster", tab = "audio", key = "settings.volume_master", kind = "slider" },
	{
		field = "volumeSfx",
		tab = "audio",
		key = "settings.volume_sfx",
		kind = "slider",
		remote = "SfxVolume",
		profileField = "sfxVolume",
		volume = true,
	},
	{
		field = "volumeMusic",
		tab = "audio",
		key = "settings.volume_music",
		kind = "slider",
		remote = "MusicVolume",
		profileField = "musicVolume",
		volume = true,
	},
	{
		field = "volumeMvp",
		tab = "audio",
		key = "settings.volume_mvp",
		kind = "slider",
		remote = "MvpMusicVolume",
		profileField = "mvpMusicVolume",
		volume = true,
	},
	{ field = "volumeEmotes", tab = "audio", key = "settings.volume_emotes", kind = "slider" },
	{
		field = "vfxQuality",
		tab = "video",
		key = "settings.vfx_quality",
		kind = "choice",
		remote = "VfxQuality",
		profileField = "vfxQuality",
		options = {
			{ value = "Auto", key = "settings.vfx_auto" },
			{ value = "Low", key = "settings.vfx_low" },
			{ value = "Medium", key = "settings.vfx_medium" },
			{ value = "High", key = "settings.vfx_high" },
		},
	},
	{
		field = "cameraShake",
		tab = "video",
		key = "settings.camera_shake",
		kind = "choice",
		remote = "ScreenShake",
		profileField = "screenShake",
		options = {
			{ value = "On", key = "settings.shake_on" },
			{ value = "Reduced", key = "settings.shake_reduced" },
			{ value = "Off", key = "settings.shake_off" },
		},
	},
	{
		field = "flashReduction",
		tab = "video",
		key = "settings.flash_reduction",
		kind = "toggle",
		remote = "ReducedFlashes",
		profileField = "reducedFlashes",
	},
	{ field = "showDamage", tab = "video", key = "settings.show_damage", kind = "toggle" },
	{ field = "showPerf", tab = "video", key = "settings.show_perf", kind = "toggle" },
	{
		field = "dashKey",
		tab = "controls",
		key = "settings.dash_key",
		kind = "choice",
		remote = "DashKey",
		profileField = "dashKey",
		keyboardOnly = true,
		options = { { value = "E", key = "dashkey.option_e" }, { value = "Q", key = "dashkey.option_q" } },
	},
	{
		field = "touchOpacity",
		tab = "controls",
		key = "settings.touch_opacity",
		kind = "slider",
		minField = "TouchOpacityMin",
		touchOnly = true,
	},
	{
		field = "language",
		tab = "language",
		key = "settings.language",
		kind = "choice",
		remote = "Language",
		profileField = "language",
		options = { { value = "en", key = "settings.lang_en" }, { value = "fr", key = "settings.lang_fr" } },
	},
}) :: { Row }

function SettingsModel.row(field: string): Row?
	for _, row in SettingsModel.Rows do
		if row.field == field then
			return row
		end
	end
	return nil
end

-- Lignes visibles d'un onglet (§3.5) : dash masqué si le profil est Touch ; opacité masquée sans écran tactile.
function SettingsModel.visibleRows(tab: string, profile: string, touchEnabled: boolean): { Row }
	local rows = {}
	for _, row in SettingsModel.Rows do
		local hidden = (row.keyboardOnly and profile == "Touch") or (row.touchOnly and not touchEnabled)
		if row.tab == tab and not hidden then
			table.insert(rows, row)
		end
	end
	return rows
end

-- Valeur envoyée par SettingsUpdate (volumes : 0..100 % -> 0..1).
function SettingsModel.toRemote(row: Row, value: any, ui: any): any
	if row.volume then
		return math.clamp(value / ui.Percent, 0, 1)
	end
	return value
end

-- Valeurs UI depuis le bloc settings du profil (seuls les champs présents et valides).
function SettingsModel.fromProfile(settings: { [string]: any }?, ui: any): { [string]: any }
	local out = {}
	if type(settings) ~= "table" then
		return out
	end
	for _, row in SettingsModel.Rows do
		local field = row.profileField
		local value = if field then settings[field] else nil
		if value ~= nil then
			if row.volume and type(value) == "number" then
				out[row.field] = math.floor(math.clamp(value, 0, 1) * ui.Percent + ui.Half)
			elseif row.options then
				for _, option in row.options do
					if option.value == value then
						out[row.field] = value
					end
				end
			elseif row.kind == "toggle" and type(value) == "boolean" then
				out[row.field] = value
			end
		end
	end
	return out
end

-- Curseur : pas de Config.UI.Settings.Step, borné à [min, 100].
function SettingsModel.step(value: number, direction: number, row: Row, ui: any): number
	local minimum = if row.minField then ui.Settings[row.minField] else 0
	return math.clamp(value + direction * ui.Settings.Step, minimum, ui.Percent)
end

-- Curseur : valeur depuis une position relative (0..1) sur la piste, arrondie au pas.
function SettingsModel.fromRatio(ratio: number, row: Row, ui: any): number
	local minimum = if row.minField then ui.Settings[row.minField] else 0
	local raw = math.clamp(ratio, 0, 1) * ui.Percent
	local stepped = math.floor(raw / ui.Settings.Step + ui.Half) * ui.Settings.Step
	return math.clamp(stepped, minimum, ui.Percent)
end

function SettingsModel.cycle(row: Row, value: any, direction: number): any
	local options = row.options :: { Option }
	local index = 1
	for i, option in options do
		if option.value == value then
			index = i
		end
	end
	index = ((index - 1 + direction) % #options) + 1
	return options[index].value
end

function SettingsModel.optionKey(row: Row, value: any): string
	for _, option in row.options or {} do
		if option.value == value then
			return option.key
		end
	end
	return "common.placeholder_value"
end

-- Champs modifiés entre deux instantanés, limités aux lignes envoyées au serveur.
function SettingsModel.diff(before: { [string]: any }, after: { [string]: any }): { Row }
	local rows = {}
	for _, row in SettingsModel.Rows do
		if row.remote and before[row.field] ~= after[row.field] then
			table.insert(rows, row)
		end
	end
	return rows
end

return SettingsModel
