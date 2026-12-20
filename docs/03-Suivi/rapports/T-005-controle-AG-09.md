# T-005 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-005 « Architecture courte et socle technique (Rojo, réseau, configuration, pipeline) » (`docs/03-Suivi/taches/T-005.md`) |
| Livrables contrôlés | `docs/04-Architecture/architecture-v1.md` ; `src/shared/Net/*` (Remotes, Schema, RateLimiter, Guard, ClientThrottle, Server, Client) ; `src/shared/Config/*` ; `src/shared/Assets.luau` ; `src/shared/FighterState.luau` ; `src/shared/Lifecycle.luau` ; `src/server/Main.server.luau` ; `src/client/Main.client.luau` ; `tools/check/*` ; `default.project.json`, `rokit.toml`, `selene.toml`, `stylua.toml` ; tests du périmètre (AG-03, AG-04 ; revue réseau AG-10) |
| Exigences | FON-CBT-006 (autorité serveur), FON-PRG-001 (conception), FON-ADM-002, ENF-SEC-001 à 004, ENF-MNT-001 à 005, CTR-* ; plan accéléré §5 |
| Contrôleur | AG-09 (n'a écrit aucune ligne du socle) |
| Date du contrôle | 16/12/2026 (rejeu des preuves entre 13:00 et 13:10) |
| Références lues | `00-regles-communes.md` ; fiche T-005 ; `T-005-preuves.md` ; `T-005-revue-AG-10.md` ; CdCF `03-*` (10.0.3) ; `plan-accelere.md` §5 |
| Méthode | Rejeu de chaque étape de `run.sh` sur le dépôt ; copie complète du dépôt dans le dossier temporaire de session pour exécuter `run.sh` en entier, `rojo build` et des **mutations** (altérer le code et vérifier que les contrôles échouent) ; sondes Lune écrites par AG-09 (29 payloads forgés, flot de Remotes, Lifecycle, NaN) ; grep indépendant des Remotes et des nombres en dur. Rien n'a été écrit à la racine du dépôt (le `build/` de la racine n'est pas de mon fait) |
| Fichiers modifiés | Ce rapport uniquement (création). Livrables, fiche et CdCF non modifiés |
| Cible mouvante | T-008, T-009, T-011 et d'autres fiches modifient `src/` en parallèle. Les échecs dus à leurs fichiers sont consignés en section 5 et **ne comptent pas contre T-005** |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 15 (CT-01 à CT-12, CT-14, CT-15, CT-16) |
| Cas échoués | 1 (CT-13, mineur, détail en AN-02) |
| Cas non testés | 4 (CT-17 à CT-20 : exécution dans Studio, vérification de types Luau, mesure de performance, installation Rokit) |
| Anomalies ouvertes sur T-005 | 0 bloquante, 0 critique, 0 majeure, 4 mineures (AN-01 à AN-04) |
| Échecs de `run.sh` imputables à d'autres fiches | 4 étapes (voir section 5) |

**Verdict proposé à AG-00 : prêt pour validation.** Les 6 critères mesurables de la fiche sont satisfaits sur le périmètre de T-005. Au premier rejeu complet (13:03, état du dépôt sans modification tierce dans le périmètre) `run.sh` sort avec le code 0 et 98 tests Lune passent. Au dernier rejeu (13:09), `run.sh` sort avec le code 1, **uniquement** à cause de fichiers d'autres fiches (section 5). Les 4 anomalies mineures sont de la documentation ou de la couverture de test, sans effet sur le comportement du socle.

