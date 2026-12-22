# T-006 — Corrections de la spécification après le contrôle AG-09 (AG-02)

| Champ | Valeur |
|---|---|
| Tâche | T-006 : spécification jouable de l'Alpha |
| Date | 20/12/2026 |
| Auteur | AG-02 |
| Source des corrections | `T-006-controle-AG-09.md` (verdict À CORRIGER : 0 bloquante, 0 critique, 4 majeures, 6 mineures) et `T-010-relecture-AG-02.md` (C-1 à C-5) |
| Références des valeurs | Code accepté de T-009 ; journal : I-1 à I-4 de T-009 (17/12), I-1 à I-7 de T-010 (18/12) |
| Fichiers modifiés | `docs/05-Design/alpha-gameplay.md`, `alpha-config.md`, `alpha-assets.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` |
| Non touché | Code, tests, configuration Luau, CdCF, journal, état du projet, autres fiches. C-4 revient à AG-00. |

Abréviations : GP = `alpha-gameplay.md`, CFG = `alpha-config.md`, AST = `alpha-assets.md`, RB = `rubber-brawler.md`, VS = `void-sorcerer.md`.

## 1. Anomalies majeures

| ID | Fichier et section | Ancienne valeur ou règle | Nouvelle valeur ou règle | Source |
|---|---|---|---|---|
| AN-01 | GP §2.3 (Buffer M1), §3.1 règle 1, CA-CBT-001-2, TA-CBT-001-3 | Intervalle minimal de 0,30 s appliqué à l'arrivée de l'appui, donc buffer effectif de 0,05 s ; TA-CBT-001-3 : « 2 M1 à 0,2 s : le second est refusé » | L'intervalle de 0,30 s s'applique à l'**exécution**. Un appui 0,15 à 0,35 s après le début du coup est mémorisé et exécuté à 0,35 s. TA-CBT-001-3 en trois cas : 0,2 s mémorisé, 0,10 s refusé avec suspicion, 5 M1 en 0,5 s. Protocole de CA-CBT-001-2 précisé. **[HYP-T006-02(a)]** | CdCF 10.4.1 (buffer 0,2 s) ; AN-01 ; `Fighter.tryM1` l. 464-487 (le code applique encore l'ancienne règle : AG-04 doit l'adapter après décision d'AG-00) |
| AN-02 | RB §2.2 (Dégâts), CA-CHR-002-1, TA-CHR-002-2, RB-C2 ; CFG §3 (commentaire `DamagePerTick`) | Total attendu 6,0 (4 × 0,25 + 4 × 1,25) ; Rafale = 10 | **6,4** (4 × 0,3 + 4 × 1,3). Rafale non bloquée = **10,4** après arrondi à 0,1 par application ; CA-CHR-002-1 : écart de + 4 %, dans la tolérance de 5 % | `Damage.round`, GP §3.7 ; `tests/FighterKits.spec.luau` l. 381-383 |
| AN-03 | GP §3.4 règle 4, CA-CBT-004-1, §11.1 (IC-11 nouvelle), §11.3 ; CFG §1 (`Parry`) | Aucune règle contre les appuis longs (maintien 0,30 s, relâche 0,02 s) | Trou signalé comme IC-11. Proposition : plus de 3 appuis de garde en 1,0 s verrouille la parade 1,0 s (`AntiSpamMaxPresses = 3`, `AntiSpamPressWindow = 1.0`). Protocole : ajout de la série « maintien 0,30 s », en échec connu tant que la décision n'est pas prise. **Non appliqué au code. [HYP-T006-02(b)]** | AN-03 ; CdCF CA-CBT-004-1 et RG-CBT-07 |
| AN-04 | CFG §8 (nouvelle section), §7 | 6 groupes de valeurs du code absents du document | Section 8 : `Guard.FrontCenterRadius` 1 ; `Guard.PushbackDuration` 0,1 s ; `Fighters.ChangeCooldown` 5 s ; `GrabRangeTolerance` 4 ; `ZoneStunDuration` 0,25 s (et `ZoneStunRefresh` 0,2 s) ; clés `Combat.Tech.*` de I-4 (`HurtboxBodyRadius` 1, `KnockbackLaunchFactor` 2, `DummyResetDelay` 3 s, `CharacterPartWait` 5 s, `ParryFlashReducedLifetime` 0,05 s, `BindPriority`, etc.) ; `Fighters.Tech.AbilityHurtboxMargin` 0 et `VerticalTolerance` 6 ; `Combat.LockOn.*`. GP §3.3, §3.6 et §5 citent maintenant ces clés | `Config/Combat.luau`, `Dash.luau`, `Fighters.luau` ; I-4 de T-009 (17/12, défauts réversibles) ; AN-04 |

