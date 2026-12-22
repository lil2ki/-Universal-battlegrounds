# T-014 — Contrôle indépendant (AG-09, 18/12/2026)

Périmètre : animations R6 de l'Alpha (AG-05). Aucun livrable modifié. Le rejeu Blender s'est fait dans une copie temporaire hors dépôt.

## Cas exécutés

| # | Cas | Exigence | Résultat |
|---|---|---|---|
| C1 | Couverture : les 53 `UB_Anim_*` de alpha-assets.md (lignes groupées développées) sont dans les ajouts, aucun manquant, aucun hors liste, plus `UB_Anim_Placeholder_Default` (54 entrées) | FON-CHR-001, FON-ULT-001 | PASSÉ |
| C2 | P1 : 36/36 au statut `exporte`, fichier FBX présent | critère 2 | PASSÉ |
| C3 | P2 : 15 `exporte`, 2 caméras `a_produire` avec placeholder PH-A | critère 2 | PASSÉ (voir A-01) |
| C4 | 51 FBX sur disque = 51 entrées avec fichier ; aucun orphelin | ENF-MNT-005 | PASSÉ |
| C5 | Fusion en mémoire manifeste + 54 ajouts, `validate_manifest` : 0 erreur, 0 collision d'id, `assets/manifest.json` non écrit | critère 1 | PASSÉ |
| C6 | Durées : réimport de chacun des 51 FBX (Blender 4.5) : durée relue égale à `duree_s` du manifeste (écart ≤ 1/60 s), 6 os, 60 FPS partout | critère 3, ENF-VIS-002 | PASSÉ (51/51) |
| C7 | Durées des FBX = durées de config : M1 21 f, Heavy 60, dashes 21/18/15 et 21/18/13, capacités, ultimes 36/48/150, spawn/mort 90, WakeUp 0,4 s, HitReact 0,45 s (HitStun), GuardBreak 1,5 s, victoire 300 f, tous cohérents avec alpha-assets.md et alpha-config.md | critère 3 | PASSÉ |
| C8 | Reproductibilité : `blender -b -P ub_anim_build.py -- --only ...` rejoué sur 4 animations (M1_Hit1, WakeUp, MvpVictoryPose, Implosion_Caster) : durées relues identiques, tailles de FBX identiques à l'octet aux livrés | reproductibilité | PASSÉ |
| C9 | Lecteur : repli PH-A (id absent, contenu vide, Animator absent, chargement refusé), durée conservée, marqueurs, arrêt propre, hit-stop, clip réel | critère 4 | PASSÉ, 12/12 tests Anim ; suite complète Lune : 360 réussis, 0 échec |
| C10 | StyLua `--check` et Selene sur `src/client/Animation` et `tests/Anim.spec.luau` : 0 erreur, 0 avertissement | qualité | PASSÉ |
| C11 | `check_source.py` : 89 fichiers conformes, aucun `rbxassetid://` ni nombre en dur | critère 5 | PASSÉ |
| C12 | CTR-PI-02 : origine, outil et licence renseignés dans chaque entrée | critère 6 | PASSÉ (déclaratif) |
| C13 | Rendu visuel, import par l'Animation Importer, ressenti | FON-CHR-001 | NON TESTÉ (agents sans vue, import = propriétaire) |
| C14 | Orbite de caméra scriptée de repli | alpha-assets.md | NON TESTÉ (hors périmètre T-014, à vérifier côté intégration) |

Note : `bash tools/check/run.sh` n'a pas été relancé dans son ensemble ; les trois outils ont été lancés directement sur le périmètre T-014. La suite Lune complète passe aujourd'hui (360/0), donc l'échec `FighterKits` signalé dans les preuves n'est plus présent à l'instant du contrôle.

## Anomalies

