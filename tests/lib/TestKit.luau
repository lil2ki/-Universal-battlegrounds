--!strict
-- TestKit : mini-cadre de test pour Lune (aucune dépendance externe).

export type T = {
	test: (name: string, fn: () -> ()) -> (),
	eq: (actual: any, expected: any, message: string?) -> (),
	ok: (condition: any, message: string?) -> (),
	throws: (fn: () -> (), message: string?) -> (),
}

local TestKit = {}

function TestKit.newSuite(suiteName: string, out: { passed: number, failed: number, failures: { string } }): T
	local t = {} :: T

	function t.eq(actual: any, expected: any, message: string?)
		if actual ~= expected then
			error(string.format("%s : attendu %s, obtenu %s", message or "eq", tostring(expected), tostring(actual)), 2)
		end
	end

	function t.ok(condition: any, message: string?)
		if not condition then
			error(message or "condition fausse", 2)
		end
	end

	function t.throws(fn: () -> (), message: string?)
		local success = pcall(fn)
		if success then
			error(message or "une erreur était attendue", 2)
		end
	end

	function t.test(name: string, fn: () -> ())
		local success, err = pcall(fn)
		if success then
			out.passed += 1
			print(string.format("  ok    %s > %s", suiteName, name))
		else
			out.failed += 1
			local line = string.format("%s > %s : %s", suiteName, name, tostring(err))
			table.insert(out.failures, line)
			print("  ECHEC " .. line)
		end
	end

	return t
end

return TestKit
