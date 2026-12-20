--!strict
-- Input/Actions : bus d'actions de combat nommées (T-012 ; FON-NAV-008, FON-NAV-010, RG-NAV-03, RG-NAV-11).
-- Les boutons tactiles (Controllers/UI/TouchController) et, si T-009 le souhaite, ses liaisons clavier PUBLIENT
-- ici ; les contrôleurs Combat et Dash (T-009) S'ABONNENT. Aucune logique de combat ici.
-- Module pur (aucun accès à `game`), testé sous Lune (tests/UIActions.spec.luau).
--
-- API STABLE (contrat T-009 / T-012 ; ajouts possibles, aucune suppression ni renommage) :
--   Actions.Names                         liste gelée des actions (ActionName ci-dessous)
--   Actions.bind(name, handler) -> unbind  handler(phase: "Begin" | "End", source: "Keyboard" | "Touch" | "Gamepad")
--   Actions.fire(name, phase, source) -> boolean   true si au moins un abonné l'a reçue
--   Actions.isHeld(name) -> boolean       action maintenue (Begin reçu, End pas encore)
--   Actions.isBlocked() -> boolean        un menu ou une cinématique bloque les entrées (RG-NAV-03, RG-NAV-12)
--   Actions.setBlocked(reason, blocked)   posé par l'UI ; à la pose, chaque action maintenue reçoit "End"
--   Actions.reject(name)                  T-009 signale un refus (cooldown, état, IntentResult)
--   Actions.onRejected(fn) -> unbind      l'UI fait vibrer le bouton tactile (§3.10)
--   Actions.isKnown(name), Actions.setLogger(fn), Actions._reset() (tests)
-- Sémantique : "Begin" = appui, "End" = relâchement. Garde (Block) en maintien, Course (Sprint) en bascule :
-- le bouton tactile envoie Begin au 1er appui et End au 2e. Cible : appui court = LockOn, appui long (0,4 s)
-- = LockOnNext. Attaque maintenue (PO-09, Config.UI.Touch.AttackHoldRepeats) : End puis Begin à chaque
-- cadence. Saut : le bouton tactile met aussi Humanoid.Jump = true. Une liaison clavier T-009 doit ignorer
-- ses entrées si Actions.isBlocked() (menu ouvert) et, pour le dash, si Input/PromptGuard.isKeyClaimed(touche)
-- (PO-05 : priorité au ProximityPrompt d'une borne).

export type ActionName =
	"M1"
	| "Heavy"
	| "Block"
	| "Dash"
	| "Ability1"
	| "Ability2"
	| "Ability3"
	| "Ability4"
	| "Ultimate"
	| "Sprint"
	| "LockOn"
	| "LockOnNext"
	| "Jump"
export type Phase = "Begin" | "End"
export type Source = "Keyboard" | "Touch" | "Gamepad"
export type Handler = (phase: Phase, source: Source) -> ()

local Actions = {}

Actions.Names = table.freeze({
	"M1",
	"Heavy",
	"Block",
	"Dash",
	"Ability1",
	"Ability2",
	"Ability3",
	"Ability4",
	"Ultimate",
	"Sprint",
	"LockOn",
	"LockOnNext",
	"Jump",
}) :: { ActionName }

local known: { [string]: boolean } = {}
for _, name in Actions.Names do
	known[name] = true
end

local handlers: { [string]: { Handler } } = {}
local rejectHandlers: { (name: ActionName) -> () } = {}
local blockers: { [string]: boolean } = {}
local held: { [string]: boolean } = {}
local log: (message: string) -> () = print

local function isBlocked(): boolean
	return next(blockers) ~= nil
end

function Actions.isKnown(name: string): boolean
	return known[name] == true
end

-- Journalisation injectée (warn en jeu) ; print par défaut sous Lune.
function Actions.setLogger(logger: (message: string) -> ())
	log = logger
end

function Actions.bind(name: ActionName, handler: Handler): () -> ()
	assert(known[name], "Actions.bind : action inconnue : " .. tostring(name))
	local list = handlers[name]
	if list == nil then
		list = {}
		handlers[name] = list
	end
	table.insert(list, handler)
	return function()
		local index = table.find(list, handler)
		if index then
			table.remove(list, index)
		end
	end
end

-- Publie une action. Retourne true si au moins un abonné l'a reçue.
-- Bloquée (menu ouvert, RG-NAV-03) : un "Begin" est ignoré ; un "End" d'une action en cours est toujours
-- délivré, pour qu'une garde maintenue ne reste jamais bloquée.
function Actions.fire(name: ActionName, phase: Phase, source: Source): boolean
	assert(known[name], "Actions.fire : action inconnue : " .. tostring(name))
	if phase == "Begin" then
		if isBlocked() then
			return false
		end
		held[name] = true
	else
		if not held[name] then
			return false
		end
		held[name] = nil
	end
	local list = handlers[name]
	if list == nil or #list == 0 then
		return false
	end
	for _, handler in table.clone(list) do
		local ok, err = pcall(handler, phase, source)
		if not ok then
			log(string.format("[Actions] %s %s : %s", name, phase, tostring(err)))
		end
	end
	return true
end

function Actions.isHeld(name: ActionName): boolean
	return held[name] == true
end

-- Pose ou retire un motif de blocage (ex. "Menu", "Cinematic"). À la pose, les actions maintenues reçoivent "End".
function Actions.setBlocked(reason: string, blocked: boolean, source: Source?)
	if blocked then
		blockers[reason] = true
		for name in table.clone(held) do
			Actions.fire(name :: ActionName, "End", source or "Keyboard")
		end
	else
		blockers[reason] = nil
	end
end

function Actions.isBlocked(): boolean
	return isBlocked()
end

function Actions.reject(name: ActionName)
	for _, handler in table.clone(rejectHandlers) do
		pcall(handler, name)
	end
end

function Actions.onRejected(handler: (name: ActionName) -> ()): () -> ()
	table.insert(rejectHandlers, handler)
	return function()
		local index = table.find(rejectHandlers, handler)
		if index then
			table.remove(rejectHandlers, index)
		end
	end
end

-- Tests uniquement : remet le bus à zéro.
function Actions._reset()
	table.clear(handlers)
	table.clear(rejectHandlers)
	table.clear(blockers)
	table.clear(held)
	log = print
end

return Actions
