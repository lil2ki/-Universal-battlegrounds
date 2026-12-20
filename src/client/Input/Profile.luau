--!strict
-- Input/Profile : profil d'entrée actif (alpha-ux.md §1.5) : "KeyboardAndMouse" | "Touch" | "Gamepad".
-- Module pur (testé sous Lune) : la lecture de UserInputService est faite par l'appelant (Controllers/UI/Kit).
-- Ordre : PreferredInput si l'API existe ; sinon Gamepad après une entrée manette ; sinon Touch si écran
-- tactile sans clavier ; sinon KeyboardAndMouse.

export type InputProfile = "KeyboardAndMouse" | "Touch" | "Gamepad"
export type Facts = {
	preferredInput: string?, -- nom de Enum.PreferredInput, si disponible
	touchEnabled: boolean,
	keyboardEnabled: boolean,
	lastInputGamepad: boolean,
}

local Profile = {}

local KNOWN: { [string]: InputProfile } = {
	KeyboardAndMouse = "KeyboardAndMouse",
	Touch = "Touch",
	Gamepad = "Gamepad",
}

function Profile.resolve(facts: Facts): InputProfile
	local preferred = facts.preferredInput
	if preferred ~= nil and KNOWN[preferred] ~= nil then
		return KNOWN[preferred]
	end
	if facts.lastInputGamepad then
		return "Gamepad"
	end
	if facts.touchEnabled and not facts.keyboardEnabled then
		return "Touch"
	end
	return "KeyboardAndMouse"
end

-- E-02 (D-13) : écran de choix seulement au clavier et si la touche n'est pas encore choisie.
function Profile.shouldAskDashKey(profile: InputProfile, dashKeyChosen: boolean): boolean
	return profile == "KeyboardAndMouse" and not dashKeyChosen
end

return Profile
