--!strict
local Lifecycle = require("../src/shared/Lifecycle")

local function immediate(fn: () -> ())
	fn()
end

return function(t)
	t.test("Init de tous les modules avant tout Start", function()
		local calls = {}
		local function make(name: string)
			return {
				Init = function()
					table.insert(calls, "init:" .. name)
				end,
				Start = function()
					table.insert(calls, "start:" .. name)
				end,
			}
		end
		local report = Lifecycle.run({
			{ name = "BService", module = make("B") },
			{ name = "AService", module = make("A") },
		}, immediate, function() end)
		t.eq(table.concat(calls, ","), "init:A,init:B,start:A,start:B")
		t.eq(#report.started, 2)
	end)

	t.test("une erreur d'Init est isolée et le module n'est pas démarré", function()
		local logs = {}
		local started = false
		local report = Lifecycle.run(
			{
				{
					name = "BrokenService",
					module = {
						Init = function()
							error("boom")
						end,
						Start = function()
							started = true
						end,
					},
				},
				{ name = "OkService", module = { Start = function() end } },
			},
			immediate,
			function(message)
				table.insert(logs, message)
			end
		)
		t.eq(started, false)
		t.eq(report.failed[1], "BrokenService")
		t.eq(report.started[1], "OkService")
		t.eq(#logs, 1)
	end)

	t.test("une erreur de Start est journalisée sans bloquer les autres", function()
		local other = false
		local report = Lifecycle.run({
			{ name = "AService", module = {
				Start = function()
					error("start ko")
				end,
			} },
			{ name = "BService", module = {
				Start = function()
					other = true
				end,
			} },
		}, immediate, function() end)
		t.eq(other, true)
		t.eq(report.failed[1], "AService")
	end)

	-- AG-09 T-005 AN-03 : un module dont Start échoue n'est jamais compté comme démarré.
	t.test("un Start en erreur n'est pas compté dans started (AG-09 AN-03)", function()
		local report = Lifecycle.run({
			{ name = "AService", module = {
				Start = function()
					error("start ko")
				end,
			} },
			{ name = "BService", module = { Start = function() end } },
			{ name = "CService", module = {
				Init = function()
					error("init ko")
				end,
			} },
		}, immediate, function() end)
		t.eq(table.concat(report.started, ","), "BService")
		t.eq(table.concat(report.failed, ","), "CService,AService")
		t.eq(table.concat(report.initialized, ","), "AService,BService")
	end)

	t.test("un Start qui échoue après une attente est retiré de started (AG-09 AN-03)", function()
		local pending: { () -> () } = {}
		local function deferred(fn: () -> ())
			table.insert(pending, fn)
		end
		local logs = {}
		local report = Lifecycle.run(
			{
				{ name = "AService", module = {
					Start = function()
						error("plus tard")
					end,
				} },
				{ name = "BService", module = { Start = function() end } },
			},
			deferred,
			function(message)
				table.insert(logs, message)
			end
		)
		t.eq(table.concat(report.started, ","), "AService,BService", "avant l'exécution des Start")
		t.eq(#report.failed, 0)
		for _, fn in pending do
			fn()
		end
		t.eq(table.concat(report.started, ","), "BService", "après l'échec")
		t.eq(table.concat(report.failed, ","), "AService")
		t.eq(#logs, 1)
	end)
end
