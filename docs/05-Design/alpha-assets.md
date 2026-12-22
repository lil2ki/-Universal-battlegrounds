# Assets requis pour l'Alpha

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` |
| Nommage | Les types s'écrivent comme au manifeste : `UB_Anim_`, `UB_Vfx_`, `UB_Sfx_`, `UB_Mesh_`, `UB_Texture_`, `UB_UI_`, `UB_Icon_` (décisions du 15 et du 16/12/2026). Icônes de capacité : `UB_Icon_<Combattant>_Ability1` à `_Ability4` et `_Ultimate` ; portraits : `UB_UI_Portrait_<Combattant>` ; bandeau MVP : `UB_UI_Banner_Mvp`. |
| Règles | Plan accéléré §5.2 : nommage `UB_<Type>_<Nom>_<Variante>` en PascalCase, entrée dans `assets/manifest.json`, placeholder déclaré, aucun `rbxassetid://` en dur, CTR-PI-01 à 03 |
| Sources | `alpha-gameplay.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` |

## 0. Légende

**Producteurs** : AG-05 (animations), AG-06 (VFX), AG-07 (sons), AG-13 (maillages Blender), AG-14 (icônes, UI, textures : images produites localement par script, fal.ai abandonné le 16/12/2026). AG-15 intègre et vérifie les limites.

**Priorités**
- **P1** : bloquant pour la sortie de l'Alpha. Une règle de lisibilité (RG-CHR-08, RG-ULT-01, ENF-ACC-004, ENF-VIS-003), d'identité (RG-CHR-04) ou un critère d'acceptation dépend de cet asset. Le placeholder sert au développement mais ne suffit pas pour sortir de l'Alpha.
- **P2** : le placeholder est acceptable pour l'Alpha ; l'asset définitif arrive en vague B.

**Placeholders** (le jeu reste jouable sans aucun asset final)

| Code | Placeholder | Déclaration dans le manifeste |
|---|---|---|
| PH-A | Aucune animation : pose R6 par défaut, avec la durée de l'action conservée. Le timing reste lisible grâce au PH-V. | `placeholder: "none"` |
| PH-V | Part `Neon`, transparence 0,5, de la forme et de la taille de la hitbox (ou de la zone), couleur de la palette du combattant (Rubber Brawler : orange ; Void Sorcerer : cyan ; commun : blanc), affichée pendant la phase concernée | `placeholder: "shape:<forme>"` |
| PH-S0 | Silence | `placeholder: "silent"` |
| PH-S1 | `UB_Sfx_Placeholder_Blip`, avec une hauteur différente par usage | `placeholder: "UB_Sfx_Placeholder_Blip"` |
| PH-M | Primitive Roblox (`Part` : Block, Ball ou Cylinder) | `placeholder: "primitive:<forme>"` |
| PH-I | `TextLabel` : nom court de l'action + couleur du combattant | `placeholder: "text"` |

**Limites** (vérifiées par `validate_assets.py`) : textures ≤ 1024 px ; maillages ≤ 2 000 triangles `[proposé]` ; audio en `.ogg`, ≤ 3 s pour un effet, ≤ 8 s pour une boucle ; animations R6, durée égale à la durée de l'action en configuration (± 1 f) ; pas de sang (CTR-ROB-01) ; sons originaux ou sous licence du Creator Store, sans voix d'anime (CTR-PI-03).

## 1. Communs

