# 17. Exigences non fonctionnelles

## 17.1 Appareils de référence

On ne promet pas un nombre de FPS universel : chaque cible est mesurée sur un appareil identifié, dans une situation de test définie.

| ID | Appareil | Rôle | Statut |
|---|---|---|---|
| PC-A | HP Omen, RTX 5060 (portable), i7-14650HX, 32 Go RAM (PC de Léo) | PC haut de gamme | Confirmé |
| PC-B | HP EliteBook de Lil2ki (modèle et GPU à relever) | PC « petite config » / portable bureautique | Modèle à confirmer (D-08) |
| MOB-A | Smartphone Android ou iPhone d'un membre de l'équipe | Mobile de référence | À identifier (D-08) |
| MOB-B | Smartphone d'entrée de gamme emprunté (si disponible) | Mobile bas de gamme | Optionnel |

**Scénarios de mesure**

| ID | Scénario | Contenu |
|---|---|---|
| SM-1 | Hub chargé | 20 joueurs dans le hub (clients de test + bots de charge), 30 s de déplacement |
| SM-2 | 1v1 intense | 2 joueurs, combos, capacités, 2 ultimes, destruction décorative |
| SM-3 | FFA plein | 8 joueurs, 3 ultimes en 30 s, sentinelles, destruction |
| SM-4 | Serveur chargé | 20 joueurs : 4 matchs simultanés (2 × 1v1, 1 × 2v2, 1 × FFA de 6) + 4 joueurs au hub |

## 17.2 Performance

| ID | Exigence | Mesure | Cible |
|---|---|---|---|
| ENF-PERF-001 | FPS client en combat | Moyenne et 1 % le plus bas sur SM-3, 60 s | PC-A : ≥ 60 moy. en Élevé · PC-B : ≥ 30 moy. en Auto · MOB-A : ≥ 30 moy., ≥ 20 au 1 % bas, en Auto |
| ENF-PERF-002 | FPS client dans le hub | SM-1 | PC-A ≥ 60 · PC-B ≥ 30 · MOB-A ≥ 30 |
| ENF-PERF-003 | Mémoire client | Console développeur, SM-3 | MOB-A ≤ 1 000 Mo `[HYP]` |
| ENF-PERF-004 | Santé serveur | Fréquence de simulation serveur (console développeur), SM-4 | ≥ 50 Hz en moyenne, aucune chute < 30 Hz plus de 1 s |
| ENF-PERF-005 | Temps de chargement | Arrivée → hub jouable | MOB-A en Wi-Fi ≤ 25 s · PC-A ≤ 10 s |
| ENF-PERF-006 | Bande passante | Réception client moyenne, SM-3 | ≤ 60 Ko/s `[HYP]` |
| ENF-PERF-007 | Réactivité | Entrée → début d'animation locale | 1 frame (RG-GEN-02) |
| ENF-PERF-008 | Confirmation serveur | Entrée → effet confirmé visible chez l'adversaire | ≤ ping de l'attaquant + ping de la cible + 50 ms |

## 17.3 Qualité visuelle (ENF-VIS)

| ID | Exigence | Vérification |
|---|---|---|
| ENF-VIS-001 | Modèles R6 cohérents entre combattants (proportions, niveau de détail, palette définie) | Revue visuelle en Sprint Review |
| ENF-VIS-002 | Animations sans saut visible entre deux actions (transitions ≤ 0,1 s) | Ralenti de capture d'écran |
| ENF-VIS-003 | VFX lisibles : chaque attaque dangereuse identifiable en ≤ 0,3 s par un testeur qui ne connaît pas le combattant | Test à l'aveugle avec 3 joueurs externes |
| ENF-VIS-004 | Éclairage du hub et des arènes cohérent avec la direction artistique ; aucun effet de post-traitement > 3 à la fois | Revue |
| ENF-VIS-005 | Effets de caméra maîtrisés : secousse ≤ 0,3 s hors ultime, désactivable | FON-NAV-006 |

