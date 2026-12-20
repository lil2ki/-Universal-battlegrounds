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
