# T-005 — Preuves (architecture et socle technique)

| Champ | Valeur |
|---|---|
| Agent | AG-03 (et AG-04 pour le code du socle) |
| Date | 15/12/2026 |
| Branche | `dev` (aucun commit : intégration par AG-15) |
| Statut proposé | prêt pour validation (AG-00), après contrôle AG-09 et revue réseau AG-10 |

## 1. Outillage

Rokit n'était pas installé sur la machine (`rokit` introuvable dans le PATH, `%USERPROFILE%\.rokit\bin` et `Program Files` absents). Repli prévu par la fiche : binaires officiels des releases GitHub (dernières versions stables au 15/12/2026) extraits dans `tools/bin/` (ignoré par Git). `rokit.toml` déclare les mêmes versions pour une future installation par `rokit install`.

| Outil | Version | Source | SHA-256 du binaire Windows x86_64 |
|---|---|---|---|
| Rojo | 7.7.1 | github.com/rojo-rbx/rojo/releases | `e73e956676b8b27ff43f2c5d80e040121e49c2f9e8cc69fd65123799473cf6d3` |
| StyLua | 2.7.0 | github.com/JohnnyMorganz/StyLua/releases | `63fdde17f1f1d8bf15787d3b428087777def5d26c6389518451bcfc37655d102` |
| Selene | 0.33.0 | github.com/Kampfkarren/selene/releases | `1edbb9a557508fc609e7b7a639ac5ba3cd28878ca82e134133e7bf1e4a1a49f4` |
| Lune | 0.11.2 | github.com/lune-org/lune/releases | `78e4ad166e37f7997954403b0f84e521fa8bc2f20c3823e5f4c2ba67ce942a18` |

## 2. Critères de la fiche

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | `bash tools/check/run.sh` termine avec le code 0 | Satisfait | §3 (`exit=0`) |
| 2 | `rojo build -o build/UB.rbxlx` produit un fichier | Satisfait : `build/UB.rbxlx`, 48 971 octets ; arbre vérifié (17 ModuleScripts, 1 Script, 1 LocalScript, dossiers des blocs) | §3, étape « Rojo build » |
| 3 | Tous les Remotes passent par `Net` avec validation et débit ; test du rejet d'un payload invalide et d'un dépassement de débit | Satisfait : `Guard.new` refuse de démarrer si un Remote ToServer n'a pas de schéma ou de limite ; tests `Guard > rejette un payload invalide…`, `Guard > rejette le dépassement de débit…`, `Guard > rejette le flot global…`, `Remotes > chaque Remote ToServer a un schéma… et une limite de débit` | §3, suites Guard, Remotes, RateLimiter, Schema |
| 4 | Aucun nombre d'équilibrage en dur hors `Config` (grep) | Satisfait : `tools/check/check_source.py` (tout littéral autre que 0 et 1 hors `src/shared/Config/`, commentaires et chaînes exclus) ; `grep -rn rbxassetid src` hors `Assets.luau` : aucune ligne | §3 et §4 |
| 5 | `validate_assets.py` rejette une entrée de manifeste incomplète (test) | Satisfait : `test_entree_incomplete_rejetee` et 13 autres cas (nom, type, mesures, texture > 1024 px y compris taille réelle du PNG, triangles, échelle, audio, placeholder, budget fal) | §3, « Tests du pipeline (Python) » : 19 tests OK |
| 6 | Architecture : contrat de chaque Remote de la vague A listé | Satisfait : `docs/04-Architecture/architecture-v1.md` §4 (12 Remotes client -> serveur, 6 serveur -> client) | Document |

## 3. Sortie complète de `bash tools/check/run.sh`

> Instantané daté du 15/12/2026 (état du socle seul). Les comptages ci-dessous (fichiers, tests, ModuleScripts, entrées de manifeste) évoluent avec les fiches parallèles : pour l'état courant, rejouer les commandes du §6.

