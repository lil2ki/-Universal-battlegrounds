# T-002 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-002 « Périmètre V1 / V2 / V3 » (`docs/03-Suivi/taches/T-002.md`) |
| Livrable contrôlé | `docs/03-Suivi/rapports/etape-0-perimetre-v1-v2-v3.md` (AG-01, 14/12/2026) |
| Référentiel | `docs/01-CdCF/` (UB-CDCF v0.1), sections 3.4, 6.1, 6.2, 7, 9.3, 9.5, 10.9, 10.10, 10.14, 10.15, 14, 17, 18, 21.2, 21.5, annexe A ; `docs/02-Agents/01-etapes.md` ; `etape-0-inventaire-audit.md` (T-001) |
| Contrôleur | AG-09 (n'a pas participé au livrable) |
| Date | 14/12/2026 |
| Mode | Lecture seule. Aucun fichier modifié hors ce rapport. CdCF vérifié inchangé (`git status` et `git diff --stat HEAD -- docs/01-CdCF` vides). |

## 1. Plan de test

| Cas | Critère T-002 | Méthode | Exigences liées |
|---|---|---|---|
| CT-01 | 1 | Extraction automatique des lignes `FON-*` du 9.3 et du tableau section 2 du livrable ; `diff` ID / MoSCoW / version ; doublons | 9.3, 14 |
| CT-02 | 1 | Recomptage des totaux par version et MoSCoW, sommes d'heures, comparaison ligne à ligne avec la section 14 | 9.3, 9.5, 14 |
| CT-03 | 1 | Comparaison des libellés | 9.3 |
| CT-04 | 1 | Échantillon de 10 IDs relus en détail (9.3, fiche, 6.1/6.2, 21.2/21.5) | voir 3.4 |
| CT-05 | 2 | 11 éléments de 6.2 relus contre la section 6 du livrable | 6.2, OBJ-01, DV-11 |
| CT-06 | 3 | 11 lignes de la section 7 relues contre la section 4 du livrable | 7, DV-07, DV-09, OBJ-07 |
| CT-07 | 4 | Vérification à la source des ambiguïtés A-02, A-03, A-04, A-09, A-11 (obligatoires), plus A-01, A-05, A-06, A-08, A-10, A-14, A-15, A-17 | 6.1, 6.2, 9.3, 10.9, 18, 21, annexe A |
| CT-08 | 5 | `[HYP]` de 6.1 et 7 recensés et comparés à H-01 à H-09 ; existence des D-NN dans l'annexe A | 6.1, 7, annexe A |
| CT-09 | 5 | Absence de décision tranchée ; neutralité de l'écart multi-serveurs (options A et B) | DV-09, 7, 10.9.1, ENF-EVO-004 |
| CT-10 | 6 | Existence dans le CdCF de chaque identifiant cité par le livrable | tout le CdCF |

## 2. Résultat par critère

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | 100 % des `FON-*` du 9.3 classées dans exactement une version | **SATISFAIT** | CT-01 à CT-04 : 90 / 90, `diff` vide, 0 doublon, totaux et heures identiques à la section 14 |
| 2 | 100 % des éléments de 6.2 reliés à au moins un ID | **SATISFAIT** | CT-05 : 11 / 11 |
| 3 | 100 % des éléments de la section 7 reliés à une version cible ou à « jamais / non prévu » | **SATISFAIT** | CT-06 : 11 / 11, versions recopiées fidèlement |
| 4 | Chaque ambiguïté listée avec sa source | **SATISFAIT** (1 imprécision mineure, AN-01) | CT-07 : 13 ambiguïtés sur 17 vérifiées à la source, toutes réelles |
| 5 | Chaque `[HYP]` de périmètre avec son D-NN et le statut « à trancher » | **SATISFAIT** (point dépendant d'AG-00 / du propriétaire, correctement signalé) | CT-08 : 4 / 4 `[HYP]` de 6.1 et 7 couverts ; H-05 à H-09 sans D-NN signalés, aucun D-NN inventé |
| 6 | Aucune exigence absente du CdCF introduite | **SATISFAIT** | CT-10 : 135 identifiants distincts cités, 0 absent du CdCF ; éléments sans ID listés sans nouvel ID |

Cas exécutés : 10 / 10. Passés : 10. Échoués : 0. Non testés : 0.

## 3. Détail des preuves

### 3.1 CT-01 — Recoupement des 90 IDs

Commandes (Git Bash, 14/12/2026) :

```
grep -cE "^\| FON-[A-Z]{3}-[0-9]{3} \|" docs/01-CdCF/02-besoins-fonctionnels.md        -> 90
extraction (ID;MoSCoW;Version) du 9.3        -> cdcf.txt : 90 lignes
extraction (ID;MoSCoW;Version) du livrable §2 -> liv.txt  : 90 lignes ("— (Won't V1)" normalisé en "—")
diff (tris) cdcf / livrable                  -> aucune différence ("IDENTIQUE")
doublons d'ID dans le livrable (uniq -d)     -> 0
```

Répartition par domaine recalculée : NAV 13, CTL 2, HUB 6, CBT 10, DSH 5, CHR 5, ULT 3, SPD 2, PVP 15, MVP 5, EMO 3, SKN 2, AUD 3, PRG 10, SHP 4, ADM 2. Identique au livrable (§2.1).

### 3.2 CT-02 — Totaux et section 14

| Version / MoSCoW | Recompté sur le 9.3 | Livrable | Section 14 (`09-regles-moscow-parcours-maquettes.md`) |
|---|---|---|---|
| V1 Must | 59 IDs, 948 h | 59 / 948 h | 948 h |
| V1 Should | 13 IDs, 118 h | 13 / 118 h | 118 h |
| V1 Could | 1 ID (PRG-005), 12 h | 1 / 12 h | PRG-005, 12 h |
| V2 « — » | 12 | 12 | Won't (V1) |
| V3 « — » | 5 | 5 | Won't (V1) |
| Won't (V1) | 17 | 17 | 17 (NAV-011/012, HUB-006, DSH-005, CHR-005, ULT-002/003, PVP-010 à 015, MVP-005, PRG-009/010, SHP-004) |
| **Total** | **90** | **90** | — |

Les listes d'IDs Must, Should, Could et Won't extraites du 9.3 sont identiques, ID par ID, aux listes de la section 14 et de la section 3.1 du livrable. Les 1 150 h (948 + 202 transverse) et les 850 h de la synthèse initiale sont confirmées en 9.5.

### 3.3 CT-03 — Libellés

17 libellés sont abrégés dans le livrable (ex. `FON-NAV-004 | Menu Cosmétiques (Skins, Emotes, MVP)` devient `Menu Cosmétiques` ; `FON-CHR-004 | Combattant « Shade Lord » (invocations)` devient `Shade Lord`). Aucun changement de sens (AN-05, information).

### 3.4 CT-04 — Échantillon de 10 IDs relus en détail

| ID | CdCF (9.3 / fiche) | Placement CdCF | Livrable | Résultat |
|---|---|---|---|---|
| FON-NAV-013 | Should · V1 · 8 h, dép. HUB-002 | 21.2 V1.x « tutoriel » ; TS-FON-01 et TS-FON-05 « Alpha » (18.2) | V1 / Should / amb. A-03 / V1.x S21–S22 | Conforme |
| FON-SHP-003 | Should · V1 · 6 h, dép. SHP-001 ; « Disponible dès l'alpha (6.2) » | 6.2 ; 21.2 Alpha S13 « pass Supporter » | V1 / Should / 6.2 / Alpha S13 | Conforme |
| FON-PVP-004 | Must · V1 · 20 h ; fiche : dép. PVP-003, CBT-007, MVP-001, PRG-002/004/008 | 21.2 PVP S10–S12 | V1 / Must / 6.2 / PVP S10–S12 | Conforme |
| FON-PVP-010 | — · V2, estim. « — », dép. « PVP-004, serveurs réservés » ; fiche courte : saisons de 8 semaines | 7 ; 21.5 V2 « Serveurs réservés et Ranked » | V2 / Won't V1 | Conforme |
| FON-PVP-014 | — · V3 ; « dans un serveur dédié » | 7 ; 21.5 V3 | V3 / Won't V1 ; cité en A-15 | Conforme |
| FON-PRG-010 | — · V3 ; « remise à zéro du classement Ranked » | 6.1 V3 « Saisons » ; 21.5 V3 | V3 / Won't V1 ; A-02 | Conforme |
| FON-MVP-002 | Must · V1 · 20 h ; fiche : dép. MVP-001, MVP-003, AUD-002 | 21.2 PVP « cérémonie MVP » | V1 / Must / 6.2 « MVP simple » / PVP S10–S12 | Conforme |
| FON-CHR-005 | — · V2, 50 à 60 h / combattant ; candidats `[HYP]` (`05-…` l. 211) | 6.1 V2 ; 21.5 V2 | V2 / Won't V1 ; D-02 | Conforme |
| FON-HUB-004 | Must · V1 · 30 h | 21.2 PVP « arènes » ; dépendance de PVP-003 (9.3 et fiche) | V1 / Must / impl. (dép. PVP-003) | Conforme |
| FON-SPD-001 | Must · V1 · 14 h | 21.2 3a « apparitions/morts par défaut », 3b « complètes » | V1 / Must / impl. partiel / 3a puis 3b | Conforme |

10 / 10 conformes.

### 3.5 CT-05 — Jalon Alpha (6.2)

6.2 (`01-presentation-perimetre-acteurs.md`, l. 127) : « Hub, Training, 2 combattants (Rubber Brawler, Void Sorcerer), combat complet, dash, 1v1 via disques, écran de fin et MVP simple, sauvegarde, contrôles mobiles, pass Supporter ». Le livrable (§6) en fait 11 éléments en séparant « écran de fin » et « MVP simple » : découpage fidèle. Chacun est relié à au moins un ID qui existe et dont l'intitulé correspond (HUB-001, HUB-002, CHR-002/003, CBT-*, DSH-001 à 004, PVP-001/002/003/004/006, NAV-009, MVP-001/002, PRG-001, NAV-010, SHP-003). Les rattachements indirects sont justifiés par les dépendances 9.3 ou par les fiches, vérifiées pour HUB-004 (PVP-003), MVP-003 (fiche MVP-002) et SHP-001 (9.3 SHP-003). **11 / 11.**

### 3.6 CT-06 — Section 7

Les 11 lignes de la section 7 (`01-…`, l. 133 à 147) sont reprises dans l'ordre. Les versions sont recopiées fidèlement : « Jamais sans licence officielle », « Uniquement si licence obtenue », « V3 `[HYP]` », « Non prévu », « V2 », « V2 / V3 » (×2, détaillé par ID à partir du 9.3, ce qui est exact), « Non prévu », « Jamais », « V3 éventuellement », « V2 ». Les règles citées existent : RG-SHP-01/02 (`07-…` l. 280-281), CTR-PI-03 (« voix et répliques d'anime protégées »), ENF-ACC-005, RG-GEN-04, RG-GEN-07. **11 / 11.**

### 3.7 CT-07 — Ambiguïtés vérifiées à la source

| A-NN | Vérification dans le CdCF | Résultat |
|---|---|---|
| **A-02** | `06-…` 10.9.2 : ligne Ranked « V2 … Classement, titres de saison » ; fiche courte PVP-010 « saisons de 8 semaines » ; `07-…` l. 244 PRG-010 « V3 Saisons : remise à zéro du classement Ranked » | Réelle, source exacte |
| **A-03** | NAV-013 Should (9.3) ; 21.2 V1.x « tutoriel » ; `10-…` l. 105 TS-FON-01 « arrivée → tutoriel → … » Alpha, l. 109 TS-FON-05 « tutoriel + 3 matchs » Alpha ; 18.3 « TS marqués Alpha réussis » ; l. 51 ENF-ERG-002 « terminent le tutoriel » | Réelle, source exacte |
| **A-04** | `07-…` l. 293-295 SHP-003 : titre, +10 % d'Éclats, emote exclusive, « dès l'alpha » ; 9.3 SHP-003 dép. SHP-001 ; 21.2 boutique Robux, Éclats et XP en S18 | Réelle, source exacte |
| **A-09** | `10-…` l. 19-21 : SM-2 « destruction décorative », SM-3 « destruction », SM-4 « 1 × 2v2 » ; TS-MUL-02 (SM-4) et TS-PERF-01 (SM-1 à SM-4) marqués V1 ; 18.3 V1 « tous les TS réussis » ; HUB-005 et PVP-008 Should | Réelle, source exacte |
| **A-11** | Annexe A D-07 option C : « Shade Lord en V1.1 −88 h, FFA en V1.1 −10 h, contenu MVP réduit −10 h » ; 6.2 et 14 emploient « V1.x » ; 6.2 « V1 = toutes les Must » ; DV-06 « 3 combattants » ; CHR-004 et PVP-007 Must | Réelle, source exacte. « Une partie de MVP-004 » interprète « contenu MVP réduit » : rapprochement raisonnable, non trompeur |
| A-01 | 6.1 V2 « skins à VFX dédiés » ; 21.5 V3 « VFX propres aux skins » | Réelle |
| A-05 | 6.1 ligne Combat : « parade », « combos aériens simples » sans « (Should) », alors que la ligne Modes porte « (Should) » | Réelle |
| A-06 | Fiche MVP-002 dép. MVP-003 et AUD-002 ; 21.2 « catalogue et contenu MVP » en S16–S17 | Réelle |
| A-08 | Fiche PVP-004 dép. PRG-002/004/008 ; 21.2 « XP/niveaux, Éclats » en S18 ; 3b « menu Combattants complet » | Réelle |
| A-10 | RG-PRG-06 (titres) ; MVP « Rares (récompenses de maîtrise/succès) » ; PRG-008 gains « connexion quotidienne, succès, tutoriel » | Réelle, **avec une imprécision (AN-01)** |
| A-14 | 10.9.1 colonne serveurs réservés, ligne Capacité : « Illimitée » | Réelle |
| A-15 | Fiche courte PVP-014 « dans un serveur dédié » ; ENF-EVO-004 (`10-…` l. 72) | Réelle |
| A-17 | 9.5 : 948 + 202 = 1 150 h ; avertissement « environ 850 h » ; RSK-11 | Réelle |

### 3.8 CT-08 — `[HYP]` de périmètre et D-NN

`[HYP]` présents en 6.1 et 7 : langues FR+EN (D-01), battle pass V3, console V3, voix V3. Les 4 sont repris (H-01, H-05, H-06, H-07). L'annexe A contient D-01 à D-13. Aucun ne couvre le battle pass, la console, les voix, le contenu V3 ou l'option multi-serveurs. Le livrable le signale et n'invente pas d'identifiant (§9, dernier paragraphe). Le statut « à trancher par le propriétaire » est explicite. Les H-02 (D-02), H-03 (D-04) et H-04 (D-07) correspondent au texte de l'annexe A.

**Dépendance de décision (pas un échec)** : AG-00 doit attribuer des D-NN à H-05 à H-09 ou les rattacher à une décision existante.

### 3.9 CT-09 — Absence de décision et neutralité multi-serveurs

- Aucune exigence n'est ajoutée, supprimée ou repriorisée (CT-01). Aucune `[HYP]` n'est présentée comme acquise. Chaque A-NN et chaque H-NN porte « non tranché » ou « à trancher ».
- §8 : les faits côté CdCF (DV-09, section 7, 10.9.1, ENF-EVO-004, PVP-010) et côté guide (`01-etapes.md`, l. 7, 10 et 15) sont cités exactement. Le constat d'AG-03 repris de T-001 (`etape-0-inventaire-audit.md`, l. 111) est attribué à son auteur. Les deux options sont présentées avec leurs modifications, leur charge, leurs tests, leurs risques et la préparation V2. La décision est renvoyée au propriétaire via AG-00 (« Rien n'est tranché ici »). **Aucun parti pris explicite.**
- La présentation est légèrement asymétrique (AN-04, mineur) sans que cela vaille un choix.

