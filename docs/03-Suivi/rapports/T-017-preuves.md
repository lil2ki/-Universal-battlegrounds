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
