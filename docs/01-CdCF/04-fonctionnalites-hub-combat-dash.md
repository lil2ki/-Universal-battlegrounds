## 10.3 Map et environnements (HUB)

### FON-HUB-001 — Map du hub

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 32 h (M) |
| Objectif | Lieu de rassemblement : apparition, socialisation, accès aux disques, à l'entraînement et aux menus. |
| Acteurs | ACT-01, ACT-06 |
| Préconditions | — |
| Déclencheur | Apparition ou retour de match. |
| Dépendances | — (support de PVP-001, HUB-002, HUB-003) |
| Données | Points d'apparition, positions des disques et des bornes. |

**Direction artistique `[HYP]`.** « Cité-arène » stylisée : grande place circulaire pavée entourée de bâtiments aux toits colorés, néons et bannières aux couleurs des combattants, ciel de fin de journée. Style Roblox low-poly propre, matériaux natifs Roblox, peu de textures.

**Zones (≈ 400 × 400 studs)**

| Zone | Contenu | Combat |
|---|---|---|
| Place centrale | 8 points d'apparition en cercle, statue centrale (vitrine du combattant le plus joué de la semaine — V2) | Interdit |
| Anneau des disques | 6 disques : 3 × 1v1, 1 × 2v2, 1 × FFA, 1 × Ranked (désactivé « Bientôt ») | Interdit |
| Terrain d'entraînement | 6 mannequins (FON-HUB-002) | Contre les mannequins uniquement |
| Fosse | Arène ouverte de 80 × 80 studs, en contrebas (FON-HUB-003) | Libre entre joueurs |
| Galerie | Bornes « Combattants », « Cosmétiques », « Boutique » ; mannequins de présentation des skins | Interdit |
| Belvédère | Point de vue sur la ville, pour les captures d'écran | Interdit |

**Règles métier**
- **RG-HUB-01** — Dans les zones « Interdit », les animations d'attaque sont jouables mais **aucune attaque n'affecte un autre joueur** (ni dégâts, ni stun, ni knockback).
- **RG-HUB-02** — Budget de construction : ≤ 8 000 parts et ≤ 150 Mo de mémoire de rendu attribuée à la map sur PC-A (mesuré via la console développeur), pour respecter ENF-PERF-003.
- **RG-HUB-03** — Le joueur qui tombe hors de la map est replacé à un point d'apparition sans perte.

**Critères d'acceptation**
- CA-HUB-001-1 — Depuis n'importe quel point d'apparition, le premier disque est atteignable en ≤ 10 s de course.
- CA-HUB-001-2 — Une attaque lancée sur un joueur dans la place centrale ne produit aucun effet de jeu sur lui.
- CA-HUB-001-3 — Le budget RG-HUB-02 est respecté.

### FON-HUB-002 — Zone d'entraînement (mode Training)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (F) |
| Objectif | Apprendre les combos et tester les combattants sans pression. |
| Acteurs | ACT-01, ACT-07 |
| Préconditions | Joueur dans le hub. |
| Déclencheur | Entrée dans la zone d'entraînement. |
| Dépendances | FON-CBT-001 à 007 |
| Données | Types de mannequins, options d'entraînement du joueur (non sauvegardées). |

**Description.** 6 mannequins : 2 **Statiques**, 1 **Bloqueur** (garde permanente), 1 **Contre-attaquant** (M1 toutes les 3 s si un joueur est à ≤ 6 studs), 1 **Mobile** (pas latéraux), 1 **Esquiveur** (dash latéral quand on lance une capacité, 50 % du temps). PV infinis : une barre affiche les dégâts cumulés, remise à zéro après 5 s sans coup.

**Panneau Training** (affiché dans la zone) : cooldowns instantanés (oui/non), jauge d'Éveil pleine (oui/non), afficher les hitboxes (oui/non), compteur de combo et de dégâts.

**Règles métier**
- **RG-HUB-04** — Aucune récompense (XP, Éclats, maîtrise, statistiques) n'est attribuée en Training.
- **RG-HUB-05** — Les options du panneau ne s'appliquent qu'au joueur qui les active et seulement dans la zone ; elles sont désactivées à la sortie.

**Critères d'acceptation**
- CA-HUB-002-1 — Avec « cooldowns instantanés », une capacité est réutilisable immédiatement après la fin de son animation.
- CA-HUB-002-2 — L'affichage des hitboxes montre le volume utilisé par le serveur pour chaque attaque.
- CA-HUB-002-3 — Sortir de la zone remet les options à « non ».

