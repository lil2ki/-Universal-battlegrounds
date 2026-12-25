# T-017 — Preuves (AG-14)

| Champ | Valeur |
|---|---|
| Tâche | T-017 |
| Date | 17/12/2026 |
| Statut | LIVRÉ (à contrôler) |
| Méthode | Génération locale par script Python déterministe (Pillow, seed 1712), sans fal.ai ni appel réseau (décision du propriétaire du 16/12/2026) |
| Script | `tools/images/ub_images.py` (génération : `python tools/images/ub_images.py` ; contrôle : `--check`) |

## 1. Livrables

| Lot | Nombre | Dossier |
|---|---|---|
| Icônes, UI, illustrations (`assets-ui.md` §2.1 à §2.8, hors `UB_Icon_Placeholder_Default`) + `UB_UI_LockOn_Diamond` et `UB_UI_RoundBar_Pip` | 57 PNG RGBA | `assets/export/image/` |
| Textures de vêtements R6 (585 × 559) | 4 | `assets/export/texture/` |
| Concepts (sources seulement) | 4 | `assets/source/concept/` |
| Aperçus et planches de contrôle | 5 | `assets/source/image/previews/` |
| Entrées de manifeste (67 : 65 fichiers + 2 placeholders) | 1 JSON | `docs/03-Suivi/rapports/T-017-manifest-ajouts.json` |

`assets/manifest.json` n'a pas été modifié : AG-15 fusionne le JSON d'ajouts. Aucun fichier `src/**` touché.

## 2. Critères mesurables

| # | Critère | Résultat |
|---|---|---|
| 1 | `validate_assets.py` sur manifeste actuel + 67 ajouts (copie temporaire, hors dépôt) | « manifeste valide (76 entrée(s)) ». `run.sh` complet non exécuté : le manifeste réel n'est pas fusionné (à faire par AG-15) |
| 2 | 42/42 assets P1 de `assets-ui.md` au statut `exporte` ; P2 aussi `exporte` (tous produits) | Atteint. Tous les assets ont `placeholder` renseigné (`UB_Icon_Placeholder_Default`, `UB_Texture_Placeholder_Default` ou `UB_Image_Placeholder_Default` pour les concepts) |
| 3 | ≤ 1024 px, PNG 32 bits (RGBA), tailles conformes à `assets-ui.md` | `--check` : 65 fichiers, 0 échec (taille déclarée = taille du fichier, mode RGBA, transparence présente pour les glyphes, le logo et les éléments techniques) |
| 4 | Lisibilité à 24 px | `assets/source/image/previews/T-017-glyphes-24px-dark.png` et `-light.png` (24 px puis 48 px). Glyphes reconnaissables ; réserve : `Menu_Fighters` (deux silhouettes proches) et `Feed_KO` (lames fines) sont les moins nets à 24 px |
| 5 | Budget fal | Sans objet : 0 USD, aucune entrée `source: fal`, pas de `cout_usd` |
| 6 | Aucun `FAL_KEY` ni `rbxassetid://` | Aucune occurrence dans `tools/images/` ; script sans accès réseau |
| 7 | Checklist CTR-PI | Voir §5 |

Contrôles automatiques de `--check` : glyphes à RGB = `#FFFFFF` partout où alpha > 8 (hors `TouchButton_Base`, dégradé gris-blanc teintable) ; marge intérieure ≥ 7 % sur chaque bord (hors `LockOn_Diamond`, pleine taille) ; icônes de capacités entièrement opaques (fond intégré, contenu dans le cercle inscrit).

## 3. Écarts et décisions à relayer

