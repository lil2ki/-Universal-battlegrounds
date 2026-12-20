# T-014 à T-017 — Rapport d'intégration AG-15

| Champ | Valeur |
|---|---|
| Tâches | T-014 animations (AG-05), T-015 VFX (AG-06), T-016 sons (AG-07), T-017 icônes, UI, textures, concepts (AG-14) |
| Décision d'entrée | Acceptées avec réserves par AG-00 le 18/12/2026 ; contrôles AG-09 : `T-014-controle-AG-09.md` à `T-017-controle-AG-09.md` |
| Intégrateur | AG-15 |
| Date | 18/12/2026 ; mise à jour du 20/12/2026 (formatage StyLua, `run.sh` vert, commit groupé : §3 bis et §4) |
| Branche | `dev`. Commit groupé du 20/12/2026 (décision du propriétaire), sans push ; voir §4 |

## 1. Fusion du manifeste

Méthode : script de fusion hors dépôt (scratchpad), ajout en fin de liste dans l'ordre T-014, T-015, T-016, T-017. Contrôles faits par le script : `tache` de chaque entrée égale à la tâche du fichier d'ajouts, aucune collision d'id, les entrées existantes sont identiques octet pour octet (JSON re-sérialisé identique au fichier d'origine, `indent=2`, UTF-8, LF).

| Source | Entrées ajoutées | Types |
|---|---|---|
| Existant (T-005, T-013) | 9 (inchangées) | image, mesh |
| `T-014-manifest-ajouts.json` | 54 | animation |
| `T-015-manifest-ajouts.json` | 47 | vfx |
| `T-016-manifest-ajouts.json` | 42 | audio |
| `T-017-manifest-ajouts.json` | 67 | image, texture |
| **Total** | **219** | |

Vérification après corrections (§2) : les 9 entrées d'origine et les clés de tête (`version`, `description`, `schema`) sont identiques à la sauvegarde ; pour chaque tâche, les entrées du manifeste sont égales au fichier d'ajouts (à jour) correspondant.

- `python tools/check/validate_assets.py` : `manifeste valide (219 entrée(s))`, code 0.
- `python tools/check/gen_assets.py` : `Assets.luau régénéré (219 entrée(s))`, code 0. `src/shared/Assets.luau` est régénéré, jamais édité à la main.

Aucun `roblox_asset_id` n'est renseigné : rien n'est publié, tous les ids passent par leur placeholder déclaré.

## 2. Corrections d'intégration (autorisées par AG-00)

| Réf. | Correction | Fichiers |
|---|---|---|
| T-015 AN-03 | La texture `UB_Vfx_Particle_Soft.png` est un PNG final prêt pour Roblox, donc un export : déplacée de `assets/source/vfx/` vers `assets/export/vfx/` (dossier source vide supprimé). Sortie par défaut de `gen_textures.py` et chemin de l'entrée mis à jour ; fichier d'ajouts régénéré par `gen_manifest_additions.py` (seule différence : `fichier`). MD5 `7044e421d960cbb3fbaa324692f16d0e` identique avant déplacement et après régénération dans un dossier temporaire. Statut laissé à `produit` (voir §5) | `assets/export/vfx/UB_Vfx_Particle_Soft.png`, `tools/vfx/gen_textures.py`, `tools/vfx/gen_manifest_additions.py`, `docs/03-Suivi/rapports/T-015-manifest-ajouts.json`, `assets/manifest.json` |
| T-015 AN-04, T-016 AN-03 | `Audio` et `Effects` exposés dans `Config` (ordre alphabétique, gelés par `deepFreeze` comme les autres). Vérifié avant : aucun code d'`Effects` ou d'`Audio` n'écrit dans sa configuration | `src/shared/Config/init.luau` |
| T-015 AN-04 | Ids `UB_VFX_` / `UB_SFX_` résiduels : **signalés, non modifiés**, car hors code d'assets (voir §5). Dans le code d'assets, les seules occurrences sont des commentaires et la normalisation volontaire de `Effects/Catalog.luau` (et son test) : rien à normaliser | — |
| T-016 AN-01 | Cause : `export_ogg.py` relisait l'OGG mais ne gardait que sa durée ; pic et RMS restaient ceux du WAV. Correction : les mesures (`duree_s`, `pic_dbfs`, `rms_dbfs`, `saut_boucle`) et les contrôles portent sur l'OGG décodé ; docstring mise à jour (les mesures WAV restent dans `tools/audio/measures.json`). Pour ne pas réécrire les OGG livrés (numéro de série Vorbis aléatoire), l'export corrigé a été lancé vers un dossier temporaire : 41 OGG décodés identiques échantillon par échantillon aux OGG livrés, 0 échec de contrôle. Les mesures obtenues décrivent donc les fichiers livrés. 41 entrées mises à jour (seul `mesures` change) : pic max -1,91 dBFS (`RubberBrawlerM1_Swing`), hausse max 1,09 dB, tous ≤ -1 dBFS | `tools/audio/export_ogg.py`, `docs/03-Suivi/rapports/T-016-manifest-ajouts.json`, `assets/manifest.json` |
| T-017 AN-01 | `assets-ui.md` : `UB_Icon_Placeholder` devient `UB_Icon_Placeholder_Default` (règle 7 et §2.8, avec la précision « entrée `placeholder` sans fichier, repli rendu par le code ») ; `UB_UI_Spinner` devient `UB_UI_Spinner_Default` ; note de révision r3 avant le total. Ids alignés sur le manifeste et `Config/UI.luau` | `docs/06-UX/assets-ui.md` |

