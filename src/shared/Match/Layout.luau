--!strict
-- Match/Layout : géométrie de la carte grise calculée depuis Config.Pvp (FON-HUB-001, -002, -004 ; D-18 A). Pur.
-- Positions en tables { X, Y, Z } (sans Vector3, testables sous Lune). Sol du hub et des arènes : Y = 0.
-- Utilisé par src/server/World (construction) et par MatchService (disques, apparitions, podium).

export type Vec = { X: number, Y: number, Z: number }
export type Disc = { id: string, mode: string, center: Vec, radius: number, height: number }
export type Dummy = { kind: string, position: Vec }
export type Arena = {
	id: string,
	design: string,
	center: Vec,
	size: number,
	covers: { any },
}

local Layout = {}

local function vec(x: number, y: number, z: number): Vec
	return { X = x, Y = y, Z = z }
end

local function circle(count: number, radius: number, fullTurnDeg: number): { Vec }
	local out = {}
	for i = 1, count do
		local angle = math.rad(fullTurnDeg) * (i - 1) / count
		table.insert(out, vec(math.cos(angle) * radius, 0, math.sin(angle) * radius))
	end
	return out
end

-- Points d'apparition du hub (cercle de la place centrale, FON-HUB-001).
function Layout.hubSpawns(pvp: any): { Vec }
	local world = pvp.World
	return circle(world.Hub.Spawns.Count, world.Hub.Spawns.Radius, world.FullTurnDeg)
end

