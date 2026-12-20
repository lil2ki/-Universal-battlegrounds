--!strict
-- Cohérence de Config.Audio avec la liste d'assets (alpha-assets.md) : repli, groupes, priorités, durées.
local AudioConfig = require("../src/shared/Config/Audio")

return function(t)
	t.test("chaque son : groupe, priorité et repli valides", function()
		local count = 0
		for id, def in AudioConfig.Sounds do
			count += 1
			t.ok(string.match(id, "^UB_Sfx_%u%w*_%u%w*$") ~= nil, id)
			t.ok(AudioConfig.Groups[def.Group] ~= nil, id .. " groupe")
			t.ok(AudioConfig.Priority[def.Priority] ~= nil, id .. " priorité")
			t.ok(def.Volume >= AudioConfig.VolumeMin and def.Volume <= AudioConfig.VolumeMax, id .. " volume")
			local fallback = def.Fallback
			t.ok(
				fallback == "silent" or fallback == "blip" or AudioConfig.Sounds[fallback] ~= nil,
				id .. " repli " .. tostring(fallback)
			)
		end
		t.ok(count > 0)
	end)

	t.test("les alertes d'ultime ont la priorité maximale", function()
		local top = 0
		for _, rank in AudioConfig.Priority do
			top = math.max(top, rank)
		end
		for _, id in { "UB_Sfx_RubberBrawlerColossusFist_Inflate", "UB_Sfx_VoidSorcererImplosion_Charge" } do
			t.eq(AudioConfig.Priority[AudioConfig.Sounds[id].Priority], top, id)
		end
	end)

	t.test("la musique est moins forte que les effets (impacts audibles)", function()
		t.ok(AudioConfig.Groups.Music.Volume < AudioConfig.Groups.Sfx.Volume)
	end)

	t.test("pas de cycle de repli : tout se résout en silence ou Blip dans la profondeur permise", function()
		for id, def in AudioConfig.Sounds do
			local current, depth = def.Fallback, 0
			while current ~= "silent" and current ~= "blip" do
				depth += 1
				t.ok(depth <= AudioConfig.Placeholder.MaxFallbackDepth, id)
				current = AudioConfig.Sounds[current].Fallback
			end
		end
	end)
end
