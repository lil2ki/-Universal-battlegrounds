# T-017 — Contrôle indépendant AG-09 (icônes, UI, textures, concepts)

| Champ | Valeur |
|---|---|
| Contrôleur | AG-09 (aucun livrable modifié) |
| Date | 18/12/2026 |
| Livreur | AG-14 |
| Contexte | fal.ai abandonné le 16/12/2026 : critère 5 (budget), `tools/fal/**` et `FAL_KEY` caducs ; génération locale par `tools/images/ub_images.py` (Pillow, seed 1712) |

## 1. Cas de test

| # | Cas (exigence) | Méthode | Résultat |
|---|---|---|---|
| CT-01 | Critère 1 : `validate_assets.py` et `run.sh` code 0 | Rejoué le 18/12 | `validate_assets.py` PASSÉ (dépôt : 9 entrées ; copie fusionnée : 165). `run.sh` **ÉCHEC HORS PÉRIMÈTRE** (T-010 : StyLua et 5 tests `FighterKits`) ; aucun fichier de T-017 impliqué |
| CT-02 | Schéma du manifeste | Fusion simulée en copie temporaire | PASSÉ : 67 entrées T-017 (57 image exportées, 4 texture exportées, 4 concepts `produit`, 2 placeholders), `tache: T-017`, aucune collision avec T-005/T-013/T-015/T-016 |
| CT-03 | Critère 2 : 42/42 P1 de `assets-ui.md` | Extraction des lignes P1 vs manifeste | PASSÉ : 42 P1 présents ; seuls écarts : `UB_Icon_Placeholder` -> `UB_Icon_Placeholder_Default` et `UB_UI_Spinner` -> `UB_UI_Spinner_Default` (renommages déclarés, imposés par `ID_RE`) |
| CT-04 | Critère 3 : fichiers présents, mesures, taille ≤ 1024, RGBA | Ouverture de chacun des 65 fichiers avec Pillow | PASSÉ : 0 fichier manquant, 0 écart avec `mesures`, tous RGBA, max 1024 px ; 25 tailles de `assets-ui.md` comparées, 0 écart ; 4 textures 585 x 559 |
| CT-05 | Reproductibilité (script, seed) | Régénération dans une copie, md5 de 71 PNG, du JSON d'ajouts et des 41 WAV/texture VFX | PASSÉ : 0 différence ; `--check` : 65 fichiers, 0 échec |
| CT-06 | Critère 4 : lisibilité à 24 px | Examen visuel de `T-017-glyphes-24px-dark.png` | PASSÉ : glyphes reconnaissables ; `Menu_Fighters` et `Feed_KO` moins nets (réserve déjà déclarée) |
| CT-07 | Critère 6 : `FAL_KEY` et `rbxassetid` | grep | PASSÉ (aucun hors outils de contrôle `tools/check`) |
| CT-08 | Critère 7 / CTR-PI-01, DV-01, RG-GEN-07 : portraits, concepts, logo | Examen visuel de `T-017-couleur.png` et `T-017-textures.png` | PASSÉ : bonnet orange et débardeur marine, cheveux noirs et yeux cyan, aucune ressemblance protégée visible, pas de sang ; seul texte : logo. Revue PI formelle d'AG-00 : encore à faire (déclaré) |
| CT-09 | Placeholders | Lecture | PASSÉ : `UB_Icon_Placeholder_Default` et `UB_Texture_Placeholder_Default` sans fichier, statut `placeholder` ; concepts sous `assets/source/concept/`, jamais exportés |
| CT-10 | Gabarit des vêtements R6 sur le gabarit Roblox officiel | Studio | **NON TESTÉ** (positions des bras et jambes approximées, déclaré) |
| CT-11 | Conformité visuelle à `assets-ui.md` (AG-08) et lisibilité en jeu | Revue AG-08 et propriétaire | **NON TESTÉ** |
| CT-12 | Marge intérieure des glyphes ≥ 10 % (`assets-ui.md` §1.3) | Mesure de la boîte englobante de 31 glyphes | ÉCART (AN-02) |

## 2. Anomalies

| ID | Gravité | Description |
|---|---|---|
| AN-01 | Mineure | `assets-ui.md` fait foi (T-007) mais n'est pas mis à jour pour `UB_UI_Spinner_Default` et `UB_Icon_Placeholder_Default` : T-012 risque de référencer des ids absents du manifeste. À répercuter par AG-00 / AG-08 |
| AN-02 | Mineure | Marge intérieure de 10 % non respectée : 17 glyphes sur 31 sous 10 % (min 7 % : `Status_Crown`, `Currency_Shards`, `Disc_Launch`, `Menu_Supporter`, `Status_Check`). Les preuves annoncent seulement le seuil de 7 % utilisé par `--check` sans le signaler comme écart |
| AN-03 | Mineure | Fiche encore centrée sur fal.ai (titre, `tools/fal/**`, budget, critère 5) : à réécrire par AG-00 ; `source: studio` pour des images générées par script (extension de `SOURCES` possible) |
| AN-04 | Mineure | Manifeste réel non fusionné : critère 1 vérifié sur copie ; les vêtements `exporte` n'ont pas de preuve de gabarit (CT-10) |
| AN-05 | Information | Logo en police par défaut de Pillow, qualité artistique « placeholder » (déclaré) ; revue PI AG-00 non faite : statut `exporte` posé avant cette revue, à confirmer |