### FON-HUB-003 — Fosse de combat libre

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 8 h (F) |
| Objectif | Combat libre immédiat, sans file, ce qu'attendent les joueurs du genre. |
| Acteurs | ACT-01, ACT-02 |
| Déclencheur | Entrée dans la fosse. |
| Dépendances | FON-CBT, FON-SPD-002 |

**Scénario nominal** : en entrant, le joueur passe en mode combat (HUD de combat) ; il peut attaquer et être attaqué par tout joueur présent dans la fosse. À 0 PV : animation de mort, réapparition sur la place centrale après 3 s avec PV pleins.

**Règles métier**
- **RG-HUB-06** — Aucune récompense, statistique ni progression de maîtrise dans la fosse (anti-farm).
- **RG-HUB-07** — Un joueur ayant subi ou infligé des dégâts dans les 5 dernières secondes ne peut pas sortir de la fosse (barrière invisible) ; un message l'indique.
- **RG-HUB-08** — Les PV reviennent au maximum 3 s après la sortie.

**Critères d'acceptation**
- CA-HUB-003-1 — Un joueur hors de la fosse ne peut pas toucher un joueur dans la fosse, et inversement.

### FON-HUB-004 — Arènes de combat

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 30 h (M) |
| Objectif | Lieux de combat lisibles, adaptés à chaque mode. |
| Acteurs | ACT-01, ACT-04 |
| Dépendances | — ; utilisé par FON-PVP-003 |

**Description.** Deux designs, quatre instances dans le même serveur (DV-09), placées à ≥ 1 000 studs du hub et les unes des autres pour ne pas être visibles ni chargées ensemble :

| Arène | Design | Taille | Modes |
|---|---|---|---|
| A1, A2 | **Plateau** — plateau rocheux ouvert, quelques rochers comme couvertures | 120 × 120 studs | 1v1 |
| A3 | **Carrefour** — intersection urbaine, bâtiments en bordure, voitures, lampadaires, caisses | 160 × 160 studs | 2v2, FFA |
| A4 | **Carrefour** | 160 × 160 studs | FFA, 1v1 en débordement |

Chaque arène possède : points d'apparition par équipe (2 × 4), un **point de podium** pour la cérémonie MVP, des murs invisibles et un plafond à 80 studs, une zone de rattrapage sous le sol.

**Règles métier**
- **RG-HUB-09** — Un joueur qui passe sous la zone de rattrapage est replacé au point d'apparition de son équipe, sans dégâts ni stun.
- **RG-HUB-10** — L'arène est **réinitialisée** (props, débris) au début de chaque round.

**Critères d'acceptation**
- CA-HUB-004-1 — Depuis le hub, aucune arène n'est visible.
- CA-HUB-004-2 — Aucun point de l'arène ne permet de sortir des limites (test : dash et capacités de déplacement contre chaque mur).

### FON-HUB-005 — Destruction décorative

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 20 h (Fo) |
| Objectif | Impacts spectaculaires sans coût réseau ni physique. |
| Dépendances | FON-HUB-004, bibliothèque VFX (CdCT) |

**Description.**
- **Cratères** : les attaques marquées « impact au sol » (attaque plongeante, ultimes, certaines capacités) créent un cratère (mesh + texture de fissures) et un anneau de débris, qui disparaissent en 4 s.
- **Props destructibles** : lampadaires, caisses, murets, voitures (carrosserie cabossée) sont remplacés par une version cassée pré-découpée quand ils reçoivent un impact fort.
- **Poussière et particules** sur chaque impact au sol.
- Les bâtiments ne sont **pas** destructibles (hors périmètre, section 7).

