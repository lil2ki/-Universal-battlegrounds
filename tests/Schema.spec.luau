--!strict
local roblox = require("@lune/roblox")
local Schema = require("../src/shared/Net/Schema")
local Remotes = require("../src/shared/Net/Remotes")

local Vector3 = roblox.Vector3

return function(t)
	local spec = Schema.struct({
		step = Schema.integer(1, 4),
		aim = Schema.vector3({ maxMagnitude = 1.01 }),
		label = Schema.optional(Schema.string(8)),
	})

	t.test("accepte un payload valide", function()
		t.eq(Schema.validate(spec, { step = 2, aim = Vector3.new(0, 0, -1) }), true)
		t.eq(Schema.validate(spec, { step = 4, aim = Vector3.new(1, 0, 0), label = "abc" }), true)
	end)

	t.test("refuse un champ manquant", function()
		local ok, path = Schema.validate(spec, { step = 1 })
		t.eq(ok, false)
		t.eq(path, "payload.aim")
	end)

	t.test("refuse un mauvais type", function()
		local ok, path = Schema.validate(spec, { step = "1", aim = Vector3.new(0, 0, 1) })
		t.eq(ok, false)
		t.eq(path, "payload.step")
		t.eq(Schema.validate(spec, "texte"), false, "payload non table")
		t.eq(Schema.validate(spec, nil), false, "payload absent")
	end)

	t.test("refuse un champ en trop", function()
		local ok, path = Schema.validate(spec, { step = 1, aim = Vector3.new(0, 0, 1), damage = 999 })
		t.eq(ok, false)
		t.eq(path, "payload.damage")
	end)

	t.test("refuse les clés non textuelles", function()
		t.eq(Schema.validate(spec, { 1, 2, 3 }), false)
	end)

	t.test("refuse hors bornes, non entier, NaN et infini", function()
		local aim = Vector3.new(0, 0, 1)
		t.eq(Schema.validate(spec, { step = 5, aim = aim }), false, "> max")
		t.eq(Schema.validate(spec, { step = 0, aim = aim }), false, "< min")
		t.eq(Schema.validate(spec, { step = 1.5, aim = aim }), false, "non entier")
		t.eq(Schema.validate(spec, { step = 0 / 0, aim = aim }), false, "NaN")
		t.eq(Schema.validate(spec, { step = math.huge, aim = aim }), false, "infini")
	end)

	t.test("refuse un vecteur trop long ou non fini", function()
		t.eq(Schema.validate(spec, { step = 1, aim = Vector3.new(0, 0, 50) }), false, "norme")
		t.eq(Schema.validate(spec, { step = 1, aim = Vector3.new(0 / 0, 0, 0) }), false, "NaN")
		t.eq(Schema.validate(spec, { step = 1, aim = { X = 0, Y = 0, Z = 1 } }), false, "faux vecteur")
	end)

	t.test("borne les coordonnées d'une position", function()
		local pos = Schema.vector3({ maxCoordinate = 100 })
		t.eq(Schema.validate(pos, Vector3.new(10, 20, 30)), true)
		t.eq(Schema.validate(pos, Vector3.new(10, 1e6, 30)), false)
	end)

	t.test("refuse une chaîne trop longue", function()
		local ok, path = Schema.validate(spec, { step = 1, aim = Vector3.new(0, 0, 1), label = "123456789" })
		t.eq(ok, false)
		t.eq(path, "payload.label")
	end)

	t.test("enum, union, array, none", function()
		local e = Schema.enum({ "Offensive", "Lateral" })
		t.eq(Schema.validate(e, "Lateral"), true)
		t.eq(Schema.validate(e, "Teleport"), false)

		local u = Schema.union({ Schema.boolean(), Schema.number({ min = 0, max = 1 }) })
		t.eq(Schema.validate(u, true), true)
		t.eq(Schema.validate(u, 0.5), true)
		t.eq(Schema.validate(u, 2), false)
		t.eq(Schema.validate(u, "x"), false)

		local a = Schema.array(Schema.string(4), 2)
		t.eq(Schema.validate(a, { "a", "b" }), true)
		t.eq(Schema.validate(a, { "a", "b", "c" }), false, "trop d'éléments")
		t.eq(Schema.validate(a, { "a", nil, "c" } :: any), false, "trou")
		t.eq(Schema.validate(a, { x = "a" }), false, "pas une liste")

		t.eq(Schema.validate(Schema.none(), nil), true)
		t.eq(Schema.validate(Schema.none(), 1), false)
	end)

	t.test("instance : type et classe", function()
		local i = Schema.instance("Model")
		t.eq(Schema.validate(i, roblox.Instance.new("Model")), true)
		t.eq(Schema.validate(i, roblox.Instance.new("Part")), false, "mauvaise classe")
		t.eq(Schema.validate(i, { Name = "Model" }), false, "table déguisée")
	end)

	t.test("direction : refuse le vecteur nul et les normes dégénérées (AG-10, .Unit = NaN)", function()
		local dir = Schema.vector3({ minMagnitude = 0.99, maxMagnitude = 1.01 })
		t.eq(Schema.validate(dir, Vector3.new(0, 0, -1)), true, "unitaire")
		t.eq(Schema.validate(dir, Vector3.new(0, 0, 0)), false, "nul")
		t.eq(Schema.validate(dir, Vector3.new(0, 0, 1e-6)), false, "quasi nul")
		t.eq(Schema.validate(dir, Vector3.new(0.5, 0, 0)), false, "trop court")
		t.eq(Schema.validate(dir, Vector3.new(0 / 0, 0, 1)), false, "NaN")
	end)

	-- AG-09 T-005 AN-02 : sans bornes ni contrainte d'entier, seul le test de finitude refuse NaN et ±infini.
	-- Ce test échoue si isFiniteNumber est affaibli en `type(v) == "number"`.
	t.test("nombre sans bornes : refuse NaN et ±infini, accepte tout nombre fini (AG-09 AN-02)", function()
		local free = Schema.number()
		t.eq(Schema.validate(free, 0 / 0), false, "NaN")
		t.eq(Schema.validate(free, math.huge), false, "+infini")
		t.eq(Schema.validate(free, -math.huge), false, "-infini")
		t.eq(Schema.validate(free, 0), true, "zéro")
		t.eq(Schema.validate(free, -2.5), true, "négatif décimal")
		t.eq(Schema.validate(free, 1e300), true, "grand fini")
		t.eq(Schema.validate(Schema.union({ Schema.string(8), free }), 0 / 0), false, "NaN dans une union")
	end)

	t.test("AdminCommand : args numériques NaN et ±infini refusés (AG-09 AN-02)", function()
		local admin = (Remotes.byName.AdminCommand :: any).schema
		t.eq(Schema.validate(admin, { command = "noop", args = { 3 } }), true, "nombre fini")
		local ok, path = Schema.validate(admin, { command = "noop", args = { 0 / 0 } })
		t.eq(ok, false, "NaN")
		t.eq(path, "payload.args[1]")
		t.eq(Schema.validate(admin, { command = "noop", args = { math.huge } }), false, "+infini")
		t.eq(Schema.validate(admin, { command = "noop", args = { "a", -math.huge } }), false, "-infini")
	end)

	t.test("refuse un type de spécification inconnu", function()
		t.eq(Schema.validate({ kind = "magic" }, 1), false)
	end)
end