Aucune anomalie bloquante, critique ni majeure.

## 3. Bilan

Passés : CT-02 à CT-09 (8). Passé avec écart mineur : CT-12 (compté dans AN-02). Échec hors périmètre : CT-01 partiel (`run.sh`, T-010). Non testés : CT-10, CT-11.

## 4. Verdict proposé

**Prêt pour validation avec réserves** (décision AG-00) : livraison complète, déterministe et conforme au schéma ; réserves : marge des glyphes, mise à jour d'`assets-ui.md` et de la fiche, revue PI, revue AG-08 et gabarit Studio, fusion du manifeste (AG-15). Pas de déclaration ACCEPTÉ par AG-09.

## 5. Contrôle de la reprise du 22/12/2026 (gabarit des vêtements)

| Champ | Valeur |
|---|---|
| Date | 22/12/2026 |
| Contrôleur | AG-09 (indépendant : n'a produit aucun des fichiers contrôlés) |
| Objet | Réserve R1, volet « gabarit des vêtements » (consigne AG-00 du 22/12/2026), livré par AG-14 |
| Exigences | FON-CHR-002, FON-CHR-003, ENF-VIS-001 |
| Fichiers contrôlés | `tools/images/ub_images.py`, 4 × `assets/export/texture/UB_Texture_*_Default.png`, `assets/source/image/previews/T-017-textures.png`, section 8 de `T-017-preuves.md` |
| Méthode | Scripts Python en lecture seule dans le dossier temporaire de session (hors dépôt) ; gabarit officiel téléchargé dans un dossier vide, lu comme données (aucune exécution) ; régénération dans une copie hors dépôt |

### 5.1 Cas de test

| # | Cas (exigence) | Méthode | Résultat |
|---|---|---|---|
| CT-13 | Positions du script = gabarit officiel (FON-CHR-002) | Téléchargement de `Classic-Clothing-Templates.zip` (2 fichiers : `Template-Shirts-R15.png`, `Template-Pants-R15.png`, 585 × 559). Segmentation par couleur des 18 zones de chaque image, puis comparaison avec les 18 rectangles du script (`TORSO`, `LIMB_RIGHT_*`, `LIMB_LEFT_*`) | **PASSÉ** : 18 zones sur 18, identiques au pixel près (x, y, largeur, hauteur) sur les deux gabarits, aucune zone du gabarit hors script. Les rectangles du script : torse (231,8,128,64), (165,74,64,128), (231,74,128,128), (361,74,64,128), (427,74,128,128), (231,204,128,64) ; membre droit L B R F à y 355, x 19, 85, 151, 217 (pas de 66), U (217,289), D (217,485) ; membre gauche F L B R à y 355, x 308, 374, 440, 506, U (308,289), D (308,485), 64 × 64 |
| CT-14 | Tailles par zone conformes à la page officielle | Lecture de https://create.roblox.com/docs/art/classic-clothing (tableau « Pixel size ») | **PASSÉ** : 128 × 128 avant/arrière, 64 × 128 côtés du torse et des membres, 128 × 64 haut/bas du torse, 64 × 64 dessus/dessous des membres |
| CT-15 | Remplissage : les 2 membres ont 4 faces latérales, dessus et dessous remplis (consigne) | Alpha de chaque zone, 4 textures, fichiers livrés | **PASSÉ** : 18 zones × 4 textures = 72 mesures, toutes à 100 % opaques (alpha = 255 sur chaque pixel de zone) |
| CT-16 | Rien hors zones | Pixels à alpha > 0 en dehors des 18 rectangles | **PASSÉ** : 0 pixel sur les 4 textures (les 2 px entre faces restent transparents) |
| CT-17 | Avant/après sur `HEAD` (confirmation du défaut et de la correction) | Même mesure sur les 4 fichiers de `HEAD` (`git show`) | **PASSÉ** : `HEAD` : 7 zones à 0 % (droit U et D ; gauche L, B, R, U, D) et 768 pixels opaques hors zones (anciennes faces au pas de 64, décalées de 2 à 6 px, empiétant sur le pas réel de 66) ; livré : 0 zone vide, 0 pixel hors zones. Cohérent avec la section 8 des preuves |
| CT-18 | Membre gauche symétrique du droit (consigne) | Écart moyen RVB entre faces homologues droite/gauche (F, L, B, R, U, D) | **PASSÉ** : écart moyen de 2,2 à 4,0 sur 255, soit le seul bruit de texture (`add_noise`) ; mêmes aplats, bandages, poches, gants (sur `HEAD` : 55 à 190 sur L, B, R, faces vides à gauche). Les étoiles cyan de Void Sorcerer sont tirées au hasard par face : même motif, pas la même position (voir AN-07) |
| CT-19 | Positions écrites dans le script avec leur source | Lecture du diff de `ub_images.py` | **PASSÉ** : constantes `LIMB_RIGHT_FACES`, `LIMB_RIGHT_CAPS`, `LIMB_LEFT_FACES`, `LIMB_LEFT_CAPS`, `LIMB_SIDES`, `LIMB_CAPS`, `ZONES_GABARIT` ; commentaire donnant l'archive, les deux images, la page et la date du relevé ; `limb_faces` supprimée, plus aucune référence |
| CT-20 | Planche avec contour des zones | Examen de `T-017-textures.png` | **PASSÉ** : 4 textures à l'échelle 1/2, contour rouge (torse) et jaune (membres) sur les 18 zones de chaque texture, lisible ; les zones remplies coïncident avec les contours |
| CT-21 | Régénération identique | Copie du script dans un dossier temporaire hors dépôt (la racine se déduit de l'emplacement du script), exécution complète (65 fichiers), comparaison octet à octet | **PASSÉ** : les 4 textures et la planche sont identiques octet à octet (SHA-256 : 65e5c2b61797, 8c2396e1f50a, f989b602d9c1, f906fe9e20a9 ; planche 336d24ffe27b) ; plus largement, les 71 PNG régénérés sont tous identiques à ceux du dépôt |
| CT-22 | Dimensions et format | Pillow | **PASSÉ** : 4 fichiers en 585 × 559, mode RGBA |
| CT-23 | `python tools/images/ub_images.py --check` | Exécuté | **PASSÉ** : 65 fichiers, 0 en échec |
| CT-24 | `bash tools/check/run.sh` | Exécuté | **PASSÉ** : code 0, « toutes les vérifications passent » (508 tests, 0 échec ; build Rojo OK) |
| CT-25 | Périmètre du volet | `git status` et `git diff` | **PASSÉ** : pour ce volet, seuls `ub_images.py` (constantes, fonctions de textures et `previews`), les 4 textures, la planche et `T-017-preuves.md` ont changé ; `assets/manifest.json` inchangé. Les documents d'AG-00 et d'AG-09 sont hors contrôle (consigne) |
| CT-26 | Rendu sur un avatar R6 en Studio | Studio | **NON TESTÉ** (revient au propriétaire, même séance d'import que R1 de T-013 et de T-014) |

### 5.2 Question « gabarit R15 contre R6 »

L'archive officielle ne fournit que des images étiquetées R15 (585 × 559). La page indique seulement, en légende de l'image, que les lignes pointillées (hauteur maximale des gants et des détails de bas de jambe) valent « on R15 only ». La disposition des zones (positions et tailles) est le format unique des vêtements classiques (`Shirt` et `Pants`) : pas de gabarit R6 distinct sur la page. Pour un avatar R6 avec des vêtements classiques, les 18 zones sont donc celles à utiliser, et la limite des pointillés ne s'applique pas (toute la hauteur de 128 px du membre est exploitable). Cette lecture de la page, non vérifiée en jeu, reste à confirmer en Studio (CT-26). Conséquence pratique : aucune. Information : si le projet passait un jour à R15, les détails de bas de membre (bandages à partir de y = 439, gants de Void Sorcerer, revers de pantalon) dépasseraient la ligne pointillée mesurée vers y = 407 sur la face de bras et seraient à reprendre.

### 5.3 Anomalies

| ID | Gravité | Description |
|---|---|---|
| AN-06 | Mineure | La description du manifeste des 4 textures contient encore « positions des faces a verifier dans Studio » (`build_manifest`), alors que les positions sont confirmées sur le gabarit officiel. AG-14 l'a signalé ; mise à jour par AG-15 (manifeste inchangé, mêmes dimensions) |
| AN-07 | Information | Les étoiles de `VoidSorcererShirt` sont tirées au hasard par face : le membre gauche a le même motif que le droit mais pas les mêmes positions. Conforme à la consigne (« symétrique » au sens du même dessin) ; à signaler si le propriétaire veut un miroir exact |
| AN-08 | Information | `.gitignore` apparaît modifié dans l'arbre (ajout de `.claude/worktrees/`) : absent de l'état initial de la séance, hors périmètre du volet et de T-017, origine à confirmer par AG-00 / AG-15 |

Aucune anomalie bloquante, critique ni majeure.

### 5.4 Bilan et avis

Passés : CT-13 à CT-25 (13). Échoués : 0. Non testés : CT-26 (rendu Studio sur avatar R6). Anomalies ouvertes : 1 mineure (AN-06), 2 informations (AN-07, AN-08).

**Avis proposé : prêt pour validation** pour le volet « gabarit des vêtements » de R1 (levée proposée à AG-00), le rendu en jeu restant NON TESTÉ et au propriétaire. Le champ Statut de la fiche n'est pas modifié par AG-09.
