# T-010 — Revue sécurité et performance (AG-10)

| Champ | Valeur |
|---|---|
| Tâche | T-010 (FON-CHR-001 à 003, FON-ULT-001 ; critère 6 de la fiche) |
| Agent | AG-10 |
| Date | 18/12/2026 |
| Périmètre lu | `src/server/Services/Fighters/FighterService.luau`, `src/shared/Fighters/Runtime.luau`, `Shapes.luau`, `Registry.luau` (`canSelect`), `Rules.luau` (`actionSpec`), `src/shared/Net/Remotes.luau`, `Config/Net.luau`, `Config/Fighters.luau` (Tech), `Config/Security.luau` ; en lecture : `CombatApi.luau`, `CombatService.luau` (implémentation de l'API, `runMotion`), `Combat/Session.luau` (`applyHit`, `claimHit`, `startAction`), `Combat/Fighter.luau` (`canAct`, `startAction`) ; preuves `T-010-preuves.md` ; référence `T-005-revue-AG-10.md` |
| Limite | Revue statique. **Aucune mesure en jeu** (pas de Studio) : CPU, mémoire, réseau et FPS sont NON MESURÉS ; les chiffres du §3 sont des estimations. Aucun code modifié (consigne). |
| Exécution | `tools/bin/lune.exe run tests/run.luau` (lecture seule) : 375 réussis, 0 échec (le total a augmenté depuis les preuves : tests ajoutés par d'autres agents). `run.sh` non lancé (consigne). |
| Statut proposé | À CORRIGER (7 constats MAJEURS, dont 3 bloquants pour le critère 6 : S-05, S-06, S-07) |

## 0. Synthèse

| Gravité | Nombre | Constats |
|---|---|---|
| CRITIQUE | 0 | aucun confirmé (S-03 passe CRITIQUE s'il se confirme dans Studio) |
| MAJEUR | 7 | S-01 à S-07 |
| MINEUR | 7 | S-08 à S-14 |

Le chemin réseau est sain : les 3 Remotes existent déjà dans `Net/Remotes` avec schéma strict et débit (T-005). Tout le reste est calculé par le serveur : slot, direction (aplatie, repli sur l'orientation serveur, jamais de NaN), point borné, état, cooldown et jauge. Les capacités n'ont pas de « hit claim », et tous les dégâts passent par `applyHit`. Les défauts trouvés portent sur trois points : la géométrie à travers les murs (S-05, S-07), les déplacements scriptés, c'est-à-dire l'ancrage, la propriété réseau et l'empilement des épinglages (S-03, S-04), et la robustesse de la boucle serveur (S-06).

## 1. Points vérifiés conformes

| Point | Constat |
|---|---|
| Schémas | `AbilityCast { slot 1..4, aim [0,99 ; 1,01], point? borné, seq }`, `UltimateCast { aim, seq }`, `FighterSelect { fighterId ≤ IdMaxLength }`. NaN et infini sont refusés par `Schema` (T-005 S-01). |
| Débits | AbilityCast 4 / 3 par s, UltimateCast 2 / 1, FighterSelect 2 / 1, plafond global 20/s. Besoin légitime : environ 1/s. Verdict T-005 §2 inchangé : OK. |
| Slot | `Fighters.SlotNames[payload.slot]`, puis `Registry.slot` sur le kit du combattant **lu côté serveur** (attribut `UB_FighterId`, posé uniquement par le serveur). |
| Direction | `Shapes.flatDir(aim, look)` : une direction verticale ou nulle retombe sur l'orientation serveur, et le refus `bad_aim` couvre le cas restant. Aucune NaN possible. |
| Point visé (T-005 S-10) | `aimPoint` : hauteur du client ignorée, `clampHorizontal` à `TargetPointMaxDistance` (15) depuis la position serveur, puis pose au sol par le serveur. Conforme. |
| I-4, point de l'Implosion | `onUltimate` ne transmet pas `point` (le schéma ne le porte d'ailleurs pas). Le centre est déduit côté serveur (cible verrouillée ou `aim × 40`) puis figé. Aucune valeur de position ne vient du client. Conforme, sous réserve de S-05 (murs). |
| Double activation de l'ultime (T-005 S-10) | `startAction` fait passer l'état à `AttackActive` dans le même appel, sans céder la main. Un second `UltimateCast` arrivé dans la même frame est refusé (`state`). La jauge pleine est vérifiée côté serveur (`Fighter.canAct`). Conforme. |
| Cooldowns | Par slot (`cooldownKey = slotName`) dans `Fighter.startAction`, horloge serveur. |
| Réutilisation d'un `seq` de capacité dans `CombatHitClaim` | `newAttack` ne pose pas de `hitbox` pour une action de capacité : `claimHit` renvoie donc `no_attack`. **Aucun chemin de dégâts réclamés pour les capacités.** À préserver (voir S-14). |
| Cibles | `_targets` passe par `api.isTarget` (même match, mannequins). Le hub ne permet pas de toucher les autres joueurs. Pas de cible désignée par le client. |
| Dégâts | Uniquement `api.applyHit` (critère 3 confirmé par lecture). |
| FighterSelect | Id connu, `active`, hors match, hors file, délai de 5 s sur l'horloge serveur, état `Neutral`, `clearFor` avant l'équipement. |

## 2. Constats

### S-01 — MAJEUR — Position du lanceur prise chez le client, y compris pendant les phases « immobiles »

- **Constat** : toutes les formes (cône du Poing Colosse, portée du Grappin `Range + 4`, verrouillage de l'Implosion, origine du Pas du Néant) partent de `HumanoidRootPart.Position`, une position que le client propriétaire contrôle. La boucle anti-mouvement de T-005 S-09 n'existe toujours pas (aucune occurrence de `SpeedTolerance` ou `TeleportDistance` hors `Config`). Pendant l'activation, `applyMovement` met `WalkSpeed` à 0, mais c'est le client qui simule : un client modifié continue de se déplacer. Le Poing Colosse (`ConeCinematic`) recalcule son cône depuis la position **courante** du lanceur (`ultContains`, l. 172), alors que la direction est figée.
- **Reproduction (exploit)** : pendant l'activation du Poing Colosse, le client déplace sa racine de 5 studs vers une cible à 19 studs. Le cône (17 studs) la contient à l'évaluation, et la cinématique part sur une cible qui aurait dû être manquée (TA-CHR-002-4). Même chose avec le Grappin : un déplacement juste avant la saisie étend la portée effective.
- **Correctif proposé (AG-04)** : (1) figer `cast.origin` au lancement pour toutes les formes dont la fiche ne prévoit pas de déplacement du lanceur, et évaluer depuis ce point ; (2) contrôle bon marché à chaque pas : si l'état interdit le mouvement et que `flatDistance(cast.origin, position) > Tech.CastDriftTolerance` `[EQ-proposé, environ 2 studs]`, annuler (`moved`) et émettre `CombatApi.Suspicion` (`SpeedExceeded`). Le correctif complet reste la boucle T-005 S-09 (fiche ADM).

### S-02 — MAJEUR — Déplacements scriptés sans fenêtre d'exemption pour l'anti-mouvement

- **Constat** : T-010 déplace des personnages côté serveur : Pas du Néant (30 studs instantanés, **égal** à `Security.TeleportDistance = 30`), Ressort Météore (20 studs en 0,5 s, soit 40 studs/s, plus de `16 × 1,5`), traction du Grappin, attraction de l'Orbe, placement de fin de cinématique. Rien n'est publié pour que la future boucle anti-mouvement (T-005 S-09) les reconnaisse. Résultat prévisible : faux positifs `Teleport` (40 points) et `SpeedExceeded` sur des joueurs honnêtes, ou un seuil relevé pour tous, ce qui affaiblit la détection.
- **Correctif proposé** : `world.moveTo` et `setPinned` ouvrent une exemption bornée, par exemple l'attribut serveur `UB_MoveExemptUntil` (horloge serveur) ou un signal `FighterService.ScriptedMove(key, kind, distance, untilT)` avec la distance autorisée. Le contrat est à inscrire dans `architecture-v1.md` (AG-03) **avant** la fiche ADM.

### S-03 — MAJEUR (CRITIQUE si confirmé) — Propriété réseau après `Anchored = false` (réserve 2)

- **Constat** : `setPinned` ancre puis désancre la `HumanoidRootPart` de personnages de joueurs. Ancrer retire la propriété réseau au client. Au désancrage, le moteur repasse en attribution automatique. Si la propriété ne revient pas au joueur, par exemple si elle passe au joueur le plus proche, donc au lanceur du Grappin ou de l'ultime, ce client simule la physique de la victime : il peut la projeter hors de la carte (« fling »). La victime perd aussi le contrôle (à-coups). Le comportement exact n'est pas vérifiable sans Studio.
- **Reproduction (Studio)** : Grappin sur P2 puis, juste après le coup de tête, afficher `P2.Character.HumanoidRootPart:GetNetworkOwner()` dans la console serveur (attendu : P2). Même chose après la cinématique de l'Implosion.
- **Correctif proposé** : après `Anchored = false`, rétablir explicitement le propriétaire, `root:SetNetworkOwner(Players:GetPlayerFromCharacter(character))` dans un `pcall`, ou `nil` pour un mannequin. Plus robuste, et dans l'esprit de T-009 (`runMotion`) : remplacer l'ancrage par `AlignPosition` et `AlignOrientation` pendant l'épinglage, avec `SetNetworkOwner(nil)` puis restitution au joueur. Ajouter la vérification `GetNetworkOwner` au scénario §6 (étapes 4, 6 et 11).

### S-04 — MAJEUR — Épinglages non comptés entre deux actions (Grappin, saut, cinématique)

- **Constat** : `pin` et `unpin` sont tenus **par action** (`cast.pins`), mais l'ancrage est un état unique du personnage. Une action qui se termine désancre un personnage qu'une autre action tient encore. Le Grappin continue aussi de tirer sa cible quand celle-ci est prise dans l'ultime d'un tiers, car `GrabLine` ne regarde que `alive(target)`.
- **Reproduction (test Lune possible avec la doublure de `FighterKits.spec`)** : (a) P1 saisit P3 au Grappin ; pendant la traction, P2 attrape P3 avec l'Implosion. Le `moveTo` de P1 déplace P3 pendant la cinématique de P2, puis, au coup de tête, `unpin` désancre P3 en pleine cinématique. (b) P1 est en plein Ressort Météore quand un ultime le capture. Selon l'ordre des actions dans `self.casts`, l'annulation du saut (`watch` -> `cinematic`) désancre P1 après l'ancrage par l'ultime.
- **Correctif proposé** : un compteur `self.pinCount[key]`. `setPinned(key, true)` à 0 -> 1, `setPinned(key, false)` à 1 -> 0. `GrabLine` s'arrête (`finish`) si l'état de la cible devient `Cinematic` avec un autre partenaire, et `moveTo` est ignoré pour un personnage épinglé par une autre action.

### S-05 — MAJEUR — Implosion et Fracture lancées à travers les murs

- **Constat** : `prepare` (`PointCinematic`, l. 905-920) choisit la cible verrouillée dans le cône **sans ligne de vue lanceur -> cible**. `ultCandidates` contrôle ensuite la vue depuis le centre, qui est la position de la cible elle-même : la condition est toujours vraie. De même, `aimPoint` (Fracture) borne la distance mais ne coupe pas au premier obstacle. Or `alpha-gameplay.md` §3.6 (FON-CBT-006), règle 4, dit : « Aucune capacité Alpha n'est `ignoreWalls` ».
- **Reproduction** : P1 derrière un mur plein ; P2 à 30 studs de l'autre côté, dans le cône de 90°. `UltimateCast` donne la cinématique et 30 dégâts. Fracture : `point` derrière un mur à 12 studs, et la rupture touche la cible derrière le mur.
- **Correctif proposé** : exiger `world.lineOfSight(origin, candidate.key)` dans le choix du verrou. Pour `aimPoint`, faire un `world.obstacle(origin, cible)` et reculer de `WallMargin` avant le mur, comme `teleportDestination`. L'interprétation est à confirmer par AG-02 (à joindre à I-4).

### S-06 — MAJEUR — Boucle `Heartbeat` sans isolation des erreurs ; sortie de cinématique non restaurée par `clearFor`

- **Constat** : `RunService.Heartbeat:Connect(function() runtime:step() end)` n'a pas de `pcall`. Une seule erreur Lua dans un comportement, ou dans un appel au monde (`PivotTo`, `Raycast`, attribut), interrompt le pas pour **toutes** les actions et tous les effets de l'instance, donc des 4 arènes et du hub. Comme l'action fautive reste dans `self.casts`, l'erreur se répète à chaque frame. Les personnages épinglés restent ancrés, les cinématiques ne finissent jamais et `inCinematic` reste vrai : la fin de round de T-011 ne se déclenche plus. Aucune erreur n'a été trouvée qu'un client puisse déclencher, mais le rayon d'impact est maximal. Par ailleurs, `clearFor` annule une cinématique en cours (`cancel` -> `finish`) sans `setCinematic(false)` pour le lanceur ni pour la cible. Un appel à `clearFor` sans `resetCombatant` des **deux** participants laisse l'un d'eux dans l'état `Cinematic`.
- **Correctif proposé** : dans `Runtime.step`, envelopper chaque action et chaque effet dans un `pcall`. En cas d'échec : journaliser, `unpinAll`, `setCinematic(false, nil, "Neutral")` pour le lanceur et la cible, marquer `done`. Dans `cancel`, si `cast.data.target ~= nil`, libérer aussi les deux participants. Ajouter un test Lune avec un `world.moveTo` qui lève une erreur.

### S-07 — MAJEUR — Orbe contre un mur : attraction et dégâts à travers le mur

- **Constat** : quand le projectile touche un mur, le centre de la zone est le **point d'impact exact** sur la surface (`contact = traveled + wall`, l. 650 et 662). (1) L'attraction (l. 675-689) ne vérifie ni la ligne de vue ni les obstacles : `moveTo`, c'est-à-dire `PivotTo`, qui ignore les collisions, tire tout membre situé à moins de 8 studs, y compris derrière le mur, jusqu'à `PullStopDistance` du centre. La cible traverse le mur. (2) La ligne de vue des coups de zone part d'un point posé sur la surface. Les preuves notent elles-mêmes (§2, échec 2) qu'un rayon qui part d'une surface ne la détecte pas : la vue est jugée libre et les coups traversent le mur.
- **Reproduction** : mur de 1 stud ; P2 derrière, à 4 studs du point d'impact. P1 tire l'Orbe sur le mur : P2 est attiré de l'autre côté et reçoit 3 coups.
- **Correctif proposé** : reculer le centre de `ProjectileRadius` (ou de `HurtboxBodyRadius`) le long de `-dir` quand le contact est un mur. N'attirer qu'un membre en ligne de vue (vérification à 5 Hz suffisante). Contrôler chaque pas `world.obstacle(position, position + pas)` et s'arrêter si l'obstacle est touché (voir aussi S-09).

### S-08 — MINEUR — Coût CPU par pas (100 CCU, plusieurs arènes)

DP-1 et D-18 : 100 CCU répartis sur des instances indépendantes de 20 joueurs `[HYP]` (N_inst). Le coût par serveur dépend donc de N_inst et non du total de CCU. Il est le même à 1 000 CCU.

- **Constat** : à chaque appel, `_targets` reconstruit `combatants()`, soit `GetPlayers`, `GetTagged` et un `getState` par combattant, puis appelle `isTarget` et `getState` sur **tous** les combattants de l'instance, toutes arènes confondues. `excludeParams()` reconstruit la liste et un `RaycastParams` **à chaque rayon** (`obstacle`, `lineOfSight`, `groundBelow`). Coût par pas en O(C·N + R·N), avec C actions et effets actifs, N combattants de l'instance et R rayons.
- **Estimation (non mesurée)** : N = 20 joueurs + 4 mannequins. Une action active coûte environ 100 à 300 appels Luau ou API d'Instance et 1 à 3 rayons par frame. Cas moyen (cycle d'environ 15 % : capacités de 0,5 à 1,5 s, recharges de 5 à 12 s), C ≈ 4 : environ 0,3 à 1,5 ms par frame. Pire cas, les 20 joueurs en action ensemble : environ 2 à 8 ms par frame, plus CombatService. Le budget d'ENF-PERF-004 (≥ 50 Hz, soit 20 ms par pas) est tenu en moyenne, mais la marge du pire cas est faible avec 4 arènes en FFA et des ultimes répétés (CA-HUB-005-2). Le Pas du Néant au-dessus du vide fait jusqu'à 30 rayons dans une même frame (`TeleportSearchStep = 1`).
- **Correctif proposé** : (1) un `RaycastParams` construit une seule fois par pas, ou mis à jour à `CharacterAdded` et `CharacterRemoving`, et partagé avec CombatService ; (2) `combatants()` mis en cache une fois par pas ; (3) un index par `UB_MatchId`, pour que `_targets` ne parcoure que l'arène (≤ 8) ; (4) la recherche du point d'arrivée du Pas du Néant par un seul rayon vertical par pas de 3 studs, ou par dichotomie. À mesurer par AG-12 en SM-4 : temps de `Heartbeat` (micro-profileur, étiquettes `debug.profilebegin("Fighters.step")`).

### S-09 — MINEUR — Attraction de l'Orbe par `PivotTo` à chaque frame sur un personnage possédé par le client

- **Constat** : le serveur écrit la position d'un personnage que le client simule, à partir d'une position déjà vieille d'une demi-latence. Avec 200 ms, la cible fait des allers-retours (« rubber-band »). Un client modifié peut aussi ignorer l'attraction, car il renvoie sa propre position.
- **Correctif proposé** : `LinearVelocity` vers le centre (simulée par le propriétaire), comme `runMotion` de T-009, avec contrôle de position en fin de zone. Ce changement corrige aussi S-07 (1), puisque la physique respecte les murs.

### S-10 — MINEUR — Rayons arrêtés par des parties non solides

`excludeParams` n'exclut que les personnages. Les volumes déclencheurs, bornes invisibles et décors `CanCollide = false` mais `CanQuery = true` bloquent ligne de vue, Pas du Néant et Ressort Météore. **Correctif** : `params.RespectCanCollide = true`, ou un groupe de collision « Arena » en liste d'inclusion.

### S-11 — MINEUR — « Au sol » lu sur `Humanoid.FloorMaterial`

`grounded` dépend de l'état de l'Humanoid, simulé chez le propriétaire, et renvoie `true` si l'Humanoid est absent. Un client peut ainsi lancer en l'air une capacité qui l'interdit (`CanCastInAir = false`). **Correctif** : `world.groundBelow(position, Tech.GroundedProbe)` côté serveur ; refuser si l'Humanoid est absent.

### S-12 — MINEUR — Marquage de la Fracture après le départ du lanceur

`updateMarking` ne vérifie pas que le lanceur est toujours là, alors que l'Orbe le fait (`DespawnOnCasterDeath`). La rupture appelle `applyHit(owner parti, ...)` : `attacker` vaut `nil` dans la session, et le crédit de KO peut revenir à un joueur absent. `FighterService` n'appelle pas `runtime:clearFor` à `PlayerRemoving`. **Correctif** : `Players.PlayerRemoving:Connect(function(p) runtime:clearFor(p) end)`, plus un drapeau de configuration pour la Fracture (à trancher par AG-02 : la rupture survit-elle au KO du lanceur ?).

### S-13 — MINEUR — Garde-fous de configuration et contrats

- `teleportDestination` boucle `while dist > 0 do dist -= TeleportSearchStep`. Avec `TeleportSearchStep ≤ 0`, la boucle est infinie et le serveur se fige. Même risque d'arc dégénéré avec `SimulationStep ≤ 0`. **Correctif** : `Registry.validateAll` exige que ces valeurs `Tech` soient strictement positives.
- `canSelect` accepte `context == nil`. Le blocage en file ne tient donc que si T-011 et T-012 posent `UB_Context = "Queue"`, et le blocage en match que si T-011 pose `UB_MatchId`. C'est à inscrire au contrat T-011 (avec `clearFor` et `inCinematic`, réserve 5).

### S-14 — MINEUR — Réseau

- `moveTo` à chaque `Heartbeat` sur des racines ancrées (traction, saut) réplique un `CFrame` par frame à **tous** les clients de l'instance, sans interpolation pour une pièce ancrée. Le coût estimé est d'environ 2 à 4 Ko/s par personnage déplacé et par client, pendant 0,25 à 0,5 s, très en dessous des 60 Ko/s d'ENF-PERF-006. En revanche, les saccades sont visibles (réserve 2). **Correctif** : les événements `Leap` et `Grab` portent déjà `from`, `to` et `duration`. Le client peut animer localement ; le serveur se contente de poser la position à 20 Hz et la position finale.
- `CombatEvent` est diffusé par `fireList` aux joueurs du match, ou dans un rayon de 150 studs hors match. C'est conforme à T-005 S-13. La Rafale émet 8 `Tick` en environ 1 s : acceptable.
- À préserver : les actions de capacité n'ont pas de `hitbox`. Si une évolution en ajoute une, `CombatHitClaim` avec le `seq` de la capacité deviendrait un chemin de dégâts réclamés. Il faudra alors refuser explicitement `a.kind ~= "M1" and a.kind ~= "Heavy"` dans `claimHit` (T-009).

## 3. Performance : synthèse

| Poste | Estimation | Seuil | Verdict |
|---|---|---|---|
| CPU serveur, Fighters (moyenne, N_inst = 20) | 0,3 à 1,5 ms par pas | ENF-PERF-004 : ≥ 50 Hz (20 ms) | Probablement OK ; NON MESURÉ |
| CPU serveur, Fighters (pire cas, 20 actions) | 2 à 8 ms par pas | idem | Marge faible : appliquer S-08 avant SM-4 |
| Mémoire serveur | Actions et effets purgés à chaque pas ; références aux Instances libérées avec l'effet ; aucune fuite trouvée | — | OK (statique) |
| Réseau | `CombatEvent` : environ 5 Ko/s par client en arène chargée ; `CFrame` des déplacements : par rafales | ENF-PERF-006 : ≤ 60 Ko/s | OK (estimé) |
| FPS client | Non évalué (contrôleur hors périmètre de cette revue) | ENF-PERF-001 | À mesurer en SM-3 |

## 4. Priorité des corrections (AG-04), puis nouveau contrôle (AG-09)

1. S-07, S-05, S-06 : correctifs locaux à `Runtime`, testables sous Lune (doublure existante).
2. S-04, puis S-03 (vérification dans Studio par le propriétaire, ajout au scénario §6).
3. S-01, puis S-02 : contrat d'exemption à publier (AG-03 / AG-00) avant la fiche ADM.
4. S-08 à S-14 : avant SM-4.

Tests Lune proposés : Orbe contre un mur fin, aucune attraction ni coup derrière (S-07) ; Implosion avec une cible derrière un mur, échec ou verrou refusé (S-05) ; comportement qui lève une erreur, les autres actions continuent et tout est désépinglé (S-06) ; Grappin puis ultime d'un tiers sur la même cible, épinglage maintenu (S-04) ; dérive de 5 studs pendant l'activation du Poing Colosse, annulation (S-01).

## 5. Revue ciblée du 22/12/2026 (S-01 à S-07)

| Champ | Valeur |
|---|---|
| Date | 22/12/2026 |
| Demande | Fiche T-010, section « Ensuite », point 2 : revue ciblée de S-01 à S-07 après les lots 1 et 2 d'AG-04 |
| Code relu | Copie figée de l'état livré le 22/12/2026 (commit `354afb1` plus modifications non commitées). À l'heure de la revue, `Pin.luau`, `PinCounter.luau`, `Runtime.luau` et `FighterService.luau` sont identiques dans le dépôt. En lecture : `Session.setCinematic`, `Fighter.setCinematic`, `Combat/Signal`, `MatchService` (appels à `clearFor` et écritures d'`Anchored`) ; preuves `T-010-preuves.md` §6 et §9 |
| Exécution | Sur une copie de la copie, jamais dans le dépôt : Lune **461/461**. 7 sondes AG-10 (P1 à P6, doublure de `FighterKits.spec`), non versées au dépôt (fichier hors de mon périmètre) : leurs résultats sont cités ci-dessous |
| Limites | Revue statique et Lune. `SetNetworkOwner` est NON TESTÉ en jeu (pas de Studio). Performances NON MESURÉES : seuls les nombres de rayons sont mesurés (sous Lune), les durées sont des estimations |

### 5.1 État des constats S-01 à S-07

| Constat | État | Robustesse (client modifié, erreurs) | Nouveau risque |
|---|---|---|---|
| S-01, partie 1 | **Corrigé** pour les formes demandées : cône du Poing Colosse (`ultContains`, `ultCandidates`), ligne et portée de saisie du Grappin, verrou de l'Implosion, contrôle du conflit A3. | `cast.origin` est relevé une fois, à la réception de l'intention, puis jamais relu chez le client. Une dérive pendant l'activation n'allonge plus aucune portée (4 tests, 4 mutations détectées). | **N-01** : la destination de traction du Grappin et la pose de fin du Poing Colosse partent encore de la position courante du lanceur, sans contrôle d'obstacle. |
| S-03 | **Corrigé dans le code** : `Pin.apply(false)`, appelé seulement au désancrage final, fait `Anchored = false`, met la vitesse à zéro, puis `SetNetworkOwner(joueur)` dans un `pcall`, ou `nil` (serveur) pour un mannequin. **NON TESTÉ en jeu** : scénario §6, étapes 4, 6, 11 et 12, au propriétaire. | Un échec est journalisé (`warn`) et n'interrompt rien. Dans ce cas, le moteur garde l'attribution automatique (risque initial), mais l'échec est visible. Le propriétaire est déduit côté serveur, jamais d'une donnée client. | Garantie complète seulement quand T-011 passera par `Pin` (son lot 2). Dans la copie, `MatchService` écrit encore `Anchored` lui-même (l. 130 et 551) : `setFrozen(false)` ne rend pas la propriété réseau, et un `FighterPin` revenu à 0 désancre un joueur gelé par `MatchService`. C'est le S-04 de la revue de T-011, pas un défaut de T-010. |
| S-04 | **Corrigé.** Compteur par personnage et par motif (`FighterPin`, `MatchFreeze`). Désancrage seulement au retour du total à 0. Une libération sans demande en cours est ignorée, un motif inconnu lève une erreur. `pinOwner` et `move` donnent la main à la dernière action qui épingle. Le Grappin s'arrête sur une cible en cinématique avec un tiers. | Aucune entrée client. Au départ d'un joueur, `Pin` oublie ses demandes (`PlayerRemoving`) et les libérations tardives du Runtime sont ignorées (aucune fuite). Les tests (a), (b) et (c) et les 6 tests de `FighterPins` passent ; mutations S04-1 à S04-4 détectées. | **N-03** (épinglage posé par une action déjà terminée, en cas de ré-entrance) et **N-04** (contrat de `Pin`). |
| S-05 | **Corrigé.** Le verrou de l'Implosion exige `lineOfSight(origine, candidat)` et passe au candidat visible suivant. `aimPoint` coupe au premier obstacle avec un recul de `AimWallMargin` (1,5), pour la Fracture comme pour l'Implosion. L'évaluation se fait ensuite avec la ligne de vue depuis le centre figé. | Le point client de la Fracture est borné à 15 studs, puis coupé au mur. L'Implosion ne lit aucun point client. Résidu connu : l'origine reste la position répliquée du client au lancement (S-01 partie 2, S-02). | Aucun. Le défaut retenu (candidat suivant, sinon droit devant borné au mur) reste à confirmer par AG-02 avec I-4. |
| S-06 | **Corrigé.** Un `pcall` par action et par effet. En cas d'erreur, `abortCast` marque l'action `done`, rend chaque épinglage (chacun dans un `pcall`), libère les participants (`releaseCinematic`) et diffuse `Cancel`. `releaseCinematic` est isolé par participant, et `clearFor` isole chaque arrêt et chaque `ZoneEnd`. `FighterService` garde un `pcall` externe, avec journal limité à une fois par 5 s. | `clearFor` ne lève jamais, vérifié à la lecture : `abortCast` ne peut pas lever, et `report` protège le journal. C'est **sûr et préférable** : une erreur levée interromprait la boucle `ResetRound` de T-011, et les joueurs suivants ne seraient ni remis à zéro ni placés. Rien n'est perdu : chaque panne passe par `world.log = warn`, et l'action est toujours retirée et désépinglée. | **N-02** : un état résiduel borné reste possible après une panne (participant resté `Cinematic`, jauge non réconciliée). Aucun déclenchement client trouvé. |
| S-07 | **Corrigé.** Contre un mur, le centre recule de `ProjectileRadius` (2). Seuls les membres en ligne de vue du centre sont retenus, avant la troncature à `MaxTargets`. Ce filtre sert à l'attraction, aux coups et aux maintiens. Chaque pas d'attraction sonde l'obstacle, demi-largeur du corps comprise. | Aucune entrée client. La traction suit la droite centre-membre, déjà vérifiée par la ligne de vue. 3 mutations détectées. Résidus connus : un obstacle plus bas que la racine n'arrête ni le rayon ni le pas (comme pour le reste du kit) ; S-09 (`PivotTo` sur un personnage possédé par le client) et S-10 (rayons arrêtés par des parties non solides) restent ouverts. S-10 pèse un peu plus, car les lignes de vue sont plus nombreuses. | **N-05** : coût des rayons, voir le §5.3. |
| S-02 | **Non traité** (hors de cette passe, comme prévu). Aucun contrat d'exemption ; aucune boucle anti-mouvement (`SpeedTolerance` et `TeleportDistance` n'existent que dans `Config/Security`). | — | N-01 en dépend en partie : sans anti-mouvement, la position du lanceur reste libre. |
| S-01, partie 2 | **Non traitée** (conseillée, non exigée). Ni tolérance de dérive, ni `Suspicion`. | — | Devient plus utile avec N-01. |

Constaté en passant (hors passe, autorisé par la fiche mais non fait) : S-11 (sol lu sur `FloorMaterial`), S-12 (`PlayerRemoving` vers `clearFor` dans `FighterService`) et S-13 (valeurs `Tech` strictement positives dans `validateAll`) restent ouverts.

### 5.2 Nouveaux constats

#### N-01 — MAJEUR — Victime déplacée à travers un mur : traction du Grappin et pose de fin du Poing Colosse

- **Constat** :
  - `GrabLine` calcule `d.to = position courante du lanceur + aim × PullEndDistance` (`Runtime.luau`, l. 372-375). La cible est ensuite déplacée par `moveTo`, c'est-à-dire `PivotTo`, sans collision, sur le segment `d.from → d.to`, sans sonde d'obstacle.
  - `endCinematic` (`ConeCinematic`) pose la victime en `position courante du lanceur + d.dir × VictimEndOffsetForward` (6 studs, l. 908-915), sans rayon.
  - Ce sont les deux derniers déplacements scriptés sans contrôle d'obstacle : le saut, le Pas du Néant, l'Orbe et l'Implosion en ont un.
  - Le §9.7 des preuves justifie ce choix (« cela ne peut pas allonger une portée »). C'est exact pour la portée. Mais la destination reste choisie par le client, et elle traverse les murs.
- **Reproduction** (sondes Lune, sur copie) :
  - **P2, jeu légitime** : lanceur en z = 0 ; victime à 2,5 studs, contre un mur en z = −3,5. Le Poing Colosse réussit, et la victime est posée en z = −6, derrière le mur (30 dégâts). Contre un mur invisible de bordure d'arène, la victime sort de l'arène.
  - **P1, client modifié** : pendant l'activation du Grappin, la racine du lanceur passe à 30 studs sur le côté, derrière un mur (x = 10). La saisie est validée depuis le point figé, ce qui est correct. Mais la cible est ensuite tirée jusqu'en (30 ; −2,5), de l'autre côté du mur, puis reçoit le coup de tête. Si le lanceur est au-dessus du vide, la cible est lâchée au-dessus du vide.
  - **P2b, client modifié** : une dérive de 40 studs pendant l'activation du Poing Colosse pose la victime en (40 ; −6), derrière un mur en x = 20.
- **Gravité** : MAJEUR. Le défaut est de même nature que S-07 (1), « la cible traverse le mur », que AG-00 a jugé bloquant le 20/12/2026. Il se reproduit sans triche avec le Poing Colosse.
- **Correctif proposé** (AG-04, `Runtime.luau` seulement, aucune nouvelle valeur `[EQ]`) :
  1. Grappin : calculer `d.to` depuis `d.origin`, qui vaut `cast.origin` pour une saisie. Aucun effet pour un joueur honnête, dont `WalkSpeed` vaut 0 pendant l'action.
  2. Grappin : à la saisie, sonder `world.obstacle(d.from, d.to)` et raccourcir `d.to` de la demi-largeur du corps, comme le pas de l'Orbe.
  3. Poing Colosse : calculer `front` depuis `cast.origin`, puis le borner au premier obstacle, par exemple `self:aimPoint(cast.origin, d.dir, front, ult.VictimEndOffsetForward)`, qui coupe au mur, recule de `AimWallMargin` et pose au sol.
  4. Tests : P2 (victime posée devant le mur) et P1 (cible jamais au-delà du mur, destination à `PullEndDistance` du point figé), chacun avec sa mutation.

#### N-02 — MINEUR — Panne masquée : état résiduel après `abortCast` ou `clearFor`

- **(a) Participant resté en `Cinematic`** (sonde P4) : si `setCinematic(cible, false)` échoue pendant `clearFor`, la cible est encore `Cinematic` dans CombatApi 10 s plus tard, alors que `inCinematic` est faux. L'état `Cinematic` n'a pas de fin automatique (`Fighter.setCinematic`, T-009). En match, le `resetCombatant` de T-011 répare l'état. Au hub, seul un mannequin peut être concerné, car les joueurs ne s'y ciblent pas.
- **(b) Jauge non réconciliée** (sonde P3) : une erreur survient après les dégâts finaux, à la sortie de cinématique de la cible, et `abortCast` prend la main. La cible a perdu 30 PV, mais la jauge du lanceur reste à 100, et un nouvel ultime est accepté aussitôt. L'inverse est aussi possible : une erreur dans `cancel` avant `setAwakening` laisse la jauge à 100 au lieu de 25.
- **Déclenchement** : aucun déclenchement par un client n'a été trouvé. Les appels en cause ne dépendent d'aucune donnée client, et `Session.setCinematic` ignore une clé absente. Chaque panne est journalisée.
- **Correctif proposé** :
  1. Dans `endCinematic`, poser la jauge (`gaugeAfter("hit")`) avant l'`applyHit` final, ou noter `d.finalApplied` et le reprendre dans `abortCast`.
  2. Réessayer au pas suivant, dans une liste bornée, les sorties de cinématique en échec. Autre solution, côté T-009 via AG-00 : une durée maximale de l'état `Cinematic` (`CinematicMax` plus une marge).
  3. Facultatif : `clearFor` renvoie `false` après une panne, pour que T-011 la journalise.

#### N-03 — MINEUR — Ré-entrance : épinglage posé par une action déjà terminée

- **Constat** : `pin()` ne vérifie pas `cast.done`. `evaluateUlt` et `GrabLine` épinglent juste après un `applyHit`, et les signaux de CombatApi sont synchrones (`Combat/Signal`). Si un abonné de `KO`, `DamageDealt` ou `Parried` appelait `clearFor` pendant cet `applyHit`, l'action serait terminée, puis ré-épinglerait ses participants.
- **Reproduction (sonde P5)** : il reste 1 demande pour A et 1 pour D. A et D sont ancrés et en `Cinematic`, alors qu'aucune action n'est en cours : le blocage est permanent.
- **Chemin actuel** : aucun. T-011 traite le KO par des commandes produites au pas suivant (`routeKO`, puis `stepAll`).
- **Correctif proposé** :
  - `pin()` ne fait rien si `cast.done` ;
  - `evaluateUlt` et `GrabLine` s'arrêtent si `cast.done` après un `applyHit` ;
  - inscrire au contrat de T-011 : ne jamais appeler `clearFor` depuis un abonné d'un signal de CombatApi.

#### N-04 — MINEUR — Contrat de `Pin` : clé, `refresh`, départ

- **Clé non normalisée** : une demande faite avec le `Model` du personnage d'un joueur et une autre avec le `Player` créent deux compteurs pour la même racine. Le premier qui revient à 0 désancre, malgré l'autre demande. Correctif d'une ligne dans `Pin` : convertir un `Model` de joueur en `Player` (`GetPlayerFromCharacter`).
- **Retour de `refresh`** : `Pin.refresh` renvoie `true` dès qu'il reste des demandes, même sans `HumanoidRootPart`, alors que le §9.9 dit « `true` si réappliqué ». Il faut corriger le retour ou le texte.
- **`refresh` non branché sur l'apparition du personnage** :
  - Pour `FighterPin`, c'est acceptable. Le Runtime rend ses demandes au pas qui suit la mort (`alive` devient faux), bien avant la réapparition, et T-011 appelle `clearFor` avant `LoadCharacter`.
  - Pour `MatchFreeze`, tout repose sur T-011. À vérifier à la revue de son lot 2 : aujourd'hui, `MatchService` ré-ancre lui-même à `CharacterAdded` (l. 551).
- **Départ d'un joueur** : `clear` appelle `SetNetworkOwner` sur un joueur qui part. Un avertissement est possible, sans effet. Facultatif : ne pas rendre la propriété si `player.Parent == nil`.

#### N-05 — MINEUR (performance, NON MESURÉ) — Rayons ajoutés par S-07 à chaque frame

Voir le §5.3. Le correctif est S-08 (1), dont la priorité est relevée, plus une ligne de vue des membres limitée à 5 Hz.

### 5.3 Performance des corrections (pire cas de l'Alpha, DP-2)

| Poste | Valeur | Origine |
|---|---|---|
| Orbe, zone active | Au plus 10 rayons par frame (6 lignes de vue et 4 sondes), avec 6 mannequins regroupés exprès ; 590 rayons sur 4 s, dont 91 frames de zone. Avant la correction : des lignes de vue aux seuls instants des coups, au plus 4 par coup | Mesuré sous Lune (sonde P6) |
| Implosion, Fracture | 2 lignes de vue et 1 rayon d'obstacle au lancement (Implosion) ; 1 rayon d'obstacle au lancement (Fracture) | Mesuré (P6) ; négligeable |
| `Pin`, `pcall` | Appels aux seules transitions ; un `pcall` par action ou effet actif, soit au plus une vingtaine | Lecture ; négligeable |

Pire cas de l'Alpha :
- 20 joueurs par instance, et seul le Duel est actif (le FFA arrive en vague B).
- 8 joueurs en arène, avec au plus 1 membre par zone.
- 12 joueurs au hub, sur les 6 mannequins espacés de 14 studs : au plus 2 membres par zone, 3 avec le mannequin mobile.

Si les 20 zones sont actives à la même frame, cela fait environ 12 × 6 + 8 × 2, soit **environ 90 rayons par frame**.

Chaque rayon reconstruit `excludeParams()` (S-08) : `combatants()`, avec environ 26 `getState`, puis la liste des personnages et un `RaycastParams` neuf. L'estimation est de 30 à 90 µs par rayon :
- dans ce pire cas synchrone, **environ 3 à 8 ms de plus par frame** ;
- en moyenne, **0,4 à 1,3 ms**, car une zone dure 1,5 s sur un cycle d'environ 9,4 s, soit environ 3 zones actives à la fois.

Ce coût s'ajoute au pire cas de S-08 (2 à 8 ms) : la marge sur les 20 ms d'ENF-PERF-004 devient faible.

Correctif proposé :
- S-08 (1) : un seul `RaycastParams` par pas. Le coût d'un rayon court tombe à quelques µs, et le pire cas sous 1 ms.
- Lignes de vue des membres de l'Orbe gardées en cache et rafraîchies toutes les `ZoneStunRefresh` (0,2 s).

À traiter avant SM-4. Mesure par AG-12 au micro-profileur, avec l'étiquette `debug.profilebegin("Fighters.step")`.

### 5.4 Verdict proposé à AG-00

- Les bloquants du critère 6, S-05, S-06 et S-07, sont **corrigés et robustes** face à un client modifié et aux erreurs.
- S-04 est corrigé. S-03 est corrigé dans le code, mais NON TESTÉ en jeu. S-01 partie 1 est corrigée pour les formes demandées.
- Un nouveau constat **MAJEUR, N-01**, se reproduit sans triche (Poing Colosse contre un mur) : il est de même nature que S-07 (1).
- **Statut proposé : À CORRIGER, limité à N-01.** C'est un correctif local à `Runtime`, avec 2 tests. Les mineurs N-02 à N-05 peuvent suivre au lot 3 ou avant SM-4.
- Si AG-00 retient N-01 en réserve, la revue ciblée ne relève rien d'autre de bloquant pour le critère 6.
- Après correction de N-01 : contrôle AG-09 (tests P1 et P2), puis relecture AG-10 limitée à N-01.