### 3.10 CT-10 — Aucun élément inventé

Tous les identifiants normés du livrable (FON, RG, ENF, CTR, TS, DV, OBJ, RSK, TRV, SM, D) ont été extraits, soit 135 identifiants distincts. Chacun a été recherché dans `docs/01-CdCF/` : **0 absent**. Les ID courts (ex. `PVP-008`) ont été vérifiés contre le 9.3 : 0 absent. Les étiquettes A-NN et H-NN sont propres au rapport et ne sont pas des exigences. Les éléments V2/V3 sans ID (§5) existent tous dans 6.1, 7, 10.0.2 (« rebinding V2 ») ou 21.5.

## 4. Anomalies

Aucune anomalie bloquante, critique ou majeure.

| ID | Gravité | Constat | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | mineur | A-10 indique que les skins alternatifs (SKN-002, Must) « s'obtiennent par maîtrise 5 (PRG-003, Should) » | Le CdCF prévoit « maîtrise 5 **ou** 500 Éclats » (PRG-008, Must) : la dépendance n'est que partielle | La voie alternative par les Éclats est omise, ce qui exagère la dépendance Must → Should | `07-…` l. 96-98 |
| AN-02 | mineur | Incohérence interne au livrable sur l'Alpha | Une même classification entre le tableau §2 et la liste §6 | NAV-013 et PVP-007 sont « amb. » au §2 mais listés comme « exigences implicites de l'Alpha » au §6. NAV-008 est regroupé sous « Fondations » au §6 alors que 21.2 le place en Combat S4–S6 (ce que le §2 indique correctement) | Livrable §2 l. 74, 118 ; §6 l. 329-334 ; `11-…` 21.2 |
| AN-03 | mineur | §3.1 « Contenu V1 (6.1) » attribue à 6.1 « 4 arènes, 20 joueurs par serveur `[HYP]` » | Source : 10.9.1 et D-03 (6.1 ne mentionne ni arènes ni taille de serveur) | Source imprécise (le fond est exact) | `06-…` 10.9.1 l. 14 ; `01-…` 6.1 |
| AN-04 | mineur | §8.3 : options A et B légèrement asymétriques | Avantages et inconvénients chiffrés ou qualifiés de la même manière pour les deux options | B n'a pas de ligne d'avantages explicite : file globale adaptée au Ranked, charge répartie (10.9.1), lecture littérale des critères des étapes 3 et 8. A annonce « Pas d'impact sur les 1 150 h » (nuancé par « sous réserve d'évaluation par AG-12 »), B « Retard probable », deux affirmations non mesurées. Aucune option n'est recommandée | Livrable §8.3 ; `06-…` 10.9.1 |
| AN-05 | information | 17 libellés abrégés par rapport au 9.3 | — | Sens préservé ; pas de correction requise | CT-03 |
| AN-06 | information (CdCF, hors livrable) | Les dépendances du 9.3 et des fiches diffèrent : PVP-004 (9.3 : PVP-003, CBT-007 ; fiche : + MVP-001, PRG-002/004/008) et MVP-002 (9.3 : MVP-001 ; fiche : + MVP-003, AUD-002). Le livrable s'appuie à juste titre sur les fiches (A-06, A-08) | — | Incohérence interne du CdCF, à signaler au propriétaire. Aucune modification par AG-09 | `02-…` 9.3 ; `06-…` fiches PVP-004, MVP-002 |

