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
