# T-006 — Contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche | T-006 : spécification jouable de l'Alpha (AG-02) |
| Date du contrôle | 18/12/2026 |
| Contrôleur | AG-09 |
| Livrables contrôlés | `docs/05-Design/alpha-gameplay.md`, `alpha-config.md`, `alpha-assets.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` |
| Références | CdCF `03-*` (10.0.3), `04-*` (10.4, 10.5), `05-*` (10.6, 10.7), `06-*` (10.9, 10.10) ; journal des décisions du 15, 16 et 17/12/2026 |
| Code comparé | `src/shared/Config/{Combat,Dash,Fighters,Pvp,Mvp}.luau`, `src/shared/Combat/*`, `src/shared/Match/Round.luau`, `src/shared/FighterState.luau`, `tests/*.spec.luau` |
| Méthode | Lecture complète des 5 livrables et des sections CdCF citées ; recalcul des chronologies, totaux et valeurs attendues ; comparaison mécanique des blocs de `alpha-config.md` avec les Config du code ; extraction de tous les identifiants `CA-` et `TA-` (97) et rapprochement avec `tests/` ; rapprochement des identifiants d'assets avec `assets/manifest.json` |
| Non fait | `tools/check/run.sh` et la suite Lune **non exécutés** (consigne : d'autres agents écrivent dans le dépôt). Les résultats de tests cités viennent du contrôle T-009 du 17/12 (309 tests Lune passés). Aucun livrable modifié. |

## 1. Résultat sur les 4 critères mesurables de la fiche

| # | Critère | Résultat | Détail |
|---|---|---|---|
| 1 | Chaque exigence citée a au moins un critère d'acceptation testable | **PASSÉ avec réserves** | Les 26 exigences de la fiche sont dans la table de couverture (§12) avec au moins un critère ; 97 identifiants CA/TA au total. Les critères sont mesurables, mais certains ont une valeur attendue fausse ou un trou (AN-01, AN-02, AN-03, AN-08, AN-09). |
| 2 | Aucune valeur d'équilibrage absente de `alpha-config.md` | **ÉCHOUÉ** | Au moins 6 valeurs citées dans la spec ou ajoutées au code n'ont pas de clé dans `alpha-config.md` (AN-04). |
| 3 | Chaque capacité liste ses besoins animation / VFX / son | **PASSÉ** | 8 capacités, 2 ultimes, M1, lourde, garde et dashes des 2 combattants : animation, VFX et son nommés. Tous les identifiants des fiches existent au manifeste (après correction de casse `UB_Vfx_`/`UB_Sfx_`). Le bilan P1/P2 de `alpha-assets.md` §5 est exact (recompté : 36/17 Anim, 19/26 VFX, 18/23 SFX, 2/3 Mesh, 0/15 Icon-UI). |
| 4 | Aucun `[HYP]` tranché hors plan accéléré §6 ; nouveaux signalés | **PASSÉ avec réserve** | Aucun HYP du CdCF tranché hors A-05, A-06, A-07, D-02, D-13. HYP-T006-01 signalée. Réserve mineure : plusieurs règles nouvelles `[EQ-proposé]` (ultime au sol, `CanCastInAir = false` pour tout le Void Sorcerer) ne sont pas listées en §11 (AN-10). |

## 2. Cas exécutés (revue statique)

Les « résultats » ci-dessous sont des constats de lecture et de recalcul, pas des exécutions de tests.

| Cas | Objet | Exigences | Résultat |
|---|---|---|---|
| CT-01 | Couverture des 26 exigences par au moins un critère (table §12 et fiches) | FON-CBT-001 à 008, 010, DSH-001 à 004, CHR-001 à 003, ULT-001, PVP-001 à 006, MVP-001 et 002 | PASSÉ |
| CT-02 | Exactitude des valeurs attendues des critères (recalcul) | CA/TA de §3 à §8 et des fiches | **ÉCHOUÉ** : 1 valeur fausse (AN-02), 1 contradiction (AN-01) |
| CT-03 | Cohérence interne des chronologies (M1 0,35 s ; lourde 1,00 s ; Poing Fronde 0,80 ; Rafale 0,35 + 7 × 0,15 + 0,15 = 1,55 ; Grappin 1,10 ; Météore 1,30 ; ultimes 0,60/0,80 + 2,5 ; cérémonie 6,5 s ; équivalences en frames) | FON-CBT-001/002, CHR-002/003, ULT-001, MVP-002 | PASSÉ |
| CT-04 | « Vrai combo » : marge de 0,10 s (stun 0,45 + 0,05 de hit-stop prolongé, pour 0,40 s entre impacts) | FON-CBT-001, 005 | PASSÉ (marge faible, voir AN-09) |
| CT-05 | Formule des dégâts et atténuation : (3, bloqué) → 0,6 ; (5, ragdoll) → 2,5 ; (1,25, n° 9) → 0,9 ; (9, bloqué, n° 8) → 1,4 ; atténuation 7 à 12 = 0,9 / 0,8 / 0,7 / 0,6 / 0,5 / 0,5 | FON-CBT-007, 008 | PASSÉ (recalcul identique à `tests/CombatDamage.spec.luau`) |
| CT-06 | Cohérence de la spec avec le CdCF (10.0.3, 10.4.1, 10.5.1, 10.6.1, FON-CHR-002/003, FON-ULT-001, 10.9) et traitement des incohérences IC-01 à IC-10 | tous | PASSÉ avec écarts (AN-03, AN-05) |
| CT-07 | Config du code = `alpha-config.md` : `Combat` 132 lignes sur 132 identiques, `Dash` 35 sur 35, `Fighters` identiques sauf structure (Id, Status, Stats déplacés dans `Roster`), `Mvp` 22 sur 23 (clé renommée), `Pvp` restructuré (en-tête de correspondance) | RG-CHR-06, ENF-MNT-004 | PASSÉ pour les valeurs d'équilibrage ; écarts de forme (AN-06) |
| CT-08 | Cohérence avec le code accepté T-009 (combat, dash) : M1, lourde, garde, parade, réactions, anti-combo, éveil, dash, états | FON-CBT, FON-DSH | PASSÉ avec écarts (AN-01, AN-03, AN-05, AN-06) |
| CT-09 | Cohérence avec les tests existants : 78 identifiants CA/TA de la spec ont un test ; la valeur attendue de TA-CHR-002-2 diffère du test (le test le note lui-même) | tous | PASSÉ avec 1 écart (AN-02) |
| CT-10 | Identifiants d'assets de la spec et du manifeste | alpha-assets.md | PASSÉ avec écarts de nommage (AN-06, AN-07) |
| CT-11 | Règles du 1v1 et du MVP (fin de round, ordre, nul, cérémonie) | FON-PVP-004 à 006, FON-MVP-001/002 | PASSÉ (`Round.resolve` et `matchOutcome` conformes, TA-PVP-006-1/2 testés) |
| CT-12 | Exécution de la suite Lune et de `run.sh` | — | **NON TESTÉ** (non exécuté, voir en-tête) |

## 3. Anomalies

Gravité : bloquant, critique, majeur, mineur. **0 bloquante, 0 critique, 4 majeures, 6 mineures.**

### AN-01 — Majeur : le buffer M1 de 0,2 s est inopérant (contradiction §2.3 / §3.1 / TA-CBT-001-3)

- **Constat.** §2.3 : un appui M1 est mémorisé s'il arrive au plus 0,2 s avant la fin de récupération (donc dès t = 0,15 s après le début du coup, la récupération se terminant à 0,35 s). §3.1 règle 1 : un M1 arrivé moins de 0,30 s après le début du précédent est refusé. TA-CBT-001-3 : « 2 M1 à 0,2 s d'intervalle : le second est refusé ». Un appui à 0,2 s est donc à la fois dans la fenêtre du buffer et refusé.
- **Attendu.** Un buffer de 0,2 s (CdCF 10.4.1, 10.0.3 « buffer 0,2 s »).
- **Obtenu.** Le buffer effectif est de 0,05 s (de 0,30 s à 0,35 s). Le code suit la règle d'intervalle : `Fighter.tryM1` teste `m1_interval` avant la mise en attente, et le test de buffer appuie à 0,31 s.
- **Impact.** Enchaînement difficile à jouer ; CA-CBT-001-2 (« rythme optimal », 150 ms) repose sur ce buffer.
- **Reproduction.** `Fighter.tryM1(a, 0, 1)` puis `Fighter.tryM1(a, 0.2, 2)` : refus `m1_interval`.
- **Preuve.** `alpha-gameplay.md` §2.3 et §3.1 règle 1 ; `src/shared/Combat/Fighter.luau` l. 464 à 487 ; `tests/CombatFighter.spec.luau` l. 131 à 137.
- **Action.** AG-02 et AG-00 : préciser que l'intervalle minimal s'applique à l'instant d'exécution (fin de récupération) et non à l'instant d'arrivée, ou ramener le buffer. AG-04 : adapter `tryM1` et TA-CBT-001-3.

### AN-02 — Majeur : valeur attendue fausse de TA-CHR-002-2 (6,0 au lieu de 6,4)

- **Constat.** La fiche attend « 4 × 0,25 + 4 × 1,25 = 6,0 ». La formule §3.7 arrondit chaque application à 0,1 (règle déjà utilisée par TA-CBT-007-1 : 0,875 devient 0,9). Chaque tick de 1,25 devient 1,3 et chaque tick bloqué (0,25) devient 0,3. Total : 4 × 0,3 + 4 × 1,3 = **6,4**. De même, la Rafale non bloquée fait 8 × 1,3 = 10,4 et non 10.
- **Impact.** Le critère tel qu'écrit échoue sur un code conforme. CA-CHR-002-1 (tolérance ± 5 %) passe de justesse (+ 4 %).
- **Preuve.** `tests/FighterKits.spec.luau` l. 381 à 383 corrige la valeur et note l'écart ; `src/shared/Combat/Damage.luau` `round`.
- **Action.** AG-02 : corriger TA-CHR-002-2 (6,4) et noter que le total de la Rafale est 10,4 après arrondi ; ajouter la remarque à CA-CHR-002-1.

### AN-03 — Majeur : CA-CBT-004-1 (« > 3 appuis/s : aucune parade ») n'est pas garanti par RG-CBT-07

- **Constat.** L'anti-spam ne se déclenche que si la garde est relâchée moins de 0,3 s après son début. Un joueur (ou une macro) qui maintient 0,30 s, relâche 0,02 s et recommence presse la garde plus de 3 fois par seconde sans jamais déclencher le verrou, et chaque appui ouvre une fenêtre de parade de 0,20 s sur 0,32 s (environ 60 % du temps). Le protocole de §3.4 et le test `CA-CBT-004-1` n'essaient que des appuis courts (0,1 s), qui déclenchent le verrou.
- **Attendu.** Aucune parade en martelant (CdCF CA-CBT-004-1).
- **Obtenu.** Parade possible en martelant avec des maintiens de 0,30 s ou plus.
- **Impact.** Contournement de l'anti-spam, parade quasi permanente. L'incohérence vient du CdCF ; la spec ne l'a pas signalée parmi IC-01 à IC-10.
- **Action.** AG-02 : ajouter une IC et une proposition (par exemple verrou après un nombre d'appuis par seconde, ou une fenêtre de parade qui ne se rouvre pas avant 0,x s après un relâchement) ; compléter le protocole du critère par un cas « maintien de 0,30 s ».

### AN-04 — Majeur : critère 2 non satisfait, valeurs absentes de `alpha-config.md`

Valeurs de la spec ou du code qui n'ont pas de clé dans `alpha-config.md` :

| Valeur | Où | Clé du code |
|---|---|---|
| Source d'une zone à moins de 1 stud du défenseur : de face (§3.3 règle 2) | texte de la spec | `Combat.Guard.FrontCenterRadius` (ajoutée par T-009) |
| Changement de combattant au plus toutes les 5 s (§5 point 6, RG-CHR-03) | texte de la spec | `Fighters.ChangeCooldown` (T-010) |
| Durée du stun renouvelé de l'Orbe (« stun maintenu » 1,5 s) | la config a seulement `ZoneStunRefresh = 0.2` | `ZoneStunDuration = 0.25` (ajoutée par T-010) |
| Durée du recul de garde (1 stud) | texte (§3.3) | `Combat.Guard.PushbackDuration` (T-009) |
| Tolérance de saisie 25 + 4 studs (fiche Grappin) | texte de la fiche | `GrabRangeTolerance` (T-010) |
| Clés d'I-4 (`DummyResetDelay`, `HurtboxBodyRadius`, `KnockbackLaunchFactor`, …) | T-009 | `Combat.Tech.*` |

- **Contexte.** Le contrôle T-009 (I-4) demandait déjà de les « reporter dans `alpha-config.md` » ; le propriétaire les a gardées comme défauts réversibles, mais le document n'a pas été mis à jour. `alpha-config.md` n'est donc plus la source unique des valeurs.
- **Action.** AG-02 : ajouter ces clés (marquées `[EQ-proposé]` ou technique) à `alpha-config.md`.

### AN-05 — Mineur : IC-08 étendue aux capacités et à l'ultime sans le dire

- **Constat.** IC-08 ne traite que le dash (10.0.3 : depuis toute récupération ; FON-DSH-001 : depuis une récupération de M1). §2.3 va plus loin : pendant la récupération d'une lourde ou d'une capacité, **rien** n'est accepté, y compris les capacités et l'ultime, que 10.0.3 autorise (« Capacités : Oui, annulation de récupération »). Il n'y a pas de clé de configuration pour ce choix (seule `Dash.CancelableFrom` existe). Le code applique cette restriction (`Fighter.canAct`).
- **Action.** AG-02 : déclarer cette extension dans IC-08 (ou en IC-11) et lui donner une clé.

### AN-06 — Mineur : décisions du 16 et 17/12 non reportées dans les documents (écarts doc/code de forme)

- Nommage : les documents écrivent `UB_VFX_`, `UB_SFX_`, `UB_Tex_`, `UB_UI_MvpBanner_Default`, `UB_Icon_<Combattant><Capacité>_Default` ; le manifeste et le code utilisent `UB_Vfx_`, `UB_Sfx_`, `UB_Texture_`, `UB_UI_Banner_Mvp`, `UB_Icon_<Combattant>_Ability1`, `UB_UI_Portrait_<Combattant>` (décision du 16/12). `alpha-assets.md` §4 dit encore « à trancher par AG-00 » pour P-02 (tranché le 15/12) et cite fal.ai (abandonné le 16/12).
- Fichiers : `alpha-config.md` et `alpha-gameplay.md` indiquent `src/shared/Config/Match1v1.lua`, `MVP.lua`, `Fighters/<Id>.lua` ; le code a `Pvp.luau` (clés `Discs`, `Arenas`, `Modes.Duel`), `Mvp.luau` et un registre unique `Fighters.luau`. `MVP.Ceremony.SkipAvailableAfter` est devenu `SkipAfter`. `RingColors` : 5 états au document, 6 au code (`Soon`).
- Décisions du 17/12 : I-1 (libération pendant un ragdoll : relevé obligatoire, puis 1,0 s d'invulnérabilité), I-2 (état `Cinématique` accessible depuis tout état touchable, ragdoll direct depuis plusieurs états) et I-3 (numéro de coup client discordant resynchronisé) ne figurent pas dans §2.1, §3.5, §3.8 et §6.
- **Action.** AG-02 : mettre à jour les documents.

### AN-07 — Mineur (latent majeur, hors T-006) : les sons du combat commun ne se résoudront jamais

- **Constat.** `Config.Combat.Fx` (T-009) garde les identifiants `UB_SFX_*` et `UB_VFX_*` de `alpha-assets.md`. Les VFX sont normalisés par `Effects/Catalog`, mais `CombatFx.spawn` passe l'identifiant SFX tel quel à `Assets.has`, dont les clés sont `UB_Sfx_*` : le son est ignoré même quand un son sera publié (parade, garde brisée, libération : ENF-ACC-004).
- **Preuve.** `src/client/Controllers/Combat/CombatFx.luau` l. 26 à 31 et l. 75 à 81 ; `src/shared/Assets.luau` (clés `UB_Sfx_`) ; `assets/manifest.json` (0 occurrence de `UB_SFX_`). Réserve : je n'ai pas vérifié si un autre chemin audio (T-016) joue ces sons.
- **Action.** AG-04 ou AG-15 : corriger les identifiants de `Combat.Fx` (cause racine : AN-06, nommage).

### AN-08 — Mineur : précisions de géométrie et d'états absentes

- Convention d'angle des cônes non écrite : le code lit `AngleDeg` comme l'ouverture **totale** (demi-angle = 0,5 × valeur). TA-CHR-002-4 (30° pour un cône de 70°) ne distingue pas ouverture totale et demi-angle ; ajouter un point à 40° (hors cône si total, dedans si demi-angle).
- Tolérance verticale des formes absente (le code a inventé `Tech.VerticalTolerance = 6`).
- TA-ETAT-1 « 12 états × 8 entrées » : §2.1 présente 11 lignes (le CdCF 10.0.3 en a 12, avec Attaque en deux), et « Touchable » n'est pas une entrée.
- Contact du projectile de l'Orbe (rayon 2 sur la hurtbox ou centre) non défini : une cible à 40 studs est touchée avant 0,89 s si la sphère compte. TA-CHR-003-1 passe seulement parce que la zone naît en fin de course.
- **Action.** AG-02.

### AN-09 — Mineur : critères à marge nulle ou à protocole incomplet

- CA-ULT-001-3 : « 200 ms de latence » (aller simple ou aller-retour ?) ; avec 0,6 s d'activation le Rubber Brawler tombe pile sur la limite (0,4 s), marge nulle. Proposition : activation de 0,7 s pour le Poing Colosse (borne 0,6 à 0,8 de RG-ULT-01) ou critère reformulé.
- CA-PVP-001-1 : traversée en 0,5 s exactement, égale au seuil d'inscription de 0,5 s.
- CA-CBT-001-2 : « rythme optimal » et gigue réseau non définis ; marge de 0,10 s seulement.
- **Action.** AG-02 et AG-01 : préciser les protocoles.

### AN-10 — Mineur : règles non spécifiées ou non signalées

- Parade d'une attaque à plusieurs cibles (Onde sur 4 cibles) : l'attaque est-elle annulée pour les autres cibles ? §3.4 point 3 ne le dit pas.
- Nouvelles règles `[EQ-proposé]` non listées en §11 : ultime au sol seulement (le CdCF ne l'impose pas), `CanCastInAir = false` pour les 4 capacités du Void Sorcerer.
- Cas limite de FON-PVP-004 : un joueur mène 1 à 0 puis quatre égalités donnent un match nul ; à confirmer comme voulu.
- CA-CBT-008-1 : les ultimes ne figurent pas dans les combos de test, et l'état `Cinématique` ne compte pas dans le temps bloqué ; Grappin (1,7 s) suivi d'un ultime donne plus de 3 s sans agir.
- **Action.** AG-02, avec décision AG-00 sur les deux derniers points.

## 4. Couverture des critères par les tests (constat)

Sur 97 identifiants CA/TA de la spec, 78 sont référencés dans `tests/` ; les combos RB-C1 à RB-C4 et VS-C1 à VS-C4 ont un test. **19 n'ont pas de test référencé : NON TESTÉ** par ce contrôle.

| Cause | Identifiants |
|---|---|
| Jeu en Studio, latence ou client | CA-CBT-001-2, CA-CBT-001-3, CA-CBT-005-2, CA-CHR-002-2, CA-ULT-001-2, CA-ULT-001-3, CA-DSH-003-1, CA-MVP-002-1, CA-PVP-002-1, CA-PVP-002-2, CA-PVP-004-1 |
| Training (fiche à créer, R4 de T-009) | CA-CBT-006-1 |
| Mesure sur mannequin à exécuter | CA-CHR-002-1 |
| FFA, hors Alpha | CA-MVP-001-1 |
| Test à ajouter ou à étiqueter | TA-CBT-010-2, TA-PVP-005-1, TA-PVP-006-3, TA-CHR-002-6, TA-CHR-003-6 (les combos sont testés sous leurs noms RB-C/VS-C) |

## 5. Observations (sans gravité)

- Les valeurs `Combat` et `Dash` du code sont identiques à la spec ligne à ligne (132 et 35) ; les valeurs des deux kits aussi. L'ajout de clés techniques par T-009, T-010 et T-011 est le seul écart (AN-04).
- Toutes les chronologies de la fiche sont arithmétiquement cohérentes (Rafale, Grappin, Météore, ultimes, cérémonie).
- Le bilan d'assets (§5 de `alpha-assets.md`) est exact.
- La revue PI (HYP-T006-01, garde-fous des fiches) reste à faire avant publication (D-06, RSK-01) : hors périmètre de ce contrôle.

## 6. Verdict proposé

**À CORRIGER** (corrections documentaires, sans refonte) : le critère 2 n'est pas satisfait (AN-04), et deux valeurs ou règles attendues sont fausses ou contradictoires (AN-01, AN-02) avec un trou d'anti-spam (AN-03). Aucune anomalie bloquante ou critique ; aucune ne touche la sécurité ni l'autorité serveur.

Conditions pour proposer « prêt pour validation » à AG-00 après nouveau contrôle :
1. AN-01 : trancher la règle d'intervalle du M1 et du buffer (AG-02, AG-00), puis aligner `Fighter.tryM1` et son test (AG-04).
2. AN-02 : corriger TA-CHR-002-2 (6,4) et le total de la Rafale.
3. AN-03 : ajouter une IC et une proposition pour l'anti-spam de parade.
4. AN-04 : reporter les clés manquantes dans `alpha-config.md`.
5. AN-05 à AN-10 : à corriger en même temps (mises à jour de forme) ; AN-07 est à confier à AG-04 ou AG-15.

Si AG-00 préfère accepter avec réserves, AN-05 à AN-10 peuvent rester en réserves, mais AN-01 à AN-04 devraient être corrigées avant l'intégration (AG-15).

```
Agent : AG-09
Tâche : T-006 (exigences : FON-CBT-001 à 008, 010, FON-DSH-001 à 004, FON-CHR-001 à 003, FON-ULT-001, FON-PVP-001 à 006, FON-MVP-001, 002)
Fichiers modifiés : docs/03-Suivi/rapports/T-006-controle-AG-09.md (créé)
Tests exécutés et résultat : revue statique, 12 cas ; 2 critères passés (3, 4 avec réserve), 1 passé avec réserves (1), 1 échoué (2) ; suite Lune et run.sh non exécutés (NON TESTÉ) ; 19 identifiants CA/TA sans test référencé ; anomalies : 0 bloquante, 0 critique, 4 majeures, 6 mineures
Preuves : docs/03-Suivi/rapports/T-006-controle-AG-09.md
Statut proposé : À CORRIGER
Risques / points ouverts : AN-01 à AN-04 ; AN-07 (sons du combat, hors T-006) ; revue PI et Studio non faits
Prochaine action : AG-02 corrige les documents ; AG-00 tranche AN-01 et AN-03 ; AG-04 ajuste tryM1 ; nouveau contrôle AG-09
```
