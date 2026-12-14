# Étape 0 — Hypothèses et cible de capacité sur toute l'expérience

| Champ | Valeur |
|---|---|
| Tâche | T-004 (`docs/03-Suivi/taches/T-004.md`) |
| Exigences liées | D-03 ; DV-09 ; ENF-PERF-003, ENF-PERF-004, ENF-PERF-006 ; ENF-EVO-004 ; SM-1 à SM-4 (17.1) ; TS-MUL-02, TS-PERF-01 ; FON-PVP-003, FON-PVP-010 ; FON-PRG-001 ; FON-SHP-001, FON-SHP-003 ; CTR-PLT-01, CTR-PLT-03, CTR-ROB-03 ; OBJ-03, OBJ-04, OBJ-05 ; section 10.9.1 ; écarts E-13 et E-14 du rapport T-001 |
| Auteur | AG-12 (ingénieur capacité et montée en charge) |
| Date | 14/12/2026 |
| Statut | prêt pour validation (non auto-validé ; contrôle AG-09 puis décision AG-00 ; cibles à trancher par le propriétaire) |
| Révision | r2 du 14/12/2026 : corrections AN-01 à AN-06 du contrôle AG-09 (`docs/03-Suivi/rapports/T-004-controle-AG-09.md`) ; référence MarketplaceService relue (version `.md`) |

> **Avertissement.** Ce document ne contient **aucune capacité démontrée**. Aucune mesure n'a été faite : il n'existe encore ni code, ni place, ni environnement de test (rapport T-001, section 1.3). Chaque chiffre est soit une **hypothèse `[HYP]`**, soit une **cible proposée** (à choisir par le propriétaire), soit un **quota Roblox relevé** dans la documentation officielle à la date indiquée, soit un **calcul** fait à partir des trois précédents. Un calcul n'est pas une mesure.

Conventions :

- `[HYP]` : hypothèse à vérifier par une mesure future (étape et méthode indiquées).
- **Cible proposée** : valeur que le propriétaire peut retenir, modifier ou refuser.
- **Quota relevé** : valeur lue sur create.roblox.com le 14/12/2026 (CTR-ROB-03 : à revérifier au début de chaque phase de publication).
- **Calcul** : estimation arithmétique, sans valeur de preuve.

---

## 1. Constat de départ

| # | Constat | Source |
|---|---|---|
| C-1 | Le CdCF ne fixe **aucune cible de joueurs simultanés sur toute l'expérience**. | CdCF complet (recherche des termes « simultanés », « CCU », « fréquentation ») ; écart E-13 du rapport T-001 |
| C-2 | Le seul chiffre de capacité est **20 joueurs par serveur `[HYP]`**, à valider par ENF-PERF-004 sur SM-4, mesure prévue en S11. | D-03 (annexe A) ; 10.9.1 |
| C-3 | En V1, hub et 4 arènes sont dans le **même serveur** ; serveurs réservés et matchmaking inter-serveurs sont en V2. | DV-09 ; 10.9.1 ; section 7 |
| C-4 | OBJ-03 à OBJ-05 sont des ratios (rétention D1, durée de session, taux de payeurs), pas des volumes. Ils servent à mesurer, pas à promettre. | 5.1 |
| C-5 | Le critère de passage de l'étape 0 exige une « cible de capacité exprimée sur toute l'expérience, pas par instance ». | `docs/02-Agents/01-etapes.md` |
| C-6 | Incohérence de calendrier : D-03 prévoit la mesure en **S11** (phase PVP S10–S12), alors que la roadmap place les tests de charge SM-1 à SM-4 en **S19**. | annexe A (D-03) ; 21.2 |

Conclusion : la cible d'expérience ne peut être qu'une **proposition** au propriétaire (section 5). Ce document ne la fixe pas.

---

## 2. Modèle de répartition

### 2.1 Formule

```
N_exp = N_inst × f × I
```

