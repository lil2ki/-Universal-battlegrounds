# T-009 — Preuves de livraison (combat de base et dash)

| Champ | Valeur |
|---|---|
| Tâche | T-009 (FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004) |
| Agent | AG-04 |
| Date | 17/12/2026 |
| Statut proposé | LIVRÉ (à contrôler) : contrôle AG-09, revue AG-10, puis validation AG-00 |
| Branche | `dev`, aucun commit (consigne) |

## 1. Fichiers créés ou modifiés (tous dans le périmètre de la fiche)

| Fichier | Nature |
|---|---|
| `src/shared/FighterState.luau` | Modifié : `Ragdoll -> Neutral` retiré (relevé obligatoire) ; `Cinematic` accessible depuis tout état touchable (ultime T-010, cérémonie MVP) |
| `src/shared/Combat/Fighter.luau` | Modifié : libération depuis un ragdoll via le relevé ; ajout de `canAct`, `startAction`, `endAction`, `setCinematic`, `kill`, `claimWallImpact` ; cible en cinématique touchable par son seul partenaire, par l'ultime |
| `src/shared/Combat/Session.luau` | **Créé** : orchestration serveur pure (registre, intentions, hitbox serveur, annonces de coup, `applyHit` unique, journal, KO, suspicion, dash serveur) |
| `src/shared/Combat/Signal.luau` | Modifié : variable `self` renommée (avertissements Selene `shadowing`) ; API inchangée |
| `src/shared/Config/Combat.luau` | Modifié : `Guard.PushbackDuration`, table `Fx` (identifiants du manifeste), clés `Tech` (liaisons, suspicion, mannequins, déplacements) |
| `src/server/Services/Combat/CombatApi.luau` | **Créé** : contrat publié (§3) |
| `src/server/Services/Combat/CombatService.luau` | **Créé** : adaptateur Roblox (Remotes, attributs, PV, déplacements forcés, mur, diffusion des effets, mannequins) |
| `src/server/Services/Dash/DashService.luau` | **Créé** : Remote `Dash`, contrôle de fin de dash (E2), atterrissage (RG-DSH-08) |
| `src/client/Controllers/Combat/CombatController.luau` | **Créé** : M1, lourde, garde, verrouillage ; animation locale ; annonces de coup ; annulation sur refus |
| `src/client/Controllers/Combat/CombatFx.luau` | **Créé** : effets PH-V, sons du manifeste, hit-stop, réactions, animations d'état |
| `src/client/Controllers/Dash/DashController.luau` | **Créé** : classification locale, déplacement prédit, aimantation, orientation du défensif, `DashCorrected` |
| `tests/CombatSession.spec.luau` | **Créé** : 25 tests |
| `tests/CombatFighter.spec.luau` | Modifié : défaut de l'assistant `combo` corrigé ; TA-ETAT-1 étendu à Capacité et Ultime |
| `tests/CombatGeometry.spec.luau` | Modifié : passage non idempotent pour StyLua 2.7.0 réécrit avec une variable locale (même assertion) |

Aucun fichier hors périmètre n'a été modifié. `src/client/Controllers/UI/**` (T-012) n'a pas été touché. `src/shared/Assets.luau` est régénéré par `run.sh` (inchangé).

## 2. Les 5 échecs constatés le 17/12/2026 : cause et correction

