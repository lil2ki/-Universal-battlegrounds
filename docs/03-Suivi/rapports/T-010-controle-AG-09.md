# T-010 — Contrôle indépendant (AG-09)

| Champ | Valeur |
|---|---|
| Tâche | T-010 (FON-CHR-001 à 003, FON-ULT-001 ; CTR-PI-01 ; ENF-ACC-004, ENF-VIS-003) |
| Contrôleur | AG-09 (n'a écrit aucun code de T-010) |
| Date | 18/12/2026 |
| Documents lus | fiche T-010, `T-010-preuves.md`, `T-010-relecture-AG-02.md`, `docs/05-Design/alpha-gameplay.md` §5 et §6, fiches `rubber-brawler.md` et `void-sorcerer.md`, `Config/Fighters.luau`, `Registry`, `Rules`, `Runtime`, `FighterService`, `FighterController`, 3 suites `tests/Fighter*.spec.luau` |
| Modifications de livrables | Aucune. Mutations et tests supplémentaires faits sur une **copie** (scratchpad), jamais dans le dépôt. |
| Limite | `run.sh` non lancé en entier (consigne : autres agents en écriture). Aucune exécution Studio. |

## 1. Commandes exécutées (périmètre T-010)

| Commande | Résultat |
|---|---|
| `tools/bin/lune.exe run tests/run.luau` | **369 réussis, 0 échec** (le total a changé depuis les 365 de AG-04 : tests d'autres tâches). Suites T-010 : FighterKits 38/38, FighterRegistry 11/11, FighterShapes 7/7 = **56/56** |
| `stylua --check` (src/shared/Fighters, Config/Fighters, Services/Fighters, Controllers/Fighters, tests/Fighter*) | code 0 |
| `selene` (même périmètre) | 0 erreur, 0 avertissement, 0 erreur d'analyse |
| `python tools/check/check_source.py` | OK, 91 fichiers (aucun nombre hors Config, aucun `rbxassetid`) |

## 2. Contrôle des 4 tests modifiés par AG-04

Les fichiers sont non suivis par git : aucune version antérieure à comparer. L'examen porte donc sur les assertions actuelles contre le CdCF et `docs/05-Design`. Verdict : **aucun affaiblissement constaté**.

| Test | Spécification | Constat | Verdict |
|---|---|---|---|
| TA-CHR-002-3 | Fiche RB TA-CHR-002-3 : arrivée à 20 ± 1 pour une cible à 30. Rien sur le bord de la sphère. | L'assertion 20 ± 1 est intacte. L'assertion « cible à 30 = exactement 10 de l'impact » reposait sur la limite non spécifiée. Remplacée par 9 (touchée) et 11 (épargnée) : plus stricte. | Légitime |
| RB-C1 / RB-C3 | Fiche RB §5 : 14 dégâts ; libération du Grappin. | 14 dégâts conservés, finisher `M1_4` vérifié en plus, absence de libération (C1) et libération (C3) vérifiées. `m1Chain` envoie le M1 suivant une cadence après le début réel du précédent, comme l'assistant `combo` de `CombatFighter.spec`. | Légitime (voir AN-02 pour ce qui n'est pas vérifié) |
| VS-C2 | Fiche VS §5 : coup 1 = 4,5 ; total 15,5. | Assertions `m1[1] == 4.5` et total 15,5 intactes ; seul le rythme d'envoi change. | Légitime |
| CA-CHR-003-1 | « Une cible en garde prise dans l'Orbe est attirée au centre ». | L'ancien placement (6, −20) est hors de la zone : projectile de rayon 2 plus marge de corps 1,5 contre 6 studs d'écart, donc zone formée à 40 studs, cible à ~21 studs du centre. Le test n'exerçait pas le critère. Nouveau placement dans la zone ; assertions ajoutées : jamais en `Stunned` (vérifié à chaque frame), toujours `Blocking`, garde entamée, rapprochement < 5 studs. | Légitime, plus strict |

## 3. Plan de test et résultats

Légende : P = passé ; NT = non testé (rien n'est déclaré passé).

| Cas | Exigence | Méthode | Résultat |
|---|---|---|---|
| T10-01 | FON-CHR-001, TA-CHR-001-1 | Suite Lune (Rafale 0,25 s / 10 dégâts refusée) | P |
| T10-02 | CA-CHR-001-1, CA-CHR-001-2 | Lune (Mannequin par configuration ; retiré -> défaut) | P |
| T10-03 | RG-CHR-03 (+ I-6 côté Registry) | Lune (hub, file, match, 5 s) | P (partie pure) ; NT pour le service (voir §6) |
| T10-04 | TA-CHR-002-1 à 5 | Lune | P |
| T10-05 | TA-CHR-002-6 RB-C1 à C4 | Lune | P avec réserve AN-02 |
| T10-06 | CA-CHR-002-3, TA-CBT-003-3 | Lune (Grappin traverse la garde, esquive invulnérable) | P |
| T10-07 | TA-CHR-003-1 à 5 | Lune | P |
| T10-08 | TA-CHR-003-6 VS-C1 à C4 | Lune | P avec réserve AN-02 |
| T10-09 | CA-CHR-003-1, -003-2 | Lune (20 essais de mur) | P |
| T10-10 | TA-ULT-001-1, -2 ; A1, A2, E1 ; CA-ULT-001-1 | Lune | P |
| T10-11 | FON-ULT-001 A3 (conflit) | Lune + mutation M4 | P mais **test non discriminant** (AN-01) |
| T10-12 | RG-PVP-01 (contrat T-011), RG-CHR-10 | Lune + mutation M5 | P |
| T10-13 | Critère 3 : dégâts uniquement via `applyHit` | Lecture du code : seuls `self.api.applyHit` dans Runtime ; service et contrôleur sans écriture de PV | P |
| T10-14 | Critère 4/5 : aucun `[EQ]` ni `rbxassetid` en dur | `check_source.py` + comparaison manuelle de `Config/Fighters.luau` avec les deux fiches (activations, durées, cooldowns, dégâts, portées, hitbox, réactions, drapeaux) | P : aucune divergence de valeur |
| T10-15 | Critère 6 : validation serveur des 3 remotes | Lecture : schéma `Net/Guard` (slot 1 à 4, `aim` unitaire, `point` borné, `fighterId` borné à 32), `startAction` (état, cooldown, jauge), sol, `Registry.canSelect` ; positions serveur uniquement ; `point` de l'Implosion jamais lu chez le client | P (lecture) ; revue AG-10 distincte |
| T10-16 | Correction de l'arc du Ressort Météore | Lune + mutation M3 + 20 essais (T10-X3) | P |
| T10-17 | Caméra P2 : lanceur et cible seulement, zoom si « secousses réduites » | Lecture de `startCamera` : appelée seulement si `isMine` ou cible locale ; `reduced` -> FOV seul ; restauration par `_endCamera` | Lecture seulement ; NT en jeu |
| T10-18 | CA-CHR-002-1, -002-2, CA-CHR-003-3 (affichage), CA-ULT-001-2, -001-3, TA-CHR-003-4 (2 clients) | Studio | **NT** (scénario §6 des preuves, au propriétaire) |
| T10-19 | `FighterService` et `FighterController` en jeu | Aucun test Lune possible ; Rojo build, Selene, StyLua seulement | **NT** |

Bilan : 56/56 Lune réussis ; 15 cas passés (dont 4 par lecture), 4 non testés (T10-17 en jeu, T10-18, T10-19 et la partie service de T10-03), 0 échec.

## 4. Mutations (sur copie, suite complète Lune relancée à chaque fois)

La suite de référence de la copie compte 1 échec étranger à T-010 (`Effects`, fichier d'ajouts absent de la copie), retiré de la lecture ci-dessous.

| ID | Mutation (règle visée) | Détectée par | Résultat |
|---|---|---|---|
| M1 | Garde de la Rafale 25 -> 20 (TA-CHR-002-2) | TA-CHR-002-2 | Tuée |
| M2 | Désactivation de RG-CHR-08 dans le Registry | TA-CHR-001-1 ; test RG-CHR-08 | Tuée |
| M3 | Marge de corps de l'arc à 0 (retour du défaut corrigé) | « Ressort Météore : ... arrêt devant l'obstacle » | Tuée : la correction est bien couverte |
| M4 | Conflit d'ultimes inversé (`startAt <` devient `>`) (A3) | aucun | **Survivante** (AN-01) |
| M5 | `CancelOnHit = "Whole"` ignoré (RG-CHR-10) | Rafale annulée ; Rules RG-CHR-10 | Tuée |
| M6 | Fenêtre du bonus de dos 1,0 -> 3,0 s | TA-CHR-003-3 | Tuée |
| M7 | Attraction coupée pour une cible en garde (CA-CHR-003-1) | CA-CHR-003-1 | Tuée |
| M8 | Dégâts d'ultime 0,5 s avant la fin de la cinématique (TA-ULT-001-2) | TA-ULT-001-2 ; Implosion réussie | Tuée |
| M9 | Délai de changement de combattant supprimé (RG-CHR-03) | test RG-CHR-03 | Tuée |
| M10 | Jauge après un échec = jauge après une touche (RG-CBT-23) | TA-CHR-002-4, TA-ULT-001-1, TA-CHR-003-5, Rules | Tuée |
| M11 | `countsAsHit = true` sur les captures et maintiens | TA-CHR-003-1 | Tuée |

10 tuées sur 11, 1 survivante.

## 5. Question de AG-00 : stun renouvelé `_Hold` de l'Orbe

**Confirmé : le maintien ne compte ni dans l'atténuation anti-combo ni dans la jauge d'Éveil.**

- Code : `Rules.catchSpec` pose `countsAsHit = false` et `damage = 0`. `Fighter.applyHit` incrémente `combo.hits` seulement si `countsAsHit`, et les jauges d'Éveil seulement si `final > 0`.
- Mesure (test temporaire sur copie, duel Void Sorcerer contre Rubber Brawler, Orbe sur la cible pendant 4 s, ~7 maintiens émis) : `combo.hits` maximal = **3** (les 3 coups de zone), jauge du lanceur = exactement `6 × Awakening.PerDamageDealt`. Le journal contient 10 entrées (3 `PullOrb` + maintiens à 0 dégât), ce que le test existant « journal = PV perdus » prévoit.
- La mutation M11 (maintien comptant comme coup) est détectée, mais seulement par TA-CHR-003-1, de façon indirecte. Aucune assertion n'exprime directement « les maintiens ne comptent pas » (AN-03).

## 6. Scénarios I-1 à I-7 (§6 de la relecture AG-02)

| Scénario | Résultat |
|---|---|
| I-1 : 29/31 studs Poing Fronde ; 9/11 studs du Ressort Météore | P (tests existants). Pas d'assertion sur le bord exact, conformément à la décision. **Observation** : la mesure au centre contre la marge de corps de T-009 est un choix de design, à confirmer en playtest. |
| I-2a : VS-C1, M1 dès que le lanceur est libre : temps bloqué ≤ 3,05 s | P (test ajouté sur copie ; maximum mesuré ≤ 3,05 s) |
| I-2b : VS-C1 avec marche de 7 studs : libération | P (test existant, mais voir AN-02 : la valeur 3,0 ± 0,05 n'est pas assertée) |
| I-3 : Ressort Météore vers un mur, 20 essais (mur de 3,37 à 22,37 studs) | P : lanceur toujours devant le mur (copie). Le mur à 25 studs de AG-02 est hors de portée du bond (20 studs maximum) ; essais faits à 3 à 22 studs. |
| I-4 : 2 mannequins -> le plus proche ; sans cible -> 40 studs droit devant ; point figé | P (copie) : point à −15 avec cibles à −15 et −30 ; −40 sans cible ; inchangé après déplacement de la cible. Non couvert par les tests du dépôt (AN-04). |
| I-5 : garde dans l'Orbe, jamais `Stun`, garde −25 une fois, coups de zone | P (CA-CHR-003-1 renforcé). Coups à +0,25 / +0,75 / +1,25 s : 3 coups de zone mesurés, dates non assertées (AN-04). |
| I-6 : `FighterSelect` pendant action/stun/garde -> `not_ready` | **NT** : refus codé dans `FighterService.onSelect` (lecture : état différent de `Neutral` donne `NotReady`, avant tout changement d'attribut), non testable sous Lune. Garde (`Blocking`) incluse dans le refus. |
| I-7 : orbite pour P1 et la cible, vue normale pour P2, zoom si secousses réduites | Lecture seulement ; **NT** en jeu |

## 7. Anomalies

| ID | Gravité | Description | Étapes / preuve | Attendu | Obtenu | Renvoi |
|---|---|---|---|---|---|---|
| AN-01 | Majeur (couverture de test, code conforme à la lecture) | Le test A3 « deux ultimes qui se touchent » ne distingue pas le bon ultime du mauvais. Mutation M4 survivante. | Dans `Runtime.evaluateUlt`, remplacer `rival.startAt < cast.startAt` par `>`, relancer Lune : 0 échec supplémentaire. Le test vérifie la jauge de B à 0,75 s (toujours 100 car consommée seulement en fin d'ultime) et les états `Cinematic` des deux. | Test qui échoue si l'ultime lancé en second s'applique. Ajouter : A (premier) est le lanceur qui touche (dégâts de A seulement, jauge de A à 0 à la fin) ; B retrouve 100 après la fin ; aucun dégât de B. | Mutation non détectée | AG-04 |
| AN-02 | Mineur | Les combos RB-C1, RB-C3, VS-C1, RB-C4 ne vérifient pas toutes les valeurs de la fiche : RB-C1 « temps bloqué ≈ 2,6 s » ; RB-C3 et VS-C1 « libération à 3,0 ± 0,05 s pendant le knockback ou le ragdoll du finisher » (seul `released == true` est testé) ; RB-C2 « temps bloqué < 3,0 s » vérifié par l'absence de libération ; RB-C4 « flinch de 0,2 s seulement » (seul « pas de Ragdoll » est testé). | Lecture de `FighterKits.spec.luau` lignes 578 à 726 | Valeurs de la fiche assertées | Seule la présence d'un évènement est testée | AG-04 |
| AN-03 | Mineur | Aucune assertion directe sur les maintiens `_Hold` de l'Orbe (pas de comptage anti-combo, pas de jauge). La propriété est vraie (§5) mais protégée seulement par TA-CHR-003-1. | M11 | Test dédié (l'exemple du §5 convient) | Détection indirecte | AG-04 |
| AN-04 | Mineur | Scénarios I-4 (cible la plus proche, 40 studs sans cible, point figé) et I-5 (dates 0,25 / 0,75 / 1,25 s des coups de zone) absents des tests du dépôt, bien que ce comportement soit documenté comme interprétation. | §6 | Tests de non-régression | Non couverts (réussis sur copie) | AG-04 |
| AN-05 | Mineur | `FighterService` (remotes, sélection, monde Roblox) et `FighterController` n'ont aucune exécution : la validation de l'intention `FighterSelect` (délai, file, état), l'`Anchored` des déplacements scriptés sur des personnages dont le client a la propriété réseau, la caméra et le rendu restent à jouer. Réserves 1 et 2 de AG-04 confirmées. | Revue de code uniquement | Scénario Studio du §6 des preuves exécuté par le propriétaire | NT | Propriétaire (scénario), AG-15 |
| AN-06 | Mineur (information, T-009) | Le choix de `m1Chain` est cohérent avec l'assistant `combo` de T-009, mais le commentaire de ce dernier parle d'un serveur qui « met en attente » le M1 trop précoce, alors que T-010 constate un refus `m1_interval`. Si un joueur réel envoie ses M1 à rythme fixe (hit-stop côté serveur seul), il peut voir des M1 refusés. Hors périmètre T-010. | Écart de commentaire entre `tests/CombatFighter.spec.luau` l. 45-46 et le constat de la reprise | À confirmer par T-009 / AG-15 | Non vérifié | AG-04 (T-009) |

Aucun bloquant, aucun critique.

## 8. Interprétations I-1 à I-7 contre les documents

Aucune ne contredit le CdCF ou `docs/05-Design` au sens d'une valeur ou d'une règle ; trois écarts de forme à tracer, déjà relevés par AG-02 :

- I-4 : la fiche Implosion dit « point visé ramené à 40 studs » ; le serveur vise droit devant car `UltimateCast` ne porte que `aim`. Équivalent en 1v1, dette avant la vague B. Cohérent avec la relecture AG-02.
- I-2 : la fiche VS-C1 écrit « libération », ce qui n'est pas garanti sans marche préalable ; la correction de fiche C-2 est à faire par AG-02.
- I-6 : garde-fou non écrit dans RG-CHR-03 ; correction C-4 par AG-00.

## 9. Statut et verdict

Le code et la configuration de T-010 sont conformes aux fiches sur toutes les valeurs relues ; la suite Lune (56/56, 369/369) détecte 10 des 11 mutations ; aucun test modifié n'a été affaibli ; la correction de l'arc est couverte.

Agent : AG-09
Tâche : T-010 (exigences : FON-CHR-001, FON-CHR-002, FON-CHR-003, FON-ULT-001 ; CTR-PI-01 ; ENF-ACC-004, ENF-VIS-003)
Fichiers modifiés : `docs/03-Suivi/rapports/T-010-controle-AG-09.md` (créé). Aucun livrable touché.
Tests exécutés et résultat : Lune 369/0 (T-010 : 56/56), StyLua, Selene, check_source OK ; 11 mutations (10 tuées, 1 survivante) ; 4 tests supplémentaires sur copie (réussis)
Preuves : ce rapport
Statut proposé : prêt pour validation par AG-00, sous réserve de AN-01 (test A3 à renforcer par AG-04, non bloquant pour l'Alpha jouable) et de l'exécution du scénario Studio (cas NT)
Risques / points ouverts : AN-01 à AN-06 ; critères Studio non joués ; revue AG-10 des remotes non incluse ici
Prochaine action : AG-04 renforce A3, ajoute les assertions des combos, du `_Hold`, de I-4 et I-5 ; le propriétaire exécute le scénario Studio ; AG-15 intègre

---

## Recontrôle du 22/12/2026 (lots 1 et 2)

| Champ | Valeur |
|---|---|
| Contrôleur | AG-09 (n'a écrit aucun code de T-010) |
| Date | 22/12/2026 |
| Objet | Point 1 de « Ensuite » de la fiche T-010 : AN-01 à AN-04, mutation M4, activation du Poing Colosse à 0,70 s, tests des lots 1 et 2 (S-07, S-05, S-06, S-04, S-03, S-01 partie 1) |
| Code contrôlé | Copie figée de l'état livré par AG-04 (commit `354afb1` plus les modifications non commitées : `Pin.luau`, `Runtime.luau`, `FighterKits.spec.luau`), copie hors dépôt dans le dossier temporaire de session. Le dépôt réel n'a pas été utilisé pour les essais. |
| Documents lus | fiche T-010 (décision AG-00 du 20/12/2026), `T-010-preuves.md` §6 et §9, `T-010-revue-AG-10.md` (renvois), `Runtime`, `Pin`, `PinCounter`, `FighterService` (parties épinglage et pas serveur), `Config/Fighters.luau`, `FighterKits.spec.luau`, CdCF v0.2 (RG-CHR-03, FON-CHR-002) |
| Modifications de livrables | Aucune. Mutations et sonde faites sur des copies. Seul fichier modifié : ce rapport. |
| Limite | Aucune exécution Studio : `Pin.apply` (`SetNetworkOwner`) et `FighterService` en jeu restent NON TESTÉS. Revue AG-10 des remotes non refaite ici (revue ciblée distincte). |

### R1. Commandes

| Commande (copie de l'état livré) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0**, « toutes les vérifications passent » : manifeste OK, `Assets.luau` régénéré, 19 tests Python, `check_source` (107 fichiers conformes, aucun nombre en dur hors Config, aucun `rbxassetid`), StyLua, Selene, **Lune 461 réussis, 0 échec**, Rojo build |
| Suites T-010 (comptées dans la sortie) | FighterKits **56**, FighterRegistry **11**, FighterShapes **7**, FighterPins **6** = **80/80** (conforme à l'annonce d'AG-04) |
| `grep` des `0.6` dans `tests/Fighter*.spec.luau` | Aucun 0,6 en dur pour l'ultime ; le seul « 0,60 » est le texte d'une assertion du test dédié |

### R2. Tests des lots 1 et 2 : cas passés

Méthode : lecture du code et du test, puis mutation (§R3). « P » = passé.

| Cas | Exigence | Test | Résultat |
|---|---|---|---|
| S-07 mur fin : centre reculé du rayon du projectile, cible derrière ni attirée, ni frappée, ni maintenue, témoin du même côté frappé 3 fois | RG-CHR-03 Orbe, `alpha-gameplay.md` §3.6 règle 4, CA-CHR-003-1 | FighterKits « S-07 : Orbe contre un mur fin… » | P |
| S-07 arrêt du pas devant l'obstacle, ligne de vue forcée | idem | FighterKits « S-07 : le pas d'attraction s'arrête… » | P |
| S-05 Implosion : cible derrière un mur, ni verrou ni dégâts, point borné au mur, échec, jauge 25 | idem, FON-ULT-001 | FighterKits « S-05 : Implosion : cible derrière un mur… » | P |
| S-05 cible la plus proche cachée : verrou sur la suivante visible, D épargnée | idem, I-4 | FighterKits « S-05 : …cible la plus proche est cachée… » | P |
| S-05 Fracture : point derrière un mur, rupture devant le mur, cible derrière épargnée, témoin à −5 non déplacé | idem, TA-CHR-003-4 | FighterKits « S-05 : Fracture… » | P |
| S-06 action en erreur isolée : les autres continuent au même pas, désépinglé, `Cancel` diffusé | ENF (robustesse), CTR-PI-01 | FighterKits « S-06 : une action qui lève une erreur… » | P |
| S-06 effet en erreur retiré seul | idem | FighterKits « S-06 : un effet qui lève une erreur… » | P |
| S-06 fin de cinématique en erreur : participants libérés, `inCinematic` faux | FON-ULT-001 A4 | FighterKits « S-06 : une cinématique dont la fin lève une erreur… » | P |
| S-06 `clearFor` pendant une cinématique, par le lanceur puis par la cible : deux participants libérés, jauge conservée | RG-PVP-01 | FighterKits « S-06 : clearFor pendant une cinématique… » | P |
| S-06 `clearFor` sous panne (sortie du lanceur, diffusion) : ne lève pas, cible libérée, orbe retirée | idem | FighterKits « S-06 : clearFor sous panne… » | P |
| AN-01 / A3, deux départs de B (avant A, puis à la même frame) : seul A inflige, jauge de A à 0, jauge de B à 100 après la fin, B sans dégâts | FON-ULT-001 A3 | FighterKits « FON-ULT-001 A3… » | P |
| S-04 (a) Grappin puis Implosion d'un tiers : saisie arrêtée (`target_cinematic`), épinglage maintenu, aucun coup de tête | S-04 | FighterKits « S-04 (a) » | P |
| S-04 (b) Ressort Météore capturé en l'air, deux ordres de lancement | S-04 | FighterKits « S-04 (b) » | P |
| S-04 (c) l'Orbe n'attire pas une cible tenue par le Grappin | S-04 | FighterKits « S-04 (c) » | P |
| S-04 compteur : motifs, désancrage au retour à 0, un motif ne libère jamais l'autre, libération sans demande, motif inconnu, `refresh` et `clear` | S-04, S-03 (logique) | `FighterPins` (6 tests) | P |
| S-01 : dérive de 5 studs, Poing Colosse à 19 studs non pris (test demandé par la fiche) | TA-CHR-002-4 | FighterKits « S-01 : Poing Colosse… » | P |
| S-01 : Grappin, dérive de 5 studs, cible à 28 studs non saisie ; témoin à `Range − 1` saisi | CA-CHR-002-3 | FighterKits « S-01 : Grappin : dérive… » | P |
| S-01 : portée de saisie mesurée depuis le point figé, lanceur reculé | idem | FighterKits « S-01 : Grappin : portée… » | P |
| S-01 : conflit A3 évalué depuis le point figé | FON-ULT-001 A3 | FighterKits « S-01 : conflit A3… » | P |
| Point 8 : annonce à t = 0, rien à 0,65 s, impact à 0,70 s, écart ≥ 0,7 s, 0,5 s après 200 ms, dégâts à 3,20 s (aucun avant 3,15 s), échec à 0,70 s, récupération en cours à 1,65 s et finie à 1,75 s | FON-CHR-002 (CdCF v0.2), CA-ULT-001-3, HYP-T006-03 | FighterKits « Poing Colosse : activation à 0,70 s… » | P |
| Point 8 : TA-CHR-002-4, TA-ULT-001-1 et -2, A1, CA-ULT-001-1 lisent la durée dans la configuration | idem | 5 tests existants adaptés | P |

Valeurs vérifiées dans la configuration : `Kits.RubberBrawler.Ultimate.Activation = 0.70`, seule valeur du kit changée depuis `beb1994` ; cohérent avec CdCF v0.2 (FON-CHR-002, ligne « Activation 0,7 s »), `rubber-brawler.md` (42 f), `alpha-config.md` et `alpha-gameplay.md` CA-ULT-001-3. 0,7 est dans la fourchette RG-ULT-01 (0,6 à 0,8). `Tech.AimWallMargin`, `PinReasons` et `StepErrorLogInterval` sont dans `Config/Fighters.luau`, aucun littéral dans le code (`check_source` OK).

**Tests existants non affaiblis.** Comparaison de `FighterKits.spec.luau` entre `beb1994` et l'état livré : les seules lignes retirées sont (1) la doublure `setPinned`, remplacée par le même compteur que `Pin`, (2) `log` de la doublure, qui journalise maintenant, (3) des durées en dur (`run(w, 3.2)`, `0.7`, `0.8`, `1.0`) remplacées par des durées lues dans la configuration, avec assertions ajoutées (récupération juste avant et juste après sa fin, M1 reçu pendant l'activation), (4) l'ancien test A3, réécrit (AN-01). Aucune assertion supprimée sans équivalent plus strict.

### R3. Mutations (copie de l'état livré, suite Lune complète à chaque fois, témoin 461/461)

**Mutation M4 (`rival.startAt < cast.startAt` remplacé par `>` dans `evaluateUlt`) : TUÉE**, par 2 tests : A3 (2 échecs sur 461) et « S-01 : conflit A3 ». M4b (`rival.conflict = false`) : tuée par A3. AN-01 est **résolue** : les quatre assertions demandées existent (seul A inflige des dégâts, jauge de A à 0, jauge de B à 100, B sans dégâts) et pour deux départs de B.

Mutations rejouées par AG-09 (51 jouées, dont plusieurs variantes propres, pas seulement celles d'AG-04) :

| Famille | Mutations tuées | Détail |
|---|---|---|
| AN-01 | M4, M4b, inversion de la jauge du perdant (S04-6 de ma série) | A3 |
| S-07 | recul du centre supprimé ; recul réduit à 0,5 ; filtre de ligne de vue de zone retiré ; arrêt du pas retiré ; sonde sans marge de corps | tests S-07 |
| S-05 | verrou sans ligne de vue ; `aimPoint` ignore les murs ; `aimPoint` sans recul ; marge à 0 | tests S-05 |
| S-06 | actions non isolées ; effets non isolés ; `abortCast` sans désépinglage, sans `done`, sans sortie de cinématique ; `cancel` sans libération ; `clearFor` sans isolation ; sortie de cinématique sans isolation par participant ; `Cancel` d'erreur non isolé ; ZoneEnd non isolé | tests S-06 (deux mutations, celles qui retirent le `pcall` autour de l'émission, tuent par plantage du lanceur de tests et non par assertion : détection acquise, mais moins nette) |
| S-04 | `moveTo` sans contrôle de la main ; arrêt du Grappin retiré (deux variantes) ; ordre `pinOwner` inversé ; désancrage à chaque libération ; un motif libère l'autre ; compteur sans vérification de motif ; ancrage répété ; `clear` sans désancrage ; `refresh` sans effet ; total non incrémenté | tests S-04 et `FighterPins` |
| S-01 | cône depuis la position courante ; ligne du Grappin ; portée de saisie ; conflit A3 depuis la position courante | tests S-01 |
| Point 8 | activation 0,60 ; 0,65 ; 0,75 | test dédié (voulu : les autres tests suivent la configuration) |

**Total : 51 jouées, 41 tuées, 10 survivantes.**

| Survivante | Nature | Analyse |
|---|---|---|
| Retrait de `d.released = true` (relâcher à nouveau) | Équivalente | `releaseCinematic` est idempotent |
| Retrait de `not cast.done` dans `pinOwner` | Équivalente | `finish` vide déjà `cast.pins` |
| Mutation sans effet (`d.reachMax = d.reachMax`), `ultResolved = false` après `finish` | Sans effet (mutation mal formée) | Écartées |
| `AimWallMargin` 1,5 → 0,2 | Par construction | Les tests lisent la valeur dans la configuration. À 0 : tuée. |
| **N-A3-c** : conflit déclaré sans vérifier que la hitbox du rival contient le lanceur (`and origin and ultContains(rival, origin)` retiré de la condition de conflit) | **Non équivalente** | Il manque le cas négatif de A3 : deux ultimes qui ne se touchent pas s'appliquent tous les deux. Voir AN-07 |
| **N-S01-2** : `ultCandidates` mesure `center` (ligne de vue, tri, source du coup d'attrape) depuis la position courante du lanceur au lieu de `cast.origin` | **Non équivalente** | `ultContains` est bien figé et testé (S01-1 tuée), mais la ligne de vue et le tri restent non testés. La preuve §9.7 annonce `ultCandidates` couvert. Voir AN-08 |
| **N-S04-4** : Pas du Néant, lanceur tenu par une autre action : repli `landing = origin` retiré | **Non équivalente** | `move` refuse bien le déplacement, mais l'évènement `Teleport` et le bonus de dos partiraient d'un point où le lanceur n'est pas allé. Cas pratiquement inatteignable (un lanceur en `Cinematic` ou saisi n'obtient pas `startAction`), défense non testée. Voir AN-08 |
| **N-S05-4 et 4b** : la sonde de `aimPoint` n'est plus prolongée de `AimWallMargin` | **Non équivalente** | Mur situé dans la marge, juste derrière le point visé : le comportement (recul du point) n'est pas testé. Le cas n'est pas spécifié par `alpha-gameplay.md`. Voir AN-08 |

### R4. Points signalés par AG-04

| Point | Avis AG-09 |
|---|---|
| `clearFor` ne lève plus jamais d'erreur (au-delà de la lettre de la consigne) | **Acceptable, à confirmer par AG-00.** Chaque arrêt est isolé, une erreur est traitée comme `abortCast` (désépinglage, sortie de cinématique, `Cancel{error}`) et journalisée. T-011 appelle `clearFor` à chaque round : lever une erreur y bloquerait le round. Aucun test affaibli, test dédié, deux mutations tuées. Réserve : l'erreur n'est que journalisée (`warn`), donc invisible pour T-011. |
| `releaseCinematic` libère chaque participant séparément | **Conforme et utile.** Une panne sur le lanceur n'empêche plus la libération de la cible (mutations tuées). Limite : si `setCinematic` lui-même échoue, le participant reste en `Cinematic` (rien d'autre à faire côté Runtime), voir AN-09. |
| `Pin.refresh` non branché sur l'apparition du personnage (contrat T-011) | **Acceptable comme contrat, à tracer.** Documenté (§9.9, règle 3, point ouvert 3 des preuves). Conséquence réelle : un personnage qui réapparaît pendant un `MatchFreeze` n'est pas ancré tant que T-011 n'a pas appelé `Pin.refresh`. À reprendre par AG-03 et AG-10 au lot 2 de T-011. Voir AN-10. |
| `Tech.AimWallMargin` = 1,5 `[EQ-proposé T-010]` | **Acceptable.** Valeur de `VoidStep.WallMargin`, en configuration, marquée, utilisée par les tests par la configuration. À confirmer par AG-02 avec I-4. `validateAll` ne la contrôle pas (S-13, hors de cette passe) : une valeur négative ou nulle désactiverait silencieusement le recul. |

### R5. Lot 3 : état constaté (non exigé, la fiche l'ordonne après T-018)

| Anomalie | État constaté dans l'état livré |
|---|---|
| AN-02 (combos : 2,6 s, < 3,0 s, 3,0 ± 0,05 s, flinch 0,2 s, C-2 et I-2a) | **Non fait** : aucune assertion de ces valeurs (aucun `2,6`, `3,05`, ni flinch chronométré dans `FighterKits.spec.luau`) |
| AN-03 (maintiens `_Hold` : `combo.hits` ≤ 3, jauge `6 × PerDamageDealt`) | **Non fait** : `HoldSuffix` n'est utilisé que pour compter les journaux nuls du test S-07 |
| AN-04 (I-4 : plus proche, 40 studs sans cible, point figé ; I-5 : coups à +0,25, +0,75, +1,25 s) | **Non fait**, avec couverture partielle fortuite : les tests S-05 couvrent « la cible la plus proche cachée est ignorée » et « point droit devant borné au mur ». Ni les 40 studs sans cible, ni le point figé, ni les dates I-5 ne sont assertés. |
| P-08 (parade à plusieurs cibles) | **Non fait** (aucun test) |

### R6. Anomalies

| ID | Gravité | Description | Étapes / preuve | Attendu | Obtenu | Renvoi |
|---|---|---|---|---|---|---|
| AN-01 | (rappel) | **Résolue.** | M4 tuée par A3 et S-01 conflit ; 4 assertions présentes, deux départs | | | clos sous réserve de la décision AG-00 |
| AN-02 à AN-04 | Mineur | Lot 3 non fait, voir R5. Non exigé pour ce recontrôle. | R5 | Après T-018 | Non fait | AG-04 |
| AN-05 | Mineur | Inchangée : `FighterService`, `FighterController` et, nouveauté, `Pin.apply` (`SetNetworkOwner`, `Anchored`, vitesse) non exécutés en jeu. Scénario §6 complété aux étapes 4, 6, 11 et 12 pour `GetNetworkOwner`, cohérent avec l'API (attendu `false  <joueur>`, `nil` pour un mannequin). | Lecture | Scénario joué par le propriétaire | NON TESTÉ | Propriétaire, AG-15 |
| AN-07 | Mineur (couverture) | A3 sans cas négatif : la condition « la hitbox du rival contient le lanceur » n'est pas discriminée. | Dans `evaluateUlt`, ligne `if rival and rival.startAt < cast.startAt and origin and ultContains(self, rival, origin)`, retirer `and origin and ultContains(self, rival, origin)` : Lune 461/461. | Un test où le second ultime est hors de la hitbox du premier : les deux s'appliquent, aucun conflit | Mutation non détectée | AG-04 |
| AN-08 | Mineur (couverture) | Trois comportements corrects à la lecture mais non protégés : ligne de vue et tri de l'ultime du Poing Colosse depuis le point figé (N-S01-2) ; repli du Pas du Néant d'un lanceur tenu (N-S04-4) ; recul de `aimPoint` quand le mur est dans la marge derrière le point (N-S05-4). La preuve §9.7 affirme couvrir `ultCandidates`. | Voir R3 | Un test par comportement, ou retrait de l'affirmation | 5 mutations survivantes | AG-04 |
| AN-09 | Mineur (robustesse, probabilité très faible) | Si une erreur survient dans `startCinematic` après les deux `setCinematic(true)` et avant `d.target = target` (ici `setPinned` du lanceur en panne), `abortCast` ne libère personne : `releaseCinematic` sort tout de suite parce que `d.target` est nil. Lanceur et cible restent en `Cinematic` sans minuterie, `inCinematic` est faux, donc T-011 n'attend pas. Seul `resetCombatant` du round suivant les libère. S-06 demandait « sortir de la cinématique le lanceur et la cible ». | Sonde sur copie : doublure `setPinned` qui lève une erreur pour le lanceur dès que la cible est en `Cinematic`, Implosion, avancer de `Activation + CinematicDuration + 1` : état final `A=Cinematic D=Cinematic`, `inCinematic = false`, 1 journal. | Les deux libérés (`Neutral`) | Les deux bloqués en `Cinematic` | AG-04 : affecter `d.target` avant les épinglages, ou conserver la cible dans `cast` dès le premier `setCinematic` |
| AN-10 | Mineur (dépendance, hors périmètre T-010) | Dans l'état livré, `MatchService.setFrozen` (ligne 130) et le replacement à la ligne 551 écrivent encore `root.Anchored` directement. Tant que T-011 n'est pas passé par `Pin` (lot 2 de T-011), la course entre gel du match et capacités persiste : une capacité qui se termine peut désancrer un joueur gelé. Le but de S-04 (point d'ancrage unique) n'est atteint que côté T-010. Avec `Pin.refresh` non branché (R4), le risque de réapparition non gelée reste ouvert. | `grep -rn Anchored src` | Une seule écriture dans `Pin` | Deux modules écrivent | AG-04 (T-011), AG-03, AG-10 |

Aucun bloquant, aucun critique, aucun majeur dans le périmètre des lots 1 et 2.

### R7. Bilan et verdict

- Cas des lots 1 et 2 : **21 passés, 0 échoué.** NON TESTÉS : `Pin.apply` et `SetNetworkOwner` (S-03) en jeu, `FighterService` en jeu, propriété réseau et à-coups au désancrage (réserve 2), caméra (I-7), scénario Studio du §6 entier. Lot 3 (AN-02 à AN-04, P-08) : non fait, constaté sans l'exiger.
- Mutations : 51 jouées, 41 tuées, 10 survivantes (5 équivalentes ou sans effet, 5 non équivalentes regroupées en AN-07 et AN-08). **M4 tuée.**
- Anomalies ouvertes : 0 bloquant, 0 critique, 0 majeur, 6 mineurs nouveaux ou maintenus (AN-05, AN-07, AN-08, AN-09, AN-10, plus le lot 3 AN-02 à AN-04).
- Les critères 1 à 5 de la fiche restent satisfaits. Le critère 6 dépend de la revue ciblée AG-10 (S-01 à S-07), qui n'est pas faite ici. Le critère 7 reste non joué.

Agent : AG-09
Tâche : T-010 (exigences : FON-CHR-001, FON-CHR-002, FON-CHR-003, FON-ULT-001 ; CTR-PI-01 ; ENF-ACC-004, ENF-VIS-003)
Fichiers modifiés : `docs/03-Suivi/rapports/T-010-controle-AG-09.md` (section « Recontrôle du 22/12/2026 »). Aucun livrable touché, statut de la fiche inchangé.
Tests exécutés et résultat : `run.sh` code 0 sur la copie figée, Lune 461/461 (T-010 : 80/80) ; 51 mutations (41 tuées, 10 survivantes dont 5 non équivalentes) ; 1 sonde de robustesse (AN-09, échec confirmé)
Preuves : cette section ; copies de travail et journaux dans le dossier temporaire de session (non conservés)
Statut proposé : prêt pour validation des lots 1 et 2 par AG-00, sous réserve de la revue ciblée AG-10 (S-01 à S-07), du scénario Studio du propriétaire (S-03) et de la décision d'AG-00 sur AN-09 (correctif conseillé, non bloquant)
Risques / points ouverts : AN-07 à AN-10 ; lot 3 à faire après T-018 ; `Pin.refresh` à brancher par T-011 ; `MatchService` écrit encore `Anchored` ; S-03 non vérifiable sous Lune
Prochaine action : AG-10 revue ciblée S-01 à S-07 ; AG-04 corrige AN-09 et ajoute les tests d'AN-07 et AN-08 (avec le lot 3) ; AG-00 décide ; le propriétaire joue le scénario du §6 (étapes 4, 6, 11, 12)

## Recontrôle du 25/12/2026 (lot 2 bis)

Périmètre : N-01, AN-09, N-02 (b), N-03, N-04, sur la copie `agent-aec019dfb0c256867` (HEAD `d97cf4b`, travail non commité). Contrôle par lecture du diff, rejeu de `run.sh` et mutations de mon cru (copie dans le dossier temporaire de session, jamais dans la copie contrôlée).

### L1. Commandes rejouées

- `bash tools/check/run.sh` : **code 0**, « toutes les vérifications passent » (StyLua, Selene, `check_source`, Rojo build compris). Lune **518 réussis, 0 échec**, conforme au chiffre annoncé par AG-04.
- Le diff des tests ne retire qu'une ligne : la signature de la doublure `newCounter` de `FighterPins`, remplacée par une version à options. Aucune assertion retirée ni modifiée : **aucun test affaibli**.

### L2. Contrôle par point de la consigne

| Point | Constat par lecture | Cas | Résultat |
|---|---|---|---|
| N-01 Grappin | `pullDestination(origin = d.origin, aim, from = candidate.position)` : destination à `PullEndDistance` du point figé, sondée de la victime jusqu'à `to + HurtboxBodyRadius`, arrêt à une demi-largeur de corps. `casterPos` n'est plus lu. | P1, traction contre un obstacle forcé | PASSÉ |
| N-01 Poing Colosse | `front` depuis `cast.origin`, puis `aimPoint(cast.origin, d.dir, front, VictimEndOffsetForward)` : coupe au mur, recule de `AimWallMargin` (1,5 ≥ `HurtboxBodyRadius` 1), pose au sol | P2, P2b | PASSÉ |
| AN-09 | `d.target` posé avant le premier `setCinematic(true)` | AN-09 | PASSÉ |
| N-02 (b) | jauge posée avant l'`applyHit` final ; branche « cible partie » consomme aussi la jauge | N-02 (b) | PASSÉ ; branche « cible partie » non couverte (voir M-B) |
| N-03 | garde `cast.done` dans `pin`, `evaluateUlt` (capture, cible secondaire), `GrabLine` (saisie, coup de tête), `startCinematic` | N-03 (5 scénarios) | PASSÉ |
| N-04 | `PinCounter.normalize` appliqué à `acquire`, `release`, `isPinned`, `count`, `refresh`, `clear` ; `Pin` convertit un `Model` de joueur par `GetPlayerFromCharacter` ; `apply` renvoie un booléen, `refresh` le relaie | 2 tests de logique, 1 contrôle statique | PASSÉ |

Compatibilité T-011 (contrat 3) : la clé `Player` passe inchangée par `normalize` (seul un `Model` est converti), les signatures `acquire`, `release`, `isPinned`, `count`, `refresh`, `clear` sont inchangées ; `refresh` ne renvoie plus `true` à tort sans racine, ce que le §9.9 demandait. **Compatible.**

### L3. Recherche d'un cas sans triche (N-01)

Cas examinés par lecture :
- Grappin, mur entre le lanceur et le point de destination : la sonde part de la victime, donc la victime s'arrête du côté où elle se trouve. Pas de franchissement.
- Grappin, mur à moins d'une demi-largeur de la victime : `math.max(0, ...)` la laisse sur place, sans traversée.
- Poing Colosse, mur plus proche que `AimWallMargin` : victime posée au point figé, jamais derrière le mur. Dérive du lanceur de 40 studs : la pose ne dépend plus de `casterPos` (sauf pour l'existence du lanceur, qui n'agit que sur la condition d'entrée de la branche).
- Poing Colosse, lanceur absent (`casterPos` nil) : branche cône sautée, `place = d.center` (nil pour un cône), victime non déplacée. Pas de pose derrière un mur.

**Aucun cas sans triche trouvé où une victime est posée derrière un mur ou dans un obstacle.** Limite : la sonde de traction suppose la ligne droite `from` vers `to` ; le pas intermédiaire (`lerp`) suit ce même segment, donc couvert. Pas de test en jeu (Studio), donc pas de preuve sur la géométrie réelle des obstacles (même réserve que S-03).

### L4. Mutations de mon cru (suite Lune complète, témoin de la copie = 1 échec hors sujet : fichier d'ajouts d'Effects absent de ma copie réduite ; un échec de plus = mutation tuée)

| ID | Mutation | Résultat |
|---|---|---|
| X1 | Grappin : sonde sans marge `+ clearance` (longueur du segment sondé = `dist`) | **SURVIVANTE** |
| X2 | Poing Colosse : `aimPoint` depuis `casterPos` au lieu de `cast.origin` | tuée |
| X3 | Grappin : garde `cast.done` retirée après le coup de tête | tuée |
| X4 | `refresh` renvoie toujours `true` | tuée |
| X5 | Grappin : sonde partant de `origin` au lieu de `from` | tuée |
| X6 | `endCinematic` : consommation de la jauge retirée dans la branche « cible partie » | **SURVIVANTE** |

Rappel : AG-04 annonce 30 mutations sur 30 détectées ; je ne les ai pas rejouées une à une, 6 mutations indépendantes jouées par moi (4 tuées, 2 survivantes). Les deux survivantes :

- **M-A (X1, mineur)** : un obstacle situé entre `dist` et `dist + HurtboxBodyRadius` après la destination n'est pas détecté par les tests ; sans la marge dans la sonde, la victime est posée à moins d'un rayon de corps de l'obstacle, sans le traverser. Aucune traversée de mur : l'effet est un chevauchement possible du corps et d'un obstacle très proche de `to`. À couvrir par un test à obstacle forcé juste après `to`.
- **M-B (X6, mineur)** : la branche « cible partie » de `endCinematic` (ajoutée par N-02 (b) pour garder la consommation de jauge quand la cible a disparu) n'a aucun test. Comportement identique à l'ancien, mais non protégé.

### L5. Anomalies

| ID | Gravité | Description | Preuve |
|---|---|---|---|
| AN-11 | mineur | Sonde de traction du Grappin non verrouillée sur la marge (M-A) : mutation X1 survit | ci-dessus |
| AN-12 | mineur | Branche « cible partie » de `endCinematic` sans test (M-B) : mutation X6 survit | ci-dessus |

Maintenus, hors périmètre (non rejoués) : N-02 (a), N-05, AN-07, AN-08, AN-10, E-5 (lot 3 ou T-011). Rappel signalé par AG-04, à confirmer par AG-02 : `UltDamageGivesCasterGauge` a désormais un effet s'il passe à `true`.

### L6. Bilan

- Cas passés : 6 points de la consigne sur 6 (N-01 Grappin, N-01 Poing Colosse, AN-09, N-02 (b), N-03, N-04), `run.sh` code 0, 518/518.
- Cas échoués : 0. Bugs ouverts : 0 bloquant, 0 critique, 0 majeur, 2 mineurs nouveaux (AN-11, AN-12).
- NON TESTÉS : `Pin.apply` et `SetNetworkOwner` en jeu (S-03), `GetPlayerFromCharacter` ailleurs que par contrôle statique, géométrie réelle des obstacles pour N-01 (Studio), relecture AG-10 de N-01 (faite en parallèle par AG-10, hors de ce rapport), mutations d'AG-04 non rejouées une à une.
- Avis proposé : **prêt pour validation du lot 2 bis par AG-00**, sous réserve de la relecture AG-10 de N-01, du scénario Studio du propriétaire (S-03, critère 7) et de la décision d'AG-00 sur AN-11 et AN-12 (correctifs conseillés, non bloquants).