## 17.4 Ergonomie (ENF-ERG)

| ID | Exigence | Cible |
|---|---|---|
| ENF-ERG-001 | Accès à tout menu depuis le hub | ≤ 2 interactions |
| ENF-ERG-002 | Compréhension des bases | 4 testeurs sur 5 terminent le tutoriel sans aide en ≤ 120 s |
| ENF-ERG-003 | Cibles tactiles | ≥ 56 px logiques (Attaque ≥ 80 px) |
| ENF-ERG-004 | Textes lisibles | Taille ≥ 14 px logiques sur mobile, contraste ≥ 4,5:1 |

## 17.5 Maintenabilité (ENF-MNT)

| ID | Exigence |
|---|---|
| ENF-MNT-001 | Architecture modulaire : un module = une responsabilité ; aucune dépendance circulaire (vérifiée dans le CdCT). |
| ENF-MNT-002 | Code versionné sous Git, synchronisé dans Studio par Rojo ; chaque fonctionnalité sur une branche, fusion après revue. |
| ENF-MNT-003 | Conventions de nommage et commentaires d'en-tête de module (définis dans le CdCT). |
| ENF-MNT-004 | Valeurs d'équilibrage centralisées (RG-GEN-03). |
| ENF-MNT-005 | Registre des assets : chaque animation, son, musique, modèle a une source et une licence documentées. |

## 17.6 Évolutivité (ENF-EVO)

| ID | Exigence | Vérification |
|---|---|---|
| ENF-EVO-001 | Ajouter un combattant ne modifie pas le code des systèmes | CA-CHR-001-1 |
| ENF-EVO-002 | Ajouter un mode de jeu = nouvelle règle de mode + configuration, sans modifier le gestionnaire de match | Revue d'architecture |
| ENF-EVO-003 | Ajouter un cosmétique = configuration + asset | Ajout d'une emote de test en ≤ 30 min |
| ENF-EVO-004 | Le gestionnaire de match fonctionne aussi dans un serveur réservé (préparation V2) | Revue d'architecture |

## 17.7 Accessibilité et équité (ENF-ACC)

| ID | Exigence |
|---|---|
| ENF-ACC-001 | Volumes par catégorie, désactivation des musiques (FON-NAV-006). |
| ENF-ACC-002 | Qualité VFX, réduction des flashs, secousses réglables. |
| ENF-ACC-003 | Couleurs d'équipe bleu / orange (distinguables pour les daltonismes les plus courants) + contour. |
| ENF-ACC-004 | Toute information de combat critique est doublée (visuel + son). |
| ENF-ACC-005 | Absence de pay-to-win (RG-GEN-04) ; équilibrage revu à chaque sprint à partir des statistiques par combattant (taux de victoire cible : 45–55 %). |

## 17.8 Sécurité et fiabilité (ENF-SEC)

| ID | Exigence |
|---|---|
| ENF-SEC-001 | Aucune donnée envoyée par le client n'est considérée comme fiable (RG-GEN-01). |
| ENF-SEC-002 | Toutes les requêtes client sont limitées en fréquence (FON-ADM-002). |
| ENF-SEC-003 | Zéro perte de données de progression ou d'achat sur départ normal ou fermeture de serveur (FON-PRG-001). |
| ENF-SEC-004 | Achats idempotents (RG-SHP-03). |

---

# 18. Critères d'acceptation (recette)

## 18.1 Principe

Chaque exigence porte ses critères `CA-…` dans sa fiche. Une exigence est **acceptée** quand tous ses critères sont vérifiés sur les appareils de référence concernés et consignés dans le registre UB-REQ (statut « Validé »). Les campagnes ci-dessous regroupent les vérifications par jalon.

## 18.2 Scénarios de recette transverses

