--!strict
-- UI/UIState : état partagé de l'interface (T-012). Module pur (testé sous Lune, tests/UIState.spec.luau).
-- RG-NAV-01 : un seul menu de UB_MenuGui ouvert ; en ouvrir un ferme le précédent.
-- RG-NAV-03 : menu ouvert => Input/Actions bloqué (motif "Menu").
-- RG-NAV-12 : motifs de masquage du bloc tactile ("Menu", "Cinematic", "Mvp", "End", "TrainingPanel") ;
-- le HUD est masqué pour "Cinematic", "Mvp" et "End".
-- Drapeaux (sans masquage) : états d'affichage partagés entre couches, par exemple "Prep" (préparation d'un round :
-- bloc tactile à 0,5 et sans effet, alpha-ux.md §3.8), posé par OverlayController et lu par TouchController.
-- Toasts (§1.8) : UIState.toast(key, args) ; ToastController les affiche. Contexte : attribut UB_Context.

local Actions = require("../../Input/Actions")

export type MenuHandlers = { open: () -> (), close: () -> () }

local UIState = {}

local HUD_REASONS = { Cinematic = true, Mvp = true, End = true }

local menus: { [string]: MenuHandlers } = {}
local current: string? = nil
local reasons: { [string]: boolean } = {}
local context: string? = nil
local menuListeners: { (name: string?) -> () } = {}
local reasonListeners: { () -> () } = {}
local toastListeners: { (key: string, args: { [string]: any }?) -> () } = {}
local contextListeners: { (context: string?) -> () } = {}
local flags: { [string]: boolean } = {}
local flagListeners: { () -> () } = {}

local function emit(list: { any }, ...: any)
	for _, listener in table.clone(list) do
		listener(...)
	end
end

local function subscribe(list: { any }, listener: any): () -> ()
	table.insert(list, listener)
	return function()
		local index = table.find(list, listener)
		if index then
			table.remove(list, index)
		end
	end
end

function UIState.registerMenu(name: string, handlers: MenuHandlers)
	menus[name] = handlers
end

function UIState.hasMenu(name: string): boolean
	return menus[name] ~= nil
end

function UIState.setReason(reason: string, active: boolean)
	local before = reasons[reason] == true
	if before == active then
		return
	end
	reasons[reason] = if active then true else nil
	emit(reasonListeners)
end

function UIState.hasReason(reason: string): boolean
	return reasons[reason] == true
end

-- Drapeau sans masquage (ne change ni touchHidden ni hudHidden).
function UIState.setFlag(name: string, active: boolean)
	local before = flags[name] == true
	if before == active then
		return
	end
	flags[name] = if active then true else nil
	emit(flagListeners)
end

function UIState.hasFlag(name: string): boolean
	return flags[name] == true
end

function UIState.onFlagsChanged(listener: () -> ()): () -> ()
	return subscribe(flagListeners, listener)
end

function UIState.touchHidden(): boolean
	return next(reasons) ~= nil
end

function UIState.hudHidden(): boolean
	for reason in reasons do
		if HUD_REASONS[reason] then
			return true
		end
	end
	return false
end

function UIState.onReasonsChanged(listener: () -> ()): () -> ()
	return subscribe(reasonListeners, listener)
end

-- Ouvre un menu (ferme le précédent). Retourne false si le menu est inconnu.
function UIState.openMenu(name: string): boolean
	local handlers = menus[name]
	if handlers == nil then
		return false
	end
	if current == name then
		return true
	end
	local previous = current
	if previous ~= nil then
		current = nil
		menus[previous].close()
	end
	current = name
	Actions.setBlocked("Menu", true)
	UIState.setReason("Menu", true)
	handlers.open()
	emit(menuListeners, name)
	return true
end

-- Ferme le menu ouvert (ou `name` s'il est ouvert). Retour au hub.
function UIState.closeMenu(name: string?)
	if current == nil or (name ~= nil and name ~= current) then
		return
	end
	local closing = current :: string
	current = nil
	menus[closing].close()
	Actions.setBlocked("Menu", false)
	UIState.setReason("Menu", false)
	emit(menuListeners, nil)
end

function UIState.currentMenu(): string?
	return current
end

function UIState.onMenuChanged(listener: (name: string?) -> ()): () -> ()
	return subscribe(menuListeners, listener)
end

function UIState.toast(key: string, args: { [string]: any }?)
	emit(toastListeners, key, args)
end

function UIState.onToast(listener: (key: string, args: { [string]: any }?) -> ()): () -> ()
	return subscribe(toastListeners, listener)
end

function UIState.setContext(value: string?)
	if value == context then
		return
	end
	context = value
	emit(contextListeners, value)
end

function UIState.getContext(): string?
	return context
end

function UIState.onContextChanged(listener: (context: string?) -> ()): () -> ()
	return subscribe(contextListeners, listener)
end

-- Tests uniquement.
function UIState._reset()
	table.clear(menus)
	table.clear(reasons)
	table.clear(menuListeners)
	table.clear(reasonListeners)
	table.clear(toastListeners)
	table.clear(contextListeners)
	table.clear(flags)
	table.clear(flagListeners)
	current = nil
	context = nil
end

return UIState