## 2. Critères mesurables de la fiche T-005

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | `bash tools/check/run.sh` termine avec le code 0 | **PASSÉ sur le périmètre T-005** ; échec global actuel dû à des fichiers tiers | CT-01 : exit 0 à 13:03 (9 étapes OK, 98 tests). Exit 1 à 13:09, causes listées en §5. StyLua, Selene, `check_source` et tests du périmètre T-005 sont verts, sauf `FighterState` (cause T-009, §5) |
| 2 | `rojo build -o build/UB.rbxlx` produit un fichier | **PASSÉ** | CT-02 : `UB.rbxlx` de 149 687 octets (13:03) et 36 ModuleScripts comptés dans le fichier produit à 13:09, écrit dans le dossier temporaire |
| 3 | Tous les Remotes passent par `Net`, avec validation et débit ; test du rejet d'un payload invalide et d'un dépassement de débit | **PASSÉ** | CT-03 à CT-06 : aucun accès direct aux Remotes hors `src/shared/Net/` ; 29 payloads forgés tous traités comme attendu ; dépassement de débit refusé ; mutation « limite retirée » détectée |
| 4 | Aucun nombre d'équilibrage en dur hors `Config` (grep) | **PASSÉ** | CT-07, CT-08 : 0 occurrence dans le périmètre (grep indépendant et `check_source.py`) ; mutations `local _BAD = 14` et `rbxassetid://` détectées |
| 5 | `validate_assets.py` rejette une entrée de manifeste incomplète | **PASSÉ** | CT-09 : entrée sans `licence` rejetée (code 1) ; nom hors convention rejeté ; 19 tests Python OK |
| 6 | Architecture : contrat de chaque Remote prévu pour la vague A listé | **PASSÉ avec réserve (AN-01)** | CT-10 : les 12 Remotes client -> serveur et les 6 serveur -> client de la table §4 correspondent au code (noms, sens, débits). Le Remote `ProfileRequest` ajouté par T-008 n'y figure pas encore |

## 3. Cas de test et preuves

### 3.1 Plan et résultats

| ID | Objet | Exigence ou critère | Résultat |
|---|---|---|---|
| CT-01 | `run.sh` complet sur une copie du dépôt | Critère 1 | PASSÉ (13:03) ; échec tiers à 13:09 |
| CT-02 | `rojo build` vers le dossier temporaire | Critère 2 | PASSÉ |
| CT-03 | Aucun Remote créé, écouté ou émis hors `Net` | Critère 3 ; FON-CBT-006 | PASSÉ |
| CT-04 | Rejet des payloads forgés (types, bornes, NaN, infini, champs en trop, clés numériques, vecteur nul) | Critère 3 ; ENF-SEC-001/002 | PASSÉ |
| CT-05 | Dépassement de débit par Remote et plafond global ; forgeage d'un Remote serveur -> client | Critère 3 ; FON-ADM-002 | PASSÉ |
| CT-06 | Mutation : retrait de la limite d'un Remote | Critère 3 | PASSÉ (la mutation est détectée) |
| CT-07 | Nombres en dur : grep indépendant et mutation | Critère 4 ; RG-GEN-03 | PASSÉ |
| CT-08 | `rbxassetid` en dur : mutation | Critère 4 ; plan §5.2 | PASSÉ |
| CT-09 | Pipeline d'assets : manifeste incomplet, nom invalide, génération à jour | Critère 5 ; ENF-MNT-005 | PASSÉ |
| CT-10 | Contrats des Remotes de l'architecture contre `Remotes.luau` et `Config/Net.luau` | Critère 6 | PASSÉ (AN-01) |
| CT-11 | StyLua sur le périmètre T-005 | Plan §5.3 | PASSÉ |
| CT-12 | Selene sur le périmètre T-005 | Plan §5.3 | PASSÉ |
| CT-13 | Tests Lune du périmètre et robustesse de la suite (mutation du schéma) | Critère 3 | **ÉCHOUÉ (mineur)** : AN-02 |
| CT-14 | `FighterState` contre CdCF 10.0.3 (12 états, permissions, transitions) | FON-CBT-006 ; 10.0.3 | PASSÉ pour l'état livré par T-005 (voir §5 pour la régression T-009) |
| CT-15 | `Lifecycle` : Init avant Start, isolation des erreurs | Fiche T-005 §3 | PASSÉ (AN-03) |
| CT-16 | Outillage : binaires de `tools/bin/` contre les empreintes des preuves | Plan §5 ; E-15 | PASSÉ |
| CT-17 | Exécution dans Roblox Studio (dossier `UB_Remotes`, 18 Remotes, `require` par chaîne relative) | Preuves §5 | **NON TESTÉ** (Studio indisponible) |
| CT-18 | Vérification de types Luau (`--!strict`) | Architecture §2 | **NON TESTÉ** (luau-lsp absent du pipeline) |
| CT-19 | Performance (CPU, mémoire, réseau) | ENF-PERF-* | **NON TESTÉ** (aucune mesure en jeu) |
| CT-20 | Installation par `rokit install` à partir de `rokit.toml` | Fiche T-005 §4 | **NON TESTÉ** (Rokit absent, repli `tools/bin/`) |