| ID | Scénario | Résultat attendu | Jalon |
|---|---|---|---|
| TS-FON-01 | Nouveau joueur : arrivée → tutoriel → disque 1v1 → match → MVP → retour | Parcours complet sans blocage, en ≤ 8 min | Alpha |
| TS-FON-02 | Deux joueurs (PC-A, PC-B) jouent 10 matchs 1v1 enchaînés | 10 retours au hub, statistiques exactes | Alpha |
| TS-FON-03 | FFA à 6 joueurs avec déconnexion volontaire de 2 joueurs | Match terminé, classement correct | V1 |
| TS-FON-04 | Achat de chaque type d'offre (produits de test) | Objets accordés une fois, sauvegardés | V1 |
| TS-FON-05 | Joueur mobile (MOB-A) : tutoriel + 3 matchs | Aucune action impossible au tactile | Alpha |
| TS-MUL-01 | 150 ms de latence simulée sur les deux clients, 5 matchs | Aucun coup « fantôme » signalé ; critères CA-CBT-001-2 et CA-CBT-005-2 respectés | Alpha |
| TS-MUL-02 | SM-4 pendant 15 min | ENF-PERF-004 respectée, aucune erreur serveur | V1 |
| TS-SEC-01 | Envoi de requêtes de capacité à 50/s par un client modifié | Requêtes ignorées, joueur expulsé au seuil | V1 |
| TS-SEC-02 | Annonce de coup hors portée | Refus (CA-CBT-006-2) | Alpha |
| TS-SEC-03 | Déplacement forcé (téléportation) côté client | Position corrigée (CA-ADM-002-1) | V1 |
| TS-SEC-04 | Équipement d'un objet non possédé par requête forcée | Refus (CA-NAV-004-1) | V1 |
| TS-SEC-05 | Commande d'administration depuis un compte non autorisé | Refus + journalisation (CA-ADM-001-1) | Alpha |
| TS-DAT-01 | Fermeture brutale du serveur en plein match | Profils de tous les joueurs sauvegardés (CA-PRG-001-2) | Alpha |
| TS-DAT-02 | Migration d'un profil de schéma ancien | Aucune perte (CA-PRG-001-3) | V1 |
| TS-PERF-01 | Scénarios SM-1 à SM-4 sur les appareils de référence | Cibles ENF-PERF atteintes | V1 |

## 18.3 Critères de sortie des jalons

| Jalon | Critères |
|---|---|
| Alpha publique | Toutes les exigences du périmètre alpha (6.2) acceptées ; TS marqués « Alpha » réussis ; aucun bug bloquant connu ; questionnaire de maturité Roblox rempli. |
| V1 | Toutes les exigences Must acceptées ; tous les TS réussis ; aucun bug bloquant ni majeur connu ; registre des assets complet (licences). |

Classification des bugs : **bloquant** (crash, perte de données, impossibilité de jouer), **majeur** (fonctionnalité Must cassée, triche possible), **mineur** (défaut visuel ou de confort).

---

# 19. Contraintes

## 19.1 Contraintes de plateforme et d'équipe

| ID | Contrainte | Conséquence |
|---|---|---|
| CTR-PLT-01 | Roblox impose son moteur, son réseau et ses services (stockage, achats, téléportation) | Les solutions techniques se limitent à ce que Roblox Studio permet (CdCT) |
| CTR-PLT-02 | Les avatars sont des assemblages de pièces (R6) et ne se déforment pas comme des modèles AAA | Déformations (bras élastiques) simulées par pièces et VFX |
| CTR-PLT-03 | Limites de requêtes des services de stockage Roblox | Sauvegarde par lots et autosave espacée (FON-PRG-001) |
| CTR-PLT-04 | Les assets (animations, sons) doivent être publiés sur Roblox et appartenir au compte ou au groupe qui publie le jeu | Publier le jeu et ses assets depuis un **groupe Roblox** commun à Lil2ki et Léo `[HYP]` (D-09) |
| CTR-EQP-01 | Équipe de 2 étudiants en L1, niveau « bases » | Temps d'apprentissage prévu (TRV-01), sprints réalistes |
| CTR-EQP-02 | Code produit par l'IA, qui ne peut pas exécuter ni voir le jeu | Chaque livraison de code passe par un test humain dans Studio ; retours d'erreurs précis à l'IA |
| CTR-EQP-03 | L'IA ne peut ni animer dans Studio, ni modéliser, ni composer | Animations et modèles produits par l'équipe ou issus de sources autorisées (DV-04) |
| CTR-BUD-01 | Budget 0 € | Uniquement des outils et assets gratuits ; aucun asset payant ni prestation |
| CTR-MAT-01 | Matériel : PC-A pour Studio et les tests lourds, PC-B pour le pilotage de l'IA et le second client | Tests multijoueurs à 2 PC + 1 mobile |

