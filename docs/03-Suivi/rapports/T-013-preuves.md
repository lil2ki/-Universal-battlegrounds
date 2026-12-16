# T-013 : preuves (AG-13)

| Champ | Valeur |
|---|---|
| Tâche | T-013 |
| Statut | NON TESTÉ, prêt pour contrôle AG-09 / validation AG-00 |
| Blender | 4.5.10 LTS (`C:\Program Files\Blender Foundation\Blender 4.5\blender.exe`, absent du PATH) |
| Date | 16/12/2026 |

## Méthode

Chaque script a été lancé deux fois de suite : `blender -b -P tools/blender/<script>.py`. Code de sortie 0 aux 14 lancers, aucun Traceback. Les triangles sont identiques entre les deux passes (géométrie déterministe, graine fixe pour le cratère). Module commun : `tools/blender/ub_blender.py` (1 unité = 1 stud, FBX Y haut / Z avant, échelle FBX Unit Scale, sans leaf bones, un objet par fichier, UV, aperçu Workbench). Le poing est partagé via `tools/blender/ub_fist.py`.

## Résultats

| Mesh | Script | Triangles (passe 1 / 2) | Dimensions X, Y, Z (studs) | Priorité |
|---|---|---|---|---|
| UB_Mesh_RubberBrawlerArm_Stretch | ub_mesh_rubberbrawlerarm_stretch.py | 288 / 288 | 1,0 × 1,0 × 4,0 | P1 |
| UB_Mesh_RubberBrawlerFist_Default | ub_mesh_rubberbrawlerfist_default.py | 568 / 568 | 1,2 × 1,2 × 1,589 | P1 |
| UB_Mesh_RubberBrawlerArm_Colossus | ub_mesh_rubberbrawlerarm_colossus.py | 1728 / 1728 | 6,0 × 6,0 × 7,98 | P2 |
| UB_Mesh_RubberBrawlerBeanie_Default | ub_mesh_rubberbrawlerbeanie_default.py | 420 / 420 | 1,48 × 1,09 × 1,48 | P2 |
| UB_Mesh_CommonCrater_Default | ub_mesh_commoncrater_default.py | 504 / 504 | 20,0 × 1,95 × 20,0 | P2 |
| UB_Mesh_TrainingDummy_Default | ub_mesh_trainingdummy_default.py | 656 / 656 | 3,8 × 5,15 × 3,2 | fiche |
| UB_Mesh_DuelDisc_Default | ub_mesh_dueldisc_default.py | 960 / 960 | 12,0 × 0,42 × 12,0 | fiche |

Sorties : FBX dans `assets/export/mesh/`, `.blend` dans `assets/source/mesh/`, mesures JSON dans `assets/source/mesh/measures/`, aperçus PNG 512 px dans `assets/source/mesh/previews/` (un par mesh, 7 sur 7).

## Critères

| # | Critère | Résultat |
|---|---|---|
| 1 | Rejeu sans erreur, triangles identiques | OK (7 scripts × 2, tableau ci-dessus) |
| 2 | `python tools/check/validate_assets.py` | OK : « manifeste valide (9 entrée(s)) » ; tests unitaires du pipeline : OK |
| 3 | Limites `asset_limits.json` (≤ 10 000 triangles, ≤ 512 studs) | OK : maximum 1728 triangles, 20 studs ; la limite proposée de 2 000 triangles de alpha-assets.md §0 est aussi respectée |
| 4 | Un aperçu PNG par mesh | OK (7 sur 7 ; aperçu du mannequin relu visuellement) |

## Manifeste

8 entrées ajoutées (aucune modification des existantes) : les 7 meshes (`source: blender`, statut `exporte`, `roblox_asset_id: null`, script, triangles, dimensions) et `UB_Mesh_Placeholder_Default` (statut `placeholder`, sans fichier, primitive Roblox PH-M). Cette dernière entrée n'était pas listée par la fiche ; `validate_assets.py` exige qu'un asset non publié désigne un placeholder du même type, donc elle est nécessaire. À confirmer par AG-00.

## Points d'attention

- Blender n'est pas dans le PATH : les commandes utilisent le chemin complet de l'exécutable.
- Dimensions des poings : la longueur Z dépasse le diamètre (manchette de poignet comprise), à vérifier par AG-15 au placement dans Studio.
- Le mannequin mesure 5,15 studs de haut (la fiche disait ~5,4 pour le script).
- Rien n'a été importé dans Studio ni publié : l'intégration (échelle réelle, MeshId) revient à AG-15. Aucun fichier de `src/` modifié.
