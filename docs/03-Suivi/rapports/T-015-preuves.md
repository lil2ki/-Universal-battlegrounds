# T-015 — Preuves (VFX de l'Alpha)

| Champ | Valeur |
|---|---|
| Agent | AG-06 |
| Date | 17/12/2026 |
| Statut proposé | prêt pour validation (contrôle AG-09 et revue visuelle du propriétaire requis) |

## 1. Livrables

| Fichier | Rôle |
|---|---|
| `src/shared/Config/Effects.luau` | Réglages (palette, sécurité, accessibilité, secousse, qualité, budget, construction), évènements de combat, catalogue des 45 effets |
| `src/client/Effects/init.luau` | API publique (voir §2) |
| `src/client/Effects/Catalog.luau` | Pur : normalisation des ids, repli PH-V, `%s` = combattant, évènement -> effet |
| `src/client/Effects/Params.luau` | Pur : paramètres effectifs (flashs réduits, qualité, secousse plafonnée) |
| `src/client/Effects/Registry.luau` | Pur : plafonds, évincement P2 par P1, nettoyage garanti |
| `src/client/Effects/Builders.luau` | Instances : Burst, Wave, Zone, Cone, Orb (Part Neon, ParticleEmitter), Trail, Highlight |
| `src/client/Effects/Shake.luau` | Secousse de caméra locale (CameraOffset) |
| `tests/Effects.spec.luau` | 17 tests Lune |
| `tools/vfx/gen_textures.py` | Génère `assets/source/vfx/UB_Vfx_Particle_Soft.png` (PIL, 128x128, local) |
| `tools/vfx/gen_manifest_additions.py` | Génère `docs/03-Suivi/rapports/T-015-manifest-ajouts.json` depuis la configuration |
| `docs/03-Suivi/rapports/T-015-manifest-ajouts.json` | 47 entrées à fusionner par AG-15 : 45 effets (`a_produire`, placeholder `UB_Vfx_Placeholder_Default`), le placeholder, la texture `UB_Vfx_Particle_Soft` (`produit`) |

Écart avec la fiche : `assets/manifest.json` n'est pas modifié (consigne de coordination : AG-15 fusionne le fichier d'ajouts). La texture est sous `assets/source/vfx/` (et non `assets/export/vfx/`) : aucun export Roblox n'est possible sans publication. Aucun appel fal.ai.

## 2. API pour CombatFx (T-009), T-010 et T-011

```lua
local Effects = require(Client.Effects)
Effects.play(effectId, target, options?)   -- handle | nil
Effects.playKind(kind, target, options?)   -- kind = clé de CombatFx : Hit, HitHeavy, Blocked, GuardBreak, Parry, Release, WallImpact, KO, HeavyCharge
Effects.stop(handle)                       -- idempotent
Effects.stopAll()                          -- fin de match
Effects.has(id) ; Effects.ids() ; Effects.liveCount()
```

- `target` : `CFrame`, `Vector3`, `BasePart` ou `Attachment`. Une pièce ou un attachement est suivi (soudure) si l'effet est `Follow` (charges, traînées, highlights).
- `options` : `{ duration = <s, durée serveur>, fighterId = "RubberBrawler" | "VoidSorcerer" }`. `fighterId` remplace `%s` (`UB_Vfx_%sHeavy_Charge`).
- Les ids anciens `UB_VFX_...` des configurations T-006 et T-009 sont normalisés en `UB_Vfx_...`. Un id inconnu joue le repli PH-V.
- Retour `nil` : effet ignoré (décoratif en qualité Low, ou plafond atteint pour un P2). Un P1 n'est jamais refusé.
- Cône : orienté vers l'avant (-Z) du `CFrame` ou de la pièce. Disques et zones : le `CFrame` est au sol.
- Réglages lus dans `Input/Preferences` : `flashReduction`, `cameraShake` (`On`/`Off`), `vfxQuality` (`Auto`/`Low`/`Medium`/`High`).
- Branchement suggéré dans `CombatFx.spawn` : `Effects.playKind(kind, position, { fighterId = fighterId })` à la place de la sphère PH-V (modification hors périmètre T-015, à faire par T-009/AG-15).

## 3. Critères de la fiche

