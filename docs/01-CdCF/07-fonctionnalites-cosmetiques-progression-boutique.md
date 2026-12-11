## 10.11 Emotes (EMO)

### FON-EMO-001 — Roue d'emotes et équipement

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (F) |
| Objectif | Exprimer sa personnalité rapidement. |
| Acteurs | ACT-01 |
| Préconditions | Profil chargé ; au moins une emote possédée. |
| Déclencheur | Touche B / bouton « Emote ». |
| Dépendances | FON-NAV-004, FON-PRG-001 |
| Données | Emotes possédées, 8 emplacements de roue (`emoteSlots[1..8]`). |

**Scénario nominal**
1. Le joueur appuie sur B (maintien) ; la roue s'affiche avec 8 emplacements.
2. Il oriente la souris (ou le pouce) vers une emote et relâche : l'emote est jouée.
3. Le client joue l'animation immédiatement ; le serveur valide la possession et diffuse l'emote aux autres joueurs.

**Scénarios alternatifs**
- A1 — Emplacement vide : rien ne se passe ; l'emplacement affiche « + » qui ouvre le catalogue.
- A2 — Mobile : un appui ouvre la roue, un second appui sur l'emote la lance.
- A3 — Équiper depuis le catalogue : choix de l'emplacement 1 à 8 ; une emote déjà placée change d'emplacement (pas de doublon).

**Règles métier**
- **RG-EMO-01** — Conditions d'utilisation : hub, disque, Training, fosse et match **uniquement hors combat**, c'est-à-dire sans dégâts infligés ni subis depuis 5 s ; aussi pendant la Préparation de round et après un KO en spectateur (emote non visible des combattants).
- **RG-EMO-02** — Toute entrée de jeu (déplacement, attaque, dash, garde, capacité) **annule immédiatement** l'emote et s'exécute sans délai : une emote ne retarde jamais une action.
- **RG-EMO-03** — Le serveur refuse une emote non possédée.
- **RG-EMO-04** — Une emote déclenchée moins de 1 s après une autre est ignorée (anti-spam).

**Critères d'acceptation**
- CA-EMO-001-1 — Appuyer sur Dash pendant une emote lance le dash dans la même frame que si aucune emote n'était jouée.
- CA-EMO-001-2 — Une emote est refusée 2 s après avoir reçu un coup.

### FON-EMO-002 — Règles d'usage des emotes en combat

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 4 h (F) |
| Contenu | Implémentation de RG-EMO-01 et RG-EMO-02 dans le gestionnaire d'état (10.0.3). |
| Critère d'acceptation | CA-EMO-002-1 — Une emote jouée pendant une attaque adverse ne protège pas des dégâts (aucune invulnérabilité). |

### FON-EMO-003 — Contenu : 8 emotes V1

| Emote | Catégorie | Obtention `[HYP]` |
|---|---|---|
| Salut | Réaction | Gratuite |
| Rire | Réaction | Gratuite |
| Viens ! | Provocation | Gratuite |
| Applaudir | Célébration | Gratuite |
| Méditation | Pose | 300 Éclats |
| Danse « Shuffle » | Danse | 49 R$ |
| Danse « Funk » (musicale) | Musicale | 79 R$ |
| Air de guitare (musicale) | Humoristique / musicale | 79 R$ |

- **RG-EMO-05** — Les emotes musicales sont audibles dans un rayon de 30 studs, au volume « Emotes musicales des autres joueurs » (FON-NAV-006) ; au plus 3 emotes musicales audibles simultanément par client (les plus proches).
- Estimation : 16 h (M). Critère CA-EMO-003-1 : les 8 emotes sont jouables, et chaque musique a une licence documentée.

---

## 10.12 Skins (SKN)

### FON-SKN-001 — Système de skins

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (M) |
| Objectif | Personnaliser l'apparence d'un combattant, sans avantage de jeu. |
| Acteurs | ACT-01, ACT-04 |
| Préconditions | Combattant disponible, skin possédé. |
| Déclencheur | « Équiper » dans l'onglet Skins (FON-NAV-004). |
| Dépendances | FON-CHR-001, FON-PRG-001 |
| Données | Skins possédés, skin équipé **par combattant** (`equippedSkin[combattant]`). |

**Ce qu'un skin peut modifier (V1)** : couleurs des pièces, vêtements, accessoires, matériaux, **teinte des VFX** du combattant (paramètre de couleur appliqué aux effets existants), et optionnellement **l'apparition** (FON-SPD-001).

**Ce qu'un skin ne peut pas modifier** : silhouette au point de changer la taille des hurtboxes, durée ou lisibilité des télégraphies, sons des avertissements d'ultime, statistiques.

