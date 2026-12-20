# T-005 — Revue sécurité et performance du socle (AG-10)

| Champ | Valeur |
|---|---|
| Tâche | T-005 (FON-CBT-006, FON-PRG-001, FON-ADM-001/002, ENF-SEC-001 à 004, ENF-PERF-*) |
| Agent | AG-10 |
| Date | 15/12/2026 |
| Périmètre lu | `00-regles-communes.md`, fiche T-005, `architecture-v1.md` (§4, §6), `src/shared/Net/*`, `Config/Net`, `Config/Security`, `Config/Profile`, `src/server/Main.server.luau`, `src/client/Main.client.luau`, CdCF FON-CBT-006, FON-ADM-002, ENF-SEC, ENF-PERF, TS-SEC |
| Limite | Revue statique, plus simulation sous Lune. **Aucune mesure en jeu** : pas d'accès Studio, donc CPU, mémoire, réseau et FPS sont NON MESURÉS (ENF-PERF-001 à 008 restent à vérifier en SM-3/SM-4) |
| Statut proposé | prêt pour validation (socle réseau) ; persistance et anti-triche métier : recommandations à reporter sur leurs fiches |

## 0. Synthèse

| Gravité | Nombre | Corrigé ici |
|---|---|---|
| CRITIQUE | 2 | 2 |
| MAJEUR | 8 | 1 (S-03, qui touche le critère 3 de T-005) |
| MINEUR | 7 | 0 |

L'enveloppe `Net` est saine : un seul argument, schéma strict sans champ en trop, NaN et infini refusés, débit consommé avant validation, aucune RemoteFunction, démarrage refusé si un Remote n'a pas de limite. Les deux défauts critiques sont les suivants : (1) un vecteur de direction nul était accepté et provoquait des NaN côté serveur ; (2) un joueur légitime pouvait se faire expulser par le plafond global, faute de limiteur côté client et parce que chaque refus pendant la pénalité était compté.

## 1. Constats et corrections

### S-01 — CRITIQUE — Direction nulle acceptée (NaN côté serveur) — CORRIGÉ

- **Constat** : `aim` (CombatM1, CombatHeavy, AbilityCast, UltimateCast) et `direction` (Dash) bornaient seulement la norme maximale (1,01). `Vector3.zero` passait, et `Vector3.zero.Unit` donne `NaN, NaN, NaN`. Si le service de combat ou de dash l'utilise pour un `CFrame.lookAt`, une trajectoire ou un knockback, la NaN se propage aux positions : personnage projeté dans le vide, `PivotTo` invalide, erreurs physiques.
- **Reproduction** : `FireServer({ kind = "Lateral", direction = Vector3.zero, aerial = false })` sur `Dash` passait `Guard.check`.
- **Correction** : ajout de `Schema.vector3({ minMagnitude })` (comparaison écrite `not (m >= min)` pour refuser aussi la NaN) et de `Config.Net.Bounds.UnitVectorMinMagnitude = 0.99`. Les directions sont désormais bornées à [0,99 ; 1,01].
- **Tests** : `Schema > direction : refuse le vecteur nul...`, `Guard > AG-10 : direction nulle refusée sur CombatM1 et Dash`.
- **À faire côté client (contrôleurs)** : toujours envoyer un vecteur normalisé, avec repli sur `LookVector` si l'entrée est nulle.

### S-02 — CRITIQUE — Joueur légitime expulsable par le plafond global — CORRIGÉ (socle)

- **Constat** :
  1. Aucun limiteur côté client. Avec une gigue réseau, des envois légitimes arrivent groupés au serveur, et le seau peut refuser des intentions que le client a envoyées à une cadence permise.
  2. Pendant la pénalité globale de 1 s, **chaque** intention ignorée remontait à `onReject` avec `global_rate`, soit 10 points `IntentFlood` par message. Dix messages pendant la pénalité suffisaient à atteindre 100 points, donc l'expulsion (RG-ADM-03). Cela viole RG-ADM-05 : un joueur à 300 ms ne doit jamais dépasser 50 points.
  3. Budget légitime au pic, sur une fenêtre de 1 s : 3 M1 + 9 hit claims (3 cibles) + garde et dash ≈ 14 intentions/s, pour un plafond de 20/s. La marge est faible.
