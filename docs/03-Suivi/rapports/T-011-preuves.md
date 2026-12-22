# T-011 — Preuves de livraison (hub gris, Training, disques 1v1, arènes, match, MVP simple)

| Champ | Valeur |
|---|---|
| Tâche | T-011 (FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002) |
| Agent | AG-04 |
| Date | 18/12/2026 ; mise à jour le 22/12/2026 (lots 1 et 2 des corrections, §7) |
| Statut proposé | 22/12/2026 : lots 1 et 2 prêts pour validation, à recontrôler (AG-09, puis revue ciblée AG-10) ; lot 3 non commencé |
| Branche | `dev`, aucun commit (consigne) |

## 1. Inventaire de l'existant (code écrit le 16/12/2026)

| Élément | État au 18/12 avant reprise | Constat |
|---|---|---|
| `src/shared/Config/Pvp.luau`, `Mvp.luau` | Présents | Report de `alpha-config.md` §5 et §6 complet |
| `src/shared/Match/` : `Matchmaker`, `ArenaPool`, `MatchFlow`, `Round`, `Mvp`, `Rewards`, `Registry`, `CombatLink`, `Layout` | Présents, purs | Logique complète : présence, file, décompte, allocation atomique, rounds, fin idempotente, forfait, MVP, cérémonie, gains calculés |
| `tests/Match*.spec.luau`, `tests/MvpScore.spec.luau` | 58 tests, tous passés | Critères 2 et 3 couverts côté logique |
| `src/server/World/**` | **Absent** | Carte grise non construite |
| `src/server/Services/Match/` | **Vide** (`.gitkeep`) | Aucun adaptateur Roblox : rien ne tournait en jeu |
| `src/client/Controllers/Match/` | **Vide** | Pas de `MatchClientReady` envoyé (chaque match aurait attendu 5 s puis retiré les joueurs à 15 s) |

## 2. Fichiers créés ou modifiés (tous dans la liste autorisée)

