# T-013 — Rapport d'intégration AG-15

| Champ | Valeur |
|---|---|
| Tâche | T-013 « Meshes Blender de l'Alpha et pipeline Blender » |
| Producteur | AG-13 (preuves : `T-013-preuves.md`) |
| Contrôle | AG-09, prêt pour validation, 2 mineures (`T-013-controle-AG-09.md`) |
| Intégrateur | AG-15 |
| Date | 16/12/2026 |
| Branche | `dev` (aucun push) |

## 1. Fichiers intégrés

**T-013 :**

- `tools/blender/ub_blender.py`, `ub_fist.py` et 7 scripts `ub_mesh_*.py` (sans `__pycache__`, désormais ignoré) ;
- `assets/export/mesh/` : 7 FBX ;
- `assets/source/mesh/` : 7 `.blend`, 7 mesures JSON (`measures/`), 7 aperçus PNG (`previews/`) ;
- `assets/manifest.json` (8 entrées T-013 : 7 meshes et `UB_Mesh_Placeholder_Default`) ;
- `docs/03-Suivi/taches/T-013.md`, `T-013-preuves.md`, `T-013-controle-AG-09.md`, ce rapport.

**Socle T-005 commité ici, car T-013 en dépend et il n'était pas encore dans git :**

- `.gitignore` (lignes T-005 : `tools/bin/`, `build/`, `roblox.yml`, `__pycache__/`, plus la ligne `*.blend1` ajoutée pour T-013) ;
- `assets/manifest.json` (schéma et entrée `UB_Image_Placeholder_Default` de T-005), `assets/README.md`, `assets/fal-budget.json` ;
- `tools/check/validate_assets.py`, `asset_limits.json`, `gen_assets.py`, `test_validate_assets.py`.

Non commités (hors périmètre) : `tools/check/run.sh`, `tools/check/check_source.py`, `src/**` (dont `src/shared/Assets.luau`), `tests/**`, `default.project.json`, outillage Rojo, etc. Ils restent à intégrer avec T-005 et les tâches de code (T-008, T-009, T-011, T-012).

## 2. Corrections d'intégration

| Réf. | Correction | Fichier |
|---|---|---|
| AN-01 | Règle `*.blend1` ajoutée ; 7 fichiers `*.blend1` supprimés de `assets/source/mesh/` (sauvegardes automatiques Blender) | `.gitignore` |
| AN-02 | Variable d'environnement `UB_BLENDER_OUT` : si elle est définie, les sorties vont dans `<UB_BLENDER_OUT>/assets/source/mesh` et `<UB_BLENDER_OUT>/assets/export/mesh` ; sinon, repli sur la racine du dépôt (comportement inchangé). Docstring du module mise à jour | `tools/blender/ub_blender.py` |
| OBS-01 | Docstring : « 5,15 studs de haut : tête à 4,5 + rayon 0,65 » au lieu de « ~5,4 » | `tools/blender/ub_mesh_trainingdummy_default.py` |

Vérification de AN-02 : `UB_BLENDER_OUT=<scratchpad>/ubout blender -b -P tools/blender/ub_mesh_trainingdummy_default.py` produit `[UB] UB_Mesh_TrainingDummy_Default : 656 triangles, dimensions [3.8, 5.15, 3.2] studs`. Les fichiers (FBX, .blend, mesure, aperçu) sont créés dans le dossier externe. Les MD5 des 7 FBX du dépôt sont identiques avant et après.

## 3. Vérifications

| Vérification | Résultat |
|---|---|
| Fichiers touchés et fiche | Conformes. AG-13 n'a écrit que dans ses chemins autorisés. Le manifeste ne reçoit que des ajouts |
| Nommage et emplacement | `UB_Mesh_<Nom>_<Variante>` ; le nom de fichier est égal à l'id ; `source/` et `export/` respectés |
| Licence et traçabilité | 7 meshes : « Création originale (script Blender, CTR-PI-01) », script référencé, `roblox_asset_id: null`, placeholder `UB_Mesh_Placeholder_Default` |
| Limites | Maximum 1 728 triangles (limite 10 000), 20 studs (limite 512) |
| `python -I tools/check/validate_assets.py` | `manifeste valide (9 entrée(s))`, code 0 |
| `python -I tools/check/gen_assets.py --check` | `Assets.luau à jour`, code 0. La génération n'a pas modifié `src/shared/Assets.luau` (contrôlé avec `cmp` avant et après) : rien à commiter côté `src/` |
| `python -m unittest test_validate_assets` (dans `tools/check`) | 19 tests, OK |
| `bash tools/check/run.sh` (arbre de travail complet, y compris le code en cours des autres tâches) | `run.sh : toutes les vérifications passent` (Lune : 98 réussis, 0 échec ; Rojo build OK) |
| `rbxassetid://` en dur | Aucun dans T-013 (Python et assets uniquement) |

## 4. IDs d'assets

Aucun. Les 7 meshes sont `statut: exporte`, `roblox_asset_id: null`. En jeu, `Assets.get` renvoie le contenu du placeholder (chaîne vide, primitive Roblox) jusqu'à la publication.

## 5. Reste à faire : import dans Studio (CT-10, non testé)

AG-09 n'a pas testé cette étape, et elle ne compte pas comme passée. Elle demande Roblox Studio et le compte du propriétaire.

