# T-004 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-004 « Hypothèses et cible de capacité sur toute l'expérience » (`docs/03-Suivi/taches/T-004.md`) |
| Livrable contrôlé | `docs/03-Suivi/rapports/etape-0-hypotheses-capacite.md` (AG-12, 14/12/2026) |
| Exigences | D-03 ; DV-09 ; ENF-PERF-003/004/006 ; ENF-EVO-004 ; SM-1 à SM-4 ; TS-MUL-02, TS-PERF-01 ; FON-PVP-003, FON-PVP-010 ; FON-PRG-001 ; FON-SHP-001/003 ; CTR-PLT-01, CTR-PLT-03, CTR-ROB-03 ; OBJ-03 à OBJ-05 ; 10.9.1 |
| Contrôleur | AG-09 (n'a pas participé à la rédaction du livrable) |
| Date du contrôle | 14/12/2026 |
| Accès web | Oui. Pages officielles téléchargées le 14/12/2026 (curl, HTTP 200) puis converties en texte pour recherche |
| Fichiers modifiés | Ce rapport uniquement (création). Livrable et fiche non modifiés. |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 31 |
| Cas échoués | 0 |
| Cas non testés | 1 (CT-Q08 : référence API MarketplaceService, page non récupérée) |
| Anomalies ouvertes | 0 bloquante, 0 critique, 0 majeure, 6 mineures |

**Verdict proposé à AG-00 : prêt pour validation**, avec 6 anomalies mineures à corriger ou accepter (section 5). Les décisions DP-1 à DP-6 restent ouvertes et sont correctement signalées. Le critère de passage de l'étape 0 (« cible de capacité exprimée sur toute l'expérience ») reste lié à DP-1 : le livrable propose la forme et trois valeurs, mais la cible n'est pas choisie. C'est une décision du propriétaire, pas un défaut du livrable.

## 2. Critères mesurables de la fiche T-004

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | Cible N_exp en joueurs simultanés sur l'expérience, distincte de N_inst, avec formule | **PASSÉ** | Livrable 2.1 : `N_exp = N_inst × f × I`, `I = ⌈N_exp / (N_inst × f)⌉` ; tableau 4.2 : N_exp 100 / 1 000 / 10 000 ; N_inst = 20 `[HYP]` D-03 séparé ; 2.2 distingue ce que l'équipe maîtrise (N_inst) et ce que Roblox maîtrise (I) |
| 2 | Chaque chiffre marqué hypothèse ou cible ; aucun présenté comme capacité démontrée | **PASSÉ** (avec anomalie mineure AN-03) | Avertissement ligne 11 ; conventions lignes 13-18 ; N_exp « cible proposée », N_inst et f `[HYP]` ; section 6 « Aucune n'est vérifiée » ; 7 « PROPOSITION… Ce n'est pas une décision » ; recherche des termes « garanti, supporte, tient, capable, démontr, promet » : uniquement dans des hypothèses `[HYP]` (H-01, H-02) ou des négations |
| 3 | Chaque service partagé : exigence, quota, lien officiel, date | **PASSÉ** | Tableau 3 : 7 lignes, chacune avec exigences, quotas, lien create.roblox.com, date unique 14/12/2026 en tête. TeleportService et Max Players : absence de quota déclarée explicitement (vérifiée, section 3) |
| 4 | Chaque hypothèse a étape et scénario de mesure | **PASSÉ** | Section 6 : H-01 à H-15 avec méthode, étape/sprint et critère ; OBJ-03 à 05 avec mesure Analytics, étape 14. H-07 et H-14 ont un seuil « à définir », signalé comme tel (pas de seuil CdCF) |
| 5 | Liste des décisions du propriétaire, sans réponse présumée | **PASSÉ** | Section 8 : DP-1 à DP-6, options, éléments bloqués, « Aucune réponse n'est présumée ». La section 7 est une recommandation explicitement non décisionnelle |