## 2. Anomalies mineures

| ID | Fichier et section | Ancien | Nouveau | Source |
|---|---|---|---|---|
| AN-05 | GP §2.3 et §11.1 IC-08 ; CFG §1 (`Abilities`) | IC-08 ne couvrait que le dash ; pas de clé | IC-08 étendue aux capacités et à l'ultime (rien n'est accepté pendant la récupération d'une lourde ou d'une capacité), clé proposée `Combat.Abilities.RecoveryCancelableFrom = { "M1" }` (non appliquée). **[HYP-T006-04]** | CdCF 10.0.3 ; `Fighter.canAct` |
| AN-06 | AST (en-tête, §1 à §4) ; CFG §0 ; GP §0, §2.1, §3.8, §5 ; RB, VS | Casse `UB_VFX_`, `UB_SFX_`, `UB_Tex_` ; `UB_UI_MvpBanner_Default` ; `UB_Icon_<Nom><Capacité>_Default` ; « P-02 à trancher » ; fal.ai ; fichiers `Match1v1.lua`, `MVP.lua`, `Fighters/<Id>.lua` ; I-1, I-2, I-3 de T-009 absents | `UB_Vfx_`, `UB_Sfx_`, `UB_Texture_` ; `UB_UI_Banner_Mvp` ; `UB_Icon_<Combattant>_Ability1..4` et `_Ultimate` ; `UB_UI_Portrait_<Combattant>` ; P-02 tranché (15/12) ; fal.ai abandonné (16/12). CFG §0 : tableau de correspondance (`Pvp.luau`, `Mvp.luau`, `Fighters.luau`, `SkipAvailableAfter` devenu `SkipAfter`, 6ᵉ état d'anneau `Soon`). GP : I-1 (relevé obligatoire puis 1,0 s d'invulnérabilité), I-2 (état `Cinématique` depuis tout état touchable, ragdoll direct), I-3 (numéro de coup resynchronisé) | Journal 15, 16 et 17/12 ; `assets/manifest.json` |
| AN-07 | Hors périmètre (code `Combat.Fx`, `CombatFx`) | — | Non modifié ; cause racine (casse des ids) corrigée dans les documents. Le journal du 18/12 note que `Combat.Fx` a été normalisé par AG-00 | Rapport AG-09 AN-07 |
| AN-08 | GP §3.6 (règles 2 et 5), §2.3 ; CFG §0 ; RB TA-CHR-002-4 ; VS TA-CHR-003-1 | Convention d'angle non écrite ; tolérance verticale absente ; contact du projectile non défini ; « 12 états × 8 entrées » | `AngleDeg` = ouverture **totale** (demi-angle 0,5 × valeur) ; point de test à 40° ajouté (manqué si 70° total) ; tolérance verticale 6 studs ; contact du projectile = centre de la cible à ≤ 2 studs de la trajectoire ; TA-ETAT-1 précisé (12 états du CdCF, `Touchable` n'est pas une entrée) | `Shapes.luau` l. 63-64 ; `Runtime.luau` l. 653 ; `Fighters.Tech.VerticalTolerance` |
| AN-09 | GP : CA-ULT-001-3, CA-PVP-001-1, CA-CBT-001-2 | Protocoles incomplets, marge nulle | CA-ULT-001-3 : 200 ms = aller simple, marge nulle du Rubber Brawler écrite, option d'activation à 0,7 s proposée **[HYP-T006-03]**. CA-PVP-001-1 : protocole sur 20 traversées par le diamètre. CA-CBT-001-2 : « rythme optimal » défini, 20 combos | AN-09 ; RG-ULT-01 |
| AN-10 | GP §3.4 règle 6, §3.8, §11.2 (P-08 à P-10) | Points non spécifiés ou non signalés | Parade à plusieurs cibles : cible par cible (P-08, proposé). Ultime au sol et `CanCastInAir = false` du Void Sorcerer : listés (P-09). Match nul 1-0 puis 4 égalités : P-10. `Cinématique` hors du temps bloqué : noté sous CA-CBT-008-1 | AN-10 |

## 3. Corrections de la relecture de T-010

