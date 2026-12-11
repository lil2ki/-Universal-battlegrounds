## 10.9 Disques, files et modes de jeu (PVP)

### 10.9.1 Choix d'architecture : combats dans le serveur du hub (DV-09)

| Critère | Même serveur (retenu en V1) | Serveurs réservés (V2) |
|---|---|---|
| Temps d'attente | Lancement immédiat, pas de téléportation entre places | Téléportation de 5 à 15 s, plus échecs possibles |
| Complexité | Une seule place, un seul jeu de scripts | Deux places, transfert des données de match, retour au hub |
| Tests | Testables en local dans Studio à plusieurs clients | Nécessite des tests publiés |
| Capacité | Limitée par le serveur : 4 arènes, 20 joueurs `[HYP]` | Illimitée |
| Ranked | Difficile (joueurs du même serveur seulement) | Adapté (file globale) |
| Performance | Hub + 4 combats dans un serveur : à mesurer (ENF-PERF-004) | Charge répartie |

**Conséquence** : V1 = 4 arènes dans la même place que le hub, **20 joueurs par serveur** `[HYP]` (D-03). Le passage aux serveurs réservés est préparé en V2 pour le Ranked. Le gestionnaire de match est conçu pour être réutilisé tel quel dans un serveur réservé.

### 10.9.2 Modes de jeu

| Mode | Version | Joueurs (min–max) | Lancement | Format | Durée max | Fin / victoire | Récompenses `[EQ]` |
|---|---|---|---|---|---|---|---|
| **1v1** | V1 Must | 2–2 | 2 joueurs sur le disque + compte à rebours 5 s | Premier à 2 rounds (BO3) | Round : 90 s | KO de l'adversaire ; au temps : plus haut % de PV ; égalité : round rejoué (5 rounds max, puis match nul) | Victoire 100 XP / 20 Éclats ; défaite 40 XP / 8 Éclats |
| **FFA** | V1 Must | 3–8 | ≥ 3 joueurs + compte à rebours 15 s (non réinitialisé par une arrivée) | 1 round, sans réapparition | 180 s | Dernier survivant ; au temps : plus haut % de PV parmi les survivants | 1ᵉʳ 120/25 ; 2ᵉ 80/15 ; 3ᵉ 60/12 ; autres 40/8 |
| **2v2** | V1 Should | 4–4 | 4 joueurs + 8 s ; équipes équilibrées par ordre d'arrivée (1 & 4 contre 2 & 3) | Premier à 2 rounds | Round : 120 s | Élimination de l'équipe adverse ; au temps : total de PV le plus élevé | Victoire 100/20 ; défaite 40/8 |
| **Training** | V1 Must | 1–illimité | Entrée dans la zone | Libre | — | — | Aucune |
| Ranked | V2 | 2–2 | File globale (serveurs réservés) | BO3 | 90 s | Comme 1v1 + points de classement | Classement, titres de saison |
| 4v4 | V2 | 8–8 | File | BO3 | 150 s | Comme 2v2 | À définir |
| Boss Raid | V3 | 1–6 | File | Coopératif contre un boss | 8 min | Boss vaincu | Cosmétiques de raid |
| Tournoi | V3 | 8–16 | Inscription | Élimination directe | — | Finale | Titres |

Bonus communs : +10 XP par KO, +30 XP / +5 Éclats pour le MVP.

**Règles métier communes aux modes**
- **RG-PVP-01** — Au début de chaque round : PV pleins, garde pleine, cooldowns remis à zéro, invocations supprimées, arène réinitialisée ; la jauge d'Éveil est conservée (RG-CBT-22).
- **RG-PVP-02 — Anti-farm** : aucune récompense si le match a duré < 30 s **et** que le perdant a infligé < 10 dégâts (abandon arrangé) ; les récompenses sont divisées par 2 après 5 matchs contre le même adversaire en 1 h.
- **RG-PVP-03** — Un joueur ne peut être que dans une seule file ou un seul match à la fois.

---

### FON-PVP-001 — Détection de présence sur un disque

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Objectif | Rejoindre une file simplement en marchant sur un disque. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Joueur vivant dans le hub, profil chargé, hors match. |
| Déclencheur | Le joueur entre dans le volume du disque. |
| Dépendances | FON-HUB-001 |
| Données | Position, rayon et mode de chaque disque. |

**Description.** Disque circulaire au sol (1v1 : rayon 6 studs ; 2v2 : 8 ; FFA : 10), avec un anneau lumineux et un panneau flottant (mode, joueurs présents « 1/2 », état).

