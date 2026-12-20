--!strict
-- Lanceur des tests Lune : exécute tests/*.spec.luau. Code de sortie 1 si un test échoue.
-- Usage (racine du dépôt) : lune run tests/run.luau

local fs = require("@lune/fs")
local process = require("@lune/process")

local TestKit = require("./lib/TestKit")

local out = { passed = 0, failed = 0, failures = {} }

local files = fs.readDir("tests")
table.sort(files)
for _, file in files do
	local suiteName = string.match(file, "^(.+)%.spec%.luau$")
	if suiteName then
		print(suiteName)
		local spec = (require :: any)("./" .. suiteName .. ".spec")
		spec(TestKit.newSuite(suiteName, out))
	end
end

print(string.format("\nTests : %d réussi(s), %d échec(s)", out.passed, out.failed))
if out.failed > 0 then
	for _, line in out.failures do
		print("  - " .. line)
	end
	process.exit(1)
end
