# T-014 — Preuves (AG-05, 18/12/2026)

Statut proposé : LIVRÉ (à contrôler par AG-09), prêt pour validation AG-00.

## Inventaire à la reprise

Déjà présents : `tools/anim/ub_anim_catalog.py` (53 entrées : 36 P1, 17 P2, poses, marqueurs), `src/client/Animation/{AnimationPlayer,Runtime}.luau`, `tests/Anim.spec.luau` (12 tests). Ajoutés dans cette reprise : `tools/anim/ub_anim_build.py`, `tools/anim/ub_anim_manifest.py`, les 51 FBX, `assets/source/animation/` (rig .blend, measures.json), `T-014-manifest-ajouts.json`.

## Voie de production

Script Blender reproductible : `blender -b -P tools/anim/ub_anim_build.py` (Blender 4.5), puis `python tools/anim/ub_anim_manifest.py`. Rig R6 à 6 os (Torso, Head, Right Arm, Left Arm, Right Leg, Left Leg) aux dimensions R6 (torse 2x2x1, membres 1x2x1), 60 FPS, un FBX par animation (armature seule, sans leaf bones, FBX Unit Scale, Up Y, Forward Z comme T-013). Rotations validées numériquement dans Blender (bras 90/0 vers l'avant, 90/90 vers l'extérieur, 180 vers le haut, lean vers l'avant, jambes écartées). Chaque FBX est ré-importé et sa durée relue (colonne « FBX relu »).

## Résultats

- 51 animations exportées (36 P1 + 15 P2) au statut `exporte`, `roblox_asset_id` vide.
- 2 caméras P2 (`RubberBrawlerColossusFist_Camera`, `VoidSorcererImplosion_Camera`) : `a_produire`, placeholder PH-A (une trajectoire de caméra n'est pas une animation de rig R6 ; repli : orbite scriptée côté client, comme prévu par alpha-assets.md).
- Entrée `UB_Anim_Placeholder_Default` (placeholder, fichier null) ajoutée.
- Critère 1 : manifeste existant + 54 ajouts fusionnés en mémoire : `validate_manifest` renvoie 0 erreur. Les ajouts sont dans `T-014-manifest-ajouts.json`, non fusionnés (AG-15). `check_source.py` OK (aucun rbxassetid en dur, critère 5). Le code de `run.sh` n'est pas 0 à cause des fichiers d'autres tâches (voir réserves).
- Critère 2 : 36/36 P1 `exporte`. Critère 3 : écart ≤ 0 frame partout (tableau). Critère 4 : tests Lune du lecteur 12/12 verts (repli PH-A, durée conservée, arrêt propre, hit-stop, clip réel).
- Critère 6 : origine = keyframes écrites dans le catalogue par l'équipe, outil Blender 4.5 en ligne de commande, licence « création originale » dans chaque entrée (CTR-PI-01/02).

## Contrôles sur mes fichiers

StyLua `--check src/client/Animation tests/Anim.spec.luau` : OK. Selene sur les mêmes fichiers : 0 erreur, 0 avertissement. Tests Lune `Anim` : 12 ok.

## Durées par animation

| ID | Prio | Config (f) | Durée (s) | FBX relu (s) | Écart (f) | Boucle | Marqueurs | Statut |
|---|---|---|---|---|---|---|---|---|
| UB_Anim_CommonHitReact_Front | P1 | 27 | 0.45 | 0.45 | 0.0 | non | Impact@0, RecoveryEnd@27 | exporte |
| UB_Anim_CommonHitReact_Back | P1 | 27 | 0.45 | 0.45 | 0.0 | non | Impact@0, RecoveryEnd@27 | exporte |
| UB_Anim_CommonKnockback_Default | P2 | 18 | 0.3 | 0.3 | 0.0 | oui |  | exporte |
| UB_Anim_CommonWakeUp_Default | P1 | 24 | 0.4 | 0.4 | 0.0 | non | Start@0, RecoveryEnd@24 | exporte |
| UB_Anim_CommonGuardBreak_Default | P1 | 90 | 1.5 | 1.5 | 0.0 | oui | Impact@0 | exporte |
| UB_Anim_CommonGrabbed_Default | P2 | 30 | 0.5 | 0.5 | 0.0 | oui |  | exporte |
| UB_Anim_MvpVictoryPose_Default | P1 | 300 | 5.0 | 5.0 | 0.0 | non | PoseReached@30, End@300 | exporte |
| UB_Anim_RubberBrawlerM1_Hit1 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_RubberBrawlerM1_Hit2 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_RubberBrawlerM1_Hit3 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_RubberBrawlerM1_Hit4 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_VoidSorcererM1_Hit1 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_VoidSorcererM1_Hit2 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_VoidSorcererM1_Hit3 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_VoidSorcererM1_Hit4 | P1 | 21 | 0.35 | 0.35 | 0.0 | non | Impact@6, ActiveEnd@12, RecoveryEnd@21 | exporte |
| UB_Anim_RubberBrawlerHeavy_Strike | P1 | 60 | 1.0 | 1.0 | 0.0 | non | Impact@27, ActiveEnd@36, RecoveryEnd@60 | exporte |
| UB_Anim_VoidSorcererHeavy_Strike | P1 | 60 | 1.0 | 1.0 | 0.0 | non | Impact@27, ActiveEnd@36, RecoveryEnd@60 | exporte |
| UB_Anim_RubberBrawlerGuard_Idle | P1 | 60 | 1.0 | 1.0 | 0.0 | oui |  | exporte |
| UB_Anim_VoidSorcererGuard_Idle | P1 | 60 | 1.0 | 1.0 | 0.0 | oui |  | exporte |
| UB_Anim_RubberBrawlerDash_Offensive | P2 | 21 | 0.35 | 0.35 | 0.0 | non | Launch@6, RecoveryEnd@21 | exporte |
| UB_Anim_RubberBrawlerDash_Defensive | P2 | 18 | 0.3 | 0.3 | 0.0 | non | Launch@4, RecoveryEnd@18 | exporte |
| UB_Anim_RubberBrawlerDash_Lateral | P2 | 15 | 0.25 | 0.25 | 0.0 | non | Launch@5, RecoveryEnd@15 | exporte |
| UB_Anim_VoidSorcererDash_Offensive | P2 | 21 | 0.35 | 0.35 | 0.0 | non | Vanish@6, RecoveryEnd@21 | exporte |
| UB_Anim_VoidSorcererDash_Defensive | P2 | 18 | 0.3 | 0.3 | 0.0 | non | Vanish@5, RecoveryEnd@18 | exporte |
| UB_Anim_VoidSorcererDash_Lateral | P2 | 13 | 0.2167 | 0.2167 | 0.0 | non | Vanish@5, RecoveryEnd@13 | exporte |
| UB_Anim_RubberBrawlerSlingFist_Cast | P1 | 48 | 0.8 | 0.8 | 0.0 | non | Impact@21, ActiveEnd@36, RecoveryEnd@48 | exporte |
| UB_Anim_RubberBrawlerSpringBarrage_Start | P1 | 21 | 0.35 | 0.35 | 0.0 | non | LoopStart@21 | exporte |
| UB_Anim_RubberBrawlerSpringBarrage_Loop | P1 | 9 | 0.15 | 0.15 | 0.0 | oui | Hit@0, Hit@4 | exporte |
| UB_Anim_RubberBrawlerSpringBarrage_End | P1 | 9 | 0.15 | 0.15 | 0.0 | non | RecoveryEnd@9 | exporte |
| UB_Anim_RubberBrawlerElasticGrapple_Cast | P1 | 24 | 0.4 | 0.4 | 0.0 | non | Impact@24 | exporte |
| UB_Anim_RubberBrawlerElasticGrapple_Pull | P1 | 15 | 0.25 | 0.25 | 0.0 | non | PullEnd@15 | exporte |
| UB_Anim_RubberBrawlerElasticGrapple_Headbutt | P1 | 12 | 0.2 | 0.2 | 0.0 | non | Impact@6, RecoveryEnd@12 | exporte |
| UB_Anim_RubberBrawlerMeteorSpring_Crouch | P1 | 30 | 0.5 | 0.5 | 0.0 | non | Launch@30 | exporte |
| UB_Anim_RubberBrawlerMeteorSpring_Air | P1 | 30 | 0.5 | 0.5 | 0.0 | non | Land@30 | exporte |
| UB_Anim_RubberBrawlerMeteorSpring_Land | P1 | 18 | 0.3 | 0.3 | 0.0 | non | Impact@0, RecoveryEnd@18 | exporte |
| UB_Anim_RubberBrawlerColossusFist_Cast | P1 | 42 | 0.7 | 0.7 | 0.0 | non | Impact@42 | exporte (repris le 20/12/2026, voir plus bas) |
| UB_Anim_RubberBrawlerColossusFist_Whiff | P2 | 60 | 1.0 | 1.0 | 0.0 | non | Impact@6, RecoveryEnd@60 | exporte |
| UB_Anim_RubberBrawlerColossusFist_Caster | P1 | 150 | 2.5 | 2.5 | 0.0 | non | LaunchHit@12, FistForms@24, Slam@84, Impact@114, End@150 | exporte |
| UB_Anim_RubberBrawlerColossusFist_Victim | P1 | 150 | 2.5 | 2.5 | 0.0 | non | Launched@12, Slam@84, Impact@114, End@150 | exporte |
| UB_Anim_RubberBrawlerColossusFist_Camera | P2 | 150 | - | - | - | non | - | a_produire (caméra) |
| UB_Anim_VoidSorcererPullOrb_Cast | P1 | 36 | 0.6 | 0.6 | 0.0 | non | Impact@21, RecoveryEnd@36 | exporte |
| UB_Anim_VoidSorcererRepulseWave_Cast | P1 | 36 | 0.6 | 0.6 | 0.0 | non | Impact@18, ActiveEnd@24, RecoveryEnd@36 | exporte |
| UB_Anim_VoidSorcererVoidStep_Cast | P2 | 18 | 0.3 | 0.3 | 0.0 | non | Vanish@9, RecoveryEnd@18 | exporte |
| UB_Anim_VoidSorcererFracture_Cast | P1 | 48 | 0.8 | 0.8 | 0.0 | non | Impact@24, RecoveryEnd@48 | exporte |
| UB_Anim_VoidSorcererImplosion_Cast | P1 | 48 | 0.8 | 0.8 | 0.0 | non | Impact@48 | exporte |
| UB_Anim_VoidSorcererImplosion_Whiff | P2 | 60 | 1.0 | 1.0 | 0.0 | non | Impact@10, RecoveryEnd@60 | exporte |
| UB_Anim_VoidSorcererImplosion_Caster | P1 | 150 | 2.5 | 2.5 | 0.0 | non | Start@0, Fold@30, Release@108, End@150 | exporte |
| UB_Anim_VoidSorcererImplosion_Victim | P1 | 150 | 2.5 | 2.5 | 0.0 | non | Fold@30, Release@108, End@150 | exporte |
| UB_Anim_VoidSorcererImplosion_Camera | P2 | 150 | - | - | - | non | - | a_produire (caméra) |
| UB_Anim_RubberBrawlerSpawn_Default | P2 | 90 | 1.5 | 1.5 | 0.0 | non | End@90 | exporte |
| UB_Anim_RubberBrawlerDeath_Default | P2 | 90 | 1.5 | 1.5 | 0.0 | non | End@90 | exporte |
| UB_Anim_VoidSorcererSpawn_Default | P2 | 90 | 1.5 | 1.5 | 0.0 | non | End@90 | exporte |
| UB_Anim_VoidSorcererDeath_Default | P2 | 90 | 1.5 | 1.5 | 0.0 | non | End@90 | exporte |

Les marqueurs (frames à 60 FPS) ne sont pas portés par le FBX : ils sont dans `mesures.marqueurs_frames` du manifeste et `assets/source/animation/measures.json`. Ils sont cosmétiques (VFX, sons) ; l'impact est décidé par le serveur (AG-04).

## Réserves

1. Publication Roblox et import Animation Importer : action du propriétaire. Il faut notamment confirmer que l'Animation Importer accepte ces FBX sur un rig R6 (noms d'os Torso/Head/Right Arm/Left Arm/Right Leg/Left Leg). Repli : recréer dans l'Animation Editor à partir des poses du catalogue.
2. Aucun rendu visuel vu (les agents ne voient pas) : contrôle visuel par le propriétaire en Studio. Poses vérifiées par géométrie seulement.
3. Le torse pivote autour de son centre (RootJoint R6) : les pieds peuvent décoller légèrement en forte inclinaison ; ajustement possible après revue visuelle.
4. `bash tools/check/run.sh` n'est pas à 0 : StyLua, Selene et 5 tests `FighterKits` échouent sur des fichiers de T-010 (travail en cours d'un autre agent), hors périmètre T-014.
5. Fusion des ajouts dans `assets/manifest.json` et régénération de `Assets.luau` : AG-15. Les FBX pèsent peu (voir `taille_octets` de measures.json).