**Scénario nominal**
1. Le serveur vérifie toutes les 0,25 s quels joueurs se trouvent dans le cylindre de chaque disque (rayon du disque, hauteur 8 studs).
2. Un joueur présent pendant **0,5 s consécutives** est inscrit dans la file du disque (FON-PVP-002).
3. Un joueur inscrit qui sort du cylindre pendant plus de 0,5 s est désinscrit.

**Scénarios alternatifs**
- A1 — Disque complet (2/2 en 1v1) : le joueur supplémentaire n'est pas inscrit ; message « Disque complet » ; il est poussé doucement hors du disque.
- A2 — Disque « Ranked » (V2) : panneau « Bientôt », aucune inscription.

**Gestion des erreurs**
- E1 — Joueur mort ou en apparition sur le disque : non inscrit jusqu'à ce qu'il soit en état Neutre.

**Règles métier**
- **RG-PVP-04** — La détection est faite par le serveur sur les positions, pas par des événements de contact (plus fiable, impossible à déclencher à distance).
- **RG-PVP-05** — Les délais de 0,5 s évitent l'inscription d'un joueur qui ne fait que traverser.

**Critères d'acceptation**
- CA-PVP-001-1 — Traverser un disque en courant ne déclenche pas d'inscription.
- CA-PVP-001-2 — Rester 0,5 s sur le disque inscrit le joueur ; le panneau affiche « 1/2 » en ≤ 0,5 s.

### FON-PVP-002 — File d'attente et compte à rebours

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (M) |
| Objectif | Former le match et le lancer de façon prévisible. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Joueurs inscrits par FON-PVP-001. |
| Déclencheur | Inscription ou désinscription d'un joueur. |
| Dépendances | FON-PVP-001, FON-PVP-003 |
| Données | État de chaque disque, liste ordonnée des inscrits. |

**États d'un disque**

```mermaid
stateDiagram-v2
    [*] --> Libre
    Libre --> EnAttente : 1er joueur inscrit
    EnAttente --> Libre : plus aucun joueur
    EnAttente --> CompteARebours : minimum atteint
    CompteARebours --> EnAttente : départ sous le minimum
    CompteARebours --> AttenteArene : fin du décompte, aucune arène libre
    AttenteArene --> Lancement : arène libérée
    AttenteArene --> EnAttente : départ sous le minimum
    CompteARebours --> Lancement : fin du décompte, arène libre
    Lancement --> Libre : joueurs téléportés
```

Couleurs de l'anneau : blanc (Libre), jaune (EnAttente), vert (CompteARebours), orange (AttenteArene), rouge (Lancement).

**Scénario nominal (1v1)**
1. Joueur A s'inscrit : état EnAttente, panneau « 1/2 — En attente d'un adversaire ».
2. Joueur B s'inscrit : état CompteARebours (5 s), affiché aux deux joueurs en grand au centre de l'écran.
3. À 0 : une arène libre est réservée (FON-PVP-003) ; état Lancement ; téléportation.
4. Le disque redevient Libre.

**Scénarios alternatifs**
- A1 — Un joueur quitte le disque pendant le décompte : retour à EnAttente ; le décompte s'annule.
- A2 — Aucune arène libre : état AttenteArene, panneau « Arène occupée — position 1 » ; dès qu'une arène compatible se libère, lancement prioritaire par ordre d'attente des disques.
- A3 — FFA : de 3 à 8 joueurs ; les arrivées pendant le décompte sont acceptées jusqu'à 8.
- A4 — Attente longue : après 120 s seul sur un disque, suggestion « Essayez le FFA ou la fosse » (aucune annulation forcée).

**Gestion des erreurs**
- E1 — Un joueur inscrit se déconnecte : désinscription immédiate.
- E2 — Un joueur inscrit change de combattant ou ouvre un menu interdit : impossible (RG-NAV-02, RG-CHR-03).

**Règles métier**
- **RG-PVP-06** — Le combattant utilisé est celui équipé au moment du lancement.
- **RG-PVP-07** — Les emotes restent autorisées sur le disque.

**Critères d'acceptation**
- CA-PVP-002-1 — Les 7 transitions du diagramme sont testées et correctes, avec 2 PC et 1 mobile.
- CA-PVP-002-2 — Le décompte affiché est identique (±0,3 s) sur tous les clients concernés.

### FON-PVP-003 — Allocation d'arène et téléportation

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Placer les joueurs dans une arène dédiée, prêts à combattre. |
| Dépendances | FON-PVP-002, FON-HUB-004 |
| Données | Disponibilité des arènes, compatibilité arène/mode. |