-- Disques du hub, répartis sur un cercle autour de la place (rayon et hauteur du cylindre de détection : Discs).
function Layout.discs(pvp: any): { Disc }
	local world = pvp.World
	local defs = world.Hub.Discs
	local centers = circle(#defs, world.Hub.DiscRingRadius, world.FullTurnDeg)
	local out = {}
	for i, def in defs do
		table.insert(out, {
			id = def.Id,
			mode = def.Mode,
			center = centers[i],
			radius = pvp.Discs.Radius[def.Mode],
			height = pvp.Discs.Height,
		})
	end
	return out
end

-- Zone Training et mannequins alignés, centrés sur la zone (FON-HUB-002).
function Layout.training(pvp: any): { center: Vec, size: { X: number, Z: number }, dummies: { Dummy } }
	local world = pvp.World
	local cfg = world.Hub.Training
	local center = vec(cfg.Center.X, 0, cfg.Center.Z)
	local dummies = {}
	local count = #cfg.Dummies
	for i, kind in cfg.Dummies do
		local offset = (i - 1 - (count - 1) * world.HalfFactor) * cfg.DummySpacing
		table.insert(dummies, { kind = kind, position = vec(center.X + offset, 0, center.Z) })
	end
	return { center = center, size = { X = cfg.Size.X, Z = cfg.Size.Z }, dummies = dummies }
end

-- Arènes de l'instance, dans l'ordre de Config (FON-HUB-004).
function Layout.arenas(pvp: any): { Arena }
	local out = {}
	for _, def in pvp.Arenas.List do
		local design = pvp.Arenas.Designs[def.Design]
		table.insert(out, {
			id = def.Id,
			design = def.Design,
			center = vec(def.Offset.X, 0, def.Offset.Z),
			size = design.Size,
			covers = design.Covers,
		})
	end
	return out
end

function Layout.arenaById(pvp: any, arenaId: string): Arena?
	for _, arena in Layout.arenas(pvp) do
		if arena.id == arenaId then
			return arena
		end
	end
	return nil
end

-- Point d'apparition (position du HumanoidRootPart) d'un joueur : équipe 1 d'un côté, les autres en face ;
-- `look` = point visé (centre de l'arène, RG : orientation vers le centre).
function Layout.teamSpawn(pvp: any, arena: Arena, team: number, slot: number): (Vec, Vec)
	local arenas, half = pvp.Arenas, pvp.World.HalfFactor
	local side = if team == 1 then -1 else 1
	local spread = (slot - 1 - (arenas.SpawnsPerTeam - 1) * half) * arenas.TeamSpawnSpacing
	local y = arena.center.Y + pvp.Flow.SpawnHeight
	local position = vec(arena.center.X + side * arenas.TeamSpawnDistance, y, arena.center.Z + spread)
	return position, vec(arena.center.X, y, arena.center.Z)
end

-- Dessus du podium MVP de l'arène.
function Layout.podium(pvp: any, arena: Arena): Vec
	local podium = pvp.Arenas.Podium
	return vec(arena.center.X + podium.Side, arena.center.Y + podium.Height, arena.center.Z + podium.Forward)
end

-- Places de la cérémonie : MVP sur le podium ; les `others` autres en arc à OthersArcRadius, face au MVP.
-- Renvoie { position, look } pour le MVP puis pour chaque autre joueur.
function Layout.ceremonySpots(pvp: any, mvp: any, arena: Arena, others: number): ({ position: Vec, look: Vec }, { any })
	local half, fullTurn = pvp.World.HalfFactor, pvp.World.FullTurnDeg
	local top = Layout.podium(pvp, arena)
	local y = top.Y + pvp.Flow.SpawnHeight
	local mvpPos = vec(top.X, y, top.Z)
	local dx, dz = arena.center.X - top.X, arena.center.Z - top.Z
	local length = math.sqrt(dx * dx + dz * dz)
	if length == 0 then
		dx, dz, length = 0, 1, 1
	end
	dx, dz = dx / length, dz / length
	local radius = mvp.Ceremony.OthersArcRadius
	local list = {}
	for i = 1, others do
		local angle = (i / (others + 1) - half) * math.rad(fullTurn * half)
		local c, s = math.cos(angle), math.sin(angle)
		local rx, rz = dx * c - dz * s, dx * s + dz * c
		table.insert(list, { position = vec(mvpPos.X + rx * radius, y, mvpPos.Z + rz * radius), look = mvpPos })
	end
	local first = list[1]
	local mvpLook = if first then first.position else vec(mvpPos.X + dx, y, mvpPos.Z + dz)
	return { position = mvpPos, look = mvpLook }, list
end

-- Cylindre vertical de détection d'un disque (RG-PVP-04 : positions, pas Touched).
function Layout.inCylinder(p: Vec, center: Vec, radius: number, height: number): boolean
	local dx, dz = p.X - center.X, p.Z - center.Z
	local dy = p.Y - center.Y
	return dx * dx + dz * dz <= radius * radius and dy >= 0 and dy <= height
end

-- Volume de jeu d'une arène (S-03, revue AG-10 de T-011) : carré du sol élargi de Arenas.BoundsMargin, du niveau
-- de rattrapage (sol − CatchDepth) au plafond (CeilingHeight) plus la marge. Renvoie (dedans, sous le sol) :
-- `below` est vrai pour un point dans le carré mais sous le niveau de rattrapage (chute, RG-HUB-09).
function Layout.inArena(pvp: any, arena: Arena, p: Vec): (boolean, boolean)
	local arenas = pvp.Arenas
	local half = arena.size * pvp.World.HalfFactor + arenas.BoundsMargin
	local inSquare = math.abs(p.X - arena.center.X) <= half and math.abs(p.Z - arena.center.Z) <= half
	local dy = p.Y - arena.center.Y
	if dy < -arenas.CatchDepth then
		return false, inSquare
	end
	return inSquare and dy <= arenas.CeilingHeight + arenas.BoundsMargin, false
end

-- Arène dont le volume contient le point (`arenas` = Layout.arenas(pvp), calculé une fois par l'appelant).
function Layout.arenaAt(pvp: any, arenas: { Arena }, p: Vec): Arena?
	for _, arena in arenas do
		local inside = Layout.inArena(pvp, arena, p)
		if inside then
			return arena
		end
	end
	return nil
end

-- Rectangle horizontal (zone Training).
function Layout.inRect(p: Vec, center: Vec, size: { X: number, Z: number }, half: number): boolean
	return math.abs(p.X - center.X) <= size.X * half and math.abs(p.Z - center.Z) <= size.Z * half
end

function Layout.distance2D(a: Vec, b: Vec): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

return Layout