1. **Fiche T-017 encore centrée sur fal.ai** (titre, objectif, `tools/fal/**`, budget, critère 5, dépendance `FAL_KEY`) : non réécrite, à mettre à jour par AG-00. Le client `tools/fal/**` n'a pas été produit.
2. **Champ `source`** : le schéma de `validate_assets.py` n'admet que `blender | fal | studio`. Les entrées utilisent `studio` ; le script est identifié dans `prompt_ou_script`. Si le propriétaire veut une valeur dédiée (par exemple `script`), AG-15 doit étendre `SOURCES`.
3. **`UB_UI_Spinner` renommé `UB_UI_Spinner_Default`** : le nom de `assets-ui.md` n'a que 2 segments et est refusé par `ID_RE`. Même cas que `UB_Icon_Placeholder_Default`. `assets-ui.md` et T-012 doivent suivre.
4. **`UB_Icon_Placeholder_Default`** : entrée `placeholder` sans fichier (conforme au schéma). Le carré gris à « ? » a été généré et conservé comme référence dans `assets/source/image/previews/UB_Icon_Placeholder_Preview.png` ; il n'est pas exporté.
5. **Gabarit des vêtements** : les positions des faces (torse exactes ; bras et jambes approximées par colonnes de 64 × 128) sont à vérifier sur le gabarit officiel dans Studio. Les couleurs et motifs respectent `alpha-assets.md` §4 (Rubber Brawler : débardeur marine, cargo kaki, bandages ; Void Sorcerer : manteau anthracite à étoiles cyan, gants blancs).
6. **Logo** : texte « UNIVERSAL BATTLEGROUNDS » rendu avec la police par défaut de Pillow (seul texte admis dans les images). Style graphique simple, à retravailler en vague B si le propriétaire souhaite une identité plus travaillée.
7. **Glyphes de capacités** : contenu inspiré des noms de `alpha-assets.md` (poing élastique, rafale, grappin, ressort, poing colossal ; orbe, onde, pas du vide, fracture, implosion) ; à confirmer par AG-08 contre les fiches de capacité.
8. **Qualité artistique** : dessin vectoriel plat, adapté au développement et à l'Alpha ; les portraits et illustrations sont des placeholders de qualité supérieure, pas des illustrations finales.

## 4. Correspondance des identifiants `alpha-assets.md` vers `assets-ui.md`

| `alpha-assets.md` | Livré |
|---|---|
| `UB_Icon_RubberBrawlerSlingFist_Default` | `UB_Icon_RubberBrawler_Ability1` |
| `…SpringBarrage_Default`, `…ElasticGrapple_Default`, `…MeteorSpring_Default` | `…RubberBrawler_Ability2`, `Ability3`, `Ability4` |
| `…ColossusFist_Default` | `UB_Icon_RubberBrawler_Ultimate` |
| `UB_Icon_VoidSorcererPullOrb_Default`, `…RepulseWave_Default`, `…VoidStep_Default`, `…Fracture_Default` | `UB_Icon_VoidSorcerer_Ability1` à `Ability4` |
| `…Implosion_Default` | `UB_Icon_VoidSorcerer_Ultimate` |
| `UB_Icon_RubberBrawler_Portrait`, `UB_Icon_VoidSorcerer_Portrait` | `UB_UI_Portrait_RubberBrawler`, `UB_UI_Portrait_VoidSorcerer` |
| `UB_UI_MvpBanner_Default` | `UB_UI_Banner_Mvp` |
| `UB_UI_LockOn_Diamond`, `UB_UI_RoundBar_Pip` | inclus tels quels (128 × 128 et 64 × 64, blancs, teintables) |
| `UB_Tex_*` | `UB_Texture_RubberBrawler{Shirt,Pants}_Default`, `UB_Texture_VoidSorcerer{Shirt,Pants}_Default` |

Concepts : `UB_Image_ConceptRubberBrawler_Main`, `UB_Image_ConceptVoidSorcerer_Main`, `UB_Image_ConceptArena_Main`, `UB_Image_ConceptStyle_Palette` (statut `produit`, jamais importés).

## 5. Checklist CTR-PI (illustrations et concepts)

| Point | Résultat |
|---|---|
| Aucun personnage, logo ou style protégé ; dessin entièrement original par code | Oui |
| Rubber Brawler sans chapeau de paille, gilet rouge ni cicatrice (DV-01) | Oui (bonnet orange, débardeur marine) |
| Void Sorcerer sans bandeau sur les yeux, cheveux blancs dressés ni col haut bleu nuit (DV-01) | Oui (cheveux noirs, yeux cyan) |
| Aucun texte dans les images sauf le logo | Oui |
| Pas de sang, contenu conforme à la modération Roblox | Oui |
| Aucune API générative ; licence : création originale | Oui |
| Revue PI par AG-00 avant `exporte` définitif | À faire (statut `exporte` posé par le critère 2 de la fiche) |

## 6. Reproduction

`python tools/images/ub_images.py` régénère l'ensemble de façon identique (seed 1712, dessin sur-échantillonné x4) et réécrit le JSON d'ajouts. `python tools/images/ub_images.py --check` vérifie dimensions, mode, transparence, blanc pur et marges.