## 19.2 Propriété intellectuelle et règles Roblox

| ID | Contrainte | Application dans le projet |
|---|---|---|
| CTR-PI-01 | **Personnages** : les personnages de One Piece, Naruto, Dragon Ball, Jujutsu Kaisen, Bleach, Solo Leveling, Demon Slayer, My Hero Academia, Hunter x Hunter, Marvel et DC sont protégés par le droit d'auteur et souvent par des marques. Une publication sur Roblox ne les rend pas libres d'usage. | Combattants **originaux** par archétype (DV-01). Garde-fous : nom distinct (pas de quasi-homonyme), design original (pas de costume, coiffure ou accessoire emblématique), noms de techniques originaux, pas de mise en scène reproduisant une scène culte. Revue « PI » de chaque nouveau combattant avant production (checklist dans le plan Agile). |
| CTR-PI-02 | **Modèles 3D et animations** : interdiction d'importer des modèles ou animations extraits d'autres jeux ou de vidéos. | Assets créés par l'équipe ou issus du Creator Store avec droit d'usage ; registre des assets (ENF-MNT-005). |
| CTR-PI-03 | **Musiques et sons** : les morceaux commerciaux (phonk, funk, OST d'anime) sont protégés ; Roblox retire les audios non autorisés. Les voix et répliques d'anime sont protégées. | Audio original ou bibliothèque sous licence du Creator Store ; aucune voix d'anime (RG-AUD-04, RG-MVP-10). |
| CTR-PI-04 | **Marques et logos** : « One Piece », « Naruto », etc. ne doivent apparaître ni dans le titre, ni dans la description, ni dans les mots-clés du jeu. | Titre « Universal Battlegrounds » ; description centrée sur les archétypes. |
| CTR-PI-05 | **Références de genre** (The Strongest Battlegrounds, Hero Battlegrounds) : on étudie les mécaniques, on ne copie ni code, ni assets, ni interface. | Mécaniques reformulées (dash à classification, MVP, disques). |
| CTR-ROB-01 | **Conditions et règles communautaires Roblox** : contenu violent non sanglant acceptable selon la classification ; questionnaire de maturité obligatoire avant publication. | Pas de sang ni de gore ; questionnaire rempli au jalon Alpha (TRV-05). |
| CTR-ROB-02 | **Monétisation** : règles Roblox sur les objets aléatoires payants, la publicité et les achats ; conditions du programme DevEx (conversion des Robux en argent) — âge minimal, compte vérifié, seuil de Robux gagnés. | Aucun objet aléatoire payant (RG-SHP-02) ; conditions DevEx **à vérifier sur la documentation officielle** au moment de l'alpha (D-10) ; ne pas compter sur des revenus avant d'avoir une audience. |
| CTR-ROB-03 | Les règles Roblox évoluent | Revérification au début de chaque phase de publication (Alpha, V1). |

> ⚠️ **Avertissement.** Ce document n'est pas un avis juridique. La stratégie « archétypes originaux » réduit fortement le risque mais ne l'annule pas : la règle de prudence est de supprimer toute ressemblance qui ferait reconnaître un personnage existant au premier coup d'œil. En cas de doute sur un design, il est modifié.

---

# 20. Risques

Probabilité (P) et impact (I) notés de 1 (faible) à 3 (fort) ; criticité = P × I (1–2 faible, 3–4 moyenne, 6–9 élevée).

| ID | Risque | P | I | Crit. | Prévention | Solution de secours |
|---|---|---|---|---|---|---|
| RSK-01 | Retrait du jeu pour atteinte à la propriété intellectuelle | 2 | 3 | **6** | CTR-PI-01 à 04, revue PI de chaque combattant | Retirer/modifier immédiatement le contenu signalé ; combattants conçus pour être renommés/redessinés via configuration |
| RSK-02 | Animations trop longues à produire, combattants « génériques » | 3 | 3 | **9** | DV-04 (mix), combattants à base de VFX (Void Sorcerer), animation des moments clés seulement | Réduire le roster alpha à 2 combattants ; animations procédurales en code |
| RSK-03 | Désynchronisation et sensation de coups injustes (latence) | 3 | 3 | **9** | Retour local immédiat, tolérances, tests avec latence simulée dès le 1ᵉʳ sprint de combat | Élargir les tolérances, hurtboxes plus généreuses, priorité au ressenti de l'attaquant |
| RSK-04 | Performances mobiles insuffisantes | 2 | 3 | **6** | Niveaux de qualité, budgets de particules, mesures à chaque sprint sur MOB-A | Qualité Basse plus agressive, réduction du FFA à 6 joueurs |
| RSK-05 | Trop de particules / VFX simultanés | 2 | 2 | 4 | Bibliothèque VFX avec plafonds (RG-HUB-12, niveaux de qualité) | Désactiver la destruction décorative |
| RSK-06 | Perte de données de sauvegarde | 1 | 3 | 3 | FON-PRG-001 (verrou de session, RG-PRG-02, tests TS-DAT) | Journalisation et commande admin de restitution manuelle |
| RSK-07 | Exploitation des événements réseau (triche) | 3 | 2 | **6** | RG-GEN-01, FON-ADM-002, tests TS-SEC | Correctifs rapides ; bannissement manuel |
| RSK-08 | Complexité des invocations / transformations | 2 | 2 | 4 | Une seule invocation en V1, transformations en V2 | Remplacer la Sentinelle par une capacité plus simple |
| RSK-09 | Collisions et knockbacks qui coincent les joueurs dans les murs | 2 | 2 | 4 | RG-CBT-10, tests contre chaque mur | Repositionnement automatique au point libre le plus proche |
| RSK-10 | Taille des assets et temps de chargement | 2 | 2 | 4 | Préchargement du seul combattant équipé, réutilisation des assets | Chargement à la demande plus agressif |
| RSK-11 | Disponibilité réelle inférieure à 30 h/semaine (examens, partiels) | 3 | 2 | **6** | Mesure de la vélocité dès les 2 premiers sprints, sprints allégés en période d'examens | Recalage du périmètre (Should → V1.x) |
| RSK-12 | Dépendance à l'IA : code incompris par l'équipe, difficile à déboguer | 2 | 3 | **6** | Code documenté, explications demandées à l'IA à chaque livraison, revue à deux | Sessions de compréhension dédiées ; simplification des modules |
| RSK-13 | Difficultés de collaboration à deux (conflits de fichiers Studio, perte de travail) | 2 | 2 | 4 | Rojo + Git pour le code, Team Create pour la map, conventions de branche | Restauration par l'historique Git / versions de la place |
| RSK-14 | Audience insuffisante au lancement (monétisation nulle) | 3 | 2 | **6** | Alpha tôt, mises à jour régulières, vignettes et icône soignées, partage sur les réseaux | Prioriser la rétention (contenu gratuit) avant la monétisation |
| RSK-15 | Évolution des règles Roblox (monétisation, audio) | 2 | 2 | 4 | CTR-ROB-03 | Adapter l'offre |