```
== Outils
   stylua 2.7.0
   selene 0.33.0
   lune 0.11.2
   Rojo 7.7.1
   Python 3.13.9
== Validation du manifeste d'assets
validate_assets : manifeste valide (1 entrée(s))
   OK : Validation du manifeste d'assets
== Génération de src/shared/Assets.luau
gen_assets : Assets.luau déjà à jour
   OK : Génération de src/shared/Assets.luau
== Tests du pipeline (Python)
...................
----------------------------------------------------------------------
Ran 19 tests in 0.062s

OK
gen_assets : Assets.luau à jour
   OK : Tests du pipeline (Python)
== Sources : nombres en dur hors Config, rbxassetid en dur
check_source : 20 fichier(s) Luau conformes (aucun nombre en dur hors Config, aucun rbxassetid en dur)
   OK : Sources : nombres en dur hors Config, rbxassetid en dur
== StyLua --check
   OK : StyLua --check
== Selene
Results:
0 errors
0 warnings
0 parse errors
   OK : Selene
== Tests Lune
Config
  ok    Config > vrai combo : cadence M1 < stun M1 (10.4.1)
  ok    Config > CA-CBT-001-1 : le combo complet totalise 14 dégâts avec les valeurs initiales
  ok    Config > dash : seuils cohérents et trois types
  ok    Config > combattants : défaut actif, statistiques dans les bornes RG-CHR-05
  ok    Config > PVP, MVP, profil, sécurité : invariants
FighterState
  ok    FighterState > aucune action en Stun, Ragdoll, Relevé, Cinématique, Apparition, Mort (RG-DSH-01)
  ok    FighterState > pas d'attaque ni de dash en garde (RG-CBT-05)
  ok    FighterState > intouchable en Relevé, Cinématique, Apparition, Mort
  ok    FighterState > chaque état a une ligne complète et des transitions vers des états connus
  ok    FighterState > transitions du diagramme 10.0.3
Guard
  ok    Guard > accepte une intention valide
  ok    Guard > rejette un payload invalide avec le chemin du champ
  ok    Guard > rejette un mauvais nombre d'arguments
  ok    Guard > rejette le dépassement de débit d'un Remote
  ok    Guard > rejette le flot global (> 20 intentions/s) même réparti sur plusieurs Remotes
  ok    Guard > les payloads invalides consomment aussi le débit
  ok    Guard > rejette un Remote inconnu et un Remote serveur -> client
  ok    Guard > forget remet le joueur à zéro
  ok    Guard > refuse au démarrage un Remote ToServer sans limite de débit
Lifecycle
  ok    Lifecycle > Init de tous les modules avant tout Start
  ok    Lifecycle > une erreur d'Init est isolée et le module n'est pas démarré
  ok    Lifecycle > une erreur de Start est journalisée sans bloquer les autres
RateLimiter
  ok    RateLimiter > autorise la rafale puis refuse le dépassement
  ok    RateLimiter > recharge les jetons avec le temps
  ok    RateLimiter > ne dépasse jamais la capacité
  ok    RateLimiter > isole les joueurs
  ok    RateLimiter > applique la pénalité puis reprend
  ok    RateLimiter > plafond global : 20 intentions/s acceptées, la 21e refusée et 1 s d'ignorance
  ok    RateLimiter > forget libère l'état du joueur
  ok    RateLimiter > refuse une configuration invalide
Remotes
  ok    Remotes > chaque Remote ToServer a un schéma racine struct et une limite de débit
  ok    Remotes > aucune limite de débit orpheline
  ok    Remotes > classes et sens valides, noms uniques
Schema
  ok    Schema > accepte un payload valide
  ok    Schema > refuse un champ manquant
  ok    Schema > refuse un mauvais type
  ok    Schema > refuse un champ en trop
  ok    Schema > refuse les clés non textuelles
  ok    Schema > refuse hors bornes, non entier, NaN et infini
  ok    Schema > refuse un vecteur trop long ou non fini
  ok    Schema > borne les coordonnées d'une position
  ok    Schema > refuse une chaîne trop longue
  ok    Schema > enum, union, array, none
  ok    Schema > instance : type et classe
  ok    Schema > refuse un type de spécification inconnu

Tests : 45 réussi(s), 0 échec(s)
   OK : Tests Lune
== Rojo build
Building project 'UniversalBattlegrounds'
Built project to UB.rbxlx
   OK : Rojo build

run.sh : toutes les vérifications passent
exit=0
```

