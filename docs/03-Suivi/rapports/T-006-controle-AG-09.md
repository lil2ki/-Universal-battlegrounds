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

---

## Recontrôle du 21/12/2026

| Champ | Valeur |
|---|---|
| Date | 21/12/2026 |
| Contrôleur | AG-09 |
| Objet | Recontrôle après les corrections d'AG-02 du 20/12/2026 (`T-006-corrections-AG-02.md`) et les mises à jour d'AG-00 du même jour (CdCF v0.2, `docs/05-Design/`, journal : HYP-T006-02 à 04, P-08 à P-10, IC-11) |
| Livrables relus | `alpha-gameplay.md` (565 l.), `alpha-config.md` (697 l.), `alpha-assets.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` ; CdCF `00-garde-historique.md`, `03-*` (10.0.3), `05-*` (RG-CHR-03, FON-CHR-002) |
| Code comparé (lecture seule) | `src/shared/Config/{Combat,Fighters,Dash,Mvp,Pvp}.luau`, `src/shared/Combat/Fighter.luau`, `tests/CombatFighter.spec.luau`, `assets/manifest.json` |
| Méthode | Relecture complète ; comparaison ligne à ligne des blocs de `alpha-config.md` avec les Config ; recherche de `0,6 s` / `0.60` / `UB_VFX_` / `UB_SFX_` / `UB_Tex_` / `fal.ai` ; rapprochement mécanique de tous les identifiants `UB_*` des 5 livrables, des identifiants dérivés (`_Hit1..4`, dashes, icônes, portraits) et de `Combat.Fx` avec le manifeste ; recalcul de 6,4, 10,4, 4,5 et 15,5 |
| Non fait | `tools/check/run.sh` et la suite Lune **non exécutés** (consigne : deux agents AG-04 modifient le code). Aucun fichier de code ou de test touché. Mêmes 19 identifiants CA/TA sans test référencé qu'au contrôle du 18/12 (§4) : **NON TESTÉ** |

### R1. Anomalies du contrôle du 18/12