| # | Critère | Résultat |
|---|---|---|
| 1 | `bash tools/check/run.sh` code 0 | OK : « toutes les vérifications passent » (309 tests Lune, dont 17 pour Effects) |
| 2 | 19/19 P1 ont un module ; P2 jouent PH-V ou sont décoratifs | OK dans le code : chaque effet a une famille de construction ; 11 effets « aucun » sont `Decorative` (ignorés en qualité Low). Rendu à confirmer en Studio |
| 3 | Tests : id du manifeste -> module ; repli PH-V ; flashs ; secousse <= 0,3 s | OK (`tests/Effects.spec.luau`) ; le test lit `T-015-manifest-ajouts.json` et `assets/manifest.json` après fusion |
| 4 | Aucune instance après la durée | OK sur la logique (Registry, planificateur factice) ; en jeu : `Registry` + `Debris:AddItem(conteneur, durée + marge)` ; un seul `Folder` détruit par effet. À confirmer en Studio (compter `workspace.UB_Effects`) |
| 5 | Pas de `rbxassetid`, pas de nombre réglable en dur | OK : `check_source.py` (aucun nombre hors 0 et 1 dans `src/client/Effects`) ; texture via `Assets` (repli : texture intégrée Roblox déclarée dans la configuration) |
| 6 | Checklist CTR-PI / CTR-ROB-01 | Voir §5 |

Validation du manifeste avec les ajouts fusionnés (copie temporaire, `assets/manifest.json` intact) : `validate_assets : manifeste valide (56 entrée(s))`.

## 4. Correspondance des identifiants et catalogue

Règle : `UB_VFX_X_Y` (alpha-assets.md) devient `UB_Vfx_X_Y` ; les lignes groupées sont éclatées (Dash x3, VoidStep Vanish/Appear, Implosion Fold/Release, Dash du Void Sorcerer x4, Spawn_Rift / Death_Shatter).

