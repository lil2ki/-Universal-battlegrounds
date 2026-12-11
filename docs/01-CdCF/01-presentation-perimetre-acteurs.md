# 3. Présentation du projet

## 3.1 Identification

| Élément | Valeur |
|---|---|
| Nom | Universal Battlegrounds |
| Plateforme | Roblox |
| Environnement | Roblox Studio + VS Code + Rojo (synchronisation des scripts) + Git |
| Langage | Luau |
| Type | Jeu multijoueur de combat « battlegrounds » / action |
| Genre | Combattants à pouvoirs inspirés des archétypes manga, anime et comics |
| Public cible | Joueurs Roblox amateurs de jeux de combat et d'anime, majoritairement 13–25 ans, sur PC et mobile |
| Équipe | 2 étudiants en L1 : **Lil2ki** et **Léo**, niveau « bases » sur Roblox Studio |
| Production du code | Le code Luau est écrit par l'IA (Claude) ; l'équipe intègre, teste, anime, construit la map et pilote le projet |
| Méthode | Scrum adapté à 2 personnes, sprints de 2 semaines |
| Budget | 0 € (hors abonnement IA déjà payé) |

## 3.2 Vision

Universal Battlegrounds est un jeu de combat multivers : une map commune (le **hub**) où les joueurs se retrouvent, s'entraînent, se montrent, puis montent sur des **disques de PVP** pour lancer des combats structurés dans des arènes.

Chaque combattant a une **identité complète** : déplacement, dash, attaques, capacités, ultime cinématique, apparition, mort, sons et effets visuels propres. La priorité est la **qualité d'un petit roster** plutôt que la quantité. Le jeu est conçu pour recevoir ensuite des dizaines de combattants **sans réécriture du moteur de combat**.

## 3.3 Positionnement

| Référence | Ce que l'on retient | Ce que l'on fait différemment |
|---|---|---|
| The Strongest Battlegrounds | Combat M1 nerveux, dash latéral/avant, capacités 1–4, ultime | Hub structuré avec disques et modes, combats en arène, MVP et cosmétiques de célébration |
| Hero Battlegrounds | Combattants inspirés de licences, ultimes cinématiques | Combattants **originaux** par archétype (voir 3.4), dash à double comportement offensif/défensif |

Les systèmes de ces jeux sont étudiés, jamais copiés (ni code, ni assets, ni noms).

## 3.4 Décisions validées par l'équipe (11/12/2026)

| N° | Décision |
|---|---|
| DV-01 | **Personnages originaux** inspirés d'archétypes, avec noms et surnoms évocateurs mais distincts ; pas de reprise de costume emblématique, de nom quasi identique ni de nom de technique déposée/célèbre (voir 19.2). |
| DV-02 | Objectif : publier, grandir, monétiser rapidement. |
| DV-03 | Disponibilité : 10 à 20 h par semaine **chacun**. |
| DV-04 | Animations : mix — animations gratuites du Creator Store, animations procédurales écrites en code par l'IA, animations clés (ultimes, MVP) réalisées par l'équipe. |
| DV-05 | Niveau Roblox Studio de l'équipe : bases. |
| DV-06 | Roster V1 : **3 combattants**. |
| DV-07 | Appareils V1 : **PC + mobile** ; manette en V2. |
| DV-08 | Rig **R6** pour tous les combattants V1. |
| DV-09 | Hub et arènes dans **le même serveur** en V1 ; serveurs réservés en V2 (Ranked). |
| DV-10 | Roster V1 proposé : **Rubber Brawler**, **Void Sorcerer**, **Shade Lord** (noms de travail). |
| DV-11 | Alpha publique avant la V1 complète. |
| DV-12 | Livrables rédigés en Markdown (sources versionnées), exportés en DOCX/PDF. |

---

# 4. Contexte et problématique

## 4.1 Contexte

Le genre « battlegrounds » est l'un des plus joués sur Roblox. Ses jeux phares reposent sur un combat au corps à corps court (clics M1, dash, 4 capacités, ultime) et sur des personnages inspirés de mangas célèbres. Le marché est **concurrentiel** : un nouveau jeu doit offrir immédiatement un combat agréable et un élément différenciant.

