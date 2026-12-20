# Architecture v1 — Universal Battlegrounds

| Champ | Valeur |
|---|---|
| Tâche | T-005 (AG-03, code du socle AG-04) |
| Exigences | FON-CBT-006, RG-GEN-01 à 03, FON-PRG-001 (conception), FON-ADM-002, ENF-SEC-001 à 004, ENF-MNT-001 à 005, ENF-EVO-001 à 004, CTR-PLT-01/03 |
| Décisions appliquées | D-18 option A, DP-1, D-03 (20 joueurs par instance `[HYP]`), plan accéléré §5 |
| Statut | NON TESTÉ en jeu ; prêt pour validation AG-00 après revue AG-10 |
| Mise à jour | 18/12/2026 : report des points « à répercuter » de la revue AG-10 et du Remote `ProfileRequest` (T-008) ; contrôle AG-09 T-005, AN-01. Aucune décision nouvelle |

## 1. Principes

1. **Une instance = un serveur Roblox standard, indépendant** (D-18 A). Aucune coordination inter-serveurs en V1 : pas de MessagingService, pas de MemoryStoreService, pas de TeleportService. Les seuls états partagés entre instances sont les profils (DataStore), protégés par verrou de session (§6).
2. **Les arènes sont dans la même instance que le hub** (DV-09) : 4 arènes `[EQ]`, déplacement des joueurs par changement de position (`PivotTo`), pas par téléportation Roblox.
3. **Serveur autoritaire** (RG-GEN-01) : le client envoie des **intentions** ; le serveur décide dégâts, états, KO, résultats, récompenses, achats, inventaire. Le client joue l'animation locale immédiatement (RG-GEN-02) et l'annule sur `IntentResult`.
4. **Aucun point central unique non maîtrisé** : chaque instance est autonome ; une panne DataStore n'empêche pas de jouer (profil en mémoire, réécriture différée, §6 ; contradiction avec E1 relevée par AG-10 S-17, à trancher, voir §7) ; aucune dépendance à un service externe au jeu.
5. **Capacité** : 100 CCU (Alpha) et 1 000 CCU (V1) répartis par Roblox sur ≈ 5 à 50 instances de 20 joueurs `[HYP]`. Aucune capacité par instance n'est promise avant la mesure SM-4 (DP-3).
6. **ENF-EVO-004** : le gestionnaire de match reçoit un `MatchContext` (mode, joueurs, arène) et ne connaît ni les disques ni le hub ; il pourra tourner tel quel dans un serveur réservé en V2.

## 2. Arborescence et conventions

```
default.project.json     ReplicatedStorage.Shared <- src/shared ; ServerScriptService.Server <- src/server ;
                         StarterPlayer.StarterPlayerScripts.Client <- src/client
src/shared/Config/       Valeurs [EQ] : Combat, Dash, Fighters, Pvp, Mvp, Net, Profile, Security (init = agrégat gelé)
src/shared/Net/          Remotes (déclaration), Schema, RateLimiter, Guard, ClientThrottle (purs) ; Server, Client (enveloppes Roblox)
src/shared/Assets.luau   GÉNÉRÉ depuis assets/manifest.json (tools/check/gen_assets.py)
src/shared/Lifecycle     Chargeur Init/Start ; src/shared/FighterState : états et permissions (10.0.3)
src/server/Main          Net.init puis chargement de tout ModuleScript « *Service » sous Services/
src/client/Main          Attente game.Loaded puis chargement de tout ModuleScript « *Controller » sous Controllers/
tests/                   Tests Lune (lune run tests/run.luau) ; tools/check/ : run.sh et contrôles Python
```

- Luau `--!strict` dans tout nouveau fichier. Un module = une responsabilité, en-tête de 2 à 5 lignes (rôle, exigences).
- Requires : **modules purs** par chaîne relative (`require("./Schema")`, `require("../Config/Net")`), compris par Roblox et par Lune ; **points d'entrée et services** par instance (`require(ReplicatedStorage.Shared.Config)`). La logique testable ne touche pas `game` : elle reçoit l'horloge (`now`) et les fonctions Roblox en paramètres.
- **Aucun nombre hors `src/shared/Config/`** autre que 0 et 1, **aucun `rbxassetid` hors `Assets.luau`** : contrôlé par `tools/check/check_source.py`.
- Git : branche `dev`, une branche ou un commit par tâche, intégration par AG-15 après `bash tools/check/run.sh` vert. Deux fiches parallèles n'ont jamais de fichier commun.
- Services : `Init()` sans attente (crée l'état, s'abonne aux Remotes via `NetServer.on`), `Start()` lancé en `task.spawn`. Ordre alphabétique ; aucune dépendance d'ordre en `Init`.

## 3. Découpage en services (serveur) et contrôleurs (client)