- **Correction** :
  - Nouveau module pur `src/shared/Net/ClientThrottle.luau`, branché dans `NetClient.fire`, qui renvoie maintenant `boolean`. Le client applique, pour chaque Remote et pour le plafond global, débit = débit serveur × 0,8 et rafale = ⌊capacité − débit client × 0,3 s⌋ (au moins 1). Ce sont les paramètres `Config.Net.ClientThrottle`. Résultat : un flux conforme côté client reste conforme côté serveur pour toute gigue ≤ 0,3 s.
  - `Config.Security.NetUnscoredDetails = { penalty = true }` : un épisode de flood donne un seul refus compté (détail `rate`). Les refus pendant la pénalité ont le détail `penalty` et ne rapportent aucun point. **Le futur AdminService doit appliquer cette table.**
- **Tests** (`tests/ClientThrottle.spec.luau`) : simulation à 60 FPS pendant 10 s, latence 200 ms, livraison ordonnée, gigue aléatoire et gigue au pire cas (retard de 0,3 s puis rattrapage), Remote par Remote puis tous à la fois. Résultat : **0 refus serveur**. Un combo M1 légitime à cadence maximale avec 3 cibles par coup n'est jamais bridé. Côté Guard, le test `un épisode de flood global = un seul refus compté` passe.
- **Rafales client obtenues** : M1 4, Heavy 1, Block 6, HitClaim 3, Ability 3, Ultimate 1, Dash 2, FighterSelect 1, MatchClientReady 2, MvpSkip 1, Settings 8, Admin 4, global 15.

### S-03 — MAJEUR — Envois forgés sur un Remote ToClient non limités — CORRIGÉ

- **Constat** : dans `Guard.check`, le contrôle `wrong_direction` passait **avant** le débit global. Un exploit pouvait donc spammer `FireServer` sur `ProfileSync` ou `CombatFx` sans limite : chaque envoi lançait un `task.spawn` par hook `onReject` et une ligne de journal. Cela contredit aussi le critère 3 de T-005 (« tous les Remotes passent par Net avec débit »).
- **Correction** : l'ordre devient Remote connu -> débit global -> sens -> débit du Remote -> nombre d'arguments -> schéma.
- **Test** : `Guard > AG-10 : un flot d'envois forgés sur un Remote ToClient est borné par le débit global`.

### S-04 — MAJEUR — `CombatHitClaim.target` / `Dash.target` : une Instance « Model » ne prouve rien — RECOMMANDATION (fiche Combat/Dash)

Le schéma vérifie seulement `typeof == "Instance"` et `IsA("Model")`. Le client peut désigner n'importe quel Model répliqué : modèle de la carte, gabarit dans ReplicatedStorage, personnage d'un joueur du hub ou d'une autre arène, son propre personnage, un allié. Contrôles **obligatoires** dans CombatService, dans cet ordre (du moins coûteux au plus coûteux) :
1. `target` appartient au registre serveur des combattants : `Players:GetPlayerFromCharacter(target)` ou mannequin enregistré. Pas de recherche par nom.
2. `target ~= personnage de l'attaquant`, cible vivante (Humanoid serveur présent, `Health > 0`), pas en invulnérabilité, **même match et même arène** (`UB_MatchId`), pas un allié (RG-CBT-13).
3. L'attaque `seq` est la dernière attaque **active** de l'attaquant (pas un `seq` ancien rejoué), au plus une fois par cible et par activation, au plus `MaxTargets` cibles.
4. Distance calculée avec les positions **serveur** : ≤ portée + `HurtboxMargin` + `ClaimRangeTolerance` (RG-CBT-12). La position de la cible est rembobinée d'au plus `min(ping, 0,25 s)` `[EQ]` avec un historique serveur de 1 s par personnage. Au-delà : refus et `HitOutOfRange` (15 points).
5. Cône avant : angle entre le `LookVector` serveur de l'attaquant et la cible ≤ demi-angle de la hitbox.
6. Ligne de vue : `workspace:Raycast` entre l'attaquant et la cible, avec une liste d'exclusion des personnages (FON-CBT-006 « ne traverse pas les murs »).
7. `Dash.target` : mêmes contrôles 1 et 2, plus `ReferenceTargetRange`. `aerial` est une **déclaration** client : le serveur la recalcule (`Humanoid.FloorMaterial`, état).

**Optimisation proposée (MAJEUR, contrat à modifier par AG-03)** : regrouper les cibles dans un seul message, `CombatHitClaim { seq, targets = array(Model, MaxTargets) }`. Cela fait 1 message par coup au lieu de 3, divise par 3 le principal poste du budget global (S-02) et réduit les refus en AoE. Si les capacités de zone passent aussi par des hit claims, le schéma actuel (rafale 6) refuse au-delà de 6 cibles.

### S-05 — MAJEUR — Verrou de session non rafraîchi quand le profil n'est pas modifié — RECOMMANDATION (fiche Sauvegarde)

