# T-018 — Preuves d'AG-04 : buffer M1 à l'exécution, filtre M1 du client, anti-spam de parade

| Champ | Valeur |
|---|---|
| Tâche | T-018 (FON-CBT-001, FON-CBT-004, FON-ADM-002 mesure seulement, IC-11, HYP-T006-02) |
| Agent | AG-04 |
| Date | 25/12/2026 (reprise de la passe du 22/12/2026, interrompue avant la fin) |
| Base | `d97cf4b` (copie de travail séparée, rien n'est commité ; intégration par AG-15) |
| Statut proposé | prêt pour validation (contrôle AG-09, revue AG-10, décision AG-00 sur l'écart du §4) |

## 1. Vérification complète (critère 1)

`bash tools/check/run.sh` le 25/12/2026, code de sortie 0 :

```
== Validation du manifeste d'assets            OK
== Génération de src/shared/Assets.luau        OK
== Tests du pipeline (Python)                  OK
== Sources : nombres en dur hors Config...     OK   (critère 9)
== StyLua --check                              OK
== Selene                                      OK   (0 erreur, 0 avertissement)
== Tests Lune                                  Tests : 529 réussi(s), 0 échec(s)
== Rojo build                                  OK
run.sh : toutes les vérifications passent
```

Outils : StyLua 2.7.0, Selene 0.33.0, Lune 0.11.2, Rojo 7.7.1, Python 3.13.9. Avant la reprise, trois étapes échouaient (StyLua, Selene, Lune 517 / 1).

## 2. Fichiers modifiés (tous dans la liste autorisée de la fiche)

| Fichier | Contenu |
|---|---|
| `src/shared/Combat/Fighter.luau` | `tryM1` (contrat en 6 points, motif `cadenceRefusal`, `m1.lastPressAt`), `_startM1` (fin nominale `nominalRecoveryEnd`, début nominal), `finishAttack` (exécution d'un appui mémorisé soumise à EndLag **et** à `ServerMinInterval` ; abandon silencieux sinon), `countGuardPress` et `setBlock` (IC-11), `Fighter.reset` (`guardPresses`, `m1.lastPressAt`). `ChainWindow` inchangé (fin réelle, `m1.lastRecoveryEnd`) |
| `src/shared/Config/Combat.luau` | `Parry.AntiSpamMaxPresses = 3`, `Parry.AntiSpamPressWindow = 1.0` (`[EQ-proposé IC-11]`, texte du bloc `Parry` d'`alpha-config.md` sans « non appliquée ») ; clé technique `Tech.M1GateMargin = 0.001` (voir §10) |
| `src/client/Controllers/Combat/M1Gate.luau` (nouveau) | Filtre M1 local, module pur testé sous Lune |
| `src/client/Controllers/Combat/CombatController.luau` | `onM1` délègue à `M1Gate` ; coup mémorisé animé à la fin nominale (Heartbeat) ; `IntentResult`, `AttackStarted`, `Impact` et attribut d'état transmis à `M1Gate`. API publique et abonnement à `Actions` inchangés ; aucun fichier de `src/client/Input/**` modifié |
| `tests/CombatFighter.spec.luau` | 1 test réécrit (prévu par la fiche), 6 tests ajoutés |
| `tests/CombatSession.spec.luau` | 1 test réécrit (non prévu par la fiche, voir §6), 5 tests ajoutés, 1 `require` redondant retiré |
| `tests/CombatM1Gate.spec.luau` (nouveau) | 10 tests |
| `docs/03-Suivi/rapports/T-018-preuves.md` | ce fichier |

`Session.luau`, `src/client/Input/**`, `src/server/**` et les fichiers de T-010 ne sont pas modifiés.

## 3. Échec trouvé à la reprise : le test était faux, pas le code

Échec : `CombatSession > TA-CBT-001-5 (V-02) : appui mémorisé puis coup reçu, dash ou début de round`, assertion « dash accepté pendant la récupération du M1 (IC-08) ». Ce test avait été écrit par la passe du 22/12/2026 ; ce n'est pas un test existant.

Cause, établie par une trace : dans l'assistant `queuedThenCut`, le coup 1 de A touche B (placé devant A, même match) à 0,10 s. Le hit-stop de 0,05 s prolonge la phase active jusqu'à 0,25 s. À l'instant de coupure choisi (`Startup + Active + DT` = 0,2167 s), A est donc encore en `AttackActive`, et `DashRules.canDash` refuse le dash avec `state`. C'est conforme à IC-08 (§2.3 : dash accepté seulement pendant la `Recovery` d'un M1). Le code est juste.

Correction du test, sans retrait d'assertion : la coupure se fait à `a.attack.activeEnd + DT`, donc pendant la récupération réelle. Une précondition vérifie l'état `AttackRecovery` et la présence de l'appui mémorisé. Les cas sont rangés dans une liste ordonnée : avant, une table indexée par nom rendait l'ordre d'exécution indéterminé, et le premier `assert` en échec masquait les cas suivants. Les trois cas (coup reçu, dash, début de round) passent.

## 4. Écart à la fiche, à valider par AG-00 (revue AG-10) : appui mémorisé déjà envoyé quand le serveur refuse le coup en cours

**Fiche, §2 :** « l'appui mémorisé localement est abandonné […] si le serveur annule le coup en cours (`cancelCurrent`), comme V-02 ».

**Constat (simulation du critère 7, latence constante de 0,15 s, mannequin) :** après un combo qui touche, l'EndLag du serveur part de la fin **réelle** du 4ᵉ coup (hit-stop compris), celui du client de sa fin nominale. Le premier appui du client est donc refusé `endlag`, ce que la fiche prévoit (risques). Trace :

```
2.500 CLIENT appui -> ENVOI step=1 (immédiat, seq 5)
2.650 SERVEUR seq 5 -> refus endlag (Neutre)
2.700 CLIENT appui -> ENVOI step=2 mémorisé (seq 6 ; le client croit le coup 5 en cours)
2.800 CLIENT refus de seq 5 reçu -> cancelCurrent : l'appui seq 6 est abandonné localement
2.850 SERVEUR seq 6 reçu en Neutre -> le coup DÉMARRE (le serveur n'a jamais eu de coup 5)
2.900 CLIENT appui -> ENVOI immédiat (seq 7) ; le client est décalé d'un coup
3.250 SERVEUR seq 8 -> refus m1_interval (+2 points)
```

Appliquer la fiche à la lettre fait échouer le critère 7 : 2 refus `m1_interval` et 4 points en 10 s pour un client honnête, soit 24 points par minute (§9).

**Correction retenue (dans `M1Gate`, règle serveur inchangée) :** quand le serveur refuse le coup local **en cours** alors qu'un appui mémorisé a déjà été envoyé, cet appui devient le coup local en cours. Il est daté de son envoi, comme tout appui immédiat, et il est animé s'il est encore en cours ; la chaîne repart à 1. Raison : V-02 côté serveur n'efface un appui mémorisé que si le coup en cours du serveur est interrompu. Or le serveur n'a jamais démarré le coup refusé ; il reçoit donc l'appui suivant comme un appui immédiat (§3.1 règle 1). L'abandon reste appliqué dans les cas où le serveur coupe réellement son coup : coup reçu (`Impact`), état répliqué qui quitte l'attaque (stun, ragdoll, relevé, cinématique, mort, dash, garde). `cancelCurrent` n'appelle plus `M1Gate.cancel` ; c'est l'appelant qui le fait (coup reçu, refus de la lourde : chaîne remise à 1 comme avant T-018).

Effet mesuré : 0 point à latence constante, quel que soit le cas (le critère 7 passe) ; moins de faux points avec gigue (§9). Les tests « Coup en cours refusé (EndLag) avec un appui mémorisé déjà envoyé » et la mutation G06 (version littérale) le vérifient. **Décision demandée à AG-00** : accepter cette lecture, ou maintenir l'abandon littéral (le critère 7 serait alors à revoir). AG-02 pourra reporter la précision dans `alpha-gameplay.md` §2.3 si elle est retenue.

## 5. Critères de la fiche et tests correspondants

| # | Critère | Test(s) Lune | Résultat |
|---|---|---|---|
| 1 | `run.sh` code 0 | §1 | OK |
| 2 (a) | M1 à 0 puis 0,20 s : `queued`, 2ᵉ coup à 0,35 s (± 1 pas), jamais avant 0,30 s | `CombatFighter > TA-CBT-001-3 (a)` | OK |
| 2 (b) | M1 à 0 puis 0,10 s : `m1_interval`, +2 points | `CombatSession > TA-CBT-001-3 (b)` | OK |
| 2 (c) | 0,00 / 0,10 / 0,20 / 0,30 / 0,40 s : accepté, `m1_interval`, `queued`, `m1_interval`, `m1_interval` ; coups à 0,00 et 0,35 s ; 6 points | `CombatSession > TA-CBT-001-3 (c) (R-05)` ; côté client : `CombatM1Gate > TA-CBT-001-3 (c) côté client` (seuls 0,00 et 0,20 s sont envoyés) | OK |
| 3 | Appui de référence 0,00 / 0,16 / 0,47 s : accepté, `queued`, `busy`, 0 point. Appui mémorisé puis coup reçu, dash, 4ᵉ coup ou `reset` : aucun coup, refus ni point | `CombatSession > TA-CBT-001-5 : appui de référence…`, `… (V-02) : appui mémorisé puis coup reçu, dash ou début de round`, `… (V-02) : appui mémorisé pendant le 4e coup` ; complément : `§3.1 règle 1 : un appui refusé compte comme appui M1 précédent reçu` | OK |
| 4 | V-04 : coup 1 touché, M1 à 0,16 s mémorisé, 2ᵉ coup à 0,40 s ; M1 à 0,51 s mémorisé, 3ᵉ coup à la fin réelle du 2ᵉ | `CombatFighter > TA-CBT-001-6 (V-04)` | OK |
| 5 | Série (a) ; série (b) k = 0 à 9 (paré pour k ≤ 2, bloqué × 0,2 et non paré pour k ≥ 3), impact à 1,96 s bloqué ; témoin | Série (a) : test existant `CombatFighter > CA-CBT-004-1 : marteler Garde (> 3 fois/s)` (T-009). Série (b) : `CA-CBT-004-1 série (b) et TA-CBT-004-4` et `… série (b), témoin` (`AntiSpamMaxPresses` porté à `math.huge`, puis restauré et vérifié) | OK |
| 6 (a) à (e) | V-01 et définition de l'appui | `TA-CBT-004-5 (V-01)` pour (a) et (b) ; `IC-11 : définition et datation de l'appui de garde ; début de round` pour (c), (d), (e), plus (f) : appui daté à son arrivée et non à `blockStart` (latence 0,10 s) | OK |
| 7 | Client honnête, appuis toutes les 0,1 s pendant 10 s, latence 0 / 0,15 / 0,3 s, dans le vide puis sur un mannequin : 0 refus `m1_interval` ou `busy`, 0 point ; mesure avec gigue | `CombatM1Gate > Critère 7 (V-03) : client honnête…` et `… mesure sans seuil avec gigue…` | OK (après la correction du §4) ; mesure au §9 |
| 8 | Aucun test affaibli ; tests de T-009 et T-010 passés | §6 | OK, avec un écart signalé (§6) |
| 9 | Aucune valeur `[EQ]` en dur | `check_source.py` OK. `M1Gate` reçoit `Config.Combat` par `M1Gate.new` et lit `M1.Startup`, `Active`, `Recovery`, `InputBuffer`, `ServerMinInterval`, `EndLag`, `HitCount`, `ChainWindow`, `Tech.M1GateMargin`. Seule constante du module : `-math.huge` | OK |
| 10 | Revue ciblée AG-10 | à faire | NON TESTÉ |

## 6. Tests existants modifiés (critère 8)

**a) Prévu par la fiche : `tests/CombatFighter.spec.luau`, ancien l. 122 à 128.**

Avant :
```lua
t.test("TA-CBT-001-3 : deux M1 à 0,2 s d'intervalle : le second est refusé (suspicion)", function()
	local a = new("A")
	t.ok(Fighter.tryM1(a, 0, 1))
	local ok, reason = Fighter.tryM1(a, 0.2, 2)
	t.eq(ok, false)
	t.eq(reason, "m1_interval")
end)
```
Après : `TA-CBT-001-3 (a) : M1 à 0 puis à 0,20 s : mémorisé, 2e coup à 0,35 s, jamais avant 0,30 s`. Le test vérifie `true, "queued"`, l'absence de démarrage avant 0,30 s (à chaque pas), un début à 0,35 s, l'observation au pas suivant et `seq = 2`.

**b) Non prévu par la fiche : `tests/CombatSession.spec.luau`, ancien l. 106 à 118.** L'ancien test envoyait le second M1 à 0,2 s et attendait `m1_interval`. Avec HYP-T006-02, cet appui est mémorisé, donc le test ne pouvait que changer. Seule modification : `w.now = 0.2` devient `w.now = 0.10` (TA-CBT-001-3 (b) de la spec), et le titre change en conséquence. Les 6 assertions d'origine sont conservées (refus, `m1_interval`, un signal `Suspicion`, catégorie `IntentRefused`, points) ; une assertion est ajoutée (`IntentRefused = 2`, R-05). La fiche ne listait que le test de `CombatFighter` : écart signalé à AG-00 et AG-09.

**c) `tests/CombatSession.spec.luau`, test `TA-CBT-005-2`** : retrait de `local Fighter = require("../src/shared/Combat/Fighter")`, devenu redondant avec le `require` ajouté en tête de fichier. Selene le signalait comme masquage (`shadowing`) et échouait. Même module, aucune assertion touchée.

**Nombre de tests par suite** (base `d97cf4b`, extraite par `git archive` dans un dossier temporaire, puis après T-018) :

| Suite | Tâche | Base | Après | Échecs après |
|---|---|---|---|---|
| CombatFighter | T-009 | 34 | 40 | 0 |
| CombatSession | T-009 | 27 | 32 | 0 |
| CombatM1Gate | T-018 | 0 | 10 | 0 |
| CombatDamage | T-009, T-010 | 6 | 6 | 0 |
| CombatGeometry | T-009 | 7 | 7 | 0 |
| DashRules | T-009 | 16 | 16 | 0 |
| MatchConcurrent | T-009 | 3 | 3 | 0 |
| FighterKits | T-009, T-010 | 56 | 56 | 0 |
| FighterPins | T-010 | 6 | 6 | 0 |
| FighterRegistry | T-010 | 11 | 11 | 0 |
| FighterShapes | T-010 | 7 | 7 | 0 |
| **Toutes suites** | | 508 | 529 | 0 |

Dans l'extraction temporaire de la base, `Effects` échoue parce que seuls `src` et `tests` ont été extraits (fichier d'ajouts d'assets absent) : c'est un artefact de l'extraction, sans lien avec T-018. Dans la copie de travail, `Effects` passe.

## 7. Tests ajoutés (21)

`CombatFighter` (6) : TA-CBT-001-3 (a) (réécrit) ; TA-CBT-001-6 (V-04) ; `ServerMinInterval` vérifié au début du coup exécuté (frappe d'élan de 0,25 s : appui mémorisé abandonné, garantie AG-10 « jamais moins de 0,30 s entre deux débuts ») ; série (b) et TA-CBT-004-4 ; témoin de la série (b) ; TA-CBT-004-5 (V-01) ; IC-11 (c) (d) (e) (f).

`CombatSession` (5) : TA-CBT-001-3 (b) (réécrit) et (c) ; TA-CBT-001-5 appui de référence ; un appui refusé compte comme appui précédent ; V-02 coup reçu, dash, début de round ; V-02 4ᵉ coup.

`CombatM1Gate` (10) : envoi immédiat (état répliqué, EndLag, `ServerMinInterval`) ; fenêtre du buffer et appui unique ; bornes et `M1GateMargin` ; TA-CBT-001-3 (c) côté client ; 4ᵉ coup, EndLag et `ChainWindow` ; abandon silencieux (V-02) ; coup en cours refusé avec appui déjà envoyé (§4) ; numéro imposé par le serveur (I-3) ; critère 7 à latence constante ; mesure avec gigue.

## 8. Mutations

Banc : `C:/Users/smben/AppData/Local/Temp/claude/s/997204332665/scratchpad/t018/mutate.py`. Chaque mutation est appliquée à une copie de `src` et `tests` dans `…/scratchpad/t018/mut/<id>/`, jamais dans le dépôt. Les suites `CombatFighter`, `CombatSession` et `CombatM1Gate` (82 tests) sont ensuite rejouées. Résultat sur l'état final : **37 mutations détectées sur 38**.

| Id | Mutation | Verdict | Premier test en échec |
|---|---|---|---|
| S01 | `tryM1` : intervalle testé à l'arrivée (code d'avant T-018) | détectée (9) | TA-CBT-001-3 (a) |
| S02 | fenêtre du buffer comptée depuis la fin réelle | détectée (3) | TA-CBT-001-6 |
| S03 | `lastPressAt` jamais posé | détectée (3) | TA-CBT-001-3 (b) |
| S04 | seul un appui accepté ou mémorisé est enregistré | détectée (1) | un appui refusé compte comme appui précédent |
| S05 | un nouvel appui remplace l'appui mémorisé | détectée (1) | TA-CBT-001-3 (c) |
| S06 | `finishAttack` : `ServerMinInterval` non vérifié à l'exécution | détectée (1) | frappe d'élan |
| S07 | `finishAttack` : EndLag non vérifié à l'exécution | détectée (1) | V-02 4ᵉ coup |
| S08 | fin nominale depuis le début réel | détectée (2) | TA-CBT-001-6 |
| S09 | fin nominale prolongée par le hit-stop | détectée (3) | TA-CBT-001-6 |
| S10 | refus de cadence toujours `m1_interval` | détectée (2) | TA-CBT-001-5 |
| S11 | refus de cadence toujours `busy` | détectée (3) | TA-CBT-001-3 (b) |
| S12 | intervalle mesuré depuis le dernier début de coup | détectée (3) | TA-CBT-001-3 (c) |
| S13 | `reset` garde `lastPressAt` | détectée (1) | V-02 début de round |
| S14 | `reset` garde `guardPresses` | détectée (1) | IC-11 (e) |
| S15 | fenêtre glissante fermée à gauche (`<=`) | détectée (1) | TA-CBT-004-5 (a) |
| S16 | verrou dès 3 appuis (`>=`) | détectée (3) | série (b) |
| **S17** | **verrou écrasé (sans `math.max`)** | **survivante** | aucun |
| S18 | appui daté à `blockStart` | détectée (1) | IC-11 (f) |
| S19 | toute intention de garde comptée | détectée (1) | IC-11 (c) (d) |
| S20 | intention reçue garde tenue comptée | détectée (1) | IC-11 (c) |
| S21 | anti-spam par nombre d'appuis absent | détectée (2) | série (b) |
| C01 | `AntiSpamMaxPresses = 100` | détectée (2) | série (b) |
| C02 | `AntiSpamPressWindow = 0.5` | détectée (2) | série (b) |
| G01 | `M1Gate` : aucun appui mémorisé | détectée (7) | fenêtre du buffer |
| G02 | `M1Gate` : fenêtre ouverte dès le début du coup | détectée (4) | fenêtre du buffer |
| G03 | `M1Gate` : plusieurs appuis mémorisés | détectée (3) | fenêtre du buffer |
| G04 | `M1Gate` : 4ᵉ coup non filtré | détectée (3) | 4ᵉ coup |
| G05 | `M1Gate` : coup mémorisé animé à l'appui | détectée (4) | fenêtre du buffer |
| G06 | `M1Gate` : abandon littéral de l'appui envoyé (§4) | détectée (2) | coup en cours refusé ; critère 7 |
| G07 | `M1Gate` : un stun ne fait pas abandonner | détectée (1) | abandon silencieux |
| G08 | `M1Gate` : `ServerMinInterval` non filtré | détectée (2) | envoi immédiat |
| G09 | `M1Gate` : EndLag non filtré | détectée (2) | 4ᵉ coup |
| G10 | `M1GateMargin = 0` | détectée (1) | bornes |
| G11 | `M1Gate` : numéro du serveur ignoré | détectée (1) | I-3 |
| G12 | `M1Gate` : chaîne sans `ChainWindow` | détectée (1) | 4ᵉ coup et chaîne |
| G13 | `M1Gate` : EndLag local non posé | détectée (2) | 4ᵉ coup |
| G14 | `M1Gate` : coup promu daté à la réception du refus | détectée (1) | coup en cours refusé |
| G15 | `M1Gate` : abandon sans arrêt du coup local | détectée (1) | abandon silencieux |

**S17, mutation équivalente.** `parryLockoutUntil` n'est posé que par `countGuardPress` (`appui + AntiSpamLockout`) et par le relâchement RG-CBT-07 (`relâchement + AntiSpamLockout`), à des instants croissants. La nouvelle valeur n'est donc jamais inférieure à l'ancienne, et `math.max` ne change rien avec les règles actuelles. Il reste dans le code parce que la fiche l'impose (« `math.max(f.parryLockoutUntil, now + AntiSpamLockout)` »), et pour protéger contre une future règle qui poserait un verrou plus long.

Non mutable sous Lune : `CombatController.luau` (services Roblox) ; voir §11.

## 9. Mesure V-03 (critère 7)

**Modèle de la simulation** (`tests/CombatM1Gate.spec.luau`, fonction `simulate`) : `M1Gate`, utilisé comme dans `CombatController`, face à `Session`. Base de temps commune : le client lit `GetServerTimeNow`, l'erreur d'estimation n'est pas modélisée. Même latence à l'aller et au retour. Gigue uniforme ajoutée à chaque message (générateur de Park et Miller, graine fixe). Canaux ordonnés dans chaque sens, comme un RemoteEvent. Serveur à 60 Hz avec hitbox serveur. État répliqué, `AttackStarted` et `IntentResult` renvoyés au client. Un appui toutes les 0,1 s pendant 10 s (100 appuis). Mannequin placé à 3 studs devant l'attaquant. Le limiteur `Config/Net` (`CombatM1`) n'est pas modélisé : le client honnête envoie au plus environ 2,9 appuis par seconde, sous sa recharge de 4 par seconde.

**a) Résultat du test, graine 20261222, 10 s par cas** (sortie de `run.sh`) :

| Latence | Gigue | Cible | Coups | Envois | `m1_interval` | `busy` | `endlag` | Points | Points / min |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 0 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0,15 | 0 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0,30 | 0 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | mannequin | 16 | 19 | 0 | 0 | 3 | 0 | 0 |
| 0,15 | 0 | mannequin | 16 | 19 | 0 | 0 | 3 | 0 | 0 |
| 0,30 | 0 | mannequin | 14 | 16 | 0 | 0 | 2 | 0 | 0 |
| 0 | 0–0,05 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0,15 | 0–0,05 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0,30 | 0–0,05 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0 | 0–0,05 | mannequin | 16 | 19 | 0 | 0 | 3 | 0 | 0 |
| 0,15 | 0–0,05 | mannequin | 16 | 18 | 0 | 0 | 2 | 0 | 0 |
| 0,30 | 0–0,05 | mannequin | 14 | 16 | 0 | 0 | 2 | 0 | 0 |
| 0 | 0–0,15 | vide | 16 | 18 | 2 | 0 | 0 | 4 | 24 |
| 0,15 | 0–0,15 | vide | 15 | 16 | 1 | 0 | 0 | 2 | 12 |
| 0,30 | 0–0,15 | vide | 16 | 16 | 0 | 0 | 0 | 0 | 0 |
| 0 | 0–0,15 | mannequin | 16 | 20 | 1 | 0 | 3 | 2 | 12 |
| 0,15 | 0–0,15 | mannequin | 15 | 17 | 0 | 0 | 2 | 0 | 0 |
| 0,30 | 0–0,15 | mannequin | 14 | 16 | 0 | 0 | 2 | 0 | 0 |

Aucun refus `state`. Dans tous les cas, l'écart minimal entre deux débuts de coup côté serveur vaut 0,350 s (assertion : au moins `ServerMinInterval`).

**b) Mesure complémentaire, hors test : 20 graines de 10 s par cas (200 s), moyennes par minute.** Scripts `…/scratchpad/t018/measure20.luau` et `measure20_litteral.luau` ; sorties `mesure20.txt` et `mesure20_litteral.txt`. « Avant » désigne la version littérale du §4 (mutation G06).

| Latence | Gigue | Cible | `m1_interval` / min (avant → après) | `busy` / min (après) | `endlag` / min (après) | Points / min (avant → après) |
|---|---|---|---|---|---|---|
| 0 | 0 | mannequin | 0 → 0 | 0 | 18,0 | 0 → 0 |
| 0,15 | 0 | mannequin | **12,0 → 0** | 0 | 18,0 | **24,0 → 0** |
| 0,30 | 0 | mannequin | 0 → 0 | 0 | 12,0 | 0 → 0 |
| 0,15 | 0–0,05 | mannequin | 6,6 → 0 | 0 | 14,7 | 13,2 → 0 |
| 0 | 0–0,15 | vide | 12,3 → 12,3 | 0,6 | 1,5 | 24,6 → 24,6 |
| 0,15 | 0–0,15 | vide | 12,0 → 9,3 | 1,5 | 2,7 | 24,0 → 18,6 |
| 0,30 | 0–0,15 | vide | 7,2 → 7,2 | 0,3 | 0,3 | 14,4 → 14,4 |
| 0 | 0–0,15 | mannequin | 15,6 → 11,4 | 0,3 | 16,2 | 31,2 → 22,8 |
| 0,15 | 0–0,15 | mannequin | 8,7 → 5,1 | 1,2 | 10,8 | 17,4 → 10,2 |
| 0,30 | 0–0,15 | mannequin | 5,4 → 5,4 | 0 | 8,7 | 10,8 → 10,8 |

Les lignes « vide » sans gigue ou avec gigue de 0 à 0,05 s, et les autres lignes absentes du tableau, valent 0 avant comme après.

**Lecture, sans seuil :**
- Sans gigue, ou avec une gigue de 0 à 0,05 s : 0 refus `m1_interval` ou `busy`, 0 point.
- Refus `endlag` d'un client honnête sur un mannequin : 8,7 à 18 par minute, sans point. Le délai serveur part de la fin réelle du 4ᵉ coup, hit-stops compris ; c'est le risque prévu par la fiche, règle inchangée.
- Avec une gigue de 0 à 0,15 s : il reste 5 à 12 refus `m1_interval` par minute, soit 10 à 25 points par minute. Cause : un appui mémorisé moins retardé que l'appui précédent arrive avant l'ouverture de la fenêtre du serveur, à moins de 0,30 s de l'appui précédent. Ces chiffres sont à reprendre par la fiche ADM (RG-ADM-05 : seuil, décroissance, tolérance). Piste possible, non appliquée : élargir la marge du client à la gigue attendue, au prix d'un buffer plus court.

## 10. Clé technique ajoutée

`Config.Combat.Tech.M1GateMargin = 0.001` (s), sans valeur `[EQ]`. Aux bornes que comparent le client et le serveur (ouverture de la fenêtre du buffer, EndLag, `ServerMinInterval`), le client est plus strict de cette marge. Ainsi, une égalité d'instants arrondie différemment de part et d'autre ne produit aucun refus serveur. Le test « Bornes » la fixe. Revue AG-10 et AG-02 demandée, comme pour I-4 de T-009.

## 11. Points NON TESTÉS en jeu

- `CombatController.luau` ne s'exécute pas sous Lune (services Roblox) et n'a pas été lancé dans Studio : animation d'un coup mémorisé à la fin nominale (Heartbeat), animation d'un coup promu (§4), `IntentResult`, `AttackStarted`, `Impact` et attribut `UB_State` transmis à `M1Gate`, `Actions.reject("M1")` sur un refus. La logique de décision est couverte par `M1Gate` ; le câblage ne l'est pas.
- Réseau réel : erreur de `GetServerTimeNow`, vraie distribution de la gigue, ordre relatif des attributs et des RemoteEvent, limiteur `Config/Net`.
- Plusieurs hit-stops dans un même coup (cibles touchées à des frames différentes) : non simulés, car les positions sont fixes et toutes les cibles sont touchées à la même frame.
- CA-CBT-001-2 (20 combos à 150 ms), série (b) de CA-CBT-004-1 jouée à la main, rythme fixe d'AN-06 de T-010 : Studio (§12).

## 12. Scénario Studio pour le propriétaire (complète le §5 de `T-009-preuves.md`)

Préparation : celle de T-009 (`rojo serve` ou `build/UB.rbxlx`, Test > Serveur local à 2 joueurs, même match ou `HubPvpEnabled = true`, mannequin tagué `UB_Dummy`). Console serveur : `require(game.ServerScriptService.Server.Services.Combat.CombatApi).Suspicion:Connect(print)`.

1. **Buffer M1 (TA-CBT-001-3, V-04).** Sur le mannequin, cliquer M1 environ 0,2 s après le début de chaque coup, puis à rythme fixe (un clic toutes les 0,1 s, en maintenant le clic auto si besoin). Attendu : 4 coups enchaînés sans coup sauté ; aucune ligne `IntentRefused` dans la console ; l'animation du coup suivant part à la fin du coup en cours, pas au clic. Après le 4ᵉ coup, le premier clic peut être refusé (EndLag, sans ligne `IntentRefused`). Cet essai remplace l'étape 9 de T-009 (deux M1 à 0,2 s ne sont plus refusés : ils sont mémorisés).
2. **Client modifié (TA-CBT-001-3 (b)).** Deux M1 à 0,10 s d'intervalle, envoyés par un script de test : une ligne `IntentRefused` avec 2 points.
3. **CA-CBT-001-2.** Émulation réseau de 150 ms à l'aller et au retour, gigue nulle, 20 combos au rythme du buffer (un clic entre 0,15 et 0,35 s après le début du coup précédent). Attendu : sur 20 combos, J2 ne bloque ni ne dashe entre les coups 1 et 4 ; aucun `IntentRefused`.
4. **Série (b) de CA-CBT-004-1 (IC-11).** J2 maintient Garde environ 0,3 s, relâche environ 0,02 s, en continu, face aux M1 de J1. Attendu : au plus les 3 premiers impacts sont parés ; ensuite tous sont bloqués (−0,6 PV, garde −15) et jamais parés, y compris après 2 s.
5. **Fenêtre glissante.** J2 fait 3 appuis de garde par seconde, tout juste (un toutes les 0,33 s ou plus) : la parade reste possible. Avec 4 appuis en moins d'une seconde : plus de parade pendant 1 s, mais le blocage fonctionne.
6. **V-02.** Pendant le combo de J1, clic M1 juste avant que J2 ne le frappe (ou dash de J1 pendant la récupération) : aucun coup supplémentaire de J1, aucune ligne `IntentRefused`.

## 13. Points ouverts

- Écart du §4 (appui mémorisé déjà envoyé, promu au lieu d'être abandonné quand le serveur refuse le coup en cours) : décision AG-00, revue AG-10.
- Écart au critère 8 : second test modifié (`CombatSession` TA-CBT-001-3, §6 b).
- Mutation S17 survivante (équivalente, §8).
- Mesure V-03 avec gigue de 0 à 0,15 s : 10 à 25 faux points par minute (§9), pour la fiche ADM.
- Refus `endlag` d'un client honnête après un combo qui touche (8,7 à 18 par minute, sans point) : le client perd un clic, environ 0,2 s. Piste possible, non appliquée (la fiche dit « sans changer la règle ») : un EndLag local allongé de `HitCount × HitStop`. Décision AG-00 ou AG-02.
- Le commentaire de l'assistant `combo` de `CombatFighter.spec.luau` (« le serveur le met en attente si besoin », AN-06 de T-010) correspond de nouveau au comportement du serveur : à confirmer par AG-09.
- Après l'acceptation : AG-02 retire de la spec les mentions « code actuel » (section « Après l'acceptation » de la fiche) ; le lot 3 de T-010 (assertions des combos) peut démarrer.