| Module | Rôle | Remotes possédés | Dépend de | Fiche |
|---|---|---|---|---|
| `Services/Profile/ProfileService` | Chargement, verrou, autosave, migration, paramètres, idempotence | `SettingsUpdate`, `ProfileRequest` ; émet `ProfileSync` | DataStore, Config.Profile | Sauvegarde |
| `Services/Fighters/FighterService` | Équipement, apparition du personnage R6, kit du combattant, attributs | `FighterSelect` | Profile | Combattants |
| `Services/Combat/CombatService` | État du combattant, M1, lourde, garde, parade, hitbox, dégâts, KO, journal, anti-combo, Éveil, capacités et ultime (comportements paramétrés) | `CombatM1`, `CombatHeavy`, `CombatBlock`, `CombatHitClaim`, `AbilityCast`, `UltimateCast` ; émet `CombatEvent`, `CombatFx`, `IntentResult` | Fighters, FighterState | Combat, Combattants |
| `Services/Dash/DashService` | Classification serveur, cooldowns, trajectoire, correction | `Dash` | Combat (API d'état) | Dash |
| `Services/Match/MatchService` | Disques, files, arènes, rounds, MVP, récompenses, déconnexions | `MatchClientReady`, `MvpSkip` ; émet `MatchEvent`, `Notify` | Combat (signal KO), Profile (récompenses) | Match |
| `Services/Admin/AdminService` | Commandes admin (RG-ADM-01/02), score de suspicion (abonné à `NetServer.onReject`) | `AdminCommand` | Config.Security | ADM (à créer) |
| `Controllers/Combat`, `Dash`, `Fighters`, `Match`, `Profile`, `UI` | Entrées PC/mobile -> intentions, retour local immédiat, effets, HUD et menus | consomment les `ToClient` | Net.Client, Config, Assets | idem |

Graphe sans cycle (ENF-MNT-001) : Profile <- Fighters <- Combat <- Dash ; Match -> Combat et Profile. Les remontées (KO vers Match) passent par des **abonnements** exposés par le service émetteur (`CombatService.onKnockout(callback)`), jamais par un require croisé.

## 4. Contrats des Remotes (vague A)

Source unique : `src/shared/Net/Remotes.luau`. Un seul argument : une table `payload`, validée par `Net/Schema` (types, bornes, aucun champ en trop, NaN et infini refusés). Débit par joueur : seau à jetons `Config.Net.RateLimits` (rafale / recharge par seconde) **et** plafond global de 20 intentions/s, puis 1 s d'ignorance (FON-ADM-002). Le débit est consommé avant la validation.

- **Ordre du Guard** (`Net/Guard.luau`, AG-10 S-03) : Remote connu -> débit global -> sens autorisé -> débit du Remote -> nombre d'arguments -> schéma. Un envoi forgé sur un Remote serveur -> client est donc aussi borné par le débit global.
- **Directions** (`aim`, `direction`) : norme bornée à [0,99 ; 1,01] (`Config.Net.Bounds.UnitVectorMinMagnitude`, `UnitVectorTolerance`) ; le vecteur nul est refusé (AG-10 S-01, sinon `.Unit` = NaN côté serveur). Le client envoie un vecteur normalisé, avec repli sur `LookVector` si l'entrée est nulle.
- **Limiteur client** (`Net/ClientThrottle.luau`, AG-10 S-02) : miroir du débit serveur, paramètres `Config.Net.ClientThrottle` (`RefillRatio`, `JitterAllowance`). `NetClient.fire(remote, payload) -> boolean` renvoie `false` sans rien envoyer si l'envoi dépasserait la limite ; le contrôleur annule alors son retour local.
- **Refus** : tout refus remonte à `NetServer.onReject` avec un motif (`unknown_remote`, `wrong_direction`, `global_rate`, `rate`, `arg_count`, `invalid_payload`), converti en points de suspicion par `Config.Security.NetReasonPoints`. Le motif `global_rate` porte un détail : `rate` (déclenchement, compté) ou `penalty` (refus pendant la pénalité). Les détails de `Config.Security.NetUnscoredDetails` (`penalty`) ne rapportent aucun point : un épisode de flood = un seul refus compté. L'AdminService devra appliquer cette table. Aucune RemoteFunction en vague A (pas de rendement serveur bloqué par un client).

| Remote | Sens | Payload et validation | Débit (rafale / s) | Contrôles métier côté serveur |
|---|---|---|---|---|
| `CombatM1` | C->S | `step` entier 1..#M1.Damage, `aim` Vector3 de norme dans [0,99 ; 1,01], `seq` entier | 5 / 4 | état (FighterState), cadence, numéro de coup cohérent |
| `CombatHeavy` | C->S | `aim`, `seq` | 2 / 1 | état, cooldown 5 s |
| `CombatBlock` | C->S | `active` booléen | 8 / 6 | état, anti-spam parade RG-CBT-07 |
| `CombatHitClaim` | C->S | `seq`, `target` Instance Model | 6 / 12 | attaque `seq` active, cible dans portée + 4 studs (RG-CBT-12), une fois par activation |
| `AbilityCast` | C->S | `slot` 1..4, `aim`, `point` Vector3 optionnel (coordonnées ≤ 100 000), `seq` | 4 / 3 | état, cooldown, portée (RG-CHR-07) |
| `UltimateCast` | C->S | `aim`, `seq` | 2 / 1 | jauge d'Éveil pleine, état |
| `Dash` | C->S | `kind` Offensive/Defensive/Lateral, `direction` Vector3 de norme dans [0,99 ; 1,01], `target` Model optionnel, `aerial` booléen | 3 / 3 | état (RG-DSH-01), verrou global, cooldown du type, reclassification ± 10° |
| `FighterSelect` | C->S | `fighterId` chaîne ≤ 32 | 2 / 1 | existe et `active`, hub, hors file, 5 s (RG-CHR-03) |
| `MatchClientReady` | C->S | `matchId` chaîne ≤ 64 | 3 / 2 | joueur membre du match |
| `MvpSkip` | C->S | `matchId` | 2 / 1 | cérémonie en cours, ≥ 2 s écoulées |
| `SettingsUpdate` | C->S | `key` énumération (liste provisoire, à aligner sur T-007), `value` nombre 0..1, booléen ou chaîne ≤ 32 | 10 / 5 | valeur cohérente avec la clé |
| `ProfileRequest` | C->S | payload vide (`{}`) | 2 / 0,1 (1 par 10 s) | lecture seule : renvoie `ProfileSync` complet au seul demandeur si son profil est chargé, sinon rien (T-008) |
| `AdminCommand` | C->S | `command` chaîne ≤ 32, `args` liste ≤ 4 de chaînes ou nombres | 5 / 2 | UserId dans la liste admin (RG-ADM-01), drapeau serveurs publics (RG-ADM-02) |
| `IntentResult` | S->C | `{ remote, seq?, reason }` au seul joueur concerné | — | refus d'une intention : le client annule |
| `CombatEvent` | S->C | impact, KO, position finale de knockback, libération anti-combo | — | fiable |
| `CombatFx` | S->C (non fiable) | `{ kind, source, target?, position?, fxId }`, < 900 octets | — | perte tolérée, cosmétique |
| `MatchEvent` | S->C | disque, décompte, préparation, rounds, MVP (`startAt` = horloge serveur), fin | — | fiable |
| `ProfileSync` | S->C | vue du profil au seul propriétaire | — | fiable |
| `Notify` | S->C | `{ key, args? }`, clé de traduction | — | fiable |

Ajouter un Remote : une entrée dans `Remotes.luau` et une limite dans `Config/Net.luau`. Sans limite, le serveur refuse de démarrer (`Guard.new`) et les tests échouent.

## 5. États du joueur et réplication

- États (10.0.3) : `Spawning`, `Neutral`, `AttackActive`, `AttackRecovery`, `Blocking`, `Dashing`, `Stunned`, `Ragdoll`, `GettingUp`, `Cinematic`, `Emote`, `Dead`. Permissions et transitions dans `src/shared/FighterState.luau` ; un seul état à la fois, **écrit uniquement par CombatService** (Dash et Match passent par son API).
- Réplication des valeurs continues par **attributs serveur** (pas de Remote) sur le `Player` : `UB_State`, `UB_FighterId`, `UB_Guard`, `UB_Awakening`, `UB_MatchId`, `UB_Team`. PV : `Humanoid.Health` (écrit par le serveur seul). Les clients lisent, ne modifient jamais (une écriture client n'est pas répliquée).
- Horloge commune : `workspace:GetServerTimeNow()` pour les instants de départ (décompte, cérémonie MVP ± 0,2 s).

```mermaid
sequenceDiagram
    participant C as Client attaquant
    participant N as Net.Server (Guard)
    participant S as CombatService
    participant O as Autres clients
    C->>C: animation locale immédiate (RG-GEN-02)
    C->>N: CombatM1 {step, aim, seq}
    N->>N: débit global + Remote, schéma
    N->>S: payload validé
    S->>S: état, cadence, hitbox serveur, dégâts, journal
    S-->>O: CombatEvent / CombatFx, attributs
    S-->>C: IntentResult si refus (annulation locale)
```

## 6. Persistance (FON-PRG-001, conception)

- DataStore `Config.Profile.DataStoreName`, clé `u_<UserId>`, valeur `{ lock = { jobId, ts } | nil, data = Profile }`. Toutes les écritures par `UpdateAsync` (lecture-modification atomique).
- **Verrou de session** : au chargement, `UpdateAsync` pose `lock = { jobId, ts = os.time() }`, avec `jobId = game.JobId`, ou un GUID de session `HttpService:GenerateGUID(false)` quand `game.JobId` vaut `""` (cas de Studio, AG-10 S-17), si aucun verrou, verrou du même serveur, ou verrou plus vieux que `LockExpiry` ; sinon nouvelle tentative chaque `LockRetryInterval` jusqu'à `LockWaitMax` (10 s, A2), puis expulsion propre. Chaque sauvegarde rafraîchit `ts` et **vérifie que le verrou est toujours le nôtre** ; sinon elle n'écrit pas, journalise et expulse (aucune double écriture concurrente).
- Lecture : `ReadAttempts` (3) puis expulsion **sans écriture** (E1, RG-PRG-02 : profil non chargé jamais sauvegardé). Profil absent : profil par défaut. Schéma plus ancien : migrations successives `vN -> vN+1` (RG-PRG-03, test TS-DAT-02).
- Écriture : autosave toutes les 120 s si modifié ; immédiate après achat ou fin de match ; au départ avec libération du verrou ; échec : `WriteBackoff` croissant, profil conservé en mémoire et réécrit au cycle suivant, journalisation (RG-GEN-09). Écart minimal de 6 s entre deux écritures d'une même clé (proposition).
- `game:BindToClose` : sauvegarde parallèle de tous les profils chargés, attente bornée à `CloseBudget` (25 s sur 30 s accordées).
- Idempotence : `rewardedMatches` (ids des 50 derniers matchs récompensés, RG-PVP-10) et `receipts` (100 derniers reçus, RG-SHP-03) dans le profil, mis à jour dans la **même** écriture que le gain. Pass Supporter : `UserOwnsGamePassAsync` à la connexion, plus `PromptGamePassPurchaseFinished`.
- Studio : activer « Enable Studio Access to API Services » ; sinon le service passe en mode mémoire avec avertissement.

**Profil v1** (`schema = 1`) : `userId`, `createdAt`, `lastLogin` ; `fighters = { equipped, mastery = {} }` ; `inventory = { skins, emotes, mvp, titles }` ; `equipment = { skinByFighter, emoteSlots[8], mvpAnimation, title }` ; `progression = { xp, level, shards, dailyStreak, lastDailyDay, tutorialDone }` ; `stats = { global, byFighter }` (FON-PRG-004) ; `settings` (FON-NAV-006) ; `purchases = { receipts, passes }` ; `rewardedMatches`. Taille estimée < 20 Ko, très loin des 4 Mo par clé.

**Quotas** (documentation Roblox consultée le 15/12/2026, « Data stores : error codes and limits ») : par serveur et par minute, lectures et écritures `60 + 40 × joueurs` (860 à 20 joueurs) ; 4 Mo/min d'écriture et 25 Mo/min de lecture par clé ; 4 Mo par valeur ; file de 30 requêtes par type. Besoin à 20 joueurs : ≈ 10 autosaves/min + arrivées, départs et fins de match, soit < 10 % du quota. Stockage d'expérience : 500 Mo + 1 Mo par utilisateur ayant joué.

## 7. Points ouverts

| Sujet | Statut |
|---|---|
| Valeurs `[EQ]` : celles de `Config/*` sont les valeurs initiales du CdCF ; `docs/05-Design/alpha-config.md` (T-006) fait foi après validation | À reporter par la fiche combat |
| Valeurs marquées « proposition AG-03 » dans `Config/Profile.luau` et les débits de `Config/Net.luau` | Revue AG-10 demandée |
| Clés de `SettingsUpdate` | À aligner sur T-007 |
| `require` par chaîne dans Roblox : utilisé pour les modules purs partagés | Vérifier au premier test Studio (repli : `require(script.Parent.X)`, sans changer l'API) |
| Fiche ADM (FON-ADM-001/002) non encore créée ; `AdminCommand` et le crochet `onReject` sont prêts | AG-00 |
| 20 joueurs par instance (D-03) : réglage de la place Roblox, pas du code | Mesure SM-4 |
| Panne DataStore : §1.4 (« n'empêche pas de jouer ») contre §6 et CdCF E1 (expulsion après 3 échecs de lecture). Proposition AG-10 S-17 : E1 au chargement, réécriture différée seulement après un chargement réussi | À trancher par AG-03 / AG-00 |
| Regroupement des hit claims `CombatHitClaim { seq, targets = array(Model, MaxTargets) }` (AG-10 S-04) | Proposition non retenue à ce jour ; contrat actuel inchangé (une cible par message) |