**Scénario nominal**
1. Le serveur choisit la première arène libre compatible avec le mode (tableau FON-HUB-004) et la marque **occupée**.
2. Il réinitialise l'arène et y précharge les éléments pour les clients concernés.
3. Il téléporte chaque joueur sur un point d'apparition de son équipe, orienté vers le centre.
4. Phase **Préparation** de 3 s : décompte « 3, 2, 1, COMBAT ! », apparitions (RG-SPD-02), joueurs immobiles.
5. Le gestionnaire de match prend la main (FON-PVP-004).

**Règles métier**
- **RG-PVP-08** — Un joueur dont le client n'a pas confirmé le chargement de l'arène après 5 s commence le match quand même (il apparaît dès que son client est prêt) ; après 15 s, il est retiré du match (traité comme une déconnexion, FON-PVP-005).

**Critères d'acceptation**
- CA-PVP-003-1 — Deux matchs lancés simultanément ne reçoivent jamais la même arène.
- CA-PVP-003-2 — Pendant la Préparation, aucune entrée de combat n'a d'effet.

### FON-PVP-004 — Gestionnaire de match

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 20 h (M) |
| Objectif | Arbitrer rounds, victoire, fin, récompenses et retour au hub, pour tous les modes. |
| Acteurs | ACT-04 |
| Dépendances | FON-PVP-003, FON-CBT-007, FON-MVP-001, FON-PRG-002/004/008 |
| Données | Mode, joueurs, équipes, score des rounds, chrono, journal des dégâts. |

**Scénario nominal**
1. Début de round : RG-PVP-01, Préparation 3 s, chrono démarré.
2. Pendant le round : le serveur surveille les KO et le chrono.
3. Fin de round (condition du mode atteinte) : annonce « ROUND 1 — Joueur A » 2 s ; si le match n'est pas décidé, round suivant.
4. Fin de match : calcul du MVP (FON-MVP-001), cérémonie MVP (FON-MVP-002), écran de fin (FON-NAV-009).
5. Attribution des récompenses, mise à jour des statistiques, sauvegarde (FON-PRG).
6. Retour au hub (apparition), arène libérée et réinitialisée.

```mermaid
sequenceDiagram
    participant D as Disque
    participant M as Gestionnaire de match
    participant A as Arène
    participant P as Profils
    D->>M: Lancement (mode, joueurs)
    M->>A: Réserver + réinitialiser
    M->>A: Téléporter, Préparation 3 s
    loop Chaque round
        M->>M: Combat, chrono, KO
        M-->>A: Fin de round, réinitialisation
    end
    M->>M: Calcul MVP
    M->>A: Cérémonie MVP (podium)
    M->>P: Récompenses, statistiques, sauvegarde
    M->>A: Retour au hub, libérer l'arène
```

**Règles métier**
- **RG-PVP-09** — Le résultat d'un match est décidé uniquement par le serveur.
- **RG-PVP-10** — Les récompenses sont accordées une seule fois par match et par joueur (identifiant de match unique, idempotence).

**Critères d'acceptation**
- CA-PVP-004-1 — 50 matchs 1v1 enchaînés en test (dont 10 avec un mobile) se terminent tous par un retour au hub et une arène libérée.
- CA-PVP-004-2 — Un même match n'attribue jamais deux fois ses récompenses, même en cas de double fin (KO et fin de chrono simultanés).

### FON-PVP-005 — Déconnexions et abandons

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (M) |
| Objectif | Un départ ne doit ni bloquer le match ni frustrer les autres. |
| Déclencheur | Déconnexion, réinitialisation du personnage, sortie du jeu pendant un match. |
| Dépendances | FON-PVP-004 |

**Règles métier**
- **RG-PVP-11** — 1v1 : le joueur restant gagne le match par **forfait** ; il reçoit les récompenses de victoire × 0,5 (anti-arrangement) ; la cérémonie MVP a lieu.
- **RG-PVP-12** — 2v2 : le joueur parti est compté comme éliminé ; si son équipe n'a plus de joueur, elle perd le match.
- **RG-PVP-13** — FFA : le joueur parti est classé dernier parmi les éliminés à cet instant.
- **RG-PVP-14** — Le joueur qui part perd le match, ne reçoit **aucune** récompense, et le match compte comme « abandon » dans ses statistiques.
- **RG-PVP-15** — La réinitialisation du personnage (commande Roblox « Reset ») en match est désactivée.