| alpha-assets.md | Manifeste | Prio | Famille | Forme | Rayon / portée | Durée (s) | Drapeaux |
|---|---|---|---|---|---|---|---|
| `UB_VFX_CommonHitSpark_Light` | `UB_Vfx_CommonHitSpark_Light` | P1 | Burst | Ball | 1 | 0.2 | - |
| `UB_VFX_CommonHitSpark_Heavy` | `UB_Vfx_CommonHitSpark_Heavy` | P1 | Burst | Ball | 2 | 0.3 | - |
| `UB_VFX_CommonGuardSpark_Default` | `UB_Vfx_CommonGuardSpark_Default` | P1 | Burst | Disc | 1.5 | 0.2 | - |
| `UB_VFX_CommonGuardBreak_Default` | `UB_Vfx_CommonGuardBreak_Default` | P1 | Wave | Disc | 3 | 0.5 | - |
| `UB_VFX_CommonParryFlash_Default` | `UB_Vfx_CommonParryFlash_Default` | P1 | Burst | Ball | 2 | 0.1 | Flash |
| `UB_VFX_CommonReleaseWave_Default` | `UB_Vfx_CommonReleaseWave_Default` | P1 | Wave | Ball | 10 | 0.4 | - |
| `UB_VFX_CommonCrater_Default` | `UB_Vfx_CommonCrater_Default` | P2 | Zone | Disc | 3 | 4 | Decorative |
| `UB_VFX_CommonDust_Impact` | `UB_Vfx_CommonDust_Impact` | P2 | Burst | Disc | 2 | 0.5 | Decorative |
| `UB_VFX_CommonInvuln_Shimmer` | `UB_Vfx_CommonInvuln_Shimmer` | P2 | Highlight | - | 1 | 0.5 | - |
| `UB_VFX_UltReady_Aura` | `UB_Vfx_UltReady_Aura` | P2 | Highlight | - | 1 | 1.5 | - |
| `UB_VFX_MvpVictoryPose_Default` | `UB_Vfx_MvpVictoryPose_Default` | P2 | Burst | Ball | 4 | 1.5 | Decorative |
| `UB_VFX_RubberBrawlerHeavy_Charge` | `UB_Vfx_RubberBrawlerHeavy_Charge` | P1 | Orb | Ball | 1.2 | 0.45 | Telegraph |
| `UB_VFX_RubberBrawlerM1_FinisherRing` | `UB_Vfx_RubberBrawlerM1_FinisherRing` | P2 | Wave | Disc | 3 | 0.3 | Decorative |
| `UB_VFX_RubberBrawlerDash_Offensive` | `UB_Vfx_RubberBrawlerDash_Offensive` | P2 | Trail | - | 1 | 0.3 | - |
| `UB_VFX_RubberBrawlerDash_Defensive` | `UB_Vfx_RubberBrawlerDash_Defensive` | P2 | Trail | - | 1 | 0.25 | - |
| `UB_VFX_RubberBrawlerDash_Lateral` | `UB_Vfx_RubberBrawlerDash_Lateral` | P2 | Trail | - | 1 | 0.25 | - |
| `UB_VFX_RubberBrawlerSlingFist_Trail` | `UB_Vfx_RubberBrawlerSlingFist_Trail` | P2 | Trail | - | 1 | 0.4 | Decorative |
| `UB_VFX_RubberBrawlerSpringBarrage_Pistons` | `UB_Vfx_RubberBrawlerSpringBarrage_Pistons` | P1 | Cone | - | 10 | 1.55 | Telegraph |
| `UB_VFX_RubberBrawlerElasticGrapple_Snap` | `UB_Vfx_RubberBrawlerElasticGrapple_Snap` | P2 | Burst | Ball | 1.5 | 0.25 | - |
| `UB_VFX_RubberBrawlerMeteorSpring_Coil` | `UB_Vfx_RubberBrawlerMeteorSpring_Coil` | P2 | Zone | Disc | 10 | 1 | Telegraph |
| `UB_VFX_RubberBrawlerMeteorSpring_Shockwave` | `UB_Vfx_RubberBrawlerMeteorSpring_Shockwave` | P1 | Wave | Ball | 10 | 0.4 | - |
| `UB_VFX_RubberBrawlerColossusFist_Aura` | `UB_Vfx_RubberBrawlerColossusFist_Aura` | P1 | Cone | - | 18 | 0.6 | Telegraph |
| `UB_VFX_RubberBrawlerColossusFist_Shockwave` | `UB_Vfx_RubberBrawlerColossusFist_Shockwave` | P2 | Wave | Ball | 8 | 0.5 | - |
| `UB_VFX_RubberBrawlerSpawn_Bounce` | `UB_Vfx_RubberBrawlerSpawn_Bounce` | P2 | Burst | Ball | 3 | 0.5 | Decorative |
| `UB_VFX_VoidSorcererHeavy_Charge` | `UB_Vfx_VoidSorcererHeavy_Charge` | P1 | Orb | Ball | 1.2 | 0.45 | Telegraph |
| `UB_VFX_VoidSorcererPullOrb_Projectile` | `UB_Vfx_VoidSorcererPullOrb_Projectile` | P1 | Orb | Ball | 2 | 1 | - |
| `UB_VFX_VoidSorcererPullOrb_Zone` | `UB_Vfx_VoidSorcererPullOrb_Zone` | P1 | Zone | Disc | 8 | 1.5 | Telegraph |
| `UB_VFX_VoidSorcererRepulseWave_Wave` | `UB_Vfx_VoidSorcererRepulseWave_Wave` | P1 | Wave | Ball | 10 | 0.4 | - |
| `UB_VFX_VoidSorcererVoidStep_Vanish` | `UB_Vfx_VoidSorcererVoidStep_Vanish` | P1 | Wave | Disc | 3 | 0.3 | - |
| `UB_VFX_VoidSorcererVoidStep_Appear` | `UB_Vfx_VoidSorcererVoidStep_Appear` | P1 | Wave | Disc | 3 | 0.3 | - |
| `UB_VFX_VoidSorcererVoidStep_Backstab` | `UB_Vfx_VoidSorcererVoidStep_Backstab` | P2 | Highlight | - | 1 | 0.3 | - |
| `UB_VFX_VoidSorcererFracture_Marking` | `UB_Vfx_VoidSorcererFracture_Marking` | P1 | Zone | Disc | 8 | 0.8 | Telegraph |
| `UB_VFX_VoidSorcererFracture_Rupture` | `UB_Vfx_VoidSorcererFracture_Rupture` | P2 | Wave | Disc | 8 | 0.4 | - |
| `UB_VFX_VoidSorcererImplosion_WarningCircle` | `UB_Vfx_VoidSorcererImplosion_WarningCircle` | P1 | Zone | Disc | 7 | 0.8 | Telegraph |
| `UB_VFX_VoidSorcererImplosion_Sphere` | `UB_Vfx_VoidSorcererImplosion_Sphere` | P1 | Orb | Ball | 7 | 0.8 | Telegraph |
| `UB_VFX_VoidSorcererImplosion_Fold` | `UB_Vfx_VoidSorcererImplosion_Fold` | P2 | Orb | Ball | 7 | 1.2 | Flash |
| `UB_VFX_VoidSorcererImplosion_Release` | `UB_Vfx_VoidSorcererImplosion_Release` | P2 | Wave | Ball | 9 | 0.5 | Flash |
| `UB_VFX_VoidSorcererM1_Ripple` | `UB_Vfx_VoidSorcererM1_Ripple` | P2 | Wave | Disc | 2 | 0.25 | Decorative |
| `UB_VFX_VoidSorcererGuard_Disc` | `UB_Vfx_VoidSorcererGuard_Disc` | P2 | Zone | Disc | 2.5 | 1 | - |
| `UB_VFX_VoidSorcererDash_Vanish` | `UB_Vfx_VoidSorcererDash_Vanish` | P2 | Wave | Disc | 2 | 0.2 | - |
| `UB_VFX_VoidSorcererDash_Appear` | `UB_Vfx_VoidSorcererDash_Appear` | P2 | Wave | Disc | 2 | 0.2 | - |
| `UB_VFX_VoidSorcererDash_Ring` | `UB_Vfx_VoidSorcererDash_Ring` | P2 | Wave | Disc | 2.5 | 0.25 | - |
| `UB_VFX_VoidSorcererDash_Afterimage` | `UB_Vfx_VoidSorcererDash_Afterimage` | P2 | Trail | - | 1 | 0.3 | - |
| `UB_VFX_VoidSorcererSpawn_Rift` | `UB_Vfx_VoidSorcererSpawn_Rift` | P2 | Wave | Disc | 3 | 0.6 | Decorative |
| `UB_VFX_VoidSorcererDeath_Shatter` | `UB_Vfx_VoidSorcererDeath_Shatter` | P2 | Burst | Ball | 3 | 0.6 | Decorative |

