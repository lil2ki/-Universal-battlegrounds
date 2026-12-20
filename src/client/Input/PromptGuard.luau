--!strict
-- Input/PromptGuard : PO-05 (alpha-ux.md §3.3). E est à la fois la touche de dash (D-13) et celle des bornes
-- (ProximityPrompt). Près d'une borne, le prompt a la priorité : la liaison du dash (T-009) appelle
-- PromptGuard.isKeyClaimed(Enum.KeyCode.E) et ne lance pas de dash si true.
-- Suit les prompts visibles via ProximityPromptService (signaux, pas de boucle).

local ProximityPromptService = game:GetService("ProximityPromptService")

local PromptGuard = {}

local shown: { [ProximityPrompt]: boolean } = {}
local started = false

local function start()
	if started then
		return
	end
	started = true
	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		shown[prompt] = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		shown[prompt] = nil
	end)
end

-- true si un prompt visible et actif utilise cette touche clavier.
function PromptGuard.isKeyClaimed(keyCode: Enum.KeyCode): boolean
	start()
	for prompt in shown do
		if prompt.Parent == nil then
			shown[prompt] = nil
		elseif prompt.Enabled and prompt.KeyboardKeyCode == keyCode then
			return true
		end
	end
	return false
end

PromptGuard.start = start

return PromptGuard
