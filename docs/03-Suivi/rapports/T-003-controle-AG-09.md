# T-003 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-003 « Registre des risques » (`docs/03-Suivi/taches/T-003.md`) |
| Livrable contrôlé | `docs/03-Suivi/rapports/etape-0-registre-risques.md`, **v0.2** (AG-01, 14/12/2026), 286 lignes |
| Exigences | RSK-01 à RSK-15 (CdCF section 20) ; CTR-* de la section 19 ; ENF-SEC-001 à 004 ; ENF-PERF-004 ; OBJ-06, OBJ-07 |
| Contrôleur | AG-09 (pas auteur du livrable) |
| Date | 14/12/2026 |
| Références lues | `docs/01-CdCF/` (dont `10-enf-acceptation-contraintes-risques.md` §20, `11-roadmap-glossaire-decisions.md` annexe A) ; `etape-0-inventaire-audit.md` (T-001) ; `etape-0-perimetre-v1-v2-v3.md` (T-002, **révision r2**) ; `etape-0-hypotheses-capacite.md` (T-004) ; `docs/02-Agents/01-etapes.md` |
| Fichiers modifiés | ce rapport uniquement (livrable, fiche et CdCF non modifiés) |

Note de périmètre : le livrable T-002 est passé en r2 (corrections AN-01 à AN-04, ajout d'A-18) pendant ce contrôle. Les écarts entre le registre et T-002 qui viennent **uniquement** de cette révision sont signalés pour information (OBS-01) et ne sont pas comptés comme anomalies de T-003.

---

## 1. Plan de test

| Cas | Objet | Exigence ou critère | Méthode |
|---|---|---|---|
| CT-01 | RSK-01 à 15 identiques au CdCF (libellé, P, I, criticité, prévention, secours) | Critère 1 ; RSK-01 à RSK-15 | Script Python : comparaison champ à champ des 7 premières colonnes de §1.1 avec la section 20 du CdCF |
| CT-02 | Criticité = P × I pour les 42 risques ; mise en gras cohérente avec l'échelle (≥ 6) | Critère 1 ; échelle §20 | Script : recalcul P × I |
| CT-03 | Champs requis : propriétaire (agent), prévention, secours, étape, déclencheur | Critère 2 | Script : tables §1.2 (15 lignes) et §2.2 (27 lignes), aucun champ vide, un ID `AG-xx` par propriétaire |
| CT-04 | Recompte des risques de criticité ≥ 6 et liste à part | Critère 5 | Script : ensemble des criticités ≥ 6 comparé à la table §3 |
| CT-05 | Source de chaque nouveau risque (RSK-16 à 42) | Critère 4 | Lecture de la colonne « Source » (27 lignes) |
| CT-06 | Réalité des sources citées : la référence existe et dit ce que le registre affirme | Critère 4 | Lecture des sections citées de T-001, T-002 et T-004 ; échantillon demandé ≥ 10 |
| CT-07 | Calcul DataStore de RSK-24 cohérent avec T-004 §4.1-4.2 | Critère 3 ; CTR-PLT-03, OBJ-06 | Recalcul manuel |
| CT-08 | Couverture : multi-instances et quotas de services partagés | Critère 3 ; critère de passage étape 0 | Lecture §2.1 et §4.1 |
| CT-09 | Aucune décision, option ou `[HYP]` tranchée | Règle commune 1 (`[HYP]`) | Recherche des formulations décisionnelles ; relecture §2.2, §3, §5 |
| CT-10 | Existence des IDs CdCF cités | Test de la fiche (« vérification des liens d'IDs ») | Script : extraction de tous les IDs `FON/RG/ENF/CTR/CA/TS/OBJ/DV/D/SM/TRV/ACT/MOB/PC-*` et recherche dans `docs/01-CdCF/*.md` ; bornes des plages vérifiées par `grep` |
| CT-11 | Cohérence interne de la table §4.2 (contrainte → risques) avec les colonnes « Liens » | Inclus de la fiche (« lien de chaque risque vers les CTR-* ») | Script : recoupement dans les deux sens, plages « X à Y » développées |

---

## 2. Résultat par critère de la fiche

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | 15 / 15 risques du CdCF repris, P, I et criticité identiques ou écart justifié | **SATISFAIT** | CT-01 : 15 / 15 lignes `IDENTIQUE` (libellé, P, I, criticité, prévention, secours). Aucun écart de cotation proposé (§2.3). CT-02 : P × I exact pour les 15 |
| 2 | Chaque risque a un agent propriétaire, une prévention, un secours et une étape | **SATISFAIT** | CT-03 : §1.2 = 15 lignes, §2.2 = 27 lignes, 0 champ vide ; 42 / 42 propriétaires sont des agents `AG-xx` |
| 3 | Au moins un risque multi-instances et un risque de quotas de services partagés évalués | **SATISFAIT** | CT-08 : multi-instances RSK-22, RSK-23, RSK-26 (et RSK-25, 34, 35) ; quotas RSK-24 (DataStore), RSK-36 (MemoryStore, Messaging), RSK-37 (Teleport, Marketplace). CT-07 : calcul de RSK-24 conforme à T-004 |
| 4 | Chaque nouveau risque cite sa source (T-001, T-002 ou T-004) | **SATISFAIT** (2 remarques d'information, OBS-02 et OBS-03) | CT-05 : 27 / 27 lignes ont une source T-001, T-002 ou T-004. CT-06 : **27 / 27** sources vérifiées (au-delà de l'échantillon de 10 demandé), toutes réelles et fidèles |
| 5 | Risques de criticité ≥ 6 listés à part | **SATISFAIT** | CT-04 : 21 risques ≥ 6 calculés = 21 lignes de §3, mêmes IDs et mêmes criticités (2 × 9, 19 × 6) ; 8 du CdCF + 13 nouveaux, comme annoncé |

Contrôles complémentaires demandés par AG-00 :

| Contrôle | Résultat | Preuve |
|---|---|---|
| Aucune décision ou `[HYP]` tranchée | **SATISFAIT** (1 remarque, OBS-04) | CT-09 |
| IDs CdCF cités existants | **SATISFAIT** | CT-10 : 117 IDs distincts, 0 absent ; 9 IDs abrégés (CHR-004, PVP-007, …) existent sous `FON-` |
| Cohérence de la table §4.2 | **1 anomalie mineure** (AN-01) | CT-11 |

---

## 3. Détail des preuves

### 3.1 CT-01 et CT-02 — Recoupement avec la section 20 et P × I

Sortie du script (extrait) :

```
RSK-01 IDENTIQUE … RSK-15 IDENTIQUE          (15 / 15)
RSK-01 2 3 6 OK … RSK-42 2 1 2 OK            (42 / 42, aucune ERREUR)
42 risques ; 21 >=6 : RSK-01, 02, 03, 04, 07, 11, 12, 14, 16, 20, 21, 22, 23, 25, 26, 27, 28, 29, 35, 38, 39
```

La mise en gras des criticités correspond exactement aux valeurs ≥ 6 (aucune incohérence). Les cotations proposées pour RSK-16 à 42 sont présentées comme des propositions non mesurées (§0, §6) : AG-09 ne juge pas leur valeur, seulement leur arithmétique.

### 3.2 CT-03 et CT-04 — Champs et liste à part

- §1.2 : 15 lignes × 5 colonnes, aucune vide. §2.2 : 27 lignes × 7 colonnes, aucune vide.
- §3 : 21 lignes ; ensemble identique à celui calculé ; bilan « 21 risques élevés (8 du CdCF, 13 nouveaux) » exact.

### 3.3 CT-06 — Sources des nouveaux risques (27 / 27 vérifiées)

| Risque | Référence citée | Vérification |
|---|---|---|
| RSK-16 | E-03 | `inventaire` l. 147 : aucun dépôt distant, « point central unique non maîtrisé » — conforme |
| RSK-17 | E-04 | l. 148 : `agents-ia` non fusionnée, fiches non suivies — conforme |
| RSK-18 | E-07, E-08 | l. 151-152 : deux CdCF, guide PDF non versionné — conforme |
| RSK-19 | E-06 ; T-002 §7 | l. 150 « À valider » ; T-002 §7 A-01 à A-17 (r2 : A-18 ajouté, voir OBS-01) — conforme |
| RSK-20 | E-01, E-02, E-15, E-16 | l. 145-146, 159-160 — conforme |
| RSK-21 | E-05 | l. 149 et §4 (l. 121-123 : conventions, profil, 18.1, D-11) — conforme |
| RSK-22 | E-13 ; T-004 §1, 2, 4, 8, DP-1 ; T-002 A-14 | T-004 C-1, formule §2.1, scénarios 100 / 1 000 / 10 000 et 5 à 667 instances (§4.2), « jamais démontrée, seulement calculée » (§2.2), DP-1 ; A-14 « Illimitée » (CdCF 10.9.1 l. 10 confirmé) — conforme |
| RSK-23 | E-14 ; T-002 §8, H-09, A-15 ; T-004 §5, DP-4 | T-002 §8.3 options A et B, charge B « non estimée » s'ajoutant aux 1 150 h ; H-09 sans D-NN ; A-15 (ENF-EVO-004, FON-PVP-014) ; T-004 §5 lecture des critères de l'étape 8 et DP-4 — conforme |
| RSK-24 | T-001 §3 ; T-004 §3, 4.1, 4.2, H-04 à H-06 | voir CT-07 — conforme |
| RSK-25 | T-004 §3, 5, 6, H-01, H-02, H-07, H-08, DP-2 | « Max Players » non relevé (§3), 4 arènes et attente aux disques (§5, H-07), SM-4 et ENF-PERF-004 (H-01) — conforme |
| RSK-26 | T-004 §4.2, §5 | §4.2 « Risque principal » du scénario A = instances peu remplies ; §5 files locales, FFA ≥ 3, 2v2 = 4 — conforme |
| RSK-27 | E-12, §5 ; T-004 H-09, H-15 | machine d'audit ≈ 7,3 Gio (annexe A.5 : 7 870 144 512 o), GPU intégré ; H-09 (MOB-A, D-08), H-15 (≈ 8 Go) — conforme |
| RSK-28 | E-11, §5 ; T-002 A-04, §9 ; T-004 §2.2, §8 | D-09 conditionne pass Alpha (A-04), option B (§9), Analytics (§2.2), DP-5 (§8) — conforme |
| RSK-29 | T-001 §7 ; T-002 §9 ; T-004 §8 | D-xx, H-05 à H-09 sans D-NN, DP-1 à DP-6 — conforme |
| RSK-30 | E-09 | l. 153 — conforme |
| RSK-31 | E-10 | l. 154 — conforme |
| RSK-32 | T-001 §7, D-10 | la référence existe (l. 172), mais T-001 n'y développe pas le contenu (voir OBS-03) |
| RSK-33 | fiche T-001 (« Email envoyé ») ; `journal-decisions.md` | `taches/T-001.md` l. 13 « E1 … BLOQUÉ » — conforme (voir OBS-02) |
| RSK-34 | T-004 C-6, recommandation 3, DP-3 | §1 C-6 (S11 contre S19), §7.3, §8 DP-3 ; roadmap 21.2 l. 24 (SM-1 à SM-4 en S19) et D-03 « Mesure en S11 » confirmés dans le CdCF — conforme |
| RSK-35 | T-004 H-15, DP-5, §6 ; E-12, A.5 | conforme |
| RSK-36 | T-004 §4.2, §5, H-12, H-13, recommandation 5 | ≈ 50 % d'une partition de ≈ 30 000 unités/min ; 250 000 réceptions contre 100 400 ; interprétation H-13 à vérifier — conforme |
| RSK-37 | T-004 §3, H-10, H-14 | pas de quota Teleport ni Marketplace, `Flooded`, `ReserveServer` déprécié, 5-15 s, volume Marketplace négligeable — conforme |
| RSK-38 | T-002 A-03 à A-08, §6 | contenu fidèle à A-03, A-04, A-06, A-07 ; A-05 et A-08 résumés en « contenu implicite non écrit » (A-05 porte plus précisément sur la parade et les combos aériens), acceptable — conforme |
| RSK-39 | T-002 A-09, A-10 | A-09 conforme. A-10 : le registre écrit « maîtrise pour SKN-002 », formulation de la r1 ; la r2 précise une dépendance partielle (voir OBS-01) |
| RSK-40 | T-002 A-11, A-17, H-04 (T-002) | Must en « V1.1 », 948 + 202 = 1 150 h contre 850 h, H-04 = D-07 — conforme |
| RSK-41 | T-002 A-01, A-02, A-13, A-16 | conforme |
| RSK-42 | T-002 §9 ; T-004 §6 | H-04 = D-07 (T-002) contre H-04 = consommation DataStore (T-004) : collision réelle — conforme |

### 3.4 CT-07 — Calcul DataStore de RSK-24

| Valeur du registre | T-004 | Recalcul AG-09 | Verdict |
|---|---|---|---|
| ≈ 0,67 écriture / joueur / min | §4.1 : 0,5 + 1/12 + 1/12 | 0,5 + 0,083 + 0,083 = 0,667 | conforme |
| ≈ 0,58 lecture / joueur / min | §4.1 : 0,5 + 1/12 | 0,583 | conforme |
| ≈ 13 écritures/min pour une instance de 20, contre 860 (≈ 1,6 %) | §4.2 | 0,667 × 20 = 13,3 ; 60 + 40 × 20 = 860 ; 13,3 / 860 = 1,55 % | conforme |
| ≈ 3 % du budget d'expérience pour A, B et C | §4.2 : 2,9 / 3,3 / 3,3 % | 67 / 2 300 = 2,9 % ; 670 / 20 300 = 3,3 % ; 6 700 / 200 300 = 3,3 % | conforme |
| Marge calculée ≈ × 30 | §4.2 lecture 1 | 20 / 0,67 ≈ 30 | conforme |
| Fermeture : 20 sauvegardes pour une file de 30 ; marge faible au-delà de 30 | §4.2 et recommandation 2, H-06 | — | conforme |
| `UpdateAsync` = lecture + écriture ; journal d'administration non compté | §3 et §4.1 | — | conforme |
| Historique : la v0.1 (≈ 10 écritures/min, autosave seule) omettait arrivée et départ | — | 0,5 × 20 = 10 | correction justifiée |

Le registre précise que ce calcul n'a pas valeur de preuve (§6) et le marque « non mesuré » : conforme à la règle commune 2.

### 3.5 CT-08 — Couverture

Le critère de passage de l'étape 0 (« risques identifiés », `01-etapes.md` l. 7) et la fiche (« Inclus ») sont couverts par la table §4.1 : quotas DataStore, services sans quota publié, multi-instances, capacité par instance, documents absents, outillage, hypothèses, périmètre, PI, règles Roblox. Chaque catégorie de la fiche a au moins un risque.

### 3.6 CT-09 — Aucune décision tranchée

- La recherche de « retenu », « décidé », « choisi », « tranché » ne renvoie que des formulations négatives ou conditionnelles (« non tranché », « aucune n'est choisie », « si l'option C est retenue »).
- D-03, D-05, D-06, D-07, D-08, D-09, D-10, D-11, DP-1 à DP-6, options A/B, A-xx et H-05 à H-09 (T-002) sont listés comme ouverts en §5, avec « à trancher par le propriétaire ».
- Les marquages `[HYP]` de §5 sont corrects : D-03 (10.9.1 l. 14), D-05 (RG-SHP-04), D-09 (CTR-PLT-04), OBJ-03 à 05.
- La recommandation de T-004 (S11) est rapportée comme « proposition non décidée » (RSK-34). Voir OBS-04 pour RSK-25.

### 3.7 CT-10 — IDs CdCF

```
117 IDs distincts cités ; 0 absents du CdCF
abrégés : CHR-004, HUB-005, MVP-003, MVP-004, PRG-006, PRG-008, PVP-007, PVP-008, SKN-002 → tous présents sous FON-
```

Bornes des plages vérifiées : CTR-PI-05, TS-SEC-05, ENF-PERF-006, D-13, CTR-ROB-03, CTR-PLT-04, CTR-EQP-03, ENF-SEC-004, OBJ-05 existent ; TS-SEC-06 et D-14 n'existent pas (les plages ne débordent donc pas). Sections citées présentes : 3.1, 6.2, 9.5, 10.9.1, 17.1, 18.1, 21.2, 21.5.

### 3.8 CT-11 — Table §4.2

Recoupement dans les deux sens (plages développées) : 23 lignes sur 24 cohérentes. Seul écart : ENF-PERF-004 (voir AN-01).

---

## 4. Anomalies et observations

| ID | Gravité | Constat | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | mineur | La table §4.2 omet RSK-27 sur la ligne ENF-PERF-004 | Ligne ENF-PERF-004 : RSK-22, RSK-25, **RSK-27**, RSK-34, RSK-35, puisque RSK-27 cite « ENF-PERF-001 à 006 » (§2.1 l. 94) | RSK-22, RSK-25, RSK-34, RSK-35 (l. 236) | Script CT-11 : `ENF-PERF-004 … liens non listés en 4.2: ['RSK-27']` |
| OBS-01 | information (vient de la r2 de T-002, pas une anomalie de T-003) | Le registre cite l'état r1 de T-002 : « 17 ambiguïtés (A-01 à A-17) » (RSK-19, §0, §2.2 RSK-19) ; RSK-39 décrit SKN-002 comme dépendant de la maîtrise | Après la r2 : A-01 à A-18 (A-18 = dépendances différentes entre le 9.3 et les fiches PVP-004 et MVP-002, qui touche le contenu de l'Alpha, donc RSK-38) ; A-10 précise que la dépendance SKN-002 → PRG-003 n'est que partielle (voie « 500 Éclats ») | — | `etape-0-perimetre-v1-v2-v3.md` l. 11, 361, 369. Le registre §6 prévoit déjà de répercuter les corrections de T-002 |
| OBS-02 | information | RSK-33 a pour source la fiche T-001 et le journal des décisions, pas le rapport d'audit | — | Source réelle et vérifiée ; elle cite bien T-001, donc le critère 4 est respecté | `taches/T-001.md` l. 13 |
| OBS-03 | information | Le contenu de RSK-32 (objets aléatoires payants, publicité, questionnaire de maturité, DevEx) vient du CdCF (CTR-ROB-01, CTR-ROB-02, D-10, TRV-05) ; T-001 §7 ne fait que signaler D-10 « hors T-001 » | Source exacte du contenu indiquée | Source citée réelle mais peu détaillée ; les IDs CdCF sont bien en colonne « Liens » | `inventaire` l. 172 ; CdCF `10-enf` l. 157-158 |
| OBS-04 | information | La prévention de RSK-25 écrit « Garder `N_inst = 20` sans l'augmenter avant mesure (DP-2) », ce qui reprend la proposition de T-004 (recommandation 2) sans la qualifier de proposition | Mention « proposition, DP-2 non tranché » | DP-2 est bien listé comme ouvert en §5 et en §3 (« action attendue ») : ce n'est pas une décision, seulement une formulation à préciser | Registre l. 124, 182, 256 |

Bugs ouverts : bloquant 0, critique 0, majeur 0, **mineur 1** (AN-01), information 4 (OBS-01 à OBS-04).

---

## 5. Synthèse et verdict proposé

| Cas | Résultat |
|---|---|
| CT-01 à CT-10 | passés (10) |
| CT-11 | passé avec 1 anomalie mineure (AN-01) |
| Non exécutés | 0 |

Limites du contrôle :

- La **valeur** des cotations P et I de RSK-16 à 42 n'est pas jugée : ce sont des propositions d'AG-01, non mesurées, que le registre présente comme telles. Leur relecture par AG-03 et AG-12, prévue par la fiche, **n'a pas eu lieu** (registre §6).
- Les quotas Roblox n'ont pas été revérifiés en ligne : le contrôle porte sur la fidélité du registre à T-001 et T-004.
- Les rapports T-002 et T-004 ont leur propre contrôle (`T-002-controle-AG-09.md`, `T-004-controle-AG-09.md`) ; une correction ultérieure de T-004 devra elle aussi être reportée dans le registre.

**Verdict proposé à AG-00 : prêt pour validation.** Les 5 critères mesurables sont satisfaits, avec preuves. AN-01 (mineur) et OBS-01 (mise à jour suite à la r2 de T-002) peuvent être corrigés par AG-01 dans une v0.3, sans nouveau contrôle complet : il suffit de relire la ligne ENF-PERF-004 de §4.2, RSK-19, RSK-38 et RSK-39. AG-00 peut aussi les accepter en l'état en le traçant au journal. La relecture des cotations par AG-03 et AG-12 reste un point ouvert de la fiche, qui n'est pas un critère mesurable.

---

## 6. Recontrôle du 14/12/2026 (registre v0.3)

Périmètre demandé par AG-00 : AN-01, OBS-01, OBS-04, report de T-004 r2 (RSK-24, RSK-36, RSK-37), nouveau RSK-43, relance du script de cohérence (CT-01 à CT-04, CT-10, CT-11) sur 43 risques, absence de décision tranchée. Livrable : `etape-0-registre-risques.md` v0.3, 292 lignes (historique l. 19). Sources : `etape-0-perimetre-v1-v2-v3.md` r2 et `etape-0-hypotheses-capacite.md` r2 ; `T-004-controle-AG-09.md` §7.2 (référence `MarketplaceService.md` déjà vérifiée par AG-09).

### 6.1 Points corrigés

| Point | Correction v0.3 | Vérification AG-09 | Résultat |
|---|---|---|---|
| AN-01 (mineur) | §4.2, ligne ENF-PERF-004 : RSK-22, RSK-25, **RSK-27**, RSK-34, RSK-35 (l. 242) | Script CT-11 : 0 écart sur les 24 lignes de §4.2, dans les deux sens | **CORRIGÉ** |
| OBS-01 | RSK-19 : « 18 ambiguïtés de T-002 r2 (A-01 à A-18) » (l. 87, 120) ; §0 : A-01 à A-18 (l. 29) ; RSK-38 : A-18 ajouté dans la description, la prévention, le déclencheur, §3 et §5 (l. 106, 139, 193, 266) ; RSK-39 : dépendance de SKN-002 « partielle », voie « 500 Éclats » (PRG-008, Must) (l. 107) | Conforme à T-002 r2 : A-18 (l. 369, dépendances différentes entre le 9.3 et les fiches PVP-004 et MVP-002, mêmes IDs ajoutés) et A-10 (l. 361) | **CORRIGÉ** |
| OBS-04 | RSK-25, prévention : « **Proposition de T-004 (recommandation 2), DP-2 ouverte, non tranchée** » (l. 126) ; §3 : « Trancher DP-2 (proposition de T-004 : …) » (l. 187) ; DP-2 toujours ouverte en §5 (l. 262) | Formulation non décisionnelle | **CORRIGÉ** |
| OBS-02, OBS-03 | Non modifiées (information, aucune correction demandée) | — | inchangées, sans effet sur les critères |

### 6.2 Report de T-004 r2

| Risque | Ajout v0.3 | Texte de T-004 r2 | Résultat |
|---|---|---|---|
| RSK-24 | Limites par serveur « configurables » (`SetRateLimitForRequestType()`), plus basses en mode Run de Studio, limites d'expérience non présentées comme configurables ; règle « au-delà d'environ 30 joueurs » requalifiée en `[HYP]` prudente à vérifier par H-06 ; prévention et secours ajustés (l. 92, 125) | §3 l. 72 (« valeurs par défaut, configurables… », « limites statiques plus basses en mode Run de Studio ») ; §4.2 l. 115 et §7.2 l. 199 (« `[HYP]` prudente… au-delà d'environ 30 joueurs ») ; confirmé par AG-09 dans `T-004-controle-AG-09.md` §7.1 AN-01 et AN-03 | conforme. Calcul inchangé (0,67 / 0,58 ; 13 sur 860 ; ≈ 3 % ; × 30), toujours cohérent avec T-004 §4.1-4.2 |
| RSK-36 | File Ranked ≈ 50 % (f = 1) et ≈ 67 % (f = 0,75) d'une partition ; limites par clé des hash maps ≈ 5 000 écriture / 15 000 lecture unités/min, `UpdateAsync` ≥ 2 unités, lien avec FON-PRG-001 A2 (l. 104, 137) | §4.2 l. 119 (15 000 et 20 010 sur ≈ 30 000) ; §3 l. 76 (hash map par clé) ; T-004-contrôle §7.1 AN-02 et AN-04. Recalcul : 20 010 / 30 000 = 66,7 % | conforme |
| RSK-37 | `UserOwnsGamePassAsync` et `GetProductInfoAsync` « Transparent Batching » ; pass acheté hors jeu visible après plusieurs minutes ; renvoi vers RSK-43 (l. 105) | §3 l. 74 ; T-004-contrôle §7.2 (citations de `MarketplaceService.md`) | conforme |

### 6.3 Nouveau RSK-43 (`ProcessReceipt` sur deux serveurs)

| Vérification | Preuve | Résultat |
|---|---|---|
| Champs complets | §2.1 l. 111 (source, P, I, criticité, liens) ; §2.2 l. 144 (prévention, secours, propriétaire AG-10, contributeurs, étapes 3 / 8 / 10, déclencheur) : 7 / 7 colonnes remplies | PASSÉ |
| P × I | 2 × 2 = 4 ; hors liste ≥ 6, comme indiqué l. 196 | PASSÉ |
| Source réelle | T-004 r2 §3, ligne MarketplaceService (l. 74 : « peut s'exécuter sur deux serveurs différents en même temps… l'idempotence (RG-SHP-03) doit donc reposer sur le DataStore ») et H-10 (l. 169 : cas d'exécution simultanée ajouté) ; texte officiel « might run on two different servers at the same time » déjà vérifié par AG-09 (`T-004-controle-AG-09.md` §7.2, section Limitations de `MarketplaceService.md`). `BindReceiptHandler` et l'absence de nouvelle tentative temporisée sont aussi confirmés au §7.2 | PASSÉ |
| IDs cités existants | CA-SHP-001-1, CA-SHP-001-2, CTR-PLT-01, ENF-SEC-004, FON-PRG-001, FON-SHP-001, FON-SHP-003, OBJ-06, OBJ-07, RG-SHP-03, TS-FON-04 : 11 / 11 dans le CdCF. RG-SHP-03 = idempotence (`07-…` l. 282) ; cas E2 de FON-SHP-001 = compensation en Éclats `[HYP]` (l. 277) | PASSÉ |
| Liens croisés | RSK-43 ajouté aux lignes CTR-PLT-01, ENF-SEC-004, OBJ-06, OBJ-07 de §4.2 et à §4.1 ; RSK-06 renvoie à RSK-43 (l. 45, 152) ; script CT-11 sans écart | PASSÉ |
| Aucune décision | La prévention (historique des reçus dans le DataStore, `PurchaseGranted` après sauvegarde) applique RG-SHP-03 et la référence officielle ; le choix `ProcessReceipt` / `BindReceiptHandler` est laissé « à examiner à l'étape 3 sans changer le CdCF » ; la compensation E2 reste `[HYP]` | PASSÉ |

Observation OBS-05 (information) : RSK-43 décrit CA-SHP-001-2 comme « achat puis changement d'instance ». Dans le CdCF (l. 287), CA-SHP-001-2 est « un achat suivi d'une déconnexion immédiate accorde l'objet à la reconnexion ». La reconnexion peut se faire sur une autre instance, donc le rattachement est défendable, mais la formulation vient de T-004 (H-10) et non du texte du critère. De même, « TS-FON-04 se déroule sur un seul serveur » est une lecture (TS-FON-04 ne mentionne pas plusieurs instances). Aucune correction requise ; à préciser si le plan de test de l'étape 8 reprend ce cas.

### 6.4 Script de cohérence relancé (43 risques)

```
CT-01: 15 /15 identiques
CT-02: risques 43 erreurs []
CT-03: 1.2 15 [] 2.2 28 []      propriétaires non AG: []
CT-04: 21 >=6 ; section 3: 21 ; ensembles égaux: True ; crit s3 ok: True
CT-10: 121 IDs ; absents: []
CT-11 écarts 4.2: []
```

Bilan v0.3 « 21 risques élevés (8 du CdCF, 13 nouveaux) sur 43 » : exact.

### 6.5 Non-régression

| Vérification | Résultat |
|---|---|
| RSK-01 à 15 toujours identiques au CdCF | PASSÉ (CT-01) |
| Aucune recotation (déclaration l. 166) | PASSÉ : P, I et criticité de RSK-01 à 42 identiques à la v0.2 (même sortie CT-02, mêmes 21 risques ≥ 6) |
| Aucune décision, option ou `[HYP]` tranchée | PASSÉ : §5 liste toujours D-03, D-05 à D-11, DP-1 à DP-6, A-xx (dont A-18) et H-05 à H-09 (T-002) comme ouverts ; les ajouts v0.3 sont des quotas sourcés, des `[HYP]` ou des propositions qualifiées |
| Critères 1 à 5 de la fiche | toujours SATISFAITS |

### 6.6 Bilan et verdict final proposé

- Cas : CT-01 à CT-04, CT-10, CT-11 relancés et passés ; 3 points corrigés (AN-01, OBS-01, OBS-04) ; report T-004 r2 conforme ; RSK-43 conforme ; 0 non exécuté.
- Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 0 ; information 3 (OBS-02, OBS-03, OBS-05), sans correction requise.
- Limites inchangées : la valeur des cotations de RSK-16 à 43 n'est pas jugée (propositions non mesurées) et leur relecture par AG-03 et AG-12 n'a pas eu lieu ; AG-01 déclare ne pas avoir relu lui-même la référence MarketplaceService (l. 282), mais AG-09 l'a vérifiée dans le contrôle de T-004.

**Verdict final proposé à AG-00 : prêt pour validation** (registre v0.3). La décision ACCEPTÉ revient à AG-00.