| ID | Gravité | Description | Recommandation |
|---|---|---|---|
| A-01 | Mineur | Les 2 caméras P2 sont `a_produire` sans FBX. Acceptable : alpha-assets.md prévoit pour elles « caméra en orbite lente scriptée » ; une trajectoire de caméra n'est pas une animation de rig R6 ; elles sont P2 ; le critère 2 autorise `a_produire` + placeholder. Réserve : l'orbite scriptée n'appartient à aucune tâche identifiée dans T-014. | AG-00 : vérifier que T-009 (ou T-011) porte l'orbite scriptée. |
| A-02 | Mineur | Le lecteur transmet `fadeTime` tel quel (défaut Roblox 0,1 s) sans borne : ENF-VIS-002 (transitions ≤ 0,1 s) repose sur l'appelant. | Borner ou documenter dans l'API ; sans effet bloquant. |
| A-03 | Mineur | Les marqueurs ne sont pas dans les FBX (dans `mesures.marqueurs_frames`). Le chemin « clip réel » ne les relaie donc que si l'import Studio les recrée ; en pratique les VFX/sons passeront par le repli minuterie. | À trancher à l'import (AG-15/propriétaire). |
| A-04 | Mineur | Fusion dans `assets/manifest.json` et régénération de `Assets.luau` non faites (prévu AG-15). Tant que non fait, tous les ids sont en repli PH-A à l'exécution et `Assets.has` est faux. | Étape d'intégration par AG-15, puis relancer `validate_assets.py` sur le manifeste réel. |
| A-05 | Info | Poses non vues (pieds qui décollent possibles, réserve 3 de l'auteur) ; import FBX sur rig R6 non confirmé. | Revue du propriétaire en Studio. |

Aucun bug bloquant, critique ou majeur.

## Bilan

- Passés : 12. Échoués : 0. Non testés : 2 (C13, C14).
- Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 4, info 1.

## Verdict proposé

Prêt pour validation par AG-00, sous réserve de : fusion manifeste par AG-15 (A-04), revue visuelle et import Studio par le propriétaire (A-05), orbite de caméra attribuée à une tâche (A-01). Le contrôle ne vaut pas ACCEPTÉ ; la décision revient à AG-00.

---

# Contrôle de la reprise du 20/12/2026 (Poing Colosse à 42 f)

Contrôle AG-09 du 22/12/2026. Périmètre : `UB_Anim_RubberBrawlerColossusFist_Cast` 36 f -> 42 f (décision du propriétaire du 20/12/2026, HYP-T006-03, CdCF v0.2). Aucun fichier du dépôt modifié hors ce rapport. Le rejeu Blender (4.5.10) s'est fait dans une copie temporaire (`git archive HEAD`) hors dépôt.

## Cas exécutés

| # | Cas | Exigence | Résultat |
|---|---|---|---|
| D1 | Durée : catalogue `frames` 42, `FPS = 60` -> 0,70 s ; rejeu Blender : « 42 f, FBX relu 0.7000 s » ; mesures `duree_fbx_s` = `duree_s` = 0,7 | FON-ULT-001, FON-CHR-002 | PASSÉ |
| D2 | Marqueur `Impact` à la frame 42 = 0,70 s = `ColossusFist.Activation = 0.70` (alpha-config.md l. 396) ; hitbox évaluée à t = 0,70 (rubber-brawler.md §3) | FON-CHR-002, RG-CHR-08 | PASSÉ |
| D3 | `measures.json` (42 f, 0,7, Impact@42, boucle false, priorité Action, 72 348 o) = taille réelle du FBX sur disque (72 348 o) = entrée de remplacement `T-014-maj-PoingColosse-manifest.json` (id, fichier, source, agent, tache, statut `exporte`, placeholder PH-A, mesures 0,7 / 42 / 0,7 / Impact@42, chemins) | critère 1 | PASSÉ |
| D4 | L'entrée de remplacement ne change que les 4 champs de mesures par rapport à l'ancienne entrée de `T-014-manifest-ajouts.json` (qui reste à 36 f, 0,6 s : normal, à remplacer par AG-15) | ENF-MNT-005 | PASSÉ |
| D5 | `git diff beb1994 -- assets/ tools/anim/` : 3 fichiers seulement (le FBX Cast, `measures.json`, `ub_anim_catalog.py`) ; dans `measures.json` seule l'entrée Cast change (6 lignes) ; dans le catalogue seule l'entrée Cast change (poses 24 -> 28, 36 -> 42, marqueur, description). Aucune autre animation touchée, `assets/manifest.json` et `Assets.luau` inchangés | périmètre T-014 | PASSÉ |
| D6 | Reproductibilité : `blender -b -P ub_anim_build.py -- --only UB_Anim_RubberBrawlerColossusFist_Cast` rejoué : 42 f, 0,7000 s, mesures identiques, FBX de 72 348 octets (taille identique au livré). Octets non strictement identiques (1 356 octets diffèrent, de l'en-tête au corps), mais l'export est non déterministe en général : `UB_Anim_CommonWakeUp_Default` rejoué donne 1 347 octets différents pour la même taille. Équivalence contrôlée par la durée, le nombre de frames et la taille, pas par hash | reproductibilité | PASSÉ (réserve : pas de hash stable) |
| D7 | Cohérence amont : `rubber-brawler.md` §3 (activation 0,70, cinématique 0,70 à 3,20, échec 0,70-1,70) ; `Caster` (150 f = 2,5 s) inchangé et cohérent avec la cinématique de 2,5 s | FON-CHR-002 | PASSÉ |
| D8 | Réserves précédentes : R1 aucune animation `publie` (toutes `exporte`/`a_produire`) ; R2 orbite caméra : T-010 porte l'orbite (fiche, non re-vérifié dans le code) ; R3 `fadeTime` : inchangé, sous la responsabilité des appelants ; R4 marqueurs toujours hors FBX, relais à l'import ; R5 fusion manifeste toujours non faite (`assets/manifest.json` inchangé depuis `beb1994`) : la mise à jour Poing Colosse s'ajoute à ce que doit fusionner AG-15 | réserves R1-R5 | PASSÉ (toutes toujours suivies, toutes encore ouvertes) |
| D9 | Rendu visuel, import Animation Importer, ressenti de la charge à 0,7 s | FON-CHR-001 | NON TESTÉ (agents sans vue ; import par le propriétaire) |
| D10 | `bash tools/check/run.sh` complet et suite Lune | qualité | NON TESTÉ (non lancé : AG-04 modifie `src/` et `tests/` pour T-010 ; le diff de la reprise ne touche ni Luau ni tests, impact nul attendu) |

## Anomalies

| ID | Gravité | Description | Recommandation |
|---|---|---|---|
| B-01 | Mineur | `docs/05-Design/alpha-assets.md` l. 85 conserve la mention « export actuel 36 f, à reprendre » alors que l'export est désormais à 42 f. | AG-00/AG-02 : retirer la mention à la prochaine mise à jour du document. |
| B-02 | Mineur | Les entrées `T-014-manifest-ajouts.json` (36 f / 0,6 s) et `T-014-maj-PoingColosse-manifest.json` (42 f / 0,7 s) coexistent : risque de fusion de l'ancienne entrée si AG-15 oublie le remplacement. | AG-15 : appliquer d'abord les ajouts puis le remplacement, puis relancer `validate_assets.py` ; ou corriger l'entrée dans les ajouts. |
| B-03 | Info | Export FBX non déterministe (octets variables à taille égale) : pas de hash de référence stable pour la non-régression ; la vérification se fait par durée relue. | Aucune action. |

Aucun bug bloquant, critique ni majeur.

## Bilan

- Passés : 8 (D1 à D8). Échoués : 0. Non testés : 2 (D9, D10).
- Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 2, info 1.

## Verdict proposé

Reprise conforme : 42 f, 0,70 s, Impact@42 aligné sur `Activation = 0.70`, mesures et entrée de remplacement cohérentes avec le FBX, aucune autre animation modifiée. Prêt pour validation par AG-00, réserves R1 à R5 maintenues et D9/D10 non testés. Le contrôle ne vaut pas ACCEPTÉ.
