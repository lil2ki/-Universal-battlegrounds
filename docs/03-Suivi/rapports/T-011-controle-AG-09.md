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

---

## Recontrôle du 22/12/2026 (lots 1 et 2)

Contrôle indépendant des points 1 à 7 de la consigne AG-00 du 20/12/2026, sur le commit `d97cf4b` (branche `dev`, arbre propre pour les fichiers de T-011). Le lot 3 (points 8 à 12 : AN-02, AN-03, AN-05, AN-07, S-06, S-09 à S-13) n'est pas contrôlé : il n'est pas commencé. Aucun fichier de `src/` ni de `tests/` n'a été modifié ; les mutations ont été jouées sur des copies dans le dossier temporaire de session, hors du dépôt.

### R.1 Chiffres rejoués

| Élément annoncé par AG-04 | Rejeu AG-09 | Résultat |
|---|---|---|
| `bash tools/check/run.sh` code 0 | Rejoué deux fois : « toutes les vérifications passent » (stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9) | Conforme |
| Lune 508/508 (461 + 47) | 508 réussis, 0 échec | Conforme |
| `check_source` 110 fichiers | 110 fichiers conformes | Conforme |
| StyLua, Selene, manifeste, build Rojo | Tous OK | Conforme |
| Nouveaux tests : 9 + 10 + 7 + 6 + 8 + 7 = 47 | 6 fichiers `Match*.spec.luau` créés, `git diff HEAD~1` : uniquement des ajouts dans `tests/Match*` ; les tests existants ne sont pas modifiés | Conforme |
| `Pvp.luau` : 4 clés `[EQ-proposé]` + 1 clé technique, aucune valeur du CdCF changée | `git diff HEAD~1 -- src/shared/Config/Pvp.luau` : 20 lignes ajoutées, aucune supprimée ni modifiée ; clés : `Arenas.BoundsMargin` 6, `Flow.CinematicHoldMax` 4,5, `Flow.MatchMaxDuration` 540, `Respawn.OutOfMatchDelay` 3, `Tech.BoundsSuspicion` | Conforme |
| Justifications des clés | `CinematicDuration` = 2,5 s dans `Config/Fighters.luau` (deux ultimes) : 2,5 + 2 = 4,5. Pire cas : 5 + 5 × (3 + 90 + 4,5 + 2) + 8 + 10 = 520,5 s < 540 (`Mvp.Ceremony.MaxDuration` = 8, `EndScreenDuration` = 10). 3 s ≤ 2 + 3 | Conformes |

### R.2 Cas contrôlés, point par point

Statut : P = passé (lecture du code, test Lune et mutations) ; NT = non testé (adaptateur Roblox, hors de portée de Lune).

