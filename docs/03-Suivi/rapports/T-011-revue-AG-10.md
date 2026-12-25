# T-011 — Revue sécurité et performance (AG-10)

| Champ | Valeur |
|---|---|
| Tâche | T-011 (FON-HUB-001 version grise, FON-HUB-002, FON-HUB-004, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002) |
| Agent | AG-10 |
| Date | 20/12/2026 |
| Version revue | branche `dev`, commit `beb1994` (aucun écart entre `HEAD` et l'arbre de travail sous `src/`, `tests/`, `tools/` au moment de la revue) |
| Périmètre lu | `src/server/Services/Match/MatchService.luau`, `src/server/World/GreyMap.luau`, `src/client/Controllers/Match/MatchController.luau`, `src/shared/Match/*` (`Matchmaker`, `ArenaPool`, `MatchFlow`, `Round`, `Mvp`, `Rewards`, `Registry`, `CombatLink`, `Layout`, `Training`), `Config/Pvp.luau`, `Config/Mvp.luau`, `Net/Remotes`, `Net/Server`, `Config/Net` ; en lecture pour les interfaces : `CombatApi`, `CombatService` (`prepareCharacter`, `addPlayerCharacter`, implémentation de l'API), `Combat/Session` et `Combat/Fighter` (`enabled`, `reset`, `kill`), `FighterService` (`setPinned`, `clearFor`, `inCinematic`), `Fighters/Runtime` (`step`, `clearFor`) ; preuves `T-011-preuves.md` ; contrôle `T-011-controle-AG-09.md` (pour éviter les doublons) ; références `T-005-revue-AG-10.md`, `T-010-revue-AG-10.md` |
| Méthode | Revue statique, plus essais et micro-banc sous Lune **dans une copie du dépôt** placée dans le dossier temporaire de session (`git archive HEAD`). Aucun essai dans l'arbre de travail. Aucun code modifié. |
| Limite | Aucune mesure en jeu (pas de Studio) : CPU, mémoire, réseau et FPS sont NON MESURÉS en conditions réelles ; les chiffres du §3 sont des estimations, sauf la partie pure du relevé et du pas des matchs (mesurée sous Lune). |
| Statut proposé | À CORRIGER (4 constats MAJEURS ; la couche réseau des deux Remotes est, elle, conforme) |

## 0. Synthèse

| Gravité | Nombre | Constats |
|---|---|---|
| CRITIQUE | 0 | aucun |
| MAJEUR | 4 | S-01, S-02 (confirmés sous Lune), S-03 (exploit, lecture), S-04 (NON TESTÉ, Studio) |
| MINEUR | 9 | S-05 à S-13 (S-07 passe MAJEUR s'il se confirme dans Studio) |

Les deux Remotes de T-011 sont sains. `MatchClientReady` et `MvpSkip` ont un schéma strict et un débit borné. Le serveur revérifie le match du joueur à partir de son propre registre. Rejeux, matchs étrangers et joueurs hors match sont ignorés (essai E3). Aucune entrée client ne décide du lancement, de l'arène, de l'équipe, du score, du MVP ni des gains. Les défauts trouvés portent sur trois points :

1. **La robustesse de l'exécution des commandes.** Une erreur fait perdre `Release` et `ReturnToHub` pour tous les matchs du même pas (S-01). Une cinématique sans fin bloque l'arène indéfiniment (S-02).
2. **Les limites de l'arène**, que le serveur ne fait pas respecter (S-03).
3. **L'ancrage**, partagé sans coordination avec T-010, et la propriété réseau après le désancrage (S-04).

## 1. Points vérifiés conformes

| Point | Constat |
|---|---|
| Schémas | `MatchClientReady { matchId = chaîne ≤ 64 }` et `MvpSkip { matchId = chaîne ≤ 64 }` (`Net/Remotes`). Un seul argument, champ en trop refusé, type vérifié par `Guard` avant le handler. Aucun Remote ajouté par T-011. |
| Débits | `MatchClientReady` 3 / 2 par s, `MvpSkip` 2 / 1, plafond global 20/s (T-005). Besoin légitime : 1 message par match. Coût du handler : O(1). Verdict T-005 §2 inchangé : OK. |
| Revérification serveur | Les deux handlers appellent `registry:matchOf(player.UserId)` (registre serveur), puis comparent `flow.matchId == payload.matchId`. `markReady` n'agit que sur un membre présent. `skip` exige la phase `MvpCeremony`, `now ≥ skipAt` sur l'horloge serveur, un membre présent et `resultsSent == false`, ce qui rend l'appel idempotent. |
| Client qui ment ou rejoue | Essai E3 : un autre `matchId` est ignoré, un joueur hors match est ignoré, un rejeu après la fin (joueur détaché) est ignoré, et `MvpSkip` hors cérémonie ne produit aucune commande. Un `MatchClientReady` mensonger ne fait qu'avancer le début du match pour ce joueur, sans aucun avantage (voir aussi S-09). |
| Autorité du serveur | Aucun Remote ne permet de démarrer un match, de choisir une arène ou une équipe. Le lancement vient seulement de `Matchmaker.step`. L'arène est réservée par `ArenaPool.reserve`, une opération atomique sans rendement de la main. L'équipe suit l'ordre d'inscription. Le score, le MVP et les gains sont calculés à partir de `CombatApi.KO` et `DamageDealt`, dont les montants sont calculés par le serveur, et seulement entre membres du même match (`Registry.routeKO` et `routeDamage`). Un tueur extérieur au match n'est pas crédité. |
| Fin de match | Le drapeau `ended` est posé avant les gains (RG-PVP-10). `Release` est émis une seule fois par chemin : `Abandoned`, ou fin de `EndScreen`. AG-09 AN-03 demande un test direct de double fin. |
| File | Un seul `p.disc` par joueur, et les disques sont espacés de 80 studs (rayon ≤ 10) : être sur deux disques à la fois est impossible. Une déconnexion pendant le décompte donne `CountdownCancelled` (test MatchQueue). Une déconnexion en `ArenaWait` retire le disque de la file d'attente. Inscription, décompte et lancement se font dans le même relevé, de façon synchrone. |
| Gel et intentions | M1, lourde, garde, dash, capacités et ultime refusent toutes l'action quand `enabled == false` (`Fighter.tryM1`, `tryHeavy`, `setBlock`, `canAct`, `DashRules`). `Fighter.reset` ne touche pas `enabled` : une réapparition ne réactive donc pas le combat. Côté client, une modification de `Anchored` sur sa propre racine n'est pas répliquée. Une racine ancrée par le serveur est simulée par le serveur. La table `frozen` est réappliquée à `CharacterAdded` et purgée à `PlayerRemoving`. |
| Notifications | `MatchEvent` n'est envoyé qu'aux joueurs concernés (`to`, `presentIds`, membres du disque) ; aucun `fireAll`. `Results` ne contient que les gains du destinataire. `Notify` ne transporte que des clés de traduction. Aucun secret ni aucune valeur de configuration serveur n'est transmis. |
| Nettoyage des attributs | `sendToHub` efface `UB_MatchId` et `UB_Team` et remet `UB_Context = "Hub"`, sur les chemins `Remove` (RG-PVP-08) et `ReturnToHub`. `UB_DiscId` est effacé au lancement et à `Unregistered`. Une exception est décrite en S-01. |
| Fuites (hors S-01, S-02, S-06) | Matchs retirés du registre à `Done`. Présences du Matchmaker et table `frozen` purgées à `PlayerRemoving`. Nombre fixe de connexions : 2 `CombatLink`, 1 `DamageDealt` Training, 1 `Heartbeat`, 1 boucle de relevé. La carte est construite une seule fois. Aucune instance n'est créée par match, sauf un objet `Animation` (voir S-11). |
| Isolation des boucles | `stepMatches`, `poll` et `stepTraining` sont chacun sous `pcall`, ce qui est mieux que `Fighters/Runtime` (T-010 S-06). L'isolation reste cependant trop large (S-01). |
| Journal | `HttpService:JSONEncode` sous `pcall` : un `DisplayName` contenant un retour à la ligne ou des guillemets est échappé, donc pas d'injection de lignes. Voir S-10 pour le contenu. |

## 2. Constats

### S-01 — MAJEUR — Une erreur pendant l'exécution des commandes perd `Release` et `ReturnToHub`, pour ce match et pour les suivants du même pas (confirmé, essai E2)

- **Constat** : `Registry.stepAll` (l. 113-124) fait avancer **tous** les matchs et retire les matchs `Done` du registre **avant** que `MatchService.stepMatches` (l. 511-517) exécute leurs commandes. Les commandes d'un match ne sont plus disponibles nulle part une fois prises dans `outbox`. Toute l'exécution tient dans un seul `pcall(stepMatches)`. Une erreur dans la commande d'un match interrompt donc la boucle, et toutes les commandes restantes de ce match et des matchs suivants pour ce pas sont **perdues définitivement**. Sources d'erreur plausibles dans `executeCommands`, hors de tout `pcall` :
  - `FighterService.clearFor` (`ResetRound`, `sendToHub`). Il appelle `Runtime.clearFor` puis `cancel` et des appels au monde (`PivotTo`, `setPinned`, `emit`). T-010 S-06 n'est pas corrigé : aucun `pcall` dans `Fighters/Runtime.luau`.
  - `player:LoadCharacter()`.
  - `NetServer.fire`.
- **Conséquences** : arène jamais libérée (après 3 incidents, les arènes Duel A1, A2 et A4 sont toutes perdues et toutes les files restent en `ArenaWait` jusqu'au redémarrage du serveur). Second joueur jamais renvoyé au hub : il reste **ancré** dans l'arène, avec `UB_MatchId` et `UB_Team` posés. Comme `UB_MatchId` est posé, `MatchController` laisse « Reset » désactivé : le joueur n'a aucun moyen de sortir sans quitter le jeu. Le même schéma touche `poll` : une erreur sur un joueur saute le relevé des joueurs suivants et `matchmaker:step` pour ce tick.
- **Reproduction (Lune, copie)** : `tests/AG10_T011.luau` E2. Deux matchs se terminent dans le même pas, et l'exécuteur simulé lève une erreur à la remise au hub du joueur 1. Résultat : `matchs au registre = 0 ; arènes non libérées = {A1=m1, A2=m2} ; joueur 2 renvoyé au hub = false ; joueur 3 = false`. L'erreur d'**un** match a fait perdre l'arène de **l'autre**.
- **Correctif proposé (AG-04)** :
  1. Dans `stepMatches`, exécuter les commandes de **chaque match** dans son propre `pcall`.
  2. Dans `executeCommands`, protéger chaque joueur (`sendToHub`, `ResetRound`) et chaque commande dans un `pcall`. `FighterService.clearFor` passe par un appel protégé, comme `combatCall`.
  3. Rendre `Release` et le détachement indépendants des erreurs : les traiter en dernier, hors de la boucle protégée, ou les rejouer si l'exécution a échoué.
  4. Dans `poll`, protéger chaque joueur dans un `pcall`.
  5. Test Lune : un exécuteur qui lève une erreur sur un joueur ; les autres matchs et la libération des arènes restent intacts. Pour le rendre testable, extraire l'exécution dans un module pur avec une doublure du monde.

### S-02 — MAJEUR — Attente de cinématique sans borne : round jamais résolu, arène jamais libérée (confirmé, essai E1)

- **Constat** : `MatchFlow._evaluate` (l. 227-230) sort immédiatement tant que `probe.cinematic()` vaut vrai, et le chrono du round n'est alors plus évalué. Aucune borne de temps n'existe. La sonde (`MatchService.probeFor`) renvoie vrai si `FighterService.inCinematic(player)` est vrai, ou si `CombatApi.getState(player) == "Cinematic"`. Or T-010 S-06 est toujours ouvert. Une erreur dans un comportement laisse l'action dans `self.casts`, donc `inCinematic` reste vrai pour toujours. `cancel` ne restaure pas non plus l'état `Cinematic` des participants.
- **Conséquences** : le match reste en `Fighting` indéfiniment. Les KO sont notés dans `pendingKO` mais jamais résolus. Il n'y a ni fin, ni MVP, ni retour, ni `Release`, jusqu'au départ de l'un des joueurs : le forfait est le seul chemin évalué avant `_evaluate`. Aucune commande ne permet de quitter un match.
- **Reproduction (Lune, copie)** : E1, sonde `cinematic` toujours vraie, `RoundDuration = 90 s`. Résultat : `après 3 600 s : phase Fighting, RoundEnd = 0`.
- **Correctif proposé** :
  1. `Pvp.Flow.CinematicHoldMax` `[EQ-proposé]`, égal à la plus longue cinématique d'ultime de `Config.Fighters` plus 2 s. Au-delà, `_evaluate` ignore la sonde et journalise.
  2. Un chien de garde par match, `Pvp.Flow.MatchMaxDuration` `[EQ-proposé]`, d'environ `LoadKickAfter + MaxRounds × (Preparation + RoundDuration + RoundEndAnnounce) + MaxDuration + EndScreenDuration + marge`, soit environ 540 s avec la configuration actuelle. Au-delà : fin `Draw` (ou `Abandoned`), retour au hub et `Release`.
  3. Corriger T-010 S-06 (AG-04).
  4. Test Lune : la sonde de cinématique toujours vraie conduit à une fin au plus tard à `CinematicHoldMax` après le chrono.

### S-03 — MAJEUR — Le serveur ne fait pas respecter les limites de l'arène : fuite hors de l'arène et intrusion (exploit, CA-HUB-004-2)

- **Constat** : le relevé (`poll`, l. 460-468) ne contrôle que la **hauteur** : `Y < centre − CatchDepth` donne `placeInArena`. Les murs invisibles et le plafond (`GreyMap.buildArena`) arrêtent un joueur honnête. Mais le client possède la physique de son personnage, et aucune boucle anti-mouvement n'existe (T-005 S-09, fiche ADM). Un client modifié peut donc se placer n'importe où, et le serveur l'accepte.
- **Reproduction (exploit)** : J1 touche J2 une fois, ce qui lui donne l'avantage aux PV, puis se téléporte côté client à 500 studs de l'arène, ou dans le hub. J2 ne peut plus l'atteindre. À 90 s, `Timeout` : J1 gagne le round au pourcentage de PV (`TimeoutRule = HighestHpPercent`). Deux fois de suite, J1 gagne le match, le MVP et les gains. Inversement, un joueur du hub qui se téléporte dans une arène ne peut ni frapper ni être frappé (ciblage par `UB_MatchId`), mais il peut bloquer ou pousser les combattants par collision.
- **Correctif proposé (local à `poll`, coût : un test de rectangle par joueur et par relevé)** :
  - Pour un membre du match : s'il est hors du carré de l'arène (`arena.size / 2 + Pvp.Arenas.BoundsMargin` `[EQ-proposé]`, environ 6 studs) ou au-dessus de `CeilingHeight`, appliquer `placeInArena` et émettre un signal de suspicion destiné à la future fiche ADM (`CombatApi.Suspicion`, catégorie `Teleport`).
  - Pour un joueur sans match dans le carré d'une arène : le renvoyer à un point d'apparition du hub.
  - Scénario Studio : depuis la barre de commande **client**, `game.Players.LocalPlayer.Character:PivotTo(CFrame.new(0, 10, 0))` pendant un round. Attendu après correctif : replacé dans l'arène en ≤ 0,25 s. Aujourd'hui : il reste dans le hub.

### S-04 — MAJEUR (NON TESTÉ, Studio) — Ancrage partagé avec T-010 sans coordination ; propriété réseau non rétablie ; capacités non nettoyées à la fin du match

- **Constat** :
  1. `MatchService.setFrozen` (l. 126-132) et `FighterService.setPinned` (l. 198-205) écrivent tous deux `HumanoidRootPart.Anchored`, sans compteur ni propriétaire (même défaut que T-010 S-04, désormais entre deux services).
  2. `MatchFlow._finish` émet `Freeze` mais **aucun** `clearFor`. Les actions en cours survivent dans la cérémonie : Grappin, Ressort Météore, cinématique d'un ultime interrompue par un forfait, orbes, marquages. Leur `unpin` remet `Anchored = false` pendant la cérémonie. Le joueur peut alors quitter le podium, et un `moveTo` de T-010 peut le déplacer.
  3. Après `Anchored = false`, au début de chaque round, la propriété réseau repasse en attribution automatique. Elle devrait revenir au joueur pour un personnage, mais rien ne le garantit dans le code. Le cas est le même que T-010 S-03, à ceci près qu'il se produit **à chaque round de chaque match**.
- **Conséquences si confirmé** : à-coups ou perte de contrôle au début du combat. Si la propriété passe à un autre client, celui-ci simule la physique de son adversaire (risque de « fling »).
- **Correctif proposé** :
  1. Un seul point d'ancrage côté serveur, par exemple un module `Pin` avec un compteur et le motif de chaque demande (`MatchFreeze`, `FighterPin`), utilisé par les deux services. On ne désancre que lorsque le compteur revient à 0.
  2. Au désancrage final : `pcall(root.SetNetworkOwner, root, player)`.
  3. Dans `_finish`, une commande `ClearAbilities` (`FighterService.clearFor` des présents) avant `Freeze`.
- **Essai Studio** : au `RoundStart`, afficher dans la console serveur `root:GetNetworkOwner()` pour J1 et J2 (attendu : chacun son propre joueur). Fermer le client de J2 pendant un Grappin de J1, puis afficher `root.Anchored` de J1 pendant la cérémonie (attendu : `true`).

### S-05 — MINEUR — Retour sur le serveur avant la fin du match : le joueur est téléporté dans l'arène de l'ancien match et y reste (confirmé, essai E8)

- **Constat** : `onPlayerRemoving` appelle `registry:routeLeave` (le membre passe à `present = false`), mais ne détache pas le joueur. `matchOf(userId)` renvoie donc encore le match jusqu'à `Done`. Si le même `UserId` revient pendant cette fenêtre, `onCharacterAdded` (l. 547-553) fait `placeInArena`, ce qui le téléporte dans l'arène pendant la cérémonie ou l'écran de fin de son adversaire. `ReturnToHub` ne concerne que les présents : il n'est donc pas renvoyé. Il reste dans l'arène fermée jusqu'à un « Reset », qui est disponible puisque `UB_MatchId` n'est pas posé sur le nouveau `Player`. Il ne peut pas non plus rejoindre une file (`eligible = false` tant que le match existe).
- **Mesure (Lune, copie)** : `tests/AG10_T011_rejoin.luau`. `matchOf(2)` reste le match pendant **16,8 s** après le départ, et `ReturnToHub = {1}`.
- **Correctif proposé** : `registry:detach(userId)` dans `onPlayerRemoving`, après `routeLeave`. Dans `onCharacterAdded` et `poll`, exiger `flow:isMember(userId)`, une méthode qui existe mais n'est pas utilisée.

### S-06 — MINEUR maintenant, bloquant pour la vague B — RG-PVP-15 côté client seulement ; anti-farm contournable par entente ; historique en mémoire jamais purgé

- **Constat** :
  1. RG-PVP-15 n'est appliqué que par `SetCore("ResetButtonCallback")` (AG-09 AN-04). Un client modifié peut tuer son propre Humanoid, ce qui revient au « Reset » par défaut. Le serveur reçoit `Died`, qui devient `environmentalKO` : le KO est crédité au dernier attaquant selon l'historique, ou à personne. Ce chemin ne donne aucun avantage en combat : on perd son propre round. Il sert en revanche à l'entente entre deux comptes.
  2. L'anti-farm (RG-PVP-02) se contourne facilement : 31 s de combat et 10 dégâts infligés par le perdant suffisent pour obtenir les gains complets. Après 5 matchs contre le même adversaire, les gains sont seulement divisés par 2, jamais annulés. Et l'historique est **propre à l'instance et en mémoire** (`Rewards.newHistory()`) : il suffit de changer de serveur pour le remettre à zéro.
  3. `History._pairs` n'est purgé que lorsque la **même** paire se recroise. Une paire qui ne se revoit pas reste en mémoire jusqu'à l'arrêt du serveur.
- **Essais (Lune, copie)** :
  - E4 : `1er match : 150 XP / 25 éclats (none) ; 51e match contre le même adversaire : 75 XP / 12 éclats (halved)`.
  - E7 : une auto-élimination immédiate est bien neutralisée (`fin à 10,1 s`, `0 XP (antifarm)`), mais elle ne l'est plus au-delà de 30 s.
  - E5 : `5000 paires gardées après 5000 s (fenêtre 3600 s)`.
- **Impact aujourd'hui** : nul pour la devise, car les gains ne sont pas attribués (P-04). Mémoire : environ 100 à 150 octets par paire, pour au plus environ 200 matchs/h par instance, soit ≤ 0,7 Mo/jour. C'est négligeable, mais sans borne.
- **Correctif proposé** :
  - Avant la vague B (AG-02 et AG-00 pour la règle, AG-04 pour le code) : compteur par paire persistant (profil ou MemoryStore), et non par instance. Un KO sans tueur en match (auto-élimination) est journalisé et pris en compte par l'anti-farm. Décision à prendre sur RG-PVP-15 côté serveur : soit accepter le comportement actuel (AN-04), soit traiter une mort sans coup en match comme un abandon.
  - Purge immédiate de `History` : retirer les dates hors fenêtre à chaque `record`, et parcourir toutes les paires une fois par fenêtre.

### S-07 — MINEUR (MAJEUR si confirmé, NON TESTÉ) — Mort, `LoadCharacter` et réapparition automatique : remise à neuf possible en plein round

- **Constat** :
  1. Pour les joueurs, `CombatService.prepareCharacter` ne désactive pas l'état `Dead`. Un KO écrit `Health = 0`, ce qui tue l'Humanoid.
  2. Dans `ResetRound` (l. 262-279), `resetCombatant` est appelé **avant** le test `humanoid.Health <= 0`. La remise à neuf déclenche, de façon synchrone (`Signal` synchrone), `onChanged("Hp")`, qui écrit `Health = 100` sur l'Humanoid mort. Si le moteur accepte cette écriture, le test est faux, `LoadCharacter` n'est pas appelé, et le corps mort est simplement déplacé.
  3. `Players.CharacterAutoLoads` n'est réglé nulle part (vrai par défaut), avec `RespawnTime` par défaut à 5 s. Or `RoundEndAnnounce + Preparation` = 2 + 3 = **5 s**. La réapparition automatique tombe donc au début du combat suivant, et peut venir **en plus** d'un `LoadCharacter` déjà fait à + 2 s. Un nouveau `CharacterAdded` en plein combat déclenche `CombatService.addPlayerCharacter`, puis `session:reset(player, true)` : PV, garde et recharges remis à neuf après les premiers échanges.
  4. `LoadCharacter` est appelé au milieu de la boucle de commandes du `Heartbeat`. S'il cède la main (à vérifier), le pas suivant peut s'exécuter pendant que les commandes du pas précédent ne sont pas terminées.
- **Essai Studio** : J1 met J2 KO. Journaliser côté serveur l'heure de chaque `CharacterAdded` de J2 pendant 10 s, et `humanoid:GetState()` juste avant le test de `ResetRound`. Attendu : un seul `CharacterAdded`, à `RoundEnd + 2 s`.
- **Correctif proposé** :
  - Lire l'état de mort **avant** `resetCombatant` (`humanoid:GetState() == Enum.HumanoidStateType.Dead or humanoid.Health <= 0`).
  - Trancher la politique de réapparition : `Players.CharacterAutoLoads = false`, avec une réapparition gérée par le service au hub et en match, ou bien aucun `LoadCharacter` manuel.
  - Lancer `LoadCharacter` dans un `task.spawn`, hors de la boucle de commandes.

### S-08 — MINEUR — L'éligibilité n'est plus revérifiée une fois le joueur inscrit (confirmé, essai E6)

- **Constat** : `Matchmaker.observe` (l. 182-191) sort dès que `p.disc ~= nil`, sans regarder `eligible`. Un joueur mort, ou en `Spawning`, après son inscription reste inscrit et part en match. Ce constat est distinct d'AG-09 AN-06, qui porte sur la liste des états éligibles.
- **Essai** : E6, `lancé à t = 5,75 s avec le joueur 2 inéligible`.
- **Correctif proposé** : désinscrire un joueur inscrit qui devient inéligible pendant plus de `ExitDelay` (motif `not_ready`), ou l'exclure au moment du `_launch`.

### S-09 — MINEUR (NON TESTÉ) — `MatchClientReady` : faux positif possible avec le sol du hub ; RG-PVP-08 neutralisable

- **Constat** : `launch` pose `UB_MatchId` **avant** `placeInArena`. Côté client, `onMatchIdChanged`, puis `startProbe` et `groundBelow`, peut lancer son rayon depuis l'ancienne position, si le changement d'attribut est traité avant le nouveau `CFrame`. Selon le mode des signaux (immédiat ou différé), le rayon trouve alors le sol **du hub** et le message part tout de suite. Le contrôle « arène chargée » n'a plus d'effet. Côté sécurité, un client qui ment n'y gagne rien : il ne fait qu'avancer son propre début.
- **Correctif proposé (client)** : n'accepter qu'un sol descendant de `UB_World/Arenas/<arenaId>`, l'`arenaId` étant reçu dans `MatchEvent Launch` ou porté par un attribut `UB_ArenaId`. Ou bien exiger que la racine soit à moins de quelques studs du point d'équipe.
- **Essai Studio** : journaliser côté client `result.Instance:GetFullName()` au moment de l'envoi.

### S-10 — MINEUR (NON TESTÉ) — Journal `[Match]` : gains indexés par `UserId` numérique ; donnée superflue

- **Constat** :
  1. `record.rewards` est une table indexée par des `UserId`, c'est-à-dire des entiers non consécutifs. Je n'ai pas pu vérifier ce que fait `HttpService:JSONEncode` d'une telle table. S'il lève une erreur, le repli n'imprime que le `matchId`, et la preuve P-04 « gains journalisés » est perdue. S'il produit un tableau tronqué ou vide, les gains disparaissent sans bruit.
  2. Le journal ne contient **aucune donnée sensible** : `UserId` et `DisplayName` sont des identifiants publics de Roblox, et il n'y a ni jeton, ni configuration serveur, ni adresse. Le `DisplayName` est toutefois redondant avec le `UserId` (principe de minimisation).
  3. Volume : environ 0,6 à 0,8 Ko par match ; au plus environ 200 matchs/h par instance (3 arènes Duel, environ 50 s par match au minimum), soit ≤ 160 Ko/h. Acceptable.
- **Essai Studio** : `print(game:GetService("HttpService"):JSONEncode({ [12345] = { xp = 1 } }))`.
- **Correctif proposé** : journaliser `rewards` sous la forme d'un tableau `{ { userId, xp, shards, reason } }`, et retirer `name` des lignes du journal (il reste dans `Results`).

### S-11 — MINEUR — Animation de cérémonie jamais arrêtée ni détruite (inactive aujourd'hui, P-4)

- **Constat** : chaque cérémonie fait `animator:LoadAnimation(Instance.new("Animation")):Play()` sur le personnage du MVP, sans garder la piste. Si l'asset est en boucle, la pose continue au hub, car `sendToHub` ne recharge pas un personnage vivant. Un joueur qui enchaîne les victoires sans mourir accumule des pistes sur le même `Animator` (limite Roblox d'environ 256 pistes chargées).
- **Correctif proposé** : garder la piste, la faire `:Stop()` puis `:Destroy()` à `endAt`, à `Results` ou à `sendToHub`. Charger la piste une seule fois par personnage.

### S-12 — MINEUR — Points de durcissement divers

- **Présence sur un disque** : elle est calculée à partir de la position de la racine, contrôlée par le client. Sans anti-téléportation (T-005 S-09), un client modifié peut s'inscrire depuis n'importe quel point du hub. Gain négligeable (marche évitée), aucun contournement des autres règles.
- **Poussée hors d'un disque complet** : elle se fait par `PivotTo` serveur à 4 Hz sur un personnage possédé par le client. Ce sont des à-coups, et un client modifié peut l'ignorer (même remarque que T-010 S-09). Sans conséquence : le disque reste fermé.
- **`ArenaPool.release(arenaId)`** ne vérifie pas le propriétaire. Un `Release` tardif pourrait libérer une arène réattribuée entre-temps. Aucun chemin actuel ne le fait. Durcissement proposé : `release(arenaId, owner)`, avec la règle « refusé si `owner ≠ matchId` ».
- **`hubSpawnFor`** donne le même point à deux `UserId` égaux modulo 8 (recouvrement à l'arrivée). Effet uniquement visuel.

### S-13 — MINEUR — Coûts et volumes (pas de dépassement estimé ; optimisations faciles)

- `Layout.arenaById` reconstruit la liste des 4 arènes à **chaque** appel : dans `poll` pour chaque joueur en match, dans `teamSpawnOf` et dans `Ceremony`. Il faut la mettre en cache une seule fois.
- `probeFor(flow)` crée deux fermetures par match et par frame, et `stepAll` copie `_order` à chaque frame. Le coût est négligeable (§3).
- `UB_DummyDamage` est répliqué à **tous** les clients à chaque coup sur un mannequin. Pire cas : 20 joueurs à 3 coups/s, soit 60 mises à jour/s × environ 40 octets, environ 2,4 Ko/s par client. C'est sous le seuil d'ENF-PERF-006, mais c'est le premier poste réseau de T-011. Si T-012 n'affiche le compteur qu'à proximité, limiter l'écriture à 10 Hz par mannequin.

## 3. Performance

DP-1 : 100 CCU pour toute l'expérience en Alpha. D-03 et D-18 A : des instances indépendantes de 20 joueurs `[HYP]`, donc au moins 5 serveurs. Le coût par serveur dépend du nombre de joueurs par instance (N_inst), pas du total de CCU. Une colonne « 100 joueurs dans une seule instance » est donnée comme borne de robustesse, même si ce cas n'est pas prévu.

| Poste | Méthode | N_inst = 20 | 100 dans une instance (borne) | Seuil | Verdict |
|---|---|---|---|---|---|
| Relevé des disques (0,25 s), partie pure | **Mesuré** sous Lune (copie, `tests/AG10_T011_bench.luau`, 2 000 relevés) : 2,3 µs par joueur | 47 µs par relevé | 227 à 234 µs par relevé | — | OK |
| Relevé, appels d'API Roblox | Estimé : environ 10 à 12 appels par joueur (`Character`, `FindFirstChild`, `FindFirstChildOfClass`, `Position`, `Health`, `getState`, `GetAttribute`), soit environ 3 à 12 µs | 0,1 à 0,3 ms par relevé, donc 0,4 à 1,2 ms/s (≤ 0,12 % d'un cœur) | 0,5 à 1,5 ms par relevé, sur une frame sur 15 | ENF-PERF-004 : ≥ 50 Hz (20 ms par pas) | OK ; NON MESURÉ en jeu |
| Pas des matchs (chaque `Heartbeat`), partie pure | **Mesuré** : 4 matchs en combat, 8 à 11 µs par frame ; 20 matchs, 41 à 45 µs | < 15 µs | — | idem | OK |
| Pas des matchs, sondes (API) | Estimé : environ 6 à 10 appels par match en combat (`hp` ×2, `inCinematic`, `getState`) | + 10 à 40 µs par frame | — | idem | OK (moins de 0,5 % du budget) |
| Instances de `GreyMap` | Compté par lecture : environ **120 instances**, dont **85 BasePart** et 6 Humanoids de mannequins ; construites **une seule fois** à l'`Init`, aucune par match | 85 parts | identique | RG-HUB-02 : ≤ 8 000 parts | OK (environ 1 % du budget) |
| Réseau par match (`MatchEvent`) | Estimé : `Launch`, `Prep`, `RoundStart`, `KO`, `RoundEnd`, `Score` par round (5 rounds au plus), `MvpStart`, `Results` (environ 0,6 à 1 Ko), `ReturnToHub`, soit environ 15 à 35 messages et 3 à 5 Ko par joueur et par match | < 0,1 Ko/s en moyenne par joueur | identique par joueur | ENF-PERF-006 : ≤ 60 Ko/s `[HYP]` | OK |
| Réseau, attributs | Disques : seulement à chaque changement (quelques fois par seconde au plus, même avec deux joueurs qui montent et descendent exprès). `UB_Context` et `UB_DiscId` : à chaque changement. `UB_DummyDamage` : voir S-13 | ≤ 2,5 Ko/s par client au pire | à revoir si plus de 20 joueurs s'entraînent | idem | OK |
| Mémoire serveur | Registre, présences et `frozen` purgés ; journal du combat plafonné (`JournalMax`) ; seule fuite : `History._pairs` (S-06, ≤ 0,7 Mo/jour) ; arènes perdues sur erreur (S-01, S-02) | — | — | — | OK après S-01, S-02, S-06 |
| FPS client | `MatchController` : un rayon toutes les 0,25 s pendant le chargement seulement, une interpolation de caméra par cérémonie. Coût négligeable | — | — | ENF-PERF-001 / 002 | Non mesuré (SM-1, SM-3) |

## 4. Priorité des corrections (AG-04), puis nouveau contrôle (AG-09)

1. **S-01 et S-02** : correctifs locaux (`MatchService.stepMatches` et `executeCommands`, `MatchFlow._evaluate`, plus un chien de garde de match), testables sous Lune. Tests proposés : un exécuteur qui lève une erreur sur un joueur, puis vérifier que les autres matchs et les arènes ne sont pas touchés ; une sonde de cinématique toujours vraie, puis vérifier que la fin arrive au plus tard à `CinematicHoldMax` ; un match dépassant `MatchMaxDuration`, puis vérifier une fin forcée suivie de `Release`.
2. **S-03** : contrôle des limites dans `poll`. Test Lune possible si le contrôle est extrait dans `Layout` (`Layout.inArena`), puis scénario Studio §2 S-03.
3. **S-04** : module d'ancrage commun et `SetNetworkOwner`, puis `ClearAbilities` dans `_finish`. Vérification dans Studio (`GetNetworkOwner`), à ajouter au scénario de `T-011-preuves.md` §5, étapes 5, 6 et 9.
4. **S-05, S-07, S-08** : petits correctifs (détacher au départ, ordre « mort, puis remise à neuf », politique de réapparition, éligibilité en file). S-07 se vérifie dans Studio.
5. **S-06** : décision AG-02 / AG-00 avant la vague B ; purge de `History` dès maintenant.
6. **S-09 à S-13** : avant SM-3 et SM-4.

Les tests demandés par AG-09 (AN-02 : handlers `MatchClientReady` et `MvpSkip` ; AN-03 : double fin) restent valables. Extraire la vérification des handlers dans une fonction pure permettrait de couvrir aussi l'essai E3.

## 5. Essais exécutés (copie temporaire, 20/12/2026)

Copie : `git archive HEAD` (commit `beb1994`) dans le dossier temporaire de session. Aucun fichier de l'arbre de travail n'a été modifié ni exécuté pour ces essais.

| Commande (dans la copie) | Résultat |
|---|---|
| `tools/bin/lune.exe run tests/run.luau` | 375 réussis, 0 échec (référence inchangée) |
| `lune run tests/AG10_T011.luau` (E1 à E7) | 7 comportements **confirmés** : E1 (S-02), E2 (S-01), E3 (conforme), E4 et E7 (S-06), E5 (S-06), E6 (S-08) |
| `lune run tests/AG10_T011_rejoin.luau` (E8) | `matchOf(2)` reste le match pendant 16,8 s après le départ ; `ReturnToHub = {1}` (S-05) |
| `lune run tests/AG10_T011_bench.luau` | Relevé pur : 2,3 µs par joueur (20 joueurs : environ 47 µs ; 100 joueurs : 227 à 234 µs). Pas pur des matchs : 4 matchs, 8 à 11 µs par frame ; 20 matchs, 41 à 45 µs |

`bash tools/check/run.sh` n'a pas été relancé par AG-10 : d'après le coordinateur, il sort avec le code 0 au commit `beb1994`.

**NON TESTÉ** (Studio ou serveur réel requis) : S-03 (téléportation par le client), S-04 (`GetNetworkOwner`, ancrage pendant la cérémonie), S-07 (nombre de `CharacterAdded` après un KO, écriture de `Health` sur un Humanoid mort, rendement de `LoadCharacter`), S-09 (sol touché par la sonde), S-10 (`JSONEncode` d'une table indexée par `UserId`), contournement de RG-PVP-15 (AN-04), et toutes les mesures en jeu d'ENF-PERF (SM-1, SM-3 et SM-4, par AG-12).

## Revue ciblée du 22/12/2026 (lots 1 et 2)

| Champ | Valeur |
|---|---|
| Version revue | branche `dev`, commit `d97cf4b` (arbre propre pour `src/` et `tests/`) |
| Périmètre | Points 1 à 7 de la consigne AG-00 du 20/12/2026 (S-01 à S-05, S-07, S-08, AN-06) ; contrats 1 à 3 de `Pin` (décision AG-00 du 22/12/2026, N-03 et N-04 de la revue de T-010) ; point ouvert 1 du §7.7 des preuves (signal `arena_bounds`). Lus : `Match/Executor`, `Survey`, `Respawn`, `MatchFlow`, `Registry`, `Matchmaker`, `Layout`, `Round`, `Rewards`, `CombatLink`, `MatchService`, `Config/Pvp`, `Config/Security`, `Fighters/Pin`, `Fighters/PinCounter`, `FighterService` (`moveTo`, `setPinned`, `clearFor`), `Fighters/Runtime` (déplacements scriptés), `CombatService` (recul, `prepareCharacter`, `addPlayerCharacter`), `Combat/Signal`, `GreyMap` (murs, plafond, apparitions), `Lifecycle`, `Main.server` |
| Méthode | Lecture du code, sondes et micro-banc sous Lune **dans une copie** (`git archive HEAD` dans le dossier temporaire de session, dossier `t011r2`). Rien n'a été exécuté ni modifié dans l'arbre de travail. Les constats d'AG-09 (recontrôle du 22/12/2026, RC-01 à RC-08) ne sont pas refaits ; ils sont cités quand ils recoupent les miens |
| Limite | Aucun essai en jeu : tout ce qui touche l'API Roblox (ordre de `CharacterAdded`, rendement de `LoadCharacter`, réplication, propriété réseau, mémoire) reste NON TESTÉ |

### A. État des points de la consigne

| Point | État | Preuve dans le code | Résidu |
|---|---|---|---|
| S-01 | **Corrigé** | `Executor.call` (chaque primitive sous `pcall`), `Executor.run` (chaque commande sous `pcall`, `Release` mis de côté puis exécuté après la boucle), `ReturnToHub` et `Remove` détachent avant de renvoyer ; `Registry.stepAll` isole chaque pas (`error`) ; `Executor.stepAll` isole chaque exécution ; `MatchService` : `fighterCall` (pcall), `poll` (pcall par joueur et pour `matchmaker.step`), `handleQueueEvents` (pcall par évènement), `launch` rend l'arène si le match n'est pas créé. L'essai E2 du 20/12 n'est plus reproductible : l'erreur d'un match ne touche plus l'autre | **N-03** : un pas en erreur perd ses commandes et le match reste bloqué jusqu'au chien de garde (540 s, sonde P4). `spawnDue` n'est pas protégé joueur par joueur : `Respawn.due` marque les joueurs « en cours » **avant** le `LoadCharacter` de l'appelant (sonde P5), donc une erreur au milieu de la boucle laisse les suivants sans réapparition ; même remède que RC-08 (expiration de la demande) |
| S-02 | **Corrigé** | `MatchFlow._cinematicHold` (attente comptée depuis la résolution requise, bornée à `CinematicHoldMax` = 4,5 s, sonde protégée) ; chien de garde en tête de `step`, avant toute autre logique ; `_forceEnd` : nul forcé, résultats, `ReturnToHub`, `Release`, `Done` dans le même pas. Pire cas normal 520,5 s < 540 s (marge 19,5 s). L'essai E1 du 20/12 se termine désormais | Aucun ; la borne haute de `MatchMaxDuration` n'est pas gardée par un test (RC-03 d'AG-09) |
| S-03 | **Corrigé pour le cas décrit** (fuite hors du volume de l'arène, intrus sans match) | `Layout.inArena` et `arenaAt`, `Survey.bounds` (membre vivant seulement), `pollPlayer` (`ReturnToArena` puis `suspect`, `CatchArena` sans signal, `Evict` et `CatchHub` vers la place). La fuite à 500 studs ou dans le hub est rattrapée en ≤ 0,25 s | **N-04** (zones inatteignables à l'intérieur du volume toléré), **N-01** et **N-02** (signal), **N-07** (personnage incomplet). En jeu : NON TESTÉ (étape 6 b) |
| S-04 | **Corrigé dans le code**, NON TESTÉ en jeu | Gel par `Pin.acquire` et `Pin.release` (motif `MatchFreeze`), appariés aux transitions de `setFrozen` ; aucune écriture d'`Anchored` dans `MatchService` (vérifié par `grep`, comme AG-09 R-04) ; `_finish` : `Combat false`, `ClearAbilities`, puis `Freeze` ; `Pin.apply(false)` rend la propriété réseau au joueur au désancrage final | Contrôles `GetNetworkOwner` et `Anchored` au scénario (§7.6 et R.6, étapes 5, 6 et 9) |
| S-05 | **Corrigé** | `onPlayerRemoving` : `routeLeave` puis `detach` ; `Survey.memberFlow` (exige `isMember`) dans `pollPlayer`, `placeCharacter` et `onDied` ; les handlers `MatchClientReady` et `MvpSkip` passent par `matchOf`, qui renvoie `nil` après le détachement. Effet de bord utile : au retour du même `UserId`, `Registry.add` ne lève plus l'assertion « joueur déjà en match » | Aucun |
| S-07 | **Corrigé dans le code**, NON TESTÉ en jeu | `Players.CharacterAutoLoads = false` (`Init`) ; un seul `LoadCharacter` dans `src/` (`spawnCharacter`, sous `pcall`, dans un `task.spawn`) ; mort lue avant `resetCombatant` dans `resetForRound` et `sendToHub` ; `Respawn` : une demande à la fois, mort en match = rien, mort hors match = `OutOfMatchDelay` (3 s, `[EQ-proposé]`) | **N-02**, **N-05**, **N-06** ; RC-08 d'AG-09 (demande sans échéance, recoupée par la sonde P5). Remarque : `task.spawn` exécute `LoadCharacter` tout de suite, jusqu'à sa première attente ; l'isolation tient au `pcall` et à l'ordre des commandes, pas au fil d'exécution. C'est suffisant, aucun changement demandé |
| AN-06 et S-08 | **Corrigés** | `Survey.status` : éligible = vivant, hors match et `Neutral` (CdCF 10.9 E1) ; `Matchmaker.observe` : désinscription `not_ready` après plus de `ExitDelay` sans être vivant ; `_launch` : exclusion d'un inscrit non vivant, rien n'est réservé. L'essai E6 du 20/12 ne lance plus le match | Signalisation au joueur restant : RC-07 d'AG-09, non refait |

### B. Contrats demandés par AG-00 le 22/12/2026

| Contrat | État | Preuve et limites |
|---|---|---|
| 1. `Pin.refresh` après chaque placement d'un personnage figé | **Respecté** | Tout placement de `MatchService` passe par `pivot`, qui appelle `Pin.refresh(player)` après `PivotTo` si `frozen[player]` ; `placeCharacter` passe par `placeInArena`, puis rappelle `Pin.refresh` (redondant, sans gravité : A08 d'AG-09). `pushOut` ne concerne que des joueurs hors match, jamais figés. Les deux ordres possibles sont couverts : signaux différés (le gel précède le placement, et le placement réancre), signaux immédiats (le placement précède la commande `Freeze`, qui ancre la nouvelle racine). Limite : `refresh` ne protège pas contre un placement écrasé par le moteur (N-02) |
| 2. Jamais de `FighterService.clearFor` depuis un abonné d'un signal de `CombatApi` | **Respecté** | Abonnés de `MatchService` : `CombatLink` (`KO` vers `routeKO`, `DamageDealt` vers `routeDamage`, purs, qui ne font que noter dans le match ou dans sa boîte de sortie) et l'abonné `DamageDealt` du Training (compteur seulement). `clearFor` n'apparaît que dans la primitive `clearAbilities`, appelée par `Executor` depuis le pas `Heartbeat` ou depuis le handler `MvpSkip`, dont les commandes ne sont que des `Results`. Nouveauté à encadrer : `MatchService` **émet** désormais un signal de `CombatApi` (`Suspicion`) depuis la boucle de relevé (N-08) |
| 3. Clé `Player` partout | **Respecté** | `setFrozen`, `pivot` et `placeCharacter` reçoivent un `Player` (`playerById` ou `Players`) ; `FighterService` utilise aussi le `Player` pour un joueur. Un seul compteur par joueur : T-011 ne dépend pas de la normalisation N-04 de T-010 |

### C. Avis sur le signal `CombatApi.Suspicion` (catégorie `Teleport`, motif `arena_bounds`, `BoundsMargin` = 6 studs)

Géométrie de la carte grise (`GreyMap.buildArena`) : face intérieure des murs à `size/2`, murs de 4 studs, hauts de 80 studs jusqu'au plafond, plafond fermé de 4 studs. Les murs invisibles ne changent que `Transparency` et `CastShadow` : ils restent visibles des rayons (`CanQuery` par défaut). Le seuil tombe donc 2 studs au-delà de la face extérieure (`size/2 + 6`) et 2 studs au-dessus du plafond (86). La racine d'un joueur honnête ne dépasse pas environ `size/2 − 1` à l'horizontale, ni environ 77 studs en hauteur.

| Cas cité | Faux positif ? | Raison |
|---|---|---|
| Latence de 300 ms | Non, à elle seule | Le serveur voit, en retard, des positions que le client a réellement occupées. Le carré de l'arène est convexe : une interpolation entre deux points intérieurs reste à l'intérieur |
| Recul (knockback) | Non | `CombatService` sonde la trajectoire par `Spherecast` (rayon 1,5) contre la géométrie statique, murs invisibles compris ; la correction serveur ramène au point attendu, qui est dans l'arène |
| Poing Fronde | Non | La ligne s'arrête au premier obstacle ; le recul de la touche suit la règle précédente |
| Grappin, jeu honnête | Non | Cible tirée à 2,5 studs devant le lanceur, donc au plus vers `size/2 + 1,5` |
| Grappin, lanceur au client modifié | **Oui, contre la victime** | Tant que T-010 N-01 est ouvert, la victime honnête peut être tirée hors du mur, puis replacée et signalée. Avec un recharge de 13 s, cela fait 40 points tous les 13 s, soit environ +27 par cycle, et environ 100 points en 4 cycles dès que la fiche ADM comptera les points : un tricheur pourrait faire expulser son adversaire |
| Poing Colosse, jeu honnête (T-010 N-01 ouvert) | Non, de justesse | Victime posée à 6 studs devant le lanceur, soit jusqu'à `size/2 + 5` (sonde P2) : 1 stud sous le seuil. Elle tombe ensuite et elle est rattrapée sous le sol **sans** signal (`CatchArena`). **Il ne faut pas descendre `BoundsMargin` sous 6 tant que T-010 N-01 est ouvert** (cela précise la borne basse de RC-03) |
| Ressort Météore, Pas du Néant, Orbe, dash | Non | Sondes d'obstacle avec la demi-largeur du corps ou `WallMargin` ; le dash est arrêté par les murs côté client |

Sources résiduelles, toutes NON TESTÉES : la répétition du signal (N-01), le placement d'une réapparition en match (N-02), une éjection physique à très grande vitesse à travers un mur de 4 studs (rare), et tout changement de géométrie (les meshes d'AG-13 qui remplaceront `GreyMap` : il faudra revérifier la fermeture du volume et la marge).

**Avis** : le signal est utilisable **dès maintenant comme ligne de journal**. Avant que la fiche ADM ne le convertisse en points, trois conditions : N-01 (un signal par excursion), N-02 (aucun signal après une réapparition) et T-010 N-01 corrigé. En complément, le contrat d'exemption des déplacements scriptés, déjà demandé à la revue de T-010 (S-01 et S-02), doit couvrir aussi ce signal. Sur la catégorie : FON-ADM-002 définit `Teleport` comme « plus de 30 studs en une frame », ce que le contrôle des limites ne mesure pas. Garder `Teleport` (40 points) est défendable si le signal n'est émis que pour un écart au dernier point valide d'au moins `Security.TeleportDistance` (30 studs) ; en dessous, le joueur est replacé sans points. Créer une nouvelle catégorie modifierait le tableau `[EQ]` de FON-ADM-002 : la décision reviendrait alors au propriétaire. La confirmation de l'usage du contrat reste à AG-03.

### D. Nouveaux constats

| Gravité | Nombre | Constats |
|---|---|---|
| CRITIQUE | 0 | aucun |
| MAJEUR | 0 | aucun |
| MINEUR | 7 | N-01 à N-07 (N-01 et N-02 bloquants avant le branchement de la fiche ADM ; N-04 bloquant avant l'attribution des gains) |
| OBSERVATION | 1 | N-08 |

#### N-01 — MINEUR (bloquant avant le branchement de la fiche ADM) — Signal `arena_bounds` sans mémoire : un signal par relevé

- **Constat** : `Survey.bounds` est sans état, et `pollPlayer` appelle `suspect` à **chaque** relevé où le membre est hors limites. Si le replacement ne « prend » pas tout de suite, le signal se répète toutes les 0,25 s. C'est le cas d'un tricheur qui force sa position, mais peut-être aussi d'un joueur honnête : retour élastique d'un `PivotTo` serveur sur une racine possédée par un client à 300 ms de latence (hypothèse, NON TESTÉ), ou réapparition mal placée (N-02). Chaque signal écrit aussi une ligne `warn` : 4 lignes par seconde et par tricheur.
- **Sonde P3 (Lune, copie)** : 4 relevés hors limites en 1 s donnent 4 signaux, soit 160 points (seuil d'expulsion : 100). Deux signaux à 0,25 s d'intervalle donnent un score de 79,75, au-dessus des 50 points de RG-ADM-05.
- **Correctif proposé (AG-04, `MatchService` ou `Survey`)** : mémoriser par joueur si le relevé précédent était dans les limites, et n'émettre qu'à la **transition dedans → dehors**. Le replacement reste fait à chaque relevé. Les entrées sont oubliées au départ du joueur. La même règle neutralise N-02 : après une réapparition, le « dernier état » est inconnu, donc le joueur est replacé sans signal. Test Lune : 4 relevés dehors donnent 1 seul signal ; dedans, dehors, dedans, dehors donnent 2 signaux.

#### N-02 — MINEUR (NON TESTÉ, Studio) — Réapparition en match : placement possiblement écrasé par le point d'apparition du hub

- **Constat** : `_startRound` émet `ResetRound` (qui appelle `LoadCharacter` pour un mort), puis `Freeze`. `Workspace.SignalBehavior` n'est pas fixé par le projet. En mode immédiat, `CharacterAdded` est traité pendant `LoadCharacter`, et donc avant que le moteur ne pose le personnage sur un `SpawnLocation` du hub (comportement connu de Roblox, à confirmer). `placeCharacter` place alors le personnage dans l'arène, puis le moteur le replace au hub ; `Freeze` l'ancre sur place ; `respawner:done` est déjà appelé. Au relevé suivant, le membre est vivant et hors limites : il est replacé, **et signalé à tort** (40 points), après un passage visible de 0,25 s dans le hub. En mode différé, le placement a lieu après la pose par le moteur, et le défaut ne se produit pas.
- **Correctif proposé** : dans `placeCharacter`, attendre que le personnage soit dans `Workspace` (`AncestryChanged`, borné par `CharacterPartWait`), puis placer, ou repousser le placement avec `task.defer`. N-01 neutralise le faux signal.
- **Studio (étape 6 c)** : relever `workspace.SignalBehavior` ; attendu : aucune ligne `[Match] suspicion` après la réapparition de J2, et J2 directement sur son point d'équipe.

#### N-03 — MINEUR — Un pas en erreur pendant `_finish` immobilise l'arène jusqu'au chien de garde (540 s)

- **Constat** : `_finish` pose `ended = true` avant le calcul des gains. Si la suite lève une erreur, `Registry.stepAll` rend une liste de commandes vide : `Combat false`, `ClearAbilities` et `Freeze` sont perdus. Aux pas suivants, `_finish` sort tout de suite (`ended`), et seul le chien de garde termine le match. Pendant ce temps, les joueurs restent dans l'arène, sans combat, avec `UB_MatchId` posé, donc « Reset » désactivé. AG-04 l'a noté comme résidu au §7.7 point 3 ; voici la mesure.
- **Sonde P4 (Lune, copie, panne simulée dans `Rewards.compute`)** : première erreur à 10,1 s, 1 seul pas en erreur, `Release` à **540,0 s**. L'arène et les deux joueurs restent bloqués environ 530 s.
- **Correctif proposé** : quand le pas d'un match lève une erreur, `Registry.stepAll` marque le match (par exemple `faulted = true`). Au pas suivant, `MatchFlow.step` passe directement par `_forceEnd`, qui fonctionne déjà quand `ended` est vrai (sans `summary`, il fait `ReturnToHub`, `Release` et `Done`). Test Lune : la sonde P4 doit donner `Release` au pas qui suit l'erreur. Aucune source d'erreur n'est connue aujourd'hui dans la logique pure : ce correctif est à faire avec le lot 3.

#### N-04 — MINEUR pour T-011 (résidu de S-03 ; bloquant avant l'attribution des gains) — Zones inatteignables dans le volume toléré

- **Constat** : le gain de S-03 (un coup donné, puis se cacher jusqu'au chrono et gagner aux PV) reste possible **à l'intérieur** du volume accepté par `Layout.inArena`, pour un client modifié qui vole ou traverse les murs, ce que font les scripts de vol et de passe-muraille courants.
- **Sonde P1 (Lune, copie)** : aucune action pour un membre vivant dans ces positions :
  - sous le sol plein de l'arène, à y = −6, −20 et −39 (le rattrapage ne commence qu'à −40, `CatchDepth`) ;
  - au centre d'une couverture pleine de 40 × 24 × 40 du Carrefour (A4 est ouverte au Duel en débordement) ;
  - dans le mur invisible (`size/2 + 2`) et derrière lui (`size/2 + 5,5`) ;
  - dans la dalle du plafond (y = 82) ;
  - en vol à y = 60.

  Le vol au-dessus du sol relève de l'anti-mouvement (FON-ADM-002, T-005 S-09), pas des limites. En revanche, le dessous du sol et l'intérieur des couvertures relèvent de la géométrie de T-011.
- **Correctif proposé (AG-04, `Layout.inArena`, aucune valeur du CdCF changée)** :
  1. Sous un sol d'arène plein, aucun joueur honnête ne peut se trouver. Déclencher `CatchArena` (sans signal) dès `dy < −(FloorThickness + BoundsMargin)`, soit −10, au lieu de −40.
  2. Une racine à l'intérieur d'une couverture, réduite de `HurtboxBodyRadius`, donne aussi `CatchArena` sans signal.
  3. Garder la marge horizontale à 6 tant que T-010 N-01 est ouvert (voir le §C), puis la revoir après mesure en Studio.

  Tests Lune : y = −20 dans le carré donne `CatchArena` ; le centre d'une couverture donne `CatchArena`.
- **Condition** : à reporter à la fiche ADM (détection du vol) avant toute attribution de gains (vague B), comme S-06.

#### N-05 — MINEUR (impact total si déclenché) — `CharacterAutoLoads = false` fait de `MatchService` un point de panne unique du serveur

- **Constat** : la ligne est la première de `MatchService.Init`. Si la suite d'`Init` lève une erreur (`GreyMap.build`, `Layout`, `Matchmaker.new`), `Lifecycle` isole la panne et `Start` n'est jamais lancé. De même, une erreur de `Start` avant `Players.PlayerAdded:Connect` (par exemple dans `CombatLink.connect`) empêche le branchement. Dans les deux cas, **aucun joueur ne reçoit de personnage** et le serveur est injouable. Avant le lot 2, la même panne ne cassait que les matchs.
- **Correctif proposé** : poser `CharacterAutoLoads = false` dans `Start`, juste avant le branchement de `PlayerAdded`. Un joueur déjà arrivé avec un personnage chargé automatiquement est déjà pris en charge par la boucle de `Start`. Autre solution : remettre `CharacterAutoLoads = true` si `Init` ou `Start` échoue. Une garde statique dans `MatchServiceContracts` suffit.

#### N-06 — MINEUR (NON TESTÉ, mémoire) — Connexion `Humanoid.Died` jamais déconnectée

- **Constat** : `placeCharacter` branche `humanoid.Died` à chaque personnage, avec une fermeture qui garde `player` et `character`, et ne la déconnecte jamais. Si l'ancien personnage n'est pas détruit à la réapparition (cela dépend de `Workspace.PlayerCharacterDestroyBehavior`, que le projet ne fixe pas), la connexion maintient en mémoire chaque personnage remplacé. Depuis S-07, `MatchService` provoque une réapparition à chaque round perdu par KO et à chaque mort au hub. Estimation : au plus 3 matchs × 5 KO, pour environ 40 matchs par heure, soit de l'ordre de 600 réapparitions par heure et par instance, plus les morts au hub. La taille d'un personnage n'est pas mesurée (quelques dizaines de Ko estimés). `CombatService`, lui, déconnecte ses connexions à chaque nouveau personnage (`track`, `disconnect`).
- **Correctif proposé** : garder la connexion par joueur, la déconnecter au `CharacterAdded` suivant et au départ du joueur ; ou bien le propriétaire règle `PlayerCharacterDestroyBehavior = Enabled` dans la place.
- **Studio** : compteur d'instances de la console développeur avant et après 50 réapparitions au hub (Échap > Reset).

#### N-07 — MINEUR (NON TESTÉ, exploit à vérifier) — Personnage incomplet : exempté du contrôle des limites, PV conservés

- **Constat** : si la racine ou l'Humanoid manque côté serveur, `pollPlayer` sort avant le contrôle des limites, alors que la sonde `hp` lit `humanoid.Health` sans vérifier la racine. Si un client modifié peut faire disparaître côté serveur la `HumanoidRootPart` de son propre personnage (réplication d'une suppression par le propriétaire réseau : à vérifier), il devient inatteignable et garde ses PV, avec le même gain que S-03. Au round suivant, `isDead` le fait réapparaître, mais le round en cours est gagné au chrono.
- **Correctif proposé** : la sonde `hp` renvoie 0 pour un membre dont le personnage est incomplet. Le chemin de triche devient alors une défaite. Une seule ligne dans `probeFor`.
- **Studio** : console client `game.Players.LocalPlayer.Character.HumanoidRootPart:Destroy()`, puis console serveur `print(game.Players.<J1>.Character:FindFirstChild("HumanoidRootPart"))`.

#### N-08 — OBSERVATION — Signaux synchrones émis depuis la boucle de relevé

`Combat/Signal.Fire` appelle chaque abonné sous `pcall`, de façon synchrone, et un `pcall` peut céder la main en Luau. Un futur abonné de `Suspicion` qui attend (écriture en DataStore, journal HTTP) suspendrait le relevé de tous les joueurs (disques, limites, réapparitions programmées). À inscrire au contrat de `CombatApi` (AG-03), avec le contrat 2 : un abonné ne cède jamais la main ; il délègue avec `task.spawn`.

Autres remarques, sans numéro :

- **Hors T-011 (T-009)** : la correction différée du recul (`task.delay`, puis `PivotTo` vers le point attendu) peut déplacer un joueur déjà posé sur le podium, en cas de forfait pendant un recul. L'effet est seulement visuel.
- **Comportement changé par S-07, hors sécurité (AG-02, AG-08)** : le perdant du dernier round reste mort pendant la cérémonie et l'écran de fin (environ 20 s). Un membre mort pendant la préparation (mort volontaire seulement) reste mort tout le round.

### E. Performance (D-03 : 20 joueurs par instance `[HYP]` ; 3 arènes Duel)

| Poste | Méthode | Résultat | Seuil | Verdict |
|---|---|---|---|---|
| Relevé, partie pure (`memberFlow`, `status`, `bounds`, disques, `observe`, contexte, `due`, `step`) | **Mesuré** sous Lune (copie, 3 passes, `AG10r2_bench.luau`) | 20 joueurs dont 6 en match : 42 à 66 µs par relevé (2,1 à 3,3 µs par joueur ; référence du 20/12 : 2,3 µs). 100 joueurs : 234 à 290 µs | — | OK : le surcoût des lots 1 et 2 est de l'ordre de 1 µs par joueur au plus |
| Relevé, appels d'API Roblox | Estimé | Aucun nouvel appel par joueur dans le cas nominal ; `spawnDue` n'appelle l'API que pour les joueurs dont l'échéance est atteinte. Toujours 0,1 à 0,3 ms par relevé, soit ≤ 1,2 ms/s | ENF-PERF-004 : ≥ 50 Hz | OK, NON MESURÉ en jeu |
| Pas des matchs (`Executor.stepAll`, avec le chien de garde et les sondes recréées par match) | **Mesuré** | 3 matchs en combat : 7,3 à 11,4 µs par pas ; 10 matchs : 24 à 28 µs. Le chien de garde coûte une comparaison par match et par pas ; les `pcall` ajoutés coûtent 1 par match, plus 1 par commande et par primitive, et les commandes ne partent qu'aux changements de phase | 20 ms par pas | OK (< 0,1 % ; < 0,3 % avec les sondes d'API estimées) |
| Signal de suspicion | Lecture | Émis seulement hors limites, sans abonné aujourd'hui ; aujourd'hui 4 lignes de journal par seconde et par tricheur (N-01) | — | OK après N-01 |
| Réapparitions | Estimé | Au plus 1 `LoadCharacter` par joueur toutes les 3 s (`OutOfMatchDelay`, contre 5 s par défaut chez Roblox), soit ≤ 6,7 par seconde pour 20 joueurs qui se tuent exprès au hub. Coût réseau de la réplication des personnages NON MESURÉ | ENF-PERF-006 : ≤ 60 Ko/s `[HYP]` | À mesurer en SM-4 (AG-12) |
| Mémoire | Lecture | `Respawn` (`forget`), présences du `Matchmaker` (`alive`, `downSince`), `frozen` et compteur de `Pin` : purgés au départ du joueur. Seul risque : N-06 | — | OK sous réserve de N-06 |

### F. Essais exécutés (copie temporaire, 22/12/2026)

| Commande (dans la copie `t011r2`) | Résultat |
|---|---|
| `lune run tests/run.luau` | 508 réussis, 0 échec (identique au rejeu d'AG-09) |
| `lune run tests/AG10r2_probes.luau` | P1 : zones tolérées (N-04). P2 : Poing Colosse à `size/2 + 5`, sans signal, puis rattrapé sans signal (§C). P3 : 4 signaux par seconde, deux signaux = 79,75 points (N-01). P4 : panne dans `_finish` à 10,1 s, `Release` à 540 s (N-03). P5 : demande en cours sans échéance, et `due()` qui marque « en cours » avant l'appel (RC-08, S-01) |
| `lune run tests/AG10r2_bench.luau` (3 passes) | Chiffres du §E |

### G. Ajouts proposés au scénario Studio (en plus du §7.6 des preuves et du R.6 d'AG-09)

- **6 b (N-01)** : depuis la barre de commande client, replacer J1 hors de l'arène à chaque image pendant 2 s. Avec le code actuel, attendu : environ 8 lignes de suspicion ; après N-01 : 1 seule.
- **6 c (N-02)** : relever `workspace.SignalBehavior`. Attendu : aucune ligne `[Match] suspicion` après la réapparition de J2, et aucun passage de J2 par le hub.
- **6 e (N-07)** : essai de suppression de la `HumanoidRootPart` par le client (§D, N-07).
- **Mémoire (N-06)** : compteur d'instances avant et après 50 réapparitions ; relever `workspace.PlayerCharacterDestroyBehavior`.

### H. Avis proposé

- **Prêt pour validation** pour S-01, S-02, S-05, AN-06 et S-08, et pour les trois contrats de `Pin`. S-03, S-04 et S-07 sont corrigés dans le code et NON TESTÉS en jeu (scénario du propriétaire). Aucun nouveau constat critique ni majeur.
- **Conditions** :
  - avant que la fiche ADM ne compte les points d'`arena_bounds` : N-01, N-02 et T-010 N-01 ;
  - avant l'attribution des gains (vague B) : N-04 (avec S-06).
- **À joindre au lot 3** (correctifs courts, chacun avec son test) : N-03, N-05, N-06 et N-07 (après l'essai en Studio).
- **Renvois** :
  - AG-03 : confirmer l'usage du contrat `Suspicion` (§C) et la règle « un abonné ne cède jamais la main » (N-08) ;
  - AG-00, ou le propriétaire si une nouvelle catégorie de points est créée : décider de la catégorie du signal.