**Scénario nominal** : le joueur sélectionne un skin possédé → requête serveur → vérification de la possession → enregistrement → le personnage est mis à jour sur place (sans réapparition) ; tous les joueurs voient le nouveau skin.

**Règles métier**
- **RG-SKN-01** — Le serveur vérifie la possession avant tout équipement.
- **RG-SKN-02** — Un skin est propre à un combattant ; chaque combattant a son skin « Classique » gratuit équipé par défaut.
- **RG-SKN-03** — Les skins restent **cosmétiques** : la hitbox, la hurtbox et les télégraphies sont identiques pour tous les skins (vérifié par CA-SKN-001-2).
- **RG-SKN-04** — Pour limiter les dépendances, un skin **réutilise** les animations et VFX de son combattant ; seuls la teinte et l'apparition peuvent varier en V1. Des VFX propres à un skin sont prévus en V3.
- **RG-SKN-05** — Équiper un skin en match est impossible ; le skin équipé au lancement est conservé pour tout le match.

**Critères d'acceptation**
- CA-SKN-001-1 — Le skin équipé est visible par tous les joueurs du serveur en ≤ 1 s.
- CA-SKN-001-2 — Pour chaque skin, la hurtbox mesurée est identique à celle du skin Classique.

### FON-SKN-002 — Contenu : 9 skins V1

| Combattant | Classique | Alternatif | Premium |
|---|---|---|---|
| Rubber Brawler | Gratuit | « Marin » — maîtrise 5 **ou** 500 Éclats | « Champion de rue » — 149 R$ `[HYP]` |
| Void Sorcerer | Gratuit | « Astral » — maîtrise 5 **ou** 500 Éclats | « Éclipse » — 149 R$ `[HYP]` |
| Shade Lord | Gratuit | « Cendre » — maîtrise 5 **ou** 500 Éclats | « Roi Pourpre » — 149 R$ `[HYP]` |

Estimation : 20 h (M). Critère CA-SKN-002-1 : les 9 skins sont équipables et respectent RG-SKN-03.

---

## 10.13 Audio (AUD)

### FON-AUD-001 — Effets sonores de combat et des combattants

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 20 h (M) |
| Objectif | Identité sonore par combattant et lisibilité des actions. |
| Dépendances | FON-CHR-002 à 004, FON-CBT |
| Données | Pour chaque action : son(s), volume, distance d'audibilité, priorité. |

**Couverture V1** : coups M1 (au moins 2 variantes par coup pour éviter la répétition), impacts (chair, garde, garde brisée, parade, mur), dash (par combattant et type), capacités, ultimes (avertissement + cinématique), apparitions, morts, menus.

**Règles métier**
- **RG-AUD-01** — Sons **spatialisés** dans le monde (atténuation avec la distance, inaudibles au-delà de 120 studs) ; sons d'interface non spatialisés.
- **RG-AUD-02** — **Priorités** : avertissement d'ultime > impacts sur soi > sons de ses propres actions > actions des autres > ambiance. Au-delà de 24 sons simultanés sur un client, les sons de priorité la plus basse et les plus éloignés ne sont pas joués.
- **RG-AUD-03** — Le son d'un coup est joué au moment de l'impact (synchronisé à la frame d'impact de l'animation, tolérance ±1 frame à 60 FPS).
- **RG-AUD-04** — Tous les sons sont originaux, issus de la bibliothèque sous licence du Creator Store ou de banques libres de droits à usage commercial ; aucune voix ni réplique d'anime (CTR-PI-03).

**Critères d'acceptation**
- CA-AUD-001-1 — Chaque action listée a au moins un son.
- CA-AUD-001-2 — En FFA à 8 joueurs, l'avertissement d'ultime est toujours audible.

### FON-AUD-002 — Musiques et volumes par catégorie

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Contenu | Musique d'ambiance du hub (boucle), musique de combat discrète en arène, musiques MVP, emotes musicales ; 5 catégories de volume (FON-NAV-006) ; transitions en fondu de 1 s. |
| Critère d'acceptation | CA-AUD-002-1 — Mettre une catégorie à 0 coupe uniquement cette catégorie. |

### FON-AUD-003 — Sons d'interface

Should · V1 · 4 h (F). Clic, survol, ouverture/fermeture de menu, achat réussi, montée de niveau, objet débloqué.

---

## 10.14 Progression et données (PRG)

### FON-PRG-001 — Profil joueur : sauvegarde et chargement

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 30 h (Fo) |
| Objectif | **Zéro perte** de progression et d'achats (OBJ-06). |
| Acteurs | ACT-04, ACT-05 |
| Préconditions | — |
| Déclencheur | Arrivée, départ du joueur, fermeture du serveur, sauvegarde automatique. |
| Dépendances | — (fondation) |