| ID | Usage | Agent | Prio. | Placeholder |
|---|---|---|---|---|
| UB_Anim_CommonHitReact_Front | Flinch ou stun, coup de face (RG-CHR-04 : commun) | AG-05 | P1 | PH-A |
| UB_Anim_CommonHitReact_Back | Flinch ou stun, coup de dos | AG-05 | P1 | PH-A |
| UB_Anim_CommonKnockback_Default | Pose pendant un knockback | AG-05 | P2 | PH-A |
| UB_Anim_CommonWakeUp_Default | Relevé, 0,4 s (24 f) | AG-05 | P1 | PH-A |
| UB_Anim_CommonGuardBreak_Default | Garde brisée, boucle sur 1,5 s | AG-05 | P1 | PH-A + UB_Vfx_CommonGuardBreak_Default |
| UB_Anim_CommonGrabbed_Default | Cible saisie (Grappin) | AG-05 | P2 | PH-A |
| UB_Anim_MvpVictoryPose_Default | Cérémonie MVP, 5,0 s (300 f), pour tous les combattants (A-06) | AG-05 | P1 | PH-A (pose fixe de 5 s) |
| UB_Vfx_CommonHitSpark_Light | Impact M1 et coups légers | AG-06 | P1 | PH-V sphère de 1 stud |
| UB_Vfx_CommonHitSpark_Heavy | Impact lourd, finisher, capacité | AG-06 | P1 | PH-V sphère de 2 studs |
| UB_Vfx_CommonGuardSpark_Default | Coup bloqué | AG-06 | P1 | PH-V disque blanc |
| UB_Vfx_CommonGuardBreak_Default | Garde brisée (distinct du blocage) | AG-06 | P1 | PH-V anneau rouge |
| UB_Vfx_CommonParryFlash_Default | Parade parfaite (flash blanc, réductible ENF-ACC-002) | AG-06 | P1 | PH-V sphère blanche de 0,1 s |
| UB_Vfx_CommonReleaseWave_Default | Libération anti-combo (onde blanche) | AG-06 | P1 | PH-V sphère blanche de 10 studs |
| UB_Vfx_CommonCrater_Default | Cratère visuel, 4 s (FON-HUB-005) | AG-06 | P2 | aucun (décoratif) |
| UB_Vfx_CommonDust_Impact | Poussière d'impact au sol | AG-06 | P2 | aucun |
| UB_Vfx_CommonInvuln_Shimmer | Invulnérabilité (relevé, libération) | AG-06 | P2 | transparence 0,3 du personnage |
| UB_Vfx_UltReady_Aura | Jauge d'Éveil pleine (signal visuel) | AG-06 | P2 | contour du personnage |
| UB_Vfx_MvpVictoryPose_Default | VFX de la cérémonie par défaut | AG-06 | P2 | aucun |
| UB_Sfx_Placeholder_Blip | Placeholder sonore générique (à livrer en premier) | AG-07 | P1 | — |
| UB_Sfx_CommonHit_Light | Impact léger | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonHit_Heavy | Impact lourd | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonBlock_Default | Coup bloqué | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonGuardBreak_Default | Garde brisée (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonParry_Default | Parade (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonRelease_Default | Libération anti-combo | AG-07 | P1 | PH-S1 |
| UB_Sfx_UltReady_Default | Jauge d'Éveil pleine (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_Sfx_CommonWhiff_Default | Coup dans le vide | AG-07 | P2 | PH-S0 |
| UB_Sfx_CommonWallImpact_Default | Impact contre un mur | AG-07 | P2 | UB_Sfx_CommonHit_Heavy |
| UB_Sfx_CommonKO_Default | KO | AG-07 | P2 | PH-S1 |
| UB_Sfx_MatchCountdown_Tick | Décompte disque et préparation | AG-07 | P2 | PH-S1 |
| UB_Sfx_MatchCountdown_Fight | « COMBAT ! » | AG-07 | P2 | PH-S1 |
| UB_Sfx_MatchRound_End | Fin de round | AG-07 | P2 | PH-S1 |
| UB_Mesh_CommonCrater_Default | Maillage de cratère avec fissures | AG-13 | P2 | aucun |
| UB_UI_LockOn_Diamond | Losange de cible verrouillée | AG-14 | P2 | PH-I « ◆ » |
| UB_UI_Banner_Mvp | Fond du bandeau MVP | AG-14 | P2 | cadre UI uni |
| UB_UI_RoundBar_Pip | Pastille de la barre de rounds | AG-14 | P2 | cadre UI uni |

## 2. Rubber Brawler

| ID | Usage | Agent | Prio. | Placeholder |
|---|---|---|---|---|
| UB_Anim_RubberBrawlerM1_Hit1 · _Hit2 · _Hit3 · _Hit4 | M1, 21 f chacun (RG-CHR-04) | AG-05 | P1 | PH-A + PH-V hitbox M1 |
| UB_Anim_RubberBrawlerHeavy_Strike | Lourde, 60 f | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerGuard_Idle | Garde | AG-05 | P1 | PH-A + PH-V disque |
| UB_Anim_RubberBrawlerDash_Offensive · _Defensive · _Lateral | Dashes, 21 / 18 / 15 f | AG-05 | P2 | PH-A |
| UB_Anim_RubberBrawlerSlingFist_Cast | Capacité 1, 48 f | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerSpringBarrage_Start · _Loop · _End | Capacité 2 : 21 f, boucle de 9 f, 9 f | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerElasticGrapple_Cast · _Pull · _Headbutt | Capacité 3 : 24 / 15 / 12 f | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerMeteorSpring_Crouch · _Air · _Land | Capacité 4 : 30 / 30 / 18 f | AG-05 | P1 | PH-A (le saut est scripté) |
| UB_Anim_RubberBrawlerColossusFist_Cast | Ultime, activation 42 f (0,7 s, CdCF v0.2 ; export repris à 42 f le 20/12/2026, T-014) | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerColossusFist_Caster · _Victim | Cinématique, 150 f | AG-05 | P1 | PH-A + déplacements scriptés |
| UB_Anim_RubberBrawlerColossusFist_Whiff | Ultime manqué, 60 f | AG-05 | P2 | PH-A |
| UB_Anim_RubberBrawlerColossusFist_Camera | Trajectoire de caméra, 150 f | AG-05 | P2 | caméra en orbite lente scriptée |
| UB_Anim_RubberBrawlerSpawn_Default · UB_Anim_RubberBrawlerDeath_Default | Apparition et mort, 1,5 s (P-06) | AG-05 | P2 | PH-A ; mort = fondu |
| UB_Vfx_RubberBrawlerHeavy_Charge | Télégraphie de la lourde (lisibilité) | AG-06 | P1 | PH-V sphère orange au poing |
| UB_Vfx_RubberBrawlerM1_FinisherRing | Finisher M1 | AG-06 | P2 | aucun |
| UB_Vfx_RubberBrawlerDash_Offensive · _Defensive · _Lateral | Dashes (10.5.3) | AG-06 | P2 | traînée `Trail` orange |
| UB_Vfx_RubberBrawlerSlingFist_Trail | Traînée du poing | AG-06 | P2 | aucun (le bras étiré suffit) |
| UB_Vfx_RubberBrawlerSpringBarrage_Pistons | Rafale : anneaux et spirales | AG-06 | P1 | PH-V cône de 10 studs à 60° |
| UB_Vfx_RubberBrawlerElasticGrapple_Snap | Saisie | AG-06 | P2 | PH-V sphère |
| UB_Vfx_RubberBrawlerMeteorSpring_Coil | Compression (télégraphie) | AG-06 | P2 | PH-V cercle d'atterrissage |
| UB_Vfx_RubberBrawlerMeteorSpring_Shockwave | Onde de rayon 10 à l'impact | AG-06 | P1 | PH-V sphère de rayon 10 |
| UB_Vfx_RubberBrawlerColossusFist_Aura | Télégraphie de l'ultime (RG-ULT-01) | AG-06 | P1 | PH-V cône de 18 studs à 70° |
| UB_Vfx_RubberBrawlerColossusFist_Shockwave | Impact de la cinématique | AG-06 | P2 | PH-V sphère |
| UB_Vfx_RubberBrawlerSpawn_Bounce | Apparition | AG-06 | P2 | aucun |
| UB_Sfx_RubberBrawlerHeavy_Charge | Télégraphie sonore de la lourde | AG-07 | P1 | PH-S1 |
| UB_Sfx_RubberBrawlerSlingFist_Stretch | Télégraphie de la capacité 1 | AG-07 | P1 | PH-S1 |
| UB_Sfx_RubberBrawlerElasticGrapple_Stretch | Télégraphie de la saisie non bloquable (RG-CBT-06) | AG-07 | P1 | PH-S1 |
| UB_Sfx_RubberBrawlerMeteorSpring_Compress | Télégraphie de la capacité 4 | AG-07 | P1 | PH-S1 |
| UB_Sfx_RubberBrawlerColossusFist_Inflate | Télégraphie de l'ultime (RG-ULT-01) | AG-07 | P1 | PH-S1 |
| UB_Sfx_RubberBrawlerM1_Swing · _FinisherTwang | M1 | AG-07 | P2 | PH-S0 |
| UB_Sfx_RubberBrawlerDash_Twang | Dashes | AG-07 | P2 | PH-S0 |
| UB_Sfx_RubberBrawlerSlingFist_Snap · UB_Sfx_RubberBrawlerElasticGrapple_Snap | Impacts | AG-07 | P2 | UB_Sfx_CommonHit_Heavy |
| UB_Sfx_RubberBrawlerSpringBarrage_Loop | Rafale | AG-07 | P2 | UB_Sfx_CommonHit_Light par coup |
| UB_Sfx_RubberBrawlerMeteorSpring_Impact · UB_Sfx_RubberBrawlerColossusFist_Impact | Impacts au sol | AG-07 | P2 | UB_Sfx_CommonHit_Heavy |
| UB_Sfx_RubberBrawlerSpawn_Bounce · UB_Sfx_RubberBrawlerDeath_Default | Apparition et mort | AG-07 | P2 | PH-S0 |
| UB_Mesh_RubberBrawlerArm_Stretch | Segment de bras étiré (CA-CHR-002-2), section ≈ 1 × 1 stud, étiré sur Z | AG-13 | P1 | PH-M Block couleur peau |
| UB_Mesh_RubberBrawlerFist_Default | Poing bandé détaché | AG-13 | P1 | PH-M Ball de 1,2 stud |
| UB_Mesh_RubberBrawlerArm_Colossus | Poing géant de bandages (ultime) | AG-13 | P2 | PH-M Ball de 6 studs, orange |
| UB_Mesh_RubberBrawlerBeanie_Default | Accessoire : bonnet orange | AG-13 | P2 | couleur de tête orange |
| UB_UI_Portrait_RubberBrawler | Portrait (menu, HUD, bandeau MVP) | AG-14 | P2 | PH-I |
| UB_Icon_RubberBrawler_Ability1 · _Ability2 · _Ability3 · _Ability4 · _Ultimate | Icônes des capacités (Poing Fronde, Rafale Caoutchouc, Grappin Élastique, Ressort Météore) et de l'ultime (Poing Colosse), HUD | AG-14 | P2 | PH-I |

## 3. Void Sorcerer

| ID | Usage | Agent | Prio. | Placeholder |
|---|---|---|---|---|
| UB_Anim_VoidSorcererM1_Hit1 · _Hit2 · _Hit3 · _Hit4 | M1, 21 f chacun | AG-05 | P1 | PH-A + PH-V hitbox M1 |
| UB_Anim_VoidSorcererHeavy_Strike | Lourde, 60 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererGuard_Idle | Garde | AG-05 | P1 | PH-A + PH-V disque |
| UB_Anim_VoidSorcererDash_Offensive · _Defensive · _Lateral | Dashes, 21 / 18 / 13 f | AG-05 | P2 | PH-A |
| UB_Anim_VoidSorcererPullOrb_Cast | Capacité 1, 36 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererRepulseWave_Cast | Capacité 2, 36 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererVoidStep_Cast | Capacité 3, 18 f | AG-05 | P2 | PH-A |
| UB_Anim_VoidSorcererFracture_Cast | Capacité 4, 48 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererImplosion_Cast | Ultime, activation 48 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererImplosion_Caster · _Victim | Cinématique, 150 f | AG-05 | P1 | PH-A |
| UB_Anim_VoidSorcererImplosion_Whiff · _Camera | Échec 60 f ; caméra 150 f | AG-05 | P2 | PH-A ; caméra en orbite scriptée |
| UB_Anim_VoidSorcererSpawn_Default · UB_Anim_VoidSorcererDeath_Default | Apparition et mort, 1,5 s (P-06) | AG-05 | P2 | PH-A ; mort = fondu |
| UB_Vfx_VoidSorcererHeavy_Charge | Télégraphie de la lourde | AG-06 | P1 | PH-V sphère cyan à la paume |
| UB_Vfx_VoidSorcererPullOrb_Projectile | Projectile (gyroscope d'étoiles) | AG-06 | P1 | PH-V sphère de rayon 2 |
| UB_Vfx_VoidSorcererPullOrb_Zone | Zone d'attraction de rayon 8 | AG-06 | P1 | PH-V sphère de rayon 8 |
| UB_Vfx_VoidSorcererRepulseWave_Wave | Onde de rayon 10 | AG-06 | P1 | PH-V sphère de rayon 10 |
| UB_Vfx_VoidSorcererVoidStep_Vanish · _Appear | Disparition et réapparition (lisibilité de la téléportation) | AG-06 | P1 | PH-V anneau cyan |
| UB_Vfx_VoidSorcererVoidStep_Backstab | Bonus de dos actif | AG-06 | P2 | surbrillance de la main |
| UB_Vfx_VoidSorcererFracture_Marking | Marquage visible par tous, rayon 8 | AG-06 | P1 | PH-V cylindre plat de rayon 8 |
| UB_Vfx_VoidSorcererFracture_Rupture | Rupture | AG-06 | P2 | PH-V cylindre de rayon 8 et hauteur 10 |
| UB_Vfx_VoidSorcererImplosion_WarningCircle | Cercle d'avertissement de rayon 7 (CA-CHR-003-3) | AG-06 | P1 | PH-V cylindre plat de rayon 7 |
| UB_Vfx_VoidSorcererImplosion_Sphere | Sphère d'implosion pendant l'activation | AG-06 | P1 | PH-V sphère de rayon 7 |
| UB_Vfx_VoidSorcererImplosion_Fold · _Release | Cinématique (inversion de couleurs réductible, ENF-ACC-002) | AG-06 | P2 | PH-V sphère qui rétrécit |
| UB_Vfx_VoidSorcererM1_Ripple | Distorsion des M1 | AG-06 | P2 | aucun |
| UB_Vfx_VoidSorcererGuard_Disc | Disque de garde | AG-06 | P2 | PH-V disque cyan |
| UB_Vfx_VoidSorcererDash_Vanish · _Appear · _Ring · _Afterimage | Dashes (10.5.3) | AG-06 | P2 | traînée `Trail` cyan |
| UB_Vfx_VoidSorcererSpawn_Rift · UB_Vfx_VoidSorcererDeath_Shatter | Apparition et mort | AG-06 | P2 | aucun ; fondu |
| UB_Sfx_VoidSorcererHeavy_Charge | Télégraphie sonore de la lourde | AG-07 | P1 | PH-S1 |
| UB_Sfx_VoidSorcererPullOrb_Hum | Zone d'attraction (boucle) | AG-07 | P1 | PH-S1 |
| UB_Sfx_VoidSorcererVoidStep_Zip | Téléportation (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_Sfx_VoidSorcererFracture_Crackle | Marquage (télégraphie de 0,8 s) | AG-07 | P1 | PH-S1 |
| UB_Sfx_VoidSorcererImplosion_Charge | Télégraphie de l'ultime (RG-ULT-01) | AG-07 | P1 | PH-S1 |
| UB_Sfx_VoidSorcererM1_Swing | M1 | AG-07 | P2 | PH-S0 |
| UB_Sfx_VoidSorcererDash_Zip | Dashes | AG-07 | P2 | PH-S0 |
| UB_Sfx_VoidSorcererRepulseWave_Blast | Onde | AG-07 | P2 | UB_Sfx_CommonHit_Heavy |
| UB_Sfx_VoidSorcererFracture_Shatter · UB_Sfx_VoidSorcererImplosion_Release | Impacts | AG-07 | P2 | UB_Sfx_CommonHit_Heavy |
| UB_Sfx_VoidSorcererSpawn_Rift · UB_Sfx_VoidSorcererDeath_Default | Apparition et mort | AG-07 | P2 | PH-S0 |
| UB_UI_Portrait_VoidSorcerer | Portrait | AG-14 | P2 | PH-I |
| UB_Icon_VoidSorcerer_Ability1 · _Ability2 · _Ability3 · _Ability4 · _Ultimate | Icônes des capacités (Orbe d'Attraction, Onde de Répulsion, Pas du Néant, Fracture) et de l'ultime (Implosion), HUD | AG-14 | P2 | PH-I |

## 4. Vêtements R6 : type `Texture` (P-02, tranché)

Les vêtements R6 classiques (Shirt, Pants) sont des textures. Point P-02 tranché par AG-00 le 15/12/2026 : le type `Texture` est ajouté à la convention, et l'identifiant du manifeste est `UB_Texture_<Nom>_<Variante>` (et non `UB_Tex_`). Les identifiants ci-dessous sont ceux du manifeste.

| ID | Usage | Agent | Prio. | Placeholder |
|---|---|---|---|---|
| UB_Texture_RubberBrawlerShirt_Default · UB_Texture_RubberBrawlerPants_Default | Débardeur bleu marine, pantalon cargo, bandages | AG-14 (gabarit Roblox 585 × 559) | P2 | Couleurs du corps R6 : torse bleu marine, jambes kaki, bras couleur peau |
| UB_Texture_VoidSorcererShirt_Default · UB_Texture_VoidSorcererPants_Default | Manteau anthracite à étoiles, gants blancs | AG-14 | P2 | Couleurs du corps R6 : torse et jambes anthracite, mains blanches |

## 5. Bilan

| Type | P1 | P2 |
|---|---|---|
| Anim | 36 | 17 |
| VFX | 19 | 26 |
| SFX | 18 | 23 |
| Mesh | 2 | 3 |
| Icon / UI | 0 | 15 |

Comptage des entrées individuelles : une ligne « A · B · C » compte pour 3 entrées, et « _Hit1 à _Hit4 » pour 4. Le bilan est indicatif ; le manifeste fait foi.

Ordre de production conseillé : les assets P1 de télégraphie et de lisibilité d'abord (VFX et SFX des lourdes, des capacités non bloquables et des ultimes, `UB_Sfx_Placeholder_Blip`), puis les animations M1 et de capacités, puis les P2.