## 7. Remise

À AG-08 (conformité visuelle à `assets-ui.md`), à AG-15 (fusion des ajouts dans `assets/manifest.json`, mise à jour de `Assets.luau`, contrôle), puis à AG-09 pour contrôle. Statut final : décision d'AG-00.

## 8. Reprise du 22/12/2026 : réserve R1, gabarit des vêtements (AG-14)

**Source des positions.** Page officielle https://create.roblox.com/docs/art/classic-clothing (relevé le 22/12/2026). Le texte de la page ne donne que les tailles (128x128 avant/arrière, 64x128 côtés, 128x64 haut/bas du torse, 64x64 dessus/dessous des membres). Les positions ont été mesurées, pixel par pixel, sur les images du gabarit officiel `Classic-Clothing-Templates.zip` (https://prod.docsiteassets.roblox.com/assets/accessories/classic-clothing/Classic-Clothing-Templates.zip : `Template-Shirts-R15.png` et `Template-Pants-R15.png`, 585 x 559, positions identiques dans les deux). Les images sont lues, non versionnées ; aucun service génératif.

**Positions confirmées (x, y, largeur, hauteur).**

| Zone | Position | Écart avec le script |
|---|---|---|
| Torse : haut, droite, avant, gauche, arrière, bas | (231,8,128,64), (165,74,64,128), (231,74,128,128), (361,74,64,128), (427,74,128,128), (231,204,128,64) | Aucun |
| Membre droit, faces latérales L, B, R, F | (19,355), (85,355), (151,355), (217,355), 64x128 | Oui : l'ancien script plaçait les faces au pas de 64 (19, 83, 147, 211) ; le pas réel est de 66 (2 px d'écart entre faces). La face à 211 empiétait sur F (217) |
| Membre droit, dessus U et dessous D | (217,289,64,64) et (217,485,64,64) | Absents jusqu'ici |
| Membre gauche, faces F, L, B, R | (308,355), (374,355), (440,355), (506,355), 64x128 | F juste ; L, B, R absentes |
| Membre gauche, dessus U et dessous D | (308,289,64,64) et (308,485,64,64) | Absents jusqu'ici |

Le dessous D est à y = 485 (355 + 128 + 2), non 483. Le même gabarit sert aux bras et aux jambes. Le gabarit dit R15 ; l'image est aussi celle des vêtements classiques R6 (585 x 559), c'est la seule fournie par la page.

**Constantes dans le script.** `LIMB_RIGHT_FACES`, `LIMB_RIGHT_CAPS`, `LIMB_LEFT_FACES`, `LIMB_LEFT_CAPS`, `LIMB_SIDES`, `LIMB_CAPS`, `ZONES_GABARIT`, avec la source en commentaire. Le membre gauche reçoit le même dessin que le droit (symétrique).

**Couverture alpha par zone (part de pixels opaques), script en lecture seule, positions du gabarit officiel.** Identique pour les 4 textures.

| Zone | Avant | Après |
|---|---|---|
| Torse (6 faces) | 100 % | 100 % |
| Membre droit L, B, R, F | 100 % | 100 % |
| Membre gauche F | 100 % | 100 % |
| Membre gauche L, B, R | 0 % | 100 % |
| Dessus et dessous, droit et gauche (4 zones) | 0 % | 100 % |

**Vérifications.**
- Dimensions 585 x 559, mode RGBA : les 4 fichiers.
- Régénération identique : deux exécutions des 4 textures et de la planche donnent les mêmes empreintes SHA-256 (préfixes 65e5c2b6, 8c2396e1, f989b602, f906fe9e ; planche 336d24ff).
- `python tools/images/ub_images.py --check` : 65 fichiers, 0 en échec.
- `bash tools/check/run.sh` : « toutes les vérifications passent ».
- Planche `assets/source/image/previews/T-017-textures.png` régénérée avec contour des zones (rouge : torse ; jaune : membres).

**Points pour AG-15.** La description du manifeste des 4 textures contient « positions des faces a verifier dans Studio » (script, fonction `build_manifest`) : elle peut devenir « positions confirmées sur le gabarit officiel Roblox ». Le script n'a pas été modifié sur ce point. Le rendu en jeu (Studio) reste NON TESTÉ.
