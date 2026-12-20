# T-016 — Preuves : sons de l'Alpha

| Champ | Valeur |
|---|---|
| Agent | AG-07 |
| Date | 17/12/2026 |
| Statut proposé | prêt pour validation (à contrôler par AG-09, intégration AG-15) |

## 1. Méthode (fal.ai abandonné le 16/12/2026)

Tous les sons sont synthétisés localement par `tools/audio/synth.py` (numpy seul, aucun réseau, aucune banque, aucune voix) : source `studio`, aucun coût fal, `cout_usd` sans objet, critère 5 trivialement satisfait (dépense 0). Export OGG Vorbis mono 44,1 kHz par `tools/audio/export_ogg.py` (dépendance : `pip install soundfile`, libsndfile avec Vorbis ; aucun ffmpeg sur la machine).

## 2. Liste produite et correspondance avec `alpha-assets.md`

La fiche annonce 41 entrées (18 P1, 23 P2). Constat : 40 sons SFX (17 P1 et 23 P2 hors Blip) + `UB_SFX_Placeholder_Blip` (18e P1) = 41 ; `UB_Sfx_Placeholder_Silent` (PH-S0) s'y ajoute comme entrée sans fichier. Correspondance 1 pour 1 : `UB_SFX_X_Y` devient `UB_Sfx_X_Y`. Manquaient au 16/12 : `UB_Sfx_Placeholder_Silent` (entrée de manifeste seulement) et l'export OGG ; les 41 WAV existaient. Aucun son d'interface ni de hub n'est demandé par la fiche (exclus : musique et FON-AUD-003, vague B) ; les trois sons de décompte et de fin de round (`MatchCountdown_Tick`, `MatchCountdown_Fight`, `MatchRound_End`) font partie de la liste et sont produits.

| ID | Prio. | Statut manifeste | Type | Durée (s) | Pic (dBFS) | RMS (dBFS) | Repli déclaré |
|---|---|---|---|---|---|---|---|
| UB_Sfx_Placeholder_Silent | PH-S0 | placeholder | silence | — | — | — | — |
| UB_Sfx_Placeholder_Blip | P1 | placeholder | effet | 0.12 | -3.0 | -12.69 | — |
| UB_Sfx_CommonHit_Light | P1 | exporte | effet | 0.16 | -3.0 | -15.34 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonHit_Heavy | P1 | exporte | effet | 0.5 | -3.0 | -16.19 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonBlock_Default | P1 | exporte | effet | 0.25 | -3.0 | -19.17 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonGuardBreak_Default | P1 | exporte | effet | 0.9 | -3.0 | -21.8 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonParry_Default | P1 | exporte | effet | 0.45 | -3.0 | -19.82 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonRelease_Default | P1 | exporte | effet | 0.6 | -3.0 | -17.84 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_UltReady_Default | P1 | exporte | effet | 1.1 | -3.0 | -16.79 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonWhiff_Default | P2 | exporte | effet | 0.22 | -3.0 | -17.56 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_CommonWallImpact_Default | P2 | exporte | effet | 0.6 | -3.0 | -15.59 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_CommonKO_Default | P2 | exporte | effet | 1.4 | -3.0 | -16.61 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_MatchCountdown_Tick | P2 | exporte | effet | 0.1 | -3.0 | -14.66 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_MatchCountdown_Fight | P2 | exporte | effet | 0.6 | -3.0 | -15.93 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_MatchRound_End | P2 | exporte | effet | 1.3 | -3.0 | -16.88 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerHeavy_Charge | P1 | exporte | effet | 1.0 | -3.0 | -13.91 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerSlingFist_Stretch | P1 | exporte | effet | 0.7 | -3.0 | -15.67 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerElasticGrapple_Stretch | P1 | exporte | effet | 1.0 | -3.0 | -15.45 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerMeteorSpring_Compress | P1 | exporte | effet | 0.9 | -3.0 | -12.45 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerColossusFist_Inflate | P1 | exporte | effet | 2.6 | -3.0 | -15.03 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerM1_Swing | P2 | exporte | effet | 0.2 | -3.0 | -14.87 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_RubberBrawlerM1_FinisherTwang | P2 | exporte | effet | 0.5 | -3.0 | -15.71 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_RubberBrawlerDash_Twang | P2 | exporte | effet | 0.35 | -3.0 | -14.09 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_RubberBrawlerSlingFist_Snap | P2 | exporte | effet | 0.55 | -3.0 | -19.05 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerElasticGrapple_Snap | P2 | exporte | effet | 0.45 | -3.0 | -22.18 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerSpringBarrage_Loop | P2 | exporte | boucle | 1.6 | -3.0 | -17.69 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerMeteorSpring_Impact | P2 | exporte | effet | 1.0 | -3.0 | -17.03 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerColossusFist_Impact | P2 | exporte | effet | 1.8 | -3.0 | -18.21 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_RubberBrawlerSpawn_Bounce | P2 | exporte | effet | 1.4 | -3.0 | -21.8 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_RubberBrawlerDeath_Default | P2 | exporte | effet | 1.5 | -3.0 | -14.37 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_VoidSorcererHeavy_Charge | P1 | exporte | effet | 1.0 | -3.0 | -13.94 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererPullOrb_Hum | P1 | exporte | boucle | 4.0 | -3.0 | -10.62 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererVoidStep_Zip | P1 | exporte | effet | 0.7 | -3.0 | -16.55 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererFracture_Crackle | P1 | exporte | effet | 1.0 | -3.0 | -18.47 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererImplosion_Charge | P1 | exporte | effet | 2.8 | -3.0 | -13.72 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererM1_Swing | P2 | exporte | effet | 0.2 | -3.0 | -17.24 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_VoidSorcererDash_Zip | P2 | exporte | effet | 0.4 | -3.0 | -14.1 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_VoidSorcererRepulseWave_Blast | P2 | exporte | effet | 0.9 | -3.0 | -17.85 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererFracture_Shatter | P2 | exporte | effet | 1.2 | -3.0 | -21.39 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererImplosion_Release | P2 | exporte | effet | 2.2 | -3.0 | -18.44 | UB_Sfx_Placeholder_Blip |
| UB_Sfx_VoidSorcererSpawn_Rift | P2 | exporte | effet | 1.5 | -3.0 | -17.23 | UB_Sfx_Placeholder_Silent |
| UB_Sfx_VoidSorcererDeath_Default | P2 | exporte | effet | 1.5 | -3.0 | -18.47 | UB_Sfx_Placeholder_Silent |
Statut : 40 sons `exporte` (dont 17 P1) ; `UB_Sfx_Placeholder_Blip` au statut `placeholder` avec son fichier exporté (livré en premier, 18e P1) ; `UB_Sfx_Placeholder_Silent` `placeholder` sans fichier. Les 18 P1 sont donc au statut `exporte` ou, pour Blip, `placeholder` avec fichier (critère 2).