| # | Point de la consigne | Lecture du code | Tests et mutations | Résultat |
|---|---|---|---|---|
| R-01 | 1. S-01 : un `pcall` par match, par joueur et par commande ; `Release` et détachement toujours exécutés ; `clearFor` protégé ; un `pcall` par joueur dans `poll` ; exécution dans un module pur | `Match/Executor.luau` : `call` met chaque primitive sous `pcall` ; `Executor.run` isole chaque commande ; `Release` est mis de côté (`releases`) et exécuté après la boucle ; `ReturnToHub` détache tous les joueurs avant de les renvoyer ; `Registry.stepAll` isole chaque pas ; `Executor.stepAll` isole chaque exécution. `MatchService` : `fighterCall` (pcall), `poll` (pcall par joueur et pour `matchmaker.step`), `handleQueueEvents` (pcall par évènement), `launch` rend l'arène si le match n'est pas créé | `MatchExecutor` (9 tests). Mutations rejouées et détectées : Y01 (ReturnToHub sans détachement), Y03 (Remove sans détachement), Y15 (Release dans la boucle), Y16 (Release oublié), X22 (erreur de pas non renvoyée). Survivantes : voir R.4 | **P** (la garde « arène rendue si le match n'est pas créé » n'est couverte par aucun test : RC-06) |
| R-02 | 2. S-02 : `CinematicHoldMax`, `MatchMaxDuration`, fin forcée, `Release` et retour au hub ; sonde toujours vraie ; dépassement | `MatchFlow._cinematicHold` (compté depuis la résolution requise, sonde protégée, `Warn`), chien de garde en tête de `step` (avant toute autre logique), `_forceEnd` : nul forcé, résultats, `ReturnToHub`, `Release`, `Done` | `MatchSafety` (10 tests). Détectées : X10 (chien de garde doublé), X11 (résultats non envoyés), X12 (retour au hub supprimé), Y13 (drapeau `forced`), Y21 (`Release` supprimé), X15 (borne `<=`), X16 et X48 (borne ×10 et 100 000), Y22 (début d'attente recalculé), Y23 (PV illisibles résolus), X20 (sonde en erreur = attente), X44 et X45 (valeurs de configuration) | **P** |
| R-03 | 3. S-03 : `Layout.inArena`, `BoundsMargin`, membre replacé et signalé, intrus renvoyé au hub, test Lune | `Layout.inArena` (carré + marge, plafond + marge, seuil sous le sol), `Survey.bounds` (membre vivant seulement ; `CatchArena` sans signal ; `Evict` ; `CatchHub`), `MatchService.pollPlayer` + `suspect` (signature `Fire(player, category, points, reason)` identique à celle de `CombatService` ; catégorie `Teleport` = 40 points dans `Config.Security`) | `MatchBounds` (7 tests). Détectées : X23 (mort non ignoré), X24, X25, X31, X32, X33 | **P** pour la logique ; émission du signal, `PivotTo` et `Evict` côté adaptateur : **NT** (A03, A04, A09 survivantes, RC-06) |
| R-04 | 4. S-04 : gel par `Pin` (motif `MatchFreeze`), aucune écriture d'`Anchored`, `ClearAbilities` avant `Freeze`, contrôle `GetNetworkOwner` au scénario | `grep` sur `src/` : seul `Fighters/Pin.luau` écrit `Anchored` (en dehors de `GreyMap` : sol, mannequins, apparitions, et des effets client) ; `MatchService` : `Pin.acquire` et `Pin.release` appariés dans `setFrozen`, une demande par gel ; `_finish` : `Combat false`, `ClearAbilities`, `Freeze true` | Détectées : X09 (ClearAbilities vide), Y20 (après le gel), A02 (libération supprimée). Contrôle statique « S-04 » | **P** pour la logique ; réseau et ancrage en jeu : **NT** (scénario §R.6) |
| R-05 | 5. S-05 : `detach` au départ, `isMember` exigé à l'apparition et au relevé | `onPlayerRemoving` : `routeLeave` puis `detach` ; `Survey.memberFlow` utilisé dans `pollPlayer`, `placeCharacter`, `onDied` | `MatchBounds`. Détectées : Y19 (sans `isMember`), A01 (`matchOf` à la place). Contrôle statique « S-05 » | **P** |
| R-06 | 6. S-07 : `CharacterAutoLoads = false`, un seul décideur, délai en configuration, mort lue avant `resetCombatant`, `LoadCharacter` unique dans un `task.spawn` | `Init` : `Players.CharacterAutoLoads = false` ; `spawnCharacter` est le seul `LoadCharacter` de `src/` (vérifié par `grep` sur tout `src/`, aucun autre appel) ; `Executor.sendToHub` et `resetForRound` lisent `isDead` avant `resetCombatant` ; `Respawn` : une demande à la fois, mort en match = rien | `MatchRespawn` (6), `MatchExecutor`. Détectées : X05, X06, Y04, Y08, X38, X40, X41, X42, X46, A01. Contrôle statique « S-07 ». Survivantes : Y09, Y14, X39 (voir R.4) | **P** pour la logique ; réapparition réelle : **NT** (scénario §R.6) |
| R-07 | 7. AN-06 et S-08 : éligible = vivant, hors match, Neutre ; désinscription après `ExitDelay` ; exclusion au lancement ; message `queue.not_ready` | `Survey.status`, `Matchmaker.observe` (désinscription `not_ready` strictement après `ExitDelay`), `Matchmaker._launch` (exclusion, retour à `cancelled`, rien n'est réservé), `handleQueueEvent` (`Unregistered` avec motif `not_ready` : `Notify`) | `MatchEligibility` (8 tests). Détectées : X26 à X30, X34, X35, X37 | **P** (un détail de signalisation à l'écran : RC-07) |
| R-08 | Contrat 1 de `Pin` : `Pin.refresh` après chaque placement d'un personnage figé | `pivot` : `PivotTo` puis `if frozen[player] then Pin.refresh(player)` ; les 4 `PivotTo` de `MatchService` sont : 2 dans `pivot`, 1 dans `pushOut` (joueurs hors match, jamais figés), 1 mannequin Mobile | Contrôle statique « contrat 1 ». Le second `Pin.refresh` de `placeCharacter` est redondant (A08 survit) : sans gravité | **P** (statique) |
| R-09 | Contrat 2 : jamais de `clearFor` depuis un abonné d'un signal de `CombatApi` | `CombatLink.connect` : abonnés `onKO` et `onDamage` ne font que `registry:routeKO` et `routeDamage` (purs) ; le seul `"clearFor"` est dans `newWorld` (primitive `clearAbilities`) ; abonné `DamageDealt` du Training : compteur seulement | Contrôle statique « contrat 2 » ; `MatchRespawn` : après `KO:Fire`, aucune primitive appelée avant le pas suivant | **P** |
| R-10 | Contrat 3 : une seule forme de clé (`Player`) | Tous les `Pin.acquire`, `release` et `refresh` de `MatchService` reçoivent `player` | Contrôle statique « contrat 3 » (expression régulière sur le premier argument) | **P** |
| R-11 | Clés `[EQ-proposé]` : aucune valeur du CdCF modifiée | Voir R.1 : ajouts seuls ; valeurs `[EQ]` voisines (Preparation 3, RoundDuration 90, MaxRounds 5, RoundEndAnnounce 2, ExitDelay 0,5) identiques | `git diff` | **P** |
| R-12 | Aucune régression de la boucle de match existante | 65 tests Match/Mvp initiaux inchangés et passés ; `MatchFlow`, `Registry`, `Matchmaker` modifiés par ajouts | Suite complète 508/508 | **P** |
| R-13 | Comportement en jeu de tout l'adaptateur (`MatchService`, `GreyMap`, `MatchController`, `Pin` en situation, `LoadCharacter`, `GetNetworkOwner`, signal de suspicion) | — | Aucun moyen sous Lune | **NT** (scénario Studio du propriétaire) |

Bilan des cas : **12 passés (R-01 à R-12), 1 non testé (R-13, Studio), 0 échoué.**

### R.3 Équivalence de S02-5 : contestation et verdict

AG-04 annonce que la mutation S02-5 (attente `holdSince` non remise à zéro au début du round, dans `_startFight`) survit parce qu'elle est équivalente. Contestation menée :

1. Cherché un chemin atteignable où `holdSince` survit d'un round à l'autre. `holdSince` n'est posé que dans `_cinematicHold`, appelé seulement quand `Round.resolve` renvoie un résultat. Or ce résultat est **monotone** à l'intérieur d'un round : `pendingKO` ne se vide qu'à la résolution, et `timeUp` (`now >= roundEndsAt`) ne redevient jamais faux. Une fois le maintien commencé, il se termine donc forcément par la résolution (`self.holdSince = nil`, ligne 284), ou par la fin du match (`Forfeit`, `Abandoned`, chien de garde), après quoi il n'y a plus de round suivant.
2. Rejoué : **X18** (suppression de la remise à zéro de `_startFight` seule) et **X17** (suppression de celle de la résolution seule) : les deux survivent, la suite passe 508/508. Chacune est donc équivalente **prise seule**, parce que l'autre la double.
3. Les deux ensemble (S02-5b d'AG-04) sont détectées par « l'attente repart de zéro à chaque round » : le comportement est bien gardé.

**Verdict : équivalence confirmée, non contestée avec succès.** Remarque : les deux remises à zéro sont redondantes (une défense en profondeur). Cela n'appelle pas de correction.

### R.4 Mutations rejouées et ajoutées par AG-09

Copies temporaires, suite Lune complète à chaque mutation. Témoin sans mutation : 508/508. Scripts et journaux : dossier temporaire de session (`mut.py`, `mut2.py`, `mut.log`, `mut2.log`), hors du dépôt. **Au total 75 mutations préparées ; 8 « motif absent » (erreur de mon script, aucune mutation appliquée ; X01, X03, X04 et X13 rejouées sous Y01, Y03, Y04 et Y13) ; 67 jouées : 47 détectées, 20 survivantes.** Les 20 survivantes se répartissent ainsi : 7 équivalentes ou redondantes (X02, X17, X18, X21, X39, A08, et X08, ma mutation mal écrite : le message d'erreur renvoyé par `call` est vrai, donc elle ne change rien ; la version correcte Y08 est détectée), 1 doublon (X07 = Y14), 12 trous de test ou parties NON TESTÉES (Y14, Y09, X43, X47, X19, X14, A03, A04, A05, A06, A07, A09).

Détectées (47) : X05, X06, X09 à X12, X15, X16, X20, X22 à X35, X37, X38, X40 à X42, X44 à X46, X48, A01, A02 (34) ; Y01, Y03, Y04, Y08, Y13, Y15, Y16, Y17, Y19 à Y23 (13).

Survivantes (20, dont 1 doublon) et analyse :

| ID | Mutation | Analyse | Classement |
|---|---|---|---|
| X08 | `sendToHub` : `if dead` au lieu de `if not okDead or dead` | Mutation mal écrite : quand la lecture échoue, `dead` contient le message d'erreur, qui est vrai ; équivalente. La mutation correcte (Y08) est détectée | Équivalente |
| X02 | `Executor.stepAll` : `Executor.run` sans `pcall` | `Executor.run` ne lève pas : chaque commande et chaque primitive est déjà protégée. Défense en profondeur | Équivalente en pratique |
| X17, X18 | Remise à zéro de `holdSince` supprimée à la résolution seule, ou à `_startFight` seule | Voir R.3 | Équivalentes (redondantes) |
| X21 | `Registry.stepAll` : un match en erreur n'est pas retiré à `Done` | Le pas ne peut pas lever après avoir posé `Done` (dernière affectation) | Équivalente en pratique |
| X39 | `Respawn.due` ignore `pending` | Une échéance programmée est toujours annulée par `request` ; `_dueAt` et `_pending` sont donc disjoints | Équivalente |
| A08 | `placeCharacter` sans `Pin.refresh` | `pivot` rappelle déjà `Pin.refresh` pour un personnage figé | Équivalente |
| **Y14** | **`setCombat(true)` retiré du retour au hub (`sendToHub`)** | Aucun test ne vérifie que le combat est réactivé. `_finish` émet `Combat false` et rien d'autre ne le remet à `true` après un match : un joueur reviendrait au hub, donc en Training, sans combat | **Trou de test : RC-01** |
| **Y09** | **`resetForRound` : état de mort illisible traité comme vivant** | Le test du retour au hub couvre l'état illisible (Y08 détectée), pas celui du début de round | **Trou de test : RC-02** |
| **X43** | `Arenas.BoundsMargin` mise à 0 | Les tests dérivent la marge de la configuration. Avec 0, un joueur au bord d'une arène (à côté du mur) serait replacé et signalé à tort | **Trou de test : RC-03** |
| **X47** | `Flow.MatchMaxDuration` = 100 000 | Seule la borne basse est contrôlée (au-dessus du pire cas) ; aucune borne haute. Le chien de garde pourrait être neutralisé par la configuration sans qu'un test s'en aperçoive | **RC-03** |
| **X19** | `_warn` : un seul `Warn` par code et par round supprimé | Avec la garde supprimée, un `Warn` partirait à chaque pas (60 Hz) pendant toute la durée du blocage : inondation du journal | **RC-04** |
| **X14** | `_forceEnd` : cas « aucun présent » supprimé | Le match serait journalisé « Draw forcé » et non « Abandoned » ; pas d'effet sur le monde (liste vide) | **RC-05** |
| **A03, A04, A06, A07, A09** | Adaptateur : signal de suspicion aussi émis sur `CatchArena` ; `Evict` sans `placeInHub` ; arène non rendue si le match n'est pas créé ; `spawnDue` sans `isDead` ; `Suspicion:Fire` supprimé | Adaptateur Roblox : aucune garde statique ni test | **RC-06** (NT) |
| A05 | `done` appelé avant le placement du personnage | Non testable sous Lune (ordre des évènements Roblox) | NT (Studio) |

Je n'ai pas rejoué une à une les 34 mutations d'AG-04 : j'ai écrit des mutations de mon cru sur les mêmes zones (S-01 : Y01, Y03, Y15, Y16, X22 ; S-02 : X10 à X16, X20, X44, X45, X48, Y13, Y21 à Y23 ; S-03 : X23 à X25, X31 à X33 ; S-04 : X09, Y20, A02 ; S-05 : Y19, A01 ; S-07 : X05, X06, Y04, Y08, X38, X40 à X42 ; AN-06 et S-08 : X26 à X30, X34, X35, X37). Sur ces zones, aucune mutation de la logique pure ne survit hors des équivalentes et des trous RC-01 à RC-05. Les 34 mutations d'AG-04 ne sont donc pas contredites, mais seule leur couverture par zone est confirmée.

### R.5 Anomalies

Aucun bloquant, aucun critique, aucun majeur.

| ID | Gravité | Description | Preuve | Attendu | Renvoi |
|---|---|---|---|---|---|
| RC-01 | Mineur (trou de test) | Le retour au hub n'est pas testé pour la réactivation du combat : sans `setCombat(true)`, un joueur de retour au hub reste sans combat, donc ne peut plus frapper les mannequins du Training | Mutation Y14 (survivante) | Test : après `ReturnToHub`, `setCombat(userId, true)` est appelé après `Combat false` | AG-04 |
| RC-02 | Mineur (trou de test) | `resetForRound` avec une lecture de la mort en erreur : le cas n'est pas testé (la politique « illisible = mort, donc réapparition » l'est pour le retour au hub seulement) | Mutation Y09 | Test jumeau de celui du retour au hub | AG-04 |
| RC-03 | Mineur (trou de test) | Aucune borne ne protège `BoundsMargin` (une valeur de 0 passe) ni `MatchMaxDuration` vers le haut (100 000 passe) | Mutations X43 et X47 | `BoundsMargin` > 0 et au moins la demi-épaisseur des murs ; `MatchMaxDuration` ≤ valeur de l'ordre de 600 s (consigne : « environ 540 s ») | AG-04 |
| RC-04 | Mineur (trou de test) | « Un `Warn` au plus par code et par round » n'est pas testé | Mutation X19 | Test : une sonde toujours en erreur ne produit qu'un `Warn` par round | AG-04 |
| RC-05 | Mineur (trou de test) | Fin forcée sans joueur présent : le résultat journalisé (`Abandoned`) n'est pas testé | Mutation X14 | Test | AG-04 |
| RC-06 | Mineur, NON TESTÉ | Gardes absentes dans l'adaptateur : `launch` rend l'arène si `MatchFlow.new` ou `registry:add` échoue (point 1 de la consigne), `Evict` renvoie au hub, `CatchArena` ne signale pas (RG-HUB-09), `spawnDue` relit la mort, `Suspicion:Fire` émis | Mutations A03, A04, A06, A07, A09 | Soit contrôles statiques du source, comme `MatchServiceContracts`, soit vérification en Studio | AG-04 ou le propriétaire |
| RC-07 | Mineur (à confirmer en Studio) | Quand un inscrit est exclu au lancement (S-08), le disque est en `ArenaWait` : `Matchmaker._unregister` n'émet `CountdownCancelled` que pour l'état `Countdown`. Le joueur resté inscrit ne reçoit donc **aucun** évènement de fin de décompte ; seuls les attributs du disque changent (`DiscChanged`, état `Waiting`). Si l'interface T-012 ne se fonde que sur l'évènement, elle peut laisser un compte à rebours ou une annonce d'attente d'arène à l'écran. Le test « essai E6 » ne vérifie pas les évènements reçus par le joueur restant | Lecture de `Matchmaker.step`, `_launch` et `_unregister` ; test `MatchEligibility` « S-08 (essai E6) » | Le joueur restant sait que le décompte est annulé | AG-04 (émettre `CountdownCancelled` à l'exclusion) ou AG-08/T-012 (lire l'attribut) ; étape 4 b du scénario |
| RC-08 | Mineur (observation) | `Respawn._pending` n'a pas d'échéance : si `LoadCharacter` réussit mais qu'aucun `CharacterAdded` n'arrive (cas non reproduit, théorique), le joueur ne peut plus réapparaître ni être redemandé. `failed` ne couvre que l'erreur levée | Lecture de `Respawn` et `MatchService.spawnCharacter` | Expiration de la demande (par exemple 3 × `OutOfMatchDelay`) | AG-04 (lot 3 ou plus tard) |

Bilan par gravité : **bloquant 0 ; critique 0 ; majeur 0 ; mineur 8 (RC-01 à RC-08)**. Aucune anomalie ouverte du contrôle du 20/12/2026 n'est fermée ici : AN-02, AN-03, AN-05, AN-07 relèvent du lot 3 ; AN-04 est acceptée par AG-00 (Alpha) ; AN-01 est fermée (option A) ; AN-06 est fermée par le point 7 (vérifiée) ; AN-08 et AN-09 passent à T-019.

Résidus du lot 3 que ce recontrôle croise : S-13 (liste des arènes en cache) est commencé par l'ajout de `arenaIndex`, le reste de S-13 et S-06 (purge de `History`) restent à faire ; RC-07 touche le même module que S-12 (`release(arenaId, owner)`), à traiter avec le lot 3.

### R.6 Scénario Studio : ajouts à jouer par le propriétaire (NON TESTÉ en jeu)

Le scénario §7 ci-dessus et le scénario de `T-011-preuves.md` §5 restent valables. Les ajouts de `T-011-preuves.md` §7.6 sont justes dans leur principe ; je les reprends avec des corrections de formulation (précautions sur ce que Roblox renvoie) et trois compléments (marqués « AG-09 »). **Rien de ceci n'a été joué.**

| Étape | Contrôle | Attendu |
|---|---|---|
| 4 b (AN-06, S-08) | Sur un disque, tenir la garde 0,5 s | Pas d'inscription, message `queue.not_ready`. Lâcher la garde : inscrit. Inscrit puis Échap > Reset : désinscrit après plus de 0,5 s, message `queue.not_ready` |
| 4 c (S-08, RC-07, AG-09) | J1 et J2 inscrits, décompte en cours ; J2 meurt juste avant la fin (Reset ou chute) | Pas de lancement ; J2 désinscrit avec `queue.not_ready` ; **noter ce que J1 voit à l'écran** (décompte annulé, ou compte à rebours resté affiché) ; le disque revient en jaune (`Waiting`) ; l'arène n'est pas prise |
| 5 (S-04) | Console **serveur**, pendant la préparation : `HumanoidRootPart.Anchored` de J1 et J2 | `true` (ne relever que `Anchored` : le propriétaire réseau d'une pièce ancrée n'est pas significatif) |
| 5 (S-04) | Console serveur, juste après `RoundStart` : `print(root:GetNetworkOwner(), root.Anchored)` pour J1 et J2 | Chacun son propre joueur, et `false` |
| 6 (S-04) | Même relevé au `RoundStart` du round 2 | Propriétaire = le joueur lui-même ; aucun à-coup au départ du combat |
| 6 b (S-03) | Pendant un round, console **client** de J1 : `game.Players.LocalPlayer.Character:PivotTo(CFrame.new(0, 10, 0))` | J1 replacé sur son point d'équipe en ≤ 0,25 s ; ligne `[Match] suspicion Teleport (arena_bounds)` dans la sortie serveur |
| 6 b (S-03) | Hors match, depuis le hub : `PivotTo(CFrame.new(1500, 10, 0))` | Renvoyé sur la place en ≤ 0,25 s, sans ligne de suspicion |
| 6 b (S-03) | Sauter ou tomber dans le vide de l'arène (si possible) | Replacé, sans ligne de suspicion (RG-HUB-09) |
| 6 b (AG-09) | Rester au bord de l'arène, contre le mur invisible, plus de 2 s, en tenant la direction du mur | Aucune ligne de suspicion (la marge de 6 studs ne déclenche pas à tort) |
| 6 c (S-07) | Avant le KO, console serveur : `game.Players.<J2>.CharacterAdded:Connect(function() print("CharacterAdded J2", workspace:GetServerTimeNow()) end)` ; J1 met J2 KO | **Une seule** ligne `CharacterAdded J2`, environ 2 s (`RoundEndAnnounce`) après la ligne `RoundEnd` ; aucune autre dans les 10 s qui suivent ; si le personnage de J2 n'était pas mort, zéro ligne est aussi correct (replacé sans réapparition) ; jamais deux. J2 apparaît figé sur son point d'équipe pendant la préparation (`Anchored = true`, puis `false` au `RoundStart`) |
| 6 c (S-07) | Au hub, hors match : Échap > Reset | Réapparition sur la place après environ 3 s (`OutOfMatchDelay`), une seule fois |
| 6 d (RC-01, AG-09) | Après un match, de retour au hub, aller au Training et frapper un mannequin | Le coup est donné (`UB_DummyDamage` augmente) : le combat est bien réactivé au retour |
| 9 (forfait, S-04) | J1 lance le Grappin, puis on ferme le client de J2 | Pendant la cérémonie : `Anchored` de J1 vaut `true` sans interruption et le Grappin est arrêté. Au retour : `Anchored = false`, `GetNetworkOwner()` renvoie J1 |
| 9 b (S-05) | Fermer J2 en plein round, le reconnecter avant le retour au hub de J1 | J2 apparaît sur la place du hub, pas dans l'arène, et peut rejoindre un disque |

Rappel : les étapes du §7 qui ne relèvent pas des lots 1 et 2 (AN-01 à pied et en courant, AN-05 hauteur des joueurs « autres ») restent inchangées.

### R.7 Avis

- **Lots 1 et 2** : les points 1 à 7 sont satisfaits pour tout ce qui est vérifiable sous Lune. Les 508 tests passent, `run.sh` finit avec le code 0, aucune valeur du CdCF n'est changée, les trois contrats d'usage de `Pin` sont gardés (par lecture statique du source), les mutations visant S-01 à S-05, S-07, AN-06 et S-08 sont détectées sauf des équivalentes confirmées. Le mécanisme de S-04 ne repose que sur les gardes statiques du source pour l'adaptateur : tout ce qui touche l'API Roblox reste NON TESTÉ.
- **Avis proposé** : **prêt pour validation par AG-00 pour la logique des lots 1 et 2**, sous réserve de la revue ciblée d'AG-10 (S-01 à S-05, S-07, S-08) et du scénario Studio du propriétaire (§R.6). Les 8 anomalies mineures RC-01 à RC-08 n'empêchent pas le passage ; je recommande de joindre les tests RC-01 à RC-05 (rapides) au lot 3, et de décider de RC-07 avant la vague d'interface (T-012). Le lot 3 reste à faire et à recontrôler. Le champ Statut de la fiche n'est pas modifié.

Agent : AG-09
Tâche : T-011 (exigences : FON-HUB-001 version grise, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002 ; corrections S-01 à S-05, S-07, S-08, AN-06)
Fichiers modifiés : `docs/03-Suivi/rapports/T-011-controle-AG-09.md` (section « Recontrôle du 22/12/2026 (lots 1 et 2) » ajoutée). Aucun livrable, aucun test, aucune fiche touchés ; rien commité.
Tests exécutés et résultat : `bash tools/check/run.sh` code 0 (Lune 508/508, `check_source` 110 fichiers, StyLua, Selene, Rojo OK) ; 67 mutations jouées sur copies temporaires (47 détectées, 20 survivantes : 7 équivalentes ou redondantes, 1 doublon, 12 trous de test ou NON TESTÉ) ; mutation S02-5 contestée, équivalence confirmée
Preuves : ce rapport ; `T-011-preuves.md` §7 ; copies, scripts et journaux de mutations dans le dossier temporaire de session (hors dépôt)
Statut proposé : prêt pour validation (logique des lots 1 et 2) ; adaptateur Roblox et scénario Studio NON TESTÉS ; lot 3 non contrôlé
Risques / points ouverts : RC-01 à RC-08 (mineurs), RC-07 à trancher avant T-012, scénario Studio non joué, revue ciblée AG-10, lot 3 à faire
Prochaine action : AG-10 (revue ciblée) puis AG-00 (décision) ; AG-04 : lot 3 avec les tests RC-01 à RC-05 ; le propriétaire joue le scénario §R.6