### 3.2 CT-01 et CT-02 : `run.sh` et build

Copie complète du dépôt dans `…\scratchpad\repo2`, exécution de `bash tools/check/run.sh` (13:03) :

```
validate_assets : manifeste valide (9 entrée(s))          OK
gen_assets : Assets.luau déjà à jour                      OK
Ran 19 tests ... OK                                       OK (pipeline Python)
check_source : 38 fichier(s) Luau conformes ...           OK
StyLua --check                                            OK
Selene : 0 errors, 0 warnings, 0 parse errors             OK
Tests : 98 réussi(s), 0 échec(s)                          OK
Built project to UB.rbxlx                                 OK
run.sh : toutes les vérifications passent   exit=0
```

Au dernier rejeu (13:09, copie `repo4`), mêmes étapes : `exit=1`, étapes en échec : `check_source` (`ToastController.luau`), StyLua et Selene (`Combat/Geometry.luau`, erreur d'analyse `?`), Tests Lune (1 échec, `FighterState`). Détail et attribution en §5. `rojo build` passe dans les deux cas.

Remarque : à 13:03 le manifeste compte 9 entrées (meshes de T-013), alors que la fiche T-005 prévoyait 1 placeholder. Cela vient de T-013 et n'invalide pas le critère 5 (le schéma est le même).

### 3.3 CT-03 à CT-06 : réseau (critère 3)

- **CT-03.** `grep -rnE "RemoteEvent|RemoteFunction|FireServer|FireClient|FireAllClients|OnServerEvent|OnClientEvent|InvokeServer|BindableEvent" src` hors `src/shared/Net/` : **aucune ligne**. Les services existants (`ProfileService`, `ProfileController`) passent par `NetServer` et `NetClient`. Aucune `RemoteFunction`.
- **CT-04.** Sonde `probe.luau` : 29 appels à `Guard.check`. Résultats (extrait) :

| Cas | Résultat |
|---|---|
| M1 valide, Dash valide, `AbilityCast` slot 4 | accepté |
| `aim` nul, `aim` NaN, `aim` infini, `aim` de norme 5 | `invalid_payload` (`payload.aim`) |
| `step` 0, 1,5, NaN, chaîne | `invalid_payload` (`payload.step`) |
| payload `nil`, payload chaîne, 0 argument | `invalid_payload` / `arg_count` |
| champ en trop (`dmg`), clé numérique, `seq` négatif ou 1e12 | `invalid_payload` |
| Remote inconnu ; envoi client sur `CombatEvent` | `unknown_remote` ; `wrong_direction` |
| `Dash.kind` hors énumération, `target` table, slot 5, `point` 1e9, `fighterId` de 65 caractères, clé de réglage inconnue, `value` table, 5 arguments admin | `invalid_payload` |

- **CT-05.** 10 envois de `CombatHeavy` à t = 0 (capacité 2) : 2 acceptés, 8 refusés. 30 envois de `SettingsUpdate` à t = 0 (capacité 10) : 10 acceptés. 40 envois forgés sur `ProfileSync` (ToClient) : 19 `global_rate/penalty`, 20 `wrong_direction`, 1 `global_rate/rate` : le plafond global borne bien les envois forgés (correction S-03 d'AG-10 vérifiée).
- **CT-06.** Mutation sur la copie : suppression de la ligne `CombatM1` de `Config/Net.luau`. Résultat : `Net: Remote sans limite de débit (Config.Net.RateLimits) : CombatM1` (assertion de `Guard.new`), tests `ClientThrottle` en échec, code de sortie 1. Le démarrage est donc refusé pour un Remote sans limite.

### 3.4 CT-07 et CT-08 : nombres et `rbxassetid` en dur (critère 4)

- **Grep indépendant** (expressions régulières distinctes de `check_source.py`, fichiers `.luau` de `src/` hors `Config/` et `Assets.luau`, hors commentaires) : sur le périmètre T-005, les seules lignes retournées sont des chaînes de texte (`< 900 octets` dans une `doc`). `check_source.py` ne signale rien dans `Net/`, `Config/`, `Assets.luau`, `FighterState`, `Lifecycle`, `Main.server`, `Main.client`.
- **Mutations** : `local _BAD = 14` ajouté à `Lifecycle.luau` -> `Lifecycle.luau:59 : nombre en dur '14'`, code 1. `local _A = "rbxassetid://123"` ajouté à `Main.server.luau` -> `rbxassetid en dur (utiliser Shared.Assets)`, code 1. Fichiers restaurés (copie de session).
- Les 24 problèmes que `check_source.py` signale **maintenant** sont dans `src/client/Controllers/UI/` (`Kit`, `Layout`, `ToastController`) : fiche UI, hors T-005.

### 3.5 CT-09 : pipeline d'assets (critère 5)

- Entrée dont le champ `licence` est supprimé : `assets[9] : champs manquants : licence`, code 1.
- Identifiant `mon asset` : `nom hors convention UB_<Type>_<Nom>_<Variante>`, code 1.
- Entrées `UB_VFX_…` et `UB_SFX_…` : `<Type> inconnu 'VFX'` et `'SFX'` (voir T-006, AN-01 de ce lot).
- `gen_assets.py --check` : code 0 (Assets.luau à jour). Les 19 tests Python passent.

### 3.6 CT-10 : contrats des Remotes (critère 6)

Comparaison ligne à ligne de la table §4 de l'architecture avec `Remotes.luau` et `Config/Net.luau` : 12 Remotes ToServer (noms, schémas, débits rafale/recharge : 5/4, 2/1, 8/6, 6/12, 4/3, 2/1, 3/3, 2/1, 3/2, 2/1, 10/5, 5/2) et 6 ToClient identiques. `FighterSelect` : chaîne ≤ 32 (`Fighters.IdMaxLength = 32`) ; `MatchClientReady`, `MvpSkip` : chaîne ≤ 64 (`IdMaxLength = 64`) ; `AbilityCast` slot 1..4 (`AbilitySlots = 4`) : tout concorde.

### 3.7 CT-11, CT-12 : StyLua et Selene

Sur la liste explicite des fichiers du périmètre (`src/shared/Net`, `Config/*`, `Assets.luau`, `FighterState`, `Lifecycle`, `Main.server`, `Main.client`, `tests/` du socle) : `stylua --check` code 0 ; `selene` 0 erreur, 0 avertissement, 0 erreur d'analyse. Sur `src tests` entier, les échecs viennent de `Profile/*`, `Strings/Table.luau`, `tests/ProfileSessions.spec.luau` (premier rejeu), puis `Combat/Geometry.luau` (dernier rejeu) : hors T-005.

### 3.8 CT-13 : tests Lune et mutation du schéma (AN-02)

Suites du périmètre (premier rejeu) : ClientThrottle 6, Config 5, FighterState 5, Guard 12, Lifecycle 3, RateLimiter 8, Remotes 3, Schema 13, soit 55 tests, ce qui retrouve le décompte de la revue AG-10. Tous passent à 13:03.

Mutation `isFiniteNumber` : `return type(v) == "number"` (NaN et infini acceptés). **La suite reste verte (98 tests, 0 échec).** Sonde ciblée sur `AdminCommand.args` (nombre non borné) : le mutant accepte `{math.huge}` et `{0/0}` ; le code original les refuse (`invalid_payload payload.args[1]`). Le code livré est correct, mais aucun test ne protège ce garde-fou pour un nombre sans bornes.

### 3.9 CT-14 : `FighterState` contre le CdCF 10.0.3

12 états et 8 actions. Permissions comparées au tableau du CdCF : Neutre, Attaque (démarrage/actif et récupération), Blocage, Dash, Stun, Ragdoll, Relevé, Cinématique, Emote, Apparition, Mort, conformes (conditions `buffer`, `chain`, `cancelRecovery`, `awakeningFull`, `guardSpeed`). Transitions du diagramme 10.0.3 toutes présentes (la mort est autorisée depuis plus d'états que le diagramme, sans conséquence). Dans la version livrée par T-005, `Ragdoll -> Neutral` est refusé (relevé obligatoire).

### 3.10 CT-15 : `Lifecycle`

Sonde : trois modules, dont un `Init` en erreur (C) et un `Start` en erreur (B). Résultat : `init A,B`, `started A,B`, `failed C,B`. Les erreurs sont isolées et journalisées, A démarre. Le module B apparaît à la fois dans `started` et `failed`, ce qui fausse le message `[UB] serveur : N service(s) démarré(s), M échec(s)` (AN-03).

### 3.11 CT-16 : outillage

Empreintes SHA-256 de `tools/bin/` (lune, rojo, selene, stylua) identiques à celles de `T-005-preuves.md` §1 (4 sur 4). Versions : StyLua 2.7.0, Selene 0.33.0, Lune 0.11.2, Rojo 7.7.1, comme `rokit.toml`.

## 4. Anomalies et observations (périmètre T-005)

| ID | Gravité | Constat | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | mineur | `architecture-v1.md` n'a pas reçu les modifications demandées par AG-10 (« à répercuter », revue §4) ni la mise à jour des fiches parallèles | §4 : `aim` borné à [0,99 ; 1,01], ordre du Guard (connu -> débit global -> sens -> débit du Remote -> arguments -> schéma), limiteur client `ClientThrottle`, `NetClient.fire -> boolean`, `NetUnscoredDetails`. §6 : `game.JobId` vaut `""` en Studio. §1.4 et §6 se contredisent sur la panne DataStore (S-17). Table des Remotes : `ProfileRequest` (T-008) | §4 dit encore « norme ≤ 1,01 » ; aucune occurrence de `ClientThrottle`, `NetUnscoredDetails`, `0,99` ; §6 écrit « GUID en Studio » ; §1.4 « une panne DataStore n'empêche pas de jouer » face à E1 (expulsion après 3 échecs) ; 12 Remotes ToServer documentés pour 13 dans le code | `grep` sur le document ; `Remotes.luau` l. 137 |
| AN-02 | mineur | Trou de couverture : aucun test ne vérifie que `Schema.number` sans bornes refuse NaN et infini | Une suite qui échoue si `isFiniteNumber` est affaibli | Mutant « NaN et infini acceptés » : 98 tests verts. Le code actuel est correct | CT-13, sonde `nan.luau` (mutant : `{inf}` et `{NaN}` acceptés) |
| AN-03 | mineur | `Lifecycle.run` compte un module dont `Start` échoue à la fois dans `started` et dans `failed` | `started` ne contient que les modules démarrés sans erreur, ou le journal l'explique | Message de démarrage trompeur (`1 démarré(s), 1 échec(s)` pour un seul module) | CT-15, sonde `l.luau` |
| AN-04 | mineur | `T-005-preuves.md` décrit un état figé (20 fichiers contrôlés, 45 tests, 17 ModuleScripts, 18 Remotes, 1 entrée de manifeste) | Preuves rejouables à l'état d'intégration | Au rejeu : 38 fichiers au contrôle `check_source`, 98 puis 183 tests, 36 ModuleScripts, 13 Remotes ToServer, 9 entrées de manifeste. Normal en vague parallèle, mais à rafraîchir par AG-15 à l'intégration | CT-01, CT-02 |
| OBS-01 | information | Recommandations d'AG-10 encore ouvertes, hors code du socle : S-04 (contrôles métier de `CombatHitClaim`), S-05 (rafraîchissement du verrou), S-06 à S-10, S-11 (`Config/Security` répliquée aux clients dans `ReplicatedStorage`), S-12 à S-17 | Les reporter sur les fiches Combat, Dash, Sauvegarde, Boutique, ADM | Non vérifiable ici (pas de code correspondant) ; non comptées comme anomalies de T-005 | `T-005-revue-AG-10.md` |
| OBS-02 | information | `Config/Combat.luau` et `Config/Dash.luau` ont été réécrits par T-009 ; ils créent des alias après coup (`Root.Types`, `M1.Stun`, `Root.MaxHealth`) par conversion `:: any` | Aucun effet sur le critère 4 | Les tests `Config` du socle passent toujours ; les valeurs sont celles de `alpha-config.md` (voir T-006) | CT-13 |
| OBS-03 | information | Longueur de l'architecture : fiche « 4 pages maximum » | Mesure en pages | 124 lignes et environ 2 040 mots avec 3 grands tableaux : à la limite, non mesurable sans rendu. Aucun constat d'écart | `wc -w` |

Bugs ouverts sur T-005 : bloquant 0, critique 0, majeur 0, **mineur 4** (AN-01 à AN-04), information 3.

Corrections proposées pour AG-03 et AG-04 (non appliquées, hors périmètre AG-09) : AN-01 reporter les points d'AG-10 et ajouter `ProfileRequest` à la table §4 ; AN-02 ajouter un test `Schema.number()` sans bornes contre `0/0` et `math.huge`, avec un cas `AdminCommand` ; AN-03 retirer du tableau `started` un module dont `Start` a échoué, ou compter séparément.

## 5. Échecs hors T-005 relevés pendant le rejeu (ne comptent pas contre T-005)

| Étape de `run.sh` | Fichier | Fiche probable | Constat |
|---|---|---|---|
| StyLua (13:00 à 13:03) | `src/server/Services/Profile/ProfileService.luau`, `src/shared/Profile/Settings.luau`, `Sessions.luau`, `src/shared/Strings/Table.luau`, `tests/ProfileSessions.spec.luau` | T-008, T-007 | Formatage ; corrigé entre-temps (vert à 13:03) |
| Selene (13:00) | `src/shared/Profile/Template.luau:107` | T-008 | `if_same_then_else` ; corrigé entre-temps |
| StyLua et Selene (13:09) | `src/shared/Combat/Geometry.luau:70`, `Signal.luau:20` | T-009 | Erreur d'analyse sur `?`, avertissement `shadowing` |
| `check_source` (13:09) | `src/client/Controllers/UI/Kit.luau`, `Layout.luau`, `ToastController.luau` | UI (T-007 / T-012) | 24 nombres ou `rbxassetid` en dur |
| Tests Lune (13:09) | `src/shared/FighterState.luau` (modifié par T-009 à 13:05:55) contre `tests/FighterState.spec.luau` (T-005, inchangé) | T-009 | `FighterState > transitions du diagramme 10.0.3 : relevé obligatoire : attendu false, obtenu true`. T-009 autorise `Ragdoll -> Neutral` (libération anti-combo) et ajoute `Ragdoll` comme cible de plusieurs états. Cela contredit le diagramme 10.0.3 (`Ragdoll -> Relevé -> Neutre`) et le test du socle. Fichier du périmètre T-005 modifié par une autre fiche : arbitrage AG-15 (adapter le test avec décision écrite, ou revenir à la règle du CdCF). Cause de fond : voir T-006, AN-05 |

Avec ces exclusions, le périmètre T-005 est vert à tout moment du rejeu, sauf le test `FighterState` ci-dessus à partir de 13:05.

## 6. Limites du contrôle

- Aucun test dans Roblox Studio : CT-17 (création des 18 Remotes, `require("./Schema")` par chaîne relative), l'ordre d'initialisation réel et le comportement de `UnreliableRemoteEvent` ne sont **pas testés**. Le build Rojo prouve seulement que l'arbre se construit.
- `--!strict` est déclaré mais jamais vérifié par un outil de types (CT-18).
- Aucune mesure de performance (CT-19) : les affirmations d'ENF-PERF de la revue AG-10 sont des analyses statiques.
- `rokit install` n'a pas été exécuté (CT-20). La parité des versions et des empreintes avec `rokit.toml` est vérifiée, pas l'installation.
- Les recommandations de sécurité d'AG-10 (S-04 à S-17) portent sur du code à écrire : elles ne sont pas contrôlables ici.
- Le dépôt change pendant le contrôle (7 fichiers du périmètre ont été modifiés par d'autres fiches entre 13:00 et 13:09). Les chiffres de ce rapport sont datés ; AG-15 doit refaire un `run.sh` complet à l'intégration.

## 7. Verdict proposé

**Prêt pour validation** par AG-00 : les 6 critères mesurables de T-005 sont satisfaits, avec 4 anomalies mineures (documentation, couverture de test, comptage). Le statut ACCEPTÉ revient à AG-00. Avant l'intégration, AG-15 doit faire lever les échecs de la section 5 (dont l'arbitrage `FighterState`) pour que `run.sh` revienne au code 0. Aucune décision `[HYP]` n'a été tranchée par ce contrôle.

```
Agent : AG-09
Tâche : T-005 (exigences : FON-CBT-006, FON-PRG-001, FON-ADM-002, ENF-SEC-001 à 004, ENF-MNT-001 à 005 ; plan accéléré §5)
Fichiers modifiés : docs/03-Suivi/rapports/T-005-controle-AG-09.md (création)
Tests exécutés et résultat : 20 cas ; 15 passés, 1 échoué (mineur), 4 non testés (Studio, types Luau, performance, Rokit) ; run.sh complet exit 0 à 13:03 (98 tests), exit 1 à 13:09 pour des fichiers tiers ; 3 mutations détectées, 1 mutation non détectée (AN-02) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 4 mineures
Preuves : ce rapport (sections 3 à 5) ; sorties dans le dossier temporaire de session : run_sh.txt, run_sh4.txt, probe/probe.luau, probe/nan.luau, probe/l.luau
Statut proposé : prêt pour validation
Risques / points ouverts : AN-01 à AN-04 ; arbitrage FighterState (T-009 contre test T-005) ; essai Studio à faire par le propriétaire ; revue AG-10 S-04 à S-17 à reporter sur les fiches métier
Prochaine action : AG-00 décide ; AG-03 met à jour l'architecture (AN-01) ; AG-04 ajoute le test AN-02 ; AG-15 rejoue run.sh à l'intégration après arbitrage des échecs tiers
```

## 8. Recontrôle ciblé du 18/12/2026 (AG-09)

Périmètre : corrections AG-04 de `T-005-preuves.md` §6 (AN-01 à AN-04). Méthode : relecture du code et des tests, rejeu des commandes 6.2-b, c, d, e, f, mutations sur une copie hors dépôt (`…\scratchpad\mut`, avec `lune.exe`, `src/shared/{Net,Config,Lifecycle,Assets}`, `tests/lib`, `Schema.spec`, `Lifecycle.spec`). `run.sh` complet non lancé (dépôt partagé avec d'autres fiches). Aucun livrable modifié ; ce rapport est le seul fichier écrit.

| Anomalie | Vérification | Résultat |
|---|---|---|
| AN-01 | `architecture-v1.md` : ordre du Guard (§4), directions [0,99 ; 1,01], `ClientThrottle`, `NetClient.fire -> boolean`, détail `penalty` et `NetUnscoredDetails`, `game.JobId` vide en Studio (§6, repli GUID, conforme à `ProfileService.luau` l. 82-85), `ProfileRequest` (§3, §4 : 2 / 0,1 conforme à `Config/Net.luau` l. 23). Commande 6.2-f : aucune ligne `ABSENT` ; 13 Remotes ToServer et 6 ToClient dans le code, tous nommés dans §4 | **CORRIGÉ** (réserves de forme ci-dessous) |
| AN-02 | `tests/Schema.spec.luau` : 2 tests (`Schema.number()` sans bornes contre NaN, +inf, -inf, y compris dans une union ; `AdminCommand.args` avec `0/0`, `math.huge`, `-math.huge`, chemin `payload.args[1]`). `Schema.luau` inchangé (mtime du 15/12) | **CORRIGÉ** |
| AN-03 | `Lifecycle.luau` : inscription dans `started` avant `Start`, retrait sur échec, y compris différé ; API et type `Report` inchangés. 2 tests de régression (échec immédiat, échec après attente avec `spawn` différé) ; `started` et `failed` disjoints, 1 seule ligne de journal | **CORRIGÉ** |
| AN-04 | `T-005-preuves.md` : §3 marqué instantané daté, §5 sans nombre figé, commandes de rejeu 6.2 à conditions (code de sortie, absence de ligne) | **CORRIGÉ** |

### 8.1 Mutations (copie hors dépôt)

| Mutation | Attendu | Obtenu |
|---|---|---|
| Copie non mutée (Schema + Lifecycle) | verte | 20 réussis, 0 échec, code 0 |
| `isFiniteNumber` -> `return type(v) == "number"` | échec | 18 réussis, **2 échecs** (les 2 tests AN-02, `NaN : attendu false, obtenu true`), code 1 |
| `Lifecycle.luau` : retrait du bloc `table.find`/`table.remove` | échec | 18 réussis, **2 échecs** (les 2 tests AN-03, `attendu BService, obtenu AService,BService`), code 1 |
| Fichiers restaurés | verte | 20 réussis, 0 échec |

Les deux mutations sont désormais détectées : la mutation non détectée du premier contrôle (AN-02) l'est maintenant.

### 8.2 Rejeu sur le dépôt (18/12/2026)

- StyLua `--check` sur la liste 6.2-b : code 0. Selene : 0 erreur, 0 avertissement, 0 erreur d'analyse.
- `lune run tests/run.luau` : **369 réussis, 0 échec**, code 0 ; les 4 lignes `AG-09 AN-02/03` sont `ok`. Le test `FighterState` qui échouait le 16/12 (section 5) passe : l'arbitrage a eu lieu entre-temps.
- `check_source.py` : 93 fichiers conformes, code 0 ; aucune ligne hors `Net` pour les accès directs aux Remotes (grep vide).

### 8.3 Fidélité de `architecture-v1.md` à `T-005-revue-AG-10.md`

Les 5 points « à répercuter » de la revue §4 sont reportés avec le même contenu (S-01, S-02, S-03, S-17 pour `JobId`). Les contenus des recommandations non demandées (S-05 à S-16, contrôles métier de S-04) ne sont pas recopiés, ce qui est conforme (elles restent sur leurs fiches). Aucune décision nouvelle : S-17 (panne DataStore, §1.4 contre §6/E1) est inscrit en point ouvert à trancher par AG-03/AG-00 avec la proposition d'AG-10 présentée comme proposition ; S-04 (regroupement des hit claims) est inscrit en point ouvert.

Réserves, toutes mineures, de rédaction uniquement :

| ID | Gravité | Constat | Proposition |
|---|---|---|---|
| AN-05 | mineur | §7, dernière ligne : « Proposition non retenue à ce jour ». La revue dit « s'il est retenu » : aucune décision n'a été prise. « Non retenue » se lit comme un refus, ce qui équivaut à une décision, alors que le propriétaire de la décision est AG-00 / AG-03 | Reformuler en « Proposition AG-10 non tranchée ; contrat actuel inchangé » |
| AN-06 | mineur | §4, limiteur client : « le contrôleur annule alors son retour local » et §4 « le client annule sur `IntentResult` » : cette annulation par le contrôleur est un comportement attendu des contrôleurs, absent de la revue ; ce n'est pas du code vérifié par les tests du socle | À formuler comme obligation pour les contrôleurs, ou à supprimer. Sans effet sur le comportement du socle |
| OBS-04 | information | §6 écrit toujours « Chaque sauvegarde rafraîchit `ts` » et « autosave … si modifié », en tension avec S-05 (verrou non rafraîchi). C'est une recommandation « fiche Sauvegarde » que la revue ne demandait pas de répercuter ici | Rien à faire pour T-005 ; à suivre par la fiche Sauvegarde |

### 8.4 Limites du recontrôle

CT-17 à CT-20 restent NON TESTÉS (Studio, types Luau, performance, Rokit). `run.sh` complet et `rojo build` non rejoués ici (consigne : dépôt partagé) ; à rejouer par AG-15 (6.2-a et 6.2-g). Les 369 tests incluent ceux d'autres fiches.

### 8.5 Bilan et verdict

AN-01 à AN-04 : **corrigées et vérifiées**. Nouvelles anomalies : 0 bloquante, 0 critique, 0 majeure, 2 mineures (AN-05, AN-06, rédaction). **Verdict proposé : prêt pour validation** (T-005 reste sans anomalie fonctionnelle ouverte). Le statut ACCEPTÉ revient à AG-00 ; AN-05 et AN-06 peuvent être corrigées par AG-03 sans bloquer.

```
Agent : AG-09
Tâche : T-005 (recontrôle ciblé, AN-01 à AN-04)
Fichiers modifiés : docs/03-Suivi/rapports/T-005-controle-AG-09.md (section 8 ajoutée)
Tests exécutés et résultat : 2 mutations détectées (2 échecs chacune) ; copie saine verte (20) ; dépôt : Lune 369 réussis, 0 échec ; StyLua code 0 ; Selene 0/0/0 ; check_source conforme ; commandes 6.2-c, d, e, f rejouées
Preuves : section 8 de ce rapport ; copie de mutation dans le dossier temporaire de session
Statut proposé : prêt pour validation
Risques / points ouverts : AN-05, AN-06 (rédaction) ; S-17 et S-04 toujours ouverts (non tranchés, conforme) ; CT-17 à CT-20 NON TESTÉS ; run.sh complet à rejouer par AG-15
Prochaine action : AG-00 décide ; AG-03 reformule §7 (AN-05) ; AG-15 rejoue 6.2-a et 6.2-g à l'intégration
```
