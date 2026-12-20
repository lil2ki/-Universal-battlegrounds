# T-009 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-009 « Combat de base et dash (serveur + client) » (`docs/03-Suivi/taches/T-009.md`) |
| Livrable contrôlé | `src/shared/Combat/*` (Credit, Damage, DashRules, Fighter, Geometry, Session, Signal), `src/shared/FighterState.luau`, `src/shared/Config/Combat.luau` et `Dash.luau`, `src/server/Services/Combat/*` et `Dash/*`, `src/client/Controllers/Combat/*` et `Dash/*`, `tests/Combat*.spec.luau`, `tests/DashRules.spec.luau`, `tests/FighterState.spec.luau`, `docs/03-Suivi/rapports/T-009-preuves.md` (AG-04, 17/12/2026) |
| Exigences | FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004 ; CdCF 10.0.3 ; `docs/05-Design/alpha-gameplay.md` §2 à §4, §10 ; `alpha-config.md` §1 et §2 ; `architecture-v1.md` §3 |
| Contrôleur | AG-09 (n'a pas participé à la production) |
| Date du contrôle | 17/12/2026 |
| Méthode | Rejeu de `bash tools/check/run.sh` ; grep des écritures de PV ; lecture de `Session`, `Fighter.receiveHit`, `CombatService`, `DashService`, `FighterState`, `Remotes` ; comparaison ligne à ligne des Config avec `alpha-config.md` ; **tests de mutation** sur une copie hors dépôt (répertoire temporaire de session : `src` et `tests` copiés, un mutant à la fois, suite Lune complète) ; table de couverture TA-/CA- par grep sur `tests/` |
| Fichiers modifiés | Ce rapport uniquement (création). Aucun code ni test du dépôt modifié ; les mutants n'existent que dans la copie |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 10 (CT-01 à CT-10) |
| Cas échoués | 0 |
| Cas non testés | 2 (CT-11 : scénario Studio, critère 5 ; CT-12 : critères de la spec non automatisables, liste en §3) |
| Anomalies ouvertes | 0 bloquante, 0 critique, 0 majeure, 3 mineures (AN-01 à AN-03) ; 3 observations ; 4 points de décision (I-1 à I-4) |

**Verdict proposé à AG-00 : prêt pour validation, sous réserve que le critère 5 (Studio) reste NON TESTÉ et soit joué par AG-15 ou le propriétaire.** Les critères 1 à 4 de la fiche sont satisfaits sur des preuves refaites. Aucun défaut n'empêche l'acceptation du code ; les anomalies mineures sont à traiter sans bloquer.

Réserve sur le critère 1 : `run.sh` a rendu le code 0 au début du contrôle (266 réussis, 0 échec, « toutes les vérifications passent »). Un second rejeu à 10:34 rend le code 1, à cause d'un nombre en dur dans `src/client/Effects/Registry.luau:62`, fichier modifié quelques secondes avant (rattaché à la fiche T-015, hors périmètre T-009). Tous les tests Lune restent à 266 sur 266. Ce n'est pas imputable à T-009 mais AG-15 doit rétablir le code 0 avant l'intégration (AN-03).

## 2. Critères de la fiche

| # | Critère | Résultat |
|---|---|---|
| 1 | `run.sh` code 0 | **PASSÉ** au premier rejeu (CT-01) ; voir réserve AN-03 (échec ultérieur hors périmètre) |
| 2 | Tests Lune des TA-CBT-* et TA-DSH-* automatisables | **PASSÉ** (CT-02) avec 7 critères de la spec non couverts, justifiés (§3) |
| 3 | Aucun dégât hors `applyHit` | **PASSÉ** (CT-03) |
| 4 | `CombatHitClaim` vérifié côté serveur | **PASSÉ** (CT-04, CT-05) |
| 5 | Scénario Studio écrit pour le propriétaire | Scénario écrit (preuves §5), **NON TESTÉ** (CT-11) |

## 3. Cas de test et preuves

| ID | Objet | Exigence ou critère | Résultat |
|---|---|---|---|
| CT-01 | Rejeu de `run.sh` | Critère 1 | PASSÉ (réserve AN-03) |
| CT-02 | Couverture des TA-/CA- automatisables | Critère 2 ; FON-CBT-*, FON-DSH-* | PASSÉ avec réserves |
| CT-03 | Aucune écriture de PV hors `applyHit` | Critère 3 ; FON-CBT-007 | PASSÉ |
| CT-04 | Mutations sur la validation de `claimHit` | Critère 4 ; RG-CBT-12, CA-CBT-006-2, TA-CBT-006-1 | PASSÉ |
| CT-05 | Remote `CombatHitClaim` : schéma et débit | Critère 4 ; RG-GEN-01 | PASSÉ |
| CT-06 | Mutation sur le contrôle de cible dans `applyHit` | RG-PVP (ciblage), FON-CBT-006 | PASSÉ avec anomalie AN-01 |
| CT-07 | Légitimité de la correction de l'aide `combo` | Intégrité des tests ; CA-CBT-001-1, TA-CBT-001-1/2 | PASSÉ |
| CT-08 | Légitimité de l'extension de TA-ETAT-1 | TA-ETAT-1 ; RG-CHR-07 | PASSÉ |
| CT-09 | Conformité du diagramme d'états 10.0.3 | CdCF 10.0.3 ; alpha-gameplay §2.1 | PASSÉ avec observation OBS-01 |
| CT-10 | Config `Combat` et `Dash` contre `alpha-config.md` | Plan : valeurs `[EQ]` en configuration | PASSÉ |
| CT-11 | Scénario Studio : 2 joueurs, M1, garde, parade, dash, KO | Critère 5 | **NON TESTÉ** |
| CT-12 | Critères de la spec non automatisés | FON-CBT-001, 003, 005, 006, 010 ; FON-DSH-003 | **NON TESTÉ** |

### CT-01 : rejeu de `run.sh`

`bash tools/check/run.sh` : validation du manifeste OK, génération de `Assets.luau` OK, tests Python OK, `check_source` OK, StyLua OK, Selene OK, **Tests Lune : 266 réussis, 0 échec**, build Rojo OK, « toutes les vérifications passent », code 0. Les nombres correspondent aux preuves d'AG-04 (266 dont 93 pour T-009). Second rejeu : code 1, uniquement par `check_source` (1 problème, `src/client/Effects/Registry.luau:62`, nombre en dur `2`), fichier hors périmètre T-009, modifié à 10:34:04 ; Lune toujours 266 sur 266.

### CT-02 : couverture (grep des identifiants dans `tests/`)

Couverts par au moins un test : CA-CBT-001-1, TA-CBT-001-1 à 4, CA-CBT-002-1/2, TA-CBT-002-1/2, CA-CBT-003-1/2, TA-CBT-003-1/2, CA-CBT-004-1, TA-CBT-004-1 à 3, CA-CBT-005-1, TA-CBT-005-1 à 3, CA-CBT-006-2/3, TA-CBT-006-1, CA-CBT-007-1/2, TA-CBT-007-1, CA-CBT-008-1/2, TA-CBT-008-1, CA-CBT-010-1, TA-CBT-010-1, CA-DSH-001-1 à 3, TA-DSH-001-1/2, CA-DSH-002-1/2, CA-DSH-004-1/2, TA-DSH-004-1, TA-ETAT-1/2.

**Non couverts** (aucun test portant l'identifiant), à ne pas compter comme passés :

| ID | Raison probable | Statut |
|---|---|---|
| CA-CBT-001-2 (150 ms de latence, pas de blocage ni dash entre les coups) | simulation de latence non écrite | NON TESTÉ |
| CA-CBT-001-3 (animation à la frame suivante) | client, Studio | NON TESTÉ |
| TA-CBT-003-3 (Grappin Élastique sur cible en garde) | T-010 (renvoi vers CA-CHR-002-3) | hors fiche |
| CA-CBT-005-2 (20 essais par mur de l'arène A1, 150 ms) | arène et Studio | NON TESTÉ |
| CA-CBT-006-1 (affichage des hitboxes) | tâche Training | hors fiche |
| TA-CBT-010-2 (ultime manqué laisse la jauge à 25) | T-010 | hors fiche |
| CA-DSH-003-1 (écart ≤ 10° du défensif) | client, Studio | NON TESTÉ |

La liste de `T-009-preuves.md` §4 (critère 2) est une énumération partielle : elle omet par exemple TA-CBT-002, 003, 004, 005-1/3, 008, CA-CBT-008-2, TA-CBT-010-1, qui sont pourtant testés, et ne signale aucun des 7 manques ci-dessus (AN-02).

### CT-03 : dégâts hors `applyHit`

`grep -rn "receiveHit(\|\.hp *=\|\.hp *-=\|Health *=\|TakeDamage" src` (refait par AG-09) :
- `Fighter.receiveHit` n'est appelée qu'à un endroit hors tests : `Session.applyHit` (`Session.luau:296`). Les tests l'appellent directement, c'est attendu.
- `target.hp = math.max(0, …)` : une seule écriture de dégâts, dans `receiveHit` (`Fighter.luau:1049`).
- Autres écritures de `hp` : `Fighter.reset` (remise à neuf, 117) et `Fighter.kill` (699, mort physique, appelée seulement par `Session.environmentalKO`).
- `Humanoid.Health` : seulement des miroirs (`CombatService:161`, `335-336`). Aucun `TakeDamage`. Aucun service ni contrôleur ne calcule de dégâts : `CombatService` ne fait que relayer. La logique de garde de face est dans `applyHit`.

Résultat : critère 3 satisfait. Voir OBS-02 pour l'accessibilité de `Fighter.receiveHit` et la mort naturelle de l'Humanoid.

### CT-04 : mutations sur `claimHit` (copie hors dépôt, suite complète à chaque fois)

| Mutant | Effet | Résultat de la suite |
|---|---|---|
| M2 : supprimer le refus de `Geometry.checkClaim` (distance, hauteur, angle) | annonce à 15 studs acceptée | **tué** : CA-CBT-006-2 (`CombatSession.spec:174`) |
| M4 : supprimer le contrôle de ligne de vue | coup à travers un mur accepté | **tué** : CA-CBT-006-2 (`:179`, « à travers un mur ») |
| M6 : supprimer le contrôle de fenêtre active (`live`) | annonce hors fenêtre acceptée | **tué** : test « annonce refusée après la fenêtre active » (`:201`) |
| M5 : supprimer `isTarget` dans `claimHit` | — | **survivant équivalent** : `applyHit` refait le même contrôle, le comportement observable ne change pas |

Existence de l'attaque (`seq`), de la cible, doublon (`a.hit`), plafond de cibles, état (via `Fighter.isAttackLive`), distance, angle et ligne de vue sont bien dans `Session.claimHit` (lecture, lignes 540 à 591). Le cooldown est contrôlé en amont à l'ouverture de l'attaque (`Fighter.tryM1`, `tryHeavy`) : une annonce ne peut viser qu'une attaque déjà acceptée par le serveur. Le serveur évalue aussi lui-même la hitbox à chaque pas (`Session.step` puis `_evaluate`) : le client ne peut qu'annoncer, jamais infliger.

### CT-05 : Remote `CombatHitClaim`

`Remotes.luau:55` : schéma `struct { seq, target = instance("Model") }` ; `Config/Net.luau:15` : limite de débit 6 de capacité, 12 par seconde, pénalité 0. `Remotes.spec` (passé) vérifie que chaque Remote ToServer a un schéma racine et une limite. `CombatService` ignore silencieusement une cible inconnue (`keyOf` nil) et passe la latence serveur (`GetNetworkPing`), non celle déclarée par le client.

### CT-06 : mutation sur `applyHit`

| Mutant | Résultat |
|---|---|
| M7 : supprimer `if attacker and not self:isTarget(...)` dans `applyHit` | **survivant** : 266 sur 266 |
| M8 : `isTarget` renvoie toujours vrai | tué (test « Hors match, un joueur ne touche pas un autre joueur ; en match, oui », `:156`) |
| M10 : supprimer le dédoublonnage `activationId` | tué (test « applyHit : spécification invalide, auto-dégât et activation déjà comptée ») |

M7 survit parce que les tests de ciblage passent par `claimHit` ou `step`, qui refont le contrôle. Le contrôle propre à `applyHit` (utilisé directement par T-010 via `CombatApi.applyHit`) n'est pas testé : AN-01.

### CT-07 : retrait de la ligne d'initialisation dans l'aide `combo` (`CombatFighter.spec`)

Jugement : **légitime**.
- Le commentaire de l'aide dit « envoie le M1 suivant 0,35 s après le début du précédent » ; la ligne retirée (`sentFor[a.m1.lastStartAt] = true` juste après le premier `tryM1`) empêchait précisément d'envoyer le coup 2.
- Preuve par mutation (M1) : en remettant cette ligne dans la copie, on retrouve **exactement les 3 échecs** décrits par AG-04 (CA-CBT-001-1 : 1 impact au lieu de 4 ; TA-CBT-001-1 : chaîne 1 au lieu de 2 ; TA-CBT-001-2 : M1 accepté à +0,9 s). Retirée, les 3 passent. L'aide reste réaliste : elle appelle le vrai `Fighter.tryM1`, `update`, `receiveHit` et ne court-circuite aucune règle.
- Les assertions de CA-CBT-001-1 (4 impacts, 14 PV, cible étourdie entre les coups, finisher avec knockback de 25 et ragdoll, écart < stun prolongé) sont inchangées et strictes. Le résultat de 14 dégâts est une conséquence du code, non du test.
- Limite du contrôle : `tests/` n'est pas suivi par git (non versionné), donc je n'ai pas pu comparer à une version antérieure ; je m'appuie sur le rapport d'AG-04 et sur la mutation. Les tests ont été écrits par la même chaîne (AG-04 et AG-02) que le code : l'indépendance repose donc sur la mutation et la lecture, pas sur l'origine des tests.

### CT-08 : extension de TA-ETAT-1

Jugement : **légitime, et elle renforce le test**. Le test était à 29 combinaisons pour un seuil de 30, parce que `Capacité` et `Ultime` n'étaient pas testées faute de contrôle d'état dans le code. La spec (§2.3) demande 12 états × 8 entrées. AG-04 a ajouté `Fighter.canAct` / `startAction` et le test vérifie maintenant, pour chaque état interdit, le refus avec motif `state` et l'état inchangé, la jauge étant pleine pour que seul l'état motive le refus. Le seuil `>= 30` n'a pas été abaissé. Preuve par mutation (M9 : retirer `Fighter.canAct`) : TA-ETAT-1 et le test « capacité acceptée en récupération de M1, refusée en récupération de lourde (IC-08) » échouent, donc le test détecte bien l'absence de contrôle. Note : AG-04 a écrit à la fois le code et l'extension (voir limite en CT-07).

### CT-09 : diagramme 10.0.3 (retrait de `Ragdoll -> Neutral`)

Conforme. Le diagramme du CdCF donne `Stun -> Ragdoll`, `Ragdoll -> Relevé`, `Relevé -> Neutre`, sans `Ragdoll -> Neutre`. `FighterState.Transitions.Ragdoll = { GettingUp, Cinematic, Dead }`. Le test « transitions du diagramme 10.0.3 » affirme `Ragdoll -> Neutral = false` (« relevé obligatoire ») ; en remettant la transition (mutant M3), ce test échoue : la protection est réelle. La permission des états (tableau 10.0.3) a été relue ligne à ligne : conforme (Bloquer en `Blocking` : « Move = guardSpeed » ; Dash ; Touchable ; Relevé, Cinématique, Apparition, Mort intouchables).

Transitions ajoutées par rapport au diagramme du CdCF, toutes commentées dans `FighterState.luau` et rattachées à alpha-gameplay §3.5, §3.8, §2.1 et §6 : `Neutral/Attack/Blocking/Dashing/Stun/Emote -> Ragdoll` (réaction ragdoll sans knockback), `* -> Cinematic` depuis tout état touchable, `Cinematic -> GettingUp`. Elles débordent le diagramme littéral (OBS-01, point de décision I-2).

### CT-10 : Config

Comparaison mécanique des lignes de code du bloc `Combat.lua` de `alpha-config.md` §1 (132 lignes d'affectation) : **132 retrouvées à l'identique** dans `src/shared/Config/Combat.luau`. Bloc `Dash` §2 (35 lignes) : **35 retrouvées à l'identique** dans `Config/Dash.luau`. `check_source` (nombres hors Config) : OK sur les fichiers de T-009 (le seul signalement est hors périmètre, AN-03). Les clés techniques ajoutées (I-4) sont en Config.

### CT-11 : scénario Studio (critère 5)

Le scénario de `T-009-preuves.md` §5 est écrit et complet (M1, garde, garde de dos, parade, lourde, dash, mur, KO, anti-triche). Je n'ai pas accès à Studio : **NON TESTÉ**, jamais compté comme passé. À jouer par AG-15 ou le propriétaire, dont CA-CBT-001-3, CA-CBT-005-2, CA-DSH-003-1 et la vérification des `require` par chaîne côté client (P-8). Les contrôleurs client (`CombatController`, `CombatFx`, `DashController`) et `CombatService`/`DashService` n'ont été que relus, non exécutés : aucune exécution Roblox n'est possible ici.

## 4. Anomalies et observations

| ID | Gravité | Constat | Preuve |
|---|---|---|---|
| AN-01 | mineur | Le contrôle de cible propre à `Session.applyHit` (même match, hub, mannequin) n'est protégé par aucun test : le mutant M7 survit (266 sur 266). `applyHit` est justement le point d'entrée de T-010 (capacités, ultimes) : un appel direct avec un attaquant d'un autre match n'est pas testé | CT-06, `Session.luau:269` |
| AN-02 | mineur | `T-009-preuves.md` §4 (critère 2) liste partiellement les critères couverts et ne signale pas les 7 critères TA-/CA- sans test (CA-CBT-001-2, 001-3, 005-2, 006-1, TA-CBT-003-3, 010-2, CA-DSH-003-1). Les 3 premiers et le dernier sont à planifier en Studio ; 3 relèvent de T-010 ou du Training. Aucun n'est faussement déclaré passé | CT-02 |
| AN-03 | mineur | `run.sh` rend le code 1 au rejeu de 10:34 à cause de `src/client/Effects/Registry.luau:62` (nombre en dur `2` dans `evictOldest(self, 2)`), fichier hors périmètre, modifié à l'instant par une autre fiche (T-015). Pas de lien avec T-009 mais le critère 1 doit être revérifié par AG-15 avant intégration | `run2.log` du contrôle ; `check_source : 1 problème(s)` |
| OBS-01 | information | Le diagramme `Stun -> Ragdoll` du CdCF est élargi : `Neutral`, `AttackActive`, `Blocking`, `Dashing`, `Emote` peuvent aller directement en `Ragdoll`, et `Cinematic` est accessible depuis tout état touchable. Documenté et motivé (alpha-gameplay §3.5, §3.8, §6), mais plus large que le diagramme : à confirmer, voir I-2 | `FighterState.luau:89-102` |
| OBS-02 | information | (a) `Fighter.receiveHit` et `Fighter.kill` sont des fonctions publiques d'un module partagé : la règle « un seul point d'entrée » repose sur la convention de non-appel (grep conforme aujourd'hui), non sur une barrière technique. (b) `CombatApi.applyHit` avec un attaquant non enregistré (`keyOf` renvoie nil) traite le coup comme environnemental (`attackerKey = nil`), donc sans contrôle de cible ni crédit : peu probable depuis le serveur, mais un attaquant déconnecté en cours d'ultime produirait un dégât crédité à personne. (c) L'Humanoid peut mourir par l'environnement Roblox (`Died`) : géré par `environmentalKO` ; en revanche une baisse partielle de `Humanoid.Health` par un script tiers n'est pas répercutée sur `Fighter.hp` (écrasée au prochain changement de PV) | `Session.luau:296`, `CombatService.luau:395-400`, `:158-162` |
| OBS-03 | information | `claimHit` accepte une annonce selon `checkClaim` (portée + marge) alors que `step` utilise la boîte exacte : voulu par RG-CBT-12 (tolérance de latence), mais la cible peut donc être touchée un peu au-delà de la boîte. À valider au jeu | `Session.luau:477-480` vs `:572` |

Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 3, information 3.

## 5. Interprétations d'AG-04 : points de décision pour AG-00 et AG-02 (non tranchés par AG-09)

| Réf. | Interprétation | Constat de contrôle | Décision à prendre |
|---|---|---|---|
| I-1 | Libération RG-CBT-18 pendant un ragdoll : relevé de 0,4 s, puis invulnérabilité de 1,0 s (poussée de 10 studs, insaisissabilité de 1,0 s) | La spec §2.1 prévoit pour le relevé normal une invulnérabilité de 0,5 s (`WakeUpInvulnerability`) ; la libération ajoute 1,0 s à partir de la libération. Le code est cohérent avec ce texte et testé (nouveau test de `CombatSession.spec`), mais le choix entre les deux durées n'est pas écrit dans la spec | AG-00 et AG-02 : confirmer 1,0 s à partir de la libération (couvrant le relevé) ou 0,5 s après le relevé |
| I-2 | `Cinematic` accessible depuis tout état touchable ; seul le partenaire peut toucher, et seulement par l'ultime | Plus large que le diagramme littéral (OBS-01) ; nécessaire à TA-ULT-001-2 et à la cérémonie MVP | AG-02 : valider l'élargissement du diagramme et le mettre à jour dans le CdCF si accepté |
| I-3 | Le numéro de coup `step` annoncé par le client n'est jamais refusé ; le serveur applique son propre numéro | Conforme à une approche « le serveur fait foi » ; le CdCF (FON-CBT-001 règle 2) parle de « numéro de coup cohérent » : un refus serait plus strict | AG-00 : garder la resynchronisation silencieuse ou refuser et journaliser (suspicion) |
| I-4 | Clés techniques ajoutées à `Config/Combat` hors équilibrage (`PushbackDuration` 0,1 s, `DummyResetDelay` 3 s, `HurtboxBodyRadius` 1, `KnockbackLaunchFactor` 2, `CharacterPartWait` 5, `BindPriority`, `ParryFlashReducedLifetime` 0,05 s) | Valeurs en Config, aucune en dur dans le code (CT-10). Certaines (`DummyResetDelay`, `HurtboxBodyRadius`, `KnockbackLaunchFactor`) influencent le ressenti et un équilibrage possible | AG-10 et AG-02 : classer `[EQ-proposé]` ou technique ; reporter dans `alpha-config.md` |

Autres points ouverts d'AG-04 (P-1 à P-8) : lus et sans écart avec mon contrôle ; P-1 est NON TESTÉ (CT-11), P-7 (double liaison clavier avec T-012) et P-8 (`require` par chaîne) sont à vérifier par AG-15.

## 6. Limites du contrôle

- Aucun test en jeu : ni Studio, ni réseau réel, ni latence réelle. `CombatService`, `DashService`, les contrôleurs client, les effets, les animations et la physique (LinearVelocity, Spherecast, ragdoll PlatformStand) ne sont ni exécutés ni testables sous Lune.
- `tests/` et `src/` ne sont pas suivis par git : pas de comparaison à une version antérieure des tests ; la légitimité des modifications est établie par mutation et par lecture.
- Les mutants ont été exécutés dans une copie hors dépôt ; le dépôt n'a reçu aucune modification de code.
- Les valeurs `[EQ]` ont été comparées au texte de `alpha-config.md`, non jugées sur leur pertinence de jeu.
- CA-CBT-001-2, 001-3, 005-2, CA-DSH-003-1 et le scénario Studio restent NON TESTÉS.

## 7. Verdict proposé

**Prêt pour validation** par AG-00, avec le critère 5 (scénario Studio) NON TESTÉ à jouer par AG-15 ou le propriétaire avant l'intégration finale. Corrections optionnelles pour AG-04 : AN-01 (ajouter un test direct de `applyHit` entre deux matchs), AN-02 (compléter la liste de couverture dans les preuves et nommer les 7 critères non couverts), OBS-02 b (refuser plutôt que traiter en environnement un attaquant inconnu). AN-03 revient à l'agent de T-015 et à AG-15. Les points I-1 à I-4 sont à trancher par AG-00 et AG-02. Le statut ACCEPTÉ revient à AG-00.

```
Agent : AG-09
Tâche : T-009 (exigences : FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004)
Fichiers modifiés : docs/03-Suivi/rapports/T-009-controle-AG-09.md (création)
Tests exécutés et résultat : 12 cas ; 10 passés, 0 échoué, 2 non testés (scénario Studio ; 7 critères de spec non couverts) ; run.sh code 0 puis code 1 par un fichier hors périmètre ; 266/266 tests Lune ; 11 mutants (9 tués, 1 équivalent, 1 survivant) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 3 mineures
Preuves : ce rapport (sections 3 et 4) ; rejeux de run.sh ; grep des écritures de PV ; mutations sur copie hors dépôt ; comparaison de Config avec alpha-config.md (132 + 35 lignes identiques)
Statut proposé : prêt pour validation (critère 5 NON TESTÉ)
Risques / points ouverts : AN-01 à AN-03 ; OBS-01 à OBS-03 ; I-1 à I-4 à trancher ; Studio non joué ; run.sh en échec par un fichier de T-015
Prochaine action : AG-00 tranche I-1 à I-4 et valide ; AG-15 rétablit le code 0 de run.sh et joue le scénario Studio
```