`architecture-v1.md` §6 prévoit une « autosave toutes les 120 s **si modifié** » et indique que « chaque sauvegarde rafraîchit `ts` ». Un joueur inactif dans le hub pendant plus de 300 s (`LockExpiry`) a donc un verrou qui **paraît périmé** alors que sa session est vivante. Un autre serveur peut alors le prendre : deux sessions, et risque de perte ou de duplication au départ.
**Correction** : rafraîchir le verrou à intervalle fixe, que le profil ait changé ou non. Proposition : `LockRefreshInterval = 60`, `LockExpiry = 180` (≥ 3 rafraîchissements). Après un crash serveur, le blocage du joueur passe de 300 s à 180 s au maximum. Coût : 20 écritures/min à 20 joueurs, soit 2 % de 860.

### S-06 — MAJEUR — Profil d'un schéma plus récent écrasé par un ancien serveur — RECOMMANDATION

Pendant une mise à jour, d'anciens serveurs (schéma v1) tournent encore. Un joueur déjà migré en v2 qui rejoint l'un d'eux verrait son profil réécrit en v1, avec perte des nouveaux champs.
**Correction** : si `data.schema > Config.Profile.SchemaVersion`, ne jamais sauvegarder, et expulser avec un message « serveur obsolète, rejoignez un autre serveur ». Prévoir le test TS-DAT dédié.

### S-07 — MAJEUR — Achats : accorder seulement après écriture confirmée — RECOMMANDATION (fiche Boutique)

`ProcessReceipt` doit renvoyer `PurchaseGranted` **uniquement** après succès de l'`UpdateAsync` qui contient le reçu (ENF-SEC-003/004). Dans tous les autres cas : `NotProcessedYet` (profil non chargé, verrou perdu, erreur, fermeture). Le reçu et l'objet sont écrits dans la même transformation, et le reçu est vérifié **dans** la fonction de transformation, sur la valeur stockée, pas sur la copie en mémoire. Les récompenses de match (`rewardedMatches`) suivent la même règle.

### S-08 — MAJEUR — `UpdateAsync` : règles de la fonction de transformation — RECOMMANDATION

