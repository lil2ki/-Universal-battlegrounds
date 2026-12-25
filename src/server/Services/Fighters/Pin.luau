--!strict
-- Pin : point d'ancrage UNIQUE des personnages côté serveur (T-010 S-03 et S-04 ; décision AG-00 du 20/12/2026,
-- reprise de S-04 de la revue AG-10 de T-011). Seul module qui écrit HumanoidRootPart.Anchored : les capacités
-- (FighterService, motif FighterPin) et le gel du match (MatchService, motif MatchFreeze) passent par lui.
-- Le compteur (Shared/Fighters/PinCounter, testé sous Lune) tient chaque demande et son motif ; le personnage
-- n'est désancré que lorsque toutes les demandes sont rendues. Au désancrage final, la propriété réseau est
-- rendue au joueur (SetNetworkOwner dans un pcall ; nil, c'est-à-dire le serveur, pour un mannequin) : S-03.
--
-- API publique, stable (documentée dans docs/03-Suivi/rapports/T-010-preuves.md §9.9) :
--   Pin.Reasons                       motifs connus : Pin.Reasons.FighterPin, Pin.Reasons.MatchFreeze
--   Pin.acquire(key, reason): number  nouvelle demande ; ancre au passage de 0 à 1 ; retourne le total
--   Pin.release(key, reason): number  rend UNE demande de CE motif (sans effet s'il n'y en a pas) ; au retour à 0 :
--                                     désancre, remet la vitesse à zéro, rend la propriété réseau ; retourne le total
--   Pin.isPinned(key): boolean        au moins une demande en cours
--   Pin.count(key, reason?): number   demandes en cours (toutes, ou d'un motif)
--   Pin.refresh(key): boolean         réapplique l'ancrage au personnage courant s'il reste des demandes
--                                     (à appeler à CharacterAdded, une fois la HumanoidRootPart présente) ;
--                                     true seulement si réappliqué (demandes en cours ET racine présente)
--   Pin.clear(key): boolean           oublie toutes les demandes et désancre (appelé au départ du joueur)
-- `key` : Player (son personnage courant) ou Model d'un mannequin, comme CombatService. N-04 : le Model du
-- personnage COURANT d'un joueur est converti en son Player avant tout comptage (une seule entrée par personne).
-- Un motif inconnu lève une erreur. Appels sans attente (aucun yield), réservés au serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config")) :: any
local PinCounter = require(Shared:WaitForChild("Fighters"):WaitForChild("PinCounter")) :: any

local Tech = Config.Fighters.Tech

local Pin = {}
Pin.Reasons = Tech.PinReasons

local function rootOf(key: any): BasePart?
	if typeof(key) ~= "Instance" then
		return nil
	end
	local character = if key:IsA("Player") then key.Character elseif key:IsA("Model") then key else nil
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Propriétaire réseau à rendre : le joueur du personnage ; nil (serveur) pour un mannequin.
local function ownerOf(key: any): Player?
	if key:IsA("Player") then
		return key
	end
	return Players:GetPlayerFromCharacter(key)
end

-- N-04 : clé canonique. Le Model du personnage courant d'un joueur devient son Player, pour qu'une demande faite
-- avec le Model et une autre avec le Player tiennent le même compteur. Un mannequin (Model sans joueur) reste tel
-- quel.
local function normalize(key: any): any
	if typeof(key) == "Instance" and key:IsA("Model") then
		local player = Players:GetPlayerFromCharacter(key)
		if player ~= nil then
			return player
		end
	end
	return key
end

-- Effet réel, appelé par le compteur aux seules transitions (0 -> 1 : ancrage ; retour à 0 : désancrage) et par
-- refresh. N-04 : true s'il a réellement agi, false sans HumanoidRootPart (refresh renvoie cette valeur).
local function apply(key: any, pinned: boolean): boolean
	local root = rootOf(key)
	if root == nil then
		return false
	end
	if pinned then
		root.Anchored = true
		return true
	end
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	-- S-03 : sans ce rappel, le moteur réattribue la propriété réseau automatiquement, parfois à un autre client
	-- (le plus proche) qui simulerait alors la physique de ce personnage (risque de « fling »).
	local ok, err = pcall(function()
		root:SetNetworkOwner(ownerOf(key))
	end)
	if not ok then
		warn("[Pin] propriété réseau non rendue : " .. tostring(err))
	end
	return true
end

local counter = PinCounter.new({ apply = apply, reasons = Tech.PinReasons, normalize = normalize })

function Pin.acquire(key: any, reason: string): number
	return counter:acquire(key, reason)
end

function Pin.release(key: any, reason: string): number
	return counter:release(key, reason)
end

function Pin.isPinned(key: any): boolean
	return counter:isPinned(key)
end

function Pin.count(key: any, reason: string?): number
	return counter:count(key, reason)
end

function Pin.refresh(key: any): boolean
	return counter:refresh(key)
end

function Pin.clear(key: any): boolean
	return counter:clear(key)
end

-- Départ d'un joueur : ses demandes sont oubliées (pas de fuite ; une libération tardive est ensuite ignorée).
Players.PlayerRemoving:Connect(function(player)
	counter:clear(player)
end)

return Pin