## 4. Contrôles complémentaires

```
$ grep -rnE "rbxassetid" src | grep -v "src/shared/Assets.luau"
(aucune ligne ; code de sortie grep = 1)

$ python tools/check/check_source.py
check_source : 20 fichier(s) Luau conformes (aucun nombre en dur hors Config, aucun rbxassetid en dur)
```

Contrôle négatif (le contrôle détecte bien une faute) : une ligne `local _BAD = 14` ajoutée temporairement à `src/shared/Lifecycle.luau` fait échouer `run.sh` (code 1, message `src\shared\Lifecycle.luau:60 : nombre en dur '14'`) ; le fichier a été restauré. De même, un test Lune volontairement faux fait sortir `lune run tests/run.luau` avec le code 1 (test temporaire supprimé).

## 5. Limites de la preuve

- Aucun test dans Roblox Studio : les agents ne peuvent pas lancer Studio (CTR-EQP-02). À faire par le propriétaire : `rojo serve`, connexion du plugin, lancement « Start » à 2 joueurs ; attendu en sortie : `[UB] serveur : 0 service(s) démarré(s), 0 échec(s)` et `[UB] client : 0 contrôleur(s)…`, dossier `ReplicatedStorage.UB_Remotes` contenant un Remote par entrée de `Remotes.list` (nombre courant : commande 6.2-e).
- Point à confirmer dans Studio : `require` par chaîne relative (`require("./Schema")`) dans les modules partagés. Repli simple documenté (architecture §7).
- Pas de vérification de types Luau (luau-lsp / luau-analyze non installés) : `--!strict` est déclaré mais non contrôlé par le pipeline.

## 6. Corrections du 18/12/2026 (contrôle AG-09, AN-01 à AN-04)

Agent : AG-04. Source : `T-005-controle-AG-09.md` §4 et `T-005-revue-AG-10.md` §4.

### 6.1 Corrections

| Anomalie | Correction | Fichiers |
|---|---|---|
| AN-01 | Report dans l'architecture des points « à répercuter » d'AG-10 : ordre du Guard, directions bornées à [0,99 ; 1,01], `ClientThrottle` et `NetClient.fire -> boolean`, détail `penalty` et `NetUnscoredDetails`, `game.JobId` vide en Studio (repli GUID, tel que codé dans `ProfileService`), Remote `ProfileRequest` (T-008) dans §3 et §4. La contradiction §1.4 / §6 (S-17) et le regroupement des hit claims (S-04) sont inscrits en points ouverts (§7), **non tranchés** | `docs/04-Architecture/architecture-v1.md` |
| AN-02 | Tests `Schema > nombre sans bornes : refuse NaN et ±infini…` et `Schema > AdminCommand : args numériques NaN et ±infini refusés` | `tests/Schema.spec.luau` |
| AN-03 | `Lifecycle.run` : un module est inscrit dans `started` avant son `Start`, puis en est retiré s'il échoue (tout de suite ou après une attente) ; `started` et `failed` sont disjoints. API et type `Report` inchangés. Tests `Lifecycle > un Start en erreur n'est pas compté dans started` et `… échoue après une attente est retiré de started` | `src/shared/Lifecycle.luau`, `tests/Lifecycle.spec.luau` |
| AN-04 | §3 marqué comme instantané daté ; §5 sans nombre figé ; commandes de rejeu en 6.2 | ce fichier |

`src/shared/Net/Schema.luau` : non modifié (le code était correct, seule la couverture manquait).

### 6.2 Commandes de rejeu (depuis la racine du dépôt, Git Bash)

Les résultats attendus sont des conditions (code de sortie, absence de ligne), pas des comptages.

```
# a. Pipeline complet (à l'intégration, AG-15) : attendu « run.sh : toutes les vérifications passent », code 0
bash tools/check/run.sh; echo exit=$?