| ID | Fichier et section | Ancien | Nouveau | Source |
|---|---|---|---|---|
| C-1 | GP §3.6 règle 2 ; CFG §0 et §8.1 | Mesure de portée non précisée | Portées de capacité mesurées au centre de la cible, bord inclus ; M1 : corps + marge ; `Fighters.Tech.AbilityHurtboxMargin = 0` ; TA-CHR-002-1 sans assertion sur le bord | I-1 de T-010 (18/12) |
| C-2 | VS §5, VS-C1 | « Libération » à 3,0 ± 0,05 s | Temps bloqué ≤ 3,05 s dans tous les cas ; libération seulement si le 1ᵉʳ M1 démarre au plus tôt vers 0,36 s après l'Orbe ; deux tests (lancement immédiat, marche de 7 studs) | I-2 de T-010 ; CA-CBT-008-1 |
| C-3 | RB §2.4 (Point d'arrivée) | « Dernier point libre » | Le point libre garde la demi-largeur du corps (`Combat.Tech.HurtboxBodyRadius` = 1 stud) | I-3 de T-010 |
| C-4 | Non traitée | — | **Revient à AG-00** (RG-CHR-03, CdCF). GP §5 point 6 cite seulement le garde-fou I-6 déjà retenu le 18/12 | Consigne |
| C-5 | AST, RB, VS | `UB_VFX_`, `UB_SFX_` | `UB_Vfx_`, `UB_Sfx_` (remplacement global dans les 3 fichiers) | Manifeste ; journal du 16/12 |

## 4. Hypothèses nouvelles à trancher (aucune tranchée ici)

| ID | Objet | Décideur |
|---|---|---|
| HYP-T006-02 | (a) intervalle M1 appliqué à l'exécution (AN-01) ; (b) anti-spam de parade par nombre d'appuis (AN-03) | AG-00 ; puis AG-04 pour le code (`tryM1`, parade) |
| HYP-T006-03 | Activation du Poing Colosse à 0,7 s (AN-09) : modifie une valeur de FON-CHR-002 | AG-00 ou propriétaire |
| HYP-T006-04 | Annulation de récupération limitée à un M1 pour dash, capacités et ultime (AN-05) | AG-00 |
| P-08, P-09, P-10 | Parade multi-cibles, règles `[EQ-proposé]` non signalées, match nul 1-0 | AG-00 |

## 5. Vérifications faites

- Relecture des cinq fichiers après modification : aucune correction appliquée deux fois ; plus aucune occurrence de `UB_VFX_`, `UB_SFX_` ni `UB_Tex_` dans `docs/05-Design/` hors historique de ce rapport.
- Aucun test exécuté (documentation seulement). `tools/check/run.sh` et la suite Lune non lancés.
- Aucune valeur d'équilibrage du code n'est changée ; les propositions non appliquées sont marquées comme telles dans CFG.

## 6. Recontrôle proposé

Recontrôle AG-09 sur : TA-CBT-001-3 (trois cas), TA-CHR-002-2 (6,4), CA-CHR-002-1, CFG §8 contre les Config du code, protocoles AN-09, correspondance des identifiants d'assets avec le manifeste. Les cas AN-01 et AN-03 resteront en échec côté code tant qu'AG-00 n'a pas tranché HYP-T006-02 et qu'AG-04 n'a pas adapté le code.

```
Agent : AG-02
Tâche : T-006 (exigences : FON-CBT-001 à 008, 010, FON-DSH-001 à 004, FON-CHR-001 à 003, FON-ULT-001, FON-PVP-001 à 006, FON-MVP-001, 002)
Fichiers modifiés : docs/05-Design/alpha-gameplay.md, alpha-config.md, alpha-assets.md, fighters/rubber-brawler.md, fighters/void-sorcerer.md ; docs/03-Suivi/rapports/T-006-corrections-AG-02.md (créé) ; docs/03-Suivi/taches/T-006.md (historique)
Tests exécutés et résultat : aucun (relecture documentaire)
Preuves : docs/03-Suivi/rapports/T-006-corrections-AG-02.md
Statut proposé : prêt pour validation (recontrôle AG-09 requis)
Risques / points ouverts : HYP-T006-02 à 04 ; P-08 à P-10 ; AN-01 et AN-03 non alignés côté code ; AN-07 hors périmètre ; C-4 pour AG-00
Prochaine action : AG-00 tranche HYP-T006-02 à 04 et C-4 ; AG-04 adapte tryM1 et la parade ; AG-09 recontrôle
```