## 3. Loudness, crêtes, durées, boucles (critère 3)

- Normalisation : pic cible -3 dBFS sur tous les sons (valeur contrôlée sur le WAV ; seuil d'alerte -1 dBFS contrôlé sur l'OGG ré-décodé). Aucun écrêtage.
- RMS de -22,2 à -10,6 dBFS (dispersion voulue : un son bref et sec n'a pas le même niveau qu'un grondement long). L'équilibrage perceptif passe par `Volume` de chaque son dans `src/shared/Config/Audio.luau` et par les groupes (effets 1, interface 0,8, musique 0,5), à régler à l'écoute par le propriétaire ([EQ]). Pas de mesure LUFS (aucun outil installé) : le RMS est la mesure disponible.
- Durées : effets de 0,10 s à 2,8 s (max `UB_Sfx_VoidSorcererImplosion_Charge`), tous ≤ 3 s ; boucles `UB_Sfx_RubberBrawlerSpringBarrage_Loop` 1,6 s et `UB_Sfx_VoidSorcererPullOrb_Hum` 4,0 s, ≤ 8 s.
- Boucles : queue repliée sur le début (Barrage) et fréquences à cycles entiers (Hum) ; `export_ogg.py` contrôle le saut entre dernier et premier échantillon (≤ 5 % du pic) : OK. Réserve : la boucle d'un OGG Vorbis peut laisser un très léger blanc d'encodage au bouclage ; à écouter en Studio.
- `python tools/audio/export_ogg.py` : 42 entrées, 0 échec. Format `.ogg`, `assets/export/audio/` (41 fichiers, 428 Ko).

## 4. Reproductibilité

Graine par son = CRC32 de l'id (`synth.py`). Régénération complète dans un dossier temporaire le 17/12/2026 : les 41 WAV sont identiques bit à bit (md5) à `assets/source/audio/`. Les OGG ne sont pas identiques bit à bit d'une exécution à l'autre (numéro de série de flux aléatoire de Vorbis) mais décodent aux mêmes échantillons : la référence reproductible est le WAV.

## 5. Manifeste

