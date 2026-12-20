--!strict
-- Lifecycle : chargeur minimal de services (serveur) et de contrôleurs (client), sans framework externe.
-- Phase 1 : Init() de chaque module, dans l'ordre reçu (aucun appel réseau ni attente longue).
-- Phase 2 : Start() de chaque module, lancé via `spawn` (task.spawn en jeu) : un Start qui attend ne bloque pas les autres.
-- Une erreur dans un module est isolée et journalisée ; les autres démarrent quand même.
-- Rapport : `started` = modules lancés sans erreur connue ; `failed` = Init ou Start en erreur (disjoints).
-- Module pur : `spawn` et `log` sont injectés (testable sous Lune).

export type Module = {
	Init: ((self: any) -> ())?,
	Start: ((self: any) -> ())?,
	[any]: any,
}
export type Entry = { name: string, module: Module }
export type Report = { initialized: { string }, started: { string }, failed: { string } }

local Lifecycle = {}

function Lifecycle.run(entries: { Entry }, spawn: (fn: () -> ()) -> (), log: (message: string) -> ()): Report
	local report: Report = { initialized = {}, started = {}, failed = {} }
	local ready: { Entry } = {}

	table.sort(entries, function(a, b)
		return a.name < b.name
	end)

	for _, entry in entries do
		local init = entry.module.Init
		local ok, err = true, nil
		if init then
			ok, err = pcall(init, entry.module)
		end
		if ok then
			table.insert(report.initialized, entry.name)
			table.insert(ready, entry)
		else
			table.insert(report.failed, entry.name)
			log(string.format("[Lifecycle] Init %s : %s", entry.name, tostring(err)))
		end
	end

	-- Un module est inscrit dans `started` avant son Start ; si Start échoue (tout de suite ou après une
	-- attente), il en est retiré et passe dans `failed` : un module n'est jamais dans les deux (AG-09 AN-03).
	for _, entry in ready do
		local start = entry.module.Start
		table.insert(report.started, entry.name)
		if start then
			spawn(function()
				local ok, err = pcall(start, entry.module)
				if not ok then
					local index = table.find(report.started, entry.name)
					if index then
						table.remove(report.started, index)
					end
					table.insert(report.failed, entry.name)
					log(string.format("[Lifecycle] Start %s : %s", entry.name, tostring(err)))
				end
			end)
		end
	end

	return report
end

return Lifecycle
