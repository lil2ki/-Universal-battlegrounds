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