| # | Test | Cause | Origine | Correction |
|---|---|---|---|---|
| 1 | CA-CBT-001-1 (1 impact au lieu de 4) | L'assistant `combo` marquait le coup 1 comme « suite déjà envoyée » (`sentFor[lastStartAt] = true` juste après le premier M1). Le M1 suivant n'était donc jamais envoyé. Son propre commentaire dit l'inverse (« envoie le M1 suivant 0,35 s après le début du précédent »). | Test | Ligne d'initialisation retirée. Aucune assertion modifiée. Vérifié en simulation : le code enchaîne bien 4 coups (impacts à 0,117 ; 0,517 ; …). |
| 2 | TA-CBT-001-1 (chaîne 1 au lieu de 2) | Même assistant : un seul coup joué. | Test | Corrigé par la ligne ci-dessus. |
| 3 | TA-CBT-001-2 (M1 accepté à +0,9 s) | Même assistant : le coup 4 n'était jamais joué, donc pas de `EndLag`. | Test | Corrigé par la ligne ci-dessus. |
| 4 | TA-ETAT-1 (29 combinaisons sur 30 attendues) | La spécification (§2.3) demande « 12 états × 8 entrées ». Le test ne couvrait que M1/lourde, Dash, Garde et Touchable, car le code n'avait aucun contrôle d'état pour Capacité et Ultime. Ce contrôle est nécessaire au contrat de T-010 (RG-CHR-07). | Code (fonction manquante) | Ajout de `Fighter.canAct` et `Fighter.startAction` (10.0.3, IC-08, jauge pleine pour l'ultime). Le test vérifie maintenant Capacité et Ultime dans chaque état interdit. Le seuil de 30 n'a pas bougé. |
| 5 | FighterState « relevé obligatoire » | `Ragdoll -> Neutral` avait été ajouté pour la libération anti-combo. Or le diagramme 10.0.3 du CdCF et alpha-gameplay §2.1 imposent Ragdoll → Relevé. Le test est conforme à la spécification. | Code | Transition retirée. La libération pendant un ragdoll passe désormais par `GettingUp` (relevé de 0,4 s), avec la poussée de 10 studs, l'invulnérabilité et l'insaisissabilité de 1,0 s (RG-CBT-18). Pendant un stun, la libération ramène toujours à `Neutral`. Nouveau test dans `CombatSession.spec`. |

Les tests modifiés ne contredisent pas la spécification : seul un défaut de l'assistant (1 à 3) a été corrigé, et la couverture a été élargie (4).

`Geometry.luau:70` : la signature `frame(look): (Vec?, Vec?)` avec `return nil, nil` est cohérente. Les appelants testent `forward == nil` (`boxCenter`) ou `forward == nil or right == nil` (`boxContains`).

## 3. Contrat `CombatApi` (`src/server/Services/Combat/CombatApi.luau`)

Un combattant est un `Player`, ou le `Model` d'un mannequin (tag `UB_Dummy`). Un personnage de joueur passé en `Model` est accepté. Temps de référence : `workspace:GetServerTimeNow()`.

```
applyHit(attacker: Player|Model|nil, target: Player|Model, hitSpec) -> HitResult   -- point d'entrée UNIQUE des dégâts
KO:Connect(fn(victim, killer?, assists))            -- killer nil = KO environnemental (CA-CBT-007-2)
DamageDealt:Connect(fn(attacker?, target, amount, info))  -- info = { attackId, base, prevented, blocked, outcome, hpAfter }
Parried:Connect(fn(defender, attacker?))
setCombatEnabled(player, enabled: boolean)
resetCombatant(player, opts?: { resetAwakening: boolean? })   -- jauge d'Éveil conservée par défaut (RG-CBT-22)
-- Extensions T-010 : canAct, startAction, endAction, setCinematic, getState, getAwakening, setAwakening,
--   setBackstab, setInvulnerable, isTarget, getJournal, now, isReady ; signal Suspicion (fiche ADM)
-- Réservé à DashService : intentDash, reportDashEnd, land
```

`hitSpec` (type `Fighter.HitSpec`) contient `attackId`, `damage`, `multiplier?`, `guardDamage?`, `blockable?`, `parryable?`, `unblockable?`, `breaksGuard?`, `isGrab?`, `isUltimate?`, `reaction?`, `hitStop?`, `sourcePosition?` et `activationId?` (une table : une seule touche par cible et par activation). La garde de face est calculée par le serveur. Compatible avec `Shared/Match/CombatLink` (T-011) et avec le faux CombatApi de `tests/MatchConcurrent.spec.luau`.

## 4. Commandes et résultats chiffrés

| Commande (racine du dépôt) | Résultat |
|---|---|
| `tools/bin/lune.exe run tests/run.luau` | **266 réussis, 0 échec** (avant reprise : 236 / 5) ; après AN-01 : voir §7 |
| `tools/bin/stylua.exe --check src tests` | OK (aucune différence) |
| `tools/bin/selene.exe src tests` | 0 erreur, 0 avertissement |
| `python tools/check/check_source.py` | 76 fichiers conformes (aucun nombre hors Config, aucun `rbxassetid`) |
| `bash tools/check/run.sh` | **code 0** : « toutes les vérifications passent » (stylua 2.7.0, selene 0.33.0, lune 0.11.2, Rojo 7.7.1, Python 3.13.9 ; build `build/UB.rbxlx`) |

Tests T-009 par suite : CombatDamage 6, CombatFighter 34, CombatGeometry 7, **CombatSession 25**, DashRules 16, FighterState 5.

Critères de la fiche :

| # | Critère | Résultat |
|---|---|---|
| 1 | `run.sh` code 0 | Satisfait (17/12/2026) |
| 2 | Tests Lune des TA-CBT-* et TA-DSH-* automatisables | Liste complète au §4.1, avec les 7 critères non automatisables et leur mode de vérification |
| 3 | Aucun dégât hors `applyHit` (grep) | `grep -rn "receiveHit(" src` : seul appel dans `Session.applyHit` (Session.luau:296). Écritures de `hp` : remise à neuf (`Fighter.reset`), application du coup dans `receiveHit`, mort physique (`Fighter.kill`, appelé par `Session.environmentalKO`). `Humanoid.Health` n'est qu'un miroir (CombatService:161, 336). |
| 4 | `CombatHitClaim` vérifié côté serveur | `Session.claimHit` vérifie : attaque `seq` existante, fenêtre active (+ grâce ≤ `ClaimLateGrace` selon la latence), cible connue et ciblable (même match), pas encore touchée, plafond de cibles, distance horizontale ≤ portée + marge + 4, écart vertical, angle avant, ligne de vue ; suspicion `HitOutOfRange`. Tests CA-CBT-006-2, TA-CBT-006-1. |
| 5 | Scénario Studio pour le propriétaire | §5 ci-dessous (non exécuté par AG-04 : pas d'accès Studio) |

### 4.1 Couverture complète des critères de la spécification (AN-02, contrôle AG-09)

Critères couverts par un test Lune automatique :

| Exigence | Critères | Suite |
|---|---|---|
| États (§2) | TA-ETAT-1, TA-ETAT-2 ; libération pendant un ragdoll via le relevé | CombatFighter, CombatSession, FighterState |
| FON-CBT-001 | CA-CBT-001-1 ; TA-CBT-001-1 à 4 ; buffer M1 ; interruption (A5) | CombatFighter, CombatSession |
| FON-CBT-002 | CA-CBT-002-1, 002-2 ; TA-CBT-002-1, 002-2 | CombatFighter |
| FON-CBT-003 | CA-CBT-003-1, 003-2 ; TA-CBT-003-1, 003-2 ; garde de face déduite des positions | CombatFighter, CombatSession |
| FON-CBT-004 | CA-CBT-004-1 ; TA-CBT-004-1 à 3 ; compensation de latence bornée ; signal Parried | CombatFighter, CombatSession |
| FON-CBT-005 | CA-CBT-005-1 (distance de 25 studs) ; TA-CBT-005-1 à 3 ; stun max et hit-stop ; relevé | CombatFighter, CombatSession |
| FON-CBT-006 | CA-CBT-006-2, 006-3 ; TA-CBT-006-1 ; RG-CBT-02 ; contrôle de cible d'`applyHit` (hub, autre match, mannequin) | CombatFighter, CombatGeometry, CombatSession |
| FON-CBT-007 | CA-CBT-007-1 (journal = PV perdus), 007-2 ; TA-CBT-007-1 ; KO et crédit | CombatDamage, CombatFighter, CombatSession |
| FON-CBT-008 | CA-CBT-008-1 (libération à 3,0 s), 008-2 ; TA-CBT-008-1 ; pause de 0,8 s | CombatDamage, CombatFighter |
| FON-CBT-010 | CA-CBT-010-1 ; TA-CBT-010-1 ; gains d'Éveil, mannequin à 0 | CombatFighter, CombatSession |
| FON-DSH-001 | CA-DSH-001-2 ; TA-DSH-001-1, 001-2 ; reclassification serveur ; cible de référence | DashRules, CombatSession |
| FON-DSH-002 | CA-DSH-002-1 (arrêt à 3 studs, partie pure), 002-2 | DashRules, CombatSession |
| FON-DSH-004 | CA-DSH-004-1, 004-2 ; TA-DSH-004-1 ; contrôle de fin de dash (E2) | CombatSession |

Critères **sans test automatique** (rien n'est déclaré passé) :

| Critère | Raison | Vérification prévue |
|---|---|---|
| CA-CBT-001-2 (150 ms de latence : ni garde ni dash entre les coups 1 et 4) | Latence réseau réelle | Studio, propriétaire (latence simulée « Incoming Replication Lag »), scénario §5 étape 1 |
| CA-CBT-001-3 (animation locale à la frame suivant l'appui) | Mesure de frame côté client | Studio, propriétaire (enregistrement vidéo), scénario §5 étape 1 |
| CA-CBT-005-2 (150 ms : aucune cible dans un mur, 20 essais par mur de l'arène A1) | Physique et géométrie de l'arène | Studio, propriétaire, scénario §5 étape 7 (arène A1 de T-011) |
| CA-CBT-006-1 (affichage des hitboxes en Training) | Option du mode Training | Fiche Training (à créer par AG-00) |
| TA-CBT-003-3 (le Grappin Élastique saisit une cible en garde) | Capacité du Rubber Brawler | T-010 (`unblockable`, `isGrab` déjà gérés par `applyHit`) |
| TA-CBT-010-2 (un ultime manqué laisse la jauge à 25) | Cadre d'ultime | T-010 (via `CombatApi.setAwakening`) |
| CA-DSH-003-1 (orientation vers la cible ≤ 10° à chaque frame du repli) | Mesure par frame côté client | Studio, propriétaire, scénario §5 étape 6 |

## 5. Scénario Studio (propriétaire) : 2 joueurs, M1, garde, parade, dash, KO

Préparation : `rojo serve` (ou ouvrir `build/UB.rbxlx`), puis Test > Serveur local avec **2 joueurs**. Hors match, deux joueurs ne peuvent pas se toucher (`Config.Combat.Tech.HubPvpEnabled = false`). Deux façons de tester :
(a) passer temporairement `HubPvpEnabled = true` ; ou (b) dans la console serveur, donner aux deux joueurs le même match : `for _, p in game.Players:GetPlayers() do p:SetAttribute("UB_MatchId", "test") end`.
Pour un mannequin : un modèle R6 avec `Humanoid` et `HumanoidRootPart`, tag `UB_Dummy` (CollectionService).

1. **M1** : J1 clique 4 fois au rythme. Attendu : 4 impacts sur J2 (−3, −3, −3, −5 = 14 PV). J2 reste étourdi jusqu'au 4e coup, puis est projeté d'environ 25 studs et passe en ragdoll (PlatformStand) 1 s, puis relevé. Un 5e clic juste après est refusé (EndLag).
2. **Garde** : J2 maintient F face à J1. Un M1 de J1 retire 0,6 PV, l'attribut `UB_Guard` baisse de 15 et un recul de 1 stud se produit. Le 7e M1 bloqué brise la garde (sphère rouge), avec un stun de 1,5 s.
3. **Garde de dos** : J2 tourne le dos en gardant F. Le M1 inflige 3 PV (dégâts pleins).
4. **Parade** : J2 appuie sur F juste avant l'impact (< 0,2 s). Aucun dégât ; flash blanc ; J1 est étourdi 1 s (`UB_State = Stunned`). Marteler F plus de 3 fois par seconde ne produit aucune parade.
5. **Lourde** (R) : sur J2 sans garde, 8 PV et projection d'environ 15 studs. Sur J2 en garde, garde brisée sans projection. Une seconde lourde avant 5 s est refusée.
6. **Dash** (E) : J2 devant J1 ; E + avant = offensif (s'arrête à environ 3 studs), E + arrière = défensif (reste tourné vers J1), E + côté = latéral. Deux appuis à 0,2 s d'intervalle ne donnent qu'un seul dash. En l'air, un seul dash par saut.
7. **Mur** : finisher M1 avec J2 dos à un mur à 10 studs. J2 s'arrête devant le mur et perd 5 + 2 = 7 PV pour ce coup.
8. **KO** : enchaîner jusqu'à 0 PV. J2 meurt et réapparaît avec 100 PV, sa jauge d'Éveil étant conservée. Un mannequin KO est remis à neuf après 3 s.
9. **Refus et anti-triche** (console serveur) : `require(game.ServerScriptService.Server.Services.Combat.CombatApi).Suspicion:Connect(print)`, puis un client modifié qui envoie 2 M1 à 0,2 s d'intervalle → une ligne `IntentRefused`.

## 6. Hypothèses, interprétations et points ouverts

**[HYP]** : aucun `[HYP]` du CdCF n'a été tranché. Les défauts déjà actés sont appliqués tels quels : A-05 (parade incluse), D-13 (dash sur E, lu dans `Preferences.dashKey`).

**Interprétations à confirmer par AG-00 et AG-02 :**
- I-1 : libération RG-CBT-18 pendant un ragdoll → relevé de 0,4 s (diagramme 10.0.3), puis invulnérabilité de 1,0 s à partir de la libération.
- I-2 : `Cinematic` est atteignable depuis tout état touchable (cible d'ultime) et depuis l'activation (lanceur). Pendant la cinématique, seul le partenaire peut toucher, et seulement par l'ultime (`isUltimate`), pour TA-ULT-001-2.
- I-3 : le numéro de coup annoncé par le client (`step`) n'est pas refusé s'il diffère. Le serveur applique toujours son propre numéro et le renvoie (`CombatEvent AttackStarted`) pour resynchroniser le client.
- I-4 : clés techniques ajoutées à `Config/Combat` sans valeur d'équilibrage `[EQ]` : `Guard.PushbackDuration` 0,1 s, `Tech.DummyResetDelay` 3 s, `Tech.HurtboxBodyRadius` 1, `Tech.KnockbackLaunchFactor` 2, `Tech.CharacterPartWait` 5, `Tech.BindPriority`, `Tech.ParryFlashReducedLifetime` 0,05 s. Revue AG-10 et AG-02 demandée.

**Points ouverts :**
- P-1 : **NON TESTÉ en jeu** (pas d'accès Studio) ; le scénario du §5 reste à jouer.
- P-2 : le ragdoll est un placeholder (`Humanoid.PlatformStand`), pas un vrai ragdoll R6 à articulations.
- P-3 : l'avancée scriptée de 1 stud du M1 (`M1.StepForward`) n'est pas jouée côté client. La rupture du verrouillage après 2 s hors de vue (`LockOn.LineOfSightBreak`) n'est pas implémentée : seule la distance rompt le verrou.
- P-4 : `CombatService` règle `WalkSpeed`/`JumpHeight` selon l'état et rétablit la valeur relevée au premier changement d'état. À coordonner avec T-010 si `SpeedModifier` modifie la vitesse après l'apparition.
- P-5 : le script de régénération Roblox (`Health`) est retiré de tous les personnages, y compris dans le hub (le CdCF fixe 0 en match ; rien n'est défini pour le hub).
- P-6 : la suspicion n'est qu'émise (`CombatApi.Suspicion`, cumul dans la session) ; la fiche ADM n'existe pas encore.
- P-7 : les touches de combat sont liées par T-009 (`Config.Combat.Tech.BindKeys = true`). Si T-012 lie aussi le clavier, il faudra passer cette clé à `false` pour éviter un double envoi.
- P-8 : AG-15 doit vérifier dans Studio les `require` par chaîne des modules partagés (`DashRules` côté client), comme pour T-005.

## 7. Corrections après le contrôle AG-09 (17/12/2026)

| Anomalie | Correction | Preuve |
|---|---|---|
| AN-01 | 2 tests dans `tests/CombatSession.spec.luau` qui appellent `applyHit` directement (chemin de T-010) : joueur contre joueur dans le hub, autre match, hub vers un joueur en match, mannequin d'un autre match, puis acceptation dans le même match, mannequin du hub et environnement | Mutant M7 (contrôle `isTarget` supprimé dans `Session.applyHit`, copie de travail hors dépôt) : les 2 nouveaux tests échouent, donc M7 est tué |
| AN-02 | Couverture complète ajoutée au §4.1 avec les 7 critères sans test automatique | §4.1 |
| AN-03 | Hors périmètre (`src/client/Effects/**`, T-015) : rien modifié | — |

Commandes rejouées le 17/12/2026 après AN-01 et AN-02 :
- `tools/bin/lune.exe run tests/run.luau` : **309 réussis, 0 échec** (CombatSession : 27 tests). Le total inclut des suites d'autres fiches ajoutées entre-temps.
- `tools/bin/stylua.exe --check src tests` : OK.
- `tools/bin/selene.exe src tests` : 0 erreur ; 2 avertissements `empty_loop`, tous deux dans `src/client/Effects/Registry.luau:62` et `:64` (T-015, hors périmètre, AN-03). Aucun avertissement sur les fichiers de T-009.
