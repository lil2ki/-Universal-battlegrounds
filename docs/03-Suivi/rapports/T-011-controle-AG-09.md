# T-011 — Contrôle indépendant (AG-09)

| Champ | Valeur |
|---|---|
| Tâche | T-011 (FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002) |
| Contrôleur | AG-09 (n'a écrit aucun code de T-011) |
| Date | 20/12/2026 |
| Dépôt | branche `dev`, commit `beb1994` |
| Documents lus | fiche T-011, `T-011-preuves.md`, CdCF `04-fonctionnalites-hub-combat-dash.md` (FON-HUB-001/002/004) et `06-fonctionnalites-pvp-mvp.md` (10.9, 10.10), `docs/05-Design/alpha-config.md` §5 et §6, `Config/Pvp.luau`, `Config/Mvp.luau`, `Shared/Match/**` (10 modules), `MatchService`, `GreyMap`, `MatchController`, remotes `MatchClientReady` et `MvpSkip`, `Session.canTarget`, tests `Match*.spec`, `MvpScore.spec` |
| Modifications de livrables | Aucune (`git status` : aucun changement sous `src/`, `tests/`, `tools/`). Toutes les mutations ont été faites dans une **copie** du dépôt placée dans le dossier temporaire. |
| Limite | Aucune exécution Roblox Studio. `run.sh` complet non relancé (la consigne l'avait écarté ; ses étapes ont été rejouées une à une). |

## 1. Preuves rejouées (dépôt, 20/12/2026)

| Commande | Résultat |
|---|---|
| `tools/bin/lune.exe run tests/run.luau` | **375 réussis, 0 échec** |
| `tools/bin/stylua.exe --check src tests` | code 0 |
| `tools/bin/selene.exe src tests` | 0 erreur, 0 avertissement, 0 erreur d'analyse |
| `python tools/check/check_source.py` | 102 fichiers conformes (aucun nombre en dur hors Config, aucun `rbxassetid`) |
| `tools/bin/rojo.exe build default.project.json` (sortie hors dépôt) | build OK, code 0 |

Le contrôle de la copie de travail donne 374/375 : le seul échec (`Effects`, fichier d'ajouts absent) vient de la copie partielle et n'appartient pas à T-011 (même constat que pour T-010). Il est exclu de la lecture des mutations.

## 2. Confrontation configuration / CdCF

Aucun écart de valeur entre `Pvp.luau`, `Mvp.luau` et le CdCF (ni avec `alpha-config.md` §5 et §6, dont les écarts de nom sont documentés dans le tableau de correspondance d'`alpha-config.md`). Valeurs vérifiées : rayons de disque 6, 8, 10 ; relevé 0,25 s ; entrée et sortie 0,5 s ; hauteur 8 ; décompte 5 s ; indication d'attente à 120 s ; préparation 3 s ; chargement 5 s puis retrait à 15 s ; BO3, round de 90 s, 5 rounds maximum, annonce de 2 s ; PV les plus hauts au temps ; gains 100/20 et 40/8, +10 XP par KO, MVP +30/+5 ; forfait ×0,5 et résolution en 2 s ; anti-farm 30 s, 10 dégâts, 5 matchs, 1 h, ×0,5 ; 4 arènes (A1, A2 de 120 ; A3, A4 de 160), distances au hub et entre elles ≥ 1 000, plafond à 80, 2 × 4 apparitions, arènes compatibles du 1v1 A1, A2, A4 ; hub 400, 8 apparitions, 6 disques (3 × 1v1, 1 × 2v2, 1 × FFA, 1 × Ranked), 6 mannequins (2 Statiques, Bloqueur, Contre-attaquant, Mobile, Esquiveur), remise à zéro des dégâts après 5 s ; score MVP (100, 40, 1, 0,3, 50, 20) ; départage ; cérémonie 1,0 + 5,0 + 0,5 = 6,5 s ≤ 8 s ; « Passer » à 2 s.

Logique relue : présence par positions (RG-PVP-04), file, décompte, allocation atomique dans l'ordre de `CompatibleArenas`, rounds (double KO = égalité, KO prioritaire sur le chrono, égalité PV sous `HpTieEpsilon`), fin de match (`ended` posé avant le calcul des gains), forfait (annonce `Forfeit` puis fin), retrait à 15 s, MVP 1v1 = vainqueur, nul = pas de MVP (P-03), gains calculés et journalisés seulement (P-04), `matchId` revérifié côté serveur pour `MatchClientReady` et `MvpSkip`, routage KO et dégâts limité au match commun, `UB_Context` Match > Queue > Training > Hub. Rien de contraire au CdCF en dehors des anomalies du §6.

## 3. Critères de la fiche

| # | Critère | Résultat AG-09 |
|---|---|---|
| 1 | `run.sh` code 0 | Étapes rejouées une à une : OK (§1). `run.sh` complet non relancé par AG-09 ; le commit `beb1994` l'annonce à 0 (Lune 375/375), à confirmer par AG-15. |
| 2 | Tests Lune : file et décompte, allocation, rounds et fin, abandon et déconnexion, MVP et égalité | **Satisfait**. 375/375 ; mutations du §4 : les règles clés sont bien gardées. |
| 3 | Plusieurs matchs simultanés | **Satisfait** (MatchConcurrent, 3 tests ; M05, M06, M11, M28 tuées). |
| 4 | Scénario Studio écrit | **Écrit** (`T-011-preuves.md` §5), non joué. Version précisée au §7 ci-dessous. |

## 4. Mutations (copie dans le dossier temporaire, suite complète Lune relancée à chaque fois)

| ID | Mutation (règle visée) | Détectée par | Résultat |
|---|---|---|---|
| M01 | Délai d'entrée de disque supprimé (RG-PVP-05) | CA-PVP-001-1 + 4 autres | Tuée |
| M02 | Délai de sortie supprimé | MatchQueue (sortie, bref passage, second disque) | Tuée |
| M03 | `CountdownCancelled` non émis (CA-PVP-002-1) | MatchQueue (3 tests) | Tuée |
| M04 | Décompte immédiat | MatchQueue (second inscrit) | Tuée |
| M05 | Arène déjà occupée réattribuée (CA-PVP-003-1) | MatchArena (3 tests) | Tuée |
| M06 | Libération d'arène sans effet | MatchArena (3 tests) | Tuée |
| M07 | Garde d'idempotence de `_finish` retirée (RG-PVP-10) | aucune suite existante ; un test direct ajouté sur la copie (double `_finish`) la tue | **Survivante, équivalente** par l'API publique : `step` n'appelle `_finish` qu'une fois grâce à `ended` testé en amont. Voir AN-03 |
| M08 | BO3 : `>` au lieu de `>=` sur `RoundsToWin` | MatchFlow, MatchConcurrent (7 échecs) | Tuée |
| M09 | Égalité de PV sans `HpTieEpsilon` | MatchRound | Tuée |
| M10 | Double KO ignoré | MatchRound, MatchFlow (TA-PVP-006-1/2) | Tuée |
| M11 | Forfait désactivé (CA-PVP-005-1) | MatchFlow (CA-PVP-005-1, RG-PVP-08), MatchConcurrent | Tuée |
| M12 | Forfait sans ×0,5 (RG-PVP-11) | MatchRewards | Tuée |
| M13 | Anti-farm : durée inversée (RG-PVP-02) | MatchRewards | Tuée |
| M14 | Même adversaire jamais divisé par 2 | MatchRewards | Tuée |
| M15 | Égalité parfaite : un MVP est désigné (P-03) | MvpScore (RG-MVP-03) | Tuée |
| M16 | Forfait sans MVP (RG-PVP-11) | MatchFlow, MvpScore | Tuée |
| M17 | Dégâts bloqués ignorés dans le score (RG-MVP-02) | MvpScore (TA-MVP-001-2) | Tuée |
| M18 | Cérémonie non bornée par `MaxDuration` (RG-MVP-06) | MvpScore (chronologie) | Tuée |
| M19 | Routage des dégâts sans contrôle de match commun | aucune | **Survivante, équivalente** : `MatchFlow.onDamage` refuse déjà un joueur inconnu (défense en profondeur) |
| M20 | Tueur d'un autre match crédité | aucune | **Survivante, équivalente** : `MatchFlow.onKO` ne retrouve pas le tueur dans son match |
| M21 | Retrait à 15 s supprimé (RG-PVP-08) | MatchFlow | Tuée |
| M22 | Combat actif pendant la préparation (CA-PVP-003-2) | MatchFlow | Tuée |
| M23 | « Passer » accepté avant `SkipAfter` (CA-MVP-002-2) | MatchFlow | Tuée |
| M24 | `MatchClientReady` : `matchId` non vérifié (`MatchService`) | aucune (adaptateur Roblox, pas de test Lune) | **Survivante, attendue** (voir AN-02) |
| M25 | `MvpSkip` : `matchId` non vérifié (`MatchService`) | aucune | **Survivante, attendue** (voir AN-02) |
| M26 | `MaxRounds` ignoré (pas de match nul) | MatchFlow, MatchRound | Tuée |
| M27 | Déconnexion sans désinscription du disque | MatchQueue, MatchArena | Tuée |
| M28 | File d'attente d'arène en ordre inversé | MatchArena | Tuée |
| M29 | Forfait : le partant est récompensé (RG-PVP-14) | MatchRewards | Tuée |
| M30 | Match nul sans gains de nul | MatchRewards | Tuée |
| M31 | Préparation de durée 0 | MatchFlow (4 tests) | Tuée |
| M32 | Arène non libérée en fin de match | MatchFlow, MatchConcurrent | Tuée |
| M33 | KO compté plusieurs fois par round | MatchFlow (CA-PVP-004-2) | Tuée |
| M34 | KO compté hors phase de combat | MatchFlow (CA-PVP-003-2) | Tuée |
| M35 | Disque plein accepte un 3e joueur | aucune | **Survivante, équivalente** en 1v1 : l'état `Countdown` interdit déjà l'inscription (`accepting` teste d'abord l'état) |
| M36 | Inscription d'un joueur non éligible (E1) | MatchQueue | Tuée |
| M37 | Cylindre de disque sans hauteur | MatchLayout | Tuée |

Bilan : **37 mutations ; 31 tuées ; 6 survivantes**, dont 4 équivalentes (M07, M19, M20, M35), et 2 inévitables sous Lune car elles visent l'adaptateur Roblox (M24, M25). Aucune survivante ne révèle un défaut de logique pure.

## 5. Plan de test et résultats

Légende : P = passé ; NT = non testé (rien n'est déclaré passé).

| Cas | Exigence | Méthode | Résultat |
|---|---|---|---|
| T11-01 | FON-PVP-001, CA-PVP-001-1/2, RG-PVP-04/05 | Lune + M01, M02, M36, M37 | P (logique). Voir AN-01 pour le passage à la marche |
| T11-02 | FON-PVP-002, CA-PVP-002-1 (7 transitions) | Lune + M03, M04, M27, M28 | P pour la logique ; le « 2 PC et 1 mobile » est NT |
| T11-03 | CA-PVP-002-2 (décompte identique ±0,3 s) | `endsAt` en horloge serveur lu dans le code | NT en jeu |
| T11-04 | FON-PVP-003, CA-PVP-003-1/2, RG-PVP-08 | Lune + M05, M06, M21, M22, M31 | P (logique) |
| T11-05 | FON-PVP-004, CA-PVP-004-2, RG-PVP-09/10 | Lune + M07, M33, M34 | P (M07 équivalente) |
| T11-06 | CA-PVP-004-1 (50 matchs, dont 10 mobile) | MatchConcurrent (3 matchs) seulement | **NT** : le test de 50 matchs n'existe pas |
| T11-07 | FON-PVP-005, CA-PVP-005-1, RG-PVP-11/14 | Lune + M11, M12, M29 | P (logique) ; la fermeture réelle du client est NT |
| T11-08 | RG-PVP-15 (Reset désactivé), TA-PVP-005-1 | Lecture de `MatchController` | NT en jeu (voir AN-04) |
| T11-09 | FON-PVP-006, CA-PVP-006-1 | Lune + M08, M09, M10, M26 | P |
| T11-10 | RG-PVP-02 | Lune + M13, M14 | P |
| T11-11 | FON-MVP-001, CA-MVP-001-1 (partie 1v1) | Lune + M15, M16, M17 | P. La partie FFA (5 matchs) est hors Alpha |
| T11-12 | FON-MVP-002, RG-MVP-06/07, CA-MVP-002-2 | Lune + M18, M23 | P (logique) ; CA-MVP-002-1 (synchronisation sur 3 clients) NT |
| T11-13 | Critère 3 : matchs simultanés | MatchConcurrent + M05, M11, M32 | P |
| T11-14 | FON-HUB-001, CA-HUB-001-1 (disque atteignable en ≤ 10 s) | Lune (MatchTraining) | P pour le calcul ; la mesure en jeu est NT |
| T11-15 | CA-HUB-001-2 / RG-HUB-01 (aucune attaque entre joueurs au hub) | Lecture de `Session.canTarget` : `HubPvpEnabled = false` donne un refus hors match | P (lecture) ; NT en jeu |
| T11-16 | CA-HUB-001-3 (≤ 8 000 parts, ≤ 150 Mo) | GreyMap compte environ 100 parts (lecture) ; mémoire non mesurable hors Studio | NT |
| T11-17 | RG-HUB-03 / RG-HUB-09 (rattrapage) | Lecture de `poll` | NT en jeu |
| T11-18 | CA-HUB-004-1 / -2 (arène invisible du hub, murs) | Distances ≥ 1 000 testées (MatchLayout) ; visibilité et murs NT | NT en jeu |
| T11-19 | FON-HUB-002 : mannequins Statiques et Mobile, compteur de dégâts | Lune (MatchTraining) | P (logique) |
| T11-20 | FON-HUB-002 : Bloqueur, Contre-attaquant, Esquiveur, panneau, CA-HUB-002-1 à 3, RG-HUB-05 | — | **Non livré** (Training partiel P-2, §8) |
| T11-21 | `MatchService`, `GreyMap`, `MatchController` | Rojo, Selene, StyLua seulement | NT (scénario §7) |

Bilan : 12 cas passés (logique pure), 8 non testés (Studio ou test inexistant), 1 non livré (T11-20), 0 échec.

## 6. Anomalies

| ID | Gravité | Description | Étapes / preuve | Attendu | Obtenu | Renvoi |
|---|---|---|---|---|---|---|
| AN-01 | Majeur (paramétrage du CdCF, code conforme à la lettre) | CA-PVP-001-1 « traverser un disque en courant ne déclenche pas d'inscription » : à la **marche** (16 studs/s), une traversée par le centre d'un disque 1v1 (diamètre 12) dure 0,75 s, soit plus que `EnterDelay` (0,5 s). | Simulation sur copie (script Lune sur `Matchmaker.observe`, relevé à 0,25 s, 100 phases) : traversée par le centre à 16 studs/s : **79 inscriptions sur 100** ; à 24 studs/s (course) : 0 sur 100. Le test CA-PVP-001-1 n'exerce que le séjour de moins de 0,5 s. | Aucune inscription pour un joueur qui traverse | Inscription fréquente à la marche, et à la course si un combattant ralentit (RG-CHR-05, −15 %) | AG-00 / AG-02 : trancher (allonger `EnterDelay`, ou exiger la présence au centre, ou limiter le critère à la course). Pas de blocage de l'Alpha |
| AN-02 | Mineur | Les deux handlers `MatchClientReady` et `MvpSkip` (contrôle serveur du `matchId`) n'ont aucun test : mutations M24 et M25 survivantes. Le code est correct à la lecture (`registry:matchOf(userId)` puis égalité du `matchId`, schéma strict ≤ 64 caractères, débit limité). | M24, M25 | Test de non-régression (ex. extraire la vérification dans un module pur) | Non couvert | AG-04 ; revue AG-10 |
| AN-03 | Mineur | Aucun test n'appelle `_finish` deux fois directement ; l'idempotence (RG-PVP-10) ne repose que sur la structure de `step`. Un test direct passe sur la copie avec la garde, échoue sans elle. | M07 | Test direct de double fin | Non couvert | AG-04 |
| AN-04 | Mineur | RG-PVP-15 n'est appliqué que par l'interface (`SetCore ResetButtonCallback`). Aucune règle serveur. Un client qui se tue lui-même ne perd que son propre round, donc pas d'avantage, mais la règle n'est pas garantie par le serveur. | Lecture de `MatchController` et de `MatchService` | Confirmation en Studio | NT | AG-00 (accepter ou exiger un garde-fou) |
| AN-05 | Mineur | Cérémonie : `Layout.ceremonySpots` place les « autres » joueurs à la hauteur du podium (podium + `SpawnHeight` = 6), alors que le sol est à 0. Ils sont ancrés (gel) : ils flotteraient d'environ 3 studs au-dessus du sol pendant la cérémonie. | Lecture de `Layout.lua` (calcul de `y`) et de `MatchService` (`Ceremony`, gel). Le test MatchLayout ne vérifie pas la hauteur | À contrôler en Studio ; hauteur du sol pour les autres joueurs | NT | AG-04 |
| AN-06 | Mineur | E1 (« non inscrit jusqu'à ce qu'il soit en état Neutre ») : l'éligibilité n'exclut que `Spawning`, `Dead` et la mort. Un joueur en `Stunned`, `Blocking` ou en action sur le disque est inscrit. Sans conséquence au hub (le combat y est neutralisé), mais plus souple que le CdCF. | Lecture de `MatchService.poll` | Éligibilité = Neutre | Éligibilité plus large | AG-04 ou AG-00 (assouplissement à acter) |
| AN-07 | Mineur | `launch` : si un joueur de l'évènement `Launch` n'est plus présent, le match est créé avec un seul joueur (`infos` ne contient que les présents), et `flow:onLeave` sur un identifiant absent ne fait rien. Pas de forfait au premier pas, contrairement au commentaire. Cas très improbable (le relevé et `PlayerRemoving` sont synchrones, le joueur est d'abord désinscrit). | Lecture de `MatchService.launch` | Forfait ou annulation | Match à un joueur (terminé au chrono) | AG-04 |
| AN-08 | Mineur (information) | Aucun consommateur de `UB_DummyDamage` (barre de dégâts cumulés) n'existe dans `src/` : le mannequin n'affiche pas son compteur tant que T-012 ne l'a pas lu. Hors périmètre de T-011. | Recherche dans `src/` | Barre visible (FON-HUB-002) | Attribut seul | AG-00 (fiche Training) |
| AN-09 | Majeur (périmètre incomplet, déjà annoncé) | **Training partiel (P-2)**, voir §8. | — | — | — | AG-00 : fiche Training |

Aucun bloquant, aucun critique.

Bilan par gravité : **bloquant 0 ; critique 0 ; majeur 2 (AN-01, AN-09) ; mineur 7 (AN-02 à AN-08)**.

## 7. Scénario Studio (à jouer par le propriétaire)

Reprendre le scénario de `T-011-preuves.md` §5, avec ces points de contrôle supplémentaires. Préparation : `rojo serve`, Test > Serveur local, **2 joueurs** (puis 6 pour l'étape 10), `Config.Combat.Tech.HubPvpEnabled = false`. Noter les valeurs observées pour chaque ligne.

1. **Hub (CA-HUB-001-1/2, RG-HUB-03)** : les deux joueurs apparaissent sur la place. J1 lance un M1 sur J2 : ni dégâts, ni stun, ni recul. Chronométrer la marche jusqu'au disque le plus proche depuis chaque point d'apparition : ≤ 10 s. Sauter dans le vide si possible : retour sur la place.
2. **Visibilité (CA-HUB-004-1)** : depuis la place, le bord des murs et la plus haute position atteignable, aucune arène ni aucune arène en lointain visible.
3. **Passage sur un disque (AN-01)** : traverser le disque `Duel1` par le centre **en marchant**, puis **en courant**. Noter si `UB_DiscId` apparaît. Attendu par le CdCF : jamais d'inscription ; prévision AG-09 : inscription fréquente à la marche.
4. **Inscription et décompte (CA-PVP-001-2, CA-PVP-002-1/2)** : rester 0,5 s : `UB_DiscId = "Duel1"`, `UB_State = "Waiting"`, `UB_Count = 1`, anneau jaune. J2 rejoint : décompte de 5 s, anneau vert ; comparer l'affichage sur les deux fenêtres (écart ≤ 0,3 s). J2 sort : `CountdownCancelled`, anneau jaune. Un 3e joueur sur le même disque : message « Disque complet » et poussée douce.
5. **Lancement (CA-PVP-003-1/2, RG-PVP-08)** : téléportation en A1 (x = 1 500), joueurs face à face, figés 3 s. Un M1 pendant la préparation reste sans effet. Le menu Échap > Reset est désactivé (RG-PVP-15, AN-04). Essayer de fermer la fenêtre du joueur qui n'a pas chargé : au bout de 15 s, retour au hub et victoire par forfait.
6. **Rounds** : KO de J2, `RoundEnd`, `Score` ; J2 remis à neuf après 2 s ; round 2 avec PV pleins et jauge d'Éveil conservée. Tenter de sauter hors de l'arène (murs invisibles, CA-HUB-004-2) : contre chaque mur, dash et capacités de déplacement ; tomber sous le sol : replacé sur le point d'équipe.
7. **Fin et MVP (CA-MVP-002-1/2, AN-05)** : MVP sur le podium ; observer la **hauteur de l'autre joueur** (flottement ?), le travelling de 1 s, le bandeau, la durée ≤ 8 s. « Passer » après 2 s chez J2 sans perturber J1.
8. **Retour** : 10 s après l'écran de fin, les deux sur la place, `UB_Context = "Hub"`, une ligne `[Match] {…}` dans la sortie serveur.
9. **Forfait** : fermer la fenêtre de J2 en plein round : J1 gagne en ≤ 2 s ; gains × 0,5 dans la ligne de journal.
10. **Arène occupée (6 joueurs)** : 3 disques 1v1 lancés ensemble avec une arène déjà prise : `ArenaWait`, anneau orange.
11. **Budget (CA-HUB-001-3)** : console développeur, nombre de parts et mémoire de rendu de `UB_World`.
12. **Cas non couverts par les tests** : 50 matchs enchaînés (CA-PVP-004-1, dont 10 sur mobile).

## 8. Training partiel (P-2) : ce qui manque

Confirmé par la lecture du code et du CdCF (FON-HUB-002).

| Livré | Manque |
|---|---|
| Zone grise, 6 mannequins tagués `UB_Dummy` (Humanoids ciblables par T-009), attribut `UB_DummyKind` | Comportement **Bloqueur** (garde permanente), **Contre-attaquant** (M1 toutes les 3 s à ≤ 6 studs), **Esquiveur** (dash latéral 50 % du temps) : ils se comportent comme des Statiques ; nécessite que `CombatApi` expose garde, M1 et dash pour un mannequin |
| Compteur de dégâts cumulés (`UB_DummyDamage`), remise à 0 après 5 s | **Aucun affichage** (aucun consommateur dans `src/`), et les mannequins ont des PV standard (KO puis remise à neuf après 3 s) au lieu de « PV infinis » |
| Mannequin **Mobile** (pas de ±6 studs toutes les 1,5 s) | Panneau Training : cooldowns instantanés, jauge d'Éveil pleine, affichage des hitboxes, compteur de combo (CA-HUB-002-1 à 3), Remote `SetTrainingOption`, remise à zéro des cooldowns et diffusion des volumes de hitbox dans `CombatApi` |
| Contexte `Training` | RG-HUB-05 (options limitées au joueur et à la zone, désactivées à la sortie) |
| Aucune récompense en Training (RG-HUB-04) : satisfait | CA-CBT-006-1 (réserve R4 de T-009) non levée |

Il faut une fiche Training (AG-00) qui autorise `src/server/Services/Combat/**` (ou une extension de contrat par T-009) et `src/client/Controllers/UI/**`. FON-HUB-002 est donc **non satisfait** ; les autres exigences de T-011 sont satisfaites côté logique.

## 9. Verdict

- Les 375 tests Lune, StyLua, Selene, `check_source` et le build Rojo sont reproduits.
- Toutes les valeurs de configuration relues sont conformes au CdCF.
- Les règles clés (file, décompte, allocation d'arène, rounds, fin idempotente, forfait, MVP et égalité) sont gardées : 31 mutations sur 37 sont tuées, les 4 survivantes de la logique sont équivalentes.
- Reste à faire hors de ce périmètre : le scénario Studio (aucune ligne n'est jouée), la décision sur AN-01 et la fiche Training.

Agent : AG-09
Tâche : T-011 (exigences : FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002)
Fichiers modifiés : `docs/03-Suivi/rapports/T-011-controle-AG-09.md` (créé) ; `docs/03-Suivi/taches/T-011.md` (une ligne d'historique du 20/12/2026, champ Statut inchangé). Aucun livrable touché.
Tests exécutés et résultat : Lune 375/375 ; StyLua code 0 ; Selene 0 erreur ; check_source 102 fichiers conformes ; build Rojo OK ; 37 mutations sur copie (31 tuées, 6 survivantes dont 4 équivalentes et 2 sur l'adaptateur Roblox) ; simulation de traversée du disque sur copie
Preuves : ce rapport ; copie de travail dans le dossier temporaire (hors dépôt)
Statut proposé : prêt pour validation par AG-00 pour la logique pure (critères 2, 3 et 4 écrit) ; **FON-HUB-002 non satisfait** (Training partiel) et tout ce qui dépend de Studio reste NON TESTÉ
Risques / points ouverts : AN-01 (traversée à la marche), AN-02 à AN-08, P-2 (fiche Training), scénario Studio non joué, `run.sh` complet à confirmer par AG-15, revue AG-10 des handlers `MatchClientReady` et `MvpSkip`
Prochaine action : AG-00 tranche AN-01 et ouvre la fiche Training ; AG-04 ajoute les tests d'AN-02 et AN-03, corrige AN-05 et AN-07 ; le propriétaire joue le scénario du §7 ; AG-15 relance `run.sh`