**Règles métier**
- **RG-HUB-11** — La destruction est **purement visuelle** : elle est calculée et affichée par chaque client et ne bloque jamais une attaque ni un déplacement (pas d'effet sur le gameplay, donc pas de désynchronisation possible).
- **RG-HUB-12** — Au plus 30 débris physiques simultanés par client en qualité Élevée, 10 en Moyenne, 0 en Basse (particules uniquement).

**Critères d'acceptation**
- CA-HUB-005-1 — En qualité Basse, aucun débris physique n'est créé.
- CA-HUB-005-2 — FFA à 8 joueurs avec ultimes répétés : FPS ≥ seuil ENF-PERF-001 sur l'appareil de référence.

### Fiche courte V2 — HUB

| ID | Fonctionnalité | Description |
|---|---|---|
| FON-HUB-006 | Zones secrètes | Lieux cachés dans le hub (énigmes, titre secret à la clé), ajoutés lors des mises à jour pour relancer l'exploration. |

---

## 10.4 Combat (CBT)

### 10.4.1 Paramètres de combat `[EQ]`

| Paramètre | Valeur initiale |
|---|---|
| PV maximum | 100 (identique pour tous les combattants en V1) |
| Régénération des PV en match | Aucune |
| M1 — nombre de coups | 4 |
| M1 — dégâts par coup | 3 / 3 / 3 / 5 (total 14) |
| M1 — cadence | Démarrage 0,10 s · actif 0,10 s · récupération 0,15 s |
| M1 — fenêtre d'enchaînement | 0,5 s après la fin du coup précédent |
| M1 — mémoire d'entrée (buffer) | 0,2 s |
| M1 — délai après le 4ᵉ coup | 1,0 s |
| Stun d'un coup M1 (coups 1 à 3) | 0,45 s |
| 4ᵉ coup | Knockback de 25 studs sur 0,4 s, puis ragdoll de 1,0 s |
| Attaque lourde | Démarrage 0,45 s, 8 dégâts, brise la garde, knockback 15 studs, cooldown 5 s |
| Garde | 100 points ; M1 bloqué −15, capacité bloquée −25 ; régénération 20/s après 1,5 s sans coup bloqué |
| Réduction en blocage | 80 % des dégâts venant de face (demi-cercle avant) |
| Garde brisée | Stun 1,5 s |
| Parade parfaite | Blocage déclenché ≤ 0,20 s avant l'impact ; attaquant stun 1,0 s |
| Relevé après ragdoll | 0,4 s sans action, puis 0,5 s d'invulnérabilité |

Le combo M1 est un **« vrai combo »** : la cadence (0,35 s par coup) est plus courte que le stun infligé (0,45 s), donc les 4 coups s'enchaînent sans que la cible puisse agir, sauf parade avant le premier coup ou dash latéral entre deux combos.

### FON-CBT-001 — Attaques légères et combo M1

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 24 h (M) |
| Objectif | Attaque de base nerveuse, porte d'entrée de tous les combos. |
| Acteurs | ACT-01, ACT-02, ACT-04 |
| Préconditions | État Neutre ou récupération d'un M1 précédent ; personnage au sol ou en l'air. |
| Déclencheur | Entrée M1. |
| Dépendances | FON-CBT-006 (hitbox), FON-CBT-005 (réactions), FON-CHR-001 (animations du combattant) |
| Données | Animations M1 1–4 du combattant, sons de coup, valeurs 10.4.1. |

**Description.** Chaque combattant possède ses 4 animations M1 propres (RG-CHR-04). Le 4ᵉ coup est un **finisher** qui projette la cible.

**Scénario nominal**
1. Le joueur appuie sur M1 ; le client lance **immédiatement** l'animation du coup n°1 (retour visuel sans attendre le serveur) et envoie l'intention `M1(n°1, direction de visée)`.
2. Le serveur vérifie : état autorisé (10.0.3), délai depuis le dernier M1 ≥ cadence minimale, numéro de coup cohérent.
3. Pendant la fenêtre active (0,10 s), le serveur évalue la hitbox du coup (FON-CBT-006).
4. Si une cible est touchée : dégâts (FON-CBT-007), stun de 0,45 s (FON-CBT-005), son d'impact et VFX d'impact diffusés à tous les clients proches.
5. Le joueur rappuie dans la fenêtre d'enchaînement → coup n°2, et ainsi de suite jusqu'au n°4.
6. Le coup n°4 applique knockback + ragdoll ; le M1 passe en délai de 1,0 s.

**Scénarios alternatifs**
- A1 — Le joueur n'enchaîne pas dans les 0,5 s : la chaîne revient au coup n°1.
- A2 — Variante **lanceur** : 4ᵉ coup + Saut maintenu → la cible est projetée vers le haut (FON-CBT-009).
- A3 — Variante **plongeante** : 4ᵉ coup en l'air → la cible est projetée au sol (FON-CBT-009).
- A4 — Le coup est **bloqué** : dégâts réduits de 80 %, garde diminuée (FON-CBT-003), la chaîne continue normalement.
- A5 — L'attaquant est touché pendant son démarrage : son attaque est annulée (pas de super armure sur les M1).

**Gestion des erreurs**
- E1 — Le serveur refuse l'intention (état invalide, cadence trop rapide) : le client interrompt l'animation locale ; aucune conséquence pour la cible ; l'événement est compté dans le score de suspicion si la cadence est impossible (FON-ADM-002).

**Règles métier**
- **RG-CBT-01** — Un coup ne touche une même cible qu'une fois par activation.
- **RG-CBT-02** — Les M1 touchent **toutes** les cibles dans la hitbox (pas seulement la première), dans la limite de 3 cibles.
- **RG-CBT-03** — La direction de visée des M1 est la direction du personnage ; avec une cible verrouillée, le personnage se tourne vers elle au début de chaque coup (rotation max 45° par coup).

**Critères d'acceptation**
- CA-CBT-001-1 — Le combo complet inflige 14 dégâts à un mannequin Statique (sans réduction).
- CA-CBT-001-2 — Avec 150 ms de latence simulée, la cible ne peut ni bloquer ni dasher entre les coups 1 et 4 si le joueur enchaîne au rythme optimal.
- CA-CBT-001-3 — L'animation locale démarre à la frame suivant l'appui.

### FON-CBT-002 — Attaque lourde (brise-garde)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Objectif | Punir le blocage passif. |
| Préconditions | État Neutre ; cooldown lourd écoulé. |
| Déclencheur | Touche R / bouton « Lourd ». |
| Dépendances | FON-CBT-006, FON-CBT-003 |

**Scénario nominal** : démarrage visible de 0,45 s (éclat lumineux sur le poing ou l'arme + son de charge) → hitbox active 0,15 s, portée 6 studs → 8 dégâts + knockback 15 studs ; si la cible bloquait, sa garde est **immédiatement brisée** (stun 1,5 s, dégâts non réduits).

**Règles métier**
- **RG-CBT-04** — L'attaque lourde ne peut pas être parée (FON-CBT-004) ; elle peut être esquivée par un dash latéral ou interrompue par un coup pendant son démarrage.

**Critères d'acceptation**
- CA-CBT-002-1 — Une attaque lourde sur une cible en garde brise la garde à 100 % des essais.
- CA-CBT-002-2 — Un M1 reçu pendant le démarrage annule l'attaque lourde, et son cooldown démarre quand même (anti-spam).

### FON-CBT-003 — Blocage et jauge de garde

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 12 h (M) |
| Objectif | Défense active avec ressource limitée. |
| Préconditions | État Neutre. |
| Déclencheur | Maintien de F / « Garde ». |
| Dépendances | FON-CBT-007 |
| Données | Jauge de garde (serveur), valeurs 10.4.1. |

**Scénario nominal**
1. Le joueur maintient Garde ; animation de garde propre au combattant ; vitesse réduite à 8.
2. Un coup frappant de face (angle ≤ 90° entre l'orientation du défenseur et la direction vers l'attaquant) : dégâts × 0,2, garde diminuée, pas de stun, léger recul de 1 stud, VFX « étincelle de garde ».
3. Le joueur relâche : retour à Neutre ; la garde se régénère après 1,5 s sans coup bloqué.

**Scénarios alternatifs**
- A1 — Coup de dos : dégâts pleins et stun normal.
- A2 — Garde à 0 : **garde brisée**, stun 1,5 s, son et VFX distincts.
- A3 — Attaque lourde : garde brisée immédiatement (RG-CBT-04).
- A4 — Saisie (ex. capacité « Grappin » de Rubber Brawler) : non bloquable (RG-CBT-06).

**Règles métier**
- **RG-CBT-05** — On ne peut ni attaquer ni dasher en gardant ; lâcher la garde est instantané.
- **RG-CBT-06** — Les attaques marquées `unblockable` dans leur configuration (saisies, ultimes) ignorent la garde ; elles sont toujours **télégraphiées** (≥ 0,35 s de démarrage visible).

**Critères d'acceptation**
- CA-CBT-003-1 — 7 M1 bloqués consécutifs (7 × 15 = 105) brisent la garde.
- CA-CBT-003-2 — Un coup de dos sur un joueur en garde inflige des dégâts pleins.

### FON-CBT-004 — Parade parfaite (contre)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 8 h (M) |
| Objectif | Récompenser la lecture de l'adversaire. |
| Déclencheur | Garde commencée ≤ 0,20 s avant l'impact d'un M1 ou d'une capacité de mêlée. |
| Dépendances | FON-CBT-003 |

**Scénario nominal** : le défenseur ne subit aucun dégât ni perte de garde ; l'attaquant est stun 1,0 s ; flash blanc et son « parade » ; le défenseur a la main pour punir.

**Règles métier**
- **RG-CBT-07** — Anti-spam : si la garde est relâchée moins de 0,3 s après avoir été activée, la fenêtre de parade est désactivée pendant 1,0 s. Le serveur mesure les instants à l'aide de l'horodatage d'arrivée des intentions, corrigé de la latence estimée du joueur (tolérance détaillée dans le CdCT).
- Ne s'applique pas aux attaques lourdes, saisies, projectiles ni ultimes.

**Critères d'acceptation**
- CA-CBT-004-1 — Appuyer sur Garde de façon répétée (> 3 fois/s) ne produit aucune parade.

### FON-CBT-005 — Réactions aux coups : stun, knockback, ragdoll

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 20 h (Fo) |
| Objectif | Rendre chaque impact lisible et ressenti. |
| Dépendances | FON-CBT-007 |
| Données | Type de réaction par attaque (config) : `flinch`, `stun`, `knockback(distance, durée, direction)`, `launch(hauteur)`, `ragdoll(durée)`. |

**Description.**
- **Flinch / stun** : animation de réaction (de face ou de dos selon la direction du coup), durée du stun définie par l'attaque.
- **Knockback** : déplacement forcé dans la direction attaquant → cible ; la cible est stun pendant le déplacement.
- **Ragdoll** : le corps devient mou (effet poupée de chiffon) ; à la fin, relevé (0,4 s) puis 0,5 s d'invulnérabilité.
- **Hit-stop** : à chaque impact, l'attaquant et la cible sont figés 0,05 s (0,10 s pour un finisher), ce qui donne du poids aux coups.

**Règles métier**
- **RG-CBT-08** — Une cible en ragdoll subit 50 % des dégâts et la durée du ragdoll n'est pas prolongée.
- **RG-CBT-09** — Le knockback s'arrête contre un mur ; l'impact contre le mur inflige 2 dégâts supplémentaires et crée un cratère (FON-HUB-005).
- **RG-CBT-10** — Le serveur décide de la position finale d'un knockback ; le client de la cible joue la trajectoire, le serveur corrige si l'écart dépasse 4 studs.

**Critères d'acceptation**
- CA-CBT-005-1 — Un 4ᵉ coup M1 déplace la cible de 25 studs ± 3 en terrain dégagé.
- CA-CBT-005-2 — Avec 150 ms de latence, aucune cible ne finit à l'intérieur d'un mur après un knockback.

### FON-CBT-006 — Hitbox et détection des impacts

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 24 h (Fo) |
| Objectif | Détection juste, identique pour toutes les attaques, contrôlée par le serveur. |
| Acteurs | ACT-04 |
| Dépendances | — (fondation) |
| Données | Pour chaque attaque : forme (boîte, sphère, cône, ligne), dimensions, décalage par rapport au personnage, instant et durée actifs, nombre max de cibles, intervalle de multi-coups. |

**Description fonctionnelle.**
- **Hitbox** : volume d'attaque attaché à l'attaquant (ou à un projectile), actif pendant la fenêtre « actif » de l'attaque.
- **Hurtbox** : volume vulnérable de chaque combattant (le corps R6 + une marge de 0,5 stud pour compenser la latence).
- **Détection** : le serveur teste le chevauchement hitbox/hurtbox pendant la fenêtre active. L'attaquant peut annoncer la cible qu'il a vue touchée (« hit claim ») ; le serveur l'accepte seulement si la cible est dans la portée de l'attaque + une tolérance liée à la latence. La méthode précise (requêtes spatiales, rembobinage) est définie dans le CdCT.
- **Projectiles** : simulés par le serveur (position, vitesse) et affichés par les clients ; un projectile disparaît à la première cible touchée sauf mention « perforant ».
- **Attaques simultanées** : si deux attaques se touchent mutuellement dans la même fenêtre de 0,05 s, les deux s'appliquent (« échange de coups »). Exception : une attaque avec démarrage plus long qui a déjà été interrompue par un coup n'a pas d'effet.
- **Ligne de vue** : une attaque ne traverse pas les murs (sauf capacités marquées `ignoreWalls`).

**Règles métier**
- **RG-CBT-11** — Le client ne décide jamais seul d'un impact.
- **RG-CBT-12** — Tolérance maximale de portée accordée à une annonce client : portée + 4 studs (valeur initiale `[EQ]`), au-delà l'annonce est refusée et comptée dans le score de suspicion.
- **RG-CBT-13** — Équipe : les alliés (2v2) ne se touchent pas.

**Critères d'acceptation**
- CA-CBT-006-1 — En Training avec affichage des hitboxes, les volumes affichés correspondent à la configuration de chaque attaque.
- CA-CBT-006-2 — Une annonce client de coup à 15 studs pour un M1 de portée 5 est refusée (test TS-SEC-02).
- CA-CBT-006-3 — Deux joueurs PC-A et PC-B qui s'attaquent en même temps reçoivent tous les deux des dégâts (échange).

### FON-CBT-007 — Points de vie, dégâts, KO

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Objectif | Calcul unique et serveur des dégâts et des éliminations. |
| Dépendances | — |
| Données | PV par joueur, journal des dégâts du match (qui, à qui, combien, quand). |

**Formule** : `dégâts finaux = dégâts de base × facteur d'atténuation de combo (RG-CBT-17) × (0,2 si bloqué de face, 1 sinon) × (0,5 si cible en ragdoll, 1 sinon)`, arrondi à 0,1.

**Règles métier**
- **RG-CBT-14** — Le **KO** est attribué au dernier joueur ayant infligé des dégâts à la victime dans les 10 s précédentes ; sinon le KO est « environnemental » (sans crédit).
- **RG-CBT-15** — Une **assistance** est attribuée à tout autre joueur ayant infligé ≥ 15 dégâts à la victime dans les 10 s précédant le KO.
- **RG-CBT-16** — Chaque dégât est inscrit au journal du match, qui alimente le MVP, les statistiques et la détection d'anomalies.

**Critères d'acceptation**
- CA-CBT-007-1 — Le total des dégâts du journal égale les PV perdus par les victimes.
- CA-CBT-007-2 — Un KO après une chute sans coup depuis 10 s n'est crédité à personne.

### FON-CBT-008 — Protection anti-combo infini

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (M) |
| Objectif | Aucun joueur ne peut être tué sans pouvoir agir. |
| Dépendances | FON-CBT-005 |
| Données | Pour chaque cible : compteur de coups subis enchaînés, durée de stun cumulée. |

**Règles métier**
- **RG-CBT-17 — Atténuation** : à partir du 7ᵉ coup consécutif subi sans pause de 0,8 s, chaque coup inflige −10 % de dégâts (cumulatif, minimum 50 %).
- **RG-CBT-18 — Libération** : si la durée cumulée de stun/ragdoll d'une cible atteint **3,0 s** sans pause de 0,8 s, la cible est **libérée** : elle est repoussée de 10 studs, devient invulnérable 1,0 s et ne peut pas être saisie ; un VFX d'onde blanche le signale.
- **RG-CBT-19** — Après un relevé de ragdoll, la cible ne peut pas être remise en ragdoll pendant 2,0 s (les coups infligent des dégâts et un flinch court).

**Critères d'acceptation**
- CA-CBT-008-1 — Sur un mannequin, aucune séquence d'attaques d'un même combattant ne maintient le stun au-delà de 3,0 s (test sur les 3 combattants, combos documentés par l'équipe).
- CA-CBT-008-2 — Un combo de 12 coups voit ses coups 7 à 12 atténués conformément à RG-CBT-17.

### FON-CBT-009 — Combos aériens

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 10 h (M) |
| Objectif | Profondeur de combo. |
| Dépendances | FON-CBT-001 |

**Description.** **Lanceur** : 4ᵉ M1 + Saut maintenu → la cible est projetée de 18 studs vers le haut, l'attaquant peut sauter pour la suivre (fenêtre de 0,6 s). En l'air, la chaîne M1 recommence (3 coups max) et le 3ᵉ coup aérien est une **attaque plongeante** qui renvoie la cible au sol (cratère, ragdoll). **RG-CBT-20** — Un seul lanceur par combo.

**Critères d'acceptation**
- CA-CBT-009-1 — Un deuxième lanceur dans le même combo s'exécute comme un 4ᵉ coup normal.

### FON-CBT-010 — Jauge d'Éveil (ultime)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 6 h (F) |
| Objectif | Ressource qui débloque l'ultime selon l'implication dans le combat. |
| Dépendances | FON-CBT-007 |
| Données | Valeur 0–100 par joueur (serveur). |

**Règles métier**
- **RG-CBT-21** — Gain : +1,5 par point de dégât infligé, +1,0 par point de dégât subi, +0 sur les mannequins (sauf option Training).
- **RG-CBT-22** — La jauge est conservée entre les rounds d'un même match, remise à 0 au début de chaque match et à la sortie de la fosse.
- **RG-CBT-23** — Ultime manqué : la jauge retombe à 25 (et non à 0) ; ultime réussi : 0.

**Critères d'acceptation**
- CA-CBT-010-1 — Infliger 40 dégâts et en subir 40 remplit la jauge (60 + 40 = 100).

---

## 10.5 Dash (DSH)

### 10.5.1 Paramètres du dash `[EQ]`

| Type | Distance | Durée | Cooldown | Invulnérabilité | Particularité |
|---|---|---|---|---|---|
| Offensif | 24 studs | 0,35 s | 4,0 s | Non | Aimantation vers la cible, s'arrête à 3 studs d'elle ; M1 immédiat possible en fin de dash |
| Défensif (repli) | 20 studs | 0,30 s | 3,0 s | Non | Annule la récupération d'un M1 ; s'éloigne de la cible |
| Latéral | 16 studs | 0,25 s | 2,0 s | 0,12 s au début | Contourne une attaque |
| Aérien | 80 % du type correspondant | idem | idem | idem | 1 dash aérien par saut |

Chaque combattant peut modifier distances et durées de ±15 % et choisit son **style** visuel (10.5.3). Les trois types ont des cooldowns **indépendants** ; un **verrou global** de 0,4 s sépare deux dashes quelconques.

### FON-DSH-001 — Dash : déclenchement, direction et classification

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Un seul bouton, trois comportements choisis automatiquement selon l'intention du joueur. |
| Acteurs | ACT-01, ACT-02, ACT-04 |
| Préconditions | État Neutre ou récupération de M1 ; cooldown du type visé écoulé ; verrou global écoulé. |
| Déclencheur | Touche Dash / bouton « Dash ». |
| Dépendances | FON-CTL-001 |
| Données | Direction d'entrée, cible de référence, config de dash du combattant. |

**Détermination de la direction**
1. Si une entrée de déplacement est active : direction = entrée de déplacement **relative à la caméra** (projetée à l'horizontale).
2. Sinon : direction = avant du personnage.

**Détermination de la cible de référence**
1. La cible verrouillée si elle existe ;
2. sinon l'adversaire le plus proche à ≤ 40 studs dans un cône de 90° devant la caméra ;
3. sinon l'adversaire le plus proche à ≤ 40 studs ;
4. sinon aucune.

**Classification**

```mermaid
flowchart TD
    A[Appui Dash] --> B{Cible de référence ?}
    B -- Oui --> C[θ = angle horizontal entre<br/>direction du dash et direction vers la cible]
    C --> D{θ ≤ 50° ?}
    D -- Oui --> OFF[Dash OFFENSIF]
    D -- Non --> E{θ ≥ 130° ?}
    E -- Oui --> DEF[Dash DÉFENSIF]
    E -- Non --> LAT[Dash LATÉRAL]
    B -- Non --> F{Direction par rapport<br/>à l'avant du personnage}
    F -- Avant ±50° --> OFF2[Dash OFFENSIF<br/>sans aimantation]
    F -- Arrière ±50° --> DEF
    F -- Côté --> LAT
```

**Scénario nominal**
1. Le client calcule direction et type, lance **immédiatement** l'animation et les VFX du dash du combattant pour ce type, et envoie l'intention `Dash(type, direction, cible)`.
2. Le serveur vérifie état, cooldown du type, verrou global, et recalcule la classification avec ses propres positions (tolérance de 10° sur les seuils).
3. Le serveur valide : le déplacement s'exécute (le client du joueur le simule pour la fluidité ; le serveur contrôle la position finale).
4. Les autres clients reçoivent l'événement et jouent l'animation et les VFX du dash.
5. Le cooldown du type démarre à la fin du dash.

**Scénarios alternatifs**
- A1 — Désaccord de classification client/serveur hors tolérance : le serveur impose son type ; le client corrige au mieux (rare, cas de forte latence).
- A2 — Obstacle sur la trajectoire : le dash s'arrête devant l'obstacle (pas de traversée de murs).
- A3 — Dash depuis la récupération d'un M1 : la récupération est annulée (« dash-cancel »).

**Gestion des erreurs**
- E1 — Refus serveur (cooldown, état) : le client annule l'animation et replace le personnage ; le HUD affiche le cooldown réel.
- E2 — Déplacement final du client > distance prévue × 1,2 : position corrigée par le serveur, +points de suspicion (FON-ADM-002).

**Règles métier**
- **RG-DSH-01** — Impossible en Stun, Ragdoll, Relevé, Cinématique, Blocage, Apparition, Mort.
- **RG-DSH-02** — Un dash n'inflige jamais de dégâts par lui-même (sauf mention explicite dans une capacité).
- **RG-DSH-03** — Les seuils 50°/130° et la distance de 40 studs sont des paramètres de configuration globaux.

**Critères d'acceptation**
- CA-DSH-001-1 — Avec un adversaire devant, dash + avant = offensif ; dash + arrière = défensif ; dash + gauche = latéral (10 essais sur 10, PC et mobile).
- CA-DSH-001-2 — Sans adversaire à 40 studs, dash sans entrée = offensif sans aimantation.
- CA-DSH-001-3 — Deux appuis à 0,2 s d'intervalle ne produisent qu'un seul dash (verrou global).

### FON-DSH-002 — Dash offensif

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (M) |
| Objectif | Engager le combat et entrer en combo. |
| Dépendances | FON-DSH-001, FON-CBT-001 |

**Scénario nominal** : le combattant fonce vers la cible en suivant le style de son combattant ; la trajectoire se corrige vers la cible de 15° max sur toute la durée ; il s'arrête à 3 studs de la cible ou à la distance max. Si la cible est à ≤ 5 studs à la fin, un M1 pressé dans les 0,3 s suivantes démarre **sans délai de démarrage** (« frappe d'élan »).

**Règles métier**
- **RG-DSH-04** — Le dash offensif est interruptible : un coup reçu pendant le dash l'arrête (stun normal).
- **RG-DSH-05** — L'aimantation ne s'applique qu'à la cible de référence et ne peut pas faire traverser un obstacle.

**Critères d'acceptation**
- CA-DSH-002-1 — Sur un mannequin à 15 studs, le dash s'arrête à 3 ± 1 studs.
- CA-DSH-002-2 — La frappe d'élan raccourcit le premier M1 de 0,10 s.

### FON-DSH-003 — Dash défensif (repli stratégique)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 6 h (F) |
| Objectif | Créer de la distance et sortir d'une pression. |

**Scénario nominal** : recul de 20 studs à l'opposé de la cible avec l'animation de repli du combattant (orientation conservée face à la cible) ; peut annuler la récupération d'un M1 ; cooldown 3,0 s.

**Règles métier**
- **RG-DSH-06** — Pas d'invulnérabilité : un projectile ou une attaque à longue portée peut toucher pendant le repli.

**Critères d'acceptation**
- CA-DSH-003-1 — Le combattant reste orienté vers la cible pendant tout le repli.

### FON-DSH-004 — Dash latéral et dash aérien

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 4 h (F) |
| Objectif | Esquive courte et mobilité aérienne. |

**Règles métier**
- **RG-DSH-07** — Le dash latéral accorde 0,12 s d'invulnérabilité au début ; c'est la **seule** esquive avec invulnérabilité.
- **RG-DSH-08** — Un seul dash aérien par saut, rechargé à l'atterrissage, à 80 % de la distance.

**Critères d'acceptation**
- CA-DSH-004-1 — Une attaque lourde dont l'impact tombe dans les 0,12 s d'invulnérabilité ne touche pas.
- CA-DSH-004-2 — Un second dash aérien avant atterrissage est refusé.

### 10.5.3 Identité du dash par combattant

| Combattant | Offensif | Défensif | Latéral | Son |
|---|---|---|---|---|
| Rubber Brawler | Étire un bras jusqu'au point d'arrivée et s'y propulse comme une fronde (bras étiré en procédural) | Bond élastique en arrière, corps « compressé » puis relâché | Rebond sur le côté avec légère déformation | « Twang » élastique |
| Void Sorcerer | Disparition / réapparition (téléportation à 80 % du trajet + glissade de 20 %), distorsion de l'air | Clignement arrière avec anneau de distorsion | Micro-téléportation, image rémanente bleutée | Souffle grave, « zip » spatial |
| Shade Lord | Plonge dans son ombre au sol et ressurgit devant la cible | Se dissout en fumée noire et se reforme en arrière | Pas d'ombre, traînée sombre | Chuchotement, froissement |

Rubber Brawler a une distance offensive de +15 % ; Void Sorcerer un dash latéral de −15 % de durée ; Shade Lord un dash défensif de +10 % de distance `[EQ]`.

### Fiche courte V2 — DSH

| ID | Fonctionnalité | Description |
|---|---|---|
| FON-DSH-005 | Perfect Dash | Un dash latéral déclenché ≤ 0,15 s avant un impact déclenche un ralenti local de 0,3 s et +10 d'Éveil ; une fois toutes les 8 s maximum. Validé par le serveur avec la même tolérance que la parade. |