**Critères d'acceptation**
- CA-PVP-005-1 — Fermer le jeu au milieu d'un 1v1 donne la victoire à l'autre joueur en ≤ 2 s.

### FON-PVP-006 / FON-PVP-007 — Modes 1v1 et FFA

| Champ | 1v1 | FFA |
|---|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) | Must · V1 · 10 h (F) |
| Règles | Tableau 10.9.2 | Tableau 10.9.2 |
| Particularités | Barre de rounds en haut ; après chaque round, 2 s d'annonce | Classement en direct (survivants restants) ; éliminé → spectateur (FON-PVP-009) ou retour au hub |
| Critères d'acceptation | CA-PVP-006-1 — Au temps, le joueur ayant le plus haut % de PV gagne le round. | CA-PVP-007-1 — Avec 3 joueurs, le classement final correspond à l'ordre inverse des éliminations. |

### FON-PVP-008 — Mode 2v2

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 14 h (M) |
| Particularités | Couleurs d'équipe bleu / orange (lisibles pour les daltoniens), contour de l'allié visible à travers les murs, pas de tir allié (RG-CBT-13). |
| Critères d'acceptation | CA-PVP-008-1 — Aucune attaque n'inflige de dégâts à un allié. CA-PVP-008-2 — Avec 4 joueurs, les équipes respectent la règle d'équilibrage par ordre d'arrivée. |

### FON-PVP-009 — Mode spectateur simple

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 10 h (F) |
| Objectif | Rester impliqué après une élimination en FFA ou 2v2. |
| Description | Après la mort, la caméra suit le joueur qui a fait le KO ; flèches (ou balayage mobile) pour passer d'un survivant à l'autre ; bouton « Retour au hub » (le joueur abandonne la suite mais conserve ses récompenses de placement). |
| Critères d'acceptation | CA-PVP-009-1 — Un spectateur ne peut ni attaquer ni être ciblé. |

### Fiches courtes V2/V3 — PVP

| ID | Version | Description |
|---|---|---|
| FON-PVP-010 | V2 | **Ranked** : file globale via serveurs réservés, cote de type Elo, rangs (Bronze à Légende), saisons de 8 semaines. |
| FON-PVP-011 | V2 | **4v4** : extension du 2v2 dans une arène plus grande. |
| FON-PVP-012 | V2 | **Kill Cam** : à la mort, 3 s de reconstitution de la dernière action (positions et animations enregistrées sur 5 s), passable à tout moment, jamais en 1v1 classé si elle retarde le round. |
| FON-PVP-013 | V3 | **Boss Raid** : combat coopératif contre un boss à phases. |
| FON-PVP-014 | V3 | **Tournoi** : arbre à élimination directe dans un serveur dédié. |
| FON-PVP-015 | V3 | **Replays** : rejouer un match complet ; à n'envisager qu'après mesure de la Kill Cam. |

---

## 10.10 MVP

### FON-MVP-001 — Calcul du score MVP

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 10 h (F) |
| Objectif | Désigner la meilleure performance globale de façon pondérée et transparente. |
| Acteurs | ACT-04 |
| Préconditions | Fin de match. |
| Déclencheur | FON-PVP-004 étape 4. |
| Dépendances | Journal des dégâts (RG-CBT-16) |
| Données | KO, assistances, dégâts infligés, dégâts bloqués, survie, victoire. |

**Règles métier**
- **RG-MVP-01** — 1v1 : le MVP est le **vainqueur** du match.
- **RG-MVP-02** — FFA et 2v2 : `Score = 100 × KO + 40 × assistances + 1 × dégâts infligés + 0,3 × dégâts bloqués + 50 × victoire (1ᵉʳ en FFA, équipe gagnante en 2v2) + 20 × survie (vivant à la fin)` `[EQ]`.
- **RG-MVP-03** — Départage : plus de dégâts infligés, puis moins de morts, puis le KO le plus ancien.
- **RG-MVP-04** — Les dégâts infligés par les invocations comptent pour leur maître (RG-CHR-12) ; les dégâts aux invocations ne comptent pas.
- **RG-MVP-05** — Le détail du calcul de chaque joueur est affiché sur l'écran de fin (FON-NAV-009).

**Critères d'acceptation**
- CA-MVP-001-1 — Sur 5 matchs FFA de test, le score de chaque joueur recalculé à la main à partir du journal égale le score affiché.