## 4.2 Problématique

Comment une équipe de **deux débutants**, sans budget, dont le code est produit par une IA, peut-elle :

1. livrer un jeu de combat **fluide et juste en multijoueur** (problème difficile : latence, synchronisation, triche) ;
2. donner à chaque combattant une **identité forte** alors que les animations et les VFX sont le poste le plus coûteux ;
3. **monétiser** sans pay-to-win et **sans risque juridique** lié aux licences ;
4. construire une base **extensible** qui accepte de nouveaux combattants par simple ajout de configuration et d'assets ?

## 4.3 Réponse proposée

| Problème | Réponse fonctionnelle |
|---|---|
| Fluidité / justice | Serveur autoritaire, retour visuel local immédiat, règles anti-combo infini, ultimes télégraphiés (sections 10.3, 10.6) |
| Identité des combattants | Dash, capacités, ultime, apparition et mort propres à chaque combattant ; VFX procéduraux pour compenser le coût des animations (10.5) |
| Monétisation | 100 % cosmétique : skins, emotes, célébrations MVP, pass Supporter (10.12, 10.14) |
| Risque juridique | Archétypes originaux (DV-01), audio sous licence ou original (19.2) |
| Extensibilité | Modèle « combattant = configuration + assets » (FON-CHR-001) |

---

# 5. Objectifs

## 5.1 Objectifs produit (mesurables)

| ID | Objectif | Indicateur | Cible `[HYP]` |
|---|---|---|---|
| OBJ-01 | Publier une alpha jouable | Alpha publique en ligne | Fin du jalon « Alpha » (section 21) |
| OBJ-02 | Publier une V1 complète | Toutes les exigences Must V1 recettées | Fin du jalon « V1 » |
| OBJ-03 | Rétention | Part des nouveaux joueurs revenant le lendemain (D1, tableau Analytics Roblox) | ≥ 15 % |
| OBJ-04 | Durée de session | Temps de session moyen | ≥ 12 min |
| OBJ-05 | Monétisation | Taux de joueurs payeurs | ≥ 1 % des joueurs uniques mensuels |
| OBJ-06 | Stabilité | Pertes de données de progression signalées | 0 |
| OBJ-07 | Équité | Achats donnant un avantage en combat | 0 |

Les cibles OBJ-03 à OBJ-05 sont des ordres de grandeur habituels pour un jeu Roblox débutant ; elles servent à mesurer, pas à promettre.

## 5.2 Objectifs projet

| ID | Objectif |
|---|---|
| OBJ-P1 | Moteur de combat réutilisable : ajouter un 4ᵉ combattant ne modifie pas le code des systèmes de combat. |
| OBJ-P2 | Montée en compétence de Lil2ki et Léo sur Roblox Studio, Git et le pilotage d'une IA. |
| OBJ-P3 | Documentation tenue à jour : chaque fonctionnalité livrée est tracée dans le registre UB-REQ. |

---

# 6. Périmètre

## 6.1 Périmètre par version

| Domaine | V1 — lancement | V2 — expansion | V3 — vision long terme |
|---|---|---|---|
| Combattants | 3 (Rubber Brawler, Void Sorcerer, Shade Lord) | +1 combattant toutes les 4 à 8 semaines (ninja à clones, épéiste, etc.) | Univers « comics », interactions secrètes entre combattants |
| Combat | M1 (4 coups), attaque lourde, blocage, parade, stun, knockback, ragdoll, anti-combo infini, combos aériens simples | Perfect Dash, transformations | Mécaniques secrètes, variantes cachées d'ultimes |
| Dash | Offensif, défensif, latéral, aérien ; identité par combattant | Perfect Dash | — |
| Modes | 1v1, FFA, Training ; 2v2 (Should) ; fosse libre (Should) | Ranked, 4v4, Kill Cam, spectateur avancé | Boss Raid, Tournoi, replays |
| Hub | Place centrale, disques, zone d'entraînement, fosse, accès menus | Zones secrètes, événements | Hub saisonnier |
| Cosmétiques | 9 skins, 8 emotes + roue, 5 célébrations MVP, apparitions/morts par combattant | MVP musicaux étendus, événementiels, skins à VFX dédiés | Collections saisonnières |
| Progression | Niveau de compte, maîtrise par combattant (Should), stats, titres (Should), connexion quotidienne (Should), monnaie Éclats | Défis quotidiens/hebdo, classements, succès étendus | Saisons, battle pass `[HYP]` |
| Boutique | Achats Robux (Developer Products), achats Éclats, pass Supporter (Should) | Packs | Contenus limités |
| Plateformes | PC, mobile | Manette, tablettes optimisées | Console `[HYP]` |
| Langues | Anglais + français `[HYP]` (annexe A, D-01) | Espagnol, portugais | Autres |