## 5. Synthèse et verdict proposé

- Critères : 6 / 6 satisfaits. Cas : 10 exécutés, 10 passés, 0 échoué, 0 non testé.
- Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 4 (AN-01 à AN-04), information 2 (AN-05, AN-06).
- Dépendant d'une décision, correctement signalé : D-NN pour H-05 à H-09, choix de l'option multi-serveurs (H-09), D-07 (A-17), toutes les ambiguïtés A-NN.

**Verdict proposé à AG-00 : prêt pour validation.** Les anomalies mineures ne touchent aucun critère obligatoire. AG-00 peut les faire corriger par AG-01, sans nouveau contrôle complet : il suffit de relire AN-01 à AN-04. Il peut aussi les accepter en l'état en le traçant au journal.

## 6. Recontrôle — 14/12/2026 (révision r2 du livrable)

Périmètre : uniquement les corrections AN-01 à AN-04, l'ajout de A-18 (ex-AN-06) et la non-régression du classement des 90 IDs. Livrable en r2 (en-tête : « r2 du 14/12/2026 : corrections AN-01 à AN-04 et ajout d'AN-06 (A-18) »). CdCF vérifié inchangé (`git status --short docs/01-CdCF` vide).

| Cas | Point | Vérification | Résultat |
|---|---|---|---|
| RT-01 | Régression du classement (critère 1) | Nouvelle extraction (ID;MoSCoW;Version) du tableau §2 r2 : 90 lignes ; `diff` avec l'extraction initiale : aucune différence (« CLASSEMENT_INCHANGE ») | **Passé** |
| RT-02 | AN-01 : A-10 et la voie « 500 Éclats » | A-10 r2 (l. 361) : « maîtrise 5 **ou** 500 Éclats » (`07-cos` 10.12) ; voie Éclats (PRG-008, Must) maintenue ; dépendance à PRG-003 qualifiée de « partielle ». Conforme à `07-…` §10.12 l. 96-98 | **Corrigé** |
| RT-03 | AN-02 : cohérence §2 / §6 | Colonne Alpha du §2 : 27 « 6.2 », 16 « impl. », 13 « amb. », 34 « — » (total 90). Liste « Exigences implicites » du §6 : 16 IDs, ensemble identique aux 16 « impl. » du §2. Liste « Rattachements ambigus » : 13 IDs, ensemble identique aux 13 « amb. ». NAV-013 et PVP-007 ne figurent plus parmi les implicites. NAV-008 est classé en « Combat S4–S6 », conformément à 21.2 phase 2 (« HUD »). CTL-001 en Fondations, conforme à 21.2 phase 1 (« déplacement/caméra/inputs ») | **Corrigé** |
| RT-04 | AN-03 : source en §3.1 | La ligne « 4 arènes… 20 joueurs par serveur `[HYP]` » est sortie de « Contenu V1 (6.1) ». Elle figure dans « Contenu V1 hors 6.1 », sourcée « (10.9.1, `06-pvp` ; D-03) », avec DV-09 pour hub et arènes dans le même serveur. Conforme à `06-…` l. 14 et à DV-09 | **Corrigé** |
| RT-05 | AN-04 : équilibre des options A/B en §8.3 | Nouvelle ligne « Avantages » pour les deux options, chaque élément sourcé (DV-09, 3.4 et 10.9.1 pour A ; 10.9.1 « Ranked adapté », « charge répartie » et lecture littérale des étapes 3 et 8 pour B). La « capacité illimitée » de B est qualifiée de « valeur non mesurée, voir A-14 », conformément à la règle commune 2. La charge est « non mesurée » pour les deux options, avec évaluation AG-12 / AG-03 à faire ; « Pas d'impact » et « Retard probable » ont disparu. Recherche de « recommand », « préconis », « préférable », « meilleur » dans le §8 : 0 occurrence. Conclusion inchangée : « Rien n'est tranché ici » | **Corrigé** |
| RT-06 | A-18 (ex-AN-06) | A-18 (l. 369) : PVP-004 au 9.3 = PVP-003, CBT-007 ; fiche + MVP-001, PRG-002/004/008. MVP-002 au 9.3 = MVP-001 ; fiche + MVP-003, AUD-002. Conforme au 9.3 et aux fiches `06-…` (vérifiés en CT-04 et AN-06). Sources citées exactes, aucune décision prise, renvoi au propriétaire. §10 mis à jour (« A-01 à A-18 ») | **Conforme** |
| RT-07 | Non-régression du critère 6 | Identifiants normés de la r2 réextraits et recherchés dans `docs/01-CdCF/` : 0 absent | **Passé** |

Bilan du recontrôle : 7 cas exécutés, 7 passés, 0 échoué, 0 non testé.

Anomalies : AN-01 à AN-04 **fermées**. AN-06 **traitée** (signalée en A-18, correction du CdCF réservée au propriétaire). AN-05 (libellés abrégés, information) inchangée, sans correction requise. Bugs ouverts : bloquant 0, critique 0, majeur 0, mineur 0.

Observation hors livrable (information) : l'historique de la fiche T-002 (l. 82) mentionne encore « 17 ambiguïtés (A-01 à A-17) ». La r2 en compte 18. La mise à jour de cette fiche relève d'AG-01 ou d'AG-00, pas d'AG-09.

Points dépendant d'une décision, correctement signalés (ce ne sont pas des échecs) : D-NN pour H-05 à H-09 ; option multi-serveurs (H-09) ; D-07 (A-17) ; ambiguïtés A-01 à A-18.

**Verdict final proposé à AG-00 : prêt pour validation.** Les 6 critères de T-002 sont satisfaits, les preuves figurent dans ce rapport et aucune anomalie n'est ouverte.