| Fichier | Nature |
|---|---|
| `src/server/World/GreyMap.luau` | **Créé** : hub 400 × 400 (sol, murs, place, 8 `SpawnLocation`), 6 disques (modèles tagués `UB_Disc`, attributs §1.9, anneau coloré selon l'état), zone Training et 6 mannequins (tag `UB_Dummy`, attribut `UB_DummyKind`), 4 arènes (sol, couvertures, murs invisibles, plafond à 80, podium). Géométrie issue de `Layout` (Config) |
| `src/server/Services/Match/MatchService.luau` | **Créé** : relevé des disques (0,25 s), Matchmaker, lancement (GUID, attributs `UB_MatchId`/`UB_Team`/`UB_Context`), placement, gel (ancrage du `HumanoidRootPart`), exécution des commandes de `MatchFlow`, cérémonie (placement, animation par défaut à `bannerAt`), retour au hub, déconnexions, rattrapage sous la carte (RG-HUB-03, RG-HUB-09), contexte `Hub`/`Training`/`Queue`/`Match`, compteur de dégâts et pas latéraux des mannequins |
| `src/client/Controllers/Match/MatchController.luau` | **Créé** : sonde du sol puis `MatchClientReady` (RG-PVP-08), « Reset » désactivé en match (RG-PVP-15), caméra de la cérémonie (travelling depuis `MvpStart.startAt`) |
| `src/shared/Match/Training.luau` | **Créé** (pur) : contexte du joueur, compteur de dégâts cumulés, mannequin Mobile |
| `src/shared/Match/MatchFlow.luau` | Modifié : évènement `MatchEvent Forfeit { winnerUserId }` envoyé au restant avant la fin (attendu par `Config.UI.MatchEvents.Forfeit`, T-012) |
| `src/shared/Config/Pvp.luau` | Modifié : table `Tech` (noms d'attributs, tag, clés `Notify`, attentes), `World.Hub.ReachMaxSeconds` (CA-HUB-001-1) |
| `tests/MatchTraining.spec.luau` | **Créé** : 6 tests |
| `tests/MatchFlow.spec.luau` | Modifié : CA-PVP-005-1 vérifie aussi l'évènement `Forfeit` (restant seul) |

Aucun Remote ajouté : `MatchClientReady` et `MvpSkip` existaient (schéma strict `{ matchId = chaîne ≤ 64 }`, débit 3/2 et 2/1). Le serveur revérifie que le `matchId` est celui du joueur. Rien n'a été modifié dans `Fighters/**`, `Controllers/UI/**`, `Config/init.luau`, `Assets.luau`, ni dans les fichiers de T-009.

## 3. Branchements

- **Combat (T-009)** : `CombatLink.connect(CombatApi, …)` : `KO` → `Registry.routeKO`, `DamageDealt` (`info.prevented` = dégâts bloqués) → `Registry.routeDamage` (uniquement entre membres du même match). `setCombatEnabled(false)` au lancement, pendant la préparation, entre les rounds et pendant la cérémonie ; `true` au combat et au retour. `resetCombatant` au lancement, à chaque round (jauge d'Éveil conservée, RG-PVP-01) et au retour. Le ciblage entre matchs reste filtré par `CombatApi`/`Session.isTarget` (attribut `UB_MatchId`).
- **Combattants (T-010, message AG-00 du 18/12)** : à chaque `ResetRound`, `FighterService.clearFor(player)` puis `CombatApi.resetCombatant(player)` ; la sonde de fin de round renvoie « cinématique » tant que `FighterService.inCinematic(player)` (ou `CombatApi.getState == "Cinematic"`) est vrai pour un membre, ce qui retarde `Round.resolve` (A4). Le combattant du match est `FighterService.fighterOf(player)` au lancement (RG-PVP-06). Le changement de combattant en file est refusé par `FighterService` grâce à `UB_Context = "Queue"` (RG-CHR-03).
- **Profil (T-008)** : non sollicité. Exclus de la fiche : récompenses attribuées (P-04). Les gains sont calculés et écrits au journal (`print "[Match] {json}"`), et transmis dans `Results`.

## 4. Commandes et résultats (18/12/2026, racine du dépôt)

Consigne : `tools/check/run.sh` **non lancé en entier** (il régénère `Assets.luau`, en cours de fusion par AG-15). Étapes jouées séparément :

| Commande | Résultat |
|---|---|
| `tools/bin/lune.exe run tests/run.luau` | **375 réussis, 0 échec** (dont 65 tests Match/Mvp : MatchArena 4, MatchConcurrent 3, MatchFlow 13, MatchLayout 7, MatchQueue 13, MatchRewards 7, MatchRound 7, MatchTraining 6, MvpScore 5) |
| `tools/bin/stylua.exe --check src/client/Controllers/Match src/server src/shared/Match src/shared/Config tests` | OK. Remarque : `--check src` entier signale `Controllers/UI/HudModel.luau` et `HubController.luau` (T-012, hors périmètre, non touchés) |
| `tools/bin/selene.exe src tests` | 0 erreur, 0 avertissement |
| `python tools/check/check_source.py` | 98 fichiers conformes (aucun nombre hors Config, aucun `rbxassetid`) |
| `tools/bin/rojo.exe build default.project.json -o <scratchpad>/UB.rbxlx` | Build OK (sortie hors dépôt) |

### Critères de la fiche

| # | Critère | Résultat |
|---|---|---|
| 1 | `run.sh` code 0 | **Non joué en entier (consigne)** ; ses étapes StyLua, Selene, Lune, check_source et Rojo passent séparément. À rejouer par AG-15 après fusion du manifeste |
| 2 | Tests Lune : file et décompte (entrée, sortie, annulation), allocation (plus d'arène libre), rounds et fin, abandon et déconnexion, score MVP et égalité (P-03) | Satisfait : MatchQueue (CA-PVP-001-1/2, annulation, déconnexion, Full, NotReady, LongWait), MatchArena (CA-PVP-003-1, ordre ArenaWait), MatchRound (TA-PVP-006-1/2, CA-PVP-006-1), MatchFlow (CA-PVP-003-2, RG-PVP-08, BO3, CA-PVP-004-2, CA-PVP-005-1, abandon, TA-MVP-002-1, CA-MVP-002-2, A2), MvpScore (TA-MVP-001-1/2, P-03, RG-MVP-03), MatchRewards (RG-PVP-02, RG-PVP-11) |
| 3 | Plusieurs matchs simultanés sans conflit (test) | Satisfait : MatchConcurrent (3 matchs, 3 arènes distinctes, KO et dégâts routés vers le seul match commun, fins indépendantes, arènes libérées) |
| 4 | Scénario Studio écrit | §5 ci-dessous (**non joué** : pas d'accès Studio) |

Couverture complémentaire : CA-HUB-001-1 (MatchTraining, calcul à 16 studs/s), CA-HUB-004-1 (MatchLayout, distances ≥ 1 000), FON-HUB-002 compteur et Mobile (MatchTraining).

**Non couvert par un test automatique** (rien n'est déclaré passé) : MatchService, GreyMap et MatchController (API Roblox), CA-PVP-002-2 et CA-MVP-002-1 (synchronisation multi-clients), CA-PVP-004-1 (50 matchs), TA-PVP-005-1 (Reset), CA-HUB-004-2 (murs), CA-HUB-001-3 (budget), TA-PVP-006-3 (jauge conservée en jeu : `resetCombatant` sans `resetAwakening`, vérifié par lecture). → Scénario §5.

## 5. Scénario Studio (propriétaire) : 2 joueurs, disque, match, fin, MVP, retour

Préparation : `rojo serve` (ou le build), Test > Serveur local, **2 joueurs**. `Config.Combat.Tech.HubPvpEnabled` reste `false`.

1. **Hub** : les deux joueurs apparaissent sur la place (8 points en cercle), éclairage de fin de journée. `UB_Context = "Hub"`. Un M1 de J1 sur J2 dans la place ne fait rien (CA-HUB-001-2). Marcher jusqu'au disque le plus proche prend ≤ 10 s (CA-HUB-001-1).
2. **Training** : entrer dans la zone grise-bleue → `UB_Context = "Training"`. Frapper un mannequin : `UB_DummyDamage` augmente, puis revient à 0 après 5 s sans coup. Le mannequin « Mobile » se décale de ±6 studs toutes les 1,5 s. Mannequin KO : remis à neuf après 3 s (T-009).
3. **Disque** : J1 traverse un disque `Duel1` en courant → pas d'inscription (CA-PVP-001-1). J1 reste dessus 0,5 s → `UB_DiscId = "Duel1"`, `UB_Context = "Queue"`, disque `UB_State = "Waiting"`, `UB_Count = 1`, anneau jaune (CA-PVP-001-2). J1 sort > 0,5 s → désinscrit, anneau blanc.
4. **Décompte** : J1 puis J2 sur le même disque → `MatchEvent CountdownStarted { endsAt }`, anneau vert, `UB_CountdownEnd`. J2 sort pendant le décompte → `CountdownCancelled`, anneau jaune. J2 revient → nouveau décompte de 5 s.
5. **Lancement** : `MatchEvent Launch`, téléportation à l'arène A1 (x = 1 500), face à face, figés. `UB_MatchId` (GUID), `UB_Team` 1 et 2, `UB_Context = "Match"`. Le menu Échap > Reset est désactivé (TA-PVP-005-1). `Prep` puis, 3 s plus tard, `RoundStart` ; aucun coup n'a d'effet pendant la préparation (CA-PVP-003-2). Depuis le hub, l'arène n'est pas visible (CA-HUB-004-1).
6. **Rounds** : J1 met J2 KO → `KO`, `RoundEnd { winnerUserId = J1, reason = "KO" }`, `Score`. 2 s après : J2 réapparaît (ou est remis à neuf) sur son point d'équipe, `Prep` du round 2, PV 100, jauge d'Éveil conservée (TA-PVP-006-3). Sauter hors de l'arène : mur invisible ; tomber sous le sol (si possible) : replacé au point d'équipe.
7. **Fin et MVP** : second KO de J1 → `MvpStart { userId = J1, startAt, duration = 6,5 }`. J1 sur le podium, J2 à 8 studs face à lui, travelling de caméra de 1 s (animation par défaut jouée seulement si l'asset est publié, sinon pose fixe). J2 clique « Passer » après 2 s (UI T-012) → `Results` pour J2 seul ; J1 continue. À T0 + 6,5 s : `Results` pour J1.
8. **Retour** : 10 s après l'écran de fin → `ReturnToHub`, les deux joueurs sur la place, attributs effacés, `UB_Context = "Hub"`. La sortie serveur affiche une ligne `[Match] {…}` (gains calculés, P-04).
9. **Forfait** : relancer un match puis fermer le client de J2 en plein round → J1 reçoit `Forfeit` puis gagne en ≤ 2 s (CA-PVP-005-1), cérémonie, gains × 0,5.
10. **Arène occupée** (optionnel, 6 joueurs) : 3 disques 1v1 lancés ensemble alors que l'une des 3 arènes compatibles est déjà occupée → `ArenaWait { position }`, anneau orange (CA-PVP-003-1).

## 6. Interprétations à confirmer (I-x) et points ouverts

**[HYP]** : aucun tranché. Défauts appliqués : A-06 (MVP simple), P-03 (nul : pas de MVP), P-04 (gains calculés seulement), D-18 A (arènes dans l'instance).

- **I-1** : attribut `UB_DiscId` sur le `Player` (disque où il est inscrit), absent du contrat §1.9. Nécessaire au bandeau « En attente… {n}/{max} » de T-012. À confirmer par AG-03.
- **I-2** : messages de file. Les évènements `CountdownStarted`, `CountdownCancelled`, `ArenaWait`, `Launch` et `Forfeit` passent par `MatchEvent`, conformément à `Config.UI.MatchEvents` (T-012). `disc.full`, `queue.not_ready` et `queue.long_wait` passent par `Notify`, car aucun évènement n'est prévu pour eux. T-012 doit éviter les doubles toasts.
- **I-3** : RG-PVP-08, « retiré (déconnexion) » : le joueur non chargé à 15 s est **renvoyé au hub** au lieu d'être expulsé (le match est perdu par forfait). L'expulsion reste possible si AG-00 le préfère.
- **I-4** : gel en préparation et en cérémonie par ancrage du `HumanoidRootPart`, plus `setCombatEnabled(false)`. L'état n'est pas mis à `Cinematic`, donc l'UI ne masque pas le HUD par `UB_State` pendant la cérémonie : elle s'appuie sur `MvpStart`. Même réserve que T-010 R2 (à-coups possibles, à vérifier en Studio).
- **I-5** : mannequins. Corps ancré (pas de knockback visible), PV de combat standard : un KO entraîne la remise à neuf après 3 s (T-009). Le compteur de dégâts cumulés sert d'affichage « PV infinis ».
- **I-6** : RG-HUB-10 (réinitialisation des props à chaque round) est sans objet dans la version grise, car il n'y a ni props mobiles ni débris.

**Points ouverts :**
- **P-1 — NON TESTÉ en jeu** (pas d'accès Studio) : le scénario §5 reste à jouer, ainsi que le critère 1 (`run.sh` complet, par AG-15).
- **P-2 — Training incomplet, hors du périmètre de fichiers (BLOQUÉ partiel)**. Les comportements Bloqueur, Contre-attaquant et Esquiveur demandent que `CombatApi` expose garde, M1 et dash pour un mannequin : ces mannequins se comportent donc en Statiques. Le panneau d'options (cooldowns instantanés, jauge pleine, hitboxes, CA-HUB-002-1 à 3) demande un Remote `SetTrainingOption` et des extensions de `CombatApi` (remise à zéro des cooldowns, diffusion des volumes de hitbox). **La réserve R4 de T-009 (CA-CBT-006-1) n'est donc pas levée** : il faut une fiche Training (AG-00) qui autorise `Services/Combat/**` (ou une extension de contrat par T-009) et `Controllers/UI/**`. `setAwakening` existe déjà pour l'option « jauge pleine ».
- **P-3** : la Fosse (FON-HUB-003), la Galerie et le Belvédère ne sont pas construits (hors fiche). L'anneau de disques et la zone Training sont seulement des plaques grises.
- **P-4** : l'animation `UB_Anim_MvpVictoryPose_Default` n'est jouée que si `Assets.get` renvoie un identifiant. Aujourd'hui elle est vide (manifeste), donc la pose reste fixe.
- **P-5** : la caméra de cérémonie est pilotée par `MatchController`. T-012 ne doit pas la piloter aussi.
- **P-6 — Revue AG-10** : aucun nouveau Remote. À revoir : les handlers `MatchClientReady` et `MvpSkip` (appartenance au match vérifiée côté serveur ; `MvpSkip` borné par `SkipAfter` et `resultsSent`).

## 7. Corrections des lots 1 et 2 (AG-04, 22/12/2026)

Consigne : fiche T-011, section « Décision AG-00 du 20/12/2026 », points 1 à 7. Appliquée après les lots 1 et 2 de T-010 (`FighterService.clearFor` protégé ; module `Fighters/Pin`, API au §9.9 de `T-010-preuves.md`). `Pin`, `PinCounter`, `FighterService` et `Fighters/Runtime` n'ont pas été modifiés (lecture seule). Le lot 3 (points 8 à 12) n'est pas commencé.

### 7.1 État par point

| Point | Constat | État le 22/12/2026 |
|---|---|---|
| 1. S-01 | Une erreur pendant l'exécution des commandes faisait perdre `Release` et `ReturnToHub` | Codé : exécution extraite dans le module pur `Match/Executor` (un `pcall` par primitive, par joueur et par commande ; `Release` traité en dernier ; détachement d'abord), un `pcall` par match dans `Registry.stepAll` et `Executor.stepAll`, un `pcall` par joueur dans `poll`, un par évènement de file, lancement protégé (arène rendue si le match ne peut pas être créé). `FighterService.clearFor`, `inCinematic` et `fighterOf` passent par `fighterCall` (appel protégé). Testé (5 tests, et 1 contrôle statique de l'adaptateur) ; 6 mutations détectées |
| 2. S-02 | Attente de cinématique sans borne | Codé : `Pvp.Flow.CinematicHoldMax` (attente comptée à partir du moment où le round doit être résolu, c'est-à-dire un KO ou la fin du chrono ; journal `Warn` au-delà) ; sondes PV et cinématique protégées dans `_evaluate` ; chien de garde `Pvp.Flow.MatchMaxDuration` en tête de `step`, dans toutes les phases : fin forcée en nul (`forced = true` au journal), résultats envoyés, puis `ReturnToHub` et `Release` dans le même pas. Testé (10 tests) ; 6 mutations détectées et 1 équivalente |
| 3. S-03 | Un client modifié pouvait sortir de l'arène | Codé : `Layout.inArena` et `Layout.arenaAt` (carré du sol + `Pvp.Arenas.BoundsMargin`, plafond + marge, rattrapage sous le sol) ; décision du relevé dans le module pur `Match/Survey.bounds`. Un membre vivant hors limites est replacé dans l'arène et signalé (`CombatApi.Suspicion`, catégorie `Teleport`, motif `arena_bounds`, ligne `[Match] suspicion` au journal) ; une chute sous le sol est rattrapée sans signalement ; un intrus sans match est renvoyé sur la place du hub. Testé (5 tests) ; 5 mutations détectées. Scénario Studio : §7.6, étape 6 b |
| 4. S-04 | Ancrage partagé sans compteur | Codé : gel par `Pin.acquire` et `Pin.release` (motif `MatchFreeze`, clé `Player`) ; plus aucune écriture d'`Anchored` dans T-011 ; `Pin.refresh` après chaque placement d'un personnage figé ; commande `ClearAbilities` dans `_finish`, avant `Freeze`. Testé (2 tests de logique et 3 contrôles statiques) ; 4 mutations détectées. Contrôle `GetNetworkOwner` ajouté au scénario (§7.6, étapes 5, 6 et 9) |
| 5. S-05 | Un joueur revenu sur le serveur était replacé dans l'arène de son ancien match | Codé : `registry:detach` au départ, après `routeLeave` ; `Survey.memberFlow` (match seulement si `flow:isMember`) exigé dans `pollPlayer`, `placeCharacter` (apparition) et `onDied`. Testé (2 tests et 1 contrôle statique) ; 2 mutations détectées |
| 6. S-07 | Réapparition automatique pendant le round suivant | Codé selon la politique d'AG-00 : `Players.CharacterAutoLoads = false` à l'`Init` ; module pur `Match/Respawn` (une seule demande à la fois par joueur ; mort hors match : réapparition après `Pvp.Respawn.OutOfMatchDelay` ; mort en match : rien, c'est le match qui décide) ; `LoadCharacter` appelé à un seul endroit (`spawnCharacter`), dans un `task.spawn` ; état de mort lu avant `resetCombatant`, au début du round comme au retour au hub. Testé (6 tests, 2 tests d'ordre dans `MatchExecutor` et 1 contrôle statique) ; 5 mutations détectées. Vérification Studio : §7.6, étape 6 c |
| 7. AN-06 et S-08 | Éligibilité plus large que le CdCF ; pas de nouveau contrôle après l'inscription | Codé : `Survey.status` renvoie le couple (éligible, vivant). Éligible = vivant, hors match et en état `Neutral`. `Matchmaker.observe(…, eligible, alive)` désinscrit avec le motif `not_ready` un inscrit qui n'est plus vivant pendant plus de `ExitDelay`. `_launch` exclut au lancement un inscrit qui n'est pas vivant : rien n'est réservé et le disque repasse en `Waiting`. Le joueur exclu reçoit `queue.not_ready`. Testé (8 tests) ; 5 mutations détectées |

### 7.2 Fichiers (tous dans la liste autorisée de la fiche)

| Fichier | Nature |
|---|---|
| `src/shared/Config/Pvp.luau` | Modifié : 4 clés `[EQ-proposé]` (§7.3) et `Tech.BoundsSuspicion` (catégorie et motif du signal, clé technique) |
| `src/shared/Match/Executor.luau` | **Créé** (pur) : exécution protégée des commandes, retour au hub, début de round (S-01, S-04, S-07) |
| `src/shared/Match/Survey.luau` | **Créé** (pur) : `memberFlow`, `status`, `bounds` (S-03, S-05, AN-06, S-08) |
| `src/shared/Match/Respawn.luau` | **Créé** (pur) : politique de réapparition (S-07) |
| `src/shared/Match/MatchFlow.luau` | Modifié : `ClearAbilities` avant `Freeze` dans `_finish` ; `_cinematicHold`, sondes protégées, `_warn` (commande `Warn`) ; `_forceEnd` et chien de garde ; champ `forced` au journal |
| `src/shared/Match/Registry.luau` | Modifié : `stepAll` isole chaque match (champ `error`) |
| `src/shared/Match/Matchmaker.luau` | Modifié : paramètre `alive` d'`observe` (par défaut égal à `eligible`) ; désinscription `not_ready` ; exclusion au lancement (`_launch` renvoie `launched`, `waiting` ou `cancelled`) ; parcours d'une copie de la file d'attente d'arène |
| `src/shared/Match/Layout.luau` | Modifié : `inArena`, `arenaAt` |
| `src/server/Services/Match/MatchService.luau` | Modifié (adaptateur) : monde fourni à `Executor` (`newWorld`) ; `Pin` ; `Respawn` ; `pollPlayer` ; `CharacterAutoLoads = false` ; `onDied` ; liste des arènes en cache (`arenaIndex`, nécessaire au contrôle des limites et utilisée aussi par `teamSpawnOf` et la cérémonie) |
| `tests/MatchExecutor.spec.luau` | **Créé** : 9 tests (S-01, S-04, S-07) ; doublure du monde, vrai `Matchmaker` pour les arènes, vrai `PinCounter` pour le gel |
| `tests/MatchSafety.spec.luau` | **Créé** : 10 tests (S-02, cohérence des deux clés avec la configuration) |
| `tests/MatchBounds.spec.luau` | **Créé** : 7 tests (S-03, S-05) |
| `tests/MatchRespawn.spec.luau` | **Créé** : 6 tests (S-07, et contrat 2 : rien n'est exécuté dans l'abonné du signal KO) |
| `tests/MatchEligibility.spec.luau` | **Créé** : 8 tests (AN-06, S-08, rejeu de l'essai E6) |
| `tests/MatchServiceContracts.spec.luau` | **Créé** : 7 contrôles statiques du source de `MatchService` (non exécutable sous Lune) : `CharacterAutoLoads`, un seul `LoadCharacter`, aucun `Anchored`, `Pin` par `Player` avec le motif `MatchFreeze`, `Pin.refresh` dans `pivot`, un seul `clearFor`, `detach` après `routeLeave`, `memberFlow`, `pcall` par joueur |

Les tests existants n'ont pas été modifiés. Le test « une cinématique d'ultime retarde l'évaluation de fin de round » (`MatchFlow`) passe sans changement.

### 7.3 Nouvelles clés de configuration (`Config/Pvp.luau`, toutes `[EQ-proposé]`)

| Clé | Valeur | Justification |
|---|---|---|
| `Arenas.BoundsMargin` | 6 studs | S-03 ; valeur proposée par la revue (« environ 6 studs ») |
| `Flow.CinematicHoldMax` | 4,5 s | S-02 : plus longue `CinematicDuration` de `Config.Fighters` (2,5 s) + 2 s. Un test vérifie qu'elle dépasse toute cinématique et reste inférieure à un round |
| `Flow.MatchMaxDuration` | 540 s | S-02 : pire cas normal = 5 + 5 × (3 + 90 + 4,5 + 2) + 8 + 10 = 520,5 s. Un test vérifie qu'elle dépasse ce calcul ; un autre joue le pire cas (5 rounds au chrono, attente maximale à chaque round, cérémonie) : fin normale à 519 s |
| `Respawn.OutOfMatchDelay` | 3 s | S-07 : mort au hub, au Training ou en file ; aligné sur la Fosse (FON-HUB-003 : 3 s). Testé : inférieur ou égal à l'annonce + la préparation d'un round |

Aucune valeur du CdCF n'a changé. `Tech.BoundsSuspicion = { Category = "Teleport", Reason = "arena_bounds" }` est une clé technique : la catégorie existe dans `Config.Security.Points`.

### 7.4 Contrats d'usage de `Pin` (décision AG-00 du 22/12/2026 sur T-010)

1. **`Pin.refresh` après chaque placement d'un personnage figé.** Tous les déplacements de personnages de T-011 passent par `pivot` : placement dans l'arène, rattrapage, retour dans les limites, cérémonie et hub. `pivot` appelle `Pin.refresh(player)` juste après `PivotTo` si le joueur est figé (`frozen[player]`). Le placement d'un personnage réapparu pendant le gel (`placeCharacter`, à `CharacterAdded`) passe par `placeInArena`, donc par `pivot`, puis rappelle `Pin.refresh`. Garde : contrôle statique « contrat 1 » (mutation S04-4 détectée). La seule autre écriture de position, `pushOut` (poussée hors d'un disque complet, au hub), ne concerne que des joueurs sans match, donc jamais figés.
2. **Jamais de `FighterService.clearFor` depuis un abonné d'un signal de `CombatApi`.** Les abonnés `CombatLink` (KO, dégâts) ne font qu'appeler `registry:routeKO` et `routeDamage`, qui sont purs et ne font que noter dans le match ; l'abonné `DamageDealt` du Training ne touche que le compteur des mannequins. `clearFor` n'apparaît qu'à un seul endroit : la primitive `clearAbilities` du monde, appelée par `Executor` depuis le pas des matchs (`Heartbeat`) ou depuis le handler du Remote `MvpSkip`, qui ne produit que des `Results`. Le handler `Humanoid.Died` (ce n'est pas un signal de `CombatApi`) ne fait que programmer une réapparition. Gardes : contrôle statique « contrat 2 » (un seul `"clearFor"`, aucun appel direct) et test `MatchRespawn` : après `KO:Fire`, aucune primitive du monde n'est appelée avant le pas suivant.
3. **Une seule forme de clé.** T-011 utilise le `Player` partout (`Pin.acquire`, `release` et `refresh`), jamais son `Model`, comme `FighterService` pour un joueur. Le code ne dépend pas de la normalisation N-04 du lot 2 bis de T-010. Garde : contrôle statique « contrat 3 » (le premier argument de chaque appel `Pin.*` est `player`).

### 7.5 Commandes et résultats (22/12/2026, racine du dépôt)

| Commande | Résultat |
|---|---|
| `bash tools/check/run.sh` (avant toute modification, référence) | code 0, Lune 461/461 |
| `bash tools/check/run.sh` (après) | **code 0** : « toutes les vérifications passent » (stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9 ; manifeste validé ; `Assets.luau` régénéré sans changement ; `check_source` : 110 fichiers conformes ; StyLua et Selene : 0 erreur ; build Rojo OK) |
| Tests Lune (dans `run.sh`) | **508 réussis, 0 échec** (461 + 47 nouveaux : MatchExecutor 9, MatchSafety 10, MatchBounds 7, MatchRespawn 6, MatchEligibility 8, MatchServiceContracts 7) |

**Mutations** : jouées dans des copies temporaires de `src/` et `tests/`, placées dans le dossier temporaire de session et recréées pour chaque mutation, hors du dépôt. Suite Lune complète à chaque fois ; témoin sans mutation : 508/508. **34 jouées, 33 détectées, 1 survivante équivalente.**

| ID | Mutation | Détectée par (premier test en échec) |
|---|---|---|
| S01-1 | Primitives du monde sans `pcall` | MatchExecutor « retour au hub du joueur 1 en erreur » (et 3 autres) |
| S01-2 | `Release` exécuté à sa place, pas en dernier | MatchExecutor « Release toujours en dernier » |
| S01-3 | `Registry.stepAll` sans isolation par match | MatchExecutor « le pas d'un match en erreur est isolé » |
| S01-4 | Commande non isolée dans `Executor.run` | MatchExecutor « commande mal formée ou inconnue » (ajouté après une première passe où elle survivait) |
| S01-5 | `ReturnToHub` sans détachement | MatchExecutor « retour au hub du joueur 1 en erreur » (et 3 autres) |
| S01-6 | Relevé sans `pcall` par joueur (adaptateur) | MatchServiceContracts « S-01 » |
| S02-1 | Attente de cinématique sans borne | MatchSafety « sonde toujours vraie » (et 3 autres) |
| S02-2 | Chien de garde supprimé | MatchSafety « PV illisibles en permanence », « cérémonie sans fin » |
| S02-3 | Sonde des PV non protégée | MatchSafety « PV illisibles en permanence » |
| S02-4 | Sonde de cinématique non protégée | MatchSafety « sonde de cinématique en erreur » |
| S02-5 | Attente non remise à zéro au début du round | **Survivante, équivalente** : l'attente est aussi remise à zéro à la résolution du round ; une attente ne peut pas survivre d'un round à l'autre par un autre chemin |
| S02-5b | Les deux remises à zéro supprimées | MatchSafety « l'attente repart de zéro à chaque round » |
| S02-6 | Fin forcée sans `Release` | MatchSafety « PV illisibles en permanence », « cérémonie sans fin » |
| S03-1 | `BoundsMargin` ignorée | MatchBounds « Layout.inArena » (coin, marge comprise) |
| S03-2 | Plafond non contrôlé | MatchBounds « Layout.inArena » (au-dessus) |
| S03-3 | Membre hors limites laissé sur place | MatchBounds « membre hors limites » |
| S03-4 | Intrus sans match non renvoyé | MatchBounds « intrus sans match » |
| S03-5 | Membre mort replacé et signalé | MatchBounds « un membre qui n'est pas vivant » |
| S04-1 | `ClearAbilities` absent de la fin de match | MatchExecutor « ClearAbilities émis avant le gel », « capacité en cours à la fin du match » |
| S04-2 | `ClearAbilities` après le gel | MatchExecutor « ClearAbilities émis avant le gel » |
| S04-3 | Écriture directe d'`Anchored` dans l'adaptateur | MatchServiceContracts « S-04 » |
| S04-4 | Pas de `Pin.refresh` après un placement (contrat 1) | MatchServiceContracts « contrat 1 » |
| S05-1 | `memberFlow` sans `isMember` | MatchBounds « S-05 : un partant détaché » |
| S05-2 | Pas de détachement au départ (adaptateur) | MatchServiceContracts « S-05 » |
| S07-1 | Début de round : mort lue après `resetCombatant` | MatchExecutor « S-07 : début de round » |
| S07-2 | Retour au hub : mort lue après `resetCombatant` | MatchExecutor « S-07 : retour au hub » |
| S07-3 | Demande de réapparition sans garde (deux `LoadCharacter`) | MatchRespawn « une seule demande en cours » |
| S07-4 | Mort en match programmée comme une mort hors match | MatchRespawn « mort en match », « KO en round » |
| S07-5 | `CharacterAutoLoads` non désactivé | MatchServiceContracts « S-07 » |
| E-1 | AN-06 : état Neutre non exigé | MatchEligibility « seul l'état Neutre » |
| E-2 | S-08 : inscrit mort jamais désinscrit | MatchEligibility « désinscrit (motif not_ready) » |
| E-3 | S-08 : pas d'exclusion au lancement | MatchEligibility « essai E6 » |
| E-4 | S-08 : disque exclu gardé en attente d'arène | MatchEligibility « essai E6 », « en attente d'arène » |
| E-5 | S-08 : désinscription immédiate, sans `ExitDelay` | MatchEligibility « désinscrit », « bref passage à 0 PV toléré » |

Script et journal des mutations : dossier temporaire de session (`mutations_t011.py`, `mutations_t011.log`), hors du dépôt. Aucune mutation n'a été appliquée dans l'arbre de travail.

### 7.6 Scénario Studio : ajouts au §5 et au §7 du contrôle AG-09 (propriétaire)

- **Étape 5 (lancement), S-04** : dans la console **serveur**, au `RoundStart`, `print(game.Players.<J1>.Character.HumanoidRootPart:GetNetworkOwner(), game.Players.<J1>.Character.HumanoidRootPart.Anchored)`, puis la même chose pour J2. Attendu : chacun son propre joueur, et `false`. Pendant la préparation : `Anchored = true`.
- **Étape 6 (rounds), S-04** : même relevé au `RoundStart` du round 2. Attendu : propriétaire = le joueur lui-même, et aucun à-coup au départ du combat.
- **Étape 6 b, S-03** : pendant un round, dans la barre de commande **client** de J1, `game.Players.LocalPlayer.Character:PivotTo(CFrame.new(0, 10, 0))`. Attendu : J1 replacé sur son point d'équipe en ≤ 0,25 s, et une ligne `[Match] suspicion Teleport (arena_bounds)` dans la sortie serveur. Depuis le hub, hors match : `PivotTo(CFrame.new(1500, 10, 0))`. Attendu : renvoyé sur la place en ≤ 0,25 s, sans ligne de suspicion. Sauter dans le vide de l'arène (si possible) : replacé, sans ligne de suspicion.
- **Étape 6 c, S-07** : avant le KO, dans la console serveur, `game.Players.<J2>.CharacterAdded:Connect(function() print("CharacterAdded J2", workspace:GetServerTimeNow()) end)`. J1 met J2 KO. Attendu : **une seule** ligne `CharacterAdded J2`, environ 2 s (`RoundEndAnnounce`) après la ligne `RoundEnd`. Aucune autre dans les 10 s qui suivent. J2 apparaît figé sur son point d'équipe pendant la préparation (`Anchored = true`, puis `false` au `RoundStart`). Au hub, hors match : Échap > Reset ; réapparition sur la place après environ 3 s (`OutOfMatchDelay`).
- **Étape 4 b, AN-06 et S-08** : sur un disque, tenir la garde pendant 0,5 s. Attendu : pas d'inscription, message `queue.not_ready`. Lâcher la garde : inscrit. Inscrit puis Reset : désinscrit après plus de 0,5 s (message `queue.not_ready`).
- **Étape 9 (forfait), S-04** : J1 lance le Grappin, puis on ferme le client de J2. Pendant la cérémonie, dans la console serveur : `HumanoidRootPart.Anchored` de J1 vaut `true` sans interruption, et le Grappin est arrêté. Au retour : `Anchored = false`, et `GetNetworkOwner()` renvoie J1.
- **Étape 9 b, S-05** : fermer J2 en plein round, puis le reconnecter avant le retour au hub de J1. Attendu : J2 apparaît sur la place du hub, pas dans l'arène, et peut rejoindre un disque.

### 7.7 Risques et points ouverts (lots 1 et 2)

1. **Signal de suspicion** : `MatchService` émet `CombatApi.Suspicion` (catégorie `Teleport`, 40 points selon `Config.Security`, motif `arena_bounds`), comme le proposait la revue. Jusqu'ici, seul CombatService émettait ce signal. Cette extension d'usage du contrat de T-009 est à confirmer par AG-03. La fiche ADM n'existe pas encore : aujourd'hui, seule la ligne de journal est visible.
2. **Fin forcée = nul** : le chien de garde termine un match en cours par un nul (`Draw`). Les gains de nul sont alors calculés et journalisés avec `forced = true`, et ne sont pas attribués (P-04). L'autre choix possible (aucun gain) revient à AG-00 avant la vague B.
3. **Pas d'un match en erreur** : `Registry.stepAll` isole l'erreur, mais les commandes produites pendant ce pas par ce match sont perdues. Un match laissé dans un état incohérent est borné par le chien de garde, au plus 540 s après sa création. Aucune source d'erreur n'est connue dans la logique pure : les sondes, qui appellent l'API Roblox, sont protégées.
4. **Changement de combattant** : `FighterService.onSelect` ne recharge pas le personnage (attribut seulement, conforme au CdCF : « à la même position »). Il n'y a donc aucune réapparition à gérer aujourd'hui. Si T-010 ou T-014 en ajoute une, elle devra passer par `MatchService`, qui reste seul à appeler `LoadCharacter` (API à définir avec AG-03).
5. **Texte `queue.not_ready`** (« Impossible de rejoindre pendant l'apparition ») : il est aussi utilisé pour un joueur vivant mais pas Neutre (garde, étourdi), et pour l'exclusion au lancement. Le texte est imprécis dans ces deux cas ; une clé dédiée relève d'AG-08 et de T-012, hors de cette fiche.
6. **Mannequins et `Pin`** (observation, hors T-011) : au désancrage final, `Pin.apply(false)` désancre la `HumanoidRootPart` d'un mannequin que `GreyMap` construit ancrée (par exemple après un Grappin sur un mannequin). À examiner sous T-019 ou T-010 ; rien n'a été modifié ici.
7. **NON TESTÉ en jeu** : tout ce qui touche l'API Roblox dans l'adaptateur (`CharacterAutoLoads`, rendement de `LoadCharacter`, `Pin.refresh`, `GetNetworkOwner`, signal de suspicion, `Humanoid.Died`). Les gardes sous Lune sont des contrôles statiques du source ; la preuve en jeu revient au propriétaire (§7.6).
8. **S-13** : la liste des arènes est désormais en cache dans `MatchService`, ce qui était nécessaire au contrôle des limites. Le reste de S-13 (fermetures de `probeFor`, copie de `_order`) et tout le lot 3 (AN-02, AN-03, AN-05, AN-07, S-06, S-09 à S-13) restent à faire.