### FON-MVP-002 — Cérémonie MVP

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 20 h (M) |
| Objectif | Le moment mémorable de fin de partie. |
| Acteurs | ACT-01 (MVP), ACT-03 (autres participants) |
| Préconditions | MVP désigné. |
| Déclencheur | Fin du calcul MVP. |
| Dépendances | FON-MVP-001, FON-MVP-003, FON-AUD-002 |
| Données | Animation MVP équipée par le MVP (ou animation par défaut), musique associée. |

**Scénario nominal**
1. Le combat se termine ; tous les joueurs du match sont immobilisés.
2. Le serveur annonce le MVP à tous les participants.
3. Le MVP est placé sur le **point de podium** de l'arène ; les autres participants sont placés en demi-cercle face à lui.
4. La caméra de chaque participant se centre sur le MVP (travelling de 1 s).
5. Bandeau « MVP — Nom du joueur — Combattant » ; le personnage est présenté.
6. L'animation MVP équipée est lancée ; la musique associée est jouée (catégorie « Musiques MVP ») ; les VFX s'exécutent.
7. Fin de l'animation (≤ 8 s) → écran de fin (FON-NAV-009).

**Scénarios alternatifs**
- A1 — Un participant appuie sur « Passer » (disponible après 2 s) : il quitte la cérémonie et voit directement l'écran de fin ; les autres continuent.
- A2 — Le MVP se déconnecte : la cérémonie est annulée, écran de fin direct.
- A3 — Volume « Musiques MVP » à 0 : la cérémonie se joue sans musique.

**Règles métier**
- **RG-MVP-06** — Durée de cérémonie ≤ 8 s pour toute animation MVP (gratuite ou premium) : aucune animation payante ne retarde plus les autres.
- **RG-MVP-07** — Les animations et la musique sont jouées sur chaque client à partir d'un même instant de départ envoyé par le serveur (écart toléré ≤ 0,2 s).

**Critères d'acceptation**
- CA-MVP-002-1 — Les 3 types de clients (PC-A, PC-B, MOB-A) voient la même animation à ±0,2 s.
- CA-MVP-002-2 — « Passer » à 2 s fonctionne sans perturber les autres participants.

### FON-MVP-003 — Catalogue MVP et équipement

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 10 h (F) |
| Objectif | Choisir sa célébration parmi celles possédées. |
| Dépendances | FON-NAV-004, FON-PRG-001 |
| Données | Pour chaque animation : nom, aperçu, durée, musique associée, catégorie, disponibilité, condition d'obtention, statut équipé. |

**Catégories** : Classiques (gratuites), Premium (Robux), Musicales, Événementielles (V2), Rares (récompenses de maîtrise/succès).

**Règles métier**
- **RG-MVP-08** — Une seule animation MVP équipée, valable pour tous les combattants.
- **RG-MVP-09** — Tout joueur possède dès sa première session les 3 animations classiques ; « Pose de victoire » est équipée par défaut.

**Critères d'acceptation**
- CA-MVP-003-1 — Le catalogue affiche les 7 informations listées pour chaque animation.

### FON-MVP-004 — Contenu MVP V1

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 25 h (M) |
| Contenu `[HYP]` | **Gratuites** : « Pose de victoire » (5 s), « Salut du champion » (5 s), « Démonstration de force » (5 s). **Premium** : « Drift Phonk » (8 s, musicale — morceau original ou sous licence Roblox), « Aura Éclatante » (6 s, VFX lumineux). |
| Production | Animations clés réalisées par l'équipe (DV-04), musique issue de la bibliothèque audio sous licence du Creator Store ou composition originale (CTR-PI-03). |
| Critère d'acceptation | CA-MVP-004-1 — Les 5 animations sont jouables dans la cérémonie et en prévisualisation, et chaque musique a une licence documentée dans le registre des assets. |

### 10.10.1 MVP musicaux — règles

- **RG-MVP-10** — Une musique MVP n'est intégrée que si elle est **originale** ou issue d'une source **autorisée pour un usage commercial sur Roblox** (bibliothèque sous licence du Creator Store, composition commandée avec cession de droits). Les styles visés (phonk, funk brésilien, électro, orchestral, ambiance anime) sont des **styles**, pas des morceaux existants.
- **RG-MVP-11** — Le volume des musiques MVP est indépendant et désactivable (FON-NAV-006).

### Fiche courte V2 — MVP

| ID | Description |
|---|---|
| FON-MVP-005 | MVP musicaux étendus, MVP événementiels (Halloween, fin d'année), MVP rares liés à la maîtrise, collection des titres MVP dans le profil. |
