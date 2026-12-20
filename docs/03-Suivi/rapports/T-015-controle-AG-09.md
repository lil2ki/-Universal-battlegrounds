# T-015 — Contrôle indépendant AG-09 (VFX de l'Alpha)

| Champ | Valeur |
|---|---|
| Contrôleur | AG-09 (aucun livrable modifié) |
| Date | 18/12/2026 |
| Livreur | AG-06 |
| Contexte | fal.ai abandonné le 16/12/2026 : la dépendance « textures fal / budget » de la fiche est caduque, jugement sur génération locale |

## 1. Cas de test

| # | Cas (exigence) | Méthode | Résultat |
|---|---|---|---|
| CT-01 | Critère 1 : `bash tools/check/run.sh` code 0 | Rejoué le 18/12 | **ÉCHEC HORS PÉRIMÈTRE** : 2 étapes en échec = StyLua (`Fighters/Rules`, `Fighters/Runtime`, `Config/Fighters`, `FighterKits.spec`, `FighterRegistry.spec`) et 5 tests Lune `FighterKits` : tous T-010 (AG-04). Aucun fichier de T-015 en échec ; Selene OK (0 erreur, 0 avertissement), Rojo OK, validation manifeste OK, `check_source.py` OK |
| CT-02 | Critère 3, FON-CBT-*, ENF-ACC-002/004, ENF-VIS-005 : tests Lune Effects | `lune run tests/run.luau` | PASSÉ : 17/17 `Effects >` (ids manifeste -> module, repli PH-V, flashs, secousse ≤ 0,3 s hors ultime et désactivable, nettoyage, plafonds, couleurs, tailles alignées sur `Config.Fighters`) |
| CT-03 | Critère 2 : 45 effets, 19 P1 / 26 P2, module par effet | Comparaison `alpha-assets.md` (38 lignes, groupes éclatés) et ajouts JSON | PASSÉ : 45 ids `UB_Vfx_*` + placeholder + texture ; aucun id de `alpha-assets.md` absent ; les 7 ids « en plus » sont des éclatements de lignes groupées (Dash x3 / x4, VoidStep Appear, Implosion Release), cohérents avec la décision du 16/12 |
| CT-04 | Schéma du manifeste (ENF-MNT-005) | Fusion simulée des ajouts T-015, T-016, T-017 dans une copie temporaire (hors dépôt), `validate_assets.py --manifest` | PASSÉ : « manifeste valide (165 entrée(s)) » ; 47 entrées T-015, toutes `type: vfx`, `tache: T-015`, aucune collision avec les 9 entrées existantes (T-005, T-013) ni avec T-016/T-017 |
| CT-05 | Fichier et mesures de la texture | `assets/source/vfx/UB_Vfx_Particle_Soft.png` | PASSÉ : existe, PNG 128 x 128 = mesures déclarées (≤ 1024) |
| CT-06 | Reproductibilité du script | `tools/vfx/gen_textures.py --out <temp>` | PASSÉ : PNG identique (md5) au fichier livré |
| CT-07 | Critère 5 : aucun `rbxassetid`, aucune valeur en dur | grep `src` `tests` + `check_source.py` | PASSÉ : aucune occurrence dans `src/client/Effects` ni `Config/Effects.luau` ; texture de repli `rbxasset://textures/particles/sparkles_main.dds` déclarée dans la configuration (ressource intégrée Roblox, pas un `rbxassetid`) |
| CT-08 | Critère 4 : nettoyage | Test Lune (planificateur factice) + lecture de `init.luau` | PASSÉ sur la logique ; `Debris:AddItem(container, durée + marge)` présent. Comportement en jeu : NON TESTÉ (Studio) |
| CT-09 | Conventions de nommage (décision 16/12) | Lecture du JSON | PASSÉ : préfixe `UB_Vfx_`, placeholder `UB_Vfx_Placeholder_Default` statut `placeholder` |
| CT-10 | Critère 6 : checklist CTR-PI / CTR-ROB-01 « par effet » | Lecture des preuves §5 | PASSÉ AVEC RÉSERVE (AN-02) |
| CT-11 | ENF-VIS-003 lisibilité ≤ 0,3 s, rendu des 19 P1 | Nécessite Studio | **NON TESTÉ** |
| CT-12 | ENF-PERF-001 coût FPS à 8 joueurs | Nécessite Studio et appareils | **NON TESTÉ** (renvoyé à AG-10) |

## 2. Anomalies

| ID | Gravité | Description | Attendu / obtenu |
|---|---|---|---|
| AN-01 | Mineure | `assets/manifest.json` non fusionné (9 entrées, aucun ajout T-015) : `validate_assets.py` sur le dépôt ne couvre donc pas les VFX ; le test Lune lit le JSON d'ajouts | Fusion par AG-15 prévue ; à refaire valider ensuite |
| AN-02 | Mineure | Checklist CTR-PI / CTR-ROB-01 remplie par catégorie et non « par effet » (critère 6) | Acceptable vu l'homogénéité (formes géométriques, palette) ; AG-00 à confirmer |
| AN-03 | Mineure | La texture est sous `assets/source/vfx/` alors que la fiche prévoit `assets/export/vfx/` | Écart déclaré dans les preuves ; sans conséquence tant que rien n'est publié |
| AN-04 | Mineure | `Config/init.luau` n'expose pas `Effects` (requis par `Shared.Config.Effects`) ; ids `UB_VFX_` encore dans `Config.Combat.Fx`/`Fighters` (normalisés par `Catalog.normalize`) | Alignement à faire par AG-15 / T-012 |
| AN-05 | Information | Les preuves annoncent « run.sh code 0, 309 tests » ; au 18/12 le total est 355 réussis / 5 échecs, imputables à T-010 | Sans lien avec T-015 |

Aucune anomalie bloquante, critique ni majeure.

## 3. Bilan

Cas passés : 9 (CT-02 à CT-07, CT-09, CT-08 partiel, CT-10 avec réserve). Échoués imputables à T-015 : 0. Échec hors périmètre : CT-01 (T-010). Non testés : CT-11, CT-12 (Studio).

## 4. Verdict proposé

**Prêt pour validation avec réserves** (décision AG-00) : critères 2 à 6 satisfaits sur la logique et le code ; critère 1 non satisfait uniquement à cause de T-010. Réserves : rendu et lisibilité en Studio (propriétaire), performance (AG-10), fusion du manifeste (AG-15).

Statut : à ne pas déclarer ACCEPTÉ par AG-09.