## 3. Cas de test

### 3.1 Cible sur toute l'expérience (critère de passage étape 0, D-03, DV-09)

| ID | Vérification | Résultat | Preuve |
|---|---|---|---|
| CT-C01 | La cible est exprimée en joueurs sur l'expérience, jamais en joueurs dans une instance | PASSÉ | 4.2 : N_inst = 20 constant dans les 3 scénarios ; lecture 2 : « Passer de A à C ne change pas l'instance » |
| CT-C02 | Aucune promesse de milliers de joueurs dans une instance | PASSÉ | Scénario C = 500 à 667 instances de 20 ; 7.1 : C est un « contrôle de conception », « pas un objectif de fréquentation » |
| CT-C03 | Conséquences de DV-09 traitées (îlots, pas de matchmaking inter-serveurs V1) | PASSÉ | Section 5, conforme à DV-09 (`01-CdCF`, l. 46) et 10.9.1 |
| CT-C04 | Faits CdCF repris exactement | PASSÉ | D-03 « 20 joueurs… Mesure en S11 » ; SM-4 « 2 × 1v1, 1 × 2v2, 1 × FFA de 6 + 4 au hub » ; ENF-PERF-004 « ≥ 50 Hz, aucune chute < 30 Hz plus de 1 s » ; TS-MUL-02 « 15 min » ; OBJ-03/04/05 « 15 % / 12 min / 1 % » ; ENF-PERF-003 « 1 000 Mo » ; ENF-PERF-006 « 60 Ko/s » ; 10.9.1 « 5 à 15 s » ; FON-PRG-001 autosave 120 s, A2 10 s : tous retrouvés dans `docs/01-CdCF/` |
| CT-C05 | Incohérence C-6 (S11 / S19) réelle | PASSÉ | D-03 « Mesure en S11 » ; roadmap phase 8 « S19… tests de charge SM-1 à SM-4 » ; phase 4 PVP « S10–S12 » |

### 3.2 Arithmétique (recalcul indépendant)

| ID | Vérification | Valeur livrable | Recalcul AG-09 | Résultat |
|---|---|---|---|---|
| CT-A01 | Instances f = 1,0 | 5 / 50 / 500 | 100/20 = 5 ; 1 000/20 = 50 ; 10 000/20 = 500 | PASSÉ |
| CT-A02 | Instances f = 0,75 (⌈ ⌉) | 7 / 67 / 667 | 100/15 = 6,67 → 7 ; 1 000/15 = 66,67 → 67 ; 10 000/15 = 666,67 → 667 | PASSÉ |
| CT-A03 | Consommation par joueur et par minute | 0,67 écr. ; 0,58 lect. | 0,5 + 1/12 + 1/12 = 0,667 ; 0,5 + 1/12 = 0,583 | PASSÉ |
| CT-A04 | Budget écriture expérience `300 + 20 × CCU` | 2 300 / 20 300 / 200 300 | idem | PASSÉ |
| CT-A05 | % écriture | 2,9 / 3,3 / 3,3 % | 67/2 300 = 2,91 % ; 670/20 300 = 3,30 % ; 6 700/200 300 = 3,34 % | PASSÉ |
| CT-A06 | Budget lecture `300 + 40 × CCU` | 4 300 / 40 300 / 400 300 | idem | PASSÉ |
| CT-A07 | % lecture | 1,3 / 1,4 / 1,4 % | 58/4 300 = 1,35 % ; 580/40 300 = 1,44 % ; 5 800/400 300 = 1,45 % | PASSÉ |
| CT-A08 | Pic « Shut down all servers » | 4 / 5 / 5 % | 100/2 300 = 4,3 % ; 1 000/20 300 = 4,9 % ; 10 000/200 300 = 4,99 % | PASSÉ |
| CT-A09 | Instance de 20 : `60 + 40 × 20` et % | 860 ; ≈ 13 écr. (≈ 1,6 %) | 860 ; 0,667 × 20 = 13,3 ; 13,3/860 = 1,55 % | PASSÉ |
| CT-A10 | Marge « ×30 » | ≈ ×30 | 20/0,667 = 30,0 | PASSÉ |
| CT-A11 | MemoryStore `1000 + 120 × CCU` | 13 000 / 121 000 / 1 201 000 | idem | PASSÉ |
| CT-A12 | File Ranked 30 unités/min/instance vs 30 000 par partition | ≥ 150 (< 1 %) / ≥ 1 500 (5 %) / ≥ 15 000 (50 %) | 5 × 30 = 150 (0,5 %) ; 50 × 30 = 1 500 (5 %) ; 500 × 30 = 15 000 (50 %). Calcul fait avec I à f = 1 (borne basse), cohérent avec « ≥ » ; voir AN-04 | PASSÉ |
| CT-A13 | MessagingService réception expérience `400 + 200 × I` | 1 400 / 10 400 / 100 400 | idem | PASSÉ |
| CT-A14 | Diffusion tous vers tous `I²` et quota de sujet | 25 / 2 500 / 250 000 ; `40 + 80 × 500` = 40 040 | 5² = 25 ; 50² = 2 500 ; 500² = 250 000 > 100 400 et > 40 040 | PASSÉ |
| CT-A15 | Marketplace : 1 % du CCU à 1 achat/min | + 0,01 écr./min/joueur | 0,01 × 1 = 0,01 | PASSÉ |

