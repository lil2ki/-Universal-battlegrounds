# T-010 — Preuves de livraison (Rubber Brawler, Void Sorcerer, capacités et ultimes)

| Champ | Valeur |
|---|---|
| Tâche | T-010 (FON-CHR-001, FON-CHR-002, FON-CHR-003, FON-ULT-001 ; CTR-PI-01 ; ENF-ACC-004, ENF-VIS-003) |
| Agent | AG-04 |
| Date | 18/12/2026 (reprise après interruption) |
| Statut proposé | LIVRÉ (à contrôler) : contrôle AG-09, revue AG-10 (remotes), relecture AG-02 (kits), puis validation AG-00 |
| Branche | `dev`, aucun commit (consigne) |

## 1. Fichiers (tous dans le périmètre de la fiche)

| Fichier | Nature |
|---|---|
| `src/shared/Config/Fighters.luau` | Roster, kits complets des deux combattants (valeurs `[EQ]` de `alpha-config.md` §3 et §4), clés techniques `Tech`. Ajouts du 18/12 : `Tech.CinematicCamera` (orbite P2), `Placeholder.DiscRollDeg`, `Placeholder.FolderName` |
| `src/shared/Fighters/Registry.luau` | Registre, validation de chargement (RG-CHR-05, RG-CHR-08, RG-ULT-01/02), RG-CHR-03, combattant effectif |
| `src/shared/Fighters/Rules.luau` | Chronologie, annulation RG-CHR-10, `hitSpec`, jauge après l'ultime |
| `src/shared/Fighters/Shapes.luau` | Géométrie pure. Ajout du 18/12 : `Shapes.orbit` (caméra cinématique) |
| `src/shared/Fighters/Runtime.luau` | Moteur serveur pur des 8 comportements et des 2 ultimes. Modifié le 18/12 : arc du Ressort Météore (§2, échec 2), `Runtime.clearFor` (début de round, contrat T-011), formatage StyLua (fins de ligne CRLF → LF) |
| `src/server/Services/Fighters/FighterService.luau` | **Créé** : adaptateur Roblox (monde, Remotes `AbilityCast`, `UltimateCast`, `FighterSelect`, diffusion, profil) |
| `src/client/Controllers/Fighters/FighterController.luau` | **Créé** : entrées, retour local, rendu des événements, placeholders, caméra des ultimes |
| `tests/FighterKits.spec.luau` | 38 tests (doublure `CombatApi` branchée sur la vraie `Combat/Session` de T-009) |
| `tests/FighterRegistry.spec.luau` | 11 tests |
| `tests/FighterShapes.spec.luau` | 7 tests (dont l'orbite de caméra) |

Lecture seule respectée : `CombatApi.luau`, `FighterState.luau`, `Net/**`, `Assets.luau` (régénéré par `run.sh`). `tests/FighterState.spec.luau` (T-009) non touché. Rien dans `Match/**` (T-011), `UI/**` (T-012), `Effects`, `Audio`, `Animation`.

Aucun nouveau Remote : `AbilityCast`, `UltimateCast` et `FighterSelect` existaient déjà dans `Net/Remotes` (schémas et débits de T-005).

## 2. Les 5 échecs constatés à la reprise : diagnostic et correction

| # | Test | Cause | Côté fautif | Correction |
|---|---|---|---|---|
| 1 | TA-CHR-002-3 (attendu 100, obtenu 90) | Après un bond de 20 studs, le mannequin placé à 30 studs est **exactement** à 10 studs de l'impact, sur le bord de la sphère (rayon 10). Le test supposait « hors rayon ». Ni la fiche ni le CdCF ne tranchent le bord, et la valeur calculée oscille autour de 10 selon l'arrondi flottant. TA-CHR-002-3 ne porte que sur l'atterrissage (20 ± 1). | Test (assertion sur une limite non spécifiée) | Assertion remplacée par deux cas déterminés de part et d'autre du rayon : 29 studs (9 de l'impact) **touché**, 31 studs (11 de l'impact) **épargné**. La couverture augmente. Le bord est noté **I-1**. |
| 2 | Ressort Météore : arrêt devant l'obstacle | Un point d'échantillonnage de l'arc tombait **exactement** sur le mur (z = −10). Ni le tronçon qui arrive sur le mur ni celui qui en part ne le « traversent » au sens strict : le lanceur atterrissait derrière le mur. Le même cas existe dans Studio : un rayon qui part d'une surface ne la détecte pas. | Code (traversée de mur possible) | `Runtime` LeapSlam : chaque tronçon est prolongé de la demi-largeur du corps (`Config.Combat.Tech.HurtboxBodyRadius`). Un point posé sur un obstacle n'est jamais retenu comme « dernier point libre ». Noté **I-3**. |
| 3 | RB-C1 / RB-C3 (attendu 86, obtenu 91) | Le test envoyait les M1 à un rythme fixe de 0,35 s. Le hit-stop (0,05 s par coup, FON-CBT-005) décale le début réel de chaque coup. Le 4ᵉ M1 arrivait 0,25 s après le début du 3ᵉ, et le serveur le refusait (`m1_interval`, `ServerMinInterval` 0,30 s). C'est le même défaut d'assistant que T-009 (§2 de ses preuves). | Test | Nouvel assistant `m1Chain` : envoie le M1 suivant une cadence (0,35 s) après le **début réel** du précédent, comme l'assistant `combo` validé dans T-009. RB-C3 attend la fin réelle du Grappin avant le 1er M1. Les assertions sont conservées. Ajouts : finisher bien porté, pas de libération pour RB-C1. |
| 4 | CA-CHR-003-1 (Orbe : rapprochée du centre) | Le mannequin était à (6, −20). Le projectile (rayon 2) le manque et forme sa zone en fin de course, à 40 studs. Le mannequin, à environ 21 studs de cette zone, n'est donc **pas dans l'Orbe**, contrairement à ce que le critère suppose. | Test (géométrie du scénario) | Mannequin placé à 6 studs du bout de course, (6, −40), hors de la ligne du projectile mais dans la zone (rayon 8). Assertions renforcées : zone en fin de course, cible **jamais en stun** pendant la zone (contrôle à chaque frame), toujours en garde, garde entamée. |
| 5 | VS-C2 (total 10,5 au lieu de 15,5) | Même cause que le n° 3 : le 4ᵉ M1 était refusé. Le coup 1 valait bien 4,5. | Test | `m1Chain`. Assertions inchangées (coup 1 = 4,5 ; total 15,5). RB-C4 corrigé de la même façon : le 1er M1 tombait pendant l'invulnérabilité de relevé, donc était ignoré. Le combo démarre maintenant à la fin de cette invulnérabilité, que le dash offensif du combo couvre. Le test vérifie que le coup 1 et le finisher portent, et que le finisher tombe dans la fenêtre anti-re-ragdoll. |

Aucun test n'a été affaibli : seules des erreurs de scénario (rythme, géométrie, limite non spécifiée) ont été corrigées, et chaque correction ajoute des assertions.

## 3. Commandes et résultats chiffrés

| Commande (racine du dépôt) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0** : « toutes les vérifications passent » (stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9 ; build `build/UB.rbxlx`) |
| `tools/bin/lune.exe run tests/run.luau` | **365 réussis, 0 échec** (à la reprise : 355 / 5) |
| Suites T-010 | FighterKits **38/38**, FighterRegistry **11/11**, FighterShapes **7/7**, soit **56/56** |
| `python tools/check/check_source.py` | 91 fichiers conformes (aucun nombre hors Config, aucun `rbxassetid`) |
| `stylua --check src tests` ; `selene src tests` | OK ; OK |

### 3.1 Couverture des critères de la fiche (critère 2)

| Critère | Test(s) Lune |
|---|---|
| TA-CHR-001-1 | FighterRegistry « TA-CHR-001-1 » (Rafale à 0,25 s et 10 dégâts rejetée) |
| CA-CHR-001-1, CA-CHR-001-2, RG-CHR-01/03/05/07/08 | FighterKits « CA-CHR-001-1 », « RG-CHR-07 » × 2 ; FighterRegistry |
| TA-CHR-002-1 | « Poing Fronde touche à 29 studs, pas à 31 » |
| TA-CHR-002-2 | « Rafale sur un Bloqueur : garde brisée au 4ᵉ coup » |
| TA-CHR-002-3 | « Ressort Météore à 30 studs : arrivée à 20 ± 1 » (+ rayon 9 / 11) |
| TA-CHR-002-4 | « Poing Colosse 17 studs à 30° / 19 studs » |
| TA-CHR-002-5 | FighterRegistry « TA-CHR-002-5 » (dash offensif de 27,6 studs) |
| TA-CHR-002-6 (RB-C1 à RB-C4) | « RB-C1 / RB-C3 », « RB-C2 » (**ajouté**), « RB-C4 » |
| CA-CHR-002-3, TA-CBT-003-3 | « Le Grappin traverse la garde ; esquivé par l'invulnérabilité » |
| TA-CHR-003-1 à 5 | Tests homonymes |
| TA-CHR-003-6 (VS-C1 à VS-C4) | « VS-C1 » (**ajouté**), « VS-C2 », « VS-C3 » (**ajouté**), « VS-C4 » |
| CA-CHR-003-1, CA-CHR-003-2 | Tests homonymes ; CA-CHR-003-3 : diffusion du cercle dès t = 0 (partie serveur, dans TA-CHR-003-5) |
| TA-ULT-001-1, TA-ULT-001-2 | Tests homonymes ; A1, A3, E1, CA-ULT-001-1 ; TA-CBT-010-2 (jauge à 25 après échec) |
| RG-PVP-01 (contrat T-011) | « clearFor supprime orbe et marquage, coupe l'ultime sans toucher à la jauge » |

Critères **sans test automatique** (rien n'est déclaré passé) : CA-CHR-002-1 (tolérance ± 5 % sur mannequin, en Studio), CA-CHR-002-2 (bras attaché à l'épaule, capture à 60 et 30 FPS), CA-CHR-003-3 côté affichage, TA-CHR-003-4 « visible par les 2 clients », CA-ULT-001-2 (10 déclenchements), CA-ULT-001-3 (200 ms de latence). Tous sont couverts par le scénario du §6.

## 4. Greps des critères 3 à 5

**Critère 3 : aucun dégât hors `CombatApi.applyHit`.** `grep -rn "applyHit\|\.hp\b\|Health" src/server/Services/Fighters src/shared/Fighters src/client/Controllers/Fighters` : les seuls appels de dégâts sont `self.api.applyHit` dans `Runtime.luau` (coup de capacité, coups de zone de l'Orbe, maintien du stun, rupture de la Fracture, capture, coups secondaires et dégâts finaux de l'ultime). Dans le service, `api` est `CombatApi` lui-même. Aucune écriture de PV ni de `Humanoid.Health`.

**Critère 4 : aucune valeur `[EQ]` en dur.** `check_source.py` ne trouve aucun littéral numérique autre que 0 et 1 dans `src/` hors `Config/`. Les littéraux restants dans le service et le contrôleur sont 0 et 1 (bornes, `1 - k`). Les tests contiennent des distances de scénario (29, 31, 6...), mais les valeurs de kit sont lues dans `Config.Fighters`.

**Critère 5 : aucun `rbxassetid`.** `check_source.py` est OK. Les 67 identifiants `UB_Anim_*`, `UB_Vfx_*`, `UB_Sfx_*` et `UB_Mesh_*` de `Config/Fighters` sont tous connus du manifeste, des ajouts T-015, T-016 et T-017, ou des catalogues T-014, T-015 et T-016 (contrôle Python du 18/12 : 0 absent). Si un contenu manque, la façade joue un placeholder.

## 5. Validation serveur des intentions (critère 6, pour la revue AG-10)

| Remote | Contrôles |
|---|---|
| `AbilityCast { slot, aim, point?, seq }` | Net/Guard : schéma (slot entier de 1 à 4, `aim` unitaire non nul, `point` borné), débit. Service : `SlotNames[slot]`, CombatApi prêt. Runtime : combattant effectif (`Registry.resolve`), kit valide au chargement, comportement connu, position serveur, direction horizontale non nulle (sinon l'orientation serveur), « en l'air » décidé par le serveur (`CanCastInAir`). `CombatApi.startAction` : état 10.0.3, IC-08, cooldown du slot. Portées, cônes, sphères, cylindres, lignes, obstacles et ligne de vue sont calculés avec les positions serveur. `point` est borné à `TargetPointMaxDistance` et posé au sol par le serveur. Le Grappin ne saisit qu'à 25 + 4 studs au plus de la position serveur. |
| `UltimateCast { aim, seq }` | Idem, plus jauge pleine (`startAction`) et `Combat.Ultimate.CanCastInAir`. Le point de l'Implosion est déduit côté serveur (cible dans le cône de verrouillage, à 40 studs au plus), jamais lu chez le client. |
| `FighterSelect { fighterId }` | `Registry.canSelect` : Id connu, statut `active` et kit présent, hors match (`UB_MatchId`), hors file (`UB_Context = Queue`), contexte Hub ou Training, différent du combattant actuel, délai de 5 s (`UB_FighterSwapReadyAt`, horloge serveur). Refus aussi si l'état de combat n'est pas `Neutral` (**I-6**). |

Refus renvoyés par `IntentResult { remote, seq, reason }`. Le client arrête alors son animation locale et signale le refus au slot (`Actions.reject`).

## 6. Scénario Studio pour le propriétaire (critère 7)

Préparation : `rojo serve` (ou ouvrir `build/UB.rbxlx`), puis Test > Serveur local avec **2 joueurs** (P1, P2). Hors match, deux joueurs ne se touchent pas : utiliser un mannequin (modèle R6 tagué `UB_Dummy`) ou un match T-011. Pour tester l'ultime sans attendre, régler la jauge dans la console serveur : `require(game.ServerScriptService.Server.Services.Combat.CombatApi).setAwakening(game.Players.<P1>, 100)` (chemin selon `default.project.json`).

1. **Changement de combattant.** P1 a Rubber Brawler par défaut (attribut `UB_FighterId`). Via le menu T-012 (ou `FighterSelect` en console client), choisir Void Sorcerer : l'attribut change. Redemander aussitôt : refus `wait_cooldown`. Après 5 s : accepté. Avec `UB_Context = "Queue"` : refus `locked_queue`. Après une reconnexion, le choix est conservé (profil).
2. **Poing Fronde (1).** Mannequin à 29 studs : touché, 9 PV, recul de 12 studs. À 31 studs : rien. Le bras (bloc orange) reste attaché à l'épaule. Capture image par image à 60 FPS et à 30 FPS (CA-CHR-002-2). Derrière un mur : le poing s'arrête au mur. P2 lève sa garde juste avant l'impact : P1 est en stun 1,0 s.
3. **Rafale (2).** Mannequin à 5 studs en garde : 8 coups, garde brisée au 4ᵉ. Un coup reçu pendant la Rafale l'arrête.
4. **Grappin (3).** Cible en garde à 20 studs : saisie, traction jusqu'à 2,5 studs, coup de tête de 7. P2 fait un dash latéral au bon moment : le Grappin le manque.
5. **Ressort Météore (4).** Mannequin à 30 studs : arrivée à environ 20 studs. Mannequin à 15 studs : 10 dégâts et ragdoll. Mur sur le trajet : arrêt devant le mur.
6. **Poing Colosse (G).** Mannequin à 17 studs et 30° : cinématique de 2,5 s (orbite lente chez P1 et la cible seulement ; P2 voit la vue normale), 30 dégâts à la fin, jauge à 0. Mannequin à 19 studs : échec, jauge à 25. Option « secousses réduites » : zoom simple.
7. **Orbe (1, Void Sorcerer).** Mannequin à 40 studs : zone après environ 0,9 s, 6 dégâts. Cible en garde dans la zone : attirée au centre, sans stun.
8. **Onde (2).** Recul d'environ 22 studs ; parée par une garde levée 0,15 s avant.
9. **Pas du Néant (3).** Terrain dégagé : 30 studs. Contre un mur, 20 essais : toujours devant le mur. Dans le dos d'un mannequin, puis M1 dans la seconde : 4,5 dégâts.
10. **Fracture (4).** Clic au sol : cercle visible **sur les 2 clients** à 0,40 s, rupture à 1,20 s. Une cible qui sort avant 1,20 s n'est pas touchée.
11. **Implosion (G).** Cercle rouge visible par P1 **et P2** dès l'appui. Un dash latéral pendant l'activation fait échouer l'ultime (jauge 25). Sinon : cinématique de 2,5 s et 30 dégâts. Avec 200 ms de latence simulée (« Incoming Replication Lag »), le cercle apparaît au moins 0,4 s avant l'impact (CA-ULT-001-3).
12. **Ultimes croisés et déconnexion.** Deux ultimes qui se touchent : le premier lancé s'applique et l'autre lanceur retrouve 100. Fermer le client du lanceur pendant la cinématique : la cible prend 30 dégâts et est libérée.

## 7. Interprétations ouvertes (non tranchées par le CdCF ni `docs/05-Design`)

| ID | Sujet | Choix fait (réversible par configuration ou test) | À trancher par |
|---|---|---|---|
| I-1 | Cible **exactement** au bord d'une forme (sphère du Ressort Météore à 10 studs). Plus largement, T-009 compte le corps de la cible (`HurtboxMargin` 0,5 + `HurtboxBodyRadius` 1) alors que T-010 mesure au centre (`AbilityHurtboxMargin = 0`, compatible avec TA-CHR-002-1 : 29 touché, 31 manqué). | Bord inclus (≤), mesure au centre. Pas d'assertion sur le bord exact. | AG-02 / AG-03 |
| I-2 | VS-C1 : la libération à 3,0 s n'est atteinte que si la chaîne M1 démarre au plus tôt environ 0,36 s après la fin de l'Orbe. En partant dès que le lanceur est libre, le temps bloqué cumulé est d'environ 2,85 s : le relevé n'est pas compté, et le ragdoll finit avant 3,0 s. | Le test fait marcher le lanceur jusqu'à la cible (7 studs à 16 studs/s) avant le 1er M1 : libération obtenue. | AG-02 |
| I-3 | « Dernier point libre » du Ressort Météore. | Tronçons prolongés de la demi-largeur du corps (1 stud), pour ne jamais atterrir sur ou dans un obstacle. | AG-02 |
| I-4 | Point de l'Implosion : `UltimateCast` ne porte que `aim`. | Cible la plus proche dans le cône de verrouillage, à 40 studs au plus, sinon 40 studs dans la direction visée. Point figé au début de l'activation. | AG-02 (ou ajout de `point` au schéma, via AG-00) |
| I-5 | Stun de zone de l'Orbe. | `ZoneStunDuration` 0,25 s `[EQ-proposé T-010]` renouvelé toutes les 0,2 s, sauf pour une cible en garde (CA-CHR-003-1 : « sans stun »). | AG-02 |
| I-6 | Changement de combattant en pleine action (dans le hub). | Refusé (`not_ready`) si l'état n'est pas `Neutral`. Les capacités en cours sont coupées au changement. Garde-fou non écrit dans RG-CHR-03. | AG-02 / AG-00 |
| I-7 | Caméra P2 des ultimes (demande AG-00 du 18/12). | Orbite lente scriptée côté client, lanceur et cible seulement : rayon 16, hauteur 7, 24°/s (`Tech.CinematicCamera`, valeurs techniques de placeholder). Zoom si « secousses réduites ». | AG-05 / AG-08 |

## 8. Réserves

1. **Aucune exécution dans Studio par AG-04** (pas d'accès). Côté Roblox, `FighterService` et `FighterController` sont vérifiés seulement par Rojo build, Selene et StyLua : ils ne sont pas testés en jeu. Le scénario du §6 reste à jouer par le propriétaire.
2. **Déplacements scriptés** (saut, traction, cinématique) : `HumanoidRootPart.Anchored` est posé par le serveur sur des personnages dont le client a la propriété réseau. Il faut vérifier dans Studio l'absence d'à-coups ; sinon, passer à un mover comme pour le knockback de T-009.
3. **Bras du Rubber Brawler** : placeholder PH-M Block (`Tech.ArmUseMesh = false`) tant que la réserve R3 de T-013 n'est pas levée.
4. **RG-CHR-05, vitesse par combattant** : `Registry.walkSpeed` est prêt, mais `WalkSpeed` appartient à `CombatService` (T-009, demande DE-1 à AG-00). Sans effet en Alpha : les deux combattants ont le modificateur 1,0.
5. **Contrat T-011** : le match doit appeler `FighterService.clearFor(player)` avec `CombatApi.resetCombatant` au début du round, et attendre `FighterService.inCinematic(player) == false` avant d'évaluer la fin du round (A4).
6. **Revue AG-10** des trois remotes (§5) et **relecture AG-02** des kits et des interprétations I-1 à I-7 : à faire.
7. **Contenus** : animations, VFX et sons par identifiant ; tant qu'ils ne sont pas publiés, les façades jouent leurs replis (PH-A, PH-V, PH-S0).

## 9. Corrections du 20/12/2026 (lots 1 et 2 de la décision AG-00 du 20/12/2026)

Agent : AG-04. Branche `dev`, partie de l'arbre de travail après le commit `beb1994`, **sans commit**. État de départ : Lune 375/375.
Tests de mutation et essais faits **uniquement dans des copies temporaires** du dépôt (`src`, `tests`, plus les deux manifestes que lit `Effects.spec`), dans le dossier temporaire de session, jamais dans le dépôt. La copie sans mutation passe la suite complète, ce qui sert de témoin.

### 9.1 S-07 : Orbe d'Attraction contre un mur (lot 1, bloquant)

- **Constat (revue AG-10)** : au contact d'un mur, le centre de la zone était posé sur la surface. Un rayon qui part d'une surface ne la détecte pas : coups de zone et maintiens passaient à travers le mur. L'attraction (`PivotTo`) ne regardait ni la ligne de vue ni les obstacles, ce qui faisait traverser le mur à la cible.
- **Correctif** (`src/shared/Fighters/Runtime.luau`, `updateOrb` et `zoneMembers`) :
  1. Quand le contact est un mur (et non une cible), le centre recule de `ProjectileRadius` le long de `-dir`, borné à 0.
  2. `zoneMembers` ne retient que les membres **en ligne de vue du centre**, avant la troncature à `MaxTargets`. Le même filtre sert à l'attraction, aux coups de zone et aux maintiens `_Hold` : un membre caché n'est ni attiré, ni frappé, ni maintenu.
  3. Chaque pas d'attraction sonde `world.obstacle(position, position + dir × (pas + HurtboxBodyRadius))`. Le pas est réduit pour s'arrêter à une demi-largeur de corps de l'obstacle, et il est annulé s'il devient nul.
- **Tests ajoutés** (`tests/FighterKits.spec.luau`) :
  - « S-07 : Orbe contre un mur fin : la cible derrière n'est ni attirée, ni frappée, ni maintenue ». Mur à z = −10, cible à 4 studs derrière. Assertions : centre à −10 + 2, PV intacts, aucune entrée `PullOrb` ni `PullOrb_Hold` au journal, jamais en stun, position inchangée. Témoin : une cible du même côté que le lanceur est attirée et frappée 3 fois.
  - « S-07 : le pas d'attraction s'arrête devant un obstacle (ligne de vue forcée) ». La ligne de vue est forcée à vrai pour isoler l'arrêt du pas. La cible ne passe jamais le mur et s'arrête à `HurtboxBodyRadius` de celui-ci.
- **Mutations (copies temporaires)** :

| Mutation | Résultat |
|---|---|
| Témoin sans mutation | 377/377 |
| S-07 (1) : recul du centre supprimé | **Détectée** : « centre reculé du rayon du projectile » |
| S-07 (2) : filtre de ligne de vue des membres supprimé | **Détectée** : « aucun coup de zone à travers le mur : attendu 100, obtenu 94 » |
| S-07 (3) : arrêt du pas devant l'obstacle supprimé | **Détectée** : « jamais de l'autre côté du mur » |
