# 10. Description détaillée des fonctionnalités

## 10.0 Conventions communes

### 10.0.1 Unités et conventions

- Distances en **studs** (unité Roblox ; un avatar R6 mesure environ 5 studs). Durées en **secondes (s)**.
- Toutes les valeurs marquées `[EQ]` sont des **valeurs initiales d'équilibrage**, stockées en configuration et ajustées en playtest.
- « Le serveur valide » signifie : le client envoie une **intention** (ex. « je lance la capacité 2 vers telle direction ») ; le serveur vérifie l'état, le cooldown, la portée et décide du résultat. Le client n'envoie **jamais** de dégâts ni de résultat (règle RG-GEN-01, section 13).
- Format des fiches : chaque fonctionnalité V1 suit la structure en 17 points demandée (identifiant, nom, description, objectif, acteurs, préconditions, déclencheur, scénario nominal, alternatifs, erreurs, règles métier, données, dépendances, MoSCoW, critères d'acceptation, version, estimation). Les fonctionnalités V2/V3 sont décrites en fiche courte ; elles seront détaillées quand elles entreront dans un backlog de release (Definition of Ready, plan Agile).

### 10.0.2 Commandes V1

| Action | PC (clavier/souris) | Mobile (tactile) |
|---|---|---|
| Se déplacer | Z Q S D / W A S D (selon disposition clavier détectée) | Joystick virtuel (gauche) |
| Caméra | Souris (clic droit maintenu) ou caméra verrouillée | Glisser sur la moitié droite de l'écran |
| Courir | Maj gauche (maintenir) | Bouton « Course » (bascule) |
| Sauter | Espace | Bouton « Saut » |
| Attaque légère (M1) | Clic gauche | Bouton « Attaque » |
| Attaque lourde | R | Bouton « Lourd » |
| Bloquer | F (maintenir) | Bouton « Garde » (maintenir) |
| Dash | E `[HYP]` (Q est réservé au déplacement en AZERTY) — rebinding V2 | Bouton « Dash » |
| Capacités 1 à 4 | 1, 2, 3, 4 | 4 boutons en arc autour du bouton Attaque |
| Ultime | G (visible quand la jauge est pleine) | Bouton « Ultime » (apparaît quand la jauge est pleine) |
| Verrouiller une cible | Molette (clic) ou T | Bouton « Cible » |
| Verrouillage caméra (épaule) | Ctrl gauche (bascule) | Non applicable (caméra déjà libre) |
| Roue d'emotes | B | Bouton « Emote » (hub) |

> La touche Dash diffère de la référence du genre (Q) car Q sert au déplacement sur clavier AZERTY. Hypothèse `[HYP]` : E par défaut, Q proposé automatiquement si le clavier est QWERTY (détection impossible de façon fiable : on affichera un choix au premier lancement, voir D-13).

### 10.0.3 États d'un combattant

Tout combattant est à chaque instant dans **un seul** état. Les règles de combat se lisent dans ce tableau ; le serveur est la référence de l'état.

| État | Bouger | M1 / Lourd | Capacités | Bloquer | Dash | Ultime | Emote | Touchable |
|---|---|---|---|---|---|---|---|---|
| **Neutre** | Oui | Oui | Oui | Oui | Oui | Si jauge pleine | Si hors combat (RG-EMO-01) | Oui |
| **Attaque — démarrage/actif** | Non (léger avancement scripté) | Mise en mémoire de la prochaine entrée (buffer 0,2 s) | Non | Non | Non | Non | Non | Oui |
| **Attaque — récupération** | Non | Enchaînement M1 | Récupération d'un M1 seulement (annulation de récupération) | Non | Récupération d'un M1 seulement (annulation) | Récupération d'un M1 seulement | Non | Oui |
| **Blocage** | Oui, vitesse 8 | Non | Non | — | Non | Non | Non | Oui (dégâts réduits de face) |
| **Dash** | Trajectoire imposée | M1 à la fin du dash offensif | Non | Non | Non | Non | Non | Oui, sauf invulnérabilité du dash latéral |
| **Stun** | Non | Non | Non | Non | Non | Non | Non | Oui |
| **Ragdoll** | Non | Non | Non | Non | Non | Non | Non | Oui (dégâts réduits, RG-CBT-08) |
| **Relevé** | Non (0,4 s) | Non | Non | Non | Non | Non | Non | Non |
| **Cinématique** | Non | Non | Non | Non | Non | Non | Non | Non (par des tiers) |
| **Emote** | Annule l'emote | Annule l'emote et s'exécute | Idem | Idem | Idem | Idem | — | Oui |
| **Apparition** | Non | Non | Non | Non | Non | Non | Non | Non |
| **Mort** | Non | Non | Non | Non | Non | Non | Non | Non |

> **Annulation de récupération** *(v0.2, décision du propriétaire du 20/12/2026)*. Seule la récupération d'un **M1** peut être annulée par un dash, une capacité ou l'ultime. La récupération d'une attaque lourde, d'une capacité ou d'un ultime manqué va à son terme.

```mermaid
stateDiagram-v2
    [*] --> Apparition
    Apparition --> Neutre
    Neutre --> Attaque : M1 / Lourd / capacité
    Attaque --> Neutre : fin d'animation
    Attaque --> Dash : annulation en récupération d'un M1
    Neutre --> Blocage : maintien Garde
    Blocage --> Neutre : relâchement
    Blocage --> Stun : garde brisée
    Neutre --> Dash
    Dash --> Attaque : M1 en fin de dash offensif
    Dash --> Neutre
    Neutre --> Emote
    Emote --> Neutre : toute entrée
    Neutre --> Stun : coup reçu
    Attaque --> Stun : coup reçu
    Stun --> Neutre : fin du stun
    Stun --> Ragdoll : coup final / knockback fort
    Ragdoll --> Relevé
    Relevé --> Neutre
    Neutre --> Cinématique : ultime réussi (lanceur et cible)
    Cinématique --> Neutre
    Neutre --> Mort : PV ≤ 0
    Stun --> Mort : PV ≤ 0
    Ragdoll --> Mort : PV ≤ 0
    Mort --> [*]
```

---

## 10.1 Navigation et interfaces (NAV)

### 10.1.1 Carte des interfaces et transitions

```mermaid
flowchart LR
    L[Écran de lancement<br/>et chargement] --> T{Première session ?}
    T -- Oui --> TUTO[Tutoriel<br/>FON-NAV-013]
    T -- Non --> HUB[Hub + menu principal<br/>FON-NAV-002]
    TUTO --> HUB
    HUB <--> CHAR[Combattants<br/>FON-NAV-003]
    HUB <--> COS[Cosmétiques<br/>Skins · Emotes · MVP<br/>FON-NAV-004]
    HUB <--> SHOP[Boutique<br/>FON-NAV-005]
    HUB <--> SET[Paramètres<br/>FON-NAV-006]
    HUB <--> PROF[Profil & stats<br/>FON-NAV-007]
    COS <--> SHOP
    HUB -- monte sur un disque --> Q[Overlay de file<br/>FON-PVP-002]
    Q -- quitte le disque --> HUB
    Q -- lancement --> CBT[HUD de combat<br/>FON-NAV-008]
    CBT --> END[Fin de partie + MVP<br/>FON-NAV-009]
    END --> HUB
    HUB -- entre en zone Training --> TR[HUD Training]
    TR --> HUB
```

Règles de transition communes :
- **RG-NAV-01** — Un seul menu plein écran est ouvert à la fois ; ouvrir un menu ferme le précédent. Le bouton « Retour » (PC : Échap… réservé par Roblox, donc bouton « ✕ » à l'écran ; mobile : bouton « ✕ ») ramène au hub.
- **RG-NAV-02** — Les menus Combattants, Cosmétiques et Boutique sont **inaccessibles en match** ; leurs boutons sont masqués dans le HUD de combat. Paramètres reste accessible partout.
- **RG-NAV-03** — Ouvrir un menu dans le hub n'immobilise pas le personnage côté serveur mais désactive les entrées de combat côté client tant que le menu est ouvert.
- **RG-NAV-04** — Toute action qui modifie l'inventaire ou l'équipement passe par une requête serveur ; l'interface affiche un état « en cours » puis le résultat confirmé par le serveur (jamais un succès supposé).

---

### FON-NAV-001 — Écran de lancement et chargement initial

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Objectif | Afficher une identité forte dès l'arrivée et garantir que les éléments indispensables sont chargés avant de jouer. |
| Acteurs | ACT-01, ACT-04, ACT-05 |
| Préconditions | Le joueur a rejoint un serveur du jeu. |
| Déclencheur | Arrivée du joueur dans le serveur. |
| Dépendances | FON-PRG-001 (chargement du profil) |
| Données | Liste des assets prioritaires (UI, sons d'interface, animations du combattant équipé), profil joueur. |

**Description.** Écran plein écran au logo du jeu avec barre de progression en deux étapes : « Chargement des ressources » puis « Chargement du profil ». À la fin, fondu vers le hub (ou vers le tutoriel lors de la première session).

**Scénario nominal**
1. Le joueur rejoint le serveur ; l'écran de chargement remplace l'écran Roblox par défaut.
2. Le client précharge les assets prioritaires et affiche la progression (pourcentage d'assets chargés).
3. En parallèle, le serveur charge le profil du joueur (FON-PRG-001) et notifie le client quand il est prêt.
4. Quand les deux étapes sont terminées, le bouton « JOUER » apparaît ; un clic (ou 3 s d'attente) lance le fondu.
5. Le personnage apparaît au point d'apparition du hub avec l'animation d'apparition de son combattant (FON-SPD-001).

**Scénarios alternatifs**
- A1 — Préchargement long : après 10 s, un bouton « Passer » permet d'entrer avec les assets restants chargés en arrière-plan (les sons ou VFX non chargés seront joués dès leur disponibilité).
- A2 — Première session : redirection vers le tutoriel (FON-NAV-013) au lieu du hub libre.

**Gestion des erreurs**
- E1 — Profil non chargé après 15 s : message « Vos données n'ont pas pu être chargées. Nouvelle tentative… » ; le serveur réessaie (FON-PRG-001). Après 3 échecs : le joueur est expulsé avec le message « Données indisponibles, réessayez dans quelques minutes » afin d'**éviter d'écraser** son profil par un profil vide (RG-PRG-02).
- E2 — Un asset échoue au préchargement : il est ignoré, l'échec est journalisé côté client, le chargement continue.

**Règles métier**
- **RG-NAV-05** — Le joueur ne peut pas entrer dans le hub tant que son profil n'est pas chargé.
- **RG-NAV-06** — Le chargement ne précharge que le combattant équipé ; les autres combattants sont chargés à la demande.

**Critères d'acceptation**
- CA-NAV-001-1 — Sur l'appareil MOB-A, le hub est jouable en ≤ 25 s après l'arrivée dans le serveur, en Wi-Fi (ENF-PERF-005).
- CA-NAV-001-2 — Un profil volontairement indisponible (simulation d'échec en Studio) conduit à l'expulsion après 3 tentatives, sans aucune écriture du profil.
- CA-NAV-001-3 — Le bouton « Passer » apparaît à 10 s si le préchargement n'est pas terminé.

---

### FON-NAV-002 — Menu principal du hub

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (F) |
| Objectif | Donner un accès rapide (≤ 2 interactions) à toutes les fonctions hors combat. |
| Acteurs | ACT-01 |
| Préconditions | Profil chargé, joueur dans le hub. |
| Déclencheur | Le joueur est dans le hub (affichage permanent). |
| Dépendances | FON-NAV-001 |
| Données | Niveau, XP, Éclats, combattant équipé, notifications (récompense quotidienne disponible). |

**Description.** Bandeau latéral (PC : gauche ; mobile : haut à gauche, icônes seules) avec les boutons **Combattants**, **Cosmétiques**, **Boutique**, **Profil**, **Paramètres**. En haut : niveau, barre d'XP, solde d'Éclats. Un point rouge signale une nouveauté (récompense, objet débloqué).

**Scénario nominal**
1. Le joueur clique ou touche un bouton du bandeau.
2. Le menu correspondant s'ouvre en plein écran avec une animation ≤ 0,2 s.
3. Le joueur ferme le menu avec « ✕ » et revient au hub.

**Scénarios alternatifs**
- A1 — Des bornes physiques dans le hub (FON-HUB-001) ouvrent le même menu lorsque le joueur s'en approche et appuie sur l'invite (« E » / toucher).

**Gestion des erreurs**
- E1 — Données d'en-tête non reçues : affichage « — » à la place des valeurs ; rafraîchissement à la prochaine mise à jour serveur.

**Règles métier** : RG-NAV-01 à RG-NAV-04.

**Critères d'acceptation**
- CA-NAV-002-1 — Chaque menu est accessible en 1 interaction depuis le hub, sur PC et mobile.
- CA-NAV-002-2 — Sur un écran mobile 16:9 de 6 pouces, aucun bouton du bandeau ne fait moins de 44 × 44 pixels logiques et aucun ne chevauche le joystick.
- CA-NAV-002-3 — Le solde d'Éclats se met à jour ≤ 1 s après une transaction confirmée.

---

### FON-NAV-003 — Menu des combattants

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 10 h (F) |
| Objectif | Choisir son combattant et découvrir ses capacités. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Joueur dans le hub, hors file d'attente. |
| Déclencheur | Bouton « Combattants ». |
| Dépendances | FON-CHR-001, FON-PRG-003 (maîtrise, affichage) |
| Données | Liste des combattants (config), combattant équipé, niveau de maîtrise par combattant. |

**Description.** Grille de cartes (portrait, nom, surnom, archétype, difficulté ★1–3). La sélection d'une carte affiche à droite : description, liste des capacités 1–4 avec nom, touche, courte description, l'ultime, le niveau de maîtrise et un bouton **« Équiper »**.

**Scénario nominal**
1. Le joueur ouvre le menu ; le combattant équipé est surligné.
2. Il sélectionne une autre carte ; le panneau de détail se met à jour.
3. Il appuie sur « Équiper ».
4. Le client envoie la requête `équiper combattant X` ; le serveur vérifie RG-CHR-01 à RG-CHR-03.
5. Le serveur remplace le personnage du joueur par le combattant X à la même position, joue l'animation d'apparition (FON-SPD-001) et sauvegarde le choix dans le profil.
6. Le menu se ferme.

**Scénarios alternatifs**
- A1 — Le joueur est sur un disque ou dans une file : le bouton « Équiper » est désactivé avec l'info-bulle « Quittez la file pour changer de combattant ».
- A2 — Le joueur est en Training : changement autorisé, il réapparaît au point de la zone Training.

**Gestion des erreurs**
- E1 — Refus serveur (changement trop rapide, RG-CHR-03) : message « Patientez X s avant de changer de combattant ».

**Règles métier** : RG-CHR-01 à RG-CHR-03 (FON-CHR-001).

**Critères d'acceptation**
- CA-NAV-003-1 — Équiper un combattant le fait apparaître en ≤ 2 s avec ses propres capacités actives.
- CA-NAV-003-2 — Le choix est conservé après déconnexion/reconnexion.
- CA-NAV-003-3 — En file d'attente, « Équiper » est désactivé.

---

### FON-NAV-004 — Menu Cosmétiques (Skins, Emotes, MVP)

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (F) |
| Objectif | Consulter, prévisualiser et équiper ses cosmétiques depuis un seul menu. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Joueur dans le hub. |
| Déclencheur | Bouton « Cosmétiques » ou borne du hub. |
| Dépendances | FON-SKN-001, FON-EMO-001, FON-MVP-003 |
| Données | Catalogue (config), inventaire du joueur, équipements actuels. |

**Description.** Trois onglets partageant le même composant « catalogue » : **Skins** (filtré par combattant), **Emotes**, **MVP**. Chaque objet affiche : nom, vignette, rareté (Commun, Rare, Épique, Légendaire), statut (**Possédé / Équipé / Verrouillé**), condition d'obtention (« Maîtrise 5 », « 500 Éclats », « 149 R$ »). Une **prévisualisation** 3D (fenêtre avec le combattant du joueur) joue le skin, l'emote ou l'animation MVP en boucle.

**Scénario nominal (équiper un objet possédé)**
1. Le joueur choisit un onglet puis un objet.
2. La prévisualisation se lance.
3. Il appuie sur « Équiper » ; requête au serveur.
4. Le serveur vérifie la possession, enregistre l'équipement, confirme.
5. Le statut passe à « Équipé » ; l'ancien objet repasse à « Possédé ».

**Scénarios alternatifs**
- A1 — Objet verrouillé achetable : le bouton devient « Acheter » et ouvre la fiche d'achat (FON-SHP-001 ou FON-SHP-002).
- A2 — Objet verrouillé non achetable (récompense) : bouton grisé, condition affichée.
- A3 — Onglet Emotes : « Équiper » ouvre le choix de l'emplacement 1–8 de la roue (FON-EMO-001).

**Gestion des erreurs**
- E1 — Refus serveur (objet non possédé) : message « Objet non possédé » et rafraîchissement de l'inventaire (cas d'une désynchronisation ou d'une tentative de triche).

**Règles métier** : RG-SKN-01, RG-EMO-03, RG-MVP-06.

**Critères d'acceptation**
- CA-NAV-004-1 — Un objet non possédé ne peut pas être équipé, même en forçant la requête depuis le client (test de sécurité TS-SEC-04).
- CA-NAV-004-2 — La prévisualisation démarre en ≤ 1 s après la sélection sur PC-A.

---

### FON-NAV-005 — Interface Boutique

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 12 h (F) |
| Objectif | Présenter les offres et déclencher les achats. |
| Acteurs | ACT-01c, ACT-04, ACT-05 |
| Préconditions | Joueur dans le hub. |
| Déclencheur | Bouton « Boutique » ou bouton « Acheter » d'un catalogue. |
| Dépendances | FON-SHP-001 à 003 |
| Données | Offres (config : objet, prix Robux et/ou Éclats, ID de produit Roblox), inventaire. |

**Description.** Sections : **En vedette** (3 offres), **Skins**, **Emotes**, **MVP**, **Pass**. Chaque offre : vignette, nom, prix (R$ et/ou Éclats), bouton « Acheter » ou « Possédé ». La fiche d'une offre réutilise la prévisualisation de FON-NAV-004.

**Scénario nominal** : voir FON-SHP-001 (Robux) et FON-SHP-002 (Éclats).

**Règles métier**
- **RG-NAV-07** — Un objet possédé n'est jamais revendu : son bouton affiche « Possédé » et ne déclenche aucun achat.
- **RG-NAV-08** — Les prix affichés proviennent de la configuration serveur, jamais d'une valeur codée dans l'interface.

**Critères d'acceptation**
- CA-NAV-005-1 — Toutes les offres affichent un prix cohérent avec la configuration serveur.
- CA-NAV-005-2 — Un objet possédé n'a pas de bouton d'achat actif.

---

### FON-NAV-006 — Paramètres

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (F) |
| Objectif | Adapter le jeu à l'appareil et aux préférences ; accessibilité (ENF-ACC). |
| Acteurs | ACT-01 |
| Préconditions | Aucune (accessible partout, y compris en match). |
| Déclencheur | Bouton « Paramètres ». |
| Dépendances | FON-PRG-001 (sauvegarde), FON-AUD-002 |
| Données | Bloc `settings` du profil. |

**Paramètres V1**

| Paramètre | Valeurs | Défaut |
|---|---|---|
| Volume général | 0–100 % | 80 % |
| Volume effets sonores | 0–100 % | 100 % |
| Volume musique d'ambiance | 0–100 % | 50 % |
| Volume musiques MVP | 0–100 % | 80 % |
| Volume emotes musicales des autres joueurs | 0–100 % | 60 % |
| Qualité des effets visuels | Auto / Bas / Moyen / Élevé | Auto |
| Secousses de caméra | Activées / Réduites / Désactivées | Activées |
| Réduction des flashs | Oui / Non | Non |
| Afficher les dégâts | Oui / Non | Oui |
| Afficher ping et FPS | Oui / Non | Non |
| Touche de dash (PC) | E / Q | Choisie au 1ᵉʳ lancement (D-13) |
| Langue | Anglais / Français | Langue du compte Roblox |
| Opacité des boutons tactiles | 30–100 % | 80 % |

**Scénario nominal**
1. Le joueur modifie un paramètre ; l'effet est **immédiat** côté client.
2. À la fermeture du menu, le client envoie le bloc de paramètres au serveur, qui le valide (types et bornes) et le sauvegarde.

**Gestion des erreurs**
- E1 — Valeur hors bornes reçue par le serveur : elle est ramenée à la borne la plus proche (pas de rejet de tout le bloc).

**Règles métier**
- **RG-NAV-09** — Le mode « Auto » de qualité VFX choisit Bas sur mobile si le FPS moyen des 10 dernières secondes est < 30, Moyen entre 30 et 50, Élevé au-delà ; réévaluation toutes les 30 s, avec une hystérésis de 5 FPS pour éviter les oscillations.

**Critères d'acceptation**
- CA-NAV-006-1 — Chaque curseur de volume agit sur sa seule catégorie (vérification par catégorie de son).
- CA-NAV-006-2 — Les paramètres sont restaurés après reconnexion.
- CA-NAV-006-3 — En qualité « Bas », le nombre de particules émises par les VFX d'une capacité est réduit d'au moins 60 % par rapport à « Élevé ».

---

### FON-NAV-007 — Profil et statistiques

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 8 h (F) |
| Objectif | Valoriser la progression du joueur. |
| Acteurs | ACT-01 |
| Préconditions | Profil chargé. |
| Déclencheur | Bouton « Profil ». |
| Dépendances | FON-PRG-002 à 006 |
| Données | Statistiques (FON-PRG-004), niveau, titres, maîtrises. |

**Description.** Onglet « Général » : niveau, titre équipé, matchs, victoires, taux de victoire, KO, morts, ratio KO/mort, dégâts totaux, nombre de MVP. Onglet « Combattants » : mêmes statistiques par combattant + niveau de maîtrise. Onglet « Titres » : titres possédés, bouton « Équiper ».

**Critères d'acceptation**
- CA-NAV-007-1 — Après un match, les statistiques affichées sont égales à celles du profil sauvegardé (vérification via commande admin).

---

### FON-NAV-008 — HUD de combat

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (M) |
| Objectif | Donner en un coup d'œil l'état du combat sans masquer l'action. |
| Acteurs | ACT-01, ACT-03 |
| Préconditions | Le joueur est en match, en Training ou dans la fosse. |
| Déclencheur | Entrée en état de combat (téléportation en arène, entrée en zone). |
| Dépendances | FON-CBT-007, FON-CBT-010, FON-CBT-003 |
| Données | PV, jauge de garde, jauge d'Éveil, cooldowns, chrono du round, score des rounds, PV des adversaires. |

**Éléments**

| Élément | Position (PC) | Comportement |
|---|---|---|
| Barre de PV du joueur | Bas centre | Animation de perte en 2 temps (rouge immédiat, gris qui rattrape en 0,5 s) |
| Jauge de garde | Sous la barre de PV, visible seulement en blocage ou si < 100 | Clignote sous 25 % |
| Jauge d'Éveil | Bas centre, au-dessus des PV | Brille et affiche « G » quand pleine |
| Capacités 1–4 + dash | Bas droite | Icône, touche, cooldown en balayage circulaire + secondes restantes |
| Barres de PV au-dessus des adversaires | Dans le monde | Visibles ≤ 60 studs |
| Chrono et score des rounds | Haut centre | Format « 1 – 0 · 01:12 » |
| Fil des éliminations | Haut droite | « A ⚔ B », 4 lignes max, 5 s chacune |
| Compteur de combo | Centre droit | Visible à partir de 3 coups consécutifs donnés |
| Nombres de dégâts | Sur la cible | Désactivables (FON-NAV-006) |

Sur mobile, les boutons de combat (FON-NAV-010) remplacent l'affichage des touches.

**Critères d'acceptation**
- CA-NAV-008-1 — Le cooldown affiché d'une capacité correspond à celui du serveur à ±0,1 s.
- CA-NAV-008-2 — Sur MOB-A, aucun élément du HUD ne recouvre les boutons tactiles.

---

### FON-NAV-009 — Interface de fin de partie

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 10 h (F) |
| Objectif | Annoncer le résultat, rendre le MVP transparent et montrer les gains. |
| Acteurs | ACT-01, ACT-03 |
| Préconditions | Fin de match déterminée par FON-PVP-004. |
| Déclencheur | Fin de la cérémonie MVP (FON-MVP-002) ou passage de celle-ci. |
| Dépendances | FON-MVP-001, FON-PRG-002, FON-PRG-008 |
| Données | Résultat, tableau des scores, détail du score MVP, gains XP et Éclats, progression de niveau. |

**Scénario nominal**
1. Bandeau « VICTOIRE » / « DÉFAITE » / « Nᵉ PLACE » (FFA) pendant 1,5 s.
2. Tableau : joueur, combattant, KO, assistances, dégâts infligés, dégâts bloqués, **score MVP** ; le MVP est mis en avant.
3. Gains : XP (barre qui se remplit, passage de niveau animé), Éclats, maîtrise.
4. Bouton « Retour au hub » ; retour automatique après 10 s.

**Critères d'acceptation**
- CA-NAV-009-1 — Le détail du score MVP permet de recalculer le score affiché avec la formule RG-MVP-02.
- CA-NAV-009-2 — Le retour automatique intervient à 10 s ± 1 s.

---

### FON-NAV-010 — Contrôles tactiles mobiles

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Rendre le combat jouable au pouce sur téléphone (DV-07). |
| Acteurs | ACT-01d |
| Préconditions | Appareil tactile détecté. |
| Déclencheur | Apparition du personnage. |
| Dépendances | FON-CTL-001 |
| Données | Disposition des boutons, opacité (paramètres). |

**Disposition (main droite).** Bouton « Attaque » (le plus grand, 1,4× les autres) ; en arc au-dessus : capacités 1 à 4 ; à gauche de l'arc : « Lourd » et « Garde » ; au-dessus : « Dash » et « Saut » ; « Ultime » apparaît au-dessus d'« Attaque » quand la jauge est pleine. Joystick dynamique à gauche.

**Règles métier**
- **RG-NAV-10** — Une capacité dirigée sur mobile vise **la cible verrouillée**, sinon l'adversaire le plus proche dans un cône de 90° devant la caméra, sinon la direction de la caméra (« visée assistée »).
- **RG-NAV-11** — Le bouton Garde agit en maintien ; Course agit en bascule.
- **RG-NAV-12** — Les boutons de combat sont masqués dans les menus et pendant les cinématiques.

**Critères d'acceptation**
- CA-NAV-010-1 — Un testeur réalise le combo M1 complet + capacité 1 + dash sur MOB-A sans erreur d'appui dans 8 essais sur 10.
- CA-NAV-010-2 — Tous les boutons font au moins 56 px logiques (Attaque : au moins 80 px).

---

### FON-NAV-013 — Tutoriel de première session

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Should · V1 · 8 h (F) |
| Objectif | Faire comprendre en ≤ 90 s les bases (déplacement, M1, dash, capacité, disque). |
| Acteurs | ACT-01a |
| Préconditions | Profil neuf (`tutorialDone = false`). |
| Déclencheur | Fin du chargement initial. |
| Dépendances | FON-HUB-002 |

**Scénario nominal** : le joueur apparaît dans la zone Training face à un mannequin ; 5 étapes guidées par bulles : (1) se déplacer, (2) combo M1 sur le mannequin, (3) dash vers le mannequin puis en arrière, (4) capacité 1, (5) flèche vers les disques PVP. Un bouton « Passer le tutoriel » est visible en permanence. Fin : récompense 50 Éclats, `tutorialDone = true`.

**Critères d'acceptation**
- CA-NAV-013-1 — Le tutoriel ne se relance pas à la session suivante.
- CA-NAV-013-2 — « Passer » met fin au tutoriel sans récompense et sans blocage.

---

### Fiches courtes V2 — NAV

| ID | Fonctionnalité | Description |
|---|---|---|
| FON-NAV-011 | Classements | Tableaux in-game (victoires, KO, niveau) hebdomadaires et globaux, basés sur des données ordonnées côté serveur ; affichage de 100 joueurs. |
| FON-NAV-012 | Support manette | Mappage complet des actions, navigation des menus au D-pad avec sélection visible, icônes de boutons dynamiques. |

---

## 10.2 Contrôles et déplacement (CTL)

### FON-CTL-001 — Déplacement et caméra

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 18 h (M) |
| Objectif | Mouvement réactif et caméra lisible, base de toutes les mécaniques. |
| Acteurs | ACT-01 |
| Préconditions | Personnage apparu, état Neutre. |
| Déclencheur | Entrée de déplacement. |
| Dépendances | — |
| Données | Vitesses `[EQ]` par combattant (CharacterConfig). |

**Valeurs initiales `[EQ]`** : marche 16 studs/s, course 24 studs/s, saut standard Roblox (≈ 7 studs de hauteur), vitesse en blocage 8. Chaque combattant peut modifier ces valeurs de ±15 % maximum (RG-CHR-05).

**Caméra**
- Troisième personne, distance 12 studs par défaut (zoom 8–20).
- **Verrouillage caméra** (Ctrl) : caméra d'épaule, le personnage s'oriente vers la caméra.
- **Verrouillage de cible** (T / bouton « Cible ») : la caméra cadre le joueur et la cible ; le personnage fait face à la cible ; la cible verrouillée est marquée d'un losange. Rupture automatique si la cible dépasse 60 studs, meurt ou sort de la ligne de vue plus de 2 s.
- **Secousses** : déclenchées par les impacts lourds, réglables (FON-NAV-006).

**Scénario nominal (verrouillage)**
1. Le joueur appuie sur « Cible ».
2. Le client choisit l'adversaire le plus proche dans un cône de 90° devant la caméra, à ≤ 60 studs ; à défaut, le plus proche à ≤ 60 studs.
3. Le verrouillage est actif ; un nouvel appui le libère, un appui long (0,4 s) passe à la cible suivante.

**Règles métier**
- **RG-CTL-01** — Les vitesses de déplacement sont appliquées par le serveur au personnage ; le client ne peut pas les modifier (contrôle ADM-002).
- **RG-CTL-02** — Le verrouillage de cible est une aide de **caméra et de visée** uniquement ; il ne modifie jamais la portée d'une attaque.

**Critères d'acceptation**
- CA-CTL-001-1 — Un appui sur une touche de déplacement produit un mouvement visible à la frame suivante sur PC-A.
- CA-CTL-001-2 — Le verrouillage se rompt au-delà de 60 studs.

### FON-CTL-002 — Schéma d'inputs PC

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 6 h (F) |
| Objectif | Associer chaque touche à une action selon 10.0.2 et éviter les conflits avec les raccourcis Roblox. |
| Préconditions / Déclencheur | Clavier détecté / toute entrée clavier ou souris. |

**Règles métier**
- **RG-CTL-03** — Les entrées de combat sont ignorées quand une zone de saisie de texte (chat) a le focus.
- **RG-CTL-04** — Une même touche ne déclenche qu'une action à la fois ; priorité : Ultime > Capacité > Dash > Lourd > M1.

**Critères d'acceptation**
- CA-CTL-002-1 — Taper « 1234 » dans le chat ne déclenche aucune capacité.
