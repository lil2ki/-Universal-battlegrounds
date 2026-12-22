--!strict
-- Input/TouchBehavior : traduit appuis et relâchements des boutons tactiles en actions (§3.10, RG-NAV-11, PO-09).
-- Module pur (testé sous Lune) : l'horloge `now` est fournie par l'appelant ; config = Config.UI.Touch.
-- Garde : maintien (Begin / End). Course : bascule (Begin au 1er appui, End au 2e). Cible : appui court =
-- LockOn, appui long (Config.UI.TooltipHold) = LockOnNext. Attaque maintenue : `repeatDue` dit quand renvoyer.

export type Event = { action: string, phase: "Begin" | "End" }
export type Behavior = {
	press: (self: Behavior, action: string, now: number) -> { Event },
	release: (self: Behavior, action: string, now: number) -> { Event },
	isToggled: (self: Behavior, action: string) -> boolean,
	repeatDue: (self: Behavior, action: string, now: number) -> { Event },
	clear: (self: Behavior) -> { Event },
}

type Config = {
	HoldActions: { [string]: boolean },
	ToggleActions: { [string]: boolean },
	LongPressActions: { [string]: string },
	AttackHoldRepeats: boolean,
	AttackRepeatInterval: number,
}

local TouchBehavior = {}
TouchBehavior.__index = TouchBehavior

local REPEAT_ACTION = "M1"
TouchBehavior.RepeatAction = REPEAT_ACTION -- action répétée quand Attaque est maintenue (PO-09)

function TouchBehavior.new(config: Config, longPress: number): Behavior
	local self = setmetatable({
		config = config,
		longPress = longPress,
		pressedAt = {} :: { [string]: number },
		toggled = {} :: { [string]: boolean },
		lastRepeat = {} :: { [string]: number },
	}, TouchBehavior)
	return (self :: any) :: Behavior
end

function TouchBehavior.press(self: any, action: string, now: number): { Event }
	local config: Config = self.config
	if self.pressedAt[action] ~= nil then
		return {}
	end
	self.pressedAt[action] = now
	if config.ToggleActions[action] then
		if self.toggled[action] then
			self.toggled[action] = nil
			return { { action = action, phase = "End" } }
		end
		self.toggled[action] = true
		return { { action = action, phase = "Begin" } }
	end
	if config.LongPressActions[action] ~= nil then
		return {} -- décidé au relâchement (court ou long)
	end
	self.lastRepeat[action] = now
	return { { action = action, phase = "Begin" } }
end

function TouchBehavior.release(self: any, action: string, now: number): { Event }
	local config: Config = self.config
	local pressedAt = self.pressedAt[action]
	if pressedAt == nil then
		return {}
	end
	self.pressedAt[action] = nil
	self.lastRepeat[action] = nil
	if config.ToggleActions[action] then
		return {}
	end
	local longName = config.LongPressActions[action]
	if longName ~= nil then
		local name = if now - pressedAt >= self.longPress then longName else action
		return { { action = name, phase = "Begin" }, { action = name, phase = "End" } }
	end
	return { { action = action, phase = "End" } }
end

function TouchBehavior.isToggled(self: any, action: string): boolean
	return self.toggled[action] == true
end

-- Attaque maintenue (PO-09) : End puis Begin à chaque intervalle, tant que le doigt reste posé.
function TouchBehavior.repeatDue(self: any, action: string, now: number): { Event }
	local config: Config = self.config
	if action ~= REPEAT_ACTION or not config.AttackHoldRepeats then
		return {}
	end
	local last = self.lastRepeat[action]
	if self.pressedAt[action] == nil or last == nil or now - last < config.AttackRepeatInterval then
		return {}
	end
	self.lastRepeat[action] = now
	return { { action = action, phase = "End" }, { action = action, phase = "Begin" } }
end

-- Menu ouvert ou bloc masqué : tout relâcher (y compris les bascules).
function TouchBehavior.clear(self: any): { Event }
	local events = {}
	for action in self.pressedAt do
		if not self.config.ToggleActions[action] and self.config.LongPressActions[action] == nil then
			table.insert(events, { action = action, phase = "End" })
		end
	end
	for action in self.toggled do
		table.insert(events, { action = action, phase = "End" })
	end
	table.clear(self.pressedAt)
	table.clear(self.toggled)
	table.clear(self.lastRepeat)
	return events
end

return TouchBehavior
