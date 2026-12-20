--!strict
-- Effects/Catalog : résolution des identifiants d'effets (module pur, testé sous Lune ; la configuration est injectée).
-- Un identifiant inconnu donne la définition de repli PH-V (Config.Effects.Placeholder), jamais une erreur.

export type Def = { [string]: any }
export type Resolved = { id: string, def: Def, fallback: boolean }

local Catalog = {}

-- Les configurations de T-006 écrivent « UB_VFX_ » ; le manifeste exige « UB_Vfx_ ».
function Catalog.normalize(id: string): string
	local normalized = string.gsub(id, "^UB_VFX_", "UB_Vfx_")
	return normalized
end

-- Remplace un éventuel « %s » par l'Id du combattant.
function Catalog.expand(id: string, fighterId: string?): string
	if fighterId and string.find(id, "%s", 1, true) then
		return string.format(id, fighterId)
	end
	return id
end

function Catalog.resolve(cfg: any, id: any, fighterId: string?): Resolved
	if type(id) == "string" then
		local normalized = Catalog.normalize(Catalog.expand(id, fighterId))
		local def = cfg.Catalog[normalized]
		if def then
			return { id = normalized, def = def, fallback = false }
		end
	end
	return { id = cfg.Placeholder.Id, def = cfg.Placeholder.Def, fallback = true }
end

-- Évènement de combat (CombatFx.kind) -> identifiant d'effet, ou nil si l'évènement n'a pas d'effet.
function Catalog.forKind(cfg: any, kind: string, fighterId: string?): string?
	local id = cfg.Kinds[kind]
	if id == nil then
		return nil
	end
	return Catalog.expand(id, fighterId)
end

function Catalog.ids(cfg: any): { string }
	local list = {}
	for id in cfg.Catalog do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

function Catalog.idsByPriority(cfg: any, prio: number): { string }
	local list = {}
	for _, id in Catalog.ids(cfg) do
		if cfg.Catalog[id].Prio == prio then
			table.insert(list, id)
		end
	end
	return list
end

return Catalog
