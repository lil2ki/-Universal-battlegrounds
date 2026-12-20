# T-008 — Preuves : Service Profil (AG-04)

Date : 16/12/2026. Branche de travail : `dev` (HEAD `a98fc0b`, rien de commité : intégration par AG-15).
Outils : stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9.

## Tableau des critères

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | `bash tools/check/run.sh` sort avec le code 0 | **Non satisfait, hors périmètre T-008** : 1 étape en échec (StyLua) due à `src/shared/Strings/Table.luau` (fichier non suivi d'une autre tâche, généré par `tools/gen_strings.py`). Toutes les autres étapes passent. Sur les chemins T-008, StyLua et Selene passent. | §1, §2 |
| 2 | Tests Lune : nouveau joueur, migration v0 -> v1, verrou d'un autre serveur, verrou périmé, échec puis réessai, BindToClose | Satisfait : 46 tests Profile, 0 échec (98 au total) | §3 |
| 3 | Aucun appel DataStore hors de ProfileService (grep) | Satisfait (grep et test automatisé `ProfileIsolation`) | §4 |
| 4 | Débit d'écriture calculé pour 20 joueurs, sous 10 % du quota | Satisfait : 10,3 req/min (1,2 %) en autosave seul, 12,3 req/min (1,4 %) en charge pessimiste, quota 860 req/min | §5 |
| 5 | Le client ne peut pas écrire le profil (aucun Remote d'écriture brute) | Satisfait (test automatisé `ProfileIsolation` + revue) | §6 |

## 1. `bash tools/check/run.sh` (extrait, code de sortie 1)

```
== Outils
   stylua 2.7.0 / selene 0.33.0 / lune 0.11.2 / Rojo 7.7.1 / Python 3.13.9
   OK : Validation du manifeste d'assets
   OK : Génération de src/shared/Assets.luau
   OK : Tests du pipeline (Python)        (19 tests)
   OK : Sources : nombres en dur hors Config, rbxassetid en dur   (34 fichiers conformes)
== StyLua --check
Diff in src\shared\Strings\Table.luau:
136      |-	["supporter.benefit_title"] = "\"Supporter\" title under your name",
    136  |+	["supporter.benefit_title"] = '"Supporter" title under your name',
   ECHEC : StyLua --check
== Selene
0 errors / 0 warnings / 0 parse errors
   OK : Selene
== Tests Lune
Tests : 98 réussi(s), 0 échec(s)
   OK : Tests Lune
   OK : Rojo build
run.sh : 1 étape(s) en échec
```

`src/shared/Strings/Table.luau` n'appartient pas à T-008 (non modifié par AG-04). Correction attendue côté générateur `tools/gen_strings.py` (guillemets simples quand la chaîne contient `"`) ou par `stylua` après génération : à traiter par la tâche propriétaire / AG-15.

Corrections T-008 apportées pendant cette reprise :
- StyLua : `ProfileService.luau`, `Settings.luau`, `Sessions.luau`, `tests/ProfileSessions.spec.luau` reformatés.
- Selene `if_same_then_else` (`Template.luau:107`) : les branches « champ absent » et « mauvais type » fusionnées (`type(nil) ~= type(default)` couvre le cas absent ; comportement identique, testé dans `ProfileMigrations > fusion`).
- `Sessions.release` : une session déjà libérée (PlayerRemoving pendant BindToClose) retourne le dernier résultat au lieu de journaliser à tort « modifications non sauvegardées perdues ».

## 2. StyLua et Selene sur les chemins T-008

```
$ stylua --check src/server/Services/Profile src/shared/Profile src/client/Controllers/Profile tests/Profile*.spec.luau
(aucune différence)
$ selene (mêmes chemins)
Results: 0 errors, 0 warnings, 0 parse errors
```

## 3. Tests Lune (DataStore simulé : `Profile/MemoryStore`, horloge simulée)

```
ProfileIsolation
  ok    critère 3 : aucun appel DataStore hors de Services/Profile (code, hors commentaires)
  ok    critère 5 : aucun Remote client -> serveur d'écriture brute du profil
  ok    critère 5 : SettingsUpdate = { key, value } ; clés alignées sur Profile/Settings ; valeur scalaire
  ok    le client ne référence ni ProfileService ni Sessions (aucune écriture côté client)
ProfileLogic
  ok    verrou : libre, le nôtre, occupé, périmé, illisible
  ok    file d'écriture : une écriture à la fois, demandes fusionnées, libération conservée
  ok    file d'écriture : écart minimal et échéance de l'autosave
  ok    paramètres : clé et valeur cohérentes, sinon refus (D-01, D-13)
  ok    paramètres : nettoyage au chargement des champs inconnus ou invalides
  ok    vue client : aucune donnée interne (reçus, matchs récompensés, verrou, identifiants)
  ok    vue client : diff des sections et application côté client (gelée, payload invalide ignoré)
  ok    vue serveur en lecture seule : toute écriture lève une erreur
ProfileMigrations
  ok    une étape de migration par version : #Steps == SchemaVersion
  ok    profil par défaut : version courante, combattant par défaut, solde nul, aucun cosmétique
  ok    migration v0 -> v1 : champs plats reconnus repris, types invalides ignorés
  ok    migration : étape manquante ou version plus récente -> erreur (aucune perte silencieuse)
  ok    migration : profil déjà à jour inchangé
  ok    fusion : champs absents ou de mauvais type complétés, valeurs et champs inconnus conservés
  ok    invariants : solde, XP, niveau, combattant, paramètres (RG-PRG-12)
  ok    idempotence : markOnce refuse un doublon et borne la liste
  ok    statistiques par combattant créées à la demande
ProfileSessions
  ok    nouveau joueur : profil par défaut, verrou posé, une seule écriture
  ok    profil existant : rechargé sans perte après libération
  ok    migration v0 -> v1 au chargement (RG-PRG-03), données conservées
  ok    verrou détenu par un autre serveur : attente bornée à LockWaitMax puis refus sans écriture
  ok    verrou libéré pendant l'attente (changement de serveur) : chargement réussi
  ok    verrou périmé : repris ; l'ancien serveur ne peut plus écrire et expulse
  ok    échec de lecture puis réessai (E1) : chargement réussi après délai croissant
  ok    ReadAttempts échecs : expulsion sans écriture (RG-PRG-02)
  ok    échec d'écriture puis réessai (E2) : sauvegarde réussie, délais croissants
  ok    échecs d'écriture répétés : profil conservé en mémoire, réécrit au cycle suivant
  ok    écart minimal entre deux écritures d'une même clé
  ok    BindToClose : tous les profils sauvegardés et verrous libérés dans CloseBudget
  ok    profil écrit par une version plus récente : refusé sans écriture
  ok    enregistrement corrompu : refusé sans écriture
  ok    joueur parti pendant l'attente du verrou : abandon sans écriture
  ok    modification atomique : refus, erreur, yield et solde négatif n'altèrent pas le profil
  ok    CA-PRG-008-1 : deux dépenses dépassant le solde, une seule aboutit
  ok    autosave : seulement si modifié, après AutosaveInterval ; rafraîchit le verrou avant expiration
  ok    autosave reporté si le budget DataStore est épuisé
  ok    reconnexion rapide sur le même serveur : attend la libération précédente
ProfileThroughput
    autosave seul : 10.3 requêtes/min sur 860 (1.2 %)
  ok    20 joueurs, autosave seul (profils toujours modifiés) : sous 10 % du quota
    charge pessimiste : 12.3 requêtes/min sur 860 (1.4 %)
  ok    20 joueurs, fins de match toutes les 2 min et départs/arrivées : sous 10 % du quota
Tests : 98 réussi(s), 0 échec(s)
```

Correspondance critère 2 : nouveau joueur -> `ProfileSessions > nouveau joueur` ; migration v0 -> v1 -> `ProfileSessions > migration v0 -> v1` et `ProfileMigrations > migration v0 -> v1` ; verrou d'un autre serveur -> `verrou détenu par un autre serveur` ; verrou périmé -> `verrou périmé` ; échec puis réessai -> `échec de lecture puis réessai (E1)` et `échec d'écriture puis réessai (E2)` ; BindToClose -> `BindToClose : tous les profils sauvegardés…` (avec une panne simulée pendant la fermeture).

## 4. Critère 3 : appels DataStore

```
$ grep -rnE "DataStoreService|GetDataStore|UpdateAsync|SetAsync|GetAsync|IncrementAsync|RemoveAsync" src --include=*.luau
src/server/Services/Profile/ProfileService.luau:3:   (commentaire)
src/server/Services/Profile/ProfileService.luau:7:   local DataStoreService = game:GetService("DataStoreService")
src/server/Services/Profile/ProfileService.luau:60:  (commentaire)
src/server/Services/Profile/ProfileService.luau:63:  store:UpdateAsync(key, function(current: any)
src/server/Services/Profile/ProfileService.luau:78:  DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
src/server/Services/Profile/ProfileService.luau:91:  pcall(DataStoreService.GetDataStore, DataStoreService, ProfileConfig.DataStoreName)
src/server/Services/Profile/ProfileService.luau:94:  (storeOrErr :: GlobalDataStore):GetAsync(PROBE_KEY)   -- sonde Studio uniquement
src/shared/Profile/MemoryStore.luau:2:               (commentaire)
src/shared/Profile/Sessions.luau:4:                  (commentaire)
```

Seul `ProfileService.luau` appelle l'API. Le test `ProfileIsolation` refait cette recherche (commentaires exclus) à chaque `run.sh` : toute régression future fait échouer les tests.

## 5. Critère 4 : débit pour 20 joueurs

Quota par serveur et par minute (architecture-v1.md §6, doc Roblox consultée le 15/12/2026) : `60 + 40 × 20 = 860` requêtes. Seuil du critère : 86 req/min.

Calcul : autosave au plus une fois par `AutosaveInterval` (120 s) par profil modifié, soit 20 × 60 / 120 = **10 req/min** ; arrivée = 1 UpdateAsync (lecture + verrou), départ = 1 UpdateAsync (sauvegarde + libération) ; fin de match ou achat = 1 sauvegarde immédiate, qui repousse l'autosave suivant (même `lastAttemptAt`).

Mesure (`tests/ProfileThroughput.spec.luau`, simulation d'une heure, chaque appel UpdateAsync compté, écart minimal non appliqué donc décompte majoré) :

| Scénario | Requêtes/min | Part du quota (860) | Part d'un quota prudent 60 + 10 × 20 = 260 |
|---|---|---|---|
| Autosave seul, 20 profils modifiés en permanence | 10,3 | 1,2 % | 4,0 % |
| Pessimiste : + 1 fin de match par joueur toutes les 2 min + chaque joueur part et revient toutes les 10 min | 12,3 | 1,4 % | 4,7 % |

Borne théorique : `MinWriteSpacing` (6 s) limite une clé à 10 écritures/min, soit 200 req/min (23 %) si **tous** les services demandaient `immediate` en continu. `immediate` est réservé à l'achat et à la fin de match (architecture §6) ; voir risques.

## 6. Critère 5 : aucune écriture brute par le client

- Remotes client -> serveur (`Net/Remotes.luau`) : CombatM1, CombatHeavy, CombatBlock, CombatHitClaim, AbilityCast, UltimateCast, Dash, FighterSelect, MatchClientReady, MvpSkip, SettingsUpdate, AdminCommand. Aucun ne transporte un profil ou une valeur de profil (solde, stats, inventaire).
- Seul `SettingsUpdate` touche le profil : schéma `{ key = enum (8 clés), value = nombre borné | booléen | chaîne courte }`, puis `Settings.validate` (cohérence clé / valeur), puis `ProfileService.update` (invariants). Le test vérifie que les clés du Remote et `Profile/Settings.Rules` sont identiques.
- `ProfileSync` est `ToClient` (tout envoi client est refusé par `Net/Guard`, `wrong_direction`). La vue (`Profile/View`) exclut reçus, matchs récompensés, verrou et identifiants ; côté client elle est gelée.
- Côté serveur, `ProfileService.get` renvoie une copie gelée ; la seule voie d'écriture est `ProfileService.update(player, fn)` (brouillon validé, refus si `fn` cède ou lève une erreur, invariants `Template.validate`).

## 7. Non couvert par les tests Lune (à faire dans Studio par le propriétaire)

- Adaptateur DataStore réel (`UpdateAsync`, `userIds`, `GetRequestBudgetForRequestType`), mode mémoire Studio sans API, expulsion et texte localisé, reconnexion réelle, attribut `UB_ProfileReady`, `ProfileSync` reçu par `ProfileController`.
- `require` par chaîne des modules `Shared/Profile` dans Roblox (point ouvert architecture §7).

## 8. Corrections après le contrôle AG-09 (`T-008-controle-AG-09.md`), 16/12/2026

| Anomalie | Correction | Test de régression |
|---|---|---|
| AN-01 (majeure) | Nouveau Remote `ProfileRequest` (client -> serveur, `Schema.struct({})`, débit `Capacity = 2`, `RefillPerSecond = 0.1`), ajouté avec l'autorisation exceptionnelle d'AG-00 dans `Net/Remotes.luau` et `Config/Net.luau`. `ProfileController.Start` s'abonne à `ProfileSync` **puis** envoie `ProfileRequest` ; `ProfileService` répond par la vue complète si le profil est prêt (sinon `markReady` l'enverra). Un doublon de vue complète est sans effet (`View.apply` remplace). | `ProfileIsolation > AN-01` (sens, payload vide, aucune donnée acceptée, débit ≤ 1/s) ; `Remotes.spec` générique (schéma, limite). Remise réelle : à vérifier en Studio (CT-13). |
| AN-02 | `Sessions.load` revérifie `_closing` après l'`UpdateAsync` et libère aussitôt la session (`closing`). Les chargements en cours sont comptés (`_loading`) et `closeAll` les attend dans `CloseBudget`. | `ProfileSessions > AN-02` (fermeture déclenchée pendant l'`UpdateAsync` : résultat `closing`, verrou `nil`, aucune session) |
| AN-03 | En libération, si une tentative précédente a échoué et que l'enregistrement n'a plus de verrou mais contient exactement l'instantané, c'est un succès (`written_before`), pas une perte de verrou. Données différentes : toujours « perdu », rien n'est écrit. | `ProfileSessions > AN-03` (écrite puis erreur : `true`, aucune expulsion, aucun journal « verrou perdu ») ; `AN-03 : données différentes` (traité comme perdu, donnée d'autrui intacte) |
| AN-04 | Boucle d'autosave de `ProfileService.Start` : `pcall(manager.autosaveTick, manager)` et journalisation. | Code Roblox (non exécutable sous Lune) ; revue |
| AN-05 | `Sessions._waitForBudget` : avant chaque `UpdateAsync` de chargement (y compris les reprises sur verrou occupé) et d'écriture (y compris immédiate), attente d'un crédit par pas de `LockRetryInterval`, bornée à `LockWaitMax` ; ensuite la requête part quand même. Aucune attente en fermeture. Aucune clé de configuration ajoutée. | `ProfileSessions > AN-05` ×3 (aucune requête sans budget ; attente bornée ; sauvegarde immédiate retardée) |
| AN-06 | `isReady` faux si la session est perdue ; `update` refuse toute modification de `userId` ou `schema` (`invalid_identity`) ; `closeAll` protège chaque libération par `pcall` (le compteur décroît toujours). **Non corrigé** : texte d'expulsion « serveur obsolète » pour `newer_schema` : aucune clé dans `docs/06-UX/strings.md`, à créer par le propriétaire des textes (hors périmètre). | `ProfileSessions > AN-06` ×2 (identité ; libération en erreur sans attente jusqu'à `CloseBudget`) ; `isReady` : revue |

Limite restante d'AN-05 : `autosaveTick` lance toutes les sauvegardes dues dès qu'un crédit existe ; chaque écriture attend désormais son propre crédit, ce qui borne la rafale.

### Sorties après corrections

```
$ stylua --check src/server/Services/Profile src/shared/Profile src/client/Controllers/Profile src/shared/Net/Remotes.luau src/shared/Config/Net.luau tests/Profile*.spec.luau
(aucune différence)
$ selene (mêmes chemins)
0 errors, 0 warnings, 0 parse errors
$ lune run tests/run.luau
  ok    ProfileIsolation > AN-01 : ProfileRequest = demande en lecture seule, payload vide, débit très bas
  ok    ProfileSessions > AN-02 : fermeture commencée pendant le chargement : session libérée, aucun verrou orphelin
  ok    ProfileSessions > AN-03 : libération écrite puis erreur : réussite, ni « verrou perdu » ni expulsion
  ok    ProfileSessions > AN-03 : verrou absent mais données différentes : toujours traité comme perdu
  ok    ProfileSessions > AN-05 : aucune requête sans budget ; chargement repris dès que le budget revient
  ok    ProfileSessions > AN-05 : budget jamais rendu : attente bornée à LockWaitMax puis requête quand même
  ok    ProfileSessions > AN-05 : sauvegarde immédiate retardée tant que le budget est épuisé
  ok    ProfileSessions > AN-06 : update ne peut modifier ni userId ni schema
  ok    ProfileSessions > AN-06 : une libération en erreur ne bloque pas BindToClose jusqu'à CloseBudget
    autosave seul : 10.3 requêtes/min sur 860 (1.2 %)
    charge pessimiste : 12.3 requêtes/min sur 860 (1.4 %)
  ECHEC FighterState > transitions du diagramme 10.0.3 : ... relevé obligatoire : attendu false, obtenu true   (hors T-008)
Tests : 123 réussi(s), 1 échec(s)
```

Tous les tests Profile passent (56). `run.sh` (16/12/2026, après corrections) : 4 étapes en échec, toutes sur des fichiers d'autres tâches en cours d'écriture, aucun fichier T-008 :
- nombres en dur : `src/client/Controllers/UI/Layout.luau` ;
- StyLua : `src/shared/Match/Matchmaker.luau`, `src/shared/Config/UI.luau` ;
- Selene : erreur de syntaxe `src/shared/Combat/Geometry.luau:70`, avertissements `src/shared/Combat/Signal.luau` ;
- Lune : `FighterState > transitions du diagramme 10.0.3`.
Rojo build : OK.