## Mise à jour du 20/12/2026 : Poing Colosse à 0,7 s (AG-05)

Décision du propriétaire du 20/12/2026 (CdCF v0.2, FON-CHR-002, HYP-T006-03) : activation de l'ultime du Rubber Brawler de 0,6 s à 0,7 s. Le code passe `Activation` à 0.7 (autre agent). Seule `UB_Anim_RubberBrawlerColossusFist_Cast` est reprise.

- Modification : `tools/anim/ub_anim_catalog.py`, entrée `ColossusFist_Cast` : 36 f -> 42 f ; poses clés conservées, instants proportionnels (24 -> 28, 36 -> 42) ; marqueur `Impact` 36 -> 42 (0,7 s à 60 FPS).
- Commande : `"C:\Program Files\Blender Foundation\Blender 4.5\blender.exe" -b -P tools/anim/ub_anim_build.py -- --only UB_Anim_RubberBrawlerColossusFist_Cast`
- Durée mesurée (FBX relu après ré-import) : 0,7000 s, 42 f, écart 0 frame. Plage d'actions relue : 1 à 43 (43 échantillons, 42 intervalles).
- FBX `assets/export/animation/UB_Anim_RubberBrawlerColossusFist_Cast.fbx` : 72 348 octets, SHA-256 `4b19595dd34f89fe734bf01778708e93a5594b83816a761f3eac79108df9ff27` (ancien : 69 420 octets, `c0a390f05617f608bf7dcd6e00a14d4fbe0e8a6aac7c4a250ce74e15a50110fe`).
- Reproductibilité : l'octet-à-octet du FBX n'est pas stable (l'en-tête FBX contient un horodatage de création : deux exécutions identiques donnent deux SHA différents, déjà vrai pour l'ancienne version). Contrôle sur le contenu : après ré-import, 69 courbes d'animation, empreinte des valeurs de clés identique entre deux générations successives (`a43f2e1756e5440f`), et, avec l'ancien catalogue à 36 f, identique à l'ancien FBX versionné (`55b93fb8c0b72877`), ce qui confirme que la chaîne reproduit l'existant.
- `assets/source/animation/measures.json` : entrée mise à jour (42 f, 0,7 s, marqueur Impact@42). `UB_Anim_R6Rig.blend` : le mode `--only` réécrit le .blend avec une seule action ; il a été restauré à l'identique (version du 18/12). Il sera régénéré complet au prochain build intégral (`blender -b -P tools/anim/ub_anim_build.py`).
- Manifeste : non modifié. Entrée de remplacement dans `docs/03-Suivi/rapports/T-014-maj-PoingColosse-manifest.json` (AG-15).
- Marqueurs et code : `src/client/Animation/AnimationPlayer.luau` reçoit `onMarker` (noms) et `markerTimes` (instants en s, repli PH-A) de l'appelant ; aucun appelant dans `src/**` ne nomme de marqueur pour ce clip (`FighterController` joue `Anim.play(humanoid, animId, { duration = ability.Activation })`). Le clip est donc étiré à `Activation` : à 0.7 dans la configuration, vitesse 1,0 ; tant que la configuration reste à 0.6, il serait ralenti de 1/7. Le nom `Impact` ne change pas, seule sa position (0,7 s) : aucun changement de code requis.
- Animations dépendantes, non modifiées : `ColossusFist_Whiff` (60 f) et `_Caster` (150 f) commencent par la pose finale de `_Cast` (inchangée), donc enchaînement sans saut ; elles démarrent maintenant à 0,7 s (échec : récupération 0,70 à 1,70 s, déjà dans la fiche de design) ; pas de boucle de maintien ni de transition propre à ce clip. `UB_Anim_RubberBrawlerColossusFist_Camera` (150 f, a_produire) et l'orbite scriptée de T-010 : cinématique de 2,5 s à partir de 0,7 s (3,2 s au total), à décaler côté T-010. `_Victim` (150 f) idem.
- Manifeste : `validate_assets.py` sans erreur (manifeste inchangé).
- Non testé : rendu visuel et import Animation Importer (réserve R1 inchangée).
