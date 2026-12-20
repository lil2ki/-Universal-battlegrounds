# T-011 — Preuves de livraison (hub gris, Training, disques 1v1, arènes, match, MVP simple)

| Champ | Valeur |
|---|---|
| Tâche | T-011 (FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002) |
| Agent | AG-04 |
| Date | 18/12/2026 |
| Statut proposé | LIVRÉ (à contrôler) : contrôle AG-09, revue AG-10, puis validation AG-00 |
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
