# T-008 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-008 « Service Profil : sauvegarde et chargement du joueur » (`docs/03-Suivi/taches/T-008.md`) |
| Livrable contrôlé | `src/server/Services/Profile/ProfileService.luau`, `src/shared/Profile/*` (9 modules), `src/client/Controllers/Profile/ProfileController.luau`, `tests/Profile*.spec.luau` (5 fichiers), preuves `T-008-preuves.md` (AG-04, 16/12/2026) |
| Exigences | FON-PRG-001 ; FON-PRG-004 et FON-PRG-008 (stockage) ; RG-PRG-01 à 03, RG-PRG-12 ; ENF-SEC-003 ; CA-PRG-008-1 ; architecture-v1.md §6 |
| Contrôleur | AG-09 (n'a pas participé au développement) |
| Date du contrôle | 16/12/2026 |
| Références lues | `00-regles-communes.md` ; fiche T-008 ; `architecture-v1.md` §6 ; `T-005-revue-AG-10.md` (S-05, S-06, S-07, S-17) ; `Config/Profile.luau` ; `Net/Remotes.luau` |
| Méthode | Rejeu des outils (sortie de `run.sh` dans le répertoire temporaire de session) ; lecture complète de `ProfileService`, `Sessions`, `Lock`, `WriteQueue`, `Settings`, `View`, `Template`, `MemoryStore`, `ProfileController` ; 4 scénarios supplémentaires écrits par AG-09 (`ag09/edge.luau`, hors dépôt, exécutés sous Lune) |
| Fichiers modifiés | Ce rapport uniquement (création). Aucun livrable modifié |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 11 (CT-01 à CT-11) |
| Cas échoués | 0 |
| Cas non testés | 4 (CT-12 à CT-15 : API DataStore réelle, Studio, remise du premier `ProfileSync`, concurrence réelle) |
| Anomalies ouvertes | 0 bloquante, 0 critique, 1 majeure (AN-01, risque non testé), 5 mineures (AN-02 à AN-06) |

**Verdict proposé à AG-00 : prêt pour validation**, sous réserve que AN-01 soit traitée ou acceptée par écrit avant l'étape qui consomme le profil côté client, et que le test en jeu (CT-12 à CT-15) soit fait dans Studio. Les 5 critères de la fiche sont satisfaits (critère 1 : échec hors périmètre T-008, confirmé).

## 2. Critères mesurables de la fiche

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | `run.sh` code 0 | **Non satisfait, hors T-008** : code 1, unique échec `StyLua --check` sur `src/shared/Strings/Table.luau` (T-012). Toutes les autres étapes OK. StyLua et Selene sur les chemins T-008 : 0 différence, 0 erreur, 0 avertissement | CT-01 |
| 2 | Tests Lune des 6 cas | **PASSÉ** : 98/98 rejoués, 46 tests Profile ; chaque cas listé a un test dédié | CT-02 |
| 3 | Aucun DataStore hors ProfileService | **PASSÉ** : `grep` refait par AG-09 : seuls `ProfileService.luau` (code) ; occurrences dans `MemoryStore`/`Sessions` = commentaires | CT-03 |
| 4 | Débit 20 joueurs < 10 % | **PASSÉ** : 10,3 et 12,3 req/min sur 860 (1,2 % et 1,4 %). Recalcul AG-09 : 20 × 60/120 = 10 ; même en comptant chaque UpdateAsync deux fois (lecture + écriture, S-17) : 24,6 req/min, 2,9 % | CT-09 |
| 5 | Aucune écriture brute par le client | **PASSÉ** | CT-08 |

## 3. Cas de test et preuves

| ID | Objet | Exigence | Résultat |
|---|---|---|---|
| CT-01 | `run.sh` et outils sur les chemins T-008 | Critère 1 | PASSÉ pour T-008 (échec connu T-012) |
| CT-02 | Tests Lune : 98 réussis, 0 échec | Critère 2 | PASSÉ |
| CT-03 | Isolation DataStore (grep + `ProfileIsolation`) | Critère 3 ; architecture §6 | PASSÉ |
| CT-04 | Verrou de session : décision, propriété vérifiée dans la transformation atomique, pas d'écriture si verrou perdu | RG-PRG-01, ENF-SEC-003 | PASSÉ (analyse + tests séquentiels) |
| CT-05 | Pas de perte : échec puis réessai, profil gardé en mémoire, `newer_schema`, `corrupt`, `migration_failed` sans écriture | RG-PRG-02, RG-PRG-03 | PASSÉ |
| CT-06 | Pas de duplication : file d'écriture, sections fusionnées, `release` idempotent, attente de la session précédente, CA-PRG-008-1 | RG-PRG-12, CA-PRG-008-1 | PASSÉ (séquentiel) |
| CT-07 | BindToClose : parallèle, borné à `CloseBudget` (25 s), `closing` refuse les nouveaux chargements | architecture §6 | PASSÉ avec réserve (AN-02) |
| CT-08 | Remotes : seul `SettingsUpdate` touche le profil ; schéma + `Settings.validate` + `update` ; `ProfileSync` ToClient ; copie gelée en lecture | Critère 5, RG-PRG-01 | PASSÉ |
| CT-09 | Budget DataStore : autosave reporté sans budget ; quota recalculé | architecture §6 quotas | PASSÉ avec réserve (AN-05) |
| CT-10 | Schéma, migration v0 -> v1, invariants (solde, XP, niveau), idempotence `markOnce` | FON-PRG-004/008, RG-PRG-03/12 | PASSÉ |
| CT-11 | Scénarios AG-09 : chargement en vol pendant BindToClose ; commit puis erreur ; échec total de libération ; reconnexion | Verrou, BindToClose | PASSÉ pour C, D (comportement conforme à la conception) ; A et B révèlent AN-02 et AN-03 |
| CT-12 | Adaptateur DataStore réel (`UpdateAsync`, `userIds`, `GetRequestBudgetForRequestType`), mode mémoire Studio | architecture §6 | **NON TESTÉ** (pas de Studio) |
| CT-13 | Premier `ProfileSync` reçu par `ProfileController` (client chargé après le serveur) | FON-PRG-001 | **NON TESTÉ** : voir AN-01 |
| CT-14 | Expulsion localisée, attribut `UB_ProfileReady`, `require` par chaîne | `strings.md` §14, alpha-ux §1.9 | **NON TESTÉ** |
| CT-15 | Concurrence réelle (autosave, départ, BindToClose sur la même session ; deux serveurs) | Verrou | **NON TESTÉ** : les tests exécutent `spawn` en séquentiel et `wait` avance une horloge, sans entrelacement |

### 3.1 Verrou de session (CT-04 à CT-06)

Analyse du code :
- Chargement : la décision (`libre`, `own`, `stale`, `busy`) est prise dans la transformation de `UpdateAsync`, donc atomique côté stockage. Attente bornée à `LockWaitMax` (10 s), puis `locked` sans écriture. Verrou illisible = périmé. `schema` supérieur ou donnée non table : refus sans écriture (reprend S-06).
- Sauvegarde : la transformation retourne `nil` (aucune écriture) si le verrou n'est pas le nôtre ; la session passe `lost`, est retirée, le joueur est expulsé. Aucune écriture concurrente possible. Ce point est le plus solide du module.
- Le verrou est rafraîchi à chaque écriture. Si le profil n'est pas modifié, `isAutosaveDue` force une écriture à `LockExpiry − AutosaveInterval` (180 s), ce qui traite S-05 sans changer `LockExpiry` (300 s, au lieu des 180 s proposés ; blocage maximal après un crash : 300 s).
- Après un échec d'écriture, la donnée reste en mémoire et l'autosave suivant retente (E2). Une écriture « commit puis erreur » est rejouée sans dommage (même instantané) tant que le verrou est le nôtre.
- Rejeu d'une session déjà libérée : `release` renvoie le dernier résultat, aucune réécriture.

Limites constatées : la perte de données n'est possible que si la libération échoue 5 fois de suite (journalisée). Scénario C : le verrou reste alors 300 s, l'autre serveur reçoit `locked` et le joueur est expulsé après 10 s ; scénario D : sur le même serveur la reconnexion recharge l'ancienne valeur (les modifications non écrites sont perdues, comme annoncé). Comportement conforme à la conception §6, à connaître.

### 3.2 BindToClose et budget (CT-07, CT-09)

- `closeAll` : `_closing` empêche les nouveaux chargements, libérations lancées en parallèle, attente bornée à `deadline = now + CloseBudget` ; un `PlayerRemoving` concurrent est fusionné par la file (la demande de libération est conservée par `WriteQueue`). Test : 5 profils, une panne pendant la fermeture, tout écrit, verrous libérés, durée ≤ 25 s.
- `autosaveTick` : reporté entièrement si `GetRequestBudgetForRequestType(UpdateAsync) < 1` ; en mode mémoire Studio le budget n'est pas consulté. Ce contrôle n'est qu'un seuil global : un seul crédit disponible suffit à lancer autant de sauvegardes que de profils dus.
- Les chargements (y compris les reprises toutes les `LockRetryInterval`) et les sauvegardes immédiates ne consultent pas le budget (AN-05).

## 4. Anomalies et observations

| ID | Gravité | Constat | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | majeur (risque, non testé) | Le serveur envoie le `ProfileSync` complet une seule fois, dans `markReady`. Aucun Remote de demande de renvoi n'existe, et `View.apply` ignore les envois partiels tant que `current == nil` | Le client obtient toujours sa vue, même s'il a chargé après l'envoi serveur (le chargement DataStore peut finir avant `ProfileController.Start`) | Si le message est perdu, le client reste sans profil pour toute la session. Non reproductible sous Lune, à tester en Studio (CT-13) | `ProfileService.luau` l. 130-139 ; `View.luau` `apply` ; `Net/Remotes.luau` (pas de demande de synchro) |
| AN-02 | mineur | Un chargement en vol pendant `closeAll` n'est pas libéré : `Sessions.load` ne revérifie pas `_closing` après l'`UpdateAsync` | Pas de verrou orphelin à l'arrêt du serveur | Scénario A : session créée et listée après la fermeture, verrou de `job-A` conservé jusqu'à `LockExpiry` (300 s) | `ag09/edge.luau` cas A, sortie `A: session true nil lock A listed 1` |
| AN-03 | mineur | Libération avec « commit puis erreur » : la nouvelle tentative voit un verrou absent et conclut « verrou perdu » | Résultat `true` (donnée bien écrite) | Scénario B : `release` renvoie `false`, journal « verrou perdu », `onLost` appelé (expulsion d'un joueur déjà parti). Donnée correcte (`shards 7`, verrou `nil`) : aucune perte | cas B |
| AN-04 | mineur | La boucle d'autosave de `Start` n'est pas protégée (`pcall`) | Une erreur ponctuelle (par exemple `GetRequestBudgetForRequestType`) n'arrête pas la sauvegarde périodique ni le rafraîchissement du verrou | Une erreur lève dans la boucle et l'arrête sans reprise | `ProfileService.luau` l. 289-292 |
| AN-05 | mineur | Budget DataStore : les chargements, leurs reprises (jusqu'à 10 `UpdateAsync` par joueur sur verrou occupé) et les sauvegardes `immediate` ne regardent pas le budget ; l'échec d'un chargement par épuisement de budget compte comme un échec de lecture (3 puis expulsion) | Dégradation maîtrisée en cas de rafale (20 arrivées simultanées avec verrous occupés : 200 requêtes en 10 s, soit 23 % du quota par minute, hors calcul du critère 4) | Non traité ; sans effet sur le critère 4 (charge nominale) | `Sessions.load` ; `ProfileService.update` |
| AN-06 | mineur | Divers : `isReady` reste vrai après `session.lost` (alors que `get` renvoie `nil`) ; l'expulsion `newer_schema` utilise le texte générique « Données indisponibles » au lieu de « serveur obsolète » (S-06) ; `update` peut modifier `userId`/`schema` si l'appelant le fait (code serveur de confiance) ; `closeAll` attend 25 s si une libération lève une erreur (`pending` non décrémenté) | Cohérence `isReady`/`get` ; message S-06 | Écarts mineurs, sans effet sur les données | `ProfileService.luau` l. 190, 146-155 ; `Sessions.closeAll` |
| OBS-01 | information | Les tests exécutent `spawn` en séquentiel : aucune course entre autosave, `release` et `closeAll`, ni entre deux serveurs, n'est exercée. L'analyse du code ne montre pas de défaut (file à écriture unique, verrou vérifié dans la transformation), mais CT-15 reste non testé | Test en jeu à deux serveurs (propriétaire) | À planifier | `tests/ProfileSessions.spec.luau` l. 36-38 |
| OBS-02 | information | `LockExpiry` 300 s : S-05 proposait 180 s ; le blocage d'un joueur après un crash serveur reste de 5 min. Fenêtre de course à l'arrivée : `PlayerRemoving` pendant un chargement, `Parent` encore `Players` à la fin du chargement : la session serait alors prête puis libérée au prochain événement ; non testable sous Lune | Décision AG-00 / AG-10 | Valeurs `[proposition AG-03]` toujours à confirmer | `Config/Profile.luau` |
| OBS-03 | information | `update(..., { immediate = true })` lance la sauvegarde sans en retourner le résultat | Les achats Robux (vague B, ENF-SEC-003/004) devront attendre le succès avant `PurchaseGranted` | À traiter dans la fiche boutique | `ProfileService.luau` l. 212-216 |

Bugs ouverts : bloquant 0, critique 0, majeur 1 (AN-01, à confirmer), mineur 5 (AN-02 à AN-06), information 3.

Propositions de correction pour AG-04 (non appliquées) : AN-01 ajouter un Remote client -> serveur `ProfileRequest` (sans écriture, renvoie la vue) ou renvoyer la vue lors de `PlayerAdded` côté client après `Start` ; AN-02 revérifier `_closing` après l'`UpdateAsync` et libérer la session ; AN-03 traiter « verrou absent après tentative en échec en libération » comme réussi si la donnée lue est identique à l'instantané ; AN-04 envelopper `autosaveTick` dans `pcall` ; AN-05 consulter le budget avant la reprise de verrou ; AN-06 aligner `isReady` et corriger `pending`. Chaque correction demande un test ajouté et un recontrôle ciblé.

## 5. Limites du contrôle

- Aucun Studio ni DataStore réel : l'adaptateur `makeDataStoreUpdate`, `GetRequestBudgetForRequestType`, le mode mémoire Studio et les Remotes réels n'ont pas été exécutés.
- Les débits du critère 4 viennent d'une simulation sur horloge simulée et du calcul de la doc Roblox consultée le 15/12/2026 par AG-03/AG-04 ; AG-09 n'a pas reconsulté la documentation.
- Les valeurs `[proposition AG-03]` de `Config/Profile.luau` ne sont pas jugées ici.

## 6. Verdict proposé

**Prêt pour validation** par AG-00 sous réserve de décider sur AN-01 (majeure, non testée) : correction par AG-04 avant la vague qui consomme `ProfileSync` côté client, ou test Studio prouvant la remise du premier message. Le test en jeu (reconnexion, deux serveurs, CT-12 à CT-15) reste à faire par le propriétaire. Aucune décision `[HYP]` n'a été tranchée. Le statut ACCEPTÉ revient à AG-00.

```
Agent : AG-09
Tâche : T-008 (exigences : FON-PRG-001, -004, -008 ; RG-PRG-01 à 03, 12 ; ENF-SEC-003 ; CA-PRG-008-1)
Fichiers modifiés : docs/03-Suivi/rapports/T-008-controle-AG-09.md (création)
Tests exécutés et résultat : Lune 98/98 ; StyLua et Selene propres sur les chemins T-008 ; run.sh code 1 (seul échec : Strings/Table.luau, T-012) ; 4 scénarios AG-09 ; 11 cas passés, 0 échoué, 4 non testés ; anomalies : 0 bloquante, 0 critique, 1 majeure (risque), 5 mineures
Preuves : ce rapport (sections 2 à 4) ; sortie run.sh et scénarios dans le répertoire temporaire de session
Statut proposé : prêt pour validation (AN-01 à décider)
Risques / points ouverts : AN-01 (premier ProfileSync perdu), AN-02 à AN-06, concurrence réelle non testée, adaptateur DataStore et mode Studio non testés, LockExpiry 300 s
Prochaine action : AG-00 décide sur AN-01 et les mineures ; AG-04 corrige si demandé ; recontrôle ciblé AG-09 ; test Studio à deux serveurs par le propriétaire
```

## 7. Recontrôle ciblé après corrections AG-04 (16/12/2026)

Entrées : `T-008-preuves.md` §8 ; code relu : `Sessions.luau` (`_loading`, `_waitForBudget`, `written_before`, `invalid_identity`, `closeAll`), `ProfileService.luau` (`onProfileRequest`, `Init`), `ProfileController.luau`, `Net/Remotes.luau`, `Config/Net.luau`. Rejeu : Lune, StyLua, Selene (sortie dans le répertoire temporaire de session).

| ID | Correction vérifiée | Résultat |
|---|---|---|
| AN-01 | `ProfileController.Start` s'abonne à `ProfileSync` puis envoie `ProfileRequest` ; le serveur répond par la vue complète si le profil est prêt, sans effet sinon (`markReady` enverra). Lecture seule, aucun champ du payload lu | **CORRIGÉ** sur le code ; remise réelle toujours **NON TESTÉE** (Studio, CT-13) |
| AN-02 | `_closing` revérifié après l'`UpdateAsync` ; chargements comptés (`_loading`) et attendus par `closeAll` | CORRIGÉ (test `AN-02` passé) |
| AN-03 | `written_before` seulement si libération, tentative > 1, verrou `nil` et données strictement égales à l'instantané ; sinon « perdu » sans écriture | CORRIGÉ (2 tests passés) |
| AN-04 | `pcall` autour de `autosaveTick` | CORRIGÉ par revue (code Roblox, non exécutable sous Lune) |
| AN-05 | Attente de budget avant chargement et écriture, bornée à `LockWaitMax`, désactivée en fermeture | CORRIGÉ (3 tests passés). Reste : la rafale d'`autosaveTick` est bornée par l'attente de chaque écriture, pas par un plafond global |
| AN-06 | `isReady` faux si perdue ; `invalid_identity` ; `closeAll` protégé par `pcall`. Texte « serveur obsolète » non créé (hors périmètre, clé absente de `strings.md`) | CORRIGÉ, sauf le texte : accepté comme point ouvert pour le propriétaire des textes |

**Ajout exceptionnel `ProfileRequest` et respect du socle**
- Schéma : `Schema.struct({})`, `ToServer`, `RemoteEvent` ; tout champ en trop est refusé par le schéma (test `Schema > refuse un champ en trop`).
- Débit : `Config/Net.luau` `{ Capacity = 2, RefillPerSecond = 0.1, PenaltySeconds = 0 }`, soit une demande par 10 s en régime établi ; il passe aussi par le plafond global de `Guard` (test `Guard > rejette le flot global`).
- Test `Remotes` : « chaque Remote ToServer a un schéma racine struct et une limite de débit », « aucune limite orpheline » et « classes et sens valides, noms uniques » passent avec le nouvel enregistrement.
- Surface : aucune donnée acceptée, aucune écriture, réponse au seul demandeur, donnée identique à celle déjà envoyée par `ProfileSync`. Pas d'amplification : une réponse par demande, et au plus 2 en rafale. Le périmètre élargi (hors fichiers autorisés de T-008) est couvert par l'autorisation d'AG-00 citée dans la preuve, non revérifiée ici.

**Rejeu**
- Lune : 130 réussis, 1 échec : `FighterState > transitions du diagramme 10.0.3` (autre tâche, non compté). Tous les tests Profile, Remotes, Guard, Schema passent.
- StyLua et Selene sur les chemins T-008 + `Remotes.luau` + `Config/Net.luau` : 0 différence, 0 erreur, 0 avertissement.
- `run.sh` non rejoué en entier : ses échecs annoncés (`Layout.luau`, `Matchmaker.luau`, `Config/UI.luau`, `Combat/Geometry.luau`, `FighterState`) viennent d'autres tâches.

**Bilan des anomalies** : AN-01 à AN-06 fermées côté code ; 0 anomalie ouverte sur T-008, 1 point ouvert hors périmètre (texte « serveur obsolète »). Restent non testés : CT-12 à CT-15 (Studio, adaptateur DataStore réel, remise du premier `ProfileSync`, concurrence entre deux serveurs), à faire par le propriétaire.

**Verdict du recontrôle : prêt pour validation.** Le statut ACCEPTÉ revient à AG-00.

## 8. Recontrôle ciblé du 18/12/2026 (AG-09, indépendant)

Entrées : `T-008-preuves.md` §8 ; code relu : `ProfileService.luau` (`onProfileRequest`, `Init`, `isReady`, boucle d'autosave l. 304), `ProfileController.luau`, `Net/Remotes.luau`, `Config/Net.luau`, `Net/Server.luau`, `Net/Guard.luau`. Aucun code modifié.

| ID | Vérification | Résultat |
|---|---|---|
| AN-01 | Le contrôleur s'abonne à `ProfileSync` puis envoie `ProfileRequest {}` ; le serveur répond au seul demandeur, seulement si la session est prête et non perdue ; la vue est construite par `View.build` (sans reçus, verrou, identifiants). Test `ProfileIsolation > AN-01` passé | CORRIGÉ (code). Remise réelle : NON TESTÉE (Studio, CT-13) |
| AN-02 | Test `AN-02` passé (résultat `closing`, verrou `nil`, aucune session) | CORRIGÉ |
| AN-03 | 2 tests passés (réussite sans expulsion ; données différentes = perdu, donnée d'autrui intacte) | CORRIGÉ |
| AN-04 | `pcall(manager.autosaveTick, manager)` présent l. 304 ; non exécutable sous Lune | CORRIGÉ par revue |
| AN-05 | 3 tests passés (aucune requête sans budget ; attente bornée ; sauvegarde immédiate retardée). Limite connue : pas de plafond global de la rafale d'`autosaveTick` | CORRIGÉ (limite acceptée) |
| AN-06 | 2 tests passés ; `isReady` = `session ~= nil and not session.lost` (revue). Texte « serveur obsolète » toujours absent de `strings.md` | CORRIGÉ sauf texte : point ouvert hors périmètre T-008 (propriétaire des textes) |

**Validation serveur de `ProfileRequest`** (vérifiée dans le code, pas seulement dans la preuve AG-04)
- Schéma : `Schema.struct({})`, `ToServer`, `RemoteEvent` ; tout champ en trop est refusé (`Schema > refuse un champ en trop`).
- Chemin : `Net/Server.luau` écoute tous les Remotes via `onReceive`, qui passe par `Guard.check` (direction, schéma, débit par Remote, plafond global) avant d'appeler le handler enregistré par `NetServer.on`. `Guard > refuse au démarrage un Remote ToServer sans limite de débit` passe.
- Débit : `{ Capacity = 2, RefillPerSecond = 0.1, PenaltySeconds = 0 }` (rafale de 2, puis 1 par 10 s). Le handler ignore le payload (`_payload`) et n'écrit rien. Pas d'amplification : une réponse par demande acceptée.
- Tests génériques `Remotes` (schéma racine struct + limite, aucune limite orpheline, noms uniques) : passés.

**Rejeu**
- Lune : tous les tests Profile (52 `ok` lignes Profile*) passent ; `Remotes`, `Guard`, `Schema` passent. Seuls échecs : 5 tests `FighterKits` (T-010 en cours, hors périmètre ; l'échec `FighterState` du 16/12 n'apparaît plus). Aucun échec ne touche T-008.
- StyLua sur les chemins T-008 + `Remotes.luau` + `Config/Net.luau` + `tests/Profile*.spec.luau` : 0 différence. Selene : 0 erreur, 0 avertissement, 0 erreur de syntaxe.
- `run.sh` complet non rejoué (échecs attendus dans `src/shared/Fighters/**`, T-010).

**Bilan** : AN-01 à AN-06 fermées côté code ; 0 anomalie ouverte sur T-008 ; 1 point ouvert hors périmètre (texte « serveur obsolète »). Non testés, à faire par le propriétaire : CT-12 à CT-15 (adaptateur DataStore réel, remise du premier `ProfileSync`, expulsion localisée, concurrence à deux serveurs), et AN-04 (pcall) non exécutable sous Lune.

**Verdict proposé à AG-00 : prêt pour validation.** Le statut ACCEPTÉ revient à AG-00.