| Symbole | Définition | Valeur de travail | Nature |
|---|---|---|---|
| `N_exp` | Joueurs simultanés sur toute l'expérience (CCU) | 3 scénarios (section 4) | Cible proposée, à choisir par le propriétaire |
| `N_inst` | Capacité maximale d'une instance (paramètre « Max Players » de la place) | 20 | `[HYP]` D-03 |
| `f` | Taux de remplissage moyen des instances (Roblox ne remplit pas chaque serveur au maximum) | 1,0 (borne basse du nombre d'instances) et 0,75 (cas de travail) | `[HYP]` H-03, non documenté officiellement, mesurable seulement après publication |
| `I` | Nombre d'instances actives | `I = ⌈N_exp / (N_inst × f)⌉` | Calcul ; créé et géré par Roblox, pas par le jeu |

### 2.2 Ce que l'équipe maîtrise, et ce qu'elle ne maîtrise pas

| Facteur | Qui le maîtrise | Peut-on le mesurer avant publication ? |
|---|---|---|
| `N_inst` (capacité d'une instance) | L'équipe (paramètre de place, optimisation) | Oui : SM-4, TS-MUL-02, ENF-PERF-004 (environnement contrôlé) |
| `I` (création d'instances) | Roblox (matchmaking natif) | Non : aucun quota officiel trouvé sur le nombre d'instances d'une expérience ; on ne peut pas créer des centaines d'instances en test |
| Consommation des services partagés par joueur | L'équipe (conception de FON-PRG-001, FON-SHP-001) | Oui : comptage des requêtes par joueur et par minute en test |
| Quotas des services partagés | Roblox | Relevés dans la documentation (section 3) ; évolutifs |

Conséquence : la capacité de **toute l'expérience** ne pourra jamais être « démontrée » par l'équipe avant publication. Elle pourra seulement être **calculée** à partir de trois éléments : la capacité d'une instance **mesurée**, la consommation par joueur des services partagés **mesurée**, et les quotas **relevés**. Après publication, le CCU réel se lit dans l'Analytics Roblox (dépend de D-09). Le rapport final d'étape 12 devra distinguer ces deux niveaux : « capacité d'instance démontrée » et « capacité d'expérience calculée ».

---

## 3. Services partagés entre instances : rôle et quotas relevés

Date de consultation de toutes les pages : **14/12/2026**. Les valeurs confirment celles du rapport T-001 (annexe B) et les complètent.

| Service | Version | Exigences liées | Rôle partagé | Quotas relevés (14/12/2026) | Source officielle |
|---|---|---|---|---|---|
| **DataStoreService** (standard) | V1 | FON-PRG-001 (RG-PRG-01 à 03), FON-SHP-001, ENF-SEC-003, ENF-SEC-004, CTR-PLT-03, OBJ-06 | Profil joueur partagé par toutes les instances (le joueur peut changer d'instance) ; verrou de session ; reçus d'achat | **Par serveur et par minute** (fonction de `numPlayers`) : **valeurs par défaut, configurables par le créateur** via `SetRateLimitForRequestType()` (elles s'appliquent si cette API n'est pas appelée) : lecture `60 + 40 × joueurs`, écriture `60 + 40 × joueurs`, liste `5 + 2 × joueurs`, suppression `60 + 40 × joueurs` ; rafale unique au démarrage du serveur ; limites statiques plus basses en mode Run de Studio. Les limites **par expérience** ci-dessous ne sont pas présentées comme configurables. **Par expérience et par minute** (fonction de `concurrentUsers`, budget partagé avec Open Cloud) : lecture `300 + 40 × CCU`, écriture `300 + 20 × CCU`, liste `300 + 2 × CCU`, suppression `300 + 40 × CCU`. `UpdateAsync` consomme **à la fois** le budget lecture et le budget écriture. **Par clé** (fenêtre glissante de 60 s, toutes instances confondues) : lecture 25 Mo/min, écriture 4 Mo/min, taille arrondie au Ko supérieur. **Files d'attente** : 30 requêtes par type (au-delà : erreurs 301–306). **Valeur** : 4 194 304 caractères par clé. **Stockage** : `500 Mo + 1 Mo × utilisateurs cumulés` | [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) |
| **OrderedDataStore** | V2 | FON-NAV-011 (classements) | Classement commun à toutes les instances | Par serveur : lecture `60 + 40 × joueurs`, écriture `30 + 5 × joueurs`, liste (`GetSortedAsync`) `5 + 2 × joueurs`. Par expérience : lecture `300 + 40 × CCU`, écriture `300 + 20 × CCU`, liste `300 + 2 × CCU` | idem |
| **MarketplaceService** | V1 (pass dès l'alpha) | FON-SHP-001, FON-SHP-003 (CA-SHP-003-1), ENF-SEC-004, OBJ-05 | Reçus d'achat traités par l'instance où se trouve le joueur ; propriété du pass vérifiée à la connexion | `ProcessReceipt` défini **une seule fois**, par un seul script serveur. `PurchaseGranted` seulement après attribution ; `NotProcessedYet` si l'attribution est impossible (le reçu est représenté à la prochaine arrivée du joueur). Roblox **ne conserve pas** d'historique d'achat par joueur : le jeu doit le stocker (donc dans le DataStore). Référence de l'API (version `.md`, lue en entier) : `ProcessReceipt` est appelé pour les achats non résolus à l'achat, à l'affichage d'une invite d'achat réussie et **à l'arrivée du joueur dans un serveur** ; **aucune nouvelle tentative temporisée** ni délai maximal ; le joueur doit être sur le serveur. **Point multi-instances : le callback d'un même achat « peut s'exécuter sur deux serveurs différents en même temps »** si le joueur rejoint un second serveur avant la fin du premier : l'idempotence (RG-SHP-03) doit donc reposer sur le DataStore (reçus traités), pas sur la mémoire d'une instance (voir H-10). `BindReceiptHandler` est présenté comme une alternative plus récente à `ProcessReceipt` (choix à examiner à l'étape 3, sans changement du CdCF). `UserOwnsGamePassAsync` : résultat mis en cache ; renvoie toujours `true` à la première arrivée dans un serveur après l'achat (CA-SHP-003-1) ; un achat hors jeu pendant la session peut mettre plusieurs minutes à apparaître. **Aucune limite de débit chiffrée** n'est publiée pour `PromptProductPurchase`, `GetProductInfoAsync` ou `UserOwnsGamePassAsync` ; ces deux dernières sont « Transparent Batching capable » (appels groupés automatiquement « pour éviter les limites de débit », non chiffrées). Seules limites chiffrées trouvées, sur des API non prévues : `RankProductsAsync` 10 requêtes/min, `RecommendTopProductsAsync` 5 requêtes/min (côté client) | [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) ; [MarketplaceService (référence, version .md)](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService.md) |
| **TeleportService** | V2 (aucune téléportation entre places en V1) | FON-PVP-010, ENF-EVO-004 ; FON-PVP-003 est un déplacement **dans** le serveur en V1 | Transfert vers des serveurs réservés pour le Ranked | **Aucun quota chiffré publié** sur les pages consultées (ni débit, ni nombre de joueurs par appel, ni nombre de serveurs réservés). Les téléportations peuvent échouer de façon asynchrone (`TeleportInitFailed`) ; l'exemple officiel traite un résultat `Flooded` (limitation existante mais non chiffrée). `ReserveServer` est marqué déprécié dans la référence de l'API. Le CdCF estime 5 à 15 s par téléportation (10.9.1) | [Teleport between places](https://create.roblox.com/docs/projects/teleport) ; [TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService) |
| **MemoryStoreService** | V2 / option (non cité par le CdCF, E-14) | FON-PVP-010 (indirect), FON-PRG-001 A2 (option de verrou) | File Ranked globale ; éventuellement verrou de session | **Requêtes** : `1000 + 120 × CCU` unités/min (niveau expérience). **Mémoire** : `64 Ko + 1,2 Ko × utilisateurs`, et le quota met **8 jours** à redescendre après le départ des joueurs. **Partition** (estimation officielle, « susceptible de changer ») : limitation vers 30 000 unités/min ; une sorted map ou une queue réside sur **une seule partition**. **Hash map, par clé** (opérations sur une seule clé) : environ **5 000 unités/min en écriture** et **15 000 unités/min en lecture** ; pertinent si le verrou de session (FON-PRG-001 A2) passait par MemoryStore (une clé par joueur, donc loin de ces limites selon le calcul ; à vérifier à l'étape 3). `UpdateAsync` sur hash map coûte au moins 2 unités. Structure : 100 000 unités/min, 1 000 000 d'éléments, 100 Mo. Élément : 32 Ko max. Expiration : 45 jours max | [Memory stores](https://create.roblox.com/docs/cloud-services/memory-stores) |
| **MessagingService** | V2 / option (non cité par le CdCF, E-14) | FON-PVP-010 (indirect) | Coordination et annonces entre instances | Envoi : `600 + 240 × joueurs` par serveur et par minute. Réception par sujet : `40 + 80 × serveurs` par minute. Réception pour toute l'expérience : `400 + 200 × serveurs` par minute. Abonnements : `20 + 8 × joueurs` par serveur ; 240 demandes d'abonnement par minute et par serveur. Sujet : 80 caractères ; message : 1 024 caractères. Limites partagées avec l'API Open Cloud. **Aucune garantie de livraison ni de latence** n'est publiée sur la page consultée | [Usage — messaging](https://create.roblox.com/docs/cloud/guides/usage-messaging) |
| Capacité maximale d'une instance (« Max Players ») | V1 | D-03 | Sans objet (paramètre de place) | **Non relevée** : les pages officielles consultées ([Players](https://create.roblox.com/docs/reference/engine/classes/Players), [Game settings](https://create.roblox.com/docs/studio/game-settings), [Experience settings](https://create.roblox.com/docs/en-us/studio/experience-settings)) ne donnent ni la procédure ni la valeur maximale. Sans conséquence en V1 tant que D-03 reste à 20 ; à revérifier (étape 3) si le propriétaire envisage d'augmenter `N_inst` | Aucune source officielle trouvée le 14/12/2026 |

Constat confirmé (rapport T-001, section 3) : **en V1, DataStoreService et MarketplaceService sont les seuls services partagés critiques**. Tous les quotas de l'expérience augmentent **linéairement avec le CCU**. Le risque de saturation vient donc d'une consommation **par joueur** trop forte ou d'une **clé « chaude »** partagée, plus que du nombre de joueurs lui-même.

---

## 4. Trois scénarios de cible (propositions, non décidées)

### 4.1 Hypothèses de consommation par joueur (modèle de calcul)

Elles découlent du scénario nominal de FON-PRG-001 et FON-SHP-001. Elles seront **mesurées** à l'étape 10 (section 6).

| Événement | Fréquence | Requêtes DataStore | Hypothèse |
|---|---|---|---|
| Arrivée (chargement + verrou de session) | 1 par session | 1 `UpdateAsync` = 1 lecture + 1 écriture | H-04 |
| Sauvegarde automatique (si le profil a changé) | toutes les 120 s | 1 `UpdateAsync` = 1 lecture + 1 écriture | H-04 (pire cas : le profil change toujours) |
| Départ (sauvegarde finale + libération du verrou) | 1 par session | 1 écriture | H-04 |
| Achat Robux (sauvegarde immédiate) | rare | 1 lecture + 1 écriture | H-10 |
| Durée moyenne de session | 12 min | — | OBJ-04 `[HYP]` |

Calcul par joueur et par minute : écritures ≈ 0,5 (autosave) + 1/12 (arrivée) + 1/12 (départ) ≈ **0,67** ; lectures ≈ 0,5 + 1/12 ≈ **0,58**. Le journal d'administration (FON-ADM-002) n'est pas compté, car son support n'est pas encore choisi : **à ajouter** à l'étape 3.

### 4.2 Tableau des scénarios

| | **A — Prudent** | **B — Médian** | **C — Ambitieux** |
|---|---|---|---|
| Palier associé (proposition) | Alpha publique (OBJ-01) | Lancement V1 (OBJ-02) | Objectif de croissance (DV-02), ordre de grandeur « des milliers » du guide |
| `N_exp` (cible proposée) | 100 | 1 000 | 10 000 |
| `N_inst` `[HYP]` D-03 | 20 | 20 | 20 |
| Instances si `f = 1,0` | 5 | 50 | 500 |
| Instances si `f = 0,75` `[HYP]` | 7 | 67 | 667 |
| **DataStore — expérience** : budget écriture `300 + 20 × CCU` /min | 2 300 | 20 300 | 200 300 |
| Consommation écriture estimée (0,67 × CCU) — calcul | ≈ 67 (≈ 2,9 %) | ≈ 670 (≈ 3,3 %) | ≈ 6 700 (≈ 3,3 %) |
| Budget lecture `300 + 40 × CCU` /min | 4 300 | 40 300 | 400 300 |
| Consommation lecture estimée (0,58 × CCU) — calcul | ≈ 58 (≈ 1,3 %) | ≈ 580 (≈ 1,4 %) | ≈ 5 800 (≈ 1,4 %) |
| Pic « Shut down all servers » : CCU sauvegardes en ≈ 1 min, puis CCU arrivées — calcul | 100 écritures (≈ 4 %) | 1 000 (≈ 5 %) | 10 000 (≈ 5 %) |
| **DataStore — instance de 20** : budget `60 + 40 × 20` = 860 /min | ≈ 13 écritures/min (≈ 1,6 %) | idem | idem |
| File d'attente par type (30) vs fermeture d'instance (20 sauvegardes simultanées) | 20 < 30 | idem | idem — **marge à surveiller si `N_inst` augmente**. `[HYP]` prudente (déduction, pas un quota relevé) : au-delà d'environ 30 joueurs, étaler la sauvegarde de fermeture. La documentation indique que les requêtes n'entrent en file qu'en cas de dépassement des limites ; la règle est à vérifier par H-06 |
| **Marketplace** | 1 instance traite les reçus de ses joueurs ; chaque achat = 1 sauvegarde immédiate. Volume négligeable devant le budget DataStore, quel que soit le scénario (même 1 achat par minute pour 1 % du CCU ajoute 0,01 écriture/min/joueur). Pas de quota publié : H-10 | idem | idem |
| Risque principal | Instances **vides** ou peu remplies : files FFA (3 joueurs min.) et 2v2 (4) difficiles à remplir, hub « mort » (DV-09, D-03) | Conformité FON-PRG-001 (verrou, changement d'instance), répétabilité de SM-4 | Toute **clé ou structure unique** écrite par toutes les instances (compteur global, classement, file globale) ; quotas V2 (ci-dessous) |
| **V2 — MemoryStore** : budget `1000 + 120 × CCU` unités/min | 13 000 | 121 000 | 1 201 000 |
| V2 — File Ranked unique, interrogée par chaque instance toutes les 2 s `[HYP]` H-12 (≥ 30 unités/min/instance, hors inscriptions) vs ≈ 30 000 unités/min **par partition** | `f = 1` : ≥ 150 (< 1 %) ; `f = 0,75` : ≥ 210 (< 1 %) | `f = 1` : ≥ 1 500 (≈ 5 %) ; `f = 0,75` : ≥ 2 010 (≈ 7 %) | `f = 1` : ≥ 15 000 (≈ **50 %**) ; `f = 0,75` (cas de travail) : ≥ 20 010 (≈ **67 %** de la partition), hors inscriptions et lectures multi-éléments → **goulot probable** |
| **V2 — MessagingService** : réception expérience `400 + 200 × serveurs` /min (`f = 1`) | 1 400 | 10 400 | 100 400 |
| V2 — Diffusion « chaque instance publie 1 message/min sur un sujet commun » → `serveurs²` réceptions/min (si chaque réception compte, interprétation H-13 à vérifier) | 25 | 2 500 | 250 000 → **dépasse** le quota (et celui du sujet, `40 + 80 × 500` = 40 040) |
| V2 — Teleport | Aucun quota publié. Chaque match Ranked = aller et retour de 2 joueurs (≥ 4 téléportations), 5 à 15 s chacune (10.9.1), échecs `Flooded` possibles. Volume à mesurer en V2 (H-14) | idem | idem |

Lecture du tableau :

1. Dans les trois scénarios, le **modèle de consommation** DataStore reste à environ 3 % du budget de l'expérience. Ce n'est vrai **que si** la consommation mesurée par joueur reste proche de 0,67 écriture/min. La limite théorique se situe vers 20 écritures/min/joueur au niveau de l'expérience (`20 × CCU` domine), soit une marge calculée d'environ ×30, **non mesurée**.
2. Passer de A à C ne change pas l'instance : on multiplie le nombre d'instances identiques. La difficulté de C tient aux **mécanismes globaux** (V2) et aux clés partagées, pas à DataStore par joueur.
3. Le scénario A a un risque **inverse** : trop peu de joueurs par instance pour remplir les modes (section 5).

---

## 5. Impact de l'écart guide / CdCF sur le multi-serveurs (DV-09)

| Point | Guide des agents (v1.1) | CdCF | Impact capacité |
|---|---|---|---|
| Stratégie multi-serveurs | Étape 3 : « répartition entre instances, services inter-serveurs » ; étape 8 : « répartition entre serveurs/instances », « comportement multi-serveurs testé » | DV-09 et section 7 : serveurs réservés et matchmaking inter-serveurs **hors V1** (V2) | Voir ci-dessous |

Conséquences pour la V1, si DV-09 est maintenu :

- **Répartition** : la répartition des joueurs entre instances est faite **uniquement par le matchmaking natif de Roblox**. Le jeu ne choisit ni l'instance du joueur, ni son adversaire hors de son instance. `f` (remplissage) n'est donc pas maîtrisé par le jeu.
- **Îlots indépendants** : chaque instance est une copie autonome (hub + 4 arènes, FON-HUB-004). Un joueur ne peut affronter que les joueurs de **son** instance. Les files (FON-PVP-002) sont locales.
- **Capacité de jeu d'une instance** : au plus 4 matchs simultanés (SM-4 : 2 × 1v1, 1 × 2v2, 1 × FFA de 6, et 4 joueurs au hub). Si plus de joueurs veulent combattre, ils **attendent une arène libre**. Le temps d'attente aux disques (H-07) est donc un indicateur de capacité **par instance**, à mesurer à l'étape 8.
- **Faible fréquentation** : avec peu de joueurs par instance (scénario A, ou `f` bas), FFA (≥ 3) et 2v2 (4) se remplissent mal ; aucun mécanisme V1 ne regroupe les joueurs de plusieurs instances. Ce risque concerne la fréquentation et la rétention (OBJ-03, OBJ-04), pas la charge.
- **Services partagés réellement sollicités en V1** : DataStore (profil, verrou, reçus) et Marketplace seulement. TeleportService, MemoryStoreService et MessagingService ne sont **pas nécessaires** en V1 (E-14). Les intégrer serait HORS PÉRIMÈTRE sans changement approuvé.
- **Ce que « comportement multi-serveurs testé » (étape 8) peut signifier en V1, sans sortir du CdCF** (proposition de lecture, à trancher par AG-00 et le propriétaire avec T-002) :
  1. deux instances ou plus coexistent sans conflit de données (verrou de session FON-PRG-001 A2 quand un joueur change d'instance en moins de 10 s) ;
  2. un achat fait dans l'instance B après un passage dans l'instance A est attribué une seule fois (CA-SHP-001-1/2, RG-SHP-03) ;
  3. la fermeture simultanée de toutes les instances conserve les données (CA-PRG-001-2).
  Le matchmaking **inter-serveurs** reste en V2.
- **Préparation V2** (ENF-EVO-004) : le gestionnaire de match doit fonctionner dans un serveur réservé. Le scénario C montre qu'une file Ranked **unique** interrogée par toutes les instances, ou une diffusion de toutes les instances vers toutes, ne tiendrait pas en l'état (section 4.2). Ce point est à traiter à l'étape 3 (architecture V2 documentée, non implémentée).

---

## 6. Hypothèses de capacité et mesures prévues

Aucune n'est vérifiée. « Étape » renvoie à `docs/02-Agents/01-etapes.md` ; « Sprint » à la roadmap du CdCF (21.2).

| ID | Hypothèse `[HYP]` | Source | Mesure prévue (méthode) | Étape / sprint | Critère de vérification |
|---|---|---|---|---|---|
| H-01 | Une instance tient 20 joueurs (hub + 4 matchs) | D-03, 10.9.1 | **SM-4** pendant 15 min (**TS-MUL-02**), fréquence de simulation serveur dans la console développeur, en environnement contrôlé (place de test privée) | Étape 8 (S11, selon D-03), puis étape 12 (S19, TS-PERF-01) | ENF-PERF-004 : ≥ 50 Hz en moyenne, aucune chute < 30 Hz plus de 1 s, aucune erreur serveur |
| H-02 | Le hub tient 20 joueurs en déplacement | SM-1, ENF-PERF-002 | **SM-1** (clients de test + bots de charge) | Étape 5 (premier passage), étape 12 | FPS client ENF-PERF-002 ; fréquence serveur notée |
| H-03 | Remplissage moyen des instances `f` ≈ 0,75 | Aucune (non documenté par Roblox) | Analytics Roblox (CCU, nombre de serveurs) après publication ; non mesurable avant | Étape 14 (après alpha, S13) | Valeur observée de `f` ; recalcul de `I` |
| H-04 | Consommation DataStore ≤ 0,67 écriture et ≤ 0,58 lecture par joueur et par minute | FON-PRG-001, OBJ-04 | Compteur de requêtes par type dans le module de sauvegarde, journalisé ; session de 30 min sur une instance de test ; puis SM-4 | Étape 10 (S2–S3 puis S18), contrôle à l'étape 12 | Valeurs mesurées ≤ hypothèse ; sinon nouveau calcul de la section 4 |
| H-05 | Profil sérialisé ≤ 50 Ko (taille JSON) | FON-PRG-001 | Mesure de la taille sérialisée d'un profil « plein » (tout l'inventaire V1) | Étape 10 | ≤ 50 Ko, loin des 4 194 304 caractères par clé et du débit de 4 Mo/min par clé |
| H-06 | La fermeture d'une instance de 20 sauvegarde tous les profils sans dépasser la file de 30 requêtes | FON-PRG-001 (4), CA-PRG-001-2 | « Shut down all servers » sur instance de test à 20 joueurs (ou au maximum possible) ; journal des erreurs 301–306 | Étape 10, étape 12 | 0 perte, 0 erreur de file |
| H-07 | 4 arènes suffisent pour 20 joueurs (attente acceptable aux disques) | FON-HUB-004, FON-PVP-002/003 | Mesure du temps d'attente aux disques pendant SM-4 et en session de test | Étape 8 | Seuil à définir à l'étape 1 (non fixé par le CdCF) |
| H-08 | Bande passante client ≤ 60 Ko/s en FFA plein ; débit serveur sortant compatible avec 20 joueurs | ENF-PERF-006 | **SM-3** (client) et SM-4 (serveur), console développeur | Étape 12 | ENF-PERF-006 ; débit serveur relevé (pas de cible CdCF) |
| H-09 | Mémoire client ≤ 1 000 Mo sur MOB-A | ENF-PERF-003 | **SM-3** sur MOB-A (D-08 non tranché) | Étape 12 | ENF-PERF-003 |
| H-10 | Pas de limitation Marketplace au volume d'achats attendu ; idempotence entre instances | FON-SHP-001, FON-SHP-003, ENF-SEC-004 | Produits de test en Studio (CA-SHP-001-1) ; achat puis changement d'instance (CA-SHP-001-2) ; **arrivée sur une instance B pendant le traitement du reçu sur A** (cas documenté d'exécution simultanée de `ProcessReceipt` sur deux serveurs) ; vérification du pass à la connexion (CA-SHP-003-1) | Étape 10, étape 8 (multi-instances) | 1 seule attribution par reçu ; 0 erreur non gérée |
| H-11 | Le changement d'instance d'un joueur ne bloque pas son profil plus de 10 s | FON-PRG-001 A2 | Deux instances de test privées ; quitter A puis rejoindre B immédiatement ; mesurer le délai d'acquisition du verrou | Étape 10, étape 8 | ≤ 10 s, aucune écriture concurrente |
| H-12 | (V2) Une file Ranked est interrogée au plus toutes les 2 s par instance | FON-PVP-010 | Conception à l'étape 3 ; mesure des unités MemoryStore consommées en test V2 | Étape 3 (conception), étape 12 de la V2 | Consommation < 50 % de la limite de partition au scénario retenu |
| H-13 | (V2) Une réception MessagingService compte une fois par instance abonnée | Documentation (non explicite) | Vérification documentaire, puis test sur 2–3 instances privées | Étape 3 (V2) | Interprétation confirmée ou corrigée |
| H-14 | (V2) Les téléportations vers serveurs réservés réussissent dans ≥ x % des cas en ≤ 15 s | 10.9.1, FON-PVP-010 | Tests publiés en place privée (Studio ne suffit pas) | Étape 8 de la V2 | Seuil à définir |
| H-15 | L'équipe peut simuler 20 joueurs dans un environnement contrôlé | SM-1, SM-4 (« clients de test + bots de charge ») | Inventaire des moyens : Studio multi-clients locaux (limité par la RAM : la machine d'audit n'a qu'environ 8 Go, rapport T-001), bots serveur, place privée publiée (D-09) | Étape 3 (plan), étape 12 | Moyen retenu et documenté ; autorisation du propriétaire |

Hypothèses de fréquentation, rappelées sans être modifiées :

| ID CdCF | Hypothèse | Mesure | Quand |
|---|---|---|---|
| OBJ-03 | Rétention D1 ≥ 15 % | Analytics Roblox | Après alpha (S13), étape 14 |
| OBJ-04 | Session moyenne ≥ 12 min (utilisée dans H-04) | Analytics Roblox | Après alpha, étape 14 |
| OBJ-05 | Payeurs ≥ 1 % des joueurs uniques mensuels | Analytics Roblox | Après alpha, étape 14 |

---

## 7. Recommandation (proposition au propriétaire, non décidée)

> **PROPOSITION d'AG-12, soumise au propriétaire. Ce n'est pas une décision.**

1. **Exprimer la cible d'expérience en paliers**, avec la formule `N_exp = 20 × f × I` :
   - palier Alpha : scénario A (100 CCU) comme **cible de dimensionnement** ;
   - palier V1 : scénario B (1 000 CCU) comme **cible de dimensionnement** ;
   - scénario C (10 000 CCU) comme **contrôle de conception** uniquement : l'architecture de l'étape 3 ne doit contenir aucun élément qui empêche ce palier (aucune clé DataStore partagée écrite par toutes les instances, aucune structure globale unique en V1). Ce n'est **pas** un objectif de fréquentation.

   Justification :
   - les quotas partagés croissent avec le CCU et la V1 n'a pas de mécanisme global, donc, **selon le calcul de la section 4 (non mesuré, sous réserve de H-04 et H-05)**, le passage de B à C ne devrait pas demander de nouvelle architecture V1 ;
   - en revanche, on ne peut ni tester ni promettre ces volumes : seule la capacité d'une instance est démontrable ;
   - le palier B est un ordre de grandeur cohérent avec une équipe débutante sans budget marketing (CTR-EQP-01, CTR-BUD-01), sans constituer une prévision d'audience.
2. **Garder `N_inst = 20` (D-03)** jusqu'à la mesure SM-4 / TS-MUL-02. Ne pas l'augmenter avant d'avoir mesuré ENF-PERF-004. `[HYP]` prudente, à vérifier par H-06 : au-delà d'environ 30 joueurs, étaler la sauvegarde de fermeture (file de 30 requêtes par type).
3. **Avancer la mesure de D-03** : faire un premier passage SM-4 en S11 (étape 8), comme prévu par D-03, au lieu d'attendre S19. Cela lève l'incohérence C-6.
4. **Lire « multi-serveurs » en V1 comme la coexistence d'instances indépendantes** (section 5) et laisser le matchmaking inter-serveurs en V2, conformément à DV-09. Cette lecture est à confirmer avec T-002.
5. **Inscrire en V2** (étape 3, documentation seulement) : pas de file Ranked unique interrogée par toutes les instances, et pas de diffusion de toutes les instances vers toutes par MessagingService.
6. **Rapport d'étape 12** : séparer explicitement « capacité d'instance démontrée » (mesurée) et « capacité d'expérience calculée » (mesures + quotas datés).

---

## 8. Décisions attendues du propriétaire

Aucune réponse n'est présumée.

| # | Décision | Options | Bloque |
|---|---|---|---|
| DP-1 | Cible `N_exp` pour chaque palier (Alpha, V1, objectif) | Scénarios A / B / C de la section 4, ou d'autres valeurs | Critère de passage de l'étape 0 ; plan de charge de l'étape 12 |
| DP-2 | Maintien de `N_inst = 20` comme hypothèse de travail jusqu'à la mesure | Oui / autre valeur | Architecture (étape 3), budget du hub (RG-HUB-02) |
| DP-3 | Date de la première mesure de D-03 | S11 (D-03) / S19 (roadmap) / les deux | Étapes 8 et 12 ; incohérence C-6 |
| DP-4 | Lecture de « multi-serveurs » en V1 (section 5) | Coexistence d'instances indépendantes (DV-09) / autre (changement de périmètre) | Étapes 3 et 8 ; T-002 |
| DP-5 | Autorisation et moyens d'un environnement de test contrôlé (place privée, propriété du jeu, nombre de clients et de bots) | À définir | Étape 12 ; dépend de D-09 et D-08 |
| DP-6 | Confirmation de OBJ-03 à OBJ-05 comme indicateurs (OBJ-04 sert de base au calcul H-04) | Oui / autres valeurs | Calcul de la section 4 |

---

## Annexe — Sources officielles (consultées le 14/12/2026)

- DataStore, limites : https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- MemoryStore : https://create.roblox.com/docs/cloud-services/memory-stores
- MessagingService : https://create.roblox.com/docs/cloud/guides/usage-messaging
- Téléportation : https://create.roblox.com/docs/projects/teleport
- Référence TeleportService : https://create.roblox.com/docs/reference/engine/classes/TeleportService
- Developer Products : https://create.roblox.com/docs/production/monetization/developer-products
- Référence MarketplaceService : https://create.roblox.com/docs/reference/engine/classes/MarketplaceService.md (version Markdown : HTTP 200, 119 369 octets, lue en entier ; la version HTML sans `.md` a renvoyé HTTP 502, 932 octets, lors du second essai du 14/12/2026)
- Consultée sans y trouver la capacité maximale d'une instance : https://create.roblox.com/docs/reference/engine/classes/Players
- Consultée sans y trouver la capacité maximale d'une instance : https://create.roblox.com/docs/studio/game-settings
- Consultée sans y trouver la capacité maximale d'une instance : https://create.roblox.com/docs/en-us/studio/experience-settings

Total : **10 URL officielles** (7 sources de valeurs + 3 pages consultées sans résultat).

Pages non officielles vues pendant la recherche (forum développeurs Roblox) : **non utilisées** comme source de chiffres.

Contrôle arithmétique (calcul, pas mesure) : `I = ⌈N_exp / (20 × f)⌉` → 100/20 = 5 ; 100/15 = 6,7 → 7 ; 1 000/20 = 50 ; 1 000/15 = 66,7 → 67 ; 10 000/20 = 500 ; 10 000/15 = 666,7 → 667. Budgets : `300 + 20 × CCU` → 2 300 / 20 300 / 200 300 ; `300 + 40 × CCU` → 4 300 / 40 300 / 400 300 ; `60 + 40 × 20` = 860 ; `1000 + 120 × CCU` → 13 000 / 121 000 / 1 201 000 ; `400 + 200 × I` → 1 400 / 10 400 / 100 400 ; `40 + 80 × 500` = 40 040. File Ranked (30 unités/min/instance) : `f = 1` → 150 / 1 500 / 15 000 (0,5 % / 5 % / 50 % de 30 000) ; `f = 0,75` → 7 × 30 = 210 / 67 × 30 = 2 010 / 667 × 30 = 20 010 (0,7 % / 6,7 % / 66,7 %).
