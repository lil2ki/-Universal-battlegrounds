## 10.6 Combattants (CHR)

### FON-CHR-001 — Cadre modulaire des combattants

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 24 h (M) |
| Objectif | Un combattant = une **configuration** + des **assets**. Ajouter un combattant ne modifie pas le code des systèmes (OBJ-P1). |
| Acteurs | ACT-04, ACT-06 |
| Préconditions | Systèmes de combat, dash et ultimes disponibles. |
| Déclencheur | Équipement d'un combattant (FON-NAV-003), apparition, entrée en match. |
| Dépendances | — (fondation des domaines CHR, SPD, SKN) |

**Description.** Chaque combattant est décrit par un ensemble de fiches de configuration. Les noms ci-dessous sont des propositions, détaillées dans le CdCT :

| Fiche | Contenu fonctionnel |
|---|---|
| Identité | Identifiant, nom, surnom, archétype, difficulté, description, portrait, statut (`actif`, `bientôt`, `retiré`) |
| Statistiques | Modificateurs de vitesse (±15 %), multiplicateur des dégâts M1 (0,9–1,1) |
| Combat | 4 animations M1, attaque lourde, garde, réactions |
| Dash | Style et ajustements par type (10.5.3) |
| Capacités | 4 capacités (slots 1–4), chacune avec les champs du tableau 10.6.1 |
| Ultime | Une capacité de type `ultimate` (FON-ULT-001) |
| Animations | Références d'animations par action |
| VFX | Références d'effets par action, teinte par skin |
| Audio | Références de sons par action |
| Apparition / mort | Animations et effets par défaut (FON-SPD) |
| Skins | Liste des skins disponibles (FON-SKN) |