## 5. Checklist CTR-PI-01 et CTR-ROB-01 (par effet)

Tous les effets partagent les mêmes réponses, vérifiées sur le catalogue : formes géométriques abstraites (disque, sphère, cône plat, traînée, contour), particules génériques (disque flou, étincelles), couleurs de palette du jeu.

| Question | Réponse |
|---|---|
| Reproduit une technique emblématique d'une œuvre protégée (aura, onde, sphère, rayon signature) ? | Non : formes géométriques génériques, aucune silhouette ni animation reconnaissable (CTR-PI-01) |
| Sang, mutilation, contenu choquant ? | Non : aucune teinte rouge de sang ; le rouge `Danger` sert uniquement à la garde brisée et au cercle d'avertissement (CTR-ROB-01) |
| Texture tierce ? | Non : `UB_Vfx_Particle_Soft` générée par `tools/vfx/gen_textures.py` ; les autres effets n'ont aucune texture |
| Licence renseignée au manifeste | Oui, pour les 47 entrées |
| Cache l'adversaire ou donne un avantage ? | Non : `Safety` (transparence >= 0,5 testée, `CanQuery`/`CanCollide`/`CanTouch` faux, cosmétique client) |

Fiche remplie par catégorie, non par effet : à valider par AG-09 et AG-00.

## 6. Mesures de performance transmises à AG-10

Aucune mesure FPS réalisable par un agent (pas de Studio). Plafonds configurés (`Config.Effects.Budget`) : 24 effets vivants, 400 particules cumulées, plafond absolu 48 (les P1 évincent les P2 les plus anciens). Variante allégée `vfxQuality = Low` : particules x0,25, intensité x0,5, effets décoratifs ignorés, lamelles de cône réduites de moitié. Mesure ENF-PERF-001 en combat à 8 joueurs : à faire en Studio (PC-A, PC-B, MOB-A).

## 7. Risques et points ouverts

- Rendu et lisibilité (<= 0,3 s, ENF-VIS-003) : revue visuelle du propriétaire en Studio requise ; aucun effet n'a été vu en jeu.
- Valeurs `[proposé]` à trancher : durées par défaut du catalogue ; plafond de secousse d'ultime (0,6 s, aucun chiffre au CdCF) ; amplitudes de secousse ; `Auto` traité comme `Medium`.
- Effets suivant une cible : la soudure suppose que la pièce suit bien le personnage ; `Highlight` : Roblox limite le nombre de highlights simultanés (prio P2 donc refusés au plafond).
- Textures : seul le disque flou est produit ; il n'est pas publié (placeholder tant que `roblox_asset_id` est nul) ; le repli utilise la texture intégrée de Roblox `sparkles_main`.
- `Config.Combat.Fx.*.Vfx` et `Fighters` utilisent encore `UB_VFX_` : normalisé par `Catalog.normalize` ; AG-15 peut aligner les ids.
- `Config/init.luau` n'expose pas `Effects` (fichier hors périmètre) : le module est requis directement (`Shared.Config.Effects`).
- `stylua src tests` a été exécuté sur l'ensemble du dépôt (formatage seul) ; aucun fichier hors périmètre n'a été modifié volontairement.
