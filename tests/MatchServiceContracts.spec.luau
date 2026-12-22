--!strict
-- T-011 : contrôle statique de l'adaptateur Roblox MatchService (non exécutable sous Lune), par lecture du source.
-- Gardes de non-régression des décisions AG-00 du 20/12/2026 (S-04, S-07) et du 22/12/2026 (contrats 1 à 3) :
--   * S-07 : CharacterAutoLoads = false, et un seul appel à LoadCharacter (dans un task.spawn) ;
--   * S-04 : aucune écriture d'Anchored ; gel par Pin, motif MatchFreeze ;
--   * contrat 1 : Pin.refresh après tout placement d'un personnage figé (dans `pivot`) ;
--   * contrat 2 : FighterService.clearFor appelé à un seul endroit (primitive clearAbilities de l'exécuteur) ;
--   * contrat 3 : clé de Pin toujours le Player (`player`).
local fs = require("@lune/fs")

local SOURCE = "src/server/Services/Match/MatchService.luau"

-- Retire les commentaires (`--` jusqu'à la fin de la ligne) ; `keepStrings` faux : vide aussi les chaînes.
local function strip(text: string, keepStrings: boolean): string
	local out = {}
	for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
		local buffer, i, quote = {}, 1, nil
		while i <= #line do
			local c = string.sub(line, i, i)
			if quote then
				if c == "\\" then
					table.insert(buffer, if keepStrings then string.sub(line, i, i + 1) else "  ")
					i += 2
					continue
				end
				if c == quote then
					quote = nil
					table.insert(buffer, c)
				else
					table.insert(buffer, if keepStrings then c else " ")
				end
			elseif c == '"' or c == "'" or c == "`" then
				quote = c
				table.insert(buffer, c)
			elseif string.sub(line, i, i + 1) == "--" then
				break
			else
				table.insert(buffer, c)
			end
			i += 1
		end
		table.insert(out, table.concat(buffer))
	end
	return table.concat(out, "\n")
end

local function count(text: string, pattern: string): number
	local n = 0
	for _ in string.gmatch(text, pattern) do
		n += 1
	end
	return n
end

-- Corps de la fonction locale `name` (de sa déclaration à la ligne « end » en début de ligne).
local function body(code: string, name: string): string?
	local start = string.find(code, "local function " .. name .. "%(")
	if start == nil then
		return nil
	end
	local stop = string.find(code, "\nend\n", start, true)
	return string.sub(code, start, stop or #code)
end

return function(t)
	local raw = fs.readFile(SOURCE)
	local code = strip(raw, false) -- sans commentaires ni contenu des chaînes
	local withStrings = strip(raw, true) -- sans commentaires, chaînes conservées

	t.test("S-07 : CharacterAutoLoads = false ; un seul LoadCharacter, lancé dans un task.spawn", function()
		t.eq(count(code, "Players%.CharacterAutoLoads%s*=%s*false"), 1)
		t.eq(count(code, "LoadCharacter"), 1, "un seul appel")
		local spawn = body(code, "spawnCharacter")
		t.ok(spawn ~= nil and string.find(spawn, "task.spawn", 1, true) ~= nil, "dans spawnCharacter, sous task.spawn")
		t.ok(string.find(spawn :: string, "LoadCharacter", 1, true) ~= nil)
	end)

	t.test("S-04 : aucune écriture d'Anchored ; gel et dégel par Pin (MatchFreeze)", function()
		t.eq(count(code, "Anchored"), 0)
		t.eq(count(code, "Pin%.acquire%(player, Pin%.Reasons%.MatchFreeze%)"), 1)
		t.eq(count(code, "Pin%.release%(player, Pin%.Reasons%.MatchFreeze%)"), 1)
	end)

	t.test("contrat 1 : Pin.refresh après tout placement d'un personnage figé", function()
		local pivot = body(code, "pivot") :: string
		t.ok(pivot ~= nil, "fonction pivot")
		local move = string.find(pivot, "PivotTo", 1, true) :: number
		local refresh = string.find(pivot, "Pin.refresh(player)", 1, true) :: number
		t.ok(move ~= nil and refresh ~= nil and move < refresh, "refresh après PivotTo")
		t.ok(string.find(pivot, "if frozen[player] then", 1, true) ~= nil, "seulement si figé")
		-- Seuls deux autres déplacements directs existent : pivot lui-même et la poussée hors d'un disque (hub).
		t.eq(count(code, "PivotTo"), 4, "PivotTo : 2 dans pivot, 1 dans pushOut, 1 mannequin Mobile")
	end)

	t.test("contrat 2 : FighterService.clearFor appelé à un seul endroit (primitive clearAbilities)", function()
		t.eq(count(withStrings, '"clearFor"'), 1)
		t.eq(count(code, "[%.:]clearFor"), 0, "jamais d'appel direct")
		local world = body(code, "newWorld") :: string
		t.ok(world ~= nil and string.find(body(withStrings, "newWorld") :: string, '"clearFor"', 1, true) ~= nil)
	end)

	t.test("contrat 3 : la clé de Pin est toujours le Player", function()
		local calls = 0
		for name, arg in string.gmatch(code, "Pin%.(%a+)%(([%w_]+)") do
			if name ~= "Reasons" then
				calls += 1
				t.eq(arg, "player", "Pin." .. name)
			end
		end
		t.ok(calls >= 4, "acquire, release, refresh (pivot et apparition)")
	end)

	t.test("S-05 : départ détaché après routeLeave ; appartenance exigée au relevé et à l'apparition", function()
		local removing = body(code, "onPlayerRemoving") :: string
		t.ok(removing ~= nil, "onPlayerRemoving")
		local leave = string.find(removing, "registry:routeLeave(player.UserId)", 1, true) :: number
		local detach = string.find(removing, "registry:detach(player.UserId)", 1, true) :: number
		t.ok(leave ~= nil and detach ~= nil and leave < detach, "detach après routeLeave")
		for _, name in { "pollPlayer", "placeCharacter", "onDied" } do
			local fn = body(code, name) :: string
			t.ok(fn ~= nil and string.find(fn, "Survey.memberFlow(registry", 1, true) ~= nil, name .. " : memberFlow")
			t.ok(string.find(fn, "registry:matchOf", 1, true) == nil, name .. " : jamais matchOf seul")
		end
	end)

	t.test("S-01 : pas des matchs par Executor.stepAll ; un pcall par joueur dans le relevé", function()
		t.ok(string.find(body(code, "stepMatches") :: string, "Executor.stepAll(", 1, true) ~= nil)
		local poll = body(code, "poll") :: string
		t.ok(string.find(poll, "pcall(pollPlayer, player, t)", 1, true) ~= nil, "pcall par joueur")
		t.ok(string.find(poll, "pcall(matchmaker.step, matchmaker, t)", 1, true) ~= nil, "pas des disques protégé")
		t.ok(string.find(body(code, "handleQueueEvents") :: string, "pcall(handleQueueEvent, event)", 1, true) ~= nil)
		t.eq(count(code, "executeCommands"), 0, "ancienne boucle de commandes supprimée")
	end)
end