**Contenu fonctionnel du profil** (structure technique dans le CdCT)

| Bloc | Données |
|---|---|
| Identité | Identifiant Roblox, version du schéma, date de création, dernière connexion |
| Combattants | Combattant équipé, maîtrise (points, niveau) par combattant |
| Inventaire | Skins, emotes, animations MVP, titres possédés |
| Équipement | Skin équipé par combattant, 8 emplacements d'emotes, animation MVP, titre |
| Progression | XP, niveau, Éclats, série de connexion quotidienne, tutoriel terminé |
| Statistiques | Voir FON-PRG-004 |
| Paramètres | Voir FON-NAV-006 |
| Achats | Historique des achats Robux traités (identifiants de reçus) |

**Scénario nominal**
1. Arrivée : le serveur charge le profil (création d'un profil par défaut s'il n'existe pas) et **verrouille la session** (un seul serveur à la fois peut écrire le profil).
2. Sauvegarde automatique toutes les 120 s si le profil a changé, et immédiatement après un achat.
3. Départ : sauvegarde finale et libération du verrou.
4. Fermeture du serveur : sauvegarde finale de tous les joueurs avant l'arrêt.

**Scénarios alternatifs**
- A1 — Profil d'un ancien schéma : migration automatique vers la version courante au chargement.
- A2 — Profil verrouillé par un autre serveur (le joueur vient de changer de serveur) : attente et nouvelles tentatives jusqu'à 10 s, puis reprise du verrou si l'ancien est expiré.

**Gestion des erreurs**
- E1 — Échec de lecture : 3 tentatives ; puis expulsion sans écriture (FON-NAV-001 E1).
- E2 — Échec d'écriture : nouvelles tentatives avec délai croissant ; le profil reste en mémoire et sera réécrit à la sauvegarde suivante ; journalisation.

**Règles métier**
- **RG-PRG-01** — Le serveur est seul à modifier le profil.
- **RG-PRG-02** — Un profil qui n'a pas été chargé avec succès n'est **jamais** sauvegardé (évite d'écraser des données par un profil vide).
- **RG-PRG-03** — Toute évolution du profil incrémente la version du schéma et fournit une migration.

**Critères d'acceptation**
- CA-PRG-001-1 — Quitter le jeu 1 s après une victoire conserve XP et Éclats gagnés (20 essais).
- CA-PRG-001-2 — Fermer le serveur (arrêt dans Studio / « Shut down all servers ») conserve les données de tous les joueurs.
- CA-PRG-001-3 — Un profil v1 est migré en v2 sans perte (test de migration).

### FON-PRG-002 — Expérience et niveau de compte

Must · V1 · 10 h (F).
- **RG-PRG-04** — XP nécessaire pour passer du niveau n à n+1 : `100 + 20 × n` `[EQ]` ; niveau maximum V1 : 50 (≈ 29 500 XP, soit environ 300 à 400 matchs).
- **RG-PRG-05** — Bonus de première victoire du jour : XP × 2 sur ce match.
- **RG-PRG-06** — Récompenses tous les 5 niveaux : 100 Éclats ; titres aux niveaux 10, 25 et 50.
- **RG-PRG-07** — Le niveau ne donne **aucun avantage** de combat ni d'accès anticipé à un combattant.
- CA-PRG-002-1 — Gagner un match au niveau 1 (100 XP, ×2 si première victoire du jour) fait passer le niveau 2 (120 XP requis) si le bonus est actif.

### FON-PRG-003 — Maîtrise par combattant

Should · V1 · 10 h (F).
- **RG-PRG-08** — Points de maîtrise = XP gagnée avec ce combattant ; niveaux 1 à 10, seuil `300 × niveau` `[EQ]`.
- **RG-PRG-09** — Récompenses : niveau 3 titre « Initié de X », niveau 5 skin Alternatif, niveau 10 titre « Maître de X » + animation MVP rare (V2).
- CA-PRG-003-1 — Les points vont au combattant utilisé pendant le match.

### FON-PRG-004 — Statistiques

Must · V1 · 8 h (F). Globales et par combattant : matchs, victoires, défaites, abandons, KO, assistances, morts, dégâts infligés, dégâts bloqués, MVP, meilleure série de victoires. Mises à jour uniquement par le gestionnaire de match (jamais en Training ni dans la fosse). CA-PRG-004-1 — Après 10 matchs de test, les statistiques sont exactes.

### FON-PRG-005 — Succès

Could · V1 · 12 h (F). 12 succès `[HYP]` : premier KO, 10 victoires, 100 victoires, premier MVP, combo de 10 coups, parade parfaite, victoire sans perdre de PV en 1v1, gagner avec chaque combattant, atteindre maîtrise 5, niveau 10, niveau 25, 7 jours de connexion. Chaque succès donne des Éclats ou un titre.

### FON-PRG-006 — Titres

Should · V1 · 6 h (F). Texte affiché sous le nom du joueur (hub, écran de fin) ; un titre équipé ; obtenus par niveau, maîtrise, succès, pass Supporter.

### FON-PRG-007 — Récompense de connexion quotidienne

Should · V1 · 6 h (F).
- **RG-PRG-10** — Cycle de 7 jours : 20, 30, 40, 50, 60, 80, 150 Éclats ; la série est remise à zéro après 48 h sans connexion ; le « jour » est calculé en UTC par le serveur.
- CA-PRG-007-1 — Changer l'heure de l'appareil n'a aucun effet (horloge serveur).

### FON-PRG-008 — Monnaie « Éclats »

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 8 h (F) |
| Objectif | Monnaie gagnée en jouant, pour débloquer des cosmétiques sans payer. |
| Gains | Matchs (10.9.2), niveaux, connexion quotidienne, succès, tutoriel |
| Dépenses | Skins alternatifs, certaines emotes, MVP rares (V2) |

**Règles métier**
- **RG-PRG-11** — Les Éclats ne s'achètent pas en Robux en V1 `[HYP]` (D-04) : ils mesurent l'engagement, ce qui évite d'en faire une monnaie de jeu payante.
- **RG-PRG-12** — Solde jamais négatif ; toute dépense est vérifiée puis appliquée de façon atomique par le serveur.
- CA-PRG-008-1 — Deux achats simultanés dépassant le solde : un seul aboutit.

### Fiches courtes V2/V3 — PRG

| ID | Version | Description |
|---|---|---|
| FON-PRG-009 | V2 | Défis quotidiens (3) et hebdomadaires (3), renouvelés à heure fixe UTC, récompensés en Éclats et XP. |
| FON-PRG-010 | V3 | Saisons : remise à zéro du classement Ranked, récompenses saisonnières. |

---

## 10.15 Boutique (SHP)

### FON-SHP-001 — Achat de cosmétiques en Robux

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 14 h (M) |
| Objectif | Monétiser de façon fiable et sans pay-to-win (DV-02, OBJ-07). |
| Acteurs | ACT-01c, ACT-04, ACT-05 |
| Préconditions | Objet non possédé ; offre active. |
| Déclencheur | « Acheter » sur une offre en Robux. |
| Dépendances | FON-PRG-001 |
| Données | Offre → identifiant de produit Roblox ; historique des reçus traités. |

**Mécanisme `[HYP]`** : chaque cosmétique est un **produit développeur** (Developer Product) Roblox ; la boîte de dialogue d'achat officielle de Roblox est affichée ; Roblox confirme le paiement au serveur, qui accorde l'objet. Les pass de jeu (Game Pass) sont réservés aux avantages permanents de compte (FON-SHP-003). Choix à revalider dans le CdCT avec les règles Roblox en vigueur.

**Scénario nominal**
1. Le joueur appuie sur « Acheter » (149 R$).
2. Le client demande à Roblox d'afficher la fenêtre d'achat officielle.
3. Le joueur confirme ; Roblox débite et notifie le serveur avec un reçu unique.
4. Le serveur vérifie que le reçu n'a pas déjà été traité, ajoute l'objet à l'inventaire, **sauvegarde immédiatement**, puis confirme le traitement à Roblox.
5. Le client affiche « Objet débloqué ! » et propose « Équiper ».

**Scénarios alternatifs**
- A1 — Le joueur annule la fenêtre Roblox : aucun effet.
- A2 — Le joueur se déconnecte entre le paiement et l'attribution : Roblox renvoie le reçu à sa prochaine connexion ; l'objet est accordé à ce moment.

**Gestion des erreurs**
- E1 — Échec de sauvegarde à l'étape 4 : le serveur ne confirme **pas** le traitement à Roblox, qui renverra le reçu plus tard (aucune perte, aucun doublon).
- E2 — Achat d'un objet déjà possédé (cas limite) : l'objet n'est pas dupliqué ; compensation en Éclats équivalents `[HYP]` et journalisation.

**Règles métier**
- **RG-SHP-01** — Tout objet payant est **cosmétique**.
- **RG-SHP-02** — Pas d'objet aléatoire payant (pas de « loot box ») en V1.
- **RG-SHP-03** — Chaque reçu est traité **une seule fois** (idempotence).
- **RG-SHP-04** — Prix indicatifs `[HYP]` (D-05) : emote 49–79 R$, MVP premium 99 R$, skin premium 149 R$, pass Supporter 199 R$.

**Critères d'acceptation**
- CA-SHP-001-1 — Un achat de test (produits de test en Studio) accorde l'objet une seule fois, même si le reçu est renvoyé 3 fois.
- CA-SHP-001-2 — Un achat suivi d'une déconnexion immédiate accorde l'objet à la reconnexion.

### FON-SHP-002 — Achat de cosmétiques en Éclats

Must · V1 · 6 h (F). Scénario : « Acheter (500 Éclats) » → confirmation « Dépenser 500 Éclats ? » → le serveur vérifie solde et non-possession, débite et accorde atomiquement (RG-PRG-12), sauvegarde. CA-SHP-002-1 — Solde insuffisant : bouton désactivé et refus serveur si forcé.

### FON-SHP-003 — Pass « Supporter »

Should · V1 · 6 h (F). Pass de jeu à 199 R$ `[HYP]` : titre « Supporter », aura cosmétique dorée au hub, +10 % d'Éclats gagnés **en match**, emote exclusive. Le bonus d'Éclats n'affecte que les cosmétiques (pas d'avantage de combat, OBJ-07). Disponible dès l'alpha (6.2). CA-SHP-003-1 — Le pass acheté hors jeu (page du jeu) est reconnu à la connexion suivante.

### Fiche courte V2 — SHP

| ID | Description |
|---|---|
| FON-SHP-004 | Packs : regroupements à prix réduit (skin + emote + MVP d'un même thème). |

---

## 10.16 Administration et anti-triche (ADM)

### FON-ADM-001 — Outils d'administration et de debug

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 12 h (F) |
| Objectif | Tester vite et gérer les incidents. |
| Acteurs | ACT-06 (UserId de Lil2ki et Léo, liste en configuration serveur) |

**Commandes V1** : donner XP / Éclats / objet, régler son niveau, réinitialiser ses cooldowns, afficher les hitboxes de tous, lancer un match de test contre un mannequin, expulser un joueur, bannir un joueur (durée, motif), afficher l'état serveur (arènes occupées, nombre de matchs, mémoire), recharger les valeurs d'équilibrage.

**Règles métier**
- **RG-ADM-01** — Chaque commande est vérifiée côté serveur par UserId ; un joueur non administrateur qui envoie une commande est journalisé et rien ne se passe.
- **RG-ADM-02** — Les commandes qui donnent des objets sont désactivées sur les serveurs publics, sauf drapeau explicite de configuration.

**Critères d'acceptation** — CA-ADM-001-1 : un compte non administrateur ne peut exécuter aucune commande (TS-SEC-05).

### FON-ADM-002 — Détection et sanction des comportements suspects

| Champ | Contenu |
|---|---|
| MoSCoW · Version · Estimation | Must · V1 · 16 h (Fo) |
| Objectif | Limiter l'impact des tricheurs sans pénaliser les joueurs qui ont de la latence. |
| Acteurs | ACT-04, ACT-06 |
| Dépendances | FON-CBT, FON-DSH, FON-CTL-001 |

**Principe : score de suspicion** par joueur, qui décroît de 1 point par seconde.

| Comportement détecté | Points `[EQ]` | Réaction immédiate |
|---|---|---|
| Intention refusée (cooldown, état) | 2 | Refus |
| Cadence d'intentions > 20 par seconde | 10 | Intentions ignorées 1 s |
| Coup annoncé hors portée + tolérance | 15 | Coup refusé |
| Déplacement supérieur à la vitesse max × 1,5 sur 1 s | 15 | Position corrigée |
| Téléportation non autorisée (> 30 studs en une frame) | 40 | Position corrigée |
| Requête d'achat ou d'équipement invalide | 10 | Refus |

**Règles métier**
- **RG-ADM-03** — Score ≥ 100 : expulsion avec message, journalisation (UserId, comportements, horodatage).
- **RG-ADM-04** — 3 expulsions en 24 h : signalement dans le journal administrateur ; le bannissement reste une **décision humaine** en V1.
- **RG-ADM-05** — Les seuils sont réglés pour qu'un joueur à 300 ms de latence ne dépasse jamais 50 points en jeu normal (vérifié en test).

**Critères d'acceptation**
- CA-ADM-002-1 — Un script de test simulant un dash de 80 studs est corrigé et marqué.
- CA-ADM-002-2 — Une session de 10 min avec 300 ms de latence simulée ne provoque aucune expulsion.