`assets/manifest.json` non modifié. Les 42 entrées au schéma du validateur sont dans `docs/03-Suivi/rapports/T-016-manifest-ajouts.json` pour fusion par AG-15. Vérification : fusion simulée dans une copie, `python tools/check/validate_assets.py --manifest <copie>` retourne « manifeste valide (51 entrée(s)) » (9 entrées existantes + 42). Placeholder déclaré : Silent (PH-S0) pour les 10 sons secondaires sans repli sonore, Blip (PH-S1) pour les autres, conformément à `alpha-assets.md`. Les renvois vers un autre son (ex. `UB_Sfx_CommonHit_Heavy`) sont gérés par le lecteur via `Config.Audio.Sounds[id].Fallback`.

## 6. Lecteur client et configuration (critères 4 et 6)

- `src/client/Audio/AudioPlayer.luau` : logique pure (dépendances injectées). `src/client/Audio/Runtime.luau` : branchement Roblox (SoundService, SoundGroup `UB_Sfx` / `UB_Ui` / `UB_Music` créés si absents, repris si T-012 les a créés).
- API `Runtime` : `play(soundId, target?, options?) -> Handle`, `stop(soundId?, group?)`, `stopAll()`, `setGroupVolume(group, v)`, `getGroupVolume(group)`.
  - `target` : BasePart ou Attachment (spatial), Vector3 (position du monde), nil (non spatial). Les sons du groupe `Ui` ne sont jamais spatialisés.
  - `options` : `volume` et `pitch` (multiplicateurs), `priority` (clé de `Config.Audio.Priority`), `spatial = false`, `onEnd(completed)`.
  - `Handle` : `soundId`, `placeholder`, `audible`, `isPlaying()`, `stop()`.
- Polyphonie (RG-AUD-02), tout dans `Config/Audio.luau` : MinInterval et MaxPerSound par son, 24 voix au total, limites par groupe, coupure de la voix la moins prioritaire puis la plus éloignée, refus d'un nouveau son moins important, libération de sécurité des voix non bouclées.
- Aucun `rbxassetid` : le contenu vient de `Assets.get` ; `tools/check/check_source.py` passe (aucun nombre en dur hors Config).
- `src/shared/Config/Audio.luau` existait (T-016, 16/12) : non modifié ici. `Config/init.luau` ne le référence pas (hors fichiers autorisés) : le requérir par `Shared.Config.Audio`.
- Tests Lune : `tests/Audio.spec.luau` (21 cas : contenu publié, PH-S0, PH-S1 publié et non publié, renvoi vers un autre son et chaîne, son inconnu, boucle arrêtée, fin naturelle, expiration de sécurité, volume de groupe borné, groupe Ui non spatial, portée, anti-spam, MaxPerSound, plafond de voix et priorité d'une alerte, refus d'un son moins prioritaire, arrêt par groupe, volume d'option) et `tests/AudioConfig.spec.luau` (4 cas : validité des 40 sons, alertes d'ultime au rang maximal, musique sous les effets, chaînes de repli sans cycle).

## 7. Checklist CTR-PI-03 par son

Pour chacun des 41 sons : origine = synthèse originale par `tools/audio/synth.py` (formes d'onde, bruit filtré, enveloppes) ; aucune banque sonore, aucun échantillon tiers, aucune voix ni réplique d'anime, aucun extrait commercial ; licence consignée dans le manifeste (« Création originale ... CTR-PI-03, RG-AUD-04 ») ; commande de régénération consignée dans `prompt_ou_script`. Aucune source douteuse à signaler à AG-00.

## 8. `bash tools/check/run.sh`

Résultat au 17/12/2026 : outils OK, validation du manifeste OK, génération `Assets.luau` OK, tests Python OK, `check_source.py` OK, StyLua OK, Lune 290 réussis / 0 échec, Rojo build OK. **Selene : 1 étape en échec, hors périmètre T-016** : deux avertissements `empty_loop` dans `src/client/Effects/Registry.luau` lignes 62 et 64 (fichier de T-009, interdit de modification ici). Selene est propre sur tous les fichiers de T-016. Le code de sortie global est donc 1 tant que ce fichier n'est pas corrigé par son propriétaire ; le critère 1 sera satisfait dès la correction.

## 9. Points ouverts

1. Aucun son n'est audible en jeu tant que les OGG ne sont pas publiés sur Roblox (`roblox_asset_id` null) : le repli effectif est le silence, y compris pour Blip. Publication par le propriétaire ou AG-15.
2. Écoute par le propriétaire en Studio (ENF-ACC-004) : volumes `[EQ]` et hauteurs de Blip à valider.
3. Qualité artistique : sons synthétiques, suffisants pour l'Alpha ; remplaçables sans changer les ids.
