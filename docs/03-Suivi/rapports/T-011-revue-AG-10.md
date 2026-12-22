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
