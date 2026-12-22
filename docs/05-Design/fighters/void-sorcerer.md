# Fiche combattant — Void Sorcerer (FON-CHR-003)

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) |
| Statut | ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` |
| Configuration | `src/shared/Config/Fighters/VoidSorcerer.lua` (`alpha-config.md` §4) |
| Nom | Nom de travail conservé (D-06). Surnom : « Le Sorcier du Néant ». Revue PI avant publication. |
| Archétype · difficulté | Manipulateur de l'espace (attraction, répulsion, téléportation), contrôle de zone à moyenne portée · ★★★ |
| Identité visuelle `[HYP]` (CdCF, non tranchée) | Long manteau gris anthracite à motifs d'étoiles, gants blancs, cheveux noirs, yeux lumineux cyan. Palette cyan, blanc et noir. Pas de bandeau sur les yeux, pas de cheveux blancs dressés, pas d'uniforme à col haut bleu nuit (DV-01). |
| Identité sonore | Basses profondes, « zips » spatiaux, résonance cristalline |
| Réalisation | Peu d'animation corporelle (gestes de main, poses), beaucoup de VFX (RSK-02). Le motif visuel commun est la **constellation** : points d'étoile reliés par des lignes fines, sur un fond de distorsion. |

Les quatre slots (`Ability1` à `Ability4`, touches 1 à 4) et l'ultime (`Ultimate`, touche G) renseignent tous les champs du tableau 10.6.1 et appliquent RG-CHR-04 à RG-CHR-10 (`alpha-gameplay.md` §5). Temps en secondes depuis l'acceptation serveur ; frames à 60 FPS.

## 1. Base : M1, lourde, garde, dash

| Action | Règles | Animation (AG-05) | VFX (AG-06) | SFX (AG-07) |
|---|---|---|---|---|
| M1 1 à 4 | Communes (§3.1) ; multiplicateur M1 1,0 | `UB_Anim_VoidSorcererM1_Hit1` (paume droite, 21 f) ; `_Hit2` (revers gauche) ; `_Hit3` (double paume) ; `_Hit4` (finisher : poussée à deux mains) | `UB_Vfx_VoidSorcererM1_Ripple` (petite distorsion à l'impact), `UB_Vfx_CommonHitSpark_Light` | `UB_Sfx_VoidSorcererM1_Swing`, `UB_Sfx_CommonHit_Light` |
| Lourde « Paume Gravitique » | Communes (§3.2) | `UB_Anim_VoidSorcererHeavy_Strike` : paume ramenée à la hanche (0–27 f), poussée (27–36 f), récupération (36–60 f) | `UB_Vfx_VoidSorcererHeavy_Charge` (points d'étoile qui convergent sur la paume, visible par tous dès t = 0), `UB_Vfx_CommonHitSpark_Heavy` | `UB_Sfx_VoidSorcererHeavy_Charge`, `UB_Sfx_CommonHit_Heavy` |
| Garde | Communes (§3.3, §3.4) | `UB_Anim_VoidSorcererGuard_Idle` : main ouverte levée, paume vers l'avant | `UB_Vfx_VoidSorcererGuard_Disc` (disque de distorsion translucide) + `UB_Vfx_CommonGuardSpark_Default` | `UB_Sfx_CommonBlock_Default` |
| Dash offensif (24 studs, 0,35 s) | §4.2 ; téléportation sur 80 % du trajet, glissade sur les 20 % restants | `UB_Anim_VoidSorcererDash_Offensive` (pose de disparition 6 f, glissade 9 f) | `UB_Vfx_VoidSorcererDash_Vanish`, `UB_Vfx_VoidSorcererDash_Appear` | `UB_Sfx_VoidSorcererDash_Zip` |
| Dash défensif (20 studs, 0,30 s) | §4.3 | `UB_Anim_VoidSorcererDash_Defensive` | `UB_Vfx_VoidSorcererDash_Ring` (anneau de distorsion) | `UB_Sfx_VoidSorcererDash_Zip` |
| Dash latéral (16 studs, **0,2125 s**) | §4.4 ; durée × 0,85 ; invulnérabilité 0,12 s inchangée | `UB_Anim_VoidSorcererDash_Lateral` (13 f) | `UB_Vfx_VoidSorcererDash_Afterimage` (image rémanente bleutée) | `UB_Sfx_VoidSorcererDash_Zip` |

## 2. Capacités

### 2.1 `Ability1` — Orbe d'Attraction (`PullOrb`)

| Champ (10.6.1) | Valeur |
|---|---|
| Déclenchement | Touche 1, au sol. Visée : cible verrouillée ; sinon point visé par la souris ; sur mobile, règle RG-NAV-10. |
| Activation | 0,35 s (21 f) : bras tendu |
| Chronologie | 0,00–0,35 activation · 0,35 projectile lancé (45 studs/s, 40 studs au plus, soit 0,89 s de vol) · 0,60 lanceur libre · au contact d'une cible ou d'un obstacle, ou en fin de portée : zone de rayon 8 pendant 1,5 s, coups à +0,25, +0,75 et +1,25 s |
| Durée | 0,60 s pour le lanceur ; la zone dure 1,5 s |
| Portée · hitbox | Projectile : sphère de rayon 2, qui ne fait pas de dégâts lui-même. Zone : sphère de rayon 8, jusqu'à 4 cibles. |
| Dégâts · cooldown | 3 × 2 = 6 · 9 s |
| Effets | Les cibles dans la zone sont attirées vers le centre (12 studs/s, arrêt à 1,5 stud) et restent en stun tant qu'elles y sont (renouvelé toutes les 0,2 s `[ZoneStunRefresh]`, chaque renouvellement donnant un stun de 0,25 s `[ZoneStunDuration]`, supérieur à l'intervalle pour que le stun soit continu ; 1,5 s au plus, durée de la zone). Les renouvellements (`_Hold`, 0 dégât) ne comptent ni comme coups de l'atténuation anti-combo ni dans la jauge d'Éveil. Une cible en garde est **attirée quand même**, mais pas étourdie. |
| Annulation | Coup non bloqué reçu pendant l'activation ; l'orbe et la zone disparaissent si le lanceur meurt |
| Interactions | Bloquable : dégâts × 0,2, garde −25 **une seule fois** par activation (IC-10). Non parable (projectile). |
| Validation serveur | Projectile simulé par le serveur ; état ; cooldown |
| Animation | `UB_Anim_VoidSorcererPullOrb_Cast` (36 f) |
| VFX | `UB_Vfx_VoidSorcererPullOrb_Projectile` : noyau sombre entouré de trois anneaux d'étoiles en gyroscope (pas de boule bleue pleine, voir §4). `UB_Vfx_VoidSorcererPullOrb_Zone` : spirale de points d'étoile aspirés vers le centre, rayon 8 lisible au sol. |
| Son | `UB_Sfx_VoidSorcererPullOrb_Hum` (bourdonnement grave croissant, en boucle pendant la zone) |

### 2.2 `Ability2` — Onde de Répulsion (`RepulseWave`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 2, au sol |
| Activation | 0,30 s (18 f) : paume ramenée puis poussée |
| Chronologie | 0,00–0,30 activation · 0,30–0,40 sphère active · 0,40–0,60 récupération |
| Durée | 0,60 s |
| Portée · hitbox | Sphère de rayon 10 centrée sur le lanceur ; jusqu'à 4 cibles |
| Dégâts · cooldown | 8 · 8 s |
| Effets | Knockback de 22 studs en 0,45 s, puis stun de 0,20 s |
| Annulation | Coup non bloqué reçu pendant l'activation |
| Interactions | Bloquable (dégâts × 0,2, garde −25) ; **parable** (impact à 0,30 s : la parade met le lanceur en stun 1,0 s) |
| Validation serveur | État, cooldown, rayon avec les positions serveur |
| Animation | `UB_Anim_VoidSorcererRepulseWave_Cast` (36 f) |
| VFX | `UB_Vfx_VoidSorcererRepulseWave_Wave` : onde sphérique blanc-cyan à facettes (voir §4, pas de rouge) |
| Son | `UB_Sfx_VoidSorcererRepulseWave_Blast` (détonation sourde) |

### 2.3 `Ability3` — Pas du Néant (`VoidStep`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 3, au sol. Direction : vers la cible verrouillée ; sinon direction de la caméra projetée à l'horizontale ; sur mobile, RG-NAV-10. |
| Activation | 0,15 s (9 f) |
| Chronologie | 0,00–0,15 disparition · 0,15 téléportation · 0,15–0,30 réapparition et pose |
| Durée | 0,30 s |
| Portée | Jusqu'à 30 studs. Point d'arrivée = point le plus lointain sur la ligne, à 1,5 stud au moins d'un mur, posé au sol (chute de 12 studs au plus). Sinon, dernier point valide. Jamais dans un mur. |
| Dégâts · cooldown | 0 · 7 s |
| Effets | **Bonus de dos** : si l'arrivée est à ≤ 4 studs d'un adversaire et dans son dos (angle ≥ 120° entre l'avant de la cible et le vecteur cible → lanceur), le prochain M1 lancé dans la seconde fait +50 %. Le bonus est consommé par ce M1, qu'il touche ou non. |
| Annulation | Non annulable une fois lancée |
| Interactions | Pas d'invulnérabilité (seul le dash latéral en a, RG-DSH-07). Ne traverse pas les murs. |
| Validation serveur | Point d'arrivée ≤ 30 studs, libre, au sol ; cooldown |
| Animation | `UB_Anim_VoidSorcererVoidStep_Cast` (18 f) |
| VFX | `UB_Vfx_VoidSorcererVoidStep_Vanish` (anneau qui se referme), `UB_Vfx_VoidSorcererVoidStep_Appear`, `UB_Vfx_VoidSorcererVoidStep_Backstab` (étoile cyan sur la main tant que le bonus est actif) |
| Son | `UB_Sfx_VoidSorcererVoidStep_Zip` (« zip » + écho) |

### 2.4 `Ability4` — Fracture (`Fracture`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche 4, au sol. Point visé : cible verrouillée si elle est à ≤ 15 studs ; sinon point visé ramené à 15 studs ; sur mobile, RG-NAV-10. Le point visé s'arrête au premier obstacle, reculé de 1,5 stud `[Fighters.Tech.AimWallMargin]`. Une cible hors de vue n'est pas verrouillable : candidat suivant, sinon point droit devant le lanceur, borné au mur (R-01). |
| Activation | 0,40 s (24 f) : main posée au sol |
| Chronologie | 0,00–0,40 activation · 0,40–1,20 marquage au sol de rayon 8, **visible par tous** · 0,40–0,80 récupération du lanceur · 0,80 lanceur libre · 1,20 rupture, une seule évaluation |
| Durée | 0,80 s pour le lanceur (IC-04) ; télégraphie totale de 1,20 s |
| Portée · hitbox | Point à ≤ 15 studs ; cylindre de rayon 8 et de hauteur 10 ; jusqu'à 4 cibles |
| Dégâts · cooldown | 12 · 13 s |
| Effets | Ragdoll de 1,0 s et projection de 10 studs vers le haut ; cratère visuel |
| Annulation | Coup non bloqué reçu pendant l'activation. Après l'activation, le marquage persiste, même si le lanceur est touché ou meurt. |
| Interactions | Bloquable (dégâts × 0,2, garde −25, pas de ragdoll) ; non parable |
| Validation serveur | Point ≤ 15 studs, cooldown, état |
| Animation | `UB_Anim_VoidSorcererFracture_Cast` (48 f) |
| VFX | `UB_Vfx_VoidSorcererFracture_Marking` (cercle de fissures lumineuses en constellation, rayon 8), `UB_Vfx_VoidSorcererFracture_Rupture` (éclats cristallins vers le haut), `UB_Vfx_CommonCrater_Default` |
| Son | `UB_Sfx_VoidSorcererFracture_Crackle` (craquements pendant le marquage), `UB_Sfx_VoidSorcererFracture_Shatter` (rupture cristalline) |

## 3. `Ultimate` — Implosion (`Implosion`)

| Champ | Valeur |
|---|---|
| Déclenchement | Touche G, jauge à 100, au sol, état `Neutre` ou récupération de M1 |
| Point | Position de la cible verrouillée au début de l'activation, si elle est à ≤ 40 studs ; sinon point visé ramené à 40 studs ; sur mobile, RG-NAV-10. Le point est **figé** : il ne suit pas la cible. Il s'arrête au premier obstacle, reculé de 1,5 stud `[Fighters.Tech.AimWallMargin]` ; une cible hors de vue n'est pas verrouillable (candidat suivant, sinon point droit devant le lanceur, borné au mur) (R-01). |
| Activation | 0,80 s (48 f) : sphère d'implosion et cercle d'avertissement de rayon 7 au sol, visibles par tous dès t = 0 (CA-CHR-003-3) |
| Hitbox | Sphère de rayon 7 au point, évaluée une fois à t = 0,80. La cible la plus proche du centre entre en cinématique ; les autres subissent 10 dégâts et un knockback de 12 studs. |
| Cinématique (si touche) | 2,5 s, de 0,80 à 3,30. 0,0–0,5 : la grille d'étoiles se replie autour de la cible. 0,5–1,8 : compression, inversion locale des couleurs (désactivée si « réduction des flashs » est active, ENF-ACC-002). 1,8–2,2 : libération lumineuse blanche. 2,2–2,5 : retour de la caméra. |
| Fin | 30 dégâts à t = 3,30. Cible posée au sol au point de l'implosion, puis `Relevé` et invulnérabilité de 0,5 s. Jauge → 0. |
| Échec | Récupération de 1,0 s (0,80–1,80) ; jauge → 25 |
| Annulation | Coup non bloqué reçu pendant l'activation → annulé, jauge → 25 |
| Interactions | `Unblockable`, non parable. La cible peut sortir du cercle pendant l'activation : un dash latéral de 16 studs suffit depuis le centre (rayon 7). |
| Validation serveur | Jauge, état, distance du point ≤ 40 studs, évaluation avec les positions serveur |
| Animation | `UB_Anim_VoidSorcererImplosion_Cast` (48 f), `UB_Anim_VoidSorcererImplosion_Caster` (150 f), `UB_Anim_VoidSorcererImplosion_Victim` (150 f), `UB_Anim_VoidSorcererImplosion_Whiff` (60 f), `UB_Anim_VoidSorcererImplosion_Camera` (150 f) |
| VFX | `UB_Vfx_VoidSorcererImplosion_WarningCircle`, `UB_Vfx_VoidSorcererImplosion_Sphere`, `UB_Vfx_VoidSorcererImplosion_Fold`, `UB_Vfx_VoidSorcererImplosion_Release` |
| Son | `UB_Sfx_VoidSorcererImplosion_Charge` (basse montante), `UB_Sfx_VoidSorcererImplosion_Release` (résonance cristalline) |

## 4. Revue PI (RSK-01, CTR-PI-01) — garde-fous proposés (HYP-T006-01)

Le trio attraction, répulsion et téléportation rappelle, par archétype, un personnage d'anime connu. Le gameplay du CdCF est conservé. Les garde-fous suivants évitent toute ressemblance reconnaissable :

1. **Noms.** Pas de « Lapse », « Reversal », « Hollow », « Infinity », « Domain », ni de noms de couleur pour les techniques. Noms anglais de travail : *Pull Orb*, *Repulse Wave*, *Void Step*, *Fracture*, *Implosion*.
2. **Couleurs.** Palette cyan, blanc et noir seulement. Jamais de trio bleu / rouge / violet, ni de fusion de deux sphères de couleurs opposées.
3. **Formes.** L'orbe est un gyroscope d'anneaux d'étoiles autour d'un noyau sombre, jamais une boule bleue pleine. L'onde est une coque blanche à facettes.
4. **Gestes.** Pas de signe de main (doigts croisés, index et majeur levés), pas de geste de doigt pointé avant une technique. Les gestes sont la paume ouverte et la main posée au sol.
5. **Concepts.** Pas de barrière d'intouchabilité, pas de « domaine » qui enferme l'adversaire, pas de bandeau ni de lunettes noires.
6. **Visage.** Les yeux lumineux cyan (`[HYP]` du CdCF) sont à examiner en revue PI. Alternative possible : reflets blancs en forme d'étoile. AG-02 ne tranche pas.

## 5. Combos de test (CA-CBT-008-1) et critères d'acceptation

| Combo | Séquence | Résultat attendu |
|---|---|---|
| VS-C1 | Orbe (zone) → M1 × 4 pendant l'attraction | Temps bloqué **≤ 3,05 s dans tous les cas** (CA-CBT-008-1) ; la libération (3,0 ± 0,05 s) n'est pas garantie, elle dépend du rythme du joueur. Lancement immédiat : le combo plafonne à environ 2,85 s, sans libération et sans dépassement. Libération conditionnelle : si le premier M1 démarre au plus tôt environ 0,36 s après l'Orbe (par exemple après une marche de 7 studs), le temps bloqué atteint 3,0 s pendant le knockback ou le ragdoll du finisher et la libération se déclenche (correction C-2, interprétation I-2 de T-010). Deux tests : « lancement immédiat, pas de dépassement » et « marche de 7 studs, libération à 3,0 ± 0,05 s » |
| VS-C2 | Pas du Néant dans le dos (≤ 4 studs) → M1 × 4 | Coup 1 = 4,5 ; total 15,5 |
| VS-C3 | Onde → dash offensif → M1 | Pas de vrai combo : la cible redevient libre 0,65 s après l'impact (0,45 + 0,20) et peut dasher avant le premier M1 |
| VS-C4 | Fracture → M1 sur la cible en ragdoll | M1 à 50 % des dégâts ; ragdoll non prolongé |

| ID | Critère |
|---|---|
| CA-CHR-003-1 | Une cible en garde prise dans l'Orbe d'Attraction est attirée au centre |
| CA-CHR-003-2 | Le Pas du Néant contre un mur place le lanceur devant le mur, jamais dedans (20 essais) |
| CA-CHR-003-3 | Le cercle de l'ultime est visible par tous les joueurs dès le début de l'activation |
| TA-CHR-003-1 | Orbe sur un mannequin à 40 studs : zone créée 0,89 ± 0,05 s après le lancement, 6 dégâts au total. **Contact du projectile** : la cible est touchée quand son **centre** passe à ≤ 2 studs (`ProjectileRadius`) de la trajectoire, entre 0 et la portée de 40 studs (comme le code, `Shapes.lineHit`) ; la sphère de rayon 2 ne compte pas contre le corps. Un mannequin dont le centre est à 40 studs est touché en fin de course, la zone naît à 0,89 s |
| TA-CHR-003-2 | Onde : recul de 22 ± 3 studs ; parée par une garde levée 0,15 s avant, elle met le lanceur en stun 1,0 s |
| TA-CHR-003-3 | Pas du Néant en terrain dégagé : déplacement de 30 ± 0,5 studs ; le bonus de dos ne s'applique pas après 1,0 s |
| TA-CHR-003-4 | Fracture : marquage visible par les 2 clients à t = 0,40 ; une cible sortie du cercle avant t = 1,20 n'est pas touchée |
| TA-CHR-003-5 | Implosion : une cible qui sort du cercle (dash latéral) pendant l'activation n'est pas touchée ; jauge du lanceur à 25 |
| TA-CHR-003-6 | Combos VS-C1 à VS-C4 conformes au tableau ci-dessus |

## 6. Apparition et mort (FON-SPD, hors T-006, P-06)

- Apparition (1,5 s) : une fissure spatiale s'ouvre, il en sort en marchant. `UB_Anim_VoidSorcererSpawn_Default`, `UB_Vfx_VoidSorcererSpawn_Rift`, `UB_Sfx_VoidSorcererSpawn_Rift`.
- Mort (1,5 s) : il se fragmente en éclats cyan aspirés dans un point. `UB_Anim_VoidSorcererDeath_Default`, `UB_Vfx_VoidSorcererDeath_Shatter`, `UB_Sfx_VoidSorcererDeath_Default`.