La fonction de transformation (1) ne doit pas céder la main (pas de `task.wait` ni d'appel réseau) ; (2) peut être rappelée plusieurs fois, elle doit donc rester pure et idempotente ; (3) renvoie `nil` pour annuler si le verrou n'est pas le nôtre ; (4) **réconcilie** la valeur lue avec le profil par défaut (types, champs manquants, tailles des listes bornées), car une valeur corrompue ne doit pas faire planter le chargement. Écart de 6 s par clé : file d'écriture par joueur qui **fusionne** les demandes, sans jamais abandonner la sauvegarde de départ.

### S-09 — MAJEUR — Exploits de mouvement : vitesse, téléportation, noclip, vol — RECOMMANDATION (fiche ADM)

Le client possède la physique de son personnage : position, vitesse et `WalkSpeed` local sont sous son contrôle. Il faut une boucle serveur à 10 Hz `[EQ]` par personnage :
- Vitesse horizontale sur une fenêtre de 1 s ≤ `WalkSpeed` serveur × `SpeedTolerance` (1,5), puis correction et `SpeedExceeded`.
- Saut de plus de `TeleportDistance` (30 studs) en un pas, puis retour à la dernière position valide et `Teleport` (40 points).
- **Fenêtres d'exemption** ouvertes par le serveur lui-même : dash (distance × `MaxDistanceRatio`), knockback, `PivotTo` vers une arène, réapparition, cérémonie MVP. Sans elles, de faux positifs pénaliseraient les joueurs légitimes.
- Noclip : raycast entre deux positions successives contre la géométrie de l'arène (liste d'inclusion des murs).
- Vol et suspension : temps en l'air au-delà du maximum d'un saut, plus les sauts aériens autorisés.
- Ne jamais lire `Humanoid.WalkSpeed` ou `JumpPower` côté client comme référence : utiliser des valeurs serveur issues de `Config`.
- Points de vie et dégâts : uniquement `Humanoid.Health` serveur. Un personnage sans Humanoid serveur est traité comme KO ou à faire réapparaître (parade contre le « god mode » par manipulation locale de l'Humanoid).

### S-10 — MAJEUR — Spam d'ultime et de capacités — RECOMMANDATION (fiche Combat)

Le débit `UltimateCast` 2 / 1 s est correct comme barrière réseau, mais la vraie protection est métier : jauge d'Éveil **serveur** pleine, état `Neutral`, remise à zéro de la jauge **avant** le premier `task.wait` de l'ultime (pas de double activation par deux messages rapprochés), et cooldown serveur par slot. `AbilityCast.point` (borne ±100 000) doit être ramené à la portée de la capacité depuis la position serveur (RG-CHR-07).

### S-11 — MINEUR — Configuration de sécurité répliquée aux clients

`src/shared/Config/Security.luau` est dans ReplicatedStorage : les seuils (`SpeedTolerance`, `TeleportDistance`, `KickThreshold`) sont lisibles par un exploit, qui peut se régler juste en dessous. Une **liste d'administrateurs** ne doit **jamais** y être placée. Proposition : `src/server/Config/Security.luau` et `Admin.luau` (ServerScriptService). Seules les bornes réseau (`Config/Net`) doivent être partagées, puisque le client les utilise pour son limiteur.

### S-12 — MINEUR — AdminCommand — RECOMMANDATION (fiche ADM, TS-SEC-05)

Aucun handler aujourd'hui, donc le Remote est inerte (sûr). À l'implémentation : liste des UserId **côté serveur uniquement** (S-11) ; un non-administrateur reçoit un refus silencieux, une journalisation et des points `InvalidRequest` (RG-ADM-01) ; drapeau `AllowGrantOnPublic = false` pour les commandes qui donnent des objets (RG-ADM-02), avec détection d'un serveur privé ou réservé par `game.PrivateServerId ~= ""` ; validation par commande (schéma de `args` propre à chaque commande, cible par UserId numérique et non par nom) ; journal d'audit (UserId, commande, arguments, horodatage).

### S-13 — MINEUR — CombatFx (UnreliableRemoteEvent)

- Taille : la limite documentée par Roblox pour un `UnreliableRemoteEvent` est d'environ 900 octets, et un message trop gros est **perdu en silence**. Le payload prévu `{ kind, source, target?, position?, fxId }` fait environ 60 à 120 octets (références d'Instance compactes, `Vector3` sur 12 octets). Recommandations : `kind` et `fxId` en identifiants courts, aucune table imbriquée, aucune chaîne libre. Ajouter dans `NetServer.fire` une assertion de développement sur le nombre de champs.
- Fréquence : en FFA à 8 joueurs, environ 3 effets par seconde par attaquant, soit 24 messages/s par client et environ 3 Ko/s, très loin du seuil de 60 Ko/s d'ENF-PERF-006 `[HYP]`. **Ne pas utiliser `fireAll`** : envoyer par `fireList` aux joueurs de l'arène (et aux spectateurs proches). Les 20 joueurs du hub n'ont pas besoin des effets des 4 arènes.
- L'ordre n'est pas garanti : un effet ne doit jamais porter un état. KO et knockback passent par `CombatEvent`, qui est fiable (c'est déjà le cas dans le contrat).

### S-14 — MINEUR — Coût des hooks de refus

`NetServer.onReceive` lance un `task.spawn` par hook et par refus. Avec S-03 et la pénalité globale, un attaquant produit environ 20 refus/s au plus avant le déclenchement, puis seulement des refus `penalty`. Recommandation à l'AdminService : agréger les refus `penalty` (un compteur par joueur et par seconde) au lieu de les journaliser un par un.

### S-15 — MINEUR — `Schema.array` compte toute la table avant de vérifier la longueur

Le coût est en O(n) sur une table envoyée par le client avant le refus. Ce coût reste borné par la taille maximale des paquets Roblox et le Remote est limité en débit. Amélioration possible : sortir de la boucle dès que `count > maxLength`.

### S-16 — MINEUR — `SettingsUpdate.value` non lié à la clé

L'union accepte une chaîne pour `MusicVolume` ou un nombre pour `Language`. Le contrôle reste au métier (ProfileService), comme prévu. Pour plus de robustesse, prévoir un schéma par clé (table `key -> Spec`) lors de l'alignement avec T-007.

### S-17 — MINEUR — Points divers de persistance

- `game.JobId` vaut `""` en Studio, contrairement à ce qu'indique §6 (« GUID en Studio »). Utiliser un identifiant de session `HttpService:GenerateGUID(false)` généré au démarrage du serveur.
- Contradiction à trancher par AG-03/AG-00 : §1.4 dit qu'« une panne DataStore n'empêche pas de jouer » ; §6 et le CdCF E1 disent « expulsion après 3 échecs de lecture ». Proposition : appliquer E1 au chargement. La règle « profil en mémoire, réécriture différée » ne vaut qu'**après** un chargement réussi.
- Quotas : le calcul de §6 (< 10 % de 60 + 40 × 20) tient même si `UpdateAsync` compte à la fois au budget de lecture et à celui d'écriture (à reconfirmer dans la documentation Roblox au moment d'implémenter). Avec S-05 (rafraîchissement à 60 s) : environ 20 écritures/min, plus les arrivées, départs et fins de match, soit < 10 %. Utiliser `DataStoreService:GetRequestBudgetForRequestType` avant les écritures non urgentes.
- `BindToClose` : attendre aussi les sauvegardes de départ **déjà en cours** (pas seulement les profils encore chargés), et ne pas retenter au-delà de `CloseBudget`.