### 3.3 Quotas relevés vs documentation officielle (consultée par AG-09 le 14/12/2026)

| ID | Page | Valeurs du livrable vérifiées | Résultat |
|---|---|---|---|
| CT-Q01 | [data-stores/error-codes-and-limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) | Serveur : lecture, écriture, suppression `60 + numPlayers × 40`, liste `5 + numPlayers × 2`, « one-time startup burst » ; expérience : `300 + concurrentUsers × 40 / × 20 / × 2 / × 40` ; « UpdateAsync() consumes from both the read and write request budgets » ; « Game server and Open Cloud share a budget » ; par clé 25 MB/min lecture, 4 MB/min écriture, fenêtre « last 60 seconds », arrondi au Ko supérieur ; « Each queue has a limit of 30 requests… 301-306 » ; « 4,194,304 per key » ; « 500 MB + 1 MB × lifetime user count » | PASSÉ (voir AN-01) |
| CT-Q02 | idem, OrderedDataStore | Serveur : OrderedRead `60 + numPlayers × 40`, OrderedWrite `30 + numPlayers × 5`, OrderedList `5 + numPlayers × 2` ; expérience `300 + CCU × 40 / × 20 / × 2` | PASSÉ |
| CT-Q03 | [memory-stores](https://create.roblox.com/docs/cloud-services/memory-stores) | « 1000 + 120 * [number of concurrent users] request units per minute » ; « 64 KB + 1.2 KB * [number of users] » ; « traceback period of eight days » ; « roughly 30,000 request units per minute for a single partition » (« estimates… can change ») ; sorted maps et queues « each reside on a single partition » ; 1 000 000 éléments, 100 MB ; « 100,000 request units per minute » (erreur de structure) ; « Value size exceeds limit (32 KB) » ; expiration « between 0 and 3,888,000 » s = 45 jours | PASSÉ (voir AN-02) |
| CT-Q04 | [usage-messaging](https://create.roblox.com/docs/cloud/guides/usage-messaging) | `600 + 240 *` joueurs ; `(40 + 80 * number of servers)` par sujet ; `(400 + 200 * number of servers)` expérience ; `20 + 8 *` joueurs abonnements ; « 240 requests per minute » ; sujet 80 caractères ; message « 1,024 characters (1 KiB) » ; « Rate limits are shared across both APIs » | PASSÉ |
| CT-Q05 | idem | Absence de garantie de livraison ou de latence | PASSÉ (aucune occurrence de « guarantee » / « deliver » au sens garantie dans le texte extrait) |
| CT-Q06 | [developer-products](https://create.roblox.com/docs/production/monetization/developer-products) | `ProcessReceipt` « can only be done once by one server-side script » ; `PurchaseGranted` ; `NotProcessedYet` « tries again next time the user joins » ; « Roblox itself does not record the purchase history of developer products by specific users » ; « RankProductsAsync has a strict rate limit » | PASSÉ |
| CT-Q07 | [projects/teleport](https://create.roblox.com/docs/projects/teleport) + [référence TeleportService](https://create.roblox.com/docs/reference/engine/classes/TeleportService) | `TeleportInitFailed` (3 occurrences) et `Flooded` (2) présents ; aucun quota chiffré trouvé ; `ReserveServer` : « This function is deprecated », tag « Deprecated » | PASSÉ |
| CT-Q08 | [référence MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService) | Absence de limite chiffrée pour `PromptProductPurchase`, `GetProductInfo`, `UserOwnsGamePassAsync` | **NON TESTÉ** : la page récupérée ne fait que 932 octets (page de redirection ou d'erreur), contenu non exploitable |
| CT-Q09 | Pages Players / Game settings / Experience settings | « Max Players » non relevé | Non revérifié par AG-09 ; le livrable déclare l'absence, sans chiffre utilisé. Sans impact sur le verdict |

### 3.4 IDs, cohérence T-001, périmètre

| ID | Vérification | Résultat | Preuve |
|---|---|---|---|
| CT-I01 | Les 46 IDs cités existent dans `docs/01-CdCF/` | PASSÉ | Extraction par expression régulière puis `grep -w` dans `docs/01-CdCF/*.md` : 44 IDs trouvés (≥ 1 occurrence chacun, dont RG-PRG-02 et 03) ; E-13 et E-14 absents du CdCF mais présents dans le rapport T-001 (section 6, l. 157-158), où le livrable les situe |
| CT-I02 | Cohérence avec T-001 section 3 et annexe B | PASSÉ | Toutes les valeurs de T-001 (DataStore, OrderedDataStore, MemoryStore, MessagingService, Marketplace, Teleport) sont reprises à l'identique ; les 5 URL de l'annexe B de T-001 figurent dans l'annexe du livrable, qui ajoute 2 références d'API et 3 pages sans résultat. Constat « DataStore et Marketplace seuls services partagés critiques en V1 » repris et confirmé |
| CT-I03 | Machine d'audit ≈ 8 Go (H-15) | PASSÉ | T-001 l. 18 : ≈ 7,3 Gio de RAM |
| CT-P01 | Aucune cible fixée par l'agent | PASSÉ | 1 (« Ce document ne la fixe pas ») ; 4 titre « propositions, non décidées » ; 7 ; 8 DP-1 |
| CT-P02 | Aucune capacité présentée comme mesurée ; aucun test de charge | PASSÉ | Avertissement ; 2.2 ; fiche, Preuves : « Aucune mesure ni aucun test de charge réalisé » |
| CT-P03 | Pas d'ajout hors périmètre (E-14) | PASSÉ | 5 : MemoryStore, MessagingService, Teleport « pas nécessaires en V1… HORS PÉRIMÈTRE sans changement approuvé » |
| CT-P04 | Le livrable ne s'auto-valide pas | PASSÉ | Statut « prêt pour validation (non auto-validé…) » |

## 4. Décisions du propriétaire (non comptées comme échecs)

DP-1 (cible N_exp par palier), DP-2 (N_inst = 20), DP-3 (S11 / S19), DP-4 (lecture « multi-serveurs » V1, lien T-002), DP-5 (environnement de test contrôlé, D-08/D-09), DP-6 (OBJ-03 à 05). Toutes sont signalées, avec options et éléments bloqués, sans réponse présumée. **DP-1 conditionne le critère de passage de l'étape 0.**

## 5. Anomalies

| ID | Gravité | Description | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | Mineur | Les limites DataStore par serveur sont des **valeurs par défaut configurables** par le créateur (`SetRateLimitForRequestType`) ; le livrable les présente comme fixes | Mentionner « valeur par défaut, configurable » | « Par serveur et par minute… » sans mention | Page error-codes-and-limits : « These limits are configurable by the creator using the SetRateLimitForRequestType() API… The following default rate limits apply if the API is not called » |
| AN-02 | Mineur | Limite par clé des hash maps MemoryStore omise (≈ 5 000 unités/min en écriture, ≈ 15 000 en lecture), pertinente si le verrou de session (FON-PRG-001 A2) passe par MemoryStore | Citer la limite par clé | Absente | Page memory-stores : « Hash maps have an additional limit on each item key of approximately 5,000 write request units per minute and 15,000 read request units per minute » |
| AN-03 | Mineur | La règle « au-delà de 30 joueurs, la sauvegarde de fermeture doit être étalée » (4.2 et 7.2) est une déduction : la documentation dit que les requêtes n'entrent en file que si la limite est dépassée. Ce n'est pas un quota relevé, et elle n'est pas marquée `[HYP]` | Marquer comme hypothèse prudente, à vérifier par H-06 | Formulée comme une règle | Page error-codes-and-limits : « If an experience exceeds these limits, the service… causes future requests to be placed in one of the following queues » |
| AN-04 | Mineur | Ligne « File Ranked » du scénario C : le calcul utilise I à f = 1 (500 instances). Avec f = 0,75 (cas de travail du document), 667 × 30 = 20 010 unités/min, soit ≈ 67 % de la partition. Le « ≥ » reste exact, mais le cas de travail n'est pas affiché | Afficher aussi la valeur à f = 0,75 | 50 % seulement | Recalcul CT-A12 |
| AN-05 | Mineur | Justification 7.1 : « le passage de B à C ne demande pas de nouvelle architecture V1 » est affirmé sans réserve, alors que c'est un calcul non mesuré | Ajouter « selon le calcul, sous réserve de H-04 et H-05 » | Affirmation | Livrable l. 195 |
| AN-06 | Mineur | Fiche T-004, section Preuves : « 8 pages listées en annexe ». L'annexe du livrable liste 10 URL (7 sources + 3 pages sans résultat) | Nombre exact | 8 | Fiche l. 73 ; livrable l. 223-230 |

Aucune de ces anomalies ne remet en cause un critère mesurable. Correction à faire par AG-12 (rédacteur), pas par AG-09.

## 6. Méthode et preuves

- Lecture : `docs/02-Agents/00-regles-communes.md`, `docs/02-Agents/01-etapes.md`, fiche T-004, livrable, `docs/01-CdCF/*.md`, `docs/03-Suivi/rapports/etape-0-inventaire-audit.md` (section 3, section 6, annexe B).
- Web : `curl -sSL` des 5 pages create.roblox.com (data-stores/error-codes-and-limits, memory-stores, usage-messaging, developer-products, projects/teleport : HTTP 200) et de la référence TeleportService ; référence MarketplaceService non exploitable (932 octets). Conversion HTML vers texte (script Python isolé), puis `grep` des valeurs. Les extraits cités en section 3.3 et 5 sont des citations exactes de ces pages. Copies de travail conservées dans le répertoire temporaire de session d'AG-09 (non archivées dans le dépôt, la fiche n'autorisant que ce rapport).
- IDs : extraction par expression régulière dans le livrable, puis `grep -o -w` dans `docs/01-CdCF/*.md`.
- Arithmétique : recalcul manuel de chaque cellule chiffrée du tableau 4.2 et de l'annexe.
- Limite du contrôle : les quotas Roblox évoluent (CTR-ROB-03) ; la concordance vaut pour le 14/12/2026.

---

## 7. Recontrôle du 14/12/2026 (livrable r2)

Périmètre demandé par AG-00 : AN-01 à AN-06, CT-Q08, non-régression du reste du livrable. Livrable relu en entier (r2, ligne « Révision » ajoutée). Page `MarketplaceService.md` téléchargée par AG-09 lui-même : `curl -sSL` → HTTP 200, 119 369 octets, en-tête `name: MarketplaceService`, `last_updated: 2026-12-11T01:48:32Z`.

### 7.1 Anomalies

| ID | Correction r2 | Vérification AG-09 | Résultat |
|---|---|---|---|
| AN-01 | Tableau 3, DataStore : « valeurs par défaut, configurables par le créateur via `SetRateLimitForRequestType()` » ; limites d'expérience « pas présentées comme configurables » ; ajout « limites statiques plus basses en mode Run de Studio » | Conforme à la page error-codes-and-limits : « configurable by the creator… default rate limits apply if the API is not called » ; « Data store requests made in Studio Run mode are subject to a separate set of static limits, which may be lower » | **CORRIGÉ** |
| AN-02 | Tableau 3, MemoryStore : hash map par clé ≈ 5 000 écriture / 15 000 lecture unités/min, lien avec FON-PRG-001 A2, « à vérifier à l'étape 3 » ; ajout « `UpdateAsync` sur hash map coûte au moins 2 unités » | Conforme à la page memory-stores (« approximately 5,000 write… 15,000 read request units per minute » ; `MemoryStoreHashMap:UpdateAsync()` « Consumes a minimum of two units ») | **CORRIGÉ** |
| AN-03 | 4.2 (ligne file d'attente) et 7.2 : règle des 30 joueurs requalifiée en « `[HYP]` prudente (déduction, pas un quota relevé) », à vérifier par H-06, avec rappel que la mise en file n'a lieu qu'en cas de dépassement | Formulation conforme à la documentation ; H-06 existe et couvre la mesure | **CORRIGÉ** |
| AN-04 | 4.2, ligne File Ranked : valeurs à f = 1 et f = 0,75 affichées ; annexe complétée | Recalcul : 7 × 30 = 210 (0,7 %) ; 67 × 30 = 2 010 (6,7 %, affiché ≈ 7 %) ; 667 × 30 = 20 010 (66,7 %, affiché ≈ 67 %) ; f = 1 inchangé (150 / 1 500 / 15 000) | **CORRIGÉ** |
| AN-05 | 7.1 : « selon le calcul de la section 4 (non mesuré, sous réserve de H-04 et H-05), le passage de B à C ne devrait pas demander de nouvelle architecture V1 » | Réserve et caractère calculé explicites | **CORRIGÉ** |
| AN-06 | Annexe : 10 URL listées une par une, total « 10 URL officielles (7 sources + 3 pages sans résultat) » | Décompte : 7 + 3 = 10, exact. La ligne « 8 pages » de la fiche T-004 (section Preuves) est hors livrable : elle sera corrigée par AG-00 et n'est pas comptée ici, sur instruction d'AG-00 | **CORRIGÉ** (livrable) |

### 7.2 CT-Q08 — référence MarketplaceService (version .md)

| Affirmation du livrable r2 | Texte officiel (MarketplaceService.md) | Résultat |
|---|---|---|
| Aucune limite de débit chiffrée pour `PromptProductPurchase`, `GetProductInfoAsync`, `UserOwnsGamePassAsync` | Seules occurrences chiffrées de type « requests per minute » dans toute la page : l. 1669 (`RankProductsAsync`) et l. 1732 (`RecommendTopProductsAsync`). Section `PromptProductPurchase` (l. 1256 et suivantes) : aucune limite de débit | PASSÉ |
| `GetProductInfoAsync` et `UserOwnsGamePassAsync` « Transparent Batching capable », pour éviter des limites non chiffrées | « This method is **Transparent Batching capable**… helps you avoid rate limits » (l. 395-398 et 1804-1807) | PASSÉ |
| `RankProductsAsync` 10 req/min, `RecommendTopProductsAsync` 5 req/min, côté client | « client-side throttling limit of 10 requests per minute » ; « … of 5 requests per minute » | PASSÉ |
| `ProcessReceipt` peut s'exécuter sur deux serveurs pour un même achat | Section Limitations : « The `ProcessReceipt` callback for a specific purchase might run on two different servers at the same time if the user joins the second server before the callback returns on the first server. » | PASSÉ |
| Appelé à l'achat, à l'invite réussie, à l'arrivée du joueur ; pas de nouvelle tentative temporisée ni de délai maximal ; joueur présent sur le serveur | Section Guarantees (3 cas, dont « A user joins the server ») ; « no time-based retry mechanism » ; « no timeout for yielded callbacks » ; « The user must be on the server » | PASSÉ |
| `BindReceiptHandler` alternative plus récente | « BindReceiptHandler is a newer alternative… instead of the single `ProcessReceipt` callback » | PASSÉ |
| `UserOwnsGamePassAsync` : cache, `true` à la première arrivée après achat, propagation de plusieurs minutes pour un achat hors jeu | « results… are cached » ; « When a user first enters a server after purchasing a game pass, this functions always returns true » ; « might take several minutes to propagate » | PASSÉ |
| Conséquence : l'idempotence RG-SHP-03 doit reposer sur le DataStore ; H-10 inclut le cas d'exécution simultanée | Déduction cohérente avec le texte officiel ; H-10 (section 6) complétée | PASSÉ |

CT-Q08 passe de NON TESTÉ à **PASSÉ**.

### 7.3 Non-régression

| Vérification | Résultat |
|---|---|
| Arithmétique complète (instances 5/7, 50/67, 500/667 ; 0,67 / 0,58 ; budgets 2 300 / 20 300 / 200 300 et 4 300 / 40 300 / 400 300 ; % 2,9 / 3,3 / 3,3 et 1,3 / 1,4 / 1,4 ; pic 4 / 5 / 5 % ; 860 et 1,6 % ; ×30 ; MemoryStore 13 000 / 121 000 / 1 201 000 ; MessagingService 1 400 / 10 400 / 100 400, 25 / 2 500 / 250 000, 40 040 ; File Ranked 150 / 1 500 / 15 000 et 210 / 2 010 / 20 010) | PASSÉ, valeurs inchangées ou corrigées comme attendu |
| Sections 1, 2, 5, 6 (hors H-10), 8 | Inchangées ; DP-1 à DP-6 toujours ouvertes, sans réponse présumée |
| Avertissement, conventions, statut non auto-validé | Inchangés |
| Nouvelles affirmations sans marquage | Aucune : les ajouts sont des quotas relevés avec source, ou des `[HYP]` |
| Critères 1 à 5 de la fiche | Toujours PASSÉS |

Observation hors périmètre du recontrôle, sans gravité, non comptée comme anomalie : la page memory-stores indique que `MemoryStoreQueue:ReadAsync()` « consumes an additional unit every two seconds while reading ». À prendre en compte à l'étape 3 si la file Ranked V2 utilise une queue (H-12).

### 7.4 Bilan et verdict final proposé

| Résultat | Nombre |
|---|---|
| Cas passés | 32 (31 + CT-Q08) |
| Cas échoués | 0 |
| Cas non testés | 0 (CT-Q09 « Max Players » : non revérifié, informatif, aucun chiffre utilisé) |
| Anomalies ouvertes | 0 (AN-01 à AN-06 corrigées dans le livrable) |

**Verdict final proposé à AG-00 : prêt pour validation.** Points restant hors livrable : DP-1 à DP-6 à soumettre au propriétaire (DP-1 conditionne le critère de passage de l'étape 0) ; correction de la ligne « 8 pages » de la fiche T-004 par AG-00.
