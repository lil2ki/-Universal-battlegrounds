--!strict
-- UI/TouchModel : logique pure du bloc tactile E-10 (T-012 ; alpha-ux.md §3.10, FON-NAV-010, RG-NAV-11, RG-NAV-12,
-- PO-08). Aucun accès à `game` : la configuration (Config.UI) est passée en paramètre. Testé sous Lune
-- (tests/UITouch.spec.luau). TouchController n'y ajoute que la création des instances et les abonnements.

export type Scale = { posX: number, posY: number, sizeX: number, sizeY: number }
export type JumpPlan = { hideRoblox: boolean, showOurs: boolean, fallback: boolean }

local TouchModel = {}

-- §3.10 : cadre du bloc. Taille (HeightScale × Aspect, HeightScale) en RelativeYY (0,858 × 0,66).
function TouchModel.clusterScale(ui: any): Scale
	local cluster = ui.Touch.Cluster
	return {
		posX = cluster.Pos[ui.Axis.X],
		posY = cluster.Pos[ui.Axis.Y],
		sizeX = cluster.HeightScale * cluster.Aspect,
		sizeY = cluster.HeightScale,
	}
end

-- §3.10 : bouton dans le bloc. Position = (x / Aspect, y), Size = (d / Aspect, d), AnchorPoint (0,5 ; 0,5).
-- Exemple de la spec : Ability2 -> Position (0,615 ; 0,50), Size (0,185 ; 0,24).
function TouchModel.buttonScale(spec: any, ui: any): Scale
	local aspect = ui.Touch.Cluster.Aspect
	return { posX = spec.X / aspect, posY = spec.Y, sizeX = spec.D / aspect, sizeY = spec.D }
end

-- Bouton dont l'action est une capacité du kit (Ability1 à Ability4).
function TouchModel.isAbility(spec: any, slotNames: { string }): boolean
	return table.find(slotNames, spec.Action) ~= nil
end

-- §3.10 « Vide » : visibilité d'un bouton.
--   Ultime : seulement quand la jauge d'Éveil est pleine (emplacement réservé sinon).
--   Capacité absente de la config du combattant (erreur de config) : masquée, les autres ne bougent pas.
--   Saut : selon le plan PO-08 (jumpPlan).
-- `abilities` = ensemble des slots présents dans le kit ; nil = kit inconnu (tout afficher).
function TouchModel.buttonVisible(
	spec: any,
	awakeningFull: boolean,
	abilities: { [string]: boolean }?,
	showJump: boolean,
	ui: any,
	slotNames: { string }
): boolean
	if spec.Id == ui.Touch.UltimateId then
		return awakeningFull
	end
	if spec.Id == ui.Touch.JumpId then
		return showJump
	end
	if abilities ~= nil and TouchModel.isAbility(spec, slotNames) then
		return abilities[spec.Action] == true
	end
	return true
end

-- §3.10 : opacité réglable (settings.touchOpacity, en %) => ImageTransparency = 1 − opacité.
-- Valeur absente ou invalide : défaut de Config.UI.Settings ; bornée à [TouchOpacityMin, 100].
function TouchModel.transparency(opacity: any, ui: any): number
	local value = if type(opacity) == "number" then opacity else ui.Settings.Defaults.touchOpacity
	value = math.clamp(value, ui.Settings.TouchOpacityMin, ui.Percent)
	return 1 - value / ui.Percent
end

-- §3.8 (CA-PVP-003-2) : pendant la préparation d'un round, le bloc reste visible à opacité 0,5 au plus
-- (Transparency.PrepTouch) ; une opacité réglée plus basse est conservée.
function TouchModel.prepTransparency(base: number, prep: boolean, ui: any): number
	if not prep then
		return base
	end
	return math.max(base, ui.Transparency.PrepTouch)
end

-- §3.8 : pendant la préparation, un appui est sans effet (aucune action publiée ; le serveur refuse de toute façon).
function TouchModel.acceptsPress(prep: boolean): boolean
	return not prep
end

-- PO-08 : bouton de saut Roblox trouvé => masqué, notre bouton Saut affiché.
-- Introuvable (chemin d'instance non garanti) => repli : le bouton Roblox n'est pas touché ;
-- notre Saut reste affiché si Touch.JumpFallbackKeepOurs (le joueur peut toujours sauter), sinon masqué.
function TouchModel.jumpPlan(found: boolean, ui: any): JumpPlan
	if found then
		return { hideRoblox = true, showOurs = true, fallback = false }
	end
	return { hideRoblox = false, showOurs = ui.Touch.JumpFallbackKeepOurs == true, fallback = true }
end

-- Table action -> identifiant de bouton (refus serveur : Actions.onRejected(name) fait vibrer le bon bouton).
-- LockOnNext (appui long sur Cible) renvoie au même bouton que LockOn.
function TouchModel.buttonsByAction(ui: any): { [string]: string }
	local out: { [string]: string } = {}
	for _, spec in ui.Touch.Buttons do
		out[spec.Action] = spec.Id
	end
	for action, longName in ui.Touch.LongPressActions do
		local id = out[action]
		if id ~= nil then
			out[longName] = id
		end
	end
	return out
end

-- Identifiant d'icône d'un bouton : icône d'action de Config.UI.Icons, sinon icône du combattant
-- (UB_Icon_<Fighter>_<Slot>) pour les capacités et l'ultime.
function TouchModel.iconId(spec: any, fighterId: string?, ui: any): string?
	if spec.Icon ~= nil then
		return ui.Icons[spec.Icon]
	end
	if fighterId == nil then
		return nil
	end
	return ui.Icons.FighterSlotPrefix .. fighterId .. "_" .. spec.Action
end

-- RG-NAV-12 : le bloc tactile est actif si la couche est visible (HudModel.layers.touch) et si le personnage
-- est chargé (§3.10 « Chargement » : désactivé avant CharacterAdded).
function TouchModel.enabled(layerTouch: boolean, characterReady: boolean): boolean
	return layerTouch and characterReady
end

return TouchModel