## 2. Débits : verdict valeur par valeur

| Remote | Serveur (rafale / s) | Besoin légitime au pic | Verdict |
|---|---|---|---|
| CombatM1 | 5 / 4 | 2,86/s (0,35 s par coup) | OK |
| CombatHeavy | 2 / 1 | 0,2/s (cooldown 5 s) | OK |
| CombatBlock | 8 / 6 | appui et relâchement ≈ 4/s au maximum (parade) | OK |
| CombatHitClaim | 6 / 12 | 3 cibles × 2,86 = 8,6/s | OK pour M1 ; insuffisant pour une AoE au-delà de 6 cibles (voir S-04, regroupement) |
| AbilityCast | 4 / 3 | ≈ 1/s | OK |
| UltimateCast | 2 / 1 | rare | OK (protection réelle : métier, S-10) |
| Dash | 3 / 3 | 3 dashs à 0,4 s d'écart | OK |
| FighterSelect, MvpSkip | 2 / 1 | rare | OK |
| MatchClientReady | 3 / 2 | 1 par match | OK |
| SettingsUpdate | 10 / 5 | un curseur de volume peut envoyer à 60 Hz | OK **si** l'interface n'envoie qu'au relâchement du curseur ou à 2 Hz au maximum (à inscrire dans T-007) |
| AdminCommand | 5 / 2 | humain | OK |
| Global | 20 / 20, pénalité 1 s | ≈ 14/s au pic (6,7/s en moyenne sur un cycle de combo) | OK avec S-02 ; plus confortable avec le regroupement S-04 |

## 3. Performance

Aucune mesure (pas de Studio). Analyse statique : coût par message = 2 seaux + un schéma (quelques dizaines d'opérations), tables par joueur libérées à `PlayerRemoving`. Ce coût est négligeable devant le budget d'ENF-PERF-004 (≥ 50 Hz serveur). Les postes à mesurer en SM-3/SM-4 (AG-12) sont la boucle anti-mouvement (S-09), le rembobinage des hit claims (S-04), les raycasts de ligne de vue et la diffusion `CombatFx` (S-13).

## 4. Fichiers modifiés par AG-10

- `src/shared/Net/Schema.luau` : `minMagnitude` pour `vector3`, comparaisons qui refusent la NaN.
- `src/shared/Net/Remotes.luau` : `aim` et `direction` bornés à [0,99 ; 1,01].
- `src/shared/Net/Guard.luau` : débit global avant le contrôle de sens ; en-tête qui documente le détail `penalty`.
- `src/shared/Net/ClientThrottle.luau` (nouveau) : limiteur miroir côté client.
- `src/shared/Net/Client.luau` : `fire` passe par `ClientThrottle` et renvoie `boolean`.
- `src/shared/Config/Net.luau` : `Bounds.UnitVectorMinMagnitude`, `ClientThrottle { RefillRatio, JitterAllowance }`.
- `src/shared/Config/Security.luau` : `NetUnscoredDetails`.
- `tests/ClientThrottle.spec.luau` (nouveau), `tests/Guard.spec.luau` et `tests/Schema.spec.luau` (tests AG-10 ajoutés).

**À répercuter dans `architecture-v1.md` §4 (AG-03)** : ordre du Guard, borne minimale des directions, `NetClient.fire -> boolean`, `NetUnscoredDetails`, et le regroupement des hit claims s'il est retenu.

## 5. Preuve d'exécution

`bash tools/check/run.sh`, 15/12/2026, après les corrections : **code 0**.

```
   OK : Validation du manifeste d'assets
   OK : Génération de src/shared/Assets.luau
   OK : Tests du pipeline (Python)
   OK : Sources : nombres en dur hors Config, rbxassetid en dur
   OK : StyLua --check
   OK : Selene
Tests : 55 réussi(s), 0 échec(s)
   OK : Tests Lune
   OK : Rojo build
run.sh : toutes les vérifications passent
```

Avant les corrections : code 0, 45 tests. Les 10 tests ajoutés par AG-10 sont : 6 dans `ClientThrottle`, 3 dans `Guard` et 1 dans `Schema`.
