# T-016 — Contrôle indépendant AG-09 (sons de l'Alpha)

| Champ | Valeur |
|---|---|
| Contrôleur | AG-09 (aucun livrable modifié) |
| Date | 18/12/2026 |
| Livreur | AG-07 |
| Contexte | fal.ai abandonné le 16/12/2026 : critères 5 (dépense fal) et mentions fal caducs ; sons synthétisés localement |

## 1. Cas de test

| # | Cas (exigence) | Méthode | Résultat |
|---|---|---|---|
| CT-01 | Critère 1 : `run.sh` code 0 | Rejoué le 18/12 | **ÉCHEC HORS PÉRIMÈTRE** : StyLua et 5 tests Lune de T-010 (`Fighters/*`, `FighterKits`, `FighterRegistry`). Selene désormais OK (la réserve `Effects/Registry.luau` de la fiche est levée). Aucun échec dans `src/client/Audio`, `Config/Audio`, `tests/Audio*` |
| CT-02 | Critère 4, ENF-ACC-001 : tests Lune du lecteur | `lune run tests/run.luau` | PASSÉ : `Audio` 20/20 (PH-S0, PH-S1 publié/non publié, repli en chaîne, boucle arrêtée, volume de groupe, polyphonie, anti-spam, Ui non spatial) et `AudioConfig` 4/4 |
| CT-03 | Schéma du manifeste | Fusion simulée T-015+T-016+T-017 en copie temporaire, `validate_assets.py` | PASSÉ : « manifeste valide (165 entrée(s)) » ; 42 entrées T-016 (`type: audio`, `tache: T-016`, 40 `exporte` + 2 `placeholder`), aucune collision avec d'autres tâches |
| CT-04 | Correspondance `alpha-assets.md` | Comparaison des ids `UB_SFX_*` | PASSÉ : 40 ids retrouvés, 0 manquant ; seuls ajouts : `UB_Sfx_Placeholder_Silent` (PH-S0, attendu) et `RubberBrawlerM1_FinisherTwang` (présent dans `alpha-assets.md` sur une ligne groupée « M1_Swing · _FinisherTwang ») ; 18 P1 d'`alpha-assets.md` = 18 P1 livrés (Blip placeholder avec fichier) |
| CT-05 | Critère 3 : format, durées | Décodage des 41 OGG (`soundfile`) | PASSÉ : 41 fichiers `OggS`, 44,1 kHz, effets ≤ 3 s (max 2,8 s), boucles ≤ 8 s (1,6 s et 4,0 s), durées = `mesures.duree_s` (écart ≤ 0,02 s), pics ≤ -1 dBFS |
| CT-06 | Mesures déclarées = fichiers | Pic décodé vs `pic_dbfs` | ÉCART MINEUR (AN-01) |
| CT-07 | Reproductibilité | `synth.py --out <temp>`, md5 | PASSÉ : 41 WAV identiques bit à bit aux sources ; les OGG ne le sont pas (annoncé dans les preuves) |
| CT-08 | Critère 6 : aucun `rbxassetid` en dur, aucun `FAL_KEY` | grep `src` `tools` `assets` | PASSÉ (les occurrences de `rbxassetid` se trouvent seulement dans les outils de contrôle `tools/check/*`) ; aucun client `tools/fal` produit |
| CT-09 | CTR-PI-03 | Lecture manifeste et script | PASSÉ : synthèse originale numpy, licence et commande de régénération renseignées pour chaque son |
| CT-10 | Nommage (décision 16/12) | `UB_Sfx_*`, placeholders `Silent` et `Blip` seuls de type audio | PASSÉ |
| CT-11 | ENF-ACC-004 : chaque information critique a un son (audible) | Écoute en Studio ; OGG non publiés (`roblox_asset_id` null) | **NON TESTÉ** |
| CT-12 | Bouclage sans blanc d'encodage OGG | Écoute | **NON TESTÉ** |

## 2. Anomalies

| ID | Gravité | Description |
|---|---|---|
| AN-01 | Mineure | `mesures.pic_dbfs` décrit le WAV (-3,0) et non l'OGG livré : pics décodés jusqu'à 1,1 dB plus hauts (`RubberBrawlerM1_Swing` -1,9 ; `CommonWhiff` -3,7 ; `Fracture_Crackle` -4,0 ; `VoidSorcererM1_Swing` -4,2 ; `Fracture_Shatter` -3,5). Aucun écrêtage (tous ≤ -1 dBFS). Préciser la source de la mesure ou la recalculer sur l'OGG |
| AN-02 | Mineure | Manifeste réel non fusionné (9 entrées) : critère 2 (« 18/18 P1 `exporte` ») vérifié seulement sur la copie fusionnée. Blip reste au statut `placeholder` (voulu par la fiche) |
| AN-03 | Mineure | `Config/init.luau` n'expose pas `Audio` ; équilibrage RMS (-22 à -10,6 dBFS) laissé à l'écoute du propriétaire (pas de LUFS) |
| AN-04 | Information | Critère 5 (budget fal) sans objet : dépense 0 ; le texte de la fiche doit être mis à jour par AG-00 |

Aucune anomalie bloquante, critique ni majeure.

## 3. Bilan

Passés : CT-02 à CT-05, CT-07 à CT-10 (9). Passé avec écart mineur : CT-06. Échec hors périmètre : CT-01 (T-010). Non testés : CT-11, CT-12.

## 4. Verdict proposé

**Prêt pour validation avec réserves** (décision AG-00) : livrable conforme sur fichiers, mesures, schéma, lecteur et tests. Réserves : écoute et publication des OGG (propriétaire / AG-15), fusion du manifeste, `run.sh` vert dépendant de la correction de T-010. Pas de déclaration ACCEPTÉ par AG-09.
