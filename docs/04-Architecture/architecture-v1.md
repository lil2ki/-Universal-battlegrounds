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
| Fiches ADM créées le 22/12/2026 : T-021 (socle, vague A) et T-023 (anti-triche, vague B). `AdminCommand` et le crochet `onReject` sont prêts. Contrat d'exemption de l'anti-mouvement publié au §8 (T-022) ; les appels sont à ajouter sous T-023 | T-021 et T-023 (AG-04) ; §8 : revue AG-10, relecture AG-09, décision AG-00 |
| 20 joueurs par instance (D-03) : réglage de la place Roblox, pas du code | Mesure SM-4 |
| Panne DataStore : §1.4 (« n'empêche pas de jouer ») contre §6 et CdCF E1 (expulsion après 3 échecs de lecture). Proposition AG-10 S-17 : E1 au chargement, réécriture différée seulement après un chargement réussi | À trancher par AG-03 / AG-00 |
| Regroupement des hit claims `CombatHitClaim { seq, targets = array(Model, MaxTargets) }` (AG-10 S-04) | Proposition non retenue à ce jour ; contrat actuel inchangé (une cible par message) |

## 8. Contrat d'exemption de l'anti-mouvement (T-022)

| Champ | Valeur |
|---|---|
| Tâche | T-022 (AG-03) ; revue AG-10, relecture AG-09, décision AG-00 |
| Exigences | FON-ADM-002, lignes « Déplacement supérieur à la vitesse max × 1,5 sur 1 s » et « Téléportation non autorisée (> 30 studs en une frame) » ; RG-ADM-05 ; RG-CTL-01 ; S-02 de la revue AG-10 de T-010 ; S-09 de la revue AG-10 de T-005 |
| Statut | Contrat publié, sans code. Le module, les appels et la boucle relèvent de T-023 (vague B) |
| Relevé | Code du commit `d97cf4b` (22/12/2026). Recherches et classement ligne à ligne : `docs/03-Suivi/rapports/T-022-preuves.md` |

### 8.1 Principe

- Le client possède la physique de son personnage : la position et la vitesse viennent de lui (S-09 de T-005). La boucle anti-mouvement de T-023 relève côté serveur la position de chaque personnage de joueur et la compare aux deux bornes de FON-ADM-002.
- Tout déplacement **décidé par le serveur** se déclare au module `MoveExempt`, au moment où le serveur le décide. Rien d'autre n'élargit les bornes : aucun seuil relevé pour tous, aucune exemption demandée par le client.
- L'exemption prend l'une de deux formes :
  - **pose** : le serveur impose la destination (`PivotTo` serveur). La boucle prend la destination comme nouvelle référence et retire ce déplacement de sa mesure ;
  - **budget** : le mouvement est simulé par le client (dash prédit, `LinearVelocity` posée par le serveur). Le serveur connaît la distance maximale, pas la trajectoire exacte : la boucle ajoute cette distance à ses bornes pendant une fenêtre.
- Les mannequins (un `Model` sans joueur) ne sont pas surveillés. Leur physique est simulée par le serveur : aucun client ne peut tricher avec. Un appel avec un mannequin est sans effet.

### 8.2 Inventaire des déplacements scriptés

Valeurs lues dans `Config` au commit relevé. « Client » : le mouvement est simulé par le client propriétaire. « Serveur » : `PivotTo` serveur, ou personnage ancré (possédé par le serveur).

| ID | Déplacement (fiche) | Fichier, fonction (lignes) | Produit par | Distance max (studs) | Durée | Exemption |
|---|---|---|---|---|---|---|
| M-01 | Dash, 3 types, aérien × 0,8 (T-009) | `Dash/DashService.onDash` (33-76) ; prédiction `client/Controllers/Dash/DashController` (90-150) | Client : `LinearVelocity`. Dash offensif du Void Sorcerer : 80 % du trajet en un saut immédiat (`OffensiveTeleportFraction`), soit 19,2 | Offensif 24 (27,6 pour le Rubber Brawler), défensif 20, latéral 16 ; contrôle serveur à × 1,2 (`ServerDistanceFactorMax`), soit 33,1 au plus | 0,25 à 0,35 s (× multiplicateur du combattant), puis 0,15 s avant le contrôle | Budget `Dash`, à contrôle propre |
| M-02 | Correction de fin de dash (FON-DSH-001 E2) | `DashService.onDash`, `PivotTo` (72) | Serveur | Écart corrigé ; le serveur choisit la destination | Instantané | Pose `Correction` |
| M-03 | Knockback (T-009 ; réactions des kits T-010) | `Combat/CombatService.runMotion` (178-257), `LinearVelocity` nommée `MoverName` (206-225) ; émis par `Session` (337) | Client : le serveur pose la `LinearVelocity`, le propriétaire réseau la simule | Finisher M1 25 en 0,40 s (62,5 studs/s) ; lourde 15 en 0,30 ; Poing Fronde 12 en 0,25 ; Rafale (coup final) 8 en 0,20 ; Onde de Répulsion 22 en 0,45 ; cible secondaire d'un ultime 12 en 0,30 ; arrêt devant un mur | ≤ 0,45 s, puis `MotionEndGrace` 0,15 s | Budget `Knockback` |
| M-04 | Libération anti-combo (RG-CBT-18) | `runMotion`, émise par `Session._events` (188) | Client | 10 en 0,20 s | 0,20 s + 0,15 s | Budget `Release` |
| M-05 | Recul de garde (T-009) | `runMotion`, émis par `Session.applyHit` (322) | Client | 1 en 0,10 s | 0,10 s + 0,15 s | Budget `Pushback` |
| M-06 | Correction de fin de knockback (RG-CBT-10, écart > 4) | `runMotion`, `PivotTo` (246) | Serveur | Écart corrigé | Instantané | Pose `Correction` |
| M-07 | Saut vertical d'une réaction (`launchHeight`) | `runMotion` (223) | Client | Vertical seulement. Aucune réaction ne l'atteint aujourd'hui : la Fracture a une distance nulle, et `runMotion` s'arrête alors avant | — | Budget `Knockback` s'il devient actif |
| M-08 | Pas du Néant (T-010) | `Fighters/Runtime`, `Behaviors.Teleport` (597-625), puis `move` (131), puis `world.moveTo` de `FighterService` (187-199) | Serveur, sur un personnage **non** ancré, possédé par le client | 30 à l'horizontale (`MaxDistance`, coupé à `WallMargin` d'un mur), de −12 à +4 en vertical (pose au sol) : 32,3 en 3D | Instantané, à 0,15 s | Pose `Ability` |
| M-09 | Ressort Météore (T-010) | `Runtime`, `Behaviors.LeapSlam` (428-505), `world.moveTo` à chaque pas | Serveur, lanceur épinglé (`Pin`) | 20 à l'horizontale (`LeapMaxDistance`), arc de 8, pose au sol de −12 à +4 | 0,50 s (`LeapAirTime`), soit 40 studs/s | Pose `Ability` à chaque pas, et règle d'épinglage (§8.7) |
| M-10 | Traction du Grappin (T-010) | `Runtime`, `Behaviors.GrabLine` (341-424), `world.moveTo` à chaque pas | Serveur, cible épinglée | ≤ 22,6 : cible à 25 au plus sur la ligne, tirée jusqu'à `PullEndDistance` (2,5) du lanceur, hauteur inchangée | 0,25 s (`PullDuration`), soit ≈ 90 studs/s | Pose `Ability` à chaque pas, et règle d'épinglage |
| M-11 | Attraction de l'Orbe (T-010) | `Runtime.updateOrb` (737 et suivantes), `world.moveTo` à chaque pas | Serveur, sur un personnage non ancré | ≤ 6,5 par zone (rayon 8, arrêt à 1,5 du centre), à 12 studs/s au plus | ≤ 1,5 s | Pose `Ability` à chaque pas |
| M-12 | Pose de fin de cinématique (T-010) | `Runtime.endCinematic` (899 et suivantes), `world.moveTo` | Serveur ; cible épinglée, désépinglée dans le même pas | Poing Colosse : ≤ 13,5 à l'horizontale (cible dans le cône de 18 studs et 70°, posée à 6 devant le lanceur), plus la pose au sol (≤ 12) ; Implosion : ≤ 7 (rayon de la sphère) | Instantané, en fin de cinématique (2,5 s) | Pose `Ability`, et règle d'épinglage |
| M-13 | Épinglage `Pin` (T-010, T-011) | `Fighters/Pin.apply` (52-71) ; motifs `FighterPin` (`FighterService.setPinned`) et `MatchFreeze` (`MatchService.setFrozen`) | Serveur : personnage ancré | Aucune : ancrage, vitesse remise à 0, propriété réseau rendue | Durée de la demande | Aucune : règle d'épinglage du lecteur (§8.7) |
| M-14 | Placement dans l'arène (T-011) : lancement, début de round, personnage réapparu | `Match/MatchService.pivot` (170-184), appelé par `placeInArena` (206) depuis `setupLaunched` (438), `newWorld.placeInArena` (396) et `placeCharacter` (693) | Serveur | Du hub à l'arène ≈ 1 750 ; dans l'arène ≤ 170 | Instantané | Pose `Placement` |
| M-15 | Retour dans les limites `ReturnToArena` (T-011, S-03) | `pollPlayer` (591-593), `placeInArena`, puis `suspect` (266) | Serveur | Jusqu'à la distance du point de sortie | Instantané | Pose `Placement` ; la suspicion `arena_bounds` est émise à part (§8.11) |
| M-16 | Rattrapage sous le sol `CatchArena` (RG-HUB-09) | `pollPlayer` (594-595) | Serveur | ≥ 44 (de −40 au point d'équipe) | Instantané | Pose `Placement` |
| M-17 | Renvoi au hub `Evict` ; rattrapage sous le hub `CatchHub` (RG-HUB-03) | `pollPlayer` (596-597), puis `placeInHub` (220) | Serveur | De l'arène au hub ≈ 1 750 ; sous le hub ≥ 64 | Instantané | Pose `Placement` |
| M-18 | Retour au hub en fin de match ; retrait `Remove` (T-011) | `Executor.sendToHub`, puis `newWorld.placeInHub` (404), puis `placeInHub` | Serveur | ≈ 1 750 | Instantané | Pose `Placement` |
| M-19 | Cérémonie MVP (T-011) | `runCeremony` (329-361), puis `pivot` (342, 346) | Serveur ; joueurs figés (`MatchFreeze`) | Dans l'arène, ≤ 170 | Instantané | Pose `Placement` |
| M-20 | Poussée hors d'un disque complet (T-011) | `pushOut` (307-325), `PivotTo` direct (319) | Serveur | 1,5 par relevé (`FullDiscPushSpeed` × `PollInterval`), soit 6 studs/s | À chaque relevé (0,25 s) tant que le disque est complet | Pose `DiscPush` |
| M-21 | Réapparition (T-011, S-07) | `spawnCharacter` (234-242), `LoadCharacter` ; points `SpawnLocation` de `World/GreyMap` (95-108) | Moteur : nouveau personnage sur la place du hub, puis M-14 si le joueur est membre d'un match | — (nouveau personnage) | — | Aucune : remise à zéro du lecteur à `CharacterAdded` |
| M-22 | Changement de combattant (T-010) | `FighterService.onSelect` | Aucun déplacement : attribut seulement (« à la même position »), et `clearFor` arrête les actions sans déplacer | — | — | Aucune ; après T-020, change la vitesse de référence (§8.5) |
| M-23 | Mannequins (T-011 : `Mobile` ; T-019 : Bloqueur, Contre-attaquant, Esquiveur) | `MatchService.stepTraining` (671) ; futur `Services/Training/**` | Serveur, sur un `Model` sans joueur | `MobileStep` 6 toutes les 1,5 s ; dash latéral de l'Esquiveur | — | Hors surveillance (§8.1). Un coup de mannequin sur un joueur passe par `applyHit`, donc par M-03 |
| M-24 | Course (T-020) | Futur Remote `MoveSprint` ; `CombatService.applyMovement` (129-149) | Client, à la vitesse fixée par le serveur | 24 studs/s × modificateur dans [0,85 ; 1,15], soit 27,6 studs/s au plus | Continu | Aucune : c'est la vitesse de référence (§8.5) |
| M-25 | Avancée scriptée du M1 (`M1.StepForward`, 1 stud) | Valeur seule, dans `Config/Combat` | Non implémentée (P-3 de T-009) | 1 | — | Budget `Pushback` le jour où elle l'est |
| M-26 | Rotations : visée verrouillée, dash défensif face à la cible, Rafale | `CombatController.faceLockTarget`, `DashController` (144), `Runtime` | Client ou serveur | Rotation seule | — | Aucune |
| — | Téléportation Roblox (`TeleportService`) | Aucune occurrence | — | — | — | Sans objet en V1 (D-18 A, §1 principe 1) |

Hors personnages (classés dans les preuves) : la construction de la carte grise (`GreyMap` : pièces et `SpawnLocation` ancrées), les effets et la caméra du client.

Déplacements à venir, à déclarer par leur fiche : la Fosse (FON-HUB-003), les animations d'apparition (T-024), les commandes d'administration qui déplacent un joueur (T-021, T-023) et les corrections de la boucle elle-même (T-023).

### 8.3 Forme du contrat

**Un module serveur, pas un attribut.** Un attribut du `Player` est répliqué à tous les clients, ce qui révèle les fenêtres. Il ne porte aussi qu'une valeur, alors qu'il faut cumuler plusieurs exemptions et pouvoir en terminer une avant l'heure.

- `src/server/Security/MoveExempt.luau` : adaptateur serveur, instance unique. Horloge `workspace:GetServerTimeNow()`, celle de `CombatApi.now()`. Purge à `PlayerRemoving` et à `CharacterAdded`.
- `src/server/Security/MoveLedger.luau` : logique pure, sans `require` (configuration et horloge injectées), testée sous Lune.
- Module feuille, comme `Pin` : il ne dépend que de `Config` et ne charge aucun service. Tout service peut donc le charger sans créer de cycle. Placé sous `ServerScriptService`, il n'est ni répliqué ni accessible au client.
- Fichiers créés sous T-023 ; AG-00 en fixe la liste autorisée.

| Fonction | Appelant | Effet | Retour |
|---|---|---|---|
| `MoveExempt.open(key, kind, maxDistance, untilT)` | Service qui lance un mouvement simulé par le client | Ouvre une fenêtre de budget sur `[maintenant − Avance(kind) ; untilT + L]`. `maxDistance` est borné par la borne du type, `untilT` par `maintenant + MaxDuration(kind)` ; un dépassement est journalisé, puis ramené à la borne | Identifiant ; 0 si `key` n'est pas un joueur |
| `MoveExempt.placed(key, kind, destination)` | Service, juste **avant** son `PivotTo` | Enregistre une pose : origine (position serveur courante), destination, instant | Identifiant |
| `MoveExempt.close(id)` | Le service qui a ouvert | Fin anticipée : `untilT` vaut maintenant ; le retard `L` s'applique encore | — |
| `MoveExempt.clear(key)` | `MoveExempt` lui-même | Oublie tout : départ du joueur, nouveau personnage | — |
| `MoveExempt.window(key, a, b)` | Boucle de T-023 seulement | Sur l'intervalle `]a ; b]` : budget total, poses (origine, destination, instant), types à contrôle propre | Table |
| `MoveExempt.isExempt(key, t)` | Boucle, journal, tests | Vrai si au moins une fenêtre est ouverte, ou une pose en stabilisation, à l'instant `t` | Booléen |

Règles :
1. `key` est un `Player`, ou le `Model` du personnage d'un joueur, ramené au `Player`. Un mannequin est ignoré sans erreur, car le Runtime passe indifféremment des joueurs et des mannequins.
2. Un type inconnu lève une erreur : c'est une erreur de programmation, comme un motif inconnu de `Pin`.
3. Les appels sont sans attente et réservés au serveur. Aucun Remote ne les déclenche.
4. Toute évolution (nom, sens, nouveau type) passe par AG-00 et AG-03. Un nouveau type s'ajoute dans `Config.Security.MoveExemptions`.

### 8.4 Bornes par type

Ces valeurs sont des propositions d'AG-03 (`[EQ-proposé]`). Elles iront dans `Config.Security` sous T-023 ; AG-10 les revoit, AG-12 les mesure. Elles se calculent à partir des clés existantes, sans valeur dupliquée. `L` désigne `MoveCheck.LatencyAllowance` (§8.7).

| Type | Forme | Distance passée par l'appelant | Borne du type | Fenêtre passée | Borne de durée | Avance | Contrôle propre |
|---|---|---|---|---|---|---|---|
| `Dash` | Budget | `DashRules.maxDisplacement(plan.distance)` | `Dash.Offensive.Distance` × `FighterModifierMax` × `ServerDistanceFactorMax` = 33,1 | `plan.duration` + `EndCheckGrace` | 0,35 × 1,15 + 0,15 ≈ 0,55 s | `L` : le client part avant que l'intention n'arrive | Oui : `reportDashEnd`, motif `dash_distance` |
| `Knockback` | Budget | `motion.distance` + `KnockbackServerCorrection` | 25 + 4 = 29 (plus long knockback des kits) | `duration` + `MotionEndGrace` | 0,45 + 0,15 = 0,60 s | 0 | Non : correction sans points (RG-CBT-10) |
| `Release` | Budget | idem | 10 + 4 = 14 | idem | 0,35 s | 0 | Non |
| `Pushback` | Budget | idem | 1 + 4 = 5 | idem | 0,25 s | 0 | Non |
| `Ability` | Pose | Destination de `world.moveTo` | Contrôle de cohérence à 34 (Pas du Néant : 32,3) ; au-delà, journal seulement | — | — | — | Non |
| `DiscPush` | Pose | Position + pas | Contrôle de cohérence à 2 (pas de 1,5) | — | — | — | Non |
| `Placement` | Pose | Destination de `pivot` | Aucune : la destination vient du serveur (jusqu'à ≈ 1 750) | — | — | — | `arena_bounds`, pour M-15 seulement |
| `Correction` | Pose | Point corrigé | Aucune | — | — | — | La source a déjà compté ses points |

Une pose n'élargit aucune borne : elle retire de la mesure un déplacement dont le serveur connaît l'origine et la destination. Sa borne ne sert qu'à repérer une erreur de programmation.

Cumul et fin anticipée :
- les budgets de toutes les fenêtres qui chevauchent un intervalle s'ajoutent, chacun compté une fois ;
- toutes les poses de l'intervalle s'ajoutent, et la dernière donne la référence ;
- une fin anticipée raccourcit la fenêtre, jamais le budget déjà accordé.

### 8.5 Vitesse de référence

- `v_ref` est la vitesse horizontale que **le serveur applique**, jamais une valeur lue sur le client (RG-CTL-01) :
  - avant T-020 : la copie serveur de `Humanoid.WalkSpeed`, écrite par `CombatService.applyMovement`. Une écriture du client n'est pas répliquée au serveur ;
  - après T-020 : la valeur de la fonction de vitesse de T-020, que le serveur écrit aussi dans `WalkSpeed` : marche ou course × modificateur borné, 8 en garde, 0 dans un état sans déplacement. T-020 l'expose au serveur par une fonction de lecture, sans Remote.
- La boucle retient le **maximum** de `v_ref` sur `[a − L ; b]`. Une baisse de vitesse (début d'attaque, dash) n'atteint le client qu'après la latence, et sa position ne revient au serveur qu'après une seconde latence.
- Bornes actuelles : 24 × 1,5 = 36 studs/s pour les deux combattants (modificateur 1,0), et 27,6 × 1,5 = 41,4 studs/s au plus selon RG-CHR-05.
- Les sauts et les chutes sont verticaux : la règle de vitesse ne mesure que l'horizontale.

### 8.6 Appelants (ajouts sous T-023)

| Fichier | Point d'appel | Appel |
|---|---|---|
| `Dash/DashService.luau` | `onDash`, après un `intentDash` accepté | `open(player, "Dash", DashRules.maxDisplacement(start.plan.distance), now + start.plan.duration + EndCheckGrace)` |
| | Avant le `PivotTo` de correction | `placed(player, "Correction", target)` |
| `Combat/CombatService.luau` | `runMotion`, à la pose de la `LinearVelocity` | `open(key, motion.kind, motion.distance + KnockbackServerCorrection, now + duration + MotionEndGrace)`. `close` de la fenêtre précédente quand le mouvement est remplacé, et dans `resetCombatant` |
| | Avant le `PivotTo` de fin de knockback | `placed(key, "Correction", expected)` |
| `Fighters/FighterService.luau` | `world.moveTo`, avant `PivotTo` | `placed(key, "Ability", p)` : un seul point couvre M-08 à M-12 |
| `Match/MatchService.luau` | `pivot`, avant `PivotTo` | `placed(player, "Placement", position)` : un seul point couvre M-14 à M-19 |
| | `pushOut`, avant `PivotTo` | `placed(player, "DiscPush", destination)` |
| T-019, `Services/Training/**` | Tout déplacement d'un **joueur** décidé par le Training | `placed` ou `open`. Les mannequins n'appellent rien |
| T-020 | — | Aucun appel ; expose `v_ref` (§8.5) |
| T-023 | Corrections de la boucle | `placed(player, "Correction", dernière position valide)` |

Le Runtime (`Shared/Fighters`) ne change pas : `world.moveTo` ignore la nature du déplacement, d'où le type générique `Ability`. Lui passer le type serait une évolution du contrat `World` de T-010, à demander à AG-00.

### 8.7 Lecteur : règles imposées à la boucle de T-023

Notations :
- `p(t)` : position serveur relevée toutes les `Δ` secondes ;
- `W` : fenêtre de la règle de vitesse ;
- `B(a, b)` : somme des budgets dont la fenêtre chevauche `]a ; b]` ;
- `P(a, b)` : somme des vecteurs « destination − origine » des poses faites dans `]a ; b]`.

Valeurs proposées, dans `Config.Security.MoveCheck` (`[EQ-proposé]`) :
- `SampleInterval` : `Δ` = 0,1 s (10 Hz, S-09) ;
- `SpeedWindow` : `W` = 1 s (CdCF) ;
- `LatencyAllowance` : `L` = 0,35 s (aller-retour de 300 ms de RG-ADM-05, plus 50 ms de gigue) ;
- `PlacementMargin` : 2 studs ;
- `EpisodeWindow` : 1 s.

Règles :
1. **Déplacement d'auteur client** : `δ(a, b) = p(b) − p(a) − P(a, b)`.
2. **Vitesse** (`SpeedExceeded`) : le joueur est marqué si `|δ_h(b − W, b)| > max v_ref × SpeedTolerance × W + B(b − W, b)`.
3. **Téléportation** (`Teleport`) : le joueur est marqué si `|δ(t − Δ, t)| > TeleportDistance + B(t − Δ, t)`. Si l'intervalle réel entre deux relevés dépasse 2 `Δ` (serveur ralenti), seule la règle de vitesse juge.
4. **Stabilisation après une pose**, pendant `L`. On note `R = max v_ref × SpeedTolerance × L + PlacementMargin` :
   - un relevé à moins de `R` de l'**origine** est écarté, sans point ni changement de référence : c'est une position ancienne encore en transit ;
   - un relevé à moins de `R` de la destination est accepté.
5. **Épinglage** : un intervalle dont une extrémité est épinglée (`Pin.isPinned`, relevé à chaque échantillon) est d'autorité serveur. Il n'est pas jugé, et la référence devient la position courante.
6. **Décision différée** d'au moins `L` : une exemption ouverte juste après le mouvement observé (cas du dash prédit) est ainsi connue avant le jugement.
7. **Contrôle propre** (`Dash`) : dans sa fenêtre, la boucle n'émet pas `SpeedExceeded`, puisque `DashService` le fait. La règle de téléportation reste active, budget compris.
8. **Un épisode, un décompte** : au plus un `Teleport` et un `SpeedExceeded` par joueur et par `EpisodeWindow`, toutes sources confondues (boucle, `arena_bounds`, `dash_distance`).
9. **Nouveau personnage** (`CharacterAdded`) : l'état est remis à zéro, et le premier relevé sert de référence.
10. Seuls les personnages de joueurs sont surveillés.

### 8.8 Aucune exemption ouverte par le client

- `MoveExempt` est sous `ServerScriptService` : un client ne peut ni le charger ni l'appeler. Aucun Remote n'ouvre, ne ferme ni ne prolonge une exemption.
- Chaque ouverture suit une décision serveur déjà validée :
  - intention de dash acceptée (état, verrou global de 0,4 s, cooldown) ;
  - coup appliqué par `applyHit` ;
  - destination calculée par le serveur (`teleportDestination`, `aimPoint`, `Layout`).
- Distances et durées viennent de `Config` et du plan serveur, jamais d'un champ du payload. Elles sont bornées par type.
- L'horloge est celle du serveur. Aucun horodatage client n'est lu.
- Au mieux, un client tricheur obtient le budget de son propre dash, que reçoit aussi un joueur honnête. La direction n'en est pas contrôlée, comme dans le contrôle E2 actuel (point ouvert 4).

### 8.9 Cas chiffré de RG-ADM-05

Void Sorcerer, aller-retour de 300 ms (150 ms par sens), course à 24 studs/s (T-020). Enchaînement : course, Pas du Néant (30 studs), dash offensif dès le retour en `Neutral` (19,2 studs d'un coup, puis 4,8), course. Détail du calcul : preuves, §4.

| Mesure | Sans exemption | Avec le contrat |
|---|---|---|
| Déplacement sur 1 s (borne 36) | 65,5 : `SpeedExceeded` (15 points) | 37,7 d'auteur client dans la fenêtre du dash, pour une borne de 36 + 28,8 = 64,8 ; 24 hors fenêtre |
| Déplacement en 0,1 s (borne 30) | 32,4 (Pas du Néant et course) : `Teleport` (40 points) | 2,4 sur l'intervalle du Pas du Néant ; 24,5 sur celui du saut du dash, pour une borne de 58,8 |
| Points de la boucle | 55 en un seul enchaînement, au-dessus des 50 de RG-ADM-05 | 0 |

**Constat F-1, hors du contrat, à traiter avant que T-023 additionne les points.** Le contrôle de fin de dash existant (`reportDashEnd`, FON-DSH-001 E2) mesure 29,5 studs pour une limite de 28,8 quand le Remote est traité avant la position de la même trame.
- Cause : le dash du client dure 0,07 s, puis le client court encore 0,23 s, jusqu'à ce que `WalkSpeed` = 0 (état `Dashing`) lui parvienne.
- Effet : 15 points et un recul de 5,5 studs à chaque dash concerné. Si chaque dash l'est, un dash toutes les 4 à 7 s porte le score au-dessus de 100 en 35 à 90 s, malgré la baisse d'1 point par seconde : un joueur honnête serait expulsé.
- Conditions : un dash offensif du Void Sorcerer pendant la course de T-020 (à 16 studs/s, on mesure 27,7, sous la limite), avec un aller-retour supérieur à environ 270 ms. Le Pas du Néant n'est pas nécessaire.
- Proposition : limite = `planned × 1,2 + max v_ref × L`, soit 37,2 ici. Un dash de 80 studs reste marqué (CA-ADM-002-1). Cette interprétation de E2 revient à AG-00.

### 8.10 Tests attendus côté T-023

1. Chaque ligne M-01 à M-24, jouée sous Lune avec la doublure du monde, aux valeurs extrêmes du §8.2, à 0 et à 300 ms d'aller-retour : **0 point**.
2. Cas chiffré du §8.9 : 0 point.
3. Hors exemption : 31 studs en un relevé sont marqués `Teleport` ; 37 studs nets en 1 s, à 24 studs/s de référence, sont marqués `SpeedExceeded`.
4. Dans une fenêtre, un déplacement qui dépasse le budget est marqué. Le dash de 80 studs de CA-ADM-002-1 est marqué une seule fois (règle 8).
5. Pose : le retour d'une position ancienne pendant la stabilisation n'est pas marqué. Une position éloignée à la fois de l'origine et de la destination est marquée.
6. Cumul de deux budgets, fin anticipée, type inconnu (erreur), mannequin ignoré, `untilT` et `maxDistance` ramenés à la borne du type.
7. Contrôle statique :
   - aucun `PivotTo` ni `LinearVelocity` sur un personnage de joueur sous `src/server/` sans appel à `MoveExempt` dans la même fonction (mannequins et carte exceptés) ;
   - aucune référence à `MoveExempt` sous `src/client/` ni dans `Net/Remotes.luau`.
8. Mutations : budget ignoré, pose ignorée, règle d'épinglage retirée, décision non différée, `v_ref` prise sans maximum glissant.
9. Scénario Studio : M-08 à 300 ms simulées, et retour d'une position ancienne après un `PivotTo` serveur (point ouvert 1).

### 8.11 Signal de suspicion : émetteurs admis (point ouvert 1 du §7.7 des preuves de T-011)

**Confirmé, sous conditions.** `CombatApi.Suspicion` est le point d'émission unique des suspicions décidées par le serveur. Le score de T-023 s'y abonne, en plus de `NetServer.onReject`. Émetteurs admis :
- `CombatService` (`Session._suspect`), avec les motifs de `Combat.Tech.SuspicionReasons` ;
- `MatchService` (`suspect`), catégorie `Teleport`, motif `arena_bounds` (`Pvp.Tech.BoundsSuspicion`) ;
- la boucle anti-mouvement de T-023.

Sources : la revue AG-10 de T-011, section « Revue ciblée du 22/12/2026 », §C, N-01, N-02 et N-08.

**Règles valables pour tout émetteur :**
1. La signature ne change pas : `(player, category, points, reason)`. `category` est une clé de `Config.Security.Points`, et `points` vaut `Config.Security.Points[category]`. Le score recalcule les points à partir de la catégorie, et ne lit `points` qu'à titre indicatif.
2. Une émission suit une décision serveur, et une seule par épisode. Un signal qui se répète à chaque relevé tant que la situation dure n'est pas admis.
3. **Un abonné d'un signal de `CombatApi` ne cède jamais la main** (N-08) : aucune attente, aucun appel au DataStore ni au réseau dans l'abonnement. Il délègue par `task.spawn`. `Signal.Fire` appelle les abonnés de façon synchrone, et un `pcall` peut céder la main en Luau : un abonné qui attend suspendrait l'émetteur, ici le relevé de tous les joueurs. La règle complète le contrat 2 d'AG-00 (aucun `clearFor` dans un abonné) et vaut aussi pour `KO`, `DamageDealt` et `Parried`.

**Règles propres à `arena_bounds` (`MatchService`) :**

4. **Émission au seul passage de dedans à dehors** (N-01). `MatchService` retient par joueur l'état du relevé précédent et le dernier point valide dans les limites. Il oublie les deux au départ du joueur et à chaque nouveau personnage. Le joueur reste replacé à chaque relevé où il est dehors. Après une réapparition, l'état précédent est inconnu : le joueur est replacé sans signal, ce qui neutralise aussi N-02.
5. **Seuil de 30 studs** (§C de la revue). Le signal n'est émis que si l'écart entre la position hors limites et le dernier point valide atteint `Security.TeleportDistance` (30). En dessous, le joueur est replacé sans points ; la boucle anti-mouvement juge la vitesse. La catégorie `Teleport` reste ainsi conforme à la définition de FON-ADM-002 (« plus de 30 studs en une frame »).
6. **Pas de points après un déplacement scripté.** Aucun point `arena_bounds` si une exemption a touché le joueur dans les `PollInterval` + `L` précédant le constat (`MoveExempt.isExempt` sur cet intervalle), quelle que soit l'action en cause : la sienne, ou celle d'un adversaire. Le joueur est replacé, et le constat journalisé. C'est le faux positif relevé par AG-10 : un Grappin lancé par un client modifié tire une victime honnête hors du mur, et c'est la victime qui est signalée. Avec 40 points toutes les 13 s, un tricheur pourrait la faire expulser.
7. Le replacement M-15 se déclare comme une pose `Placement` (§8.6). Le retour n'est donc pas recompté par la boucle, et la règle 8 du §8.7 fusionne `arena_bounds` avec le `Teleport` de la boucle pour une même sortie.
8. **Conditions avant que T-023 compte ces points** : N-01 et N-02 de la revue de T-011, et N-01 de la revue de T-010, corrigés. `BoundsMargin` reste à 6 tant que N-01 de T-010 est ouvert : le Poing Colosse honnête pose sa victime 1 stud sous le seuil. D'ici là, le signal ne sert que de ligne de journal, ce qui est le cas aujourd'hui, faute d'abonné.
9. L'en-tête de `CombatApi.luau` (« fiche ADM ») sera complété sous T-023 par la liste des émetteurs et la règle 3. Rien n'est à changer avant.

**Catégorie : défaut réversible, décision hors AG-03.** Par défaut, on garde `Teleport` (40 points), avec les règles 4 à 6, sans toucher au tableau de FON-ADM-002. AG-00 confirme ce défaut. Créer une catégorie propre à la sortie d'arène modifierait le tableau `[EQ]` de FON-ADM-002 : cette décision reviendrait au **propriétaire** (point ouvert 8 du §8.12).

### 8.12 Points ouverts du contrat

| # | Sujet | Suite |
|---|---|---|
| 1 | Après un `PivotTo` serveur sur un personnage possédé par le client, le serveur peut-il revoir un instant l'ancienne position ? La page « Network ownership » de la documentation Roblox (consultée le 22/12/2026) ne le dit pas. Le contrat tolère ce cas (règle 4 du §8.7) | Scénario Studio sous T-023 ; S-09 de la revue de T-010 |
| 2 | F-1 : limite du contrôle de fin de dash à 300 ms, avec la course | AG-00 (interprétation de E2), avant que T-023 n'active le score |
| 3 | `MotionEndGrace` (0,15 s) est plus court que l'aller-retour de 300 ms. La correction de fin de knockback (RG-CBT-10) part donc avant la fin du mouvement côté client : elle pose le personnage à l'arrivée prévue, sans points | Déclarée comme pose `Correction` ; à mesurer (AG-12) |
| 4 | La direction d'un budget n'est pas contrôlée. Le résidu est le même que celui du contrôle E2 actuel | Champ facultatif `direction`, à étudier après mesure (AG-10) |
| 5 | Emplacement de la configuration de sécurité (S-11 de T-005). Défaut retenu : `Config.Security`, partagé, selon la convention du §2. Passer côté serveur demande de modifier `check_source.py` | AG-00 |
| 6 | Inventaire à reprendre si un déplacement change avant T-023 : lot 2 bis de T-010 (N-01 : M-10 et M-12 partiront de `cast.origin`, coupés au mur, donc plus courts, par le même point d'appel), T-019, T-020, T-024, la Fosse | AG-09 refait la recherche au démarrage de T-023 |
| 7 | Valeurs `[EQ-proposé]` du §8.4 et du §8.7 | Revue AG-10 ; mesure AG-12 (V-03 de T-018, CA-ADM-002-2) |