**Scénario nominal (ajout d'un nouveau combattant, côté équipe)**
1. L'équipe crée la fiche d'identité et les fiches de configuration à partir du modèle.
2. Elle ajoute modèle R6, animations, VFX et sons dans les dossiers d'assets prévus.
3. Si une capacité utilise un comportement inédit, un nouveau **comportement de capacité** est développé (seul code nouveau autorisé) ; sinon les comportements existants (projectile, zone, saisie, téléportation, invocation, rafale…) sont réutilisés avec de nouveaux paramètres.
4. Le statut passe à `actif` ; le combattant apparaît dans le menu.

**Règles métier**
- **RG-CHR-01** — Tous les combattants V1 sont **gratuits** et disponibles dès la première session `[HYP]` (D-02).
- **RG-CHR-02** — Un combattant `bientôt` est affiché grisé et ne peut pas être équipé.
- **RG-CHR-03** — Changement de combattant : uniquement dans le hub, hors file, au plus une fois toutes les 5 s, et seulement si le combattant est libre de toute action. *(v0.2, décision du propriétaire du 20/12/2026.)*
- **RG-CHR-04** — Chaque combattant a ses propres animations M1, garde, dash et capacités (exigence d'identité). Seules les animations de réaction aux coups, de ragdoll et de relevé sont communes.
- **RG-CHR-05** — Les écarts de statistiques entre combattants sont bornés (vitesse ±15 %, M1 ×0,9–1,1) ; l'équilibrage passe d'abord par les capacités.
- **RG-CHR-06** — Toute valeur numérique d'un combattant (dégâts, cooldowns, portées) est en configuration, modifiable sans toucher au code.

**Critères d'acceptation**
- CA-CHR-001-1 — Un combattant de test « Mannequin » créé uniquement par configuration et assets existants est jouable sans modification du code des systèmes (test d'architecture).
- CA-CHR-001-2 — Passer le statut d'un combattant à `retiré` le retire du menu sans erreur pour les joueurs qui l'avaient équipé (ils reçoivent le combattant par défaut).

### 10.6.1 Champs d'une capacité

Chaque capacité est spécifiée avec les champs suivants (exigence du master prompt) :

| Champ | Signification |
|---|---|
| Déclenchement | Touche et conditions |
| Activation | Temps de démarrage avant l'effet (télégraphie) |
| Animation | Ce que fait le corps (rig) et ce qui relève des VFX |
| Durée | Durée totale pendant laquelle le lanceur est occupé |
| Portée | Distance ou rayon |
| Dégâts | Valeur `[EQ]` |
| Cooldown | Valeur `[EQ]` |
| Hitbox | Forme et dimensions |
| Effets | Stun, knockback, ragdoll, attraction, enracinement… |
| Son | Sons associés |
| Annulation | Ce qui interrompt la capacité |
| Interactions | Bloquable, parable, interaction avec les autres mécaniques |
| Validation serveur | Ce que le serveur contrôle |

Règles communes à toutes les capacités :
- **RG-CHR-07** — Une capacité est refusée si l'état ne l'autorise pas (10.0.3) ou si son cooldown n'est pas écoulé ; le serveur vérifie toujours les deux.
- **RG-CHR-08** — Toute capacité infligeant ≥ 10 dégâts ou étant `unblockable` a une activation visible d'au moins 0,35 s.
- **RG-CHR-09** — Le cooldown démarre à la **fin** de la capacité ; s'il est interrompu pendant l'activation, il démarre quand même (anti-spam).
- **RG-CHR-10** — Sauf mention contraire, les capacités n'ont pas de super armure : un coup reçu pendant l'activation les annule.

---

### FON-CHR-002 — Combattant « Rubber Brawler »

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 55 h (Fo) — dont ultime ≈ 15 h |
| Surnom (travail) | « Le Poing Élastique » |
| Archétype | Bagarreur au corps élastique, corps à corps et allonge |
| Difficulté | ★ (accessible, combattant de découverte) |
| Identité visuelle `[HYP]` | Tenue de docker (débardeur bleu marine, pantalon cargo, bandages aux poings), bonnet orange, palette bleu/orange. **Aucun chapeau de paille, gilet rouge ni cicatrice** (DV-01). |
| Identité sonore | « Twang » élastiques, impacts sourds et caoutchouteux |
| Dépendances | FON-CHR-001, FON-CBT, FON-DSH, FON-ULT-001 |

**Réalisation de l'élasticité (contrainte R6).** Le rig R6 ne se déforme pas. Les bras étirés sont obtenus en **affichant un segment de bras allongé** (pièce étirée dynamiquement entre l'épaule et le poing) pendant que le bras réel est masqué ; le poing est une pièce séparée qui suit la trajectoire. Les « compressions » sont des changements d'échelle temporaires d'éléments visuels et des tweens de position des Motor6D (détails CdCT).

| | **1 — Poing Fronde** | **2 — Rafale Caoutchouc** | **3 — Grappin Élastique** | **4 — Ressort Météore** |
|---|---|---|---|---|
| Déclenchement | Touche 1, au sol ou en l'air | Touche 2, au sol | Touche 3, au sol | Touche 4, au sol |
| Activation | 0,35 s (bras ramené en arrière) | 0,25 s | 0,40 s (bras qui se tend) | 0,50 s (accroupi, corps comprimé) |
| Animation | Rig : armé puis extension ; VFX : bras allongé, poing qui file | Rig : posture de frappe en boucle ; VFX : multiples poings fantômes, traînées | Rig : lancer les deux bras ; VFX : deux bras allongés, saisie, retour | Rig : saut et chute ; VFX : corps « ressort », onde au sol |
| Durée | 0,8 s | 1,2 s | 1,1 s | 1,3 s |
| Portée | Ligne de 30 studs | Cône de 10 studs, 60° | Ligne de 25 studs | Bond jusqu'à 20 studs vers la cible ; impact rayon 10 |
| Dégâts | 9 | 8 × 1,25 = 10 | 7 | 10 |
| Cooldown | 7 s | 10 s | 13 s | 15 s |
| Hitbox | Boîte 2 × 2 studs se déplaçant le long de la ligne | Cône, multi-coups toutes les 0,15 s | Boîte 3 × 3 le long de la ligne, 1ʳᵉ cible | Sphère rayon 10 à l'impact |
| Effets | Knockback 12 studs | Stun maintenu pendant la rafale, dernier coup knockback 8 | Saisie : la cible est tirée au contact, puis coup de tête (stun 0,8 s) | Ragdoll 1,0 s, cratère |
| Son | Étirement + claquement | Mitraille de coups | Étirement ×2 + « snap » | Compression + impact lourd |
| Annulation | Coup reçu pendant l'activation | Coup reçu ; garde brisée de la cible ne l'arrête pas | Coup reçu pendant l'activation ; obstacle sur la ligne | Coup reçu avant le saut ; en l'air : non annulable |
| Interactions | Bloquable, parable | Bloquable (garde −25 par coup), non parable | **Non bloquable** (saisie), esquivable au dash latéral | Bloquable, non parable |
| Validation serveur | Cooldown, état, trajectoire (ligne de vue) | Cooldown, état, cible dans le cône à chaque coup | Cooldown, ligne de vue, distance ≤ 25 + tolérance | Cooldown, point d'atterrissage ≤ 20 studs, collision |

**Ultime — « Poing Colosse »** (voir FON-ULT-001 pour le déroulé commun)
- Activation 0,7 s *(v0.2, décision du propriétaire du 20/12/2026 ; 0,6 s en v0.1)* : le bras droit gonfle démesurément (pièce de bras agrandie progressivement), aura orange, son de gonflement.
- Hitbox : cône de 18 studs, 70°, une cible.
- En cas de touche : cinématique 2,5 s — la cible est projetée en l'air, le géant poing la rattrape et l'écrase au sol (caméra en contre-plongée, ralenti au moment de l'impact, onde de choc, cratère).
- Dégâts : 30. En cas d'échec : coup dans le vide, récupération 1,0 s, jauge à 25 (RG-CBT-23).

**Critères d'acceptation**
- CA-CHR-002-1 — Chaque capacité respecte dégâts, portée et cooldown du tableau sur mannequin (tolérance ±5 %).
- CA-CHR-002-2 — Le bras allongé reste attaché visuellement à l'épaule pendant toute la durée du Poing Fronde, à 60 FPS et à 30 FPS.
- CA-CHR-002-3 — Le Grappin traverse la garde et peut être esquivé par un dash latéral bien placé.

---

### FON-CHR-003 — Combattant « Void Sorcerer »

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 50 h (Fo) — dont ultime ≈ 15 h |
| Surnom (travail) | « Le Sorcier du Néant » |
| Archétype | Manipulateur de l'espace : attraction, répulsion, téléportation ; contrôle de zone à moyenne portée |
| Difficulté | ★★★ |
| Identité visuelle `[HYP]` | Long manteau gris anthracite à motifs d'étoiles, gants blancs, cheveux noirs, yeux lumineux cyan. Palette cyan/blanc/noir. **Pas de bandeau sur les yeux, pas de cheveux blancs dressés, pas d'uniforme col haut bleu nuit** (DV-01). |
| Identité sonore | Basses profondes, « zips » spatiaux, résonance cristalline |
| Dépendances | FON-CHR-001, FON-CBT, FON-DSH, FON-ULT-001 |

**Réalisation.** Peu d'animation corporelle (gestes de mains, poses), beaucoup de VFX (sphères, anneaux de distorsion, beams) : c'est pourquoi ce combattant est prévu en 2ᵉ position, il compense le coût d'animation par des effets.

| | **1 — Orbe d'Attraction** | **2 — Onde de Répulsion** | **3 — Pas du Néant** | **4 — Fracture** |
|---|---|---|---|---|
| Déclenchement | Touche 1, visée (cible verrouillée ou caméra) | Touche 2 | Touche 3, direction de visée | Touche 4, point au sol devant (visée) |
| Activation | 0,35 s | 0,30 s | 0,15 s | 0,40 s + 0,8 s de marquage au sol |
| Animation | Rig : bras tendu ; VFX : sphère cyan en rotation | Rig : paume poussée ; VFX : onde sphérique | Rig : pose ; VFX : disparition en anneau, réapparition | Rig : main au sol ; VFX : cercle de fissures lumineuses puis rupture |
| Durée | 0,6 s (lanceur) ; l'orbe dure 1,5 s | 0,6 s | 0,3 s | 0,8 s (lanceur libre pendant le marquage) |
| Portée | Projectile 40 studs, vitesse 45 studs/s ; attraction rayon 8 | Sphère rayon 10 autour du lanceur | Téléportation jusqu'à 30 studs | Cercle rayon 8 à 15 studs devant |
| Dégâts | 2 toutes les 0,5 s pendant 1,5 s = 6 | 8 | 0 | 12 |
| Cooldown | 9 s | 8 s | 7 s | 13 s |
| Hitbox | Sphère rayon 2 (projectile) puis zone rayon 8 | Sphère rayon 10 | — | Cylindre rayon 8, hauteur 10 |
| Effets | Les cibles dans la zone sont attirées vers le centre et stun pendant 1,5 s | Knockback 22 studs | Si arrivée à ≤ 4 studs **dans le dos** d'un adversaire : le prochain M1 sous 1 s inflige +50 % | Ragdoll 1,0 s, lancement de 10 studs |
| Son | Bourdonnement grave croissant | Détonation sourde | « Zip » + écho | Craquements, puis rupture cristalline |
| Annulation | Coup reçu pendant l'activation ; l'orbe disparaît si le lanceur meurt | Coup reçu pendant l'activation | Non annulable une fois lancée (0,15 s) | Coup reçu pendant l'activation ; le marquage persiste ensuite |
| Interactions | Bloquable (garde −25), non parable ; l'attraction s'applique même en garde | Bloquable, parable | Ne traverse pas les murs : point d'arrivée = dernier point libre | Bloquable, non parable ; marquage visible par tous (lisibilité) |
| Validation serveur | Projectile simulé serveur, cooldown, état | Cooldown, état, rayon | Point d'arrivée ≤ 30 studs, libre (pas dans un mur), cooldown | Point ≤ 15 studs, cooldown |

**Ultime — « Implosion »**
- Activation 0,8 s : une sphère d'implosion apparaît **sur la cible verrouillée** (ou au point visé, ≤ 40 studs) avec un cercle d'avertissement au sol visible par tous.
- Hitbox : sphère rayon 7 au point marqué, déclenchée à la fin de l'activation.
- En cas de touche : cinématique 2,5 s — l'espace se replie autour de la cible (distorsion, couleurs inversées locales), compression puis libération lumineuse.
- Dégâts : 30. Échec : récupération 1,0 s, jauge à 25.

**Critères d'acceptation**
- CA-CHR-003-1 — Une cible en garde prise dans l'Orbe d'Attraction est attirée au centre.
- CA-CHR-003-2 — Le Pas du Néant contre un mur place le lanceur devant le mur, jamais dedans (20 essais).
- CA-CHR-003-3 — Le cercle de l'ultime est visible par tous les joueurs dès le début de l'activation.

---

### FON-CHR-004 — Combattant « Shade Lord »

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 60 h (Fo) — dont ultime ≈ 15 h, invocation ≈ 12 h |
| Surnom (travail) | « Le Seigneur des Ombres » |
| Archétype | Assassin et invocateur : dagues, mobilité par les ombres, soldats d'ombre |
| Difficulté | ★★ |
| Identité visuelle `[HYP]` | Armure légère noire et violette, capuche, deux dagues courbes, yeux violets. Soldats d'ombre : silhouettes noires à contour violet. **Pas de manteau long noir ni de reprise du design d'un personnage existant ; aucun mot d'invocation emblématique** (DV-01). |
| Identité sonore | Chuchotements, lames, fumée |
| Dépendances | FON-CHR-001, FON-CBT, FON-DSH, FON-ULT-001 ; acteur ACT-08 |

| | **1 — Lames d'Ombre** | **2 — Sentinelle** | **3 — Pas d'Ombre** | **4 — Étreinte Sombre** |
|---|---|---|---|---|
| Déclenchement | Touche 1 | Touche 2 | Touche 3 (cible de référence obligatoire, ≤ 25 studs) | Touche 4, point visé |
| Activation | 0,25 s | 0,40 s | 0,20 s | 0,45 s |
| Animation | Rig : ruée et 3 entailles ; VFX : arcs violets | Rig : main levée ; VFX : soldat qui émerge du sol | Rig : enfoncement ; VFX : flaque d'ombre, réapparition | Rig : poing au sol ; VFX : mains d'ombre qui sortent du sol |
| Durée | 0,9 s | 0,8 s (lanceur) ; sentinelle 8 s | 0,6 s | 0,7 s |
| Portée | Ruée de 15 studs | Sentinelle : poursuite dans un rayon de 30 studs | Réapparition dans le dos de la cible | Cercle rayon 6, jusqu'à 25 studs |
| Dégâts | 3 × 3 = 9 | Sentinelle : 2 par coup, 1 coup/s (≈ 16 max sur 8 s) | 0 | 5 |
| Cooldown | 7 s | 16 s (débute à la disparition de la sentinelle) | 10 s | 12 s |
| Hitbox | Boîte 4 × 5 accompagnant la ruée | Sentinelle : boîte 4 × 4 devant elle | — | Cylindre rayon 6 |
| Effets | Stun 0,4 s par coup | Stun 0,3 s par coup de sentinelle | Invulnérable 0,3 s pendant l'enfoncement | **Enracinement** 1,2 s (ne peut ni se déplacer ni dasher, peut attaquer et bloquer) |
| Son | Trois sifflements de lame | Grondement grave | Bruit de liquide, chuchotement | Craquement, mains qui agrippent |
| Annulation | Coup reçu pendant l'activation | Coup reçu pendant l'activation | Non annulable | Coup reçu pendant l'activation |
| Interactions | Bloquable, parable | La sentinelle a 20 PV, peut être tuée ; ses coups sont bloquables ; elle ne peut pas saisir | Échoue sans cible (pas de consommation du cooldown) | Bloquable (garde −25) ; enracinement appliqué même en garde |
| Validation serveur | Cooldown, état, trajectoire | **Sentinelle contrôlée par le serveur** (IA simple : cible la plus proche ayant frappé son maître, sinon la plus proche) ; 1 sentinelle max | Cible valide, position derrière la cible libre | Point ≤ 25 studs, cooldown |

**Règles spécifiques**
- **RG-CHR-11** — Une seule sentinelle active par Shade Lord ; elle disparaît à la mort de son maître, à la fin du round ou après 8 s.
- **RG-CHR-12** — Les dégâts de la sentinelle sont crédités à son maître (KO, assistance, MVP) et remplissent sa jauge d'Éveil à 50 % du taux normal.

**Ultime — « Légion »**
- Activation 0,7 s : le sol s'assombrit autour du lanceur, des silhouettes se dressent ; avertissement visible.
- Hitbox : vague de soldats dans un cône de 30 studs, 60°.
- En cas de touche : cinématique 3,0 s — les soldats saisissent la cible et l'écrasent sous leur nombre ; dernier coup de dague du lanceur.
- Dégâts : 30. Échec : récupération 1,0 s, jauge à 25.

**Critères d'acceptation**
- CA-CHR-004-1 — La sentinelle ne cible jamais un allié en 2v2.
- CA-CHR-004-2 — Tuer la sentinelle démarre le cooldown de « Sentinelle ».
- CA-CHR-004-3 — L'enracinement empêche dash et déplacement mais pas la garde.

---

### Fiche courte V2 — CHR

| ID | Fonctionnalité | Description |
|---|---|---|
| FON-CHR-005 | Combattants supplémentaires | Candidats `[HYP]` : ninja à clones (clones = invocations limitées, réutilise le comportement de la sentinelle), épéiste rapide, combattant à énergie (projectiles), combattant de feu (transformations V2). Rythme : 1 combattant toutes les 4 à 8 semaines, selon la vélocité réelle. Chaque nouveau combattant suit DV-01. |

---

## 10.7 Ultimes (ULT)

### FON-ULT-001 — Cadre d'ultime cinématique

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 20 h (Fo) |
| Objectif | Un moment spectaculaire **sans** rendre le combat injuste ni l'interrompre pour les autres. |
| Acteurs | ACT-01 (lanceur), ACT-02 (cible), joueurs tiers, ACT-04 |
| Préconditions | Jauge d'Éveil = 100, état Neutre ou récupération de M1. |
| Déclencheur | Touche G / bouton « Ultime ». |
| Dépendances | FON-CBT-010, FON-CBT-006 |
| Données | Config de l'ultime (activation, hitbox, cinématique, dégâts), positions. |

**Scénario nominal**

```mermaid
sequenceDiagram
    participant J as Lanceur (client)
    participant S as Serveur
    participant C as Cible (client)
    participant T as Autres clients
    J->>S: Intention Ultime (visée)
    S->>S: Vérifie jauge = 100, état, cooldown
    S-->>J: Validé : début d'activation
    S-->>C: Activation de l'ultime (avertissement)
    S-->>T: Activation de l'ultime (avertissement)
    Note over J,T: Activation télégraphiée 0,6–0,8 s (aura, son, marquage)
    S->>S: Évalue la hitbox en fin d'activation
    alt Touche
        S->>S: Lanceur + cible → état Cinématique, invulnérables aux tiers
        S-->>J: Lancer la cinématique (caméra cinématique)
        S-->>C: Lancer la cinématique (caméra cinématique)
        S-->>T: Jouer la scène en vue normale (pas de prise de caméra)
        Note over J,C: 2,5–3,0 s maximum
        S->>S: Applique les dégâts finaux, jauge → 0
        S-->>J: Fin : retour au gameplay
        S-->>C: Fin : retour au gameplay (relevé + invulnérabilité 0,5 s)
    else Manqué
        S-->>J: Récupération 1,0 s, jauge → 25
    end
```

**Scénarios alternatifs**
- A1 — Plusieurs cibles dans la hitbox : seule la plus proche entre en cinématique ; les autres subissent 10 dégâts et un knockback.
- A2 — Le lanceur est touché pendant l'activation : l'ultime est annulé, jauge à 25 (pas de super armure, RG-CHR-10).
- A3 — Deux ultimes se touchent mutuellement : seul celui dont l'activation a commencé en premier (horloge serveur) s'applique ; l'autre lanceur récupère sa jauge à 100.
- A4 — Fin du round pendant une cinématique : le round se termine **après** la cinématique (≤ 3 s).

**Gestion des erreurs**
- E1 — Le lanceur ou la cible se déconnecte pendant la cinématique : la cinématique s'arrête, les dégâts sont appliqués si la cible est toujours présente, le lanceur restant revient au gameplay.

**Règles métier**
- **RG-ULT-01** — Activation télégraphiée de 0,6 à 0,8 s, toujours visible et audible par tous (lisibilité, ENF-ACC).
- **RG-ULT-02** — Durée de cinématique ≤ 3,0 s.
- **RG-ULT-03** — Pendant la cinématique, le lanceur et la cible sont **invulnérables aux tiers** ; les tiers continuent à jouer normalement (pas de gel global).
- **RG-ULT-04** — La caméra cinématique n'est imposée qu'au lanceur et à la cible ; elle peut être réduite à un simple zoom dans les paramètres (« secousses réduites »).
- **RG-ULT-05** — Les dégâts sont appliqués par le serveur à la fin de la cinématique, en une fois ; ils ne peuvent pas être réduits par la garde (ultime `unblockable`) mais ils sont réduits par la protection anti-combo (RG-CBT-17).
- **RG-ULT-06** — Un ultime ne peut pas achever une cible qui vient d'être **libérée** (RG-CBT-18) pendant son invulnérabilité.

**Critères d'acceptation**
- CA-ULT-001-1 — En FFA, un 3ᵉ joueur ne peut ni toucher ni être touché par le lanceur et la cible pendant la cinématique.
- CA-ULT-001-2 — La cinématique ne dure jamais plus de 3,0 s (mesure sur 10 déclenchements par combattant).
- CA-ULT-001-3 — Avec 200 ms de latence, l'avertissement est visible par la cible au moins 0,4 s avant l'impact.

### Fiches courtes V2/V3 — ULT

| ID | Version | Description |
|---|---|---|
| FON-ULT-002 | V2 | **Transformations** : état temporaire (20 s) déclenché par la jauge d'Éveil à la place de l'ultime, qui remplace certaines capacités et l'apparence (aura, couleur). Prévu pour les combattants V2. |
| FON-ULT-003 | V3 | **Variantes cachées et capacités secrètes** : ultimes alternatifs sous condition (ex. PV < 15 % et 3 parades réussies), animations rares (1 % de chance d'une variante cosmétique de cinématique), interactions spéciales entre deux combattants précis. |

---

## 10.8 Apparition et mort (SPD)

### FON-SPD-001 — Animations d'apparition

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Affirmer l'identité du combattant à chaque apparition. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Personnage créé par le serveur. |
| Déclencheur | Arrivée dans le hub, changement de combattant, début de round, réapparition (fosse). |
| Dépendances | FON-CHR-001, FON-SKN-001 (variante de skin) |

**Choix de l'animation (ordre de priorité)** : 1. apparition liée à un événement actif (V2) ; 2. apparition liée au **skin équipé**, si le skin en définit une ; 3. apparition **par défaut du combattant**.

| Combattant | Apparition par défaut | Durée |
|---|---|---|
| Rubber Brawler | Tombe du ciel, rebondit au sol comme une balle, pose | 1,5 s |
| Void Sorcerer | Une fissure spatiale s'ouvre, il en sort en marchant | 1,5 s |
| Shade Lord | Surgit d'une flaque d'ombre | 1,2 s |

**Règles métier**
- **RG-SPD-01** — Durée maximale 1,5 s ; pendant l'apparition, le combattant est invulnérable et ne peut pas agir (état Apparition).
- **RG-SPD-02** — En match, l'apparition est jouée **pendant le compte à rebours** de début de round : elle ne retarde jamais le combat.
- **RG-SPD-03** — Dans le hub, un joueur peut interrompre son apparition par une entrée de déplacement après 0,5 s.

**Critères d'acceptation**
- CA-SPD-001-1 — Aucune apparition ne dépasse 1,5 s.
- CA-SPD-001-2 — Un skin définissant une apparition remplace celle par défaut.

### FON-SPD-002 — Animations de mort

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Conclure un KO de façon marquante sans ralentir le jeu. |
| Déclencheur | PV ≤ 0. |
| Dépendances | FON-CBT-007 |

| Combattant | Mort par défaut | Durée |
|---|---|---|
| Rubber Brawler | S'effondre et se « dégonfle » en rebondissant | 1,5 s |
| Void Sorcerer | Se fragmente en éclats cyan aspirés dans un point | 1,5 s |
| Shade Lord | Se dissout en fumée noire | 1,2 s |

**Règles métier**
- **RG-SPD-04** — Durée ≤ 2,0 s ; le corps n'est plus interactif (pas de hitbox) dès le KO.
- **RG-SPD-05** — Le joueur éliminé peut passer l'animation après 0,5 s (bouton « Passer ») pour aller directement en spectateur (FON-PVP-009) ; l'animation continue pour les autres.
- **RG-SPD-06** — En qualité Basse, les morts à particules sont remplacées par un fondu simple.

**Critères d'acceptation**
- CA-SPD-002-1 — Aucune mort ne dépasse 2,0 s ; « Passer » est disponible à 0,5 s.
