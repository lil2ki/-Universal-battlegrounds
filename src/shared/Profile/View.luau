--!strict
-- Profile/View : vue client du profil (Remote ProfileSync), sans données internes (reçus, matchs récompensés,
-- verrou, dates techniques). Module pur (testé sous Lune), utilisé par ProfileService et ProfileController.
-- Payload ProfileSync : { full = true, profile = vue } au chargement ; { full = false, sections = { ... } } ensuite.

local Tables = require("./Tables")

local View = {}

-- Seules ces sections du profil sont envoyées au client (lecture seule côté client, RG-PRG-01).
View.Sections = table.freeze({ "fighters", "inventory", "equipment", "progression", "stats", "settings" })

function View.build(profile: { [string]: any }): { [string]: any }
	local view = {}
	for _, section in View.Sections do
		view[section] = Tables.deepCopy(profile[section])
	end
	return view
end

-- Sections modifiées entre deux états du profil, ou nil si rien n'a changé pour le client.
function View.changed(before: { [string]: any }, after: { [string]: any }): { [string]: any }?
	local sections = nil
	for _, section in View.Sections do
		if not Tables.deepEqual(before[section], after[section]) then
			sections = sections or {}
			sections[section] = Tables.deepCopy(after[section])
		end
	end
	return sections
end

-- Côté client : applique un payload ProfileSync à la vue courante. Retourne une nouvelle vue gelée
-- et la liste des sections modifiées. Un payload mal formé est ignoré (vue inchangée).
function View.apply(current: { [string]: any }?, payload: any): ({ [string]: any }?, { string })
	if type(payload) ~= "table" then
		return current, {}
	end
	if payload.full == true and type(payload.profile) == "table" then
		local view = {}
		for _, section in View.Sections do
			view[section] = Tables.deepCopy(payload.profile[section])
		end
		return Tables.deepFreeze(view), table.clone(View.Sections :: any)
	end
	if payload.full == false and type(payload.sections) == "table" and current ~= nil then
		local view = {}
		local changed = {}
		for _, section in View.Sections do
			local incoming = payload.sections[section]
			if incoming ~= nil then
				view[section] = Tables.deepCopy(incoming)
				table.insert(changed, section)
			else
				view[section] = current[section]
			end
		end
		return Tables.deepFreeze(view), changed
	end
	return current, {}
end

return View
