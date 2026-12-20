# Assets requis pour l'Alpha

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | NON TESTÉ, prêt pour validation AG-00 |
| Règles | Plan accéléré §5.2 : nommage `UB_<Type>_<Nom>_<Variante>` en PascalCase, entrée dans `assets/manifest.json`, placeholder déclaré, aucun `rbxassetid://` en dur, CTR-PI-01 à 03 |
| Sources | `alpha-gameplay.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` |

## 0. Légende

**Producteurs** : AG-05 (animations), AG-06 (VFX), AG-07 (sons), AG-13 (maillages Blender), AG-14 (images générées avec fal.ai : icônes, UI, textures). AG-15 intègre et vérifie les limites.

**Priorités**
- **P1** : bloquant pour la sortie de l'Alpha. Une règle de lisibilité (RG-CHR-08, RG-ULT-01, ENF-ACC-004, ENF-VIS-003), d'identité (RG-CHR-04) ou un critère d'acceptation dépend de cet asset. Le placeholder sert au développement mais ne suffit pas pour sortir de l'Alpha.
- **P2** : le placeholder est acceptable pour l'Alpha ; l'asset définitif arrive en vague B.

**Placeholders** (le jeu reste jouable sans aucun asset final)

| Code | Placeholder | Déclaration dans le manifeste |
|---|---|---|
| PH-A | Aucune animation : pose R6 par défaut, avec la durée de l'action conservée. Le timing reste lisible grâce au PH-V. | `placeholder: "none"` |
| PH-V | Part `Neon`, transparence 0,5, de la forme et de la taille de la hitbox (ou de la zone), couleur de la palette du combattant (Rubber Brawler : orange ; Void Sorcerer : cyan ; commun : blanc), affichée pendant la phase concernée | `placeholder: "shape:<forme>"` |
| PH-S0 | Silence | `placeholder: "silent"` |
| PH-S1 | `UB_SFX_Placeholder_Blip`, avec une hauteur différente par usage | `placeholder: "UB_SFX_Placeholder_Blip"` |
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
| UB_Anim_CommonGuardBreak_Default | Garde brisée, boucle sur 1,5 s | AG-05 | P1 | PH-A + UB_VFX_CommonGuardBreak_Default |
| UB_Anim_CommonGrabbed_Default | Cible saisie (Grappin) | AG-05 | P2 | PH-A |
| UB_Anim_MvpVictoryPose_Default | Cérémonie MVP, 5,0 s (300 f), pour tous les combattants (A-06) | AG-05 | P1 | PH-A (pose fixe de 5 s) |
| UB_VFX_CommonHitSpark_Light | Impact M1 et coups légers | AG-06 | P1 | PH-V sphère de 1 stud |
| UB_VFX_CommonHitSpark_Heavy | Impact lourd, finisher, capacité | AG-06 | P1 | PH-V sphère de 2 studs |
| UB_VFX_CommonGuardSpark_Default | Coup bloqué | AG-06 | P1 | PH-V disque blanc |
| UB_VFX_CommonGuardBreak_Default | Garde brisée (distinct du blocage) | AG-06 | P1 | PH-V anneau rouge |
| UB_VFX_CommonParryFlash_Default | Parade parfaite (flash blanc, réductible ENF-ACC-002) | AG-06 | P1 | PH-V sphère blanche de 0,1 s |
| UB_VFX_CommonReleaseWave_Default | Libération anti-combo (onde blanche) | AG-06 | P1 | PH-V sphère blanche de 10 studs |
| UB_VFX_CommonCrater_Default | Cratère visuel, 4 s (FON-HUB-005) | AG-06 | P2 | aucun (décoratif) |
| UB_VFX_CommonDust_Impact | Poussière d'impact au sol | AG-06 | P2 | aucun |
| UB_VFX_CommonInvuln_Shimmer | Invulnérabilité (relevé, libération) | AG-06 | P2 | transparence 0,3 du personnage |
| UB_VFX_UltReady_Aura | Jauge d'Éveil pleine (signal visuel) | AG-06 | P2 | contour du personnage |
| UB_VFX_MvpVictoryPose_Default | VFX de la cérémonie par défaut | AG-06 | P2 | aucun |
| UB_SFX_Placeholder_Blip | Placeholder sonore générique (à livrer en premier) | AG-07 | P1 | — |
| UB_SFX_CommonHit_Light | Impact léger | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonHit_Heavy | Impact lourd | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonBlock_Default | Coup bloqué | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonGuardBreak_Default | Garde brisée (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonParry_Default | Parade (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonRelease_Default | Libération anti-combo | AG-07 | P1 | PH-S1 |
| UB_SFX_UltReady_Default | Jauge d'Éveil pleine (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_SFX_CommonWhiff_Default | Coup dans le vide | AG-07 | P2 | PH-S0 |
| UB_SFX_CommonWallImpact_Default | Impact contre un mur | AG-07 | P2 | UB_SFX_CommonHit_Heavy |
| UB_SFX_CommonKO_Default | KO | AG-07 | P2 | PH-S1 |
| UB_SFX_MatchCountdown_Tick | Décompte disque et préparation | AG-07 | P2 | PH-S1 |
| UB_SFX_MatchCountdown_Fight | « COMBAT ! » | AG-07 | P2 | PH-S1 |
| UB_SFX_MatchRound_End | Fin de round | AG-07 | P2 | PH-S1 |
| UB_Mesh_CommonCrater_Default | Maillage de cratère avec fissures | AG-13 | P2 | aucun |
| UB_UI_LockOn_Diamond | Losange de cible verrouillée | AG-14 | P2 | PH-I « ◆ » |
| UB_UI_MvpBanner_Default | Fond du bandeau MVP | AG-14 | P2 | cadre UI uni |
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
| UB_Anim_RubberBrawlerColossusFist_Cast | Ultime, activation 36 f | AG-05 | P1 | PH-A |
| UB_Anim_RubberBrawlerColossusFist_Caster · _Victim | Cinématique, 150 f | AG-05 | P1 | PH-A + déplacements scriptés |
| UB_Anim_RubberBrawlerColossusFist_Whiff | Ultime manqué, 60 f | AG-05 | P2 | PH-A |
| UB_Anim_RubberBrawlerColossusFist_Camera | Trajectoire de caméra, 150 f | AG-05 | P2 | caméra en orbite lente scriptée |
| UB_Anim_RubberBrawlerSpawn_Default · UB_Anim_RubberBrawlerDeath_Default | Apparition et mort, 1,5 s (P-06) | AG-05 | P2 | PH-A ; mort = fondu |
| UB_VFX_RubberBrawlerHeavy_Charge | Télégraphie de la lourde (lisibilité) | AG-06 | P1 | PH-V sphère orange au poing |
| UB_VFX_RubberBrawlerM1_FinisherRing | Finisher M1 | AG-06 | P2 | aucun |
| UB_VFX_RubberBrawlerDash_Offensive · _Defensive · _Lateral | Dashes (10.5.3) | AG-06 | P2 | traînée `Trail` orange |
| UB_VFX_RubberBrawlerSlingFist_Trail | Traînée du poing | AG-06 | P2 | aucun (le bras étiré suffit) |
| UB_VFX_RubberBrawlerSpringBarrage_Pistons | Rafale : anneaux et spirales | AG-06 | P1 | PH-V cône de 10 studs à 60° |
| UB_VFX_RubberBrawlerElasticGrapple_Snap | Saisie | AG-06 | P2 | PH-V sphère |
| UB_VFX_RubberBrawlerMeteorSpring_Coil | Compression (télégraphie) | AG-06 | P2 | PH-V cercle d'atterrissage |
| UB_VFX_RubberBrawlerMeteorSpring_Shockwave | Onde de rayon 10 à l'impact | AG-06 | P1 | PH-V sphère de rayon 10 |
| UB_VFX_RubberBrawlerColossusFist_Aura | Télégraphie de l'ultime (RG-ULT-01) | AG-06 | P1 | PH-V cône de 18 studs à 70° |
| UB_VFX_RubberBrawlerColossusFist_Shockwave | Impact de la cinématique | AG-06 | P2 | PH-V sphère |
| UB_VFX_RubberBrawlerSpawn_Bounce | Apparition | AG-06 | P2 | aucun |
| UB_SFX_RubberBrawlerHeavy_Charge | Télégraphie sonore de la lourde | AG-07 | P1 | PH-S1 |
| UB_SFX_RubberBrawlerSlingFist_Stretch | Télégraphie de la capacité 1 | AG-07 | P1 | PH-S1 |
| UB_SFX_RubberBrawlerElasticGrapple_Stretch | Télégraphie de la saisie non bloquable (RG-CBT-06) | AG-07 | P1 | PH-S1 |
| UB_SFX_RubberBrawlerMeteorSpring_Compress | Télégraphie de la capacité 4 | AG-07 | P1 | PH-S1 |
| UB_SFX_RubberBrawlerColossusFist_Inflate | Télégraphie de l'ultime (RG-ULT-01) | AG-07 | P1 | PH-S1 |
| UB_SFX_RubberBrawlerM1_Swing · _FinisherTwang | M1 | AG-07 | P2 | PH-S0 |
| UB_SFX_RubberBrawlerDash_Twang | Dashes | AG-07 | P2 | PH-S0 |
| UB_SFX_RubberBrawlerSlingFist_Snap · UB_SFX_RubberBrawlerElasticGrapple_Snap | Impacts | AG-07 | P2 | UB_SFX_CommonHit_Heavy |
| UB_SFX_RubberBrawlerSpringBarrage_Loop | Rafale | AG-07 | P2 | UB_SFX_CommonHit_Light par coup |
| UB_SFX_RubberBrawlerMeteorSpring_Impact · UB_SFX_RubberBrawlerColossusFist_Impact | Impacts au sol | AG-07 | P2 | UB_SFX_CommonHit_Heavy |
| UB_SFX_RubberBrawlerSpawn_Bounce · UB_SFX_RubberBrawlerDeath_Default | Apparition et mort | AG-07 | P2 | PH-S0 |
| UB_Mesh_RubberBrawlerArm_Stretch | Segment de bras étiré (CA-CHR-002-2), section ≈ 1 × 1 stud, étiré sur Z | AG-13 | P1 | PH-M Block couleur peau |
| UB_Mesh_RubberBrawlerFist_Default | Poing bandé détaché | AG-13 | P1 | PH-M Ball de 1,2 stud |
| UB_Mesh_RubberBrawlerArm_Colossus | Poing géant de bandages (ultime) | AG-13 | P2 | PH-M Ball de 6 studs, orange |
| UB_Mesh_RubberBrawlerBeanie_Default | Accessoire : bonnet orange | AG-13 | P2 | couleur de tête orange |
| UB_Icon_RubberBrawler_Portrait | Portrait (menu, HUD, bandeau MVP) | AG-14 | P2 | PH-I |
| UB_Icon_RubberBrawlerSlingFist_Default · …SpringBarrage_Default · …ElasticGrapple_Default · …MeteorSpring_Default · …ColossusFist_Default | Icônes des capacités et de l'ultime (HUD) | AG-14 | P2 | PH-I |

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
| UB_VFX_VoidSorcererHeavy_Charge | Télégraphie de la lourde | AG-06 | P1 | PH-V sphère cyan à la paume |
| UB_VFX_VoidSorcererPullOrb_Projectile | Projectile (gyroscope d'étoiles) | AG-06 | P1 | PH-V sphère de rayon 2 |
| UB_VFX_VoidSorcererPullOrb_Zone | Zone d'attraction de rayon 8 | AG-06 | P1 | PH-V sphère de rayon 8 |
| UB_VFX_VoidSorcererRepulseWave_Wave | Onde de rayon 10 | AG-06 | P1 | PH-V sphère de rayon 10 |
| UB_VFX_VoidSorcererVoidStep_Vanish · _Appear | Disparition et réapparition (lisibilité de la téléportation) | AG-06 | P1 | PH-V anneau cyan |
| UB_VFX_VoidSorcererVoidStep_Backstab | Bonus de dos actif | AG-06 | P2 | surbrillance de la main |
| UB_VFX_VoidSorcererFracture_Marking | Marquage visible par tous, rayon 8 | AG-06 | P1 | PH-V cylindre plat de rayon 8 |
| UB_VFX_VoidSorcererFracture_Rupture | Rupture | AG-06 | P2 | PH-V cylindre de rayon 8 et hauteur 10 |
| UB_VFX_VoidSorcererImplosion_WarningCircle | Cercle d'avertissement de rayon 7 (CA-CHR-003-3) | AG-06 | P1 | PH-V cylindre plat de rayon 7 |
| UB_VFX_VoidSorcererImplosion_Sphere | Sphère d'implosion pendant l'activation | AG-06 | P1 | PH-V sphère de rayon 7 |
| UB_VFX_VoidSorcererImplosion_Fold · _Release | Cinématique (inversion de couleurs réductible, ENF-ACC-002) | AG-06 | P2 | PH-V sphère qui rétrécit |
| UB_VFX_VoidSorcererM1_Ripple | Distorsion des M1 | AG-06 | P2 | aucun |
| UB_VFX_VoidSorcererGuard_Disc | Disque de garde | AG-06 | P2 | PH-V disque cyan |
| UB_VFX_VoidSorcererDash_Vanish · _Appear · _Ring · _Afterimage | Dashes (10.5.3) | AG-06 | P2 | traînée `Trail` cyan |
| UB_VFX_VoidSorcererSpawn_Rift · UB_VFX_VoidSorcererDeath_Shatter | Apparition et mort | AG-06 | P2 | aucun ; fondu |
| UB_SFX_VoidSorcererHeavy_Charge | Télégraphie sonore de la lourde | AG-07 | P1 | PH-S1 |
| UB_SFX_VoidSorcererPullOrb_Hum | Zone d'attraction (boucle) | AG-07 | P1 | PH-S1 |
| UB_SFX_VoidSorcererVoidStep_Zip | Téléportation (ENF-ACC-004) | AG-07 | P1 | PH-S1 |
| UB_SFX_VoidSorcererFracture_Crackle | Marquage (télégraphie de 0,8 s) | AG-07 | P1 | PH-S1 |
| UB_SFX_VoidSorcererImplosion_Charge | Télégraphie de l'ultime (RG-ULT-01) | AG-07 | P1 | PH-S1 |
| UB_SFX_VoidSorcererM1_Swing | M1 | AG-07 | P2 | PH-S0 |
| UB_SFX_VoidSorcererDash_Zip | Dashes | AG-07 | P2 | PH-S0 |
| UB_SFX_VoidSorcererRepulseWave_Blast | Onde | AG-07 | P2 | UB_SFX_CommonHit_Heavy |
| UB_SFX_VoidSorcererFracture_Shatter · UB_SFX_VoidSorcererImplosion_Release | Impacts | AG-07 | P2 | UB_SFX_CommonHit_Heavy |
| UB_SFX_VoidSorcererSpawn_Rift · UB_SFX_VoidSorcererDeath_Default | Apparition et mort | AG-07 | P2 | PH-S0 |
| UB_Icon_VoidSorcerer_Portrait | Portrait | AG-14 | P2 | PH-I |
| UB_Icon_VoidSorcererPullOrb_Default · …RepulseWave_Default · …VoidStep_Default · …Fracture_Default · …Implosion_Default | Icônes des capacités et de l'ultime | AG-14 | P2 | PH-I |

## 4. Hors convention de nommage (P-02)

Les vêtements R6 classiques (Shirt, Pants) sont des textures ; aucun type de la convention ne leur correspond. À trancher par AG-00 : ajouter un type `Tex`, par exemple `UB_Tex_RubberBrawlerShirt_Default`.

| Proposition | Usage | Agent | Prio. | Placeholder |
|---|---|---|---|---|
| UB_Tex_RubberBrawlerShirt_Default · UB_Tex_RubberBrawlerPants_Default | Débardeur bleu marine, pantalon cargo, bandages | AG-14 (gabarit Roblox 585 × 559) | P2 | Couleurs du corps R6 : torse bleu marine, jambes kaki, bras couleur peau |
| UB_Tex_VoidSorcererShirt_Default · UB_Tex_VoidSorcererPants_Default | Manteau anthracite à étoiles, gants blancs | AG-14 | P2 | Couleurs du corps R6 : torse et jambes anthracite, mains blanches |

## 5. Bilan

| Type | P1 | P2 |
|---|---|---|
| Anim | 36 | 17 |
| VFX | 19 | 26 |
| SFX | 18 | 23 |
| Mesh | 2 | 3 |
| Icon / UI | 0 | 15 |

Comptage des entrées individuelles : une ligne « A · B · C » compte pour 3 entrées, et « _Hit1 à _Hit4 » pour 4. Le bilan est indicatif ; le manifeste fait foi.

Ordre de production conseillé : les assets P1 de télégraphie et de lisibilité d'abord (VFX et SFX des lourdes, des capacités non bloquables et des ultimes, `UB_SFX_Placeholder_Blip`), puis les animations M1 et de capacités, puis les P2.