## 3. Résultat de `bash tools/check/run.sh`

Outils : StyLua 2.7.0, Selene 0.33.0, Lune 0.11.2, Rojo 7.7.1, Python 3.13.9. Run complet après fusion et corrections, code de sortie 1.

| Étape | Résultat |
|---|---|
| Validation du manifeste | OK (219 entrées) |
| Génération de `Assets.luau` | OK |
| Tests du pipeline (Python) | OK |
| Sources : nombres en dur, `rbxassetid` en dur | OK |
| StyLua `--check` | **ÉCHEC hors périmètre** : un seul fichier, `src/shared/Config/UI.luau` (T-012), entièrement en fins de ligne CRLF (modifié à 12:36 le 18/12, travail en cours). Aucun fichier de T-014 à T-017 ni de T-010 en échec |
| Selene | OK |
| Tests Lune | OK : 369 réussis, 0 échec (dont `Anim`, `Effects`, `Audio`, `AudioConfig`, et `FighterKits` désormais vert) |
| Rojo build | OK |

Les échecs StyLua et Lune de T-010 notés par AG-09 n'apparaissent plus à ce run. `UI.luau` n'a pas été touché (fichier de T-012, hors périmètre d'intégration) : correction à faire par son producteur (`stylua src/shared/Config/UI.luau` ou conversion LF). Le commit attend un `run.sh` entièrement vert.

## 3 bis. Mise à jour du 20/12/2026 : formatage StyLua et `run.sh` vert

Situation au 20/12/2026 : `Config/UI.luau` est désormais en LF (0 CR) et passe StyLua. `run.sh` échouait encore sur une seule étape, `StyLua --check`, à cause de 4 fichiers de T-012 (AG-04) :
`src/client/Controllers/UI/HudModel.luau`, `HubController.luau`, `FightersMenuController.luau`, `SupporterMenuController.luau`.

Correctif d'intégration (mise en forme seule, aucune modification de code) : `stylua` 2.7.0 (`tools/bin/`, configuration `stylua.toml` du dépôt) appliqué à ces 4 fichiers seulement.

| Vérification | Résultat |
|---|---|
| Copie des 4 fichiers hors dépôt (scratchpad) avant formatage | SHA-256 des copies = originaux |
| `stylua` sur les copies, puis `stylua --check` sur les copies | code 0, puis code 0 |
| Idempotence (second passage de `stylua` sur les copies formatées) | aucune différence |
| Comparaison des originaux et des copies formatées, espaces, tabulations et retours à la ligne retirés | identique pour les 4 fichiers |
| Chaînes et commentaires extraits, avant et après | identiques (103, 58, 77 et 66 éléments) |
| Fichiers du dépôt après formatage comparés aux copies validées | identiques octet pour octet |

Nature du changement : coupure de lignes de plus de 120 colonnes. Expressions `if … then … else` coupées avant `then` (`HudModel`), arguments d'appel mis un par ligne (`HubController`, `SupporterMenuController`), affectation coupée après `=` (`FightersMenuController`), et dans `SupporterMenuController.Start` la fonction anonyme passée à `PromptGamePassPurchaseFinished:Connect(...)` placée à la ligne avec un niveau d'indentation de plus. Lignes retirées puis ajoutées : `HudModel` 2/4, `HubController` 1/6, `FightersMenuController` 2/4, `SupporterMenuController` 22/29.

`bash tools/check/run.sh` relancé ensuite : **code de sortie 0**, « toutes les vérifications passent ».

| Étape | Résultat |
|---|---|
| Outils | StyLua 2.7.0, Selene 0.33.0, Lune 0.11.2, Rojo 7.7.1, Python 3.13.9 |
| Validation du manifeste | OK (219 entrées) |
| Génération de `Assets.luau` | OK (déjà à jour) |
| Tests du pipeline (Python) | OK (19 tests) |
| Sources : nombres en dur, `rbxassetid` en dur | OK |
| StyLua `--check` | OK |
| Selene | OK (0 erreur, 0 avertissement, 0 erreur d'analyse) |
| Tests Lune | OK : 375 réussis, 0 échec |
| Rojo build | OK (`build/UB.rbxlx`, ignoré par git) |

## 4. Fichiers à committer (un commit par tâche, message `T-XXX : <résumé>`)

**Mise à jour du 20/12/2026.** Le découpage par tâche ci-dessous n'est pas appliqué. Le propriétaire a décidé le 20/12/2026 un **commit groupé** sur `dev` de tout le travail en attente depuis `944bebe` (T-005 à T-012, T-014 à T-017 : code, tests, outils, assets, documents, fiches et rapports), sans push. Le fichier `Guide_agents_Universal_Battlegrounds_v1.1.pdf` à la racine est **exclu** : il reste non suivi, il n'est ni supprimé, ni déplacé, ni ajouté au `.gitignore`. Contrôles faits avant l'indexation :
- aucun fichier sensible : pas de `.env`, pas de `.claude/*.local.json`, pas de clé. Les seules occurrences de `FAL_KEY` sont des mentions dans la documentation ;
- aucune sortie de build : `build/` (dont `UB.rbxlx` et `UB_ag09.rbxlx`), `tools/bin/`, `__pycache__/`, `*.blend1`, `tools/export/node_modules/` et `.cache/` sont déjà ignorés. **Aucune règle ajoutée au `.gitignore`** ;
- binaires (FBX, PNG, WAV, OGG, `.blend`) détectés comme binaires par git : aucune conversion de fin de ligne. Le plus gros fichier est `UB_Anim_R6Rig.blend` (environ 13,6 Mo).

Le hash du commit n'est pas écrit ici, car ce rapport fait partie du commit : voir `git log` sur `dev` (commit du 20/12/2026, titre « Vague A : intégration T-005 à T-012 et T-014 à T-017 (commit groupé) »).

Découpage initial (18/12/2026), conservé pour la traçabilité :

Fichiers communs touchés par l'intégration : `assets/manifest.json` (suivi), `src/shared/Assets.luau` (généré, non suivi), `src/shared/Config/init.luau` (non suivi). `src/**` et `tests/**` sont encore entièrement hors git : selon l'ordre de commit retenu, `init.luau` et `Assets.luau` vont dans le premier commit qui intègre `src/shared/` (socle T-005 / tâches de code), ou dans le commit T-015 (dernière modification d'`init.luau`). Le manifeste peut être indexé par blocs (`git add -p`) ou commité entier avec T-014, en précisant les tâches dans le message.

**T-014** : `assets/source/animation/UB_Anim_R6Rig.blend`, `assets/source/animation/measures.json` (`.blend1` ignoré), `assets/export/animation/` (51 FBX), `tools/anim/` (3 fichiers), `src/client/Animation/` (2), `tests/Anim.spec.luau`, `docs/03-Suivi/taches/T-014.md`, `docs/03-Suivi/rapports/T-014-preuves.md`, `T-014-controle-AG-09.md`, `T-014-manifest-ajouts.json`.

**T-015** : `assets/export/vfx/UB_Vfx_Particle_Soft.png`, `tools/vfx/gen_textures.py`, `tools/vfx/gen_manifest_additions.py`, `src/client/Effects/` (6), `src/shared/Config/Effects.luau`, `tests/Effects.spec.luau`, `docs/03-Suivi/taches/T-015.md`, `docs/03-Suivi/rapports/T-015-preuves.md`, `T-015-controle-AG-09.md`, `T-015-manifest-ajouts.json`.

**T-016** : `assets/source/audio/` (41 WAV), `assets/export/audio/` (41 OGG), `tools/audio/synth.py`, `export_ogg.py`, `measures.json`, `src/client/Audio/` (2), `src/shared/Config/Audio.luau`, `tests/Audio.spec.luau`, `tests/AudioConfig.spec.luau`, `docs/03-Suivi/taches/T-016.md`, `docs/03-Suivi/rapports/T-016-preuves.md`, `T-016-controle-AG-09.md`, `T-016-manifest-ajouts.json`.

**T-017** : `assets/export/image/` (57 PNG), `assets/export/texture/` (4), `assets/source/image/previews/` (6), `assets/source/concept/` (4), `tools/images/ub_images.py`, `docs/06-UX/assets-ui.md` (si `docs/06-UX/` n'est pas commité avant avec T-007), `docs/03-Suivi/taches/T-017.md`, `docs/03-Suivi/rapports/T-017-preuves.md`, `T-017-controle-AG-09.md`, `T-017-manifest-ajouts.json`.

Ce rapport : `docs/03-Suivi/rapports/T-014-017-integration.md`.

## 5. Points ouverts

1. **Levé au 20/12/2026** : préfixes normalisés par AG-00 dans `Config/Combat.luau` (journal des décisions, 18/12/2026). Plus aucune occurrence `"UB_VFX_` ni `"UB_SFX_` dans `src/` hors `Effects/Catalog`. Constat initial : **`UB_VFX_` / `UB_SFX_` résiduels hors code d'assets** : `src/shared/Config/Combat.luau` lignes 181 à 190 (`Combat.Fx`, T-006/T-008) : 9 ids `UB_VFX_*` et 10 `UB_SFX_*`. Les VFX sont normalisés par `Effects/Catalog.normalize`, mais **le lecteur audio ne normalise pas `UB_SFX_`** : ces 10 sons tomberont sur le repli (silence ou blip) au lieu des OGG livrés. À aligner sur `UB_Vfx_` / `UB_Sfx_` par le propriétaire de `Combat.luau` (AG-00 à attribuer). Aucune occurrence dans `Config/Fighters.luau` ni `src/shared/Fighters/`.
2. **Levé au 20/12/2026** : `Config/UI.luau` est en LF, passe StyLua et est exposé dans `Config/init.luau` (`UI = require(script.UI)`). Les 4 contrôleurs UI de T-012 ont été formatés par AG-15 (§3 bis). Ce formatage reste à rejouer par AG-09 lors du contrôle de T-012. Constat initial : **StyLua sur `Config/UI.luau` (T-012)** : CRLF, à corriger par AG-08/T-012 avant le commit. `UI` n'est pas non plus exposé dans `Config/init.luau` (hors demande, non modifié).
3. **Statut de `UB_Vfx_Particle_Soft`** : déplacé en export mais laissé à `produit` ; le passage à `exporte` revient à AG-06 / AG-00.
4. `tools/images/ub_images.py` est hors de la liste de fichiers autorisés de la fiche T-017 (rédigée pour `tools/fal/**`, caduc depuis le 16/12) : fiche à mettre à jour par AG-00 (déjà relevé par AG-09, AN-03).
5. `T-016-preuves.md` cite encore des pics de -3,0 dBFS (mesure WAV) : à mettre à jour par AG-07 si AG-00 le souhaite ; le manifeste fait foi.
6. `alpha-ux.md` cite encore `UB_UI_Spinner` et `UB_Icon_Placeholder` (lignes 110, 228, 618) : la note r3 d'`assets-ui.md` fait le lien ; alignement éventuel par AG-08.
7. Réserves AG-09 non levées par l'intégration (Studio, propriétaire) : import et rendu des animations, rendu et coût des VFX, écoute et bouclage des OGG, gabarit des vêtements R6, marge des glyphes (T-017 AN-02), revue PI, orbite de caméra (T-014 A-01).