### Procédure pour le propriétaire

1. Ouvrir le place de test dans Studio. Onglet **Accueil**, **Importer 3D** (*Import 3D*). Sélectionner un FBX de `assets/export/mesh/`.
2. Dans la fenêtre d'import : un seul MeshPart par fichier, **sans** mise à l'échelle automatique. Les fichiers sont exportés en 1 unité = 1 stud, Up = Y, Forward = Z (`ub_blender.py`, `CONVENTIONS`). Ne pas cocher d'options de rig ni d'animation.
3. Après l'import, sélectionner le MeshPart et comparer sa `Size` aux valeurs du manifeste (tolérance 0,05 stud) :

| Asset | Size attendue (X, Y, Z) | Points à regarder |
|---|---|---|
| UB_Mesh_TrainingDummy_Default | 3,8 × 5,15 × 3,2 | Hauteur 5,15 sur Y. La cible de la poitrine doit être du côté avant du modèle |
| UB_Mesh_DuelDisc_Default | 12,0 × 0,42 × 12,0 | Posé à plat |
| UB_Mesh_CommonCrater_Default | 20,0 × 1,95 × 20,0 | Posé à plat |
| UB_Mesh_RubberBrawlerFist_Default | 1,2 × 1,2 × 1,589 | OBS-02 : poing plus long que large sur Z (à cause de la manchette). Le comparer à la sphère PH-M Ball de 1,2 et accepter ou demander une reprise à AG-13 |
| UB_Mesh_RubberBrawlerArm_Stretch | 1,0 × 1,0 × 4,0 | Longueur sur **Z** (le bras s'étire en changeant `Size.Z`). Si la longueur arrive sur Y, l'orientation est à corriger avant le branchement du code |
| UB_Mesh_RubberBrawlerArm_Colossus | 6,0 × 6,0 × 7,98 | Longueur sur Z, comme le bras étiré |
| UB_Mesh_RubberBrawlerBeanie_Default | 1,48 × 1,09 × 1,48 | Taille par rapport à la tête de l'avatar R15 |

   Remarque : le tableau CT-02 d'AG-09 donne la longueur des bras dans la colonne du milieu (réimport dans Blender, axes permutés), alors que le manifeste et les mesures du script la placent sur Z. Studio tranchera.
4. Si une taille ou une orientation est fausse, ne rien corriger à la main dans Studio. Noter l'écart, la capture et l'asset. AG-15 renvoie le tout à AG-13, qui corrige le script et réexporte.
5. Si tout est conforme : publier chaque mesh (clic droit, **Enregistrer sur Roblox**, ou téléversement via le Gestionnaire de ressources). Relever le **MeshId** numérique (`rbxassetid://<n>`).
6. Transmettre les IDs à AG-15. AG-15 renseigne `roblox_asset_id` et passe `statut` à `publie` dans `assets/manifest.json`, puis relance `bash tools/check/run.sh`, qui régénère `src/shared/Assets.luau`. Le code ne doit jamais contenir l'ID en dur.
7. Faire une capture de chaque mesh importé à côté d'un avatar R15 (preuve d'échelle). AG-15 l'ajoute à ce rapport.

## 6. Points ouverts

- CT-10 (import Studio, échelle réelle, MeshId) : procédure ci-dessus, à faire par le propriétaire avec AG-15.
- OBS-02 : poings longs sur Z, décision visuelle en Studio.
- Orientation des bras (Z ou Y) à confirmer en Studio (voir §5, étape 3).
- `UB_Mesh_Placeholder_Default` : son existence est à confirmer par AG-00 (CT-07).
- Le socle T-005 n'est commité qu'en partie (pipeline d'assets). `run.sh`, `check_source.py`, `src/`, `tests/` et la configuration Rojo restent hors git.
- Les FBX ne sont pas reproductibles bit à bit (métadonnées), seulement en géométrie. Il faut comparer les triangles et les dimensions, pas les hachages.
- Suggestion à AG-13 (non appliquée) : désactiver les versions de sauvegarde de Blender (`preferences.filepaths.save_version = 0`) dans `ub_blender.py` pour ne plus produire de `*.blend1`.

```
Agent : AG-15
Tâche : T-013 (exigences : FON-CHR-002, FON-CHR-003, FON-HUB-002, FON-PVP-001 ; plan accéléré §5.2)
Fichiers modifiés : .gitignore, tools/blender/ub_blender.py, tools/blender/ub_mesh_trainingdummy_default.py, docs/03-Suivi/taches/T-013.md (historique), docs/03-Suivi/rapports/T-013-integration.md ; suppression des 7 *.blend1
Tests exécutés et résultat : validate_assets OK (9 entrées) ; gen_assets --check à jour ; 19 tests tools/check OK ; run.sh complet vert ; rejeu Blender avec UB_BLENDER_OUT OK, FBX du dépôt inchangés
Preuves : ce rapport §2 et §3 ; T-013-controle-AG-09.md
Statut proposé : intégré, prêt pour validation (AG-00)
Risques / points ouverts : import Studio non fait (CT-10) ; OBS-02 ; orientation des bras ; placeholder mesh à confirmer ; socle T-005 partiellement commité
Prochaine action : AG-00 valide ; le propriétaire importe dans Studio selon le §5 ; AG-15 reporte les MeshId dans le manifeste
```
