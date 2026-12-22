# Fiche combattant — Rubber Brawler (FON-CHR-002)

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` |
| Configuration | `src/shared/Config/Fighters/RubberBrawler.lua` (`alpha-config.md` §3) |
| Nom | Nom de travail conservé (D-06). Surnom : « Le Poing Élastique ». Revue PI avant publication. |
| Archétype · difficulté | Bagarreur élastique, corps à corps et allonge · ★ (combattant de découverte) |
| Identité visuelle `[HYP]` (CdCF, non tranchée) | Tenue de docker : débardeur bleu marine, pantalon cargo, bandages aux poings, bonnet orange. Palette bleu et orange. Aucun chapeau de paille, gilet rouge ni cicatrice (DV-01). |
| Identité sonore | « Twang » élastiques, impacts sourds et caoutchouteux |
| Réalisation R6 | Bras étiré = pièce `UB_Mesh_RubberBrawlerArm_Stretch` étirée chaque frame entre l'épaule et le poing (`UB_Mesh_RubberBrawlerFist_Default`), bras réel masqué. Compressions = changements d'échelle temporaires des pièces visuelles et tweens des Motor6D (CdCT). |

Toutes les valeurs ci-dessous sont dans la configuration. Temps en secondes depuis l'acceptation serveur (t = 0) ; frames à 60 FPS.

## 1. Base : M1, lourde, garde, dash

| Action | Règles | Animation (AG-05) | VFX (AG-06) | SFX (AG-07) |
|---|---|---|---|---|
| M1 1 à 4 | Communes (`alpha-gameplay.md` §3.1) ; multiplicateur M1 1,0 | `UB_Anim_RubberBrawlerM1_Hit1` (jab gauche, 21 f) ; `_Hit2` (direct droit) ; `_Hit3` (crochet gauche) ; `_Hit4` (finisher : poing droit qui s'allonge de 2 studs puis revient, 21 f) | `UB_Vfx_CommonHitSpark_Light` ; finisher : `UB_Vfx_RubberBrawlerM1_FinisherRing` | `UB_Sfx_RubberBrawlerM1_Swing`, `UB_Sfx_CommonHit_Light`, finisher `UB_Sfx_RubberBrawlerM1_FinisherTwang` |
| Lourde « Coup de Bélier » | Communes (§3.2) | `UB_Anim_RubberBrawlerHeavy_Strike` : poing ramené en arrière, bras comprimé (0–27 f), détente (27–36 f), récupération (36–60 f) | `UB_Vfx_RubberBrawlerHeavy_Charge` (bandages qui brillent en orange, visible par tous dès t = 0), `UB_Vfx_CommonHitSpark_Heavy` | `UB_Sfx_RubberBrawlerHeavy_Charge`, `UB_Sfx_CommonHit_Heavy` |
| Garde | Communes (§3.3, §3.4) | `UB_Anim_RubberBrawlerGuard_Idle` : avant-bras croisés devant le visage, buste légèrement comprimé | `UB_Vfx_CommonGuardSpark_Default` | `UB_Sfx_CommonBlock_Default` |
| Dash offensif (27,6 studs, 0,35 s) | §4.2 ; distance × 1,15 `[Dash.OffensiveDistanceMultiplier]` | `UB_Anim_RubberBrawlerDash_Offensive` : bras tendu vers l'avant (0–6 f), le corps suit en fronde (6–21 f) | `UB_Vfx_RubberBrawlerDash_Offensive` (bras étiré jusqu'au point d'arrivée + traînée) | `UB_Sfx_RubberBrawlerDash_Twang` |
| Dash défensif (20 studs, 0,30 s) | §4.3 | `UB_Anim_RubberBrawlerDash_Defensive` : corps compressé (0–4 f) puis bond arrière | `UB_Vfx_RubberBrawlerDash_Defensive` | `UB_Sfx_RubberBrawlerDash_Twang` |
| Dash latéral (16 studs, 0,25 s) | §4.4 | `UB_Anim_RubberBrawlerDash_Lateral` : rebond sur le côté avec écrasement-étirement | `UB_Vfx_RubberBrawlerDash_Lateral` | `UB_Sfx_RubberBrawlerDash_Twang` |

## 2. Capacités

Les quatre slots (`Ability1` à `Ability4`, touches 1 à 4) et l'ultime (`Ultimate`, touche G) renseignent tous les champs du tableau 10.6.1 et appliquent RG-CHR-04 à RG-CHR-10 (`alpha-gameplay.md` §5).

### 2.1 `Ability1` — Poing Fronde (`SlingFist`)

| Champ (10.6.1) | Valeur |
|---|---|
| Déclenchement | Touche 1 (mobile : bouton 1), au sol ou en l'air. Visée : vers la cible verrouillée (3D) ; sinon, direction de la caméra projetée à l'horizontale ; sur mobile, règle RG-NAV-10. |
| Activation | 0,35 s (21 f) : bras droit ramené en arrière |
| Chronologie | 0,00–0,35 activation · 0,35–0,60 extension du poing (120 studs/s, hitbox active) · 0,60–0,80 rétraction · cooldown à partir de 0,80 |
| Durée | 0,80 s |
| Portée | Ligne de 30 studs |
| Hitbox | Boîte de 2 × 2 × 2 qui avance avec le poing ; 1 cible ; s'arrête au premier obstacle (le poing revient) |
| Dégâts · cooldown | 9 · 7 s |
| Effets | Knockback de 12 studs en 0,25 s, puis stun de 0,20 s |
| Annulation | Coup non bloqué reçu pendant l'activation (`CancelOnHit = "Activation"`) |
| Interactions | Bloquable (dégâts × 0,2, garde −25) ; parable (impact entre 0,35 et 0,60) |
| Validation serveur | État, cooldown, ligne de vue à chaque pas, position du poing simulée par le serveur |
| Animation (AG-05) | `UB_Anim_RubberBrawlerSlingFist_Cast` (48 f : armé 21 f, extension tenue 15 f, retour 12 f) |
| VFX (AG-06) | Bras étiré procédural (`UB_Mesh_RubberBrawlerArm_Stretch`, `UB_Mesh_RubberBrawlerFist_Default`), `UB_Vfx_RubberBrawlerSlingFist_Trail` (traînée orange de bandage), `UB_Vfx_CommonHitSpark_Heavy` |
| Son (AG-07) | `UB_Sfx_RubberBrawlerSlingFist_Stretch` (étirement), `UB_Sfx_RubberBrawlerSlingFist_Snap` (claquement à l'impact) |

### 2.2 `Ability2` — Rafale Caoutchouc (`SpringBarrage`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 2, au sol |
| Activation | **0,35 s** (21 f) `[EQ-proposé IC-02]` (CdCF : 0,25 s, contraire à RG-CHR-08) |
| Chronologie | 0,00–0,35 activation · coups à 0,35 ; 0,50 ; 0,65 ; 0,80 ; 0,95 ; 1,10 ; 1,25 ; 1,40 (8 coups, toutes les 0,15 s) · 1,40–1,55 récupération |
| Durée | **1,55 s** `[EQ-proposé IC-03]` (CdCF : 1,2 s, incompatible avec 8 coups toutes les 0,15 s) |
| Portée · hitbox | Cône de 10 studs, ouverture 60°, recalculé à chaque coup ; jusqu'à 3 cibles |
| Dégâts · cooldown | 8 × 1,25 = 10 avant arrondi ; **10,4 après arrondi** : chaque application est arrondie à 0,1 (1,25 devient 1,3 ; un coup bloqué, 0,25, devient 0,3), soit 8 × 1,3 = 10,4 (AN-02) · 10 s |
| Effets | Stun de 0,25 s à chaque coup (stun maintenu) ; dernier coup : knockback de 8 studs en 0,20 s + stun de 0,20 s. Lanceur immobile ; il pivote à 180°/s au plus. |
| Annulation | Coup non bloqué reçu à **tout** moment (`CancelOnHit = "Whole"`). Une garde brisée chez la cible n'arrête pas la rafale. |
| Interactions | Bloquable : garde −25 **par coup**, ce qui brise la garde au 4ᵉ coup ; les coups 5 à 8 font alors leurs dégâts pleins. Non parable. |
| Validation serveur | État, cooldown, cible dans le cône à chaque coup |
| Animation | `UB_Anim_RubberBrawlerSpringBarrage_Start` (21 f), `UB_Anim_RubberBrawlerSpringBarrage_Loop` (boucle de 9 f, poings alternés), `UB_Anim_RubberBrawlerSpringBarrage_End` (9 f) |
| VFX | `UB_Vfx_RubberBrawlerSpringBarrage_Pistons` : anneaux de choc orange alternés gauche/droite au bout de chaque poing, avec spirales de ressort (voir §4, pas de « nuée de bras ») |
| Son | `UB_Sfx_RubberBrawlerSpringBarrage_Loop` (mitraille de coups caoutchouteux, boucle), `UB_Sfx_CommonHit_Light` par coup (volume réduit) |

### 2.3 `Ability3` — Grappin Élastique (`ElasticGrapple`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 3, au sol ; visée comme pour la capacité 1 |
| Activation | 0,40 s (24 f) : les deux bras se tendent |
| Chronologie | 0,00–0,40 activation · 0,40–0,60 extension des deux bras (125 studs/s, hitbox active) · si saisie à `tg` : traction de 0,25 s jusqu'à 2,5 studs devant le lanceur, coup de tête à `tg` + 0,30 · sinon rétraction de 0,20 s · fin à 1,10 dans tous les cas |
| Durée | 1,10 s |
| Portée · hitbox | Ligne de 25 studs ; boîte de 3 × 3 × 3 qui avance ; 1ʳᵉ cible ; s'arrête à un obstacle |
| Dégâts · cooldown | 7 (coup de tête) · 13 s |
| Effets | Cible saisie : `Stun/Grabbed` pendant la traction, puis stun de 0,8 s après le coup de tête |
| Annulation | Coup non bloqué reçu pendant l'activation ; obstacle sur la ligne (échec). Une fois les bras lancés, la saisie n'est plus annulable. |
| Interactions | **Non bloquable** (saisie, `Unblockable`) ; non parable ; esquivable par l'invulnérabilité du dash latéral ; sans effet sur une cible libérée (`UngrabbableUntil`) |
| Validation serveur | État, cooldown, ligne de vue, distance de saisie ≤ 25 + 4 studs (tolérance 4 studs `[Fighters.Kits.RubberBrawler.Abilities.Ability3.GrabRangeTolerance]`, RG-CBT-12) |
| Animation | `UB_Anim_RubberBrawlerElasticGrapple_Cast` (24 f), `UB_Anim_RubberBrawlerElasticGrapple_Pull` (15 f), `UB_Anim_RubberBrawlerElasticGrapple_Headbutt` (12 f) ; cible : `UB_Anim_CommonGrabbed_Default` |
| VFX | Deux bras étirés (même maillage que la capacité 1), `UB_Vfx_RubberBrawlerElasticGrapple_Snap` (claquement des bandages à la saisie), `UB_Vfx_CommonHitSpark_Heavy` |
| Son | `UB_Sfx_RubberBrawlerElasticGrapple_Stretch` (étirement × 2), `UB_Sfx_RubberBrawlerElasticGrapple_Snap` |

### 2.4 `Ability4` — Ressort Météore (`MeteorSpring`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 4, au sol |
| Activation | 0,50 s (30 f) : accroupi, corps comprimé |
| Point d'arrivée | Position de la cible de référence (même règle que le dash, §4.1) au moment où se termine l'activation, ramenée à 20 studs au plus ; sans cible : 20 studs devant. Si l'arc touche un obstacle, le point d'arrivée devient le dernier point libre, qui garde la demi-largeur du corps (1 stud, `Combat.Tech.HurtboxBodyRadius`) devant l'obstacle (correction C-3, interprétation I-3 de T-010). |
| Chronologie | 0,00–0,50 activation · 0,50–1,00 saut en arc (hauteur 8 studs) · 1,00 impact, une seule évaluation · 1,00–1,30 récupération |
| Durée | 1,30 s |
| Portée · hitbox | Bond de 20 studs au plus ; sphère de rayon 10 à l'impact ; jusqu'à 3 cibles |
| Dégâts · cooldown | 10 · 15 s |
| Effets | Ragdoll de 1,0 s sans recul ; cratère et poussière (visuels, FON-HUB-005) |
| Annulation | Coup reçu pendant l'activation ; **non annulable** une fois en l'air |
| Interactions | Bloquable (dégâts × 0,2, garde −25, pas de ragdoll) ; non parable |
| Validation serveur | État, cooldown, point d'arrivée ≤ 20 studs, trajectoire sans collision |
| Animation | `UB_Anim_RubberBrawlerMeteorSpring_Crouch` (30 f), `UB_Anim_RubberBrawlerMeteorSpring_Air` (30 f), `UB_Anim_RubberBrawlerMeteorSpring_Land` (18 f) |
| VFX | `UB_Vfx_RubberBrawlerMeteorSpring_Coil` (spirale de compression aux jambes), `UB_Vfx_RubberBrawlerMeteorSpring_Shockwave` (onde au sol de rayon 10, lisible), `UB_Vfx_CommonCrater_Default`, `UB_Vfx_CommonDust_Impact` |
| Son | `UB_Sfx_RubberBrawlerMeteorSpring_Compress`, `UB_Sfx_RubberBrawlerMeteorSpring_Impact` |

## 3. `Ultimate` — Poing Colosse (`ColossusFist`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche G (mobile : bouton « Ultime »), jauge à 100, au sol, état `Neutre` ou récupération de M1 |
| Activation | 0,70 s (42 f ; 0,60 s avant la décision du propriétaire du 20/12/2026, HYP-T006-03, CdCF v0.2) : les bandages du bras droit se déroulent et s'enroulent en un poing géant de bandages (`UB_Mesh_RubberBrawlerArm_Colossus`, agrandi progressivement), aura orange. Visible et audible par tous. |
| Hitbox | Cône de 18 studs, ouverture 70°, évalué une fois à t = 0,70 ; 1 cible |
| Cinématique (si touche) | 2,5 s, de 0,70 à 3,20. 0,0–0,4 : uppercut, la cible est projetée à 12 studs de hauteur. 0,4–1,4 : la cible flotte, le poing géant se forme au-dessus d'elle. 1,4–1,9 : le poing écrase la cible au sol (ralenti **visuel** local de 0,3 s, caméra en contre-plongée). 1,9–2,5 : onde de choc, cratère, retour de la caméra. |
| Fin | 30 dégâts appliqués à t = 3,20 (atténuation comprise). Cible placée à 6 studs devant le lanceur, puis `Relevé` et invulnérabilité de 0,5 s. Jauge du lanceur → 0. |
| Échec | Coup dans le vide ; récupération de 1,0 s (0,70–1,70) ; jauge → 25 |
| Annulation | Coup non bloqué reçu pendant l'activation → annulé, jauge → 25 |
| Interactions | `Unblockable`, non parable |
| Validation serveur | Jauge, état, sol, cône évalué avec les positions serveur |
| Animation | `UB_Anim_RubberBrawlerColossusFist_Cast` (42 f ; l'export actuel de T-014 fait 36 f, à reprendre par AG-05), `UB_Anim_RubberBrawlerColossusFist_Caster` (150 f), `UB_Anim_RubberBrawlerColossusFist_Victim` (150 f), `UB_Anim_RubberBrawlerColossusFist_Whiff` (60 f) |
| VFX | `UB_Vfx_RubberBrawlerColossusFist_Aura`, `UB_Vfx_RubberBrawlerColossusFist_Shockwave`, `UB_Vfx_CommonCrater_Default` |
| Son | `UB_Sfx_RubberBrawlerColossusFist_Inflate` (enroulement et tension des bandages), `UB_Sfx_RubberBrawlerColossusFist_Impact` |
| Caméra | `UB_Anim_RubberBrawlerColossusFist_Camera` (trajectoire de caméra, 150 f) ; option « secousses réduites » : simple zoom |

## 4. Revue PI (RSK-01, CTR-PI-01) — garde-fous proposés (HYP-T006-01)

L'archétype « bagarreur élastique » existe dans un anime très connu. Le gameplay du CdCF est conservé. Pour qu'aucune ressemblance ne soit reconnaissable au premier coup d'œil, les règles suivantes s'appliquent :

1. **Noms.** Pas de nom de technique traduit ou approchant de l'œuvre de référence (pas de « Pistol », « Gatling », « Gum », « Gear », « Giant », « Bazooka »). Noms anglais de travail : *Sling Fist*, *Spring Barrage*, *Elastic Grapple*, *Meteor Spring*, *Colossus Fist*.
2. **Rafale.** Pas de « nuée de bras » floue. Le visuel montre deux poings qui frappent comme des pistons, avec des anneaux de choc orange et des spirales de ressort.
3. **Ultime.** Le bras grossit par **enroulement des bandages** en un poing de bandages. Interdits : souffler ou mordre son pouce pour gonfler, corps qui fume, bras noirci ou durci.
4. **Silhouette.** Respect de DV-01 (pas de chapeau de paille, de gilet rouge ni de cicatrice). Pas de sandales, pas de short bleu retroussé. Le bonnet orange et les bandages sont les marqueurs d'identité.
5. **Poses.** Pas de reproduction de poses emblématiques (bras tendu en arrière très loin avant un coup, poing levé au ciel en criant).
6. Toute ressemblance signalée en revue est corrigée par la configuration et les assets, sans toucher au code (RSK-01, solution de secours).

## 5. Combos de test (CA-CBT-008-1) et critères d'acceptation

| Combo | Séquence | Résultat attendu |
|---|---|---|
| RB-C1 | M1 × 4 | 14 dégâts ; temps bloqué ≈ 2,6 s ; ragdoll puis relevé ; pas de libération |
| RB-C2 | M1 × 3 → Rafale (annulation de récupération) | 9 + 10,4 dégâts avant atténuation (10 avant arrondi par coup) ; coups 7 à 11 atténués (0,9 → 0,5) ; temps bloqué < 3,0 s |
| RB-C3 | Grappin → M1 × 4 | **Libération** déclenchée pendant le knockback ou le ragdoll du finisher, quand le temps bloqué atteint 3,0 ± 0,05 s |
| RB-C4 | Ressort Météore → dash offensif → M1 × 4 | Le finisher M1 tombe dans la fenêtre anti-re-ragdoll (2,0 s) : flinch de 0,2 s seulement |

| ID | Critère |
|---|---|
| CA-CHR-002-1 | Chaque capacité respecte dégâts, portée et cooldown sur mannequin (tolérance ± 5 %). Les dégâts s'entendent **après arrondi à 0,1 par application** : la Rafale non bloquée fait 10,4 (+ 4 % par rapport à 10, dans la tolérance) |
| CA-CHR-002-2 | Le bras allongé reste attaché visuellement à l'épaule pendant tout le Poing Fronde, à 60 et à 30 FPS (capture image par image) |
| CA-CHR-002-3 | Le Grappin traverse la garde et peut être esquivé par un dash latéral bien placé |
| TA-CHR-002-1 | Poing Fronde : mannequin à 29 studs touché ; à 31 studs, pas touché. Distances mesurées au centre de la cible (§ « Mesure des portées de capacité » de `alpha-gameplay.md` §3.6, correction C-1) ; aucune assertion sur le bord exact (30 studs) |
| TA-CHR-002-2 | Rafale sur le mannequin Bloqueur : garde brisée au 4ᵉ coup ; total des dégâts = 4 × 0,3 + 4 × 1,3 = **6,4** (chaque application arrondie à 0,1 ; AN-02, ancienne valeur 6,0 fausse). Rafale non bloquée sur mannequin Statique : 8 × 1,3 = 10,4 |
| TA-CHR-002-3 | Ressort Météore sur un mannequin à 30 studs : atterrissage à 20 ± 1 studs du point de départ |
| TA-CHR-002-4 | Poing Colosse : l'ouverture de 70° est l'ouverture **totale** du cône (demi-angle 35° de chaque côté de l'axe ; `AngleDeg` = ouverture totale, le code utilise 0,5 × la valeur). Mannequin à 17 studs et 30° → touché, 30 dégâts ; mannequin à 17 studs et 40° → **manqué** (hors cône : 40° > 35°) ; mannequin à 19 studs → manqué, jauge à 25 |
| TA-CHR-002-5 | Dash offensif sans cible : 27,6 ± 1 studs |
| TA-CHR-002-6 | Combos RB-C1 à RB-C4 conformes au tableau ci-dessus |

## 6. Apparition et mort (FON-SPD, hors T-006, P-06)

- Apparition (1,5 s) : tombe du ciel, rebondit comme une balle, prend la pose. `UB_Anim_RubberBrawlerSpawn_Default`, `UB_Vfx_RubberBrawlerSpawn_Bounce`, `UB_Sfx_RubberBrawlerSpawn_Bounce`.
- Mort (1,5 s) : s'effondre et se « dégonfle » en rebondissant. `UB_Anim_RubberBrawlerDeath_Default`, `UB_Sfx_RubberBrawlerDeath_Default`.