## 6.2 Jalons

| Jalon | Contenu minimal |
|---|---|
| **Alpha publique** | Hub, Training, 2 combattants (Rubber Brawler, Void Sorcerer), combat complet, dash, 1v1 via disques, écran de fin et MVP simple, sauvegarde, contrôles mobiles, pass Supporter |
| **V1** | Toutes les exigences **Must** du catalogue (section 9) |
| **V1.x** | Exigences **Should** non livrées en V1 |

---

# 7. Hors périmètre (V1)

| Élément | Raison | Version envisagée |
|---|---|---|
| Personnages sous licence reproduits fidèlement (Luffy, Naruto, Gojo…) | Risque juridique (DV-01, 19.2) | Jamais sans licence officielle |
| Musiques commerciales (phonk, funk) non licenciées | Droits d'auteur, retrait audio par Roblox | Uniquement si licence obtenue |
| Voix de personnages | Coût, droits | V3 `[HYP]` |
| Destruction physique complète des bâtiments | Coût performance/réseau | Non prévu ; destruction décorative uniquement |
| Serveurs réservés / matchmaking inter-serveurs | Complexité (DV-09) | V2 |
| Ranked, 4v4, Boss Raid, Tournoi | Charge V1 | V2 / V3 |
| Kill Cam rejouée, replays | Enregistrement d'états coûteux | V2 / V3 |
| Objets aléatoires payants (loot boxes) | Règles Roblox sur les objets aléatoires payants, risque réglementaire | Non prévu |
| Avantages payants en combat | Principe d'équité (OBJ-07) | Jamais |
| Échanges entre joueurs | Risque d'arnaques et de duplication | V3 éventuellement |
| Support manette | Charge V1 (DV-07) | V2 |

---

# 8. Acteurs

| ID | Acteur | Type | Description | Interactions principales |
|---|---|---|---|---|
| ACT-01 | Joueur | Humain | Toute personne connectée au jeu | Naviguer, combattre, personnaliser, acheter |
| ACT-01a | Nouveau joueur | Spécialisation | Première session, aucun profil existant | Chargement, découverte guidée, Training |
| ACT-01b | Joueur régulier | Spécialisation | Profil existant, cherche progression et compétition | Files PVP, maîtrise, cosmétiques |
| ACT-01c | Joueur payeur | Spécialisation | Achète des cosmétiques | Boutique |
| ACT-01d | Joueur mobile | Spécialisation | Interface tactile, appareil moins puissant | Contrôles tactiles, qualité VFX auto |
| ACT-02 | Adversaire | Rôle | Joueur ciblé par une action de combat | Subit/bloque/esquive |
| ACT-03 | Spectateur | Rôle | Joueur éliminé ou hors match observant un combat | Observer, passer la cérémonie |
| ACT-04 | Serveur de jeu | Système | Autorité sur les dégâts, résultats, inventaire, achats | Valide toutes les actions |
| ACT-05 | Plateforme Roblox | Système externe | Comptes, achats (MarketplaceService), stockage (DataStore), modération du chat | Traiter les achats, stocker les profils |
| ACT-06 | Administrateur (Lil2ki, Léo) | Humain | Développeurs identifiés par leur UserId | Commandes de debug, sanction, réglages |
| ACT-07 | Mannequin d'entraînement | Système (PNJ) | Cible du mode Training | Subit, bloque ou attaque selon son type |
| ACT-08 | Invocation | Système (PNJ) | Soldat d'ombre invoqué par Shade Lord | Attaque la cible la plus proche |