# b. Formatage et analyse du périmètre T-005 : attendu code 0, « 0 errors / 0 warnings / 0 parse errors »
P="src/shared/Net src/shared/Config/Combat.luau src/shared/Config/Dash.luau src/shared/Config/Fighters.luau src/shared/Config/Pvp.luau src/shared/Config/Mvp.luau src/shared/Config/Net.luau src/shared/Config/Profile.luau src/shared/Config/Security.luau src/shared/Assets.luau src/shared/FighterState.luau src/shared/Lifecycle.luau src/server/Main.server.luau src/client/Main.client.luau tests/Schema.spec.luau tests/Lifecycle.spec.luau tests/Guard.spec.luau tests/Remotes.spec.luau tests/RateLimiter.spec.luau tests/ClientThrottle.spec.luau tests/Config.spec.luau tests/FighterState.spec.luau"
tools/bin/stylua.exe --check $P; echo exit=$?
tools/bin/selene.exe $P

# c. Tests Lune (toutes suites) : attendu « 0 échec(s) », code 0 ; puis les tests des corrections : attendu 4 lignes « ok »
tools/bin/lune.exe run tests/run.luau > /tmp/lune.txt; echo exit=$?; grep -E "^Tests|ECHEC" /tmp/lune.txt
grep -E "AG-09 AN-0[23]" /tmp/lune.txt

# d. Nombres et rbxassetid en dur : attendu « conformes », code 0 ; grep : aucune ligne
python tools/check/check_source.py; echo exit=$?
grep -rn "rbxassetid" src | grep -v "src/shared/Assets.luau"

# e. Remotes : aucun accès direct hors Net (attendu : aucune ligne) ; nombre courant de Remotes par sens
grep -rnE "RemoteEvent|FireServer|FireClient|FireAllClients|OnServerEvent|OnClientEvent|InvokeServer" src | grep -v "src/shared/Net/"
grep -c 'direction = "ToServer"' src/shared/Net/Remotes.luau; grep -c 'direction = "ToClient"' src/shared/Net/Remotes.luau

# f. Architecture à jour des Remotes : chaque nom de Remotes.luau figure dans §4 (attendu : aucune ligne « ABSENT »)
for r in $(grep -oE 'name = "[A-Za-z]+"' src/shared/Net/Remotes.luau | cut -d'"' -f2); do grep -q "\`$r\`" docs/04-Architecture/architecture-v1.md || echo "ABSENT $r"; done

# g. Build Rojo : attendu « Built project », fichier non vide
tools/bin/rojo.exe build default.project.json -o build/UB.rbxlx && ls -l build/UB.rbxlx
```

### 6.3 Mutations (copie du dépôt hors de la racine, jamais dans le dépôt)

| Mutation | Attendu | Obtenu le 18/12/2026 |
|---|---|---|
| `Schema.luau`, `isFiniteNumber` réduit à `return type(v) == "number"` | suite en échec | 2 échecs (les 2 tests AN-02 : `NaN : attendu false, obtenu true`), code 1 |
| `Lifecycle.luau`, retrait du bloc qui ôte le module de `started` | suite en échec | 2 échecs (les 2 tests AN-03 : `attendu BService, obtenu AService,BService`), code 1 |
| Code livré, sans mutation | suite verte | 0 échec, code 0 |

Procédure : copier `src/shared` et `tests/lib`, `tests/Schema.spec.luau`, `tests/Lifecycle.spec.luau` dans un dossier temporaire, appliquer la mutation, lancer un lanceur limité à ces deux suites.

### 6.4 Résultats du 18/12/2026 (AG-04)

- Hors périmètre, relevé pendant le rejeu : `src/shared/Config/UI.luau` (fiche UI, en cours) échoue à StyLua et à Selene (`duplicate_keys` : `Training`). Non corrigé ici ; d'où la liste explicite des fichiers `Config/*` du socle dans la commande 6.2-b.
- StyLua `--check` et Selene sur `src/shared/Net/Schema.luau`, `src/shared/Lifecycle.luau`, `tests/Schema.spec.luau`, `tests/Lifecycle.spec.luau` : code 0 ; 0 erreur, 0 avertissement.
- Tests Lune du socle (Schema, Lifecycle, Guard, Remotes, RateLimiter, ClientThrottle) : 0 échec. Suite complète `lune run tests/run.luau` à la même heure : 0 échec.
- `check_source.py` : conforme.
- `run.sh` complet non lancé par AG-04 (fiches parallèles en cours, consigne AG-00) : à rejouer par AG-15 (commande 6.2-a).