| ID | Gravité initiale | Constat au 21/12 | État |
|---|---|---|---|
| AN-01 | Majeur | Spec corrigée : §2.3 et §3.1 règle 1 appliquent `ServerMinInterval` à l'exécution ; un appui à 0,15-0,35 s est mémorisé et part à 0,35 s (≥ 0,30 s) ; TA-CBT-001-3 en trois cas (0,2 s mémorisé ; 0,10 s refusé avec suspicion ; 5 M1 en 0,5 s : au plus un départ par 0,35 s, vérifié à la main) ; protocole de CA-CBT-001-2 défini (20 combos, marge 0,10 s). Plus de contradiction interne. Écart restant **dans le code** : `Fighter.tryM1` l. 472 teste encore l'intervalle à l'arrivée (`m1_interval`) et le test `CombatFighter.spec.luau` l. 125-128 attend le refus à 0,2 s | **CORRIGÉE (spec)** ; code = T-018 (fiche conforme à la spec) |
| AN-02 | Majeur | 6,4 (4 × 0,3 + 4 × 1,3) et Rafale 10,4 partout : TA-CHR-002-2, RB-C2, CA-CHR-002-1 (+ 4 %, dans ± 5 %), commentaire de `DamagePerTick` du document. Plus aucun « 6,0 » dans `docs/05-Design/` | **CORRIGÉE** |
| AN-03 | Majeur | IC-11 ajoutée (§11.1), règle `[EQ-proposé IC-11]` au §3.4 règle 4, clés `AntiSpamMaxPresses = 3` et `AntiSpamPressWindow = 1.0` dans `alpha-config.md` (marquées non appliquées), protocole de CA-CBT-004-1 en deux séries dont (b) maintien 0,30 s / relâche 0,02 s. Recalcul : 4 appuis en 0,96 s, verrou au 4ᵉ, donc la série (b) est couverte. Écart restant **dans le code** : aucun anti-spam par nombre d'appuis (`Fighter.luau` l. 535), la série (b) est un « échec connu » écrit dans la spec. Reste une imprécision de spec (R-05) | **CORRIGÉE (spec)** ; code = T-018 |
| AN-04 | Majeur | `alpha-config.md` §8 ajouté (8.1 règles précisées, 8.2 clés `Tech` de I-4, 8.3 propositions non appliquées) ; les 6 groupes cités sont présents avec les bonnes valeurs (`FrontCenterRadius` 1, `PushbackDuration` 0,1, `ChangeCooldown` 5, `GrabRangeTolerance` 4, `ZoneStunDuration` 0,25, `HurtboxBodyRadius` 1, `KnockbackLaunchFactor` 2, `DummyResetDelay` 3, etc., tous identiques au code). Une clé ajoutée depuis (`AimWallMargin`) manque, voir R-01 | **CORRIGÉE**, réserve mineure R-01 |
| AN-05 | Mineur | IC-08 étendue aux capacités et à l'ultime, alignée sur CdCF v0.2 (10.0.3 : cellules, note, diagramme) ; §2.3 et §11.1 cohérents ; clé `RecoveryCancelableFrom` documentée comme non créée, règle codée dans `Fighter.canAct` | **CORRIGÉE** |
| AN-06 | Mineur | Casse alignée : 0 occurrence de `UB_VFX_`, `UB_SFX_`, `UB_Tex_`, `UB_UI_MvpBanner_Default`, `fal.ai` (hors mention d'abandon) ; les 219 clés du manifeste couvrent 100 % des identifiants cités et dérivés (M1, dashes, icônes `_Ability1..4`/`_Ultimate`, portraits, textures). Tableau de correspondance doc/code en `alpha-config.md` §0 (`Pvp`, `Mvp`, `Fighters`, `SkipAfter`, 6ᵉ état `Soon`). I-1, I-2, I-3 de T-009 dans §2.1, §3.1, §3.8 | **CORRIGÉE** |
| AN-07 | Mineur (hors T-006) | **Exact : hors périmètre.** `Config/Combat.luau` `Fx` (l. 180-190) n'utilise que `UB_Vfx_` et `UB_Sfx_` ; les 20 identifiants d'assets de `Combat.Fx` existent au manifeste (seuls restent hors manifeste des noms d'attributs `UB_State`, `UB_Guard`, etc., qui ne sont pas des assets). Non vérifié : le comportement de `CombatFx.spawn` | **HORS PÉRIMÈTRE, confirmé** |
| AN-08 | Mineur | Convention d'angle (ouverture totale, demi-angle 0,5 ×) en §3.6 et `alpha-config.md` §0 ; point à 40° ajouté à TA-CHR-002-4 (hors cône de 35°) ; tolérance verticale 6 studs ; contact du projectile défini (centre à ≤ 2 studs) dans §3.6 règle 5 et TA-CHR-003-1 ; TA-ETAT-1 précisé (voir R-04 pour une formulation restante) | **CORRIGÉE** |
| AN-09 | Mineur | CA-ULT-001-3 : aller simple, marges 0,5 s (RB, 0,1 s de marge) et 0,6 s (VS) recalculées ; CA-PVP-001-1 : 20 traversées, décision du propriétaire notée ; CA-CBT-001-2 : protocole défini | **CORRIGÉE** |
| AN-10 | Mineur | P-08 (parade cible par cible, §3.4 règle 6), P-09 (a)(b)(c) et P-10 en §11.2 ; décisions du 20/12 reflétées en §11.3 ; note sur `Cinématique` sous CA-CBT-008-1 | **CORRIGÉE** |

Corrections de la relecture de T-010 : **C-1 corrigée** (§3.6 règle 2, `AbilityHurtboxMargin = 0`, TA-CHR-002-1 29/31 studs), **C-2 corrigée** (VS-C1 : plafond ≤ 3,05 s, deux tests ; ordre de grandeur plausible, non recalculé en détail), **C-3 corrigée** (point libre à 1 stud, RB §2.4), **C-5 corrigée** (casse), C-4 reportée par AG-02 puis traitée par AG-00 (RG-CHR-03 v0.2 et §5 point 6 : cohérents).

### R2. Cohérence `docs/05-Design/` et CdCF v0.2

| # | Point | Résultat |
|---|---|---|
| 1 | Poing Colosse à 0,7 s | **Cohérent partout** : CdCF `05-*` FON-CHR-002 (0,7 s, v0.2) ; `alpha-config.md` `ColossusFist.Activation = 0.70` ; `rubber-brawler.md` §3 (activation 0,70 s, 42 f ; hitbox évaluée à 0,70 ; cinématique 0,70 à 3,20 ; fin à 3,20 ; échec 0,70 à 1,70 ; 2,5 s de cinématique inchangée) ; `alpha-assets.md` `_Cast` à 42 f (export actuel 36 f signalé) ; CA-ULT-001-3 (0,5 s). Aucune occurrence résiduelle de 0,6 s pour cet ultime dans les documents. `TelegraphMin = 0.6` est la borne de RG-ULT-01, pas une anomalie |
| 2 | Tableau 10.0.3 et règle d'annulation limitée au M1 | **Cohérent** : cellules « Récupération d'un M1 seulement » (capacités, dash, ultime), note sous le tableau, diagramme ; `alpha-gameplay.md` §2.3, §4.1 point 5, §6 point 1 et IC-08 disent la même chose ; RB-C2 (M1 × 3 puis Rafale) reste valide ; RB-C4 et VS-C3 n'enchaînent le dash qu'après la fin de la récupération de la capacité |
| 3 | RG-CHR-03 | **Cohérent** : CdCF « seulement si le combattant est libre de toute action » ; §5 point 6 : refus `not_ready` si pas `Neutre`, plus délai `ChangeCooldown` 5 s |
| 4 | Version du CdCF | v0.2 tracée dans `00-garde-historique.md` ; la mention « exports DOCX et PDF non régénérés » est exacte. Le CdCF ne reprend pas I-2 de T-009 (état `Cinématique` depuis tout état), qui reste dans `alpha-gameplay.md` §2.1 : écart connu, déclaré dans le journal du 20/12/2026 (ligne CdCF v0.2) |
| 5 | Statuts affichés | Les 5 livrables et la fiche T-006 portent encore « NON TESTÉ », à mettre à jour par AG-00 après décision |

### R3. Valeurs `alpha-config.md` contre le code

Comparaison des blocs : `Combat` (tous les blocs, 132 lignes de valeurs) : **identiques**, sauf les 3 clés proposées non appliquées (`Parry.AntiSpamMaxPresses`, `Parry.AntiSpamPressWindow`, `Abilities.RecoveryCancelableFrom`), marquées comme telles. `Dash` : identique. `Mvp` : identique (`SkipAfter`, `CameraDistance`, `CameraHeight` documentés en §0). `Pvp` : valeurs identiques, structure documentée. `Fighters` : kits identiques, structure `Roster` / `Kits` documentée. Écarts :

| # | Écart | Nature | Responsable |
|---|---|---|---|
| E-1 | `Kits.RubberBrawler.Ultimate.Activation` = **0.60** dans le code, 0.70 au document et au CdCF v0.2 | **En cours sous T-010** (décision du 20/12, lot 2 point 8). Non compté comme anomalie de T-006. À revérifier au contrôle de T-010 (la valeur et `tests/FighterKits.spec.luau`, en cours de modification) | AG-04 (T-010) |
| E-2 | `Parry.AntiSpamMaxPresses` / `AntiSpamPressWindow` absentes du code | Attendu, T-018 | AG-04 (T-018) |
| E-3 | `Fighters.Tech.AimWallMargin` = 1.5 (S-05, 20/12) absente de `alpha-config.md` §8 | Voir R-01 | AG-02 |
| E-4 | `Kits.VoidSorcerer.Abilities.Ability3.CancelOnHit = "None"` et `Behavior` / `CancelOnHit = "Activation"` des deux `Ultimate` présents dans le code, absents des blocs §3 et §4 du document | Écart de forme, sans effet d'équilibrage (fiches : « non annulable », annulation pendant l'activation) | AG-02 (R-02) |
| E-5 | `DamagePerTick` : commentaire du code « total 10 », document « 10,4 après arrondi » | Cosmétique, valeur identique (1.25) | AG-04 (T-010) |
| E-6 | `Fighters.Tech.SwapContexts = { "Hub", "Training" }` alors que RG-CHR-03 et §5 point 6 disent « dans le hub seulement » | À confirmer : l'entraînement est peut-être une zone du hub ; sinon écart de code | AG-00 / AG-04 (T-010) |
| E-7 | Clés `Pvp.Arenas` proposées par T-011 (`TeamSpawnDistance`, `TeamSpawnSpacing`, `CatchDepth`, `Podium`) absentes du document, que §8.2 range avec les clés « purement techniques » | Mineur, périmètre FON-HUB / T-011 (R-06) | AG-02 |

### R4. Critères mesurables de la fiche T-006

| # | Critère | Résultat |
|---|---|---|
| 1 | Chaque exigence citée a au moins un critère d'acceptation testable | **PASSÉ** : 26 exigences dans la table §12 (inchangée et exacte) ; valeurs fausses (AN-02), contradiction (AN-01) et trou (AN-03) levés dans la spec ; 2 cas (TA-CBT-001-3, CA-CBT-004-1 série b) échouent aujourd'hui sur le code, par construction, jusqu'à T-018 |
| 2 | Aucune valeur d'équilibrage absente de `alpha-config.md` | **PASSÉ avec réserve** : les 6 groupes d'AN-04 sont reportés et identiques au code ; restent `AimWallMargin` (R-01) et les clés de hub (R-06), toutes deux `[EQ-proposé]` et d'effet limité |
| 3 | Chaque capacité liste ses besoins animation / VFX / son | **PASSÉ** : inchangé, vérifié au manifeste (0 identifiant manquant) |
| 4 | Aucun `[HYP]` tranché hors plan accéléré §6 ; nouveaux signalés | **PASSÉ** : HYP-T006-01 à 04 et P-08 à P-10 sont signalés ; HYP-T006-02 (défaut réversible) et P-08 à P-10 tranchés par AG-00, HYP-T006-03 et 04 par le propriétaire, tous tracés au journal du 20/12/2026. Aucun HYP du CdCF tranché sans décision |

### R5. Anomalies restantes (toutes mineures, documentaires)

| ID | Gravité | Constat | Action |
|---|---|---|---|
| R-01 | Mineur | `Fighters.Tech.AimWallMargin` (1.5, `[EQ-proposé T-010]`, décision S-05 d'AG-00 du 20/12) est une règle de jeu (le point visé de la Fracture et de l'Implosion s'arrête au premier obstacle) absente de `alpha-config.md` §8 et des fiches (§2.4 et §3 : « ramené à 15 / 40 studs » sans mention de l'obstacle) | AG-02 : ajouter la clé en §8.1 et une phrase dans `void-sorcerer.md` et §3.6 |
| R-02 | Mineur | Blocs de config §3 et §4 incomplets par rapport au code (`Behavior` et `CancelOnHit` des ultimes, `CancelOnHit = "None"` du Pas du Néant) ; `Behavior` est pourtant cité en §5 point 2 | AG-02 |
| R-03 | Mineur | IC-11 : on ne dit pas si les appuis faits pendant le verrou comptent dans la fenêtre glissante, ni comment « appui » est défini (début de garde). Un test de T-018 en dépend | AG-02 avant T-018 |
| R-04 | Mineur | Formulation : §2.1 dit « 11 lignes » (le tableau a 9 lignes pour 11 états) ; TA-ETAT-1 dit « × 8 entrées » alors que 8 colonnes moins `Touchable` font 7 (8 si M1 et Lourd sont comptés à part) ; IC-11 est classée avant IC-09 | AG-02 |
| R-05 | Mineur | `TA-CBT-001-3 (c)` : « un coup démarre par intervalle de 0,35 s » ; le cas ne chiffre pas la suspicion attendue (1 point par refus ?) | AG-02, avec le test de T-018 |
| R-06 | Mineur | Clés `Pvp.Arenas` proposées (E-7) | AG-02 ou T-011 |
| R-07 | Mineur (hors T-006) | Écarts de code E-1, E-5, E-6 | AG-04 sous T-010 |

Bloquantes : 0. Critiques : 0. Majeures : 0. Mineures : 7 (6 documentaires, 1 de code hors T-006).

### R6. Cas du recontrôle

| Cas | Objet | Résultat |
|---|---|---|
| RT-01 | AN-01 à AN-10 et C-1, C-2, C-3, C-5 : présence et exactitude des corrections | PASSÉ (AN-01 et AN-03 : spec corrigée, code non aligné, attendu) |
| RT-02 | Recalculs : 6,4 ; 10,4 (+ 4 %) ; 4,5 et 15,5 (VS-C2) ; 0,5 s et 0,6 s de marge ; 4 appuis en 0,96 s | PASSÉ |
| RT-03 | 0,7 s du Poing Colosse dans tous les documents et dans le CdCF v0.2 | PASSÉ |
| RT-04 | Tableau 10.0.3, note et diagramme contre §2.3, §4.1, §6, IC-08 | PASSÉ |
| RT-05 | RG-CHR-03 contre §5 point 6 | PASSÉ |
| RT-06 | `alpha-config.md` contre `Combat`, `Dash`, `Mvp`, `Pvp`, `Fighters` | PASSÉ avec écarts E-1 à E-7 (E-1 en cours sous T-010) |
| RT-07 | Identifiants d'assets contre le manifeste et `Combat.Fx` (AN-07) | PASSÉ |
| RT-08 | Table de couverture des 26 exigences (§12) | PASSÉ |
| RT-09 | Critères 1 à 4 de la fiche | PASSÉ (critère 2 avec réserve) |
| RT-10 | Suite Lune et `run.sh` ; comportement de `CombatFx.spawn` ; Studio | **NON TESTÉ** |

### R7. Verdict proposé

Les 4 anomalies majeures du 18/12 sont levées dans la spécification ; il ne reste que des réserves mineures documentaires (R-01 à R-06). Les deux écarts « spec contre code » (AN-01, AN-03) sont bien du code, portés par T-018, et ne relèvent plus de T-006. **Proposition : T-006 « prêt pour validation » (ACCEPTÉ avec réserves à décision d'AG-00)**, à condition que :
1. R-01, R-03 et R-04 soient corrigés par AG-02 (petites retouches), ou acceptés en réserves ;
2. T-018 et le lot 2 de T-010 (E-1) soient contrôlés ensuite ; ce recontrôle ne les couvre pas ;
3. le champ Statut des 5 livrables et de la fiche soit mis à jour par AG-00 (« NON TESTÉ » au 21/12).

```
Agent : AG-09
Tâche : T-006 (exigences : FON-CBT-001 à 008, 010, FON-DSH-001 à 004, FON-CHR-001 à 003, FON-ULT-001, FON-PVP-001 à 006, FON-MVP-001, 002)
Fichiers modifiés : docs/03-Suivi/rapports/T-006-controle-AG-09.md (section « Recontrôle du 21/12/2026 »), docs/03-Suivi/taches/T-006.md (historique seulement)
Tests exécutés et résultat : revue statique, 10 cas (RT-01 à RT-10) : 9 passés (dont 1 avec réserve et 1 avec écarts de code attendus), 1 NON TESTÉ (Lune, run.sh, Studio) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 7 mineures
Preuves : docs/03-Suivi/rapports/T-006-controle-AG-09.md
Statut proposé : prêt pour validation (avec réserves mineures R-01 à R-06)
Risques / points ouverts : T-018 (AN-01, AN-03 côté code) ; E-1 (0.60 dans le code, en cours sous T-010) ; E-6 (Training dans SwapContexts) ; revue PI et Studio non faites
Prochaine action : AG-02 corrige R-01, R-03, R-04 ; AG-00 décide ; contrôle de T-018 et de T-010 lot 2 par AG-09
```

---

## Vérification des réserves du 21/12/2026

| Champ | Valeur |
|---|---|
| Date | 21/12/2026 |
| Contrôleur | AG-09 |
| Objet | Vérification documentaire ciblée des réserves R-01, R-03, R-04, R-05, R-08 traitées par AG-02 (`T-006-reserves-AG-02.md`), selon la consigne d'AG-00 (`T-006.md`, « Décision AG-00 du 21/12/2026 ») |
| Lu | `alpha-gameplay.md` (§2.1, §2.3, §3.1, §3.4, §3.6, §5, §11.1), `alpha-config.md` (bloc `Parry`, §8.1, §8.2), `fighters/void-sorcerer.md` (§2.4, §3), statuts des 5 livrables ; CdCF 10.0.3, 10.4.1, FON-CBT-001, RG-CBT-07, CA-CBT-004-1, FON-ADM-002, FON-NAV-003 A2 ; code en lecture seule (`Config/Security.luau`, `Config/Fighters.luau`, `Config/Combat.luau` l. 253) |
| Non fait | `run.sh` et suite Lune non lancés (consigne : AG-04 modifie le code de T-010). Aucun fichier de code touché |

### V1. Consigne d'AG-00, point par point

| Point | Constat | Résultat |
|---|---|---|
| R-03 : définition d'**appui** (entrée en `Blocage` acceptée, nouveau `t_g` ; intention refusée ou garde déjà tenue ne comptent pas) | §3.4 règle 4, puce « Appui » | Appliqué à la lettre |
| R-03 : **datation** à l'arrivée au serveur, sans compensation | Puce « Datation » | Appliqué |
| R-03 : appuis pendant le verrou comptés ; `ParryLockoutUntil` = max(valeur ; appui + `AntiSpamLockout`) ; comparé à `t_i` | Puce « Appuis pendant le verrou » | Appliqué (précision ajoutée : « dans les 1,0 s qui le précèdent, lui compris ») |
| R-03 : le verrou bloque la parade, jamais le blocage | Puce « Portée du verrou » | Appliqué |
| R-03 : « variante possible » retirée ; commentaire du bloc `Parry` | Aucune « variante possible » en §3.4 ; commentaire = « retenue par AG-00 le 20/12/2026 (HYP-T006-02), à appliquer sous T-018 » | Appliqué (la suppression n'a été contrôlée que dans §3.4 et le bloc `Parry`) |
| R-03 : TA-CBT-004-4 (série (b) 3 s, aucune parade après le 4ᵉ appui, y compris à 1,96 s) | Présent ; CA-CBT-004-1 y renvoie ; IC-11 de §11.1 complétée | Appliqué |
| R-05 : `IntentRefused` 2 points `[EQ]` à la place d'« un point » | §3.1 règle 1, TA-CBT-001-3 (b), §8.1 | Appliqué |
| R-05 : appui de référence de l'intervalle | « depuis l'appui M1 précédent reçu, quel qu'ait été son sort » | Appliqué |
| R-05 : cas (c) avec 5 instants, coups, refus, points | 0,00 / 0,10 / 0,20 / 0,30 / 0,40 s ; 2 coups (0,00 et 0,35 s), 3 refus, 6 points | Appliqué (voir calcul V3) |
| R-01 : `AimWallMargin = 1.5` en §8.1 ; phrase en §3.6 règle 4 et dans `void-sorcerer.md` (Fracture, Implosion) | `alpha-config.md` l. 674 ; `alpha-gameplay.md` l. 208 ; `void-sorcerer.md` l. 87 et 106 | Appliqué |
| R-04 : §2.1 nombre exact | 9 lignes, 11 états ; CdCF 12 lignes | Appliqué et exact (recompté) |
| R-04 : TA-ETAT-1 nombre exact, M1 et Lourd à part | 12 lignes × 8 entrées = 96 ; 7 entrées = 84 si M1 et Lourd réunis | Appliqué et exact (le CdCF a 7 colonnes d'entrée plus `Touchable`) |
| R-04 : IC-11 après IC-10 | l. 515, dernière ligne du tableau | Appliqué |
| R-08 : « zone Training comprise » ; `SwapContexts = { "Hub", "Training" }` en §8.2 | §5 point 6 ; `alpha-config.md` l. 696 ; sources FON-HUB-001 et FON-NAV-003 A2 (l. 215 : changement autorisé en Training, réapparition au point de la zone Training) | Appliqué |
| Statut des 5 livrables | Les 5 portent « ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` » | Appliqué |
| Non touchés (R-02, R-06) | Blocs §3 et §4 et clés `Pvp.Arenas` inchangés | Conforme à la consigne |

### V2. Recalcul (b) : parade, appuis tenus 0,30 s, relâchés 0,02 s, pendant 3 s

Appuis aux instants 0 ; 0,32 ; 0,64 ; 0,96 ; 1,28 ; 1,60 ; 1,92 ; 2,24 ; 2,56 ; 2,88 s (10 appuis). Maintien de 0,30 s : la règle de maintien < 0,3 s ne s'applique jamais (t_g est reculé de la compensation, le maintien vaut au moins 0,30 s).

- Appuis 1 à 3 (0 ; 0,32 ; 0,64 s) : au plus 3 appuis dans la fenêtre, aucun verrou. Parade possible, ce qui est conforme à « > 3 appuis par seconde ».
- 4ᵉ appui (0,96 s) : fenêtre (−0,04 ; 0,96], 4 appuis → verrou = 0,96 + 1,0 = 1,96 s.
- 5ᵉ (1,28 s) : fenêtre (0,28 ; 1,28] = 0,32 ; 0,64 ; 0,96 ; 1,28 → 4 appuis → verrou = max(1,96 ; 2,28) = 2,28 s.
- 6ᵉ (1,60 s) → 2,60 ; 7ᵉ (1,92) → 2,92 ; 8ᵉ (2,24) → 3,24 ; 9ᵉ (2,56) → 3,56 ; 10ᵉ (2,88) → 3,88 s. À chaque fois, 4 appuis exactement dans la fenêtre (trois intervalles de 0,32 s = 0,96 s < 1,0 s ; il en faudrait cinq pour 1,28 s).
- Fenêtre de parade de l'appui n (n ≥ 4) : de t_g à t_g + 0,20 s, soit au plus jusqu'à t_n + 0,05 s (t_g reculé de 0,15 s au plus, arrivée t_n). Le verrou posé à cet appui vaut t_n + 1,0 s, donc couvre toute sa fenêtre. Marge : 0,80 s au minimum.
- Intervalle 1,96 s : le verrou du 4ᵉ appui expire à 1,96 s, mais les appuis 5 et suivants l'ont déjà repoussé à 2,28 s, puis plus loin : aucun trou.

Résultat : aucune fenêtre de parade ne se rouvre après le 4ᵉ appui. TA-CBT-004-4 est cohérent avec la règle écrite. **PASSÉ.** Sans comptage des appuis pendant le verrou, le 5ᵉ appui (1,28 s) verrait un verrou à 1,96 s déjà posé, mais l'impact à 1,96 s ou après serait paré : l'argument « Raison » d'AG-02 est exact.

### V3. Recalcul (c) : 5 M1 à 0,00 / 0,10 / 0,20 / 0,30 / 0,40 s, intervalle 0,30 s, buffer 0,2 s

Règles écrites : fenêtre du buffer = 0,15 à 0,35 s après le début du coup (§2.3) ; un seul appui mémorisé, un second est refusé ; refus avec points si l'intervalle depuis l'appui M1 précédent reçu est < 0,30 s.

| Appui | État au serveur | Décision | Intervalle depuis l'appui précédent | Points |
|---|---|---|---|---|
| 0,00 | `Neutre` | Accepté, coup 1 démarre à 0,00 s (récupération jusqu'à 0,35 s) | — | 0 |
| 0,10 | Démarrage (0,10 s après le début, avant la fenêtre 0,15) | Refusé | 0,10 s < 0,30 | +2 |
| 0,20 | Actif/récupération, 0,20 s après le début, dans la fenêtre, rien de mémorisé | Mémorisé, exécuté à 0,35 s (≥ 0,30 s après 0,00 : accepté) | 0,10 s, mais pas un refus | 0 |
| 0,30 | Un appui est déjà mémorisé | Refusé | 0,10 s (depuis l'appui de 0,20 s) | +2 |
| 0,40 | Coup 2 démarré à 0,35 s, 0,05 s après son début, avant sa fenêtre (0,50 s) | Refusé | 0,10 s (depuis l'appui de 0,30 s) | +2 |

Total : **2 coups démarrés (0,00 s et 0,35 s), 3 refus, 6 points.** Le résultat annoncé par AG-02 est exact. Je ne trouve pas de second résultat possible : l'appui mémorisé ne se fait pas remplacer (la règle dit explicitement « alors qu'un appui est déjà mémorisé, est refusé »), et le coup mémorisé démarre à la fin de la récupération (0,35 s). Si l'appui de 0,30 s remplaçait celui de 0,20 s, les instants de départ resteraient les mêmes (0,35 s) mais il n'y aurait que 2 refus et 4 points : la règle écrite exclut cette lecture. Le choix de l'appui de référence est sans effet sur ce cas (0,10 s dans les trois lectures). **PASSÉ.** Le cas est assez précis pour écrire le test de T-018 sans deviner.

### V4. Les deux lectures choisies par AG-02

| Lecture | Cohérence | Avis |
|---|---|---|
| Fenêtre glissante de 1,0 s, appui compris | Compatible avec RG-CBT-07 (conservée, additive) et CA-CBT-004-1 (« > 3 fois/s » : le 4ᵉ appui dans la seconde verrouille). Cohérent avec la consigne (« 4ᵉ appui à 0,96 s »), TA-CBT-004-4 et IC-11. Rien dans FON-CBT-001 ni FON-ADM-002 n'impose autre chose | Cohérente. Réserve : les bornes de la fenêtre (ouverte ou fermée à 1,0 s pile) ne sont pas écrites, voir V-01 |
| Appui de référence de l'intervalle M1 = précédent appui reçu | Compatible avec CdCF 10.4.1 et E1 (« cadence impossible » comptée dans le score), avec FON-ADM-002 (« intention refusée » = 2 points, valeur identique au code) et avec le buffer (« mise en mémoire de la prochaine entrée », une seule entrée). Mesurer depuis le début du dernier coup contredirait le buffer de 0,2 s | Cohérente. Elle restreint les points aux refus d'intervalle < 0,30 s (un refus d'état, par exemple en `Stun`, n'est pas chiffré en §3.1) : voir V-03 |

### V5. Nombres de R-04 contre le CdCF (10.0.3, v0.2)

Le tableau du CdCF a 12 lignes (Neutre ; Attaque démarrage/actif ; Attaque récupération ; Blocage ; Dash ; Stun ; Ragdoll ; Relevé ; Cinématique ; Emote ; Apparition ; Mort), 11 états distincts, 7 colonnes d'entrée (Bouger, M1/Lourd, Capacités, Bloquer, Dash, Ultime, Emote) plus `Touchable`. Le tableau de §2.1 a 9 lignes pour les 11 mêmes états. 12 × 8 = 96 et 12 × 7 = 84 : exacts. **PASSÉ.**

### V6. Code (lecture seule)

| Clé | Document | Code | Résultat |
|---|---|---|---|
| `Security.Points.IntentRefused` | 2 | `Config/Security.luau` l. 11 : 2 ; `Combat.luau` l. 253 : `m1_interval = "IntentRefused"` | Identique |
| `Fighters.Tech.AimWallMargin` | 1,5 | `Config/Fighters.luau` l. 417 : 1.5 (utilisé dans `Fighters/Runtime.luau` l. 631) | Identique |
| `Fighters.Tech.SwapContexts` | `{ "Hub", "Training" }` | `Config/Fighters.luau` l. 432 | Identique |

Les fichiers de code sont en cours de modification (état du dépôt au 21/12/2026) : à revérifier au contrôle de T-010.

### V7. Cas et anomalies

| Cas | Objet | Résultat |
|---|---|---|
| VR-01 | R-03 : définition, datation, verrou, portée, nettoyage, TA-CBT-004-4 | PASSÉ |
| VR-02 | Calcul (b) de la parade | PASSÉ |
| VR-03 | R-05 : `IntentRefused`, appui de référence, cas (c) | PASSÉ |
| VR-04 | Calcul (c) du M1 | PASSÉ |
| VR-05 | R-01 : clé et phrases en 3 endroits | PASSÉ |
| VR-06 | R-04 : §2.1, TA-ETAT-1, ordre des IC | PASSÉ |
| VR-07 | R-08 : §5 point 6 et `SwapContexts` | PASSÉ |
| VR-08 | Statut des 5 livrables | PASSÉ |
| VR-09 | Valeurs contre le code (3 clés) | PASSÉ |
| VR-10 | Suite Lune, `run.sh`, Studio | NON TESTÉ (hors consigne) |

Anomalies (aucune bloquante, critique ou majeure) :

| ID | Gravité | Constat | Action |
|---|---|---|---|
| V-01 | Mineur | IC-11 : la fenêtre « dans les 1,0 s qui le précèdent (lui compris) » ne dit pas si la borne de 1,0 s est incluse. Avec un espacement de 0,25 s, le 5ᵉ appui est à exactement 1,0 s du 1ᵉʳ : 4 ou 5 appuis selon la borne. Sans effet sur les séries (a) et (b) du CdCF (espacements 0,32 s ou moins de 0,2 s), mais un test limite de T-018 en dépend | AG-02 : écrire la borne (par exemple « de t − 1,0 s exclu à t inclus »), ou AG-00 la fixer dans la fiche T-018 |
| V-02 | Mineur | Appui M1 mémorisé : rien n'est écrit sur son sort si, à l'instant d'exécution (0,35 s), l'état n'est plus `Neutre`/`Recovery` (coup reçu, stun, dash). Non couvert par le cas (c), mais T-018 devra le coder | AG-00 : trancher (abandon silencieux conseillé) et l'écrire en §2.3 ou §3.1 |
| V-03 | Mineur (risque à signaler, pas un défaut de la règle écrite) | Un joueur légitime qui martèle M1 à 8 à 10 appuis par seconde reçoit environ 4 points par cycle de 0,35 s, soit plus de 10 points par seconde pour un retrait de 1 par seconde : expulsion à 100 points en une dizaine de secondes de martèlement. RG-ADM-05 impose au plus 50 points « en jeu normal » ; le martèlement est-il du jeu normal ? À arbitrer | AG-00 / AG-10, avec T-018 et la revue de FON-ADM-002 ; ne bloque pas T-006 |

Constat pour la fiche T-018 (hors T-006) : `T-018.md` l. 29 décrit encore le verrou comme « instant du 4ᵉ appui + 1,0 s », sans le max ni les appuis pendant le verrou, et l. 70 dit « 5 M1 en 0,5 s (un seul mémorisé) ». Elle est à aligner sur la règle précisée (alignement déjà prévu par AG-00).

Bilan : 9 cas passés, 0 échoué, 1 non testé (hors consigne) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 3 mineures (V-01 à V-03).

### V8. Avis

**Les réserves R-01, R-03, R-04, R-05 et R-08 peuvent être levées** : la consigne d'AG-00 est appliquée à la lettre, les deux calculs sont exacts, les nombres de R-04 sont corrects, les trois clés du code correspondent. Les mineures V-01 et V-02 sont à traiter avant ou avec T-018 (elles conditionnent des cas limites, pas les critères 2 et 3). R-02, R-06 et R-07 restent hors de cette vérification.

```
Agent : AG-09
Tâche : T-006 (réserves R-01, R-03, R-04, R-05, R-08 ; exigences FON-CBT-001, FON-CBT-004, FON-ADM-002, FON-NAV-003, FON-HUB-001)
Fichiers modifiés : docs/03-Suivi/rapports/T-006-controle-AG-09.md (section « Vérification des réserves du 21/12/2026 »), docs/03-Suivi/taches/T-006.md (historique seulement)
Tests exécutés et résultat : revue documentaire, 10 cas (VR-01 à VR-10) : 9 passés, 0 échoué, 1 NON TESTÉ (Lune, run.sh, Studio) ; 2 recalculs manuels exacts ; anomalies : 0 bloquante, critique ou majeure, 3 mineures
Preuves : docs/03-Suivi/rapports/T-006-controle-AG-09.md
Statut proposé : prêt pour validation (levée des réserves R-01, R-03, R-04, R-05, R-08)
Risques / points ouverts : V-01 (borne de la fenêtre), V-02 (sort de l'appui mémorisé), V-03 (faux positifs de suspicion en martèlement) ; fiche T-018 à aligner ; R-02, R-06, R-07 inchangées
Prochaine action : AG-00 lève les réserves et aligne T-018 ; AG-02 précise V-01 si AG-00 le souhaite
```

## Vérification de R-09 du 22/12/2026

Contrôleur : AG-09. Objet : report de V-01, V-02 et V-04 dans `docs/05-Design/` par AG-02 (rapport `T-006-R09-AG-02.md`). Méthode : relecture croisée contre `T-018.md` (qui fait foi) et la décision AG-00 du 22/12/2026 de `T-006.md`, `git diff -- docs/05-Design/`, recalcul à la main. Aucun test Lune (livrable documentaire ; `src/` et `tests/` en cours de modification par AG-04 pour T-011, rien lancé).

### W1. Cas

| ID | Cas | Résultat |
|---|---|---|
| VR9-01 | V-01 (§3.4 règle 4, puce « Fenêtre glissante ») : fenêtre ]t − 1,0 s ; t], p compte si t − p < `AntiSpamPressWindow`, appui courant compté, raison, exemples 3/s et 4 en moins de 1,0 s. Identique à V-01 de T-006 et au critère de T-018 (« retirer p si now − p ≥ fenêtre »). Aucune valeur changée | PASSÉ |
| VR9-02 | V-02 (§2.3, puce « Sort d'un appui mémorisé ») : exécution à la fin normale et si le M1 est acceptable ; abandon après le 4ᵉ coup ; liste d'interruptions complète (coup reçu, parade subie, saisie ou cinématique, dash, capacité ou ultime, mort, désactivation, début de round) ; abandon silencieux sans coup, refus ni point. Conforme à V-02 de T-006 et au point 1 de T-018 | PASSÉ |
| VR9-03 | V-04 (§2.3, puce « Fenêtre du buffer face au hit-stop » et §3.1 règle 1) : ouverture à fin nominale − `InputBuffer`, fermeture à la fin réelle ; fin nominale = début nominal + Startup + Active + Recovery ; début nominal (Neutre : réel ; mémorisé : fin nominale précédente) ; raison. Conforme à V-04 et à la « chronologie nominale » de T-018. Le 0,05 s renvoie à §3.5 règle 7 : exact | PASSÉ |
| VR9-04 | TA-CBT-001-5 contre T-018 critère 3. Recalcul : M1 à 0,16 s (≥ 0,15 s) mémorisé ; coup 2 à 0,35 s, fin nominale 0,70 s, fenêtre ouverte à 0,50 s ; M1 à 0,47 s avant la fenêtre, refusé ; intervalle 0,47 − 0,16 = 0,31 s ≥ 0,30 s donc `busy`, 0 point. Les quatre cas d'abandon (coup reçu non bloqué, dash, 4ᵉ coup, début de round) correspondent à ceux de T-018 (`Fighter.reset`) | PASSÉ |
| VR9-05 | TA-CBT-001-6 contre T-018 critère 4. Recalcul : coup 1 début 0,00, fin nominale 0,35, fin réelle 0,40 (hit-stop 0,05) ; M1 à 0,16 s mémorisé (≥ 0,15 s) ; coup 2 réel à 0,40 s, début nominal 0,35, fin nominale 0,70, fenêtre ouverte à 0,50 s ; M1 à 0,51 s mémorisé (intervalle 0,35 s depuis 0,16 s, aucun appui en attente) ; 3ᵉ coup à la fin réelle du 2ᵉ. Chiffres identiques à T-018 | PASSÉ |
| VR9-06 | TA-CBT-004-5 contre T-018 critère 6 (a) (b), appuis tenus 0,31 s. (a) appuis à 0,00 / 0,33 / 0,66 / 1,00 s : 1,00 − 0,00 = 1,0 non < 1,0, le 1ᵉʳ sort, 3 appuis, pas de verrou ; l'appui de 1,00 s est tenu et l'impact à 1,10 s tombe dans la fenêtre de parade (`Parry.Window` 0,20 s) : paré. (b) 0,99 − 0,00 = 0,99 < 1,0 : 4 appuis, verrou jusqu'à 1,99 s ; impact à 1,09 s bloqué (× 0,2), non paré. Garde relâchée avant chaque appui (0,31 s de maintien < 0,33 s d'espacement) : les 4 appuis sont bien des transitions Neutre → Blocage | PASSÉ |
| VR9-07 | `alpha-config.md` : `git diff --stat` 3 lignes (1 ligne modifiée, 1 ajoutée) ; seuls deux commentaires changent. Valeurs `InputBuffer = 0.2`, `AntiSpamMaxPresses = 3`, `AntiSpamPressWindow = 1.0` inchangées ; aucune autre ligne touchée | PASSÉ |
| VR9-08 | Références croisées : en-tête (R-09 traitée, rapport cité, R-02 et R-06 en réserve) ; §7 point 1 (historique des appuis de garde et appui M1 mémorisé effacés, conforme à `Fighter.reset` de T-018) ; §11.1 IC-11 (fenêtre ]t − 1,0 s ; t], V-01) ; §11.3 HYP-T006-02 (V-01, V-02, V-04 avec renvois §3.4 règle 4 et §2.3) ; §12 (TA-CBT-001-1 à 6, TA-CBT-004-1 à 5) ; CA-CBT-004-1 renvoie à TA-CBT-004-5. Tous cohérents entre eux | PASSÉ |
| VR9-09 | Fins de ligne : 0 CR dans `alpha-gameplay.md` et dans ce rapport | PASSÉ |
| VR9-10 | Suite Lune, `run.sh`, Studio | NON TESTÉ (hors consigne, T-011 en cours) |

Bilan : 9 cas passés, 0 échoué, 1 NON TESTÉ (hors consigne).

### W2. Anomalies

| ID | Gravité | Constat | Action |
|---|---|---|---|
| W-01 | Mineur | `alpha-config.md`, bloc `Parry` : la ligne ajoutée est insérée au milieu d'une phrase (« ... appuis faits pendant le verrou compris, / la fenêtre est ]t − 1,0 s ; t] (...), / ParryLockoutUntil = ... »). Lecture hachée, sans effet sur les valeurs | AG-02, au prochain passage : placer la ligne après la phrase |
| W-02 | Mineur | Le motif `busy` n'est défini que dans TA-CBT-001-5 ; ni §3.1 ni §2.3 ne le nomment (il vient du code et de T-018 point 6). Un lecteur de la spec ne sait pas ce qu'il désigne | AG-02 : une demi-phrase en §3.1 règle 1 (« refus sans point, motif `busy` ») |

Aucune anomalie bloquante, critique ni majeure.

### W3. Les 6 écarts d'AG-02 : réels ou non, avis pour AG-00

| # | Écart | Réel ? | Avis |
|---|---|---|---|
| 1 | TA-CBT-004-4 (maintien 0,30 s, relâchement 0,02 s) contre T-018 critère 5 (0,305 s et 0,015 s) | Réel. Même cycle de 0,32 s. 0,30 s pile frôle `AntiSpamMinHold = 0.3` (RG-CBT-07 : « moins de 0,3 s »), d'où le risque d'égalité en virgule flottante | Laisser la spec au chiffre rond du CdCF et noter dans T-018 que 0,305 / 0,015 est un réglage d'essai. Ne pas changer TA-CBT-004-4 |
| 2 | §3.1 règle 1 « pendant la récupération » alors que la fenêtre s'ouvre à 0,15 s, en phase active (0,10 à 0,20 s ; le code passe en `AttackActive` dès le démarrage) | Réel, préexistant | À corriger : « pendant le coup en cours (phase active ou récupération) ». Défaut de rédaction, sans effet sur les chiffres. Peut se faire avec R-02 |
| 3 | Règle 2 de §3.1 (`ChainWindow`) : fin nominale ou réelle ? | Réel. Le code utilise `lastRecoveryEnd`, soit la fin réelle (`Fighter.luau` l. 434). V-04 et T-018 ne tranchent pas | À trancher par AG-00 : lecture « fin réelle » conseillée, car c'est le code, et un coup mémorisé démarre toujours à la fin réelle, donc dans la fenêtre. À inscrire dans T-018 et en §3.1 règle 2 |
| 4 | CA-CBT-001-2 : protocole « 0,15 à 0,35 s après le début du coup précédent » avec hit-stop | Réel mais sans conséquence : par rapport au début réel (décalé de 0,05 s), l'intervalle reste dans la fenêtre. Cas limite : à 0,35 s sans impact, l'appui tombe sur la fin de récupération (limite non gênante, il démarre aussitôt) | Texte inchangé, d'accord. Le protocole vise le rythme optimal (idéalement 0,30 s), loin des bornes |
| 5 | Critères 6 (c) (d) (e) de T-018 sans TA dans la spec | Réel. (c) et (d) relèvent de la définition de l'appui (R-03, déjà écrite) ; (e) du reset, désormais en §7 point 1 | Acceptable. Si AG-00 veut une traçabilité complète, ajouter un TA-CBT-004-6 pour (c) (d) (e) ; ce n'est pas nécessaire pour lever R-09 |
| 6 | Mentions « le code actuel applique encore... » (§2.3, §3.1 règle 1, §3.4 règle 4, IC-11 « non appliquées ») | Réel et voulu : vrai tant que T-018 n'est pas livrée | À retirer après T-018 (action AG-02 à inscrire dans la clôture de T-018, avec le « connu en échec » de CA-CBT-004-1) |

### W4. Avis

**R-09 peut être levée** : V-01, V-02 et V-04 sont écrits fidèlement à T-018 et à la décision du 22/12/2026, sans valeur changée ; les trois nouveaux critères (TA-CBT-001-5, TA-CBT-001-6, TA-CBT-004-5) reprennent les scénarios chiffrés de T-018 et se recalculent exactement ; `alpha-config.md` n'a que des commentaires modifiés ; les références croisées sont cohérentes. Les mineures W-01 et W-02 et les écarts 2 et 3 sont à traiter avec R-02 (passage suivant d'AG-02), sans bloquer T-018. R-02 et R-06 restent hors de cette vérification.

```
Agent : AG-09
Tâche : T-006 (réserve R-09 ; exigences FON-CBT-001, FON-CBT-004, IC-11, HYP-T006-02)
Fichiers modifiés : docs/03-Suivi/rapports/T-006-controle-AG-09.md (section « Vérification de R-09 du 22/12/2026 »)
Tests exécutés et résultat : revue documentaire, 10 cas (VR9-01 à VR9-10) : 9 passés, 0 échoué, 1 NON TESTÉ (Lune, run.sh, Studio, hors consigne) ; recalculs manuels de TA-CBT-001-5, TA-CBT-001-6, TA-CBT-004-5 exacts ; anomalies : 0 bloquante, critique ou majeure, 2 mineures
Preuves : docs/03-Suivi/rapports/T-006-controle-AG-09.md
Statut proposé : prêt pour validation (levée de R-09)
Risques / points ouverts : W-01, W-02 ; écarts 2 et 3 (§3.1 règles 1 et 2) à trancher ; retrait des mentions « code actuel » après T-018 ; R-02 et R-06 inchangées
Prochaine action : AG-00 lève R-09 et tranche les écarts 2 et 3 ; AG-02 corrige W-01, W-02 avec R-02
```
