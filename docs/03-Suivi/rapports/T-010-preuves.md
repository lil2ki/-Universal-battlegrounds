# T-010 — Preuves de livraison (Rubber Brawler, Void Sorcerer, capacités et ultimes)

| Champ | Valeur |
|---|---|
| Tâche | T-010 (FON-CHR-001, FON-CHR-002, FON-CHR-003, FON-ULT-001 ; CTR-PI-01 ; ENF-ACC-004, ENF-VIS-003) |
| Agent | AG-04 |
| Date | 18/12/2026 (reprise après interruption) ; 22/12/2026 (lots 1 et 2 de la décision AG-00 du 20/12/2026, §9) |
| Statut proposé | 18/12/2026 : LIVRÉ (à contrôler). 22/12/2026 : lots 1 et 2 prêts pour validation, après recontrôle AG-09 et revue ciblée AG-10 (§9.10) |
| Branche | `dev` ; lots 1 et 2 intégrés en l'état au commit `354afb1`, compléments du 22/12/2026 sans commit (AG-15 intègre) |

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
   **Contrôle S-03 (propriété réseau)** : dans un match T-011, P1 saisit P2. Juste après le coup de tête, dans la console serveur (commande préparée à l'avance) : `local r = game.Players.<P2>.Character.HumanoidRootPart; print(r.Anchored, r:GetNetworkOwner())`. Attendu : `false  <P2>`. Avec le mannequin pour cible, `GetNetworkOwner()` vaut `nil` (serveur). P2 ne doit sentir aucun à-coup en reprenant le contrôle (réserve 2).
5. **Ressort Météore (4).** Mannequin à 30 studs : arrivée à environ 20 studs. Mannequin à 15 studs : 10 dégâts et ragdoll. Mur sur le trajet : arrêt devant le mur.
6. **Poing Colosse (G).** Mannequin à 17 studs et 30° : activation de 0,7 s, cinématique de 2,5 s (orbite lente chez P1 et la cible seulement ; P2 voit la vue normale), 30 dégâts à la fin (vers 3,2 s), jauge à 0. Mannequin à 19 studs : échec, jauge à 25, récupération jusqu'à environ 1,7 s. Option « secousses réduites » : zoom simple.
   **Contrôle S-03** : pendant la cinématique, `game.Players.<P1>.Character.HumanoidRootPart.Anchored` vaut `true`. Après la fin : `print(r.Anchored, r:GetNetworkOwner())` sur la racine de P1, attendu `false  <P1>`. Même chose dans un match T-011 avec P2 pour cible : attendu `false  <P2>` sur la racine de P2. Avec le mannequin : `nil`.
7. **Orbe (1, Void Sorcerer).** Mannequin à 40 studs : zone après environ 0,9 s, 6 dégâts. Cible en garde dans la zone : attirée au centre, sans stun. **Mur (S-07)** : Orbe tirée sur un mur fin, mannequin à 4 studs derrière : la zone se pose devant le mur, le mannequin n'est ni attiré ni touché.
8. **Onde (2).** Recul d'environ 22 studs ; parée par une garde levée 0,15 s avant.
9. **Pas du Néant (3).** Terrain dégagé : 30 studs. Contre un mur, 20 essais : toujours devant le mur. Dans le dos d'un mannequin, puis M1 dans la seconde : 4,5 dégâts.
10. **Fracture (4).** Clic au sol : cercle visible **sur les 2 clients** à 0,40 s, rupture à 1,20 s. Une cible qui sort avant 1,20 s n'est pas touchée. **Mur (S-05)** : clic derrière un mur, mannequin derrière ce mur : le cercle se pose devant le mur, le mannequin n'est pas touché.
11. **Implosion (G).** Cercle rouge visible par P1 **et P2** dès l'appui. Un dash latéral pendant l'activation fait échouer l'ultime (jauge 25). Sinon : cinématique de 2,5 s et 30 dégâts. Avec 200 ms de latence simulée (« Incoming Replication Lag »), le cercle apparaît au moins 0,4 s avant l'impact (CA-ULT-001-3). **Mur (S-05)** : mannequin derrière un mur plein, dans le cône de visée : aucun verrou, le cercle se pose devant le mur, échec (jauge 25).
   **Contrôle S-03** : pendant la cinématique, `Anchored` vaut `true` pour P1 et pour la cible. Après la fin : `print(r.Anchored, r:GetNetworkOwner())` sur la racine de P1, attendu `false  <P1>`. Dans un match T-011 avec P2 pour cible : attendu `false  <P2>` sur la racine de P2. Avec le mannequin : `nil`.
12. **Ultimes croisés et déconnexion.** Deux ultimes qui se touchent : le premier lancé s'applique et l'autre lanceur retrouve 100. Fermer le client du lanceur pendant la cinématique : la cible prend 30 dégâts et est libérée. **Épinglages (S-04, 3 joueurs en match)** : P1 saisit P3 au Grappin, et P2 lance l'Implosion sur P3 pendant la traction. La saisie s'arrête sans coup de tête, P3 reste ancré pendant toute la cinématique, puis `GetNetworkOwner()` de P3 vaut `<P3>`.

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

## 9. Corrections des lots 1 et 2 (décision AG-00 du 20/12/2026)

Agent : AG-04. Branche `dev`. État de départ : Lune 375/375 au commit `beb1994`. Corrections codées les 20 et 21/12/2026 ; la passe a été interrompue, puis intégrée en l'état au commit de synchronisation `354afb1`. Le 22/12/2026 : inventaire point par point (lecture du code et des tests), compléments, mutations rejouées et preuves complétées, **sans commit** (AG-15 intègre).
Tests de mutation et essais faits **uniquement dans des copies temporaires** du dépôt (`src`, `tests`, plus les deux manifestes que lit `Effects.spec`), dans le dossier temporaire de session, jamais dans le dépôt. La copie sans mutation passe la suite complète, ce qui sert de témoin.

Fichiers touchés par les lots 1 et 2 (tous dans la liste autorisée de la fiche) :

| Fichier | Nature |
|---|---|
| `src/shared/Config/Fighters.luau` | `Ultimate.Activation` du Poing Colosse : 0,60 → 0,70 (point 8). Clés `Tech` : `AimWallMargin` `[EQ-proposé T-010]` (S-05) ; `PinReasons` et `StepErrorLogInterval`, techniques (S-04, S-06) |
| `src/shared/Fighters/Runtime.luau` | S-07, S-05, S-06, S-04 (`pinOwner`, `move`, arrêt du Grappin), S-01 partie 1 |
| `src/shared/Fighters/PinCounter.luau` | **Créé** : compteur pur d'épinglage, par personnage et par motif (S-04) |
| `src/server/Services/Fighters/Pin.luau` | **Créé** : point d'ancrage unique côté serveur ; propriété réseau rendue au désancrage final (S-03, S-04) |
| `src/server/Services/Fighters/FighterService.luau` | `setPinned` passe par `Pin` (motif `FighterPin`) ; `pcall` externe du pas serveur (S-06) |
| `tests/FighterKits.spec.luau` | 18 tests ajoutés (38 → 56) ; test A3 réécrit (AN-01) ; instants de l'ultime lus dans la configuration (point 8) |
| `tests/FighterPins.spec.luau` | **Créé** : 6 tests du compteur d'épinglage |
| `docs/03-Suivi/rapports/T-010-preuves.md` | §6 (contrôles S-03, murs, épinglages) et §9 |

Aucun fichier de `docs/05-Design/`, de T-009 (`CombatApi`, `FighterState`, `Combat/**`), de `Net/**` ni de T-011 n'a été modifié. Le contrôleur client (`FighterController`) n'a pas changé.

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

Ces trois mutations ont été rejouées le 22/12/2026 sur le code final (S07-1 à S07-3, §9.10) : elles sont toujours détectées.

### 9.2 S-05 : Implosion et Fracture à travers les murs (lot 1, bloquant)

- **Constat (revue AG-10, recoupé par AG-00)** :
  - `prepare` (`PointCinematic`) choisissait la cible verrouillée dans le cône sans vérifier la ligne de vue entre le lanceur et la cible. `ultCandidates` regardait ensuite la vue depuis le centre, c'est-à-dire depuis la cible elle-même : la condition était toujours vraie.
  - `aimPoint` bornait la distance sans s'arrêter au premier obstacle.
  - Ces deux défauts contredisent `alpha-gameplay.md` §3.6, règle 4 : « Aucune capacité Alpha n'est `ignoreWalls` ».
- **Correctif** (`src/shared/Fighters/Runtime.luau`) :
  1. Dans `prepare`, un candidat n'est verrouillable que si `world.lineOfSight(origin, candidat)` est vrai. Une cible cachée est ignorée et on passe au candidat suivant. Sans candidat visible, le point vise droit devant (`aim × PointMaxDistance`), borné au mur par `aimPoint`. C'est le défaut réversible retenu par AG-00, à confirmer par AG-02 avec I-4.
  2. `aimPoint` (Fracture et Implosion) lance un rayon horizontal du lanceur vers le point, prolongé de `AimWallMargin`. S'il touche un obstacle, le point recule à la distance du mur moins `AimWallMargin`, sans descendre sous 0. C'est la règle du point d'arrivée du Pas du Néant (`teleportDestination`). Le point est ensuite posé au sol.
  3. Nouvelle clé `Config.Fighters.Tech.AimWallMargin = 1.5`, marquée `[EQ-proposé T-010]`. Elle reprend la valeur de `VoidStep.WallMargin`.
- **Tests ajoutés** (`tests/FighterKits.spec.luau`) :
  - « S-05 : Implosion : cible derrière un mur : ni verrou ni dégâts ; point droit devant, borné au mur ». Mur à z = −10, mannequin à −30. Assertions : point diffusé à −10 + `AimWallMargin`, aucune cinématique, échec diffusé, PV intacts, jauge à `AfterMiss`.
  - « S-05 : Implosion : la cible la plus proche est cachée -> verrou sur la cible visible suivante ». La cible D, la plus proche, est derrière le mur x = 3 ; E, plus loin, est visible. Verrou sur E, cinématique de E, D jamais en `Cinematic`, PV de D intacts.
  - « S-05 : Fracture : point derrière un mur -> rupture devant le mur, cible derrière épargnée ». Mur à z = −8, point et mannequin à −12 : marquage à −8 + `AimWallMargin`, rupture devant le mur, aucun dégât. Témoin : un point à −5, devant le mur, n'est pas déplacé, et la cible y est touchée.
- **Mutations** : S05-1 (verrou sans ligne de vue), S05-2 (`aimPoint` ignore les murs) et S05-3 (`aimPoint` sans recul) sont **détectées** (§9.10).
- **Remarque** : une cible collée à un mur, à moins de `AimWallMargin` devant lui, rapproche le centre de l'Implosion d'au plus 1,5 stud vers le lanceur. Elle reste dans la sphère (rayon 7).

### 9.3 S-06 : robustesse du pas serveur et sortie de cinématique (lot 1, bloquant)

- **Constat (revue AG-10)** : la boucle `Heartbeat` n'avait pas de `pcall`. Une erreur dans un comportement ou un appel au monde arrêtait le pas pour toutes les actions et tous les effets de l'instance, puis se répétait à chaque frame. Les personnages restaient ancrés et `inCinematic` restait vrai, ce qui bloquait la fin de round de T-011. `clearFor`, par `cancel`, coupait aussi une cinématique sans en sortir les participants.
- **Correctif** :
  1. `Runtime.step` isole chaque action (`stepCast`) et chaque effet (`stepEffect`) dans un `pcall`.
  2. En cas d'erreur sur une action, `abortCast` :
     - journalise par `world.log`, c'est-à-dire `warn` en jeu ;
     - marque l'action `done` ;
     - rend chacun de ses épinglages, chaque `setPinned(false)` dans un `pcall` ;
     - sort les deux participants d'une cinématique (`releaseCinematic`) ;
     - diffuse `Cancel { reason = "error" }`, pour que le client coupe animation et caméra.

     La jauge d'Éveil n'est pas touchée : l'erreur vient du serveur, pas du joueur.
  3. En cas d'erreur sur un effet, `abortEffect` journalise, marque l'effet `done` et diffuse `ZoneEnd { despawn = true }`. Les autres actions et effets continuent au même pas.
  4. `cancel` appelle `releaseCinematic`. Ainsi `clearFor`, ou toute annulation pendant une cinématique, remet le lanceur et la cible à `Neutral`, sauf un participant pris entre-temps dans une autre cinématique.
  5. **Complément du 22/12/2026** :
     - `releaseCinematic` isole la sortie de chaque participant. Avant, `released` était posé avant les appels : une erreur sur le lanceur, dont le personnage est déjà retiré par exemple, aurait laissé la cible en `Cinematic`.
     - `Runtime.clearFor` isole chaque arrêt (en cas d'erreur, l'action est traitée par `abortCast`) et chaque diffusion de `ZoneEnd`. `clearFor` ne lève donc jamais. C'est important parce que T-011 l'appelle à chaque round (voir S-01 de `T-011-revue-AG-10.md`).
  6. `FighterService` garde un `pcall` externe autour de `runtime:step`, pour l'horloge et la purge. Une même erreur répétée n'est journalisée qu'une fois par `Tech.StepErrorLogInterval` (5 s, valeur technique).
- **Tests** (`tests/FighterKits.spec.luau`) :
  - « S-06 : une action qui lève une erreur est isolée : les autres continuent au même pas, tout est désépinglé ». Un `world.moveTo` en panne sur D : le Grappin de B tire E au pas même de l'erreur. Erreur journalisée, D désépinglé, aucune demande restante, pas de coup de tête sur D, Grappin de B mené au bout, action retirée, `Cancel` diffusé.
  - « S-06 : un effet qui lève une erreur est retiré seul ; les autres effets continuent au même pas ». Deux Orbes : celle qui attire D, en panne, est retirée avant tout coup ; l'autre frappe 3 fois, et `ZoneEnd` est diffusé.
  - « S-06 : une cinématique dont la fin lève une erreur : participants libérés, inCinematic faux ». La pose finale de la cible lève une erreur : `inCinematic` est faux pour les deux, `cinematicCount` vaut 0, aucun des deux n'est en `Cinematic`, et les deux sont désépinglés.
  - « S-06 : clearFor pendant une cinématique libère les deux participants (lanceur ou cible) ». `clearFor` est appelé sur le lanceur puis sur la cible : les deux sont `Neutral`, désépinglés, la jauge est conservée et il n'y a aucun dégât ensuite.
  - **Ajouté le 22/12/2026** : « S-06 : clearFor sous panne (sortie du lanceur, diffusion) : cible libérée, orbe retirée, aucune erreur levée ». `setCinematic(lanceur, false)` et la diffusion de `Cancel` lèvent une erreur. Résultat : `clearFor` ne lève pas, la cible est `Neutral`, `inCinematic` est faux, les deux sont désépinglés, l'Orbe du lanceur est retirée, les pannes sont journalisées et il n'y a aucun dégât ensuite.
- **Mutations** : S06-1 à S06-8 sont **détectées** (§9.10). Elles couvrent l'isolation des actions et des effets, le désépinglage, la sortie de cinématique, la marque `done`, l'isolation dans `clearFor` et l'isolation par participant.

### 9.4 AN-01 : test A3 « deux ultimes qui se touchent » (lot 1, bloquant)

- **Constat (contrôle AG-09)** : l'ancien test lisait la jauge de B à 0,75 s, alors qu'elle vaut toujours 100 (elle n'est consommée qu'à la fin de l'ultime), et les états `Cinematic` des deux joueurs. Il ne distinguait pas l'ultime qui s'applique : la mutation M4 survivait.
- **Correctif (test seulement, code inchangé)** : le test est réécrit avec deux départs de B, lus dans la configuration. L'écart vaut `Implosion.Activation − ColossusFist.Activation`, soit 0,10 s depuis la décision du point 8.
  - Départ à la moitié de l'écart : B évalue avant A et constate le conflit.
  - Départ à l'écart entier : B évalue à la même frame que A, et l'ordre de lancement départage.

  Assertions, pour chaque départ :
  1. seul A inflige des dégâts : PV de B = 100 − 30, une seule entrée `Implosion` au journal ;
  2. la jauge de A vaut `AfterHit` (0) à la fin, et `UltEnd` vient de A ;
  3. la jauge de B vaut `Max` (100) après la fin ;
  4. B n'inflige aucun dégât : PV de A = 100, aucune entrée `ColossusFist*` au journal.
- **Mutation M4** (`rival.startAt < cast.startAt` devient `>` dans `evaluateUlt`) : **détectée** par le test A3 et par le test S-01 du conflit (§9.7).
  Diagnostic sur copie : M4 appliquée, avec un TestKit qui note chaque assertion fausse au lieu d'interrompre le test. **Chacune des 4 assertions échoue pour les deux départs** :

| Assertion (départ 0,05 s et 0,10 s) | Attendu | Obtenu sous M4 |
|---|---|---|
| Seul A inflige des dégâts (PV de B) | 70 | 100 |
| Dégâts finaux de A au journal | 1 | 0 |
| Jauge de A à 0 à la fin | 0 | 100 |
| Jauge de B à 100 après la fin | 100 | 0 |
| B n'inflige aucun dégât (PV de A) | 100 | 70 |
| Aucun coup du Poing Colosse au journal | 0 | 2 |

- **Mutation M4b** (`rival.conflict = false` : l'autre lanceur ne retrouve pas sa jauge) : **détectée** au départ de 0,10 s, avec une jauge de B à 25 au lieu de 100.

### 9.5 S-04 : épinglages comptés, point d'ancrage unique (lot 2)

- **Constat** :
  - Revue AG-10 de T-010 : les épinglages étaient tenus par action, alors que l'ancrage est un état unique du personnage. Une action qui finissait désancrait un personnage qu'une autre action tenait encore. Le Grappin continuait aussi de tirer une cible prise dans l'ultime d'un tiers.
  - Revue AG-10 de T-011 (S-04) : `MatchService.setFrozen` et `FighterService.setPinned` écrivaient tous deux `Anchored`, sans coordination.
- **Correctif** :
  1. `src/shared/Fighters/PinCounter.luau` (pur, testé sous Lune) tient un compteur par personnage et par motif.
     - `apply(key, true)` n'est appelé qu'au passage de 0 à 1, et `apply(key, false)` qu'au retour à 0.
     - Une libération sans demande en cours pour ce motif est ignorée : un motif ne libère jamais celui d'un autre.
     - Un motif inconnu lève une erreur.
  2. `src/server/Services/Fighters/Pin.luau` est le point d'ancrage unique côté serveur, et le seul module de T-010 qui écrit `HumanoidRootPart.Anchored`. T-011 y passera à son lot 2.
     - Motifs : `FighterPin` et `MatchFreeze` (`Tech.PinReasons`).
     - Au désancrage final, la propriété réseau est rendue (§9.6).
     - À `PlayerRemoving`, les demandes du joueur sont oubliées.
     - API au §9.9.
  3. `FighterService.setPinned` appelle `Pin.acquire` et `Pin.release` avec le motif `FighterPin`. Le Runtime ne fait qu'une demande par action et par personnage (`pin` et `unpin` sont idempotents par action).
  4. Dans le Runtime, `pinOwner(key)` désigne la dernière action en cours qui a épinglé `key`. `move(source, key, …)` ignore le déplacement scripté si une autre action a la main. Cela vaut pour la traction du Grappin, l'arc du Ressort Météore, la pose de fin de cinématique, le Pas du Néant (le lanceur tenu ne se téléporte pas) et l'attraction de l'Orbe (un membre tenu n'est pas attiré).
  5. `GrabLine` s'arrête si sa cible passe en `Cinematic` avec un autre partenaire. L'action est annulée (motif `target_cinematic`), sans traction ni coup de tête : la cinématique garde seule la main sur la cible.
- **Tests** :
  - `FighterKits` « S-04 (a) : Grappin puis Implosion d'un tiers sur la même cible : saisie arrêtée, épinglage maintenu ». Capture au milieu de la traction : D reste épinglé et immobile pendant toute la cinématique, sans coup de tête ni dégât du Grappin. `Cancel` porte le motif `target_cinematic`, seuls les dégâts de l'Implosion s'appliquent, les deux sont désépinglés à la fin et aucune demande ne reste.
  - `FighterKits` « S-04 (b) : Ressort Météore capturé en l'air par un ultime : épinglage maintenu, saut arrêté ». Deux ordres de lancement : l'ultime puis le saut, et le saut puis l'ultime. A est capturé en l'air, reste épinglé et immobile, il n'y a pas d'atterrissage du saut, les dégâts de l'Implosion s'appliquent, A est posé au sol et désépinglé.
  - `FighterKits` « S-04 (c) : l'Orbe n'attire pas une cible tenue par le Grappin ». Pendant le maintien de la saisie, la cible reste à `PullEndDistance`, puis le coup de tête est porté.
  - `FighterPins` (6 tests) : motifs connus ; ancrage au premier épinglage et désancrage au retour à 0 ; un motif ne libère jamais l'autre, gel du match pendant une capacité et l'inverse ; libération sans demande ; motif inconnu ; `refresh` et `clear`.
- **Mutations** : S04-1 (désancrage à chaque libération), S04-2 (un motif libère l'autre), S04-3 (`moveTo` accepté sans avoir la main) et S04-4 (Grappin poursuivi sur une cible en cinématique) sont **détectées** (§9.10).
  Le choix de la dernière action plutôt que de la première dans `pinOwner` n'est pas observable dans les flux actuels : une action plus ancienne qui tient la cible s'arrête toujours, le Grappin par `target_cinematic` et le saut par `cinematic`. Cette mutation équivalente n'est pas comptée.

### 9.6 S-03 : propriété réseau rendue au désancrage (lot 2)

- **Constat (revue AG-10)** : ancrer retire la propriété réseau au client. Au désancrage, le moteur la réattribue automatiquement, parfois au client le plus proche, qui simulerait alors la physique de la victime (risque de « fling »). Ce n'est pas vérifiable sans Studio.
- **Correctif** (`Pin.luau`, fonction `apply(key, false)`, appelée seulement au désancrage final) : `root.Anchored = false`, puis `AssemblyLinearVelocity = 0`, puis `root:SetNetworkOwner(propriétaire)` dans un `pcall`.
  - Le propriétaire est le joueur : la clé `Player`, ou `Players:GetPlayerFromCharacter(modèle)`. Pour un mannequin, c'est `nil`, c'est-à-dire le serveur.
  - Un échec est journalisé (`warn`) sans rien interrompre.
  - La règle vaut pour tous les motifs, donc aussi pour le gel du match une fois T-011 passé à `Pin`.
- **Tests** :
  - Sous Lune, le compteur n'appelle `apply(false)` qu'au retour à 0 (tests 2 et 3 de `FighterPins` ; la mutation S04-1 est détectée).
  - L'appel `SetNetworkOwner` lui-même est **NON TESTÉ**. C'est une API Roblox, et aucune doublure d'Instance n'existe sous Lune.
  - **La preuve en jeu reste au propriétaire** : le contrôle `GetNetworkOwner` est ajouté aux étapes 4 (Grappin), 6 (Poing Colosse) et 11 (Implosion) du scénario §6, et l'étape 12 couvre l'empilement des épinglages (S-04).
- **Mutation** : impossible sous Lune pour l'appel `SetNetworkOwner`, qui se trouve dans un module serveur et demande Roblox.

### 9.7 S-01, partie 1 : origine figée au lancement (lot 2)

- **Constat (revue AG-10)** : le cône du Poing Colosse, la portée du Grappin et le départage du conflit partaient de la position courante de `HumanoidRootPart`, que le client propriétaire contrôle. Une dérive de 5 studs pendant l'activation donnait au Poing Colosse une cible à 19 studs, au-delà de TA-CHR-002-4.
- **Correctif** (`Runtime.luau`) : `cast.origin`, la position serveur relevée dans `Runtime.cast`, est la référence pour :
  - le cône du Poing Colosse (`ultContains`, et `ultCandidates` pour la ligne de vue et le tri) ;
  - la ligne du Grappin (`launchLine` quand `grab` vaut vrai) et le contrôle de la portée de saisie ;
  - le contrôle du conflit A3 (`evaluateUlt`) ;
  - le verrou de l'Implosion, déjà calculé au lancement dans `prepare`, avec un centre figé.

  Le Poing Fronde, lançable en l'air, garde la position courante. La destination de traction du Grappin et la pose de fin de cinématique restent relatives à la position courante du lanceur. Cela ne peut pas allonger une portée : la saisie est déjà décidée depuis le point figé, et le lanceur est ancré pendant la cinématique.
- **Tests** (`tests/FighterKits.spec.luau`) :
  - « S-01 : Poing Colosse : dérive de 5 studs pendant l'activation, la cible à 19 studs n'est pas prise » (test demandé par la fiche). Pas de cinématique, échec, PV intacts, jauge à `AfterMiss`.
  - « S-01 : Grappin : dérive de 5 studs pendant l'activation, la cible à 28 studs n'est pas saisie ». Témoin : une cible à `Range − 1` est saisie.
  - **Ajouté le 22/12/2026** : « S-01 : Grappin : portée de saisie mesurée depuis le point figé, même si le lanceur recule ». Le lanceur recule au-delà de la tolérance de portée ; une cible à `Range − 1` du point de lancement est quand même saisie. Ce test tue la mutation S01-4, qui survivait sans lui.
  - **Ajouté le 22/12/2026** : « S-01 : conflit A3 évalué depuis le point figé : une dérive pendant l'activation n'y échappe pas ». B lance le Poing Colosse dans la sphère de l'Implosion de A, puis sort de la sphère par dérive. Le conflit est constaté par B, il n'y a aucune cinématique, les PV de A sont intacts et B retrouve 100. B, sorti de la sphère, n'est pas pris non plus : la position de la victime fait foi, comme dans TA-CHR-003-5.
- **Mutations** : S01-1 (cône depuis la position courante), S01-2 (ligne du Grappin depuis la position courante), S01-3 (conflit depuis la position courante) et S01-4 (portée de saisie depuis la position courante) sont **détectées** (§9.10).
- **Partie 2** (annulation `moved` et signal `Suspicion` au-delà d'une tolérance de dérive) : non faite. Elle est conseillée, pas exigée.

### 9.8 Poing Colosse : activation à 0,70 s (lot 2, décision du propriétaire du 20/12/2026)

- **Décision** : HYP-T006-03, CdCF v0.2, FON-CHR-002.
- **Correctif** : dans `src/shared/Config/Fighters.luau`, `Kits.RubberBrawler.Ultimate.Activation` passe de 0.60 à 0.70, avec le commentaire de la décision. C'est la seule valeur changée du kit, comme le montre `git diff beb1994`. La cinématique (2,5 s), les dégâts (30) et la récupération après échec (1,0 s) sont donc décalés de 0,1 s. La valeur reste dans la fourchette RG-ULT-01 (`TelegraphMin` 0,6, `TelegraphMax` 0,8) contrôlée par `Registry.validateAll`.
- **Test ajouté** : « Poing Colosse : activation à 0,70 s (décision du propriétaire du 20/12/2026, HYP-T006-03, CA-ULT-001-3) ». Ses instants sont écrits en clair, parce que ce test contrôle la configuration elle-même. Il vérifie :
  - l'annonce `Cast` est diffusée à t = 0 ;
  - rien n'est évalué à 0,65 s, donc pas à 0,60 s ;
  - la cinématique part entre 0,70 s et 0,70 s + 1 frame ;
  - l'écart entre l'annonce et l'impact vaut au moins 0,7 s, et au moins 0,5 s après 200 ms de latence aller (CA-ULT-001-3, marge de 0,1 s) ;
  - aucun dégât avant 3,15 s, puis 30 dégâts finaux entre 3,20 s et 3,20 s + 2 frames ;
  - un échec est évalué à 0,70 s ; la récupération est encore en cours à 1,65 s et terminée à 1,75 s.
- **Valeur lue dans la configuration** : TA-CHR-002-4, TA-ULT-001-1, TA-ULT-001-2, FON-ULT-001 A1 et CA-ULT-001-1 lisent `RB.Ultimate.Activation`, `CinematicDuration` et `MissRecovery`. Aucun 0,6 ne reste en dur : `grep -nE "0\.6([^0-9]|$)|0\.60" tests/Fighter*.spec.luau` ne renvoie rien. Le seul « 0,60 » est le texte d'une assertion du test du point 8. TA-CHR-002-4 vérifie en plus la récupération juste avant et juste après sa fin, et TA-ULT-001-1 que le M1 est reçu pendant l'activation.
- **Mutation P8** (activation remise à 0,60) : **détectée** par ce seul test. C'est voulu : les autres tests suivent la configuration.
- **Animation** : la reprise de `UB_Anim_RubberBrawlerColossusFist_Cast` à 42 f (0,7 s) relève d'AG-05 sous T-014, hors T-010. Le contrôleur la joue sur `ability.Activation`, sans changement de code.

### 9.9 API publique du module `Pin` (contrat pour T-011)

Module serveur `src/server/Services/Fighters/Pin.luau`. Depuis `Services/Match/MatchService.luau` : `local Pin = require(script.Parent.Parent:WaitForChild("Fighters"):WaitForChild("Pin"))`. Les appels sont sans attente (aucun yield) et réservés au serveur. La clé `key` est un `Player` (son personnage courant) ou le `Model` d'un mannequin, comme dans CombatService.

| Élément | Effet | Retour |
|---|---|---|
| `Pin.Reasons.FighterPin` | Motif des capacités T-010 (utilisé par `FighterService` seulement) | `"FighterPin"` |
| `Pin.Reasons.MatchFreeze` | Motif du gel des joueurs du match (T-011) | `"MatchFreeze"` |
| `Pin.acquire(key, reason)` | Ajoute une demande de ce motif ; ancre la racine au passage du total de 0 à 1 | total des demandes en cours |
| `Pin.release(key, reason)` | Rend **une** demande de **ce** motif ; sans effet s'il n'y en a pas. Au retour du total à 0 : `Anchored = false`, vitesse à zéro, propriété réseau rendue (§9.6) | total restant |
| `Pin.isPinned(key)` | Au moins une demande en cours, tous motifs confondus | `boolean` |
| `Pin.count(key, reason?)` | Nombre de demandes en cours, toutes ou d'un motif | `number` |
| `Pin.refresh(key)` | Réapplique l'ancrage au personnage courant s'il reste des demandes | `true` si réappliqué |
| `Pin.clear(key)` | Oublie toutes les demandes et désancre. Appelé **automatiquement** par `Pin` à `PlayerRemoving` | `true` s'il y avait des demandes |

Règles du contrat :

1. Chaque `acquire` doit être suivi d'exactement un `release` du même motif. Le personnage n'est désancré que lorsque toutes les demandes, de tous les motifs, sont rendues : un gel du match pendant une capacité, ou l'inverse, ne désancre jamais trop tôt (`FighterPins`, test 3).
2. Un motif inconnu lève une erreur : c'est une erreur de programmation. Un `release` en trop est ignoré.
3. `Pin` ne se branche pas lui-même sur `CharacterAdded`. Le détenteur d'une demande longue, ici T-011 pour `MatchFreeze`, appelle `Pin.refresh(player)` une fois la `HumanoidRootPart` présente, après avoir placé le personnage.
4. Plus aucune écriture directe d'`Anchored` sur un personnage hors de `Pin` : c'est la consigne du lot 2 de T-011.
5. Toute évolution du contrat (noms, sens, nouveaux motifs) passe par AG-00 et AG-03. Un nouveau motif s'ajoute dans `Config.Fighters.Tech.PinReasons`.

Usage conseillé à T-011, qui garde son `setFrozen` idempotent : ne demander et ne rendre qu'aux transitions.

```lua
local function setFrozen(player: Player, value: boolean)
	if value and not frozen[player] then
		frozen[player] = true
		Pin.acquire(player, Pin.Reasons.MatchFreeze)
	elseif not value and frozen[player] then
		frozen[player] = nil
		Pin.release(player, Pin.Reasons.MatchFreeze)
	end
end
-- onCharacterAdded, après placeInArena : if frozen[player] then Pin.refresh(player) end
```

Mise à jour du 22/12/2026 (lot 2 bis, N-04) : clé normalisée et retour de `refresh`, voir le §10.5. Les noms, les motifs et les règles 1 à 5 ne changent pas.

### 9.10 Bilan du 22/12/2026

**Commandes**

| Commande (racine du dépôt) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0** : « toutes les vérifications passent » (stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9 ; manifeste validé, `Assets.luau` régénéré sans changement, 19 tests Python OK, `check_source` : 107 fichiers conformes, build `build/UB.rbxlx`) |
| Tests Lune (dans `run.sh`) | **461 réussis, 0 échec** (458 au commit `354afb1`, plus les 3 tests ajoutés le 22/12) |
| Suites T-010 | FighterKits **56/56**, FighterRegistry **11/11**, FighterShapes **7/7**, FighterPins **6/6** : **80/80** |

**Mutations** (copies temporaires, suite Lune complète à chaque fois ; témoin sans mutation : 461/461) : **25 jouées, 25 détectées.**

| ID | Mutation | Détectée par (premier test en échec) |
|---|---|---|
| S07-1 | Recul du centre de la zone supprimé | S-07 mur fin : « centre reculé du rayon du projectile » |
| S07-2 | Filtre de ligne de vue des membres supprimé | S-07 mur fin : « aucun coup de zone à travers le mur » (94 au lieu de 100) |
| S07-3 | Arrêt du pas d'attraction supprimé | S-07 pas d'attraction : « jamais de l'autre côté du mur » |
| S05-1 | Verrou de l'Implosion sans ligne de vue | S-05 cible cachée : « verrou sur E » |
| S05-2 | `aimPoint` ignore les murs | S-05 Implosion (point à −40) ; S-05 Fracture |
| S05-3 | `aimPoint` sans recul `AimWallMargin` | S-05 Implosion (point à −10) ; S-05 Fracture |
| S06-1 | Actions non isolées dans `step` | S-06 action en erreur ; S-06 fin de cinématique en erreur |
| S06-2 | Effets non isolés dans `step` | S-06 effet en erreur |
| S06-3 | `abortCast` ne désépingle pas | 3 tests S-06 : « D désépinglé », « désépinglés » |
| S06-4 | `abortCast` ne sort pas de la cinématique | S-06 fin de cinématique : « lanceur sorti : Cinematic » |
| S06-5 | `cancel` ne libère pas les participants | S-06 `clearFor` : « lanceur libéré : obtenu Cinematic » |
| S06-6 | `abortCast` ne marque pas l'action `done` | 3 tests S-06 (coup de tête porté, `inCinematic` vrai) |
| S06-7 | `clearFor` sans isolation des arrêts | S-06 `clearFor` sous panne : « clearFor ne lève pas » |
| S06-8 | `releaseCinematic` sans isolation par participant | S-06 `clearFor` sous panne : « cible libérée : obtenu Cinematic » |
| M4 | Conflit A3 inversé (`<` devient `>`) | A3 (4 assertions sur 4, §9.4) ; S-01 conflit |
| M4b | L'autre lanceur ne retrouve pas sa jauge | A3, départ de 0,10 s : jauge de B à 25 |
| S04-1 | Désancrage à chaque libération | S-04 (a), S-04 (b), 2 tests `FighterPins` |
| S04-2 | Un motif libère celui d'un autre | `FighterPins` « un motif ne libère jamais celui d'un autre » |
| S04-3 | `moveTo` accepté sans avoir la main | S-04 (c) : « tenue par le Grappin » |
| S04-4 | Grappin poursuivi sur une cible en cinématique | S-04 (a) : « pas de coup de tête » |
| S01-1 | Cône du Poing Colosse depuis la position courante | S-01 Poing Colosse ; S-01 conflit |
| S01-2 | Ligne du Grappin depuis la position courante | S-01 Grappin (dérive) ; S-01 Grappin (recul) |
| S01-3 | Conflit A3 depuis la position courante | S-01 conflit |
| S01-4 | Portée de saisie depuis la position courante | S-01 Grappin (recul), ajouté le 22/12 : la mutation survivait avant ce test |
| P8 | Activation du Poing Colosse remise à 0,60 | Poing Colosse à 0,70 s : « rien n'est évalué à 0,60 s » |

**Tests existants** : aucun n'a été affaibli. Les seules modifications remplacent des instants en dur par les valeurs de la configuration (TA-CHR-002-4, TA-ULT-001-1, TA-ULT-001-2, A1, CA-ULT-001-1). Elles ajoutent des assertions : récupération juste avant et après sa fin, M1 reçu pendant l'activation. A3 est réécrit et renforcé (AN-01). La doublure du monde passe par le même compteur que `Pin`.

**État par point de la consigne**

| Point | État le 22/12/2026 |
|---|---|
| 1. S-07 | Codé, testé (2 tests), 3 mutations détectées |
| 2. S-05 | Codé, testé (3 tests), 3 mutations détectées ; défaut à confirmer par AG-02 avec I-4 |
| 3. S-06 | Codé, complété le 22/12 (`releaseCinematic`, `clearFor`), testé (5 tests), 8 mutations détectées |
| 4. AN-01 | Test A3 réécrit avec les 4 assertions ; M4 détectée, et chaque assertion la détecte |
| 5. S-04 | Codé (`PinCounter`, `Pin`, `move`, arrêt du Grappin), testé (3 + 6 tests), 4 mutations détectées ; API au §9.9 |
| 6. S-03 | Codé dans `Pin` ; contrôle `GetNetworkOwner` ajouté aux étapes 4, 6 et 11 du §6 ; **NON TESTÉ en jeu** (propriétaire) |
| 7. S-01 partie 1 | Codé, testé (4 tests), 4 mutations détectées ; partie 2 non faite (non exigée) |
| 8. Activation 0,70 s | Configuration et test faits ; aucune valeur 0,6 en dur ; mutation P8 détectée |

**Points ouverts** :

1. Défaut S-05 (cible cachée ignorée, candidat suivant, sinon point droit devant borné au mur) et valeur `AimWallMargin` 1,5 `[EQ-proposé T-010]` : à confirmer par AG-02, avec I-4.
2. S-03 et l'absence d'à-coups au désancrage (réserve 2) : à vérifier en jeu par le propriétaire (§6, étapes 4, 6, 11 et 12).
3. `Pin.refresh` n'est pas branché automatiquement sur `CharacterAdded` : c'est un choix du contrat (§9.9, règle 3), à confirmer par AG-03 lors du lot 2 de T-011.
4. Hors de cette passe : S-01 partie 2, S-02 (contrat d'exemption pour l'anti-mouvement), S-08 à S-14, et le lot 3 (après T-018).

## 10. Lot 2 bis (décision AG-00 du 22/12/2026)

Agent : AG-04. Consigne : fiche T-010, section « Décision AG-00 du 22/12/2026 (lots 1 et 2) », lot 2 bis, points 1 à 5. Sources : `T-010-revue-AG-10.md` §5.2 (N-01 à N-04), `T-010-controle-AG-09.md` §R6 (AN-09). Le lot 3 et les points mis en réserve (N-02 a, N-05, AN-07, AN-08, AN-10, E-5) ne sont pas traités.

État de départ : commit `d97cf4b` de `dev`, dans une copie isolée du dépôt. `run.sh` code 0, Lune 508/508, dont T-010 80/80 (FighterKits 56, FighterRegistry 11, FighterShapes 7, FighterPins 6). Travail **sans commit** : AG-15 intègre.

Mutations : uniquement dans des copies temporaires hors du dépôt (`src`, `tests`, `assets/manifest.json` et `T-015-manifest-ajouts.json`, que lit `Effects.spec`). La suite Lune complète est relancée à chaque fois. Témoin sans mutation : 518/518.

Fichiers touchés (tous dans la liste autorisée de la fiche) :

| Fichier | Nature |
|---|---|
| `src/shared/Fighters/Runtime.luau` | N-01 (`pullDestination`, pose de fin du Poing Colosse), AN-09, N-02 (b), N-03 |
| `src/shared/Fighters/PinCounter.luau` | N-04 : option `normalize` ; `refresh` renvoie le résultat d'`apply` |
| `src/server/Services/Fighters/Pin.luau` | N-04 : `normalize` par `GetPlayerFromCharacter` ; `apply` renvoie un booléen |
| `tests/FighterKits.spec.luau` | 7 tests ajoutés (56 → 63), aucun test existant modifié |
| `tests/FighterPins.spec.luau` | 3 tests ajoutés (6 → 9). La doublure `newCounter` accepte des options ; son `apply` renvoie `true` (racine présente), ou `false` pour une racine absente simulée. Aucune assertion retirée |
| `docs/03-Suivi/rapports/T-010-preuves.md` | ce §10, et un renvoi à la fin du §9.9 |

Aucune nouvelle clé de configuration, aucune valeur `[EQ]` modifiée. Aucun fichier de T-009, de T-011 (`Services/Match/**`, `shared/Match/**`), de `Net/**` ni de `docs/05-Design/` n'a été modifié.

### 10.1 N-01 (majeur) : victime déplacée à travers un mur

- **Constat** (revue AG-10 §5.2, recoupé par AG-00) :
  - Grappin : `d.to` valait la position courante du lanceur plus `aim × PullEndDistance`, et la traction (`PivotTo`, sans collision) ne sondait aucun obstacle.
  - Poing Colosse : la victime était posée à `position courante du lanceur + dir × VictimEndOffsetForward`, seulement posée au sol. Le cas P2 se produit sans triche : victime à 2,5 studs, mur à 3,5 studs, victime posée à 6 studs, derrière le mur.
- **Correctif** (`Runtime.luau`) :
  1. Grappin : nouvelle fonction locale `pullDestination(self, origin, aim, from, ability)`, appelée à la saisie avec `d.origin`, qui vaut `cast.origin` pour une saisie. La destination vaut le point figé plus `aim × PullEndDistance`, à la hauteur de la cible. Le segment est sondé par `world.obstacle(from, from + dir × (distance + HurtboxBodyRadius))`. En cas d'obstacle, la destination recule à `obstacle − HurtboxBodyRadius`, bornée entre 0 et la distance. C'est la règle du pas d'attraction de l'Orbe (S-07). La variable `casterPos` de `GrabLine`, devenue inutile, est retirée.
  2. Poing Colosse (`endCinematic`) : `front = cast.origin + d.dir × VictimEndOffsetForward`, puis `place = self:aimPoint(cast.origin, d.dir, front, VictimEndOffsetForward)`. Le point est coupé au premier obstacle, reculé de `AimWallMargin`, puis posé au sol.
- **Joueur honnête** : son `WalkSpeed` vaut 0 pendant l'action, et il est ancré pendant la cinématique. Hors des murs, rien ne change pour lui. Les tests existants passent sans modification : CA-CHR-002-3 (cible tirée à 2,5 studs), TA-ULT-001-2 (cible posée à 6 studs) et S-04 (c) (maintien à `PullEndDistance`).
- **Tests ajoutés** (`tests/FighterKits.spec.luau`) :
  - « N-01 P2 » : mur en z = −3,5, victime en z = −2,5. La victime n'est jamais derrière le mur (contrôle à chaque frame). Elle est posée au sol, à au plus 3,5 − `AimWallMargin` (soit 2,0) du point figé, et subit les 30 dégâts.
  - « N-01 P2b » : la racine du lanceur dérive en (40 ; 0) pendant l'activation, avec un mur en x = 20. La victime est prise (cône évalué depuis le point figé) et ne passe jamais x = 20. Elle est posée exactement en (0 ; −6), soit `VictimEndOffsetForward` devant le point figé, et subit les 30 dégâts.
  - « N-01 P1 » : la racine du lanceur passe en (30 ; 0), derrière un mur en x = 10, pendant l'activation ; la cible est à 10 studs. La saisie est validée depuis le point figé, et la cible n'atteint jamais x = 10. La destination diffusée (`Grab.to`) est à `PullEndDistance` du point figé, dans l'axe. La cible est tirée en (0 ; −2,5), et le coup de tête est porté (7 dégâts).
  - « N-01 : traction du Grappin contre un obstacle forcé sur le segment » : un muret bas en z = −6, que le bras et la vue franchissent. Le rayon du lancement (qui part du point figé) et la ligne de vue sont forcés, comme dans le test S-07 « ligne de vue forcée ». La destination est raccourcie à −6 − `HurtboxBodyRadius` = −7, et la cible s'y arrête sans jamais passer l'obstacle.
- **Mutations** (§10.6) : N01-1 à N01-4, plus les variantes N01-2b et N01-3b. Toutes sont détectées.
- **Remarques** :
  - La garde `casterPos` (lanceur positionné) est conservée pour la pose du Poing Colosse. Si le personnage du lanceur a disparu, la victime reste où elle est, comme avant (E1).
  - Si un mur se trouve à moins de `AimWallMargin` devant le point figé, la victime est posée sur le point figé lui-même (recul borné à 0), donc contre le lanceur. C'est un cas limite : pour être prise, la victime doit alors se trouver entre le lanceur et ce mur.
  - **Inchangé, hors consigne** : la `sourcePosition` du coup de tête et des dégâts finaux reste la position courante du lanceur. Dans `Session.applyHit`, elle ne sert qu'au sens d'un recul et au contrôle de face d'une garde. Aujourd'hui, ces deux coups n'ont pas de recul (étourdissement pour l'un, aucune réaction pour l'autre) et ne sont pas blocables : aucun déplacement n'en découle. À reprendre si un recul y est ajouté. Signalé à AG-10 pour la relecture de N-01.

### 10.2 AN-09 : panne au début d'une cinématique

- **Constat** (recontrôle AG-09 §R6, recoupé par AG-00) : `startCinematic` affectait `d.target` après les deux `setCinematic(true)` et les deux épinglages. Or `releaseCinematic` sort aussitôt quand `d.target` est nil. Une panne entre les deux laissait donc les deux participants en `Cinematic`, sans minuterie, alors que `inCinematic` était faux.
- **Correctif** : `d.target = target` est affecté en tête de `startCinematic`, avant le premier `setCinematic(true)`. Une panne ultérieure passe par `abortCast`, dont `releaseCinematic` libère alors les deux participants. `inCinematic` devient vrai dès l'entrée dans `startCinematic` : sans effet observable, la fonction s'exécute sans rendre la main.
- **Test** « AN-09 : panne d'épinglage au début de la cinématique de l'Implosion » : c'est la sonde d'AG-09. La doublure `setPinned` lève une erreur pour le lanceur dès que la cible est en `Cinematic`. Après `Activation + CinematicDuration + 1` s :
  - la panne est journalisée ;
  - A et D sont `Neutral`, désépinglés, sans aucune demande en cours ;
  - `inCinematic` est faux, l'action est retirée et aucun dégât n'est infligé.
- **Mutation AN09-1** (affectation remise après les épinglages) : détectée, par ce test et par le scénario « épinglage » de N-03.

### 10.3 N-02 (b) : jauge réconciliée malgré une panne

- **Constat** (revue AG-10, sonde P3) : une erreur survenue après les dégâts finaux faisait passer la main à `abortCast`. La cible avait perdu 30 PV, mais la jauge du lanceur restait à 100, et un nouvel ultime était accepté aussitôt.
- **Correctif** (`endCinematic`) : si le lanceur est présent, `setAwakening(gaugeAfter("hit"))` est appelé juste avant l'`applyHit` final, et non plus à la fin. Si la cible est partie, la jauge est posée comme avant (branche `elseif casterIn`). La sortie de cinématique du lanceur reste à la fin.
- **Effet de bord à signaler** : la clé `Config.Combat.Awakening.UltDamageGivesCasterGauge` (`[EQ-proposé]`) vaut `false` aujourd'hui.
  - Avant, un éventuel gain dû à l'`applyHit` final était écrasé par la pose de la jauge qui suivait.
  - Désormais, si la clé passait à `true`, ce gain s'ajouterait à `AfterHit`.
  - Avec la valeur actuelle, le résultat est identique (0). C'est un point pour AG-02 si cette clé doit un jour changer.
- **Test** « N-02 (b) : panne après les dégâts finaux de l'ultime » : deux pannes sont jouées.
  1. La consigne : `setCinematic(cible, false, "GettingUp")` lève une erreur.
  2. L'`applyHit` final lève une erreur après avoir appliqué les dégâts, comme le ferait un abonné en erreur.

  Dans les deux cas : la panne est journalisée, les 30 dégâts sont appliqués, la jauge du lanceur vaut `AfterHit` (0), les participants sont sortis de `Cinematic` et un nouvel ultime est refusé (motif `awakening`).
- **Mutations** : N02-1 (jauge posée juste après l'`applyHit`) est détectée par la panne 2. N02-2 (jauge posée à la fin, l'ordre d'avant le correctif) est détectée dès la panne 1.

### 10.4 N-03 : aucun épinglage par une action terminée

- **Constat** (revue AG-10, sonde P5) : `pin` ne regardait pas `cast.done`. Si `clearFor` était appelé pendant un `applyHit` (signaux synchrones), l'action terminée ré-épinglait ses participants, qui restaient bloqués.
- **Correctif** (`Runtime.luau`) :
  1. `pin` ne fait rien si `cast.done`.
  2. `evaluateUlt` s'arrête si `cast.done` après l'`applyHit` de capture, et après celui de chaque cible secondaire.
  3. `GrabLine` s'arrête si `cast.done` après le coup de saisie : ni saisie, ni épinglage, ni annonce `Grab`. Même chose après le coup de tête : pas d'annonce `Headbutt` après l'annulation.
  4. Complément, pour la ré-entrance pendant un épinglage : `startCinematic` s'arrête si `cast.done` après les épinglages, sans minuterie ni annonce `UltCinematic`.
- **Contrat de T-011** (rappel de la décision AG-00) : ne jamais appeler `clearFor` depuis un abonné d'un signal de `CombatApi`. T-011 le respecte (`T-011-preuves.md` §7.4, contrat 2). Ces gardes sont une défense en profondeur.
- **Test** « N-03 : clearFor appelé pendant un applyHit ou un épinglage (ré-entrance) » : cinq scénarios, où une doublure appelle `clearFor("A")` :
  1. pendant la capture du Poing Colosse (consigne : doublure d'`api.applyHit`) ;
  2. pendant le coup d'une cible secondaire ;
  3. pendant l'épinglage du lanceur au début de la cinématique de l'Implosion (doublure de `setPinned`) ;
  4. pendant le coup de saisie du Grappin ;
  5. pendant le coup de tête.

  Pour chaque scénario, à la fin :
  - aucune demande d'épinglage ne reste, et personne n'est ancré ni en `Cinematic` ;
  - `inCinematic` est faux et aucune action n'est en cours ;
  - aucune annonce `UltCinematic` ni `Headbutt` n'a été diffusée, ni `Grab` pour les scénarios 1 à 4 ;
  - l'annulation est diffusée (`reset`).
- **Mutations** : N03-1 à N03-6 sont détectées. À la première passe, N03-2 (arrêt après la capture retiré) survivait : la cible secondaire du scénario 1 déclenchait la garde suivante, qui arrêtait l'action à sa place. La cible secondaire est désormais réservée au scénario 2, et N03-2 est détectée.

### 10.5 N-04 : contrat de `Pin`

- **Constat** (revue AG-10 §5.2, recoupé par AG-00) :
  - `Pin` passait la clé telle quelle au compteur : le `Model` d'un joueur et son `Player` créaient deux compteurs pour la même racine.
  - `refresh` renvoyait `true` dès qu'il restait des demandes, même sans racine.
- **Correctif** :
  1. `PinCounter.new` accepte une option `normalize(key)`, l'identité par défaut. Toutes les opérations (`acquire`, `release`, `isPinned`, `count`, `refresh`, `clear`) passent la clé par `normalize` avant le compteur, et `apply` reçoit la clé normalisée.
  2. `Pin` fournit `normalize` : un `Model` pour lequel `Players:GetPlayerFromCharacter` renvoie un joueur devient ce `Player`. Le `Model` d'un mannequin reste tel quel.
  3. L'`apply` de `Pin` renvoie `false` sans `HumanoidRootPart`, et `true` après l'ancrage ou le désancrage. `PinCounter.refresh` renvoie `true` seulement si `apply` a renvoyé `true`. `acquire`, `release` et `clear` ignorent ce retour (comportement inchangé).
- **API publique du §9.9** : noms, motifs, signatures et règles 1 à 5 sont inchangés. Deux précisions :

| Élément | Précision du 22/12/2026 (N-04) |
|---|---|
| `Pin.refresh(key)` | `true` seulement si l'ancrage a été réappliqué : demandes en cours **et** `HumanoidRootPart` présente. Sinon `false` |
| `key` | Le `Model` du personnage **courant** d'un joueur et son `Player` désignent la même entrée. Un ancien personnage, dont le `Model` n'est plus `player.Character`, n'est pas converti. La forme conseillée reste le `Player` |

- **Compatibilité avec T-011** :
  - `MatchService` utilise la clé `Player` et le motif `MatchFreeze`. Il appelle `Pin.refresh(player)` sans lire le retour (l. 182 et 695) : comportement inchangé.
  - `FighterService` utilise un `Player` ou le `Model` d'un mannequin : inchangé.
  - Les tests `Match*.spec.luau` passent, 107/107. Cela comprend `MatchExecutor`, qui utilise le vrai `PinCounter` sans `normalize` avec un `apply` sans retour, et `MatchServiceContracts`.
- **Tests ajoutés** (`tests/FighterPins.spec.luau`) :
  - « N-04 : deux clés de la même personne (normalisation) ». Normalisation factice : « P_model » devient « P ». Le gel est demandé sous « P », la capacité sous « P_model ». Résultats :
    - un seul compteur (total 2) et un seul ancrage, sur la clé canonique ;
    - la première libération ne désancre pas ;
    - le dégel demandé sous l'autre clé désancre ;
    - `refresh` et `clear` fonctionnent aussi sous la clé `Model`.

    Témoin sans normalisation : deux compteurs.
  - « N-04 : refresh renvoie false sans racine ». Le test enchaîne trois cas :
    1. sans demande : `false` ;
    2. demande en cours mais racine absente : `false`, sans effet réel, et la demande reste comptée ;
    3. racine revenue : `true`, ancrage réappliqué.
  - « N-04 : Pin normalise par GetPlayerFromCharacter ; apply renvoie false sans racine ». C'est un contrôle statique du source, parce que `Pin` demande Roblox et ne s'exécute pas sous Lune. Il vérifie que :
    - `normalize` est transmise au compteur, convertit un `Model` par `Players:GetPlayerFromCharacter(key)` et rend la clé sinon ;
    - `apply` est typé `boolean`, renvoie `false` sans racine, et `true` après l'ancrage et après le désancrage ;
    - `Pin.refresh` renvoie le résultat du compteur.
- **Mutations** : N04-1 à N04-11 sont détectées.
- **Non fait** (facultatif dans la revue, absent de la consigne) : ne pas rendre la propriété réseau quand `player.Parent == nil`, au départ du joueur.

### 10.6 Bilan du 22/12/2026 (lot 2 bis)

**Commandes**

| Commande (racine de la copie) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0** : « toutes les vérifications passent ». Manifeste validé, `Assets.luau` régénéré, tests Python OK, `check_source` (110 fichiers conformes : aucun nombre en dur hors Config, aucun `rbxassetid`), StyLua, Selene (0 erreur, 0 avertissement), Rojo build |
| Tests Lune (dans `run.sh`) | **518 réussis, 0 échec** (508 au départ, plus 10 tests ajoutés) |
| Suites T-010 | FighterKits **63/63**, FighterRegistry **11/11**, FighterShapes **7/7**, FighterPins **9/9** : **90/90** |
| Suites T-011 et T-009 (non modifiées) | `Match*` 107/107, `FighterState` 5/5 |

**Témoin inverse R0** : le code des lots 1 et 2 (`Runtime`, `PinCounter` et `Pin` de `d97cf4b`), joué avec les nouveaux tests, donne **508 réussis et 10 échecs**. Ce sont exactement les 10 tests ajoutés : chacun détecte le défaut qu'il couvre.

**Mutations** (état final, suite Lune complète à chaque fois, témoin 518/518) : **30 jouées, 30 détectées.**

| ID | Mutation | Détectée par (premier test en échec) |
|---|---|---|
| N01-1 | Grappin : `d.to` depuis la position courante | N-01 P1 : « destination à PullEndDistance du point figé » (9,03 ; −7,74) |
| N01-2 | Grappin : sonde de traction retirée | Traction contre un obstacle forcé : « jamais de l'autre côté de l'obstacle » |
| N01-2b | Grappin : sonde sans demi-largeur de corps | Traction contre un obstacle forcé : « destination raccourcie » (−6 au lieu de −7) |
| N01-3 | Poing Colosse : `front` depuis la position courante, borne conservée | N-01 P2b : « posée à VictimEndOffsetForward devant le point figé » (5,93 ; −0,89) |
| N01-3b | Poing Colosse : `front` et borne depuis la position courante | N-01 P2b : « jamais derrière le mur » (x = 40) |
| N01-4 | Poing Colosse : borne au mur retirée | N-01 P2 : « jamais derrière le mur » (−6) |
| AN09-1 | `d.target` remis après les épinglages | AN-09 : « lanceur sorti de la cinématique » ; N-03, scénario « épinglage » |
| N02-1 | Jauge posée juste après l'`applyHit` final | N-02 (b), panne 2 : « jauge réconciliée » (100 au lieu de 0) |
| N02-2 | Jauge posée à la fin (ordre d'avant le correctif) | N-02 (b), panne 1 : « jauge réconciliée » (100 au lieu de 0) |
| N03-1 | Contrôle de `cast.done` retiré de `pin` | N-03, scénario « épinglage » : demande restante pour D (1 au lieu de 0) |
| N03-2 | `evaluateUlt` : arrêt après la capture retiré | N-03, scénario « capture » : A en `Cinematic` |
| N03-3 | `evaluateUlt` : arrêt après une cible secondaire retiré | N-03, scénario « cible secondaire » : A en `Cinematic` |
| N03-4 | `GrabLine` : arrêt après le coup de saisie retiré | N-03, scénario « saisie » : « aucune saisie annoncée » |
| N03-5 | `GrabLine` : arrêt après le coup de tête retiré | N-03, scénario « coup de tête » : « aucun coup de tête annoncé après l'annulation » |
| N03-6 | `startCinematic` : arrêt après les épinglages retiré | N-03, scénario « épinglage » : « aucune cinématique annoncée » |
| N04-1 | `acquire` sans normalisation | N-04 normalisation : « même compteur » (1 au lieu de 2) |
| N04-2 | `release` sans normalisation | N-04 normalisation : « première libération » (0 au lieu de 1) |
| N04-3 | `isPinned` sans normalisation | N-04 normalisation : « toujours ancré » |
| N04-4 | `count` sans normalisation | N-04 normalisation : `count("P_model")` (0 au lieu de 2) |
| N04-5 | `refresh` sans normalisation | N-04 normalisation : « refresh sous la clé Model » |
| N04-6 | `clear` sans normalisation | N-04 normalisation : « clear sous la clé Model » |
| N04-7 | `refresh` renvoie `true` sans regarder `apply` (retour d'avant le correctif) | N-04 refresh : « aucune racine : rien de réappliqué » |
| N04-8 | `Pin` : normalisation non transmise au compteur | N-04 contrôle statique : « la normalisation est passée au compteur » |
| N04-9 | `Pin` : `apply` renvoie `true` sans racine | N-04 contrôle statique : « apply renvoie false sans HumanoidRootPart » |
| N04-10 | `Pin` : normalisation sans `GetPlayerFromCharacter` | N-04 contrôle statique : « Model d'un joueur -> Player » |
| N04-11 | `Pin` : `apply` ne renvoie rien après le désancrage | N-04 contrôle statique : « true après l'ancrage et après le désancrage » |
| M4 | Rappel : conflit A3 inversé | A3 ; S-01 conflit |
| S01-2 | Rappel : ligne du Grappin depuis la position courante | S-01 Grappin (dérive) ; S-01 Grappin (recul) |
| S04-4 | Rappel : Grappin poursuivi sur une cible en cinématique | S-04 (a) : « pas de coup de tête » |
| S06-4 | Rappel : `abortCast` ne sort pas de la cinématique | S-06 fin de cinématique ; AN-09 |

Les quatre mutations de la consigne pour N-01 (`d.to` depuis la position courante, sonde retirée, `front` depuis la position courante, borne au mur retirée) sont N01-1, N01-2, N01-3 et N01-4. Celle d'AN-09 est AN09-1, celle de N-02 (b) est N02-1 (et N02-2), et celle de N-03 est N03-1.

**Tests existants** : aucun n'a été affaibli. Le diff des tests ne retire qu'une ligne : la signature de la doublure `newCounter` de `FighterPins`, remplacée par une version à options. Aucune assertion n'a été retirée ni modifiée.

**État par point de la consigne**

| Point | État le 22/12/2026 |
|---|---|
| 1. N-01 (majeur) | Codé (Grappin et Poing Colosse, depuis le point figé, bornés au mur). Testé : P2, P2b, P1 et la traction contre un obstacle forcé. 6 mutations détectées, dont les 4 de la consigne. Relecture AG-10 de N-01 attendue |
| 2. AN-09 | Codé, testé (sonde d'AG-09), mutation détectée |
| 3. N-02 (b) | Codé, testé (deux pannes), 2 mutations détectées. Effet de bord sur `UltDamageGivesCasterGauge` signalé (§10.3) |
| 4. N-03 | Codé (`pin`, `evaluateUlt`, `GrabLine`, plus `startCinematic`), testé (5 scénarios), 6 mutations détectées |
| 5. N-04 | Codé (`PinCounter.normalize`, `Pin.normalize`, retour d'`apply` et de `refresh`), testé (2 tests de logique, 1 contrôle statique), 11 mutations détectées. API du §9.9 compatible avec T-011 |

**Points ouverts** :

1. `sourcePosition` du coup de tête du Grappin et des dégâts finaux du Poing Colosse : elle reste la position courante du lanceur. Elle n'a aucun effet de déplacement aujourd'hui (§10.1). À regarder par AG-10 à la relecture de N-01.
2. `UltDamageGivesCasterGauge` : ce booléen a maintenant un effet s'il passe à `true` (§10.3). Point pour AG-02.
3. N-04, facultatif : propriété réseau rendue à un joueur qui part (`player.Parent == nil`), sans effet en jeu. Non fait.
4. `Pin.apply` et `SetNetworkOwner` restent NON TESTÉS en jeu (S-03, scénario §6 au propriétaire). La normalisation par `GetPlayerFromCharacter` n'est vérifiée que de façon statique sous Lune.
5. Hors de cette passe, inchangés : N-02 (a), N-05, AN-07, AN-08, E-5 (lot 3, après T-018), AN-10 (T-011), S-01 partie 2, S-02, S-08 à S-14.
