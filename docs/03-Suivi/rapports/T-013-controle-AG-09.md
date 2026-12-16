# T-013 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-013 « Meshes Blender de l'Alpha et pipeline Blender » (`docs/03-Suivi/taches/T-013.md`) |
| Livrable contrôlé | `tools/blender/*` (module commun, `ub_fist.py`, 7 scripts), `assets/export/mesh/` (7 FBX), `assets/source/mesh/` (.blend, mesures, aperçus), `assets/manifest.json` (+8 entrées), `docs/03-Suivi/rapports/T-013-preuves.md` (AG-13, 16/12/2026) |
| Exigences | FON-CHR-002, FON-CHR-003, FON-HUB-002, FON-PVP-001 ; plan accéléré §5.2 ; limites `tools/check/asset_limits.json` ; alpha-assets.md §0 |
| Contrôleur | AG-09 (n'a pas participé à la production) |
| Date du contrôle | 16/12/2026 |
| Blender | 4.5 (`C:\Program Files\Blender Foundation\Blender 4.5\blender.exe`) |
| Méthode | Les scripts écrivent dans `ROOT/assets/...` avec `ROOT` déduit de leur emplacement. Pour ne rien écraser, `tools/blender` a été copié dans un faux dépôt du répertoire temporaire de session, et les 7 scripts y ont été lancés en `blender -b -P`. Le comptage des triangles et des dimensions a été refait par un script AG-09 qui réimporte les FBX (originaux et rejoués) |
| Fichiers modifiés | Ce rapport uniquement (création). Aucun livrable modifié |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 9 (CT-01 à CT-09) |
| Cas échoués | 0 |
| Cas non testés | 1 (CT-10 : import et échelle réelle dans Studio) |
| Anomalies ouvertes | 0 bloquante, 0 critique, 0 majeure, 2 mineures (AN-01, AN-02) ; 2 observations |

**Verdict proposé à AG-00 : prêt pour validation.** Les 4 critères mesurables de la fiche sont satisfaits sur des preuves refaites.

## 2. Critères de la fiche

| # | Critère | Résultat |
|---|---|---|
| 1 | Rejeu sans erreur, triangles identiques | **PASSÉ** (CT-01, CT-02) |
| 2 | `validate_assets.py` passe | **PASSÉ** (CT-03) |
| 3 | Limites triangles et dimensions | **PASSÉ** (CT-04) |
| 4 | Un aperçu PNG par mesh | **PASSÉ** (CT-05) |

## 3. Cas de test et preuves

| ID | Objet | Exigence ou critère | Résultat |
|---|---|---|---|
| CT-01 | Rejeu des 7 scripts en `-b -P` (copie hors dépôt) : code de sortie, Traceback, triangles | Critère 1 | PASSÉ |
| CT-02 | Triangles et dimensions des FBX originaux contre FBX rejoués (réimport Blender) | Critère 1 | PASSÉ |
| CT-03 | `validate_assets.py` et tests `tools/check` | Critère 2 | PASSÉ |
| CT-04 | Limites `asset_limits.json` et §0 de alpha-assets.md | Critère 3 | PASSÉ |
| CT-05 | Aperçu PNG par mesh | Critère 4 | PASSÉ |
| CT-06 | Convention de nommage `UB_Mesh_<Nom>_<Variante>` | plan §5.2 | PASSÉ |
| CT-07 | Entrée `UB_Mesh_Placeholder_Default` | validate_assets, plan §5.2 | PASSÉ (à confirmer par AG-00) |
| CT-08 | Écart : mannequin 5,15 studs | fiche (~5,4) | PASSÉ avec observation OBS-01 |
| CT-09 | Écart : poings plus longs que larges en Z | alpha-assets.md l. 112 (PH-M Ball de 1,2) | PASSÉ avec observation OBS-02 |
| CT-10 | Import Studio, échelle réelle, MeshId | FON-CHR-002/003 | **NON TESTÉ** (hors périmètre : revient à AG-15) |

### CT-01 : rejeu

| Script | Code de sortie | Traceback | Triangles rejoués |
|---|---|---|---|
| ub_mesh_dueldisc_default.py | 0 | 0 | 960 |
| ub_mesh_trainingdummy_default.py | 0 | 0 | 656 |
| ub_mesh_rubberbrawlerfist_default.py | 0 | 0 | 568 |
| ub_mesh_commoncrater_default.py | 0 | 0 | 504 |
| ub_mesh_rubberbrawlerarm_stretch.py | 0 | 0 | 288 |
| ub_mesh_rubberbrawlerarm_colossus.py | 0 | 0 | 1728 |
| ub_mesh_rubberbrawlerbeanie_default.py | 0 | 0 | 420 |

Les 7 scripts (et non 2 seulement) ont été rejoués une fois chacun. Les triangles correspondent à ceux du manifeste. Les `git status` avant et après n'ont montré aucun changement de `assets/` ni de `tools/` causé par ce contrôle.

### CT-02 : comparaison des FBX

Réimport Blender (axes permutés à l'import : Y du fichier = Z Blender). Triangles et dimensions identiques entre original et rejeu sur les 7 meshes :

| Mesh | Triangles | Dimensions (X, Y fichier, Z fichier) |
|---|---|---|
| CommonCrater_Default | 504 | 20,0 × 1,95 × 20,0 |
| DuelDisc_Default | 960 | 12,0 × 0,42 × 12,0 |
| RubberBrawlerArm_Colossus | 1728 | 6,0 × 7,98 × 6,0 |
| RubberBrawlerArm_Stretch | 288 | 1,0 × 4,0 × 1,0 |
| RubberBrawlerBeanie_Default | 420 | 1,48 × 1,09 × 1,48 |
| RubberBrawlerFist_Default | 568 | 1,2 × 1,2 × 1,589 |
| TrainingDummy_Default | 656 | 3,8 × 5,15 × 3,2 |

Les octets des FBX diffèrent légèrement (fist 29 900 contre 29 916, dummy 33 212 contre 32 956 ; crater et disque identiques en taille). Les FBX embarquent des métadonnées (horodatage, chemins), la géométrie est identique : écart non retenu. Les hachages bit à bit ne sont donc pas un critère valable.

### CT-03

`python -I tools/check/validate_assets.py` : « manifeste valide (9 entrée(s)) », code 0 (9 = 8 meshes dont le placeholder + 1 image). Tests unitaires `tools/check` : 19 tests, OK. `gen_assets` : Assets.luau à jour.

### CT-04

Limites : 10 000 triangles, 512 studs. Maximum constaté : 1728 triangles, 20 studs. La limite proposée de 2 000 triangles (alpha-assets.md §0) est aussi respectée.

### CT-05 et CT-06

7 PNG de 512 × 512 dans `assets/source/mesh/previews/`, un par mesh. L'aperçu du poing a été relu visuellement : forme lisible, manchette et quatre phalanges. Les aperçus sont gris uniforme (Workbench, couleurs du matériau non montrées), sans conséquence. Les 7 FBX, 7 .blend et 7 PNG respectent `^UB_Mesh_[A-Z]…_[A-Z]…$`, sans espace ni accent, et le nom du fichier égale l'id du manifeste.

### CT-07 : `UB_Mesh_Placeholder_Default`

Entrée `type: mesh`, `fichier: null`, `statut: placeholder`, `roblox_asset_id: null`, `placeholder: null`, agent AG-13, tâche T-013, licence « Sans objet (primitive Roblox) ». Les 7 meshes réels y renvoient via `placeholder`, comme l'exige `validate_assets.py` pour un asset non publié ; sans elle le manifeste est invalide. Les entrées existantes (`UB_Image_Placeholder_Default`) sont intactes. Les 7 entrées de mesh ont `source: blender`, `statut: exporte`, `roblox_asset_id: null`, script, triangles et dimensions conformes à CT-02. Ajout seulement, conforme à la fiche ; la nécessité de cette entrée reste à confirmer par AG-00, comme AG-13 le demande.

### CT-08 et CT-09 : écarts signalés

- Mannequin : hauteur 5,15 = tête à 4,5 + rayon 0,65 (lu dans le script), cohérente avec le résultat mesuré. La docstring du script annonce encore « ~5,4 studs » : incohérence de commentaire, aucun impact sur le livrable.
- Poings : Z 1,589 contre 1,2 en X et Y. La cause est la manchette de bandage (`ub_fist.py`, poignet en y = -rayon) ; la paume est de rayon 0,6, soit un diamètre de 1,2 égal au PH-M Ball de 1,2 stud. Écart voulu, fidèle au design (poing bandé détaché) ; il est à regarder en Studio. Même mesure sur l'original et le rejeu.

## 4. Anomalies et observations

| ID | Gravité | Constat | Preuve |
|---|---|---|---|
| AN-01 | mineur | Des fichiers de sauvegarde `*.blend1` (7) sont présents dans `assets/source/mesh/`. Ils ne sont pas des livrables et sont absents de la règle du `.gitignore` (aucune ligne `.blend1`) ; risque de commit parasite | `ls assets/source/mesh` ; `grep .gitignore` sans correspondance |
| AN-02 | mineur | Les scripts ne permettent pas de rediriger la sortie (`SOURCE_DIR`, `EXPORT_DIR` fixes). Un rejeu écrase les livrables ; le contrôle a dû passer par une copie du dépôt | `ub_blender.py` l. 25-27 |
| OBS-01 | information | Docstring du mannequin : « ~5,4 studs » contre 5,15 réel | `ub_mesh_trainingdummy_default.py` l. 1 |
| OBS-02 | information | Poings : longueur Z 1,589 pour un diamètre de 1,2, à valider au placement dans Studio par AG-15 | CT-09 |

Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 2, information 2.

## 5. Limites du contrôle

- Pas d'import dans Studio ni de test d'échelle réelle ou de MeshId (CT-10 non testé, jamais compté comme passé).
- Le style visuel (D-12) a été vu sur un seul aperçu (le poing) ; les 6 autres ne sont pas jugés.
- Les hachages bit à bit des FBX ne sont pas comparables ; l'identité est établie sur la géométrie réimportée.

## 6. Verdict proposé

**Prêt pour validation** par AG-00. Corrections optionnelles pour AG-13 : AN-01 (règle `.gitignore` pour `*.blend1`, hors périmètre de la fiche, à confirmer), AN-02 (variable ou argument de sortie), OBS-01 (docstring). Le statut ACCEPTÉ revient à AG-00 ; l'import Studio reste à faire par AG-15.

```
Agent : AG-09
Tâche : T-013 (exigences : FON-CHR-002, FON-CHR-003, FON-HUB-002, FON-PVP-001 ; plan §5.2)
Fichiers modifiés : docs/03-Suivi/rapports/T-013-controle-AG-09.md (création)
Tests exécutés et résultat : 10 cas ; 9 passés, 0 échoué, 1 non testé (import Studio) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 2 mineures
Preuves : ce rapport (sections 3 et 4) ; 7 rejeux blender -b -P sur copie hors dépôt, réimport des 14 FBX, validate_assets.py, 19 tests tools/check
Statut proposé : prêt pour validation
Risques / points ouverts : AN-01, AN-02 ; poings longs à valider en Studio (OBS-02) ; entrée UB_Mesh_Placeholder_Default à confirmer par AG-00
Prochaine action : AG-00 valide ; AG-15 importe dans Studio et vérifie l'échelle
```
