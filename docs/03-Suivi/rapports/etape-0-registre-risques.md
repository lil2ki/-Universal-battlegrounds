# Étape 0 — Registre des risques

| Champ | Valeur |
|---|---|
| Tâche | T-003 (`docs/03-Suivi/taches/T-003.md`) |
| Exigences liées | RSK-01 à RSK-15 (CdCF section 20) ; CTR-PLT-01 à 04, CTR-EQP-01 à 03, CTR-BUD-01, CTR-MAT-01, CTR-PI-01 à 05, CTR-ROB-01 à 03 (section 19) ; ENF-SEC-001 à 004 ; ENF-PERF-004 ; OBJ-06, OBJ-07 |
| Auteur | AG-01 (analyste fonctionnel / PO) |
| Contributeurs prévus | AG-03 (risques techniques et données), AG-12 (capacité et services partagés) : relecture des cotations non faite à ce jour |
| Date | 14/12/2026 |
| Version | **0.3** : intègre les rapports T-002 r2 (`etape-0-perimetre-v1-v2-v3.md`) et T-004 r2 (`etape-0-hypotheses-capacite.md`), ainsi que le contrôle AG-09 (`T-003-controle-AG-09.md`) |
| Statut | prêt pour validation (non auto-validé ; contrôle AG-09 puis décision AG-00) |

### Historique des versions

| Version | Date | Auteur | Changement |
|---|---|---|---|
| 0.1 | 14/12/2026 | AG-01 | RSK-01 à 15 repris ; RSK-16 à 33 ajoutés à partir de T-001 et des fiches T-002/T-004 |
| 0.2 | 14/12/2026 | AG-01 | RSK-22 à 26 révisés avec les rapports T-002 et T-004 ; **calcul DataStore de RSK-24 corrigé** pour s'aligner sur T-004 §4.1 (la v0.1 omettait arrivée et départ) ; **RSK-26 recoté P 2 → 3** ; RSK-34 à RSK-42 ajoutés ; sections 3 à 5 mises à jour |
| 0.3 | 14/12/2026 | AG-01 | Contrôle AG-09 : AN-01 (RSK-27 ajouté à la ligne ENF-PERF-004 de 4.2), OBS-01 (report de T-002 r2 : A-18, A-10 précisée, dans RSK-19, 38 et 39), OBS-04 (RSK-25 : « N_inst = 20 » qualifié de proposition, DP-2 ouverte). Report de T-004 r2 : limites DataStore par serveur configurables et règle « > 30 joueurs » marquée `[HYP]` (RSK-24) ; limites par clé des hash maps MemoryStore et file Ranked à environ 67 % avec f = 0,75 (RSK-36) ; **RSK-43 ajouté** (`ProcessReceipt` exécuté sur deux serveurs pour un même achat). Aucune recotation des risques existants |

## 0. Règles de lecture

- **Échelle** : celle du CdCF section 20. Probabilité (P) et impact (I) de 1 (faible) à 3 (fort). Criticité = P × I : 1–2 faible, 3–4 moyenne, 6–9 élevée.
- **RSK-01 à RSK-15** : P, I, criticité, prévention et secours **repris à l'identique du CdCF**. Aucun écart de cotation n'est proposé (voir 2.3) ; les compléments (propriétaire, étape, déclencheur, liens) sont propres à ce registre de suivi.
- **RSK-16 et suivants** : risques nouveaux, numérotés **uniquement dans ce registre de suivi**. Ils n'existent pas dans le CdCF ; leur éventuelle intégration à la section 20 relève du propriétaire du CdCF. Leur cotation est une **proposition d'AG-01**, non mesurée (aucun code n'existe), à confirmer par le propriétaire du risque.
- **Propriétaire** : agent chargé de suivre le risque et de porter la prévention. Lorsque la parade dépend d'une décision humaine, la mention « → propriétaire du projet » indique que l'agent escalade via AG-00 ; l'agent ne tranche pas.
- **Étape** : étape du guide (`docs/02-Agents/01-etapes.md`, 0 à 14) où le risque est traité en priorité ; le sprint CdCF correspondant est indiqué quand il est connu.
- **Déclencheur de surveillance** : fait observable qui doit faire réexaminer le risque. Les seuils chiffrés non fixés par le CdCF sont laissés « à fixer par le propriétaire du risque » (pas de valeur inventée).
- **Références croisées** : les rapports T-002 et T-004 numérotent tous deux leurs hypothèses `H-xx` avec des contenus différents. Ce registre écrit donc toujours « H-xx (T-002) » ou « H-xx (T-004) » (voir RSK-42). Les ambiguïtés de T-002 sont notées A-01 à A-18 (r2) et les décisions de T-004 DP-1 à DP-6. Les renvois à T-002 et T-004 visent leur révision r2.
- Aucune hypothèse `[HYP]`, décision D-xx, option ou DP-x n'est tranchée ici ; elles sont signalées (section 5).

---

## 1. Risques du CdCF (RSK-01 à RSK-15)

### 1.1 Évaluation (reprise à l'identique de la section 20)

| ID | Risque | P | I | Crit. | Prévention (CdCF) | Solution de secours (CdCF) | Liens CTR / exigences |
|---|---|---|---|---|---|---|---|
| RSK-01 | Retrait du jeu pour atteinte à la propriété intellectuelle | 2 | 3 | **6** | CTR-PI-01 à 04, revue PI de chaque combattant | Retirer/modifier immédiatement le contenu signalé ; combattants conçus pour être renommés/redessinés via configuration | CTR-PI-01 à 05, CTR-ROB-01, DV-01, D-06 |
| RSK-02 | Animations trop longues à produire, combattants « génériques » | 3 | 3 | **9** | DV-04 (mix), combattants à base de VFX (Void Sorcerer), animation des moments clés seulement | Réduire le roster alpha à 2 combattants ; animations procédurales en code | DV-04, CTR-EQP-03, CTR-PLT-02, CTR-PI-02, CTR-BUD-01 |
| RSK-03 | Désynchronisation et sensation de coups injustes (latence) | 3 | 3 | **9** | Retour local immédiat, tolérances, tests avec latence simulée dès le 1ᵉʳ sprint de combat | Élargir les tolérances, hurtboxes plus généreuses, priorité au ressenti de l'attaquant | CTR-PLT-01, RG-GEN-02, ENF-PERF-007, ENF-PERF-008, TS-MUL-01, CA-CBT-001-2, CA-CBT-005-2 |
| RSK-04 | Performances mobiles insuffisantes | 2 | 3 | **6** | Niveaux de qualité, budgets de particules, mesures à chaque sprint sur MOB-A | Qualité Basse plus agressive, réduction du FFA à 6 joueurs | ENF-PERF-001 à 003, ENF-PERF-005, TS-FON-05, TS-PERF-01, D-08, H-09 (T-004) (voir RSK-27) |
| RSK-05 | Trop de particules / VFX simultanés | 2 | 2 | 4 | Bibliothèque VFX avec plafonds (RG-HUB-12, niveaux de qualité) | Désactiver la destruction décorative | RG-HUB-12, ENF-VIS-004, ENF-ACC-002, ENF-PERF-001 |
| RSK-06 | Perte de données de sauvegarde | 1 | 3 | 3 | FON-PRG-001 (verrou de session, RG-PRG-02, tests TS-DAT) | Journalisation et commande admin de restitution manuelle | CTR-PLT-03, FON-PRG-001, RG-PRG-02, ENF-SEC-003, ENF-SEC-004, OBJ-06, TS-DAT-01, TS-DAT-02, H-06 et H-11 (T-004) (voir RSK-24, RSK-43) |
| RSK-07 | Exploitation des événements réseau (triche) | 3 | 2 | **6** | RG-GEN-01, FON-ADM-002, tests TS-SEC | Correctifs rapides ; bannissement manuel | ENF-SEC-001, ENF-SEC-002, RG-GEN-01, FON-ADM-002, TS-SEC-01 à 05, OBJ-07 |
| RSK-08 | Complexité des invocations / transformations | 2 | 2 | 4 | Une seule invocation en V1, transformations en V2 | Remplacer la Sentinelle par une capacité plus simple | FON-CHR-004 (Shade Lord), FON-CHR-005, ENF-EVO-001 |
| RSK-09 | Collisions et knockbacks qui coincent les joueurs dans les murs | 2 | 2 | 4 | RG-CBT-10, tests contre chaque mur | Repositionnement automatique au point libre le plus proche | RG-CBT-10, CTR-PLT-01 |
| RSK-10 | Taille des assets et temps de chargement | 2 | 2 | 4 | Préchargement du seul combattant équipé, réutilisation des assets | Chargement à la demande plus agressif | ENF-PERF-005 |
| RSK-11 | Disponibilité réelle inférieure à 30 h/semaine (examens, partiels) | 3 | 2 | **6** | Mesure de la vélocité dès les 2 premiers sprints, sprints allégés en période d'examens | Recalage du périmètre (Should → V1.x) | CTR-EQP-01, TRV-02, D-07 (non tranché), A-17 (T-002) ; secours en tension avec RSK-39 et RSK-40 |
| RSK-12 | Dépendance à l'IA : code incompris par l'équipe, difficile à déboguer | 2 | 3 | **6** | Code documenté, explications demandées à l'IA à chaque livraison, revue à deux | Sessions de compréhension dédiées ; simplification des modules | CTR-EQP-02, ENF-MNT-001, ENF-MNT-003, OBJ-P2 |
| RSK-13 | Difficultés de collaboration à deux (conflits de fichiers Studio, perte de travail) | 2 | 2 | 4 | Rojo + Git pour le code, Team Create pour la map, conventions de branche | Restauration par l'historique Git / versions de la place | ENF-MNT-002, CTR-MAT-01 (voir RSK-16, RSK-20, RSK-28) |
| RSK-14 | Audience insuffisante au lancement (monétisation nulle) | 3 | 2 | **6** | Alpha tôt, mises à jour régulières, vignettes et icône soignées, partage sur les réseaux | Prioriser la rétention (contenu gratuit) avant la monétisation | OBJ-03, OBJ-04, OBJ-05 (cibles `[HYP]`), OBJ-07, CTR-PI-04 ; aggrave RSK-26 |
| RSK-15 | Évolution des règles Roblox (monétisation, audio) | 2 | 2 | 4 | CTR-ROB-03 | Adapter l'offre | CTR-ROB-01 à 03, CTR-PI-03 |

### 1.2 Traitement et surveillance

| ID | Propriétaire (agent) | Contributeurs | Étape(s) de traitement | Déclencheur de surveillance |
|---|---|---|---|---|
| RSK-01 | AG-02 | AG-05, AG-06, AG-07, AG-11 ; → propriétaire du projet (D-06) | 0 (revue PI des noms et designs, S1) ; 7 (chaque combattant avant production) ; 14 (titre, description, mots-clés) | Tout nouveau combattant, skin, emote ou audio avant production ; tout signalement Roblox ou plainte de tiers ; D-06 non tranché à la fin de S1 |
| RSK-02 | AG-05 | AG-02, AG-06, AG-04 | 6, 7 (S4–S9, S14–S15) | Temps réel de production d'une animation supérieur à l'estimation du sprint ; combattant non jouable à la fin de son sprint prévu |
| RSK-03 | AG-04 | AG-03 (architecture client/serveur), AG-10, AG-09 | 3 (conception) ; 6 (S4–S6, tests de latence dès le 1ᵉʳ sprint de combat) | Échec de TS-MUL-01 ; signalement de « coup fantôme » en test ; CA-CBT-001-2 ou CA-CBT-005-2 non respecté |
| RSK-04 | AG-10 | AG-12, AG-06, AG-08 | 6 à 13 (mesure à chaque sprint) | ENF-PERF-001/002 sous la cible sur MOB-A ; **surveillance impossible tant que MOB-A n'est pas identifié (RSK-27)** |
| RSK-05 | AG-06 | AG-10 | 6, 7, 13 | Plafond de particules (RG-HUB-12) atteint ou dépassé en SM-3 ; baisse de FPS corrélée à un ultime |
| RSK-06 | AG-04 | AG-03, AG-10, AG-09 | 3 (conception de la persistance) ; 10 (S2–S3, S18) | Échec de TS-DAT-01 ou TS-DAT-02 ; erreurs DataStore dans les journaux serveur ; verrou de session non acquis en ≤ 10 s au changement d'instance (H-11 (T-004)) ; tout signalement de perte de progression ou d'achat (OBJ-06 = 0) |
| RSK-07 | AG-10 | AG-04, AG-09 | 3 (contrats des Remotes) ; 6 ; 13 (S19) | Échec d'un TS-SEC ; entrée du journal des comportements suspects (FON-ADM-002) ; signalement de triche par un joueur |
| RSK-08 | AG-02 | AG-04, AG-05 | 7 (S14–S15, Shade Lord) | Dépassement de l'estimation du combattant 3 ; bug bloquant lié à l'invocation |
| RSK-09 | AG-04 | AG-09, AG-02 | 6 | Joueur coincé signalé en test ; mur ou arène non couvert par les tests de collision |
| RSK-10 | AG-10 | AG-03, AG-12 | 5 (hub) ; 13 | ENF-PERF-005 non tenue (MOB-A > 25 s, PC-A > 10 s) |
| RSK-11 | AG-00 | AG-01 (recalage du périmètre) ; → propriétaire du projet (D-07) | 0 (D-07) puis à chaque fin de sprint | Vélocité des 2 premiers sprints inférieure au plan ; période d'examens annoncée ; D-07 non tranché au démarrage de l'étape 1 ; recours au secours « Should → V1.x » (vérifier alors RSK-39) |
| RSK-12 | AG-04 | AG-03, AG-11, AG-00 | 3 (conventions dans le CdCT) ; 4 à 13 | Bug que l'équipe ne sait pas expliquer après une session de débogage ; livraison de code sans explication ni en-tête (ENF-MNT-003) |
| RSK-13 | AG-03 | AG-00 ; → propriétaire du projet | 0 (dépôt distant, outillage) ; 3 (conventions de branche) ; 4 | Prévention actuellement **non en place** (pas de Rojo, pas de distant, Team Create non vérifié : RSK-16, RSK-20, RSK-28) ; tout conflit ou perte de fichier signalé |
| RSK-14 | AG-11 | AG-02, AG-08, AG-00 | 14 (Alpha S13, V1 S20) | Indicateurs Analytics après publication sous OBJ-03/OBJ-04 (cibles `[HYP]`) ; CCU observé inférieur au palier retenu (DP-1) |
| RSK-15 | AG-11 | AG-00, AG-07 (audio) | 14 (début de chaque phase de publication, CTR-ROB-03) | Début de phase Alpha ou V1 ; annonce de changement de règles Roblox ; audio ou asset retiré par la modération |

---

## 2. Nouveaux risques (RSK-16 et suivants, registre de suivi uniquement)

### 2.1 Évaluation

| ID | Risque | Source | P | I | Crit. | Liens CTR / exigences |
|---|---|---|---|---|---|---|
| RSK-16 | **Aucun dépôt Git distant** : tout l'historique n'existe que sur une machine ; perte totale possible (panne, vol, effacement) et collaboration à deux impossible par Git. Point central unique non maîtrisé. | T-001 (E-03) | 2 | 3 | **6** | ENF-MNT-002, CTR-MAT-01, CTR-BUD-01, RSK-13 |
| RSK-17 | **Livrables de suivi non versionnés** (`docs/03-Suivi/taches/`, `rapports/`, fichiers de suivi modifiés non commités) et branche `agents-ia` non fusionnée : perte ou divergence du suivi de projet. | T-001 (E-04) | 2 | 2 | 4 | ENF-MNT-002 (fusion après revue) |
| RSK-18 | **Références documentaires non maîtrisées** : deux CdCF coexistent (`docs/01-CdCF/` UB-CDCF v0.1 et `CdCF_Universal_Battlegrounds_Agents_IA.docx` racine, contenu différent) ; le guide des agents v1.1 (source des règles communes) n'est pas versionné. Risque de travail sur une mauvaise référence ou de règles non traçables. | T-001 (E-07, E-08) | 2 | 2 | 4 | Règle commune 1 (le CdCF est la référence), traçabilité |
| RSK-19 | **CdCF v0.1 non validé** (« À valider », validations en attente) : exigences découpées à l'étape 1 sur une base qui peut encore changer, d'où une reprise. Les 18 ambiguïtés de T-002 r2 (A-01 à A-18) appellent des corrections du CdCF, ce qui rend cette reprise plus probable. | T-001 (E-06) ; T-002 (section 7) | 2 | 2 | 4 | CdCF 00-garde, roadmap S1, OBJ-P3 |
| RSK-20 | **Outillage non installé ou non vérifié** : Roblox Studio, Rojo, plugin Rojo, extensions VS Code Luau/Rojo absents de la machine d'audit ; statut inconnu sur PC-A et PC-B ; aucun outil de lint ou de formatage. Le code produit par l'IA ne peut pas être testé dans Studio (CTR-EQP-02), ce qui retarde le prototype (étape 4) et affaiblit RSK-12 et RSK-13. | T-001 (E-01, E-02, E-15, E-16) | 2 | 3 | **6** | CdCF 3.1, CTR-PLT-01, CTR-EQP-02, CTR-MAT-01, CTR-BUD-01, ENF-MNT-002, ENF-MNT-003, TRV-01 |
| RSK-21 | **Documents liés absents** (UB-CDCT, UB-AGILE, UB-REQ) : pas de support pour les conventions (ENF-MNT-001, 003), la structure du profil (FON-PRG-001) et les choix techniques (CTR-PLT-01) ; la règle d'acceptation 18.1 (statut « Validé » dans UB-REQ) est inapplicable ; backlog et rôles (D-11) non formalisés. | T-001 (E-05) | 3 | 2 | **6** | CTR-PLT-01, ENF-MNT-001, ENF-MNT-003, FON-PRG-001, CdCF 18.1, OBJ-P3, D-11 |
| RSK-22 | **Cible de capacité sur toute l'expérience non décidée** *(révisé v0.2)*. T-004 propose une formule (`N_exp = N_inst × f × I`) et trois scénarios : A = 100, B = 1 000 et C = 10 000 joueurs simultanés (CCU), soit 5 à 667 instances. **Aucun n'est choisi** (DP-1). Le remplissage `f` (H-03 (T-004)) n'est ni maîtrisé ni mesurable avant publication. La capacité d'expérience ne pourra jamais être démontrée, seulement calculée. Par ailleurs, le CdCF qualifie la capacité des serveurs réservés d'« Illimitée » (10.9.1), ce qui revient à promettre une capacité non mesurée (A-14). Risques : critère de passage de l'étape 0 jugé non satisfait faute de décision ; capacité promise sans mesure. | T-001 (E-13) ; T-004 (sections 1, 2, 4, 8 ; DP-1) ; T-002 (A-14) | 3 | 2 | **6** | D-03, OBJ-03 à 05, ENF-PERF-004, CTR-PLT-03 ; règle commune 2 |
| RSK-23 | **Écart guide / CdCF sur le multi-serveurs** *(révisé v0.2)* : le guide prévoit aux étapes 3, 8 et 12 une stratégie multi-serveurs, des files et une répartition entre instances ; le CdCF place en V1 hub et arènes dans le même serveur, sans matchmaking inter-serveurs (DV-09, section 7). T-002 propose deux options (**A** : instances indépendantes en V1 ; **B** : coordination inter-serveurs avancée en V1, charge non estimée, d'où des modifications de DV-09, de la section 7 et de 10.9.1). T-004 propose une lecture des critères de l'étape 8 compatible avec l'option A (DP-4). ENF-EVO-004 et FON-PVP-014 obligent par ailleurs à **préparer** le multi-serveurs en V1 sans l'implémenter (A-15). Risques : avec A, critères des étapes 3 et 8 non satisfaits en lecture littérale sans interprétation ni dérogation écrite ; avec B, ajout hors périmètre, charge non estimée qui s'ajoute aux 1 150 h (RSK-11), dépendance à D-09. | T-001 (E-14) ; T-002 (section 8, H-09 (T-002), A-15) ; T-004 (section 5, DP-4) | 3 | 2 | **6** | DV-09, FON-PVP-003, FON-PVP-010, FON-PVP-014, ENF-EVO-004, CTR-PLT-01, D-09 |
| RSK-24 | **Quotas des services partagés (DataStoreService)** *(calcul corrigé en v0.2, aligné sur T-004 §4)* : dépassement des budgets, file de requêtes saturée (30 par type, erreurs 301–306), ou **clé « chaude »** partagée par toutes les instances (compteur global, journal d'administration). Conséquence : sauvegardes retardées ou perdues, achats non enregistrés. Calcul T-004 (**non mesuré**, H-04 (T-004)) : environ 0,67 écriture et 0,58 lecture par joueur et par minute (autosave 120 s, arrivée et départ sur une session de 12 min, OBJ-04 `[HYP]`). Cela donne environ 13 écritures/min pour une instance de 20, contre un budget de 860/min (environ 1,6 %), et environ 3 % du budget d'expérience dans les scénarios A, B et C (marge calculée d'environ ×30). Points faibles relevés par T-004 : la fermeture d'une instance envoie 20 sauvegardes, pour une file de 30. La règle « au-delà d'environ 30 joueurs, étaler la sauvegarde de fermeture » est une **`[HYP]` prudente**, déduite et non issue d'un quota (T-004 r2 ; à vérifier par H-06 (T-004)). `UpdateAsync` consomme lecture et écriture. Le journal d'administration (FON-ADM-002) n'est pas encore compté. *(v0.3)* Les limites **par serveur** sont des valeurs par défaut **configurables** par le créateur (`SetRateLimitForRequestType()`), et elles sont plus basses en mode Run de Studio. Les limites **par expérience** ne sont pas présentées comme configurables. Un réglage mal choisi peut donc créer lui-même une saturation par serveur, et une mesure faite dans Studio n'est pas représentative. Marge calculée large, d'où P = 1, maintenu. | T-001 (section 3) ; T-004 r2 (sections 3, 4.1, 4.2 ; H-04, H-05, H-06) | 1 | 3 | 3 | CTR-PLT-03, FON-PRG-001, FON-SHP-001, FON-ADM-002, ENF-SEC-003, ENF-SEC-004, OBJ-06, RSK-06 |
| RSK-25 | **Capacité d'une instance non tenue** *(révisé v0.2)* : 20 joueurs par serveur `[HYP]` (D-03, H-01 (T-004)), avec 4 matchs simultanés et le hub (SM-4), peut dépasser ce qu'une instance supporte (ENF-PERF-004 : ≥ 50 Hz). La capacité de **jeu** d'une instance est aussi plafonnée à 4 arènes : au-delà, les joueurs attendent une arène libre (H-07 (T-004), seuil d'attente non fixé par le CdCF). La valeur maximale de « Max Players » n'a pas été trouvée dans la documentation officielle. Conséquences : réduction de la taille des serveurs, hub moins vivant, attente aux disques. | T-001 (section 3, E-13) ; T-004 (sections 3, 5, 6 ; H-01, H-02, H-07, H-08 ; DP-2) | 2 | 3 | **6** | D-03, ENF-PERF-004, ENF-PERF-006, SM-1, SM-4, TS-MUL-02, TS-PERF-01, CTR-PLT-01, FON-HUB-004, FON-PVP-002 |
| RSK-26 | **Instances trop peu peuplées pour les modes PVP** *(révisé v0.2, P 2 → 3)* : les instances sont remplies par le matchmaking natif de Roblox (`f` non maîtrisé, H-03 (T-004)) ; les files sont **locales** à l'instance ; aucun mécanisme V1 ne regroupe les joueurs de plusieurs instances. Avec peu de joueurs par instance, le FFA (≥ 3 joueurs) et le 2v2 (4 joueurs) se remplissent mal et le hub paraît « mort ». T-004 en fait le **risque principal du scénario A** (Alpha). La probabilité est relevée parce que RSK-14 (audience insuffisante, P = 3) conduit directement à ce cas. | T-001 (section 3) ; T-004 (sections 4.2 et 5) | 3 | 2 | **6** | DV-09, FON-PVP-002, FON-PVP-003, FON-PVP-007, FON-PVP-008, FON-PVP-010 (V2), D-03, OBJ-03, OBJ-04, RSK-14 |
| RSK-27 | **Appareils de référence non identifiés** (PC-B, MOB-A, MOB-B ; D-08) ; la machine d'audit (thin client, environ 8 Go, GPU intégré) ne correspond pas à PC-A. Les cibles ENF-PERF ne sont pas vérifiables et RSK-04 n'est pas surveillable. | T-001 (E-12, section 5) ; T-004 (H-09, H-15) | 3 | 2 | **6** | CdCF 17.1, D-08, CTR-MAT-01, ENF-PERF-001 à 006, TS-FON-05, TS-PERF-01 |
| RSK-28 | **Groupe Roblox commun non vérifié** (`[HYP]`, D-09) : des assets ou produits publiés depuis un compte personnel seraient difficiles à transférer (propriété des assets, Developer Products, Game Pass, revenus, Team Create, Analytics). D-09 conditionne aussi le pass Supporter de l'Alpha (A-04), l'option B multi-serveurs, la place privée de test (DP-5) et la mesure de `f` par Analytics (H-03 (T-004)). | T-001 (E-11, section 5) ; T-002 (A-04, section 9) ; T-004 (sections 2.2, 8) | 2 | 3 | **6** | CTR-PLT-04, CTR-ROB-02, D-09, D-10, FON-SHP-001, FON-SHP-003, OBJ-03 à 05 |
| RSK-29 | **Hypothèses et décisions non tranchées** : D-01 à D-13 et `[HYP]` du CdCF (en priorité D-03, D-07, D-08, D-09, D-11) ; DP-1 à DP-6 (T-004) ; H-05 à H-09 (T-002) **sans identifiant D-NN**. Risques : travaux engagés sur des hypothèses qui peuvent changer (reprise), ou étapes bloquées faute de décision. | T-001 (section 7) ; T-002 (section 9) ; T-004 (section 8) | 3 | 2 | **6** | Annexe A du CdCF (D-01 à D-13), RSK-11 |
| RSK-30 | **Registre des assets absent** : un asset sans source ni licence documentée peut être retiré (audio) ou exposer à un litige ; le critère de sortie V1 (registre complet, 18.3) n'est pas atteignable. | T-001 (E-09) | 2 | 2 | 4 | ENF-MNT-005, CTR-PI-02, CTR-PI-03, CTR-PLT-04, CTR-BUD-01, RSK-01 |
| RSK-31 | **Configuration d'équilibrage `[EQ]` non prévue** : des valeurs d'équilibrage codées en dur rendent l'équilibrage coûteux et contreviennent aux règles communes. | T-001 (E-10) | 2 | 2 | 4 | ENF-MNT-004, RG-GEN-03, ENF-ACC-005 |
| RSK-32 | **Règles de monétisation et DevEx non vérifiées** (D-10) : revenus non convertibles ; une offre non conforme (objet aléatoire payant, publicité) serait à retirer ; questionnaire de maturité requis avant publication. Impact limité par le budget 0 €. | T-001 (section 7, D-10) | 2 | 1 | 2 | CTR-ROB-01, CTR-ROB-02, CTR-ROB-03, RG-SHP-02, OBJ-07, D-10, TRV-05 |
| RSK-33 | **Connecteur de notification non configuré** : les emails de passage d'étape (E1 du 14/12/2026 BLOQUÉ) ne partent pas, alors que la règle de passage exige leur envoi ; traçabilité des décisions incomplète. | Fiche T-001 (champ « Email envoyé ») ; `journal-decisions.md` | 3 | 1 | 3 | Règles communes section 5 ; `docs/02-Agents/02-emails.md` |
| RSK-34 | **Calendrier de mesure de D-03 incohérent** *(nouveau v0.2)* : D-03 prévoit de mesurer la capacité d'une instance en **S11** (phase PVP), mais la roadmap place les tests SM-1 à SM-4 en **S19**, après la publication de l'Alpha (S13). Risque : publier l'Alpha avec 20 joueurs par serveur jamais mesurés, et découvrir tard qu'il faut revoir le hub, les arènes ou `N_inst`. | T-004 (C-6, recommandation 3, DP-3) | 2 | 2 | 4 | D-03, ENF-PERF-004, TS-MUL-02, TS-PERF-01, roadmap 21.2 |
| RSK-35 | **Moyens de test de charge insuffisants ou non autorisés** *(nouveau v0.2)* : simuler 20 joueurs (SM-1, SM-4) suppose plusieurs clients Studio (limités par la RAM : la machine d'audit n'a qu'environ 8 Go), des bots serveur et une place privée publiée (donc D-09), ainsi qu'une autorisation du propriétaire (DP-5). Sans ces moyens, ENF-PERF-004, TS-MUL-02 et le multi-instances (H-10, H-11 (T-004)) ne sont pas vérifiables. | T-004 (H-15, DP-5, section 6) ; T-001 (E-12, annexe A.5) | 2 | 3 | **6** | ENF-PERF-004, SM-1, SM-4, TS-MUL-02, TS-PERF-01, D-08, D-09, CTR-MAT-01, CTR-BUD-01 ; règle commune 1 (tests de charge en environnement contrôlé) |
| RSK-36 | **Goulots des services de coordination V2 (MemoryStoreService, MessagingService)** *(nouveau v0.2)* : au scénario C, une file Ranked unique interrogée toutes les 2 s par chaque instance consommerait environ 50 % (f = 1) et **environ 67 % (f = 0,75, cas de travail de T-004 r2)** de la limite d'une partition MemoryStore (environ 30 000 unités/min), hors inscriptions et lectures multi-éléments ; *(v0.3)* les hash maps MemoryStore ont aussi une limite **par clé** d'environ 5 000 unités/min en écriture et 15 000 en lecture (un `UpdateAsync` coûte au moins 2 unités), à prendre en compte si le verrou de session (FON-PRG-001 A2) passait par MemoryStore ; T-004 calcule une marge large avec une clé par joueur, à vérifier à l'étape 3 ; une diffusion de toutes les instances vers toutes par MessagingService dépasserait le quota (environ 250 000 réceptions/min contre 100 400). Ces calculs reposent sur H-12 et H-13 (T-004), et l'interprétation du comptage MessagingService reste à vérifier. Risque : architecture V2 non viable, ou gestionnaire de match V1 (ENF-EVO-004) mal préparé. | T-004 r2 (sections 3, 4.2, 5 ; H-12, H-13 ; recommandation 5) | 2 | 2 | 4 | FON-PVP-010, ENF-EVO-004, DV-09, FON-PRG-001 (option A2) ; services hors CdCF (E-14) |
| RSK-37 | **Quotas non publiés pour TeleportService et MarketplaceService** *(nouveau v0.2)* : aucune limite chiffrée n'est publiée pour les téléportations (seul un résultat `Flooded` existe) ni pour `PromptProductPurchase` et `UserOwnsGamePassAsync`. `ReserveServer` est marqué déprécié. La valeur maximale de « Max Players » n'a pas été relevée. Risques : dimensionnement impossible ; échecs de téléportation en V2 (5 à 15 s, H-14 (T-004)) ; refonte V2 si l'API dépréciée disparaît. En V1, l'impact se limite à Marketplace, où le volume est jugé négligeable (H-10 (T-004)). *(v0.3, T-004 r2)* `UserOwnsGamePassAsync` et `GetProductInfoAsync` regroupent automatiquement leurs appels pour éviter des limites non chiffrées ; un pass acheté hors jeu pendant la session peut mettre plusieurs minutes à apparaître. Le risque d'exécution de `ProcessReceipt` sur deux serveurs est traité à part (RSK-43). | T-004 r2 (section 3 ; H-10, H-14) | 2 | 2 | 4 | FON-SHP-001, FON-SHP-003, ENF-SEC-004, FON-PVP-010, ENF-EVO-004, CTR-PLT-01, CTR-ROB-03 |
| RSK-38 | **Contenu et critère de sortie de l'Alpha incohérents avec le planning** *(nouveau v0.2)*. 18.3 impose les TS « Alpha », mais : (A-03) le tutoriel FON-NAV-013, Should et planifié en V1.x, est requis par TS-FON-01 et TS-FON-05 ; (A-04) le pass Supporter de l'Alpha dépend de FON-SHP-001 (S18), du titre PRG-006 (V1.x), d'une emote (S16–S17), de PRG-008 (S18), ainsi que de D-05 et D-09 ; (A-06) « MVP simple » n'est pas défini et dépend de FON-MVP-003 (S16–S17) ; (A-07) le FFA est inclus ou non dans l'Alpha ; (A-05, A-08) le contenu implicite de l'Alpha n'est pas écrit ; *(v0.3)* (A-18) les dépendances de FON-PVP-004 et FON-MVP-002 diffèrent entre le catalogue 9.3 et les fiches (les fiches ajoutent MVP-001, PRG-002/004/008 pour PVP-004, et MVP-003, AUD-002 pour MVP-002), si bien que l'ordre de réalisation et le contenu de l'Alpha changent selon la source retenue. Risques : Alpha impossible à accepter tel qu'écrit, retard d'OBJ-01, dérogation nécessaire. | T-002 r2 (A-03 à A-08, A-18, section 6) | 3 | 2 | **6** | OBJ-01, CdCF 6.2, 18.2, 18.3, FON-NAV-013, FON-SHP-001, FON-SHP-003, FON-MVP-002, FON-MVP-003, FON-PVP-004, FON-PVP-007, ENF-ERG-002, TS-FON-01, TS-FON-05, D-05, D-09 |
| RSK-39 | **Sortie V1 et exigences Must dépendantes de Should ou Could** *(nouveau v0.2)*. (A-09) Le critère V1 « tous les TS réussis » passe par TS-MUL-02 et TS-PERF-01, dont les scénarios SM-2 à SM-4 utilisent le 2v2 (PVP-008, Should) et la destruction décorative (HUB-005, Should). (A-10) Des Must dépendent de Should ou Could : titres de RG-PRG-06, catégorie « Rares » de MVP-003, sources d'Éclats de PRG-008. Pour SKN-002 *(précisé v0.3, d'après T-002 r2)*, la dépendance n'est que **partielle** : les skins alternatifs s'obtiennent par « maîtrise 5 **ou** 500 Éclats », et la voie Éclats (PRG-008, Must) reste ouverte ; seule la voie « maîtrise 5 » (PRG-003, Should) disparaît si PRG-003 glisse. Or le secours de RSK-11 consiste justement à faire glisser les Should en V1.x, ce qui rendrait la V1 impossible à accepter ou laisserait des Must au comportement indéfini. | T-002 r2 (A-09, A-10) | 3 | 2 | **6** | OBJ-02, CdCF 18.3, 17.1, TS-MUL-02, TS-PERF-01, FON-PVP-008, FON-HUB-005, FON-PRG-002, FON-PRG-008, FON-SKN-002, FON-MVP-003, RSK-11 |
| RSK-40 | **Option C de D-07 contraire à la définition de la V1** *(nouveau v0.2)* : l'option C reporte des **Must** en « V1.1 » (CHR-004 Shade Lord, PVP-007 FFA, une partie de MVP-004), ce qui contredit « V1 = toutes les Must » (6.2) et DV-06 (3 combattants). Elle introduit aussi le terme « V1.1 » à côté de « V1.x ». Charge : 948 h Must + 202 h transverses = 1 150 h, contre 850 h annoncées (A-17). Risque : si l'option C est retenue sans corriger 6.2, 9.3, 14 et DV-06, le périmètre de référence devient contradictoire et le contrôle HORS PÉRIMÈTRE inapplicable. | T-002 (A-11, A-17, H-04 (T-002)) | 2 | 2 | 4 | D-07, DV-06, CdCF 6.2, 9.3, 9.5, 14, FON-CHR-004, FON-PVP-007, FON-MVP-004, RSK-11 |
| RSK-41 | **Périmètre V2 et V3 flou** *(nouveau v0.2)* : version indéterminée pour les skins à VFX (A-01) et les saisons Ranked (A-02) ; échanges entre joueurs sans ID (A-13) ; aucune priorité MoSCoW à l'intérieur de V2 (A-16). Risque : backlog V2 impossible à ordonner, demandes ambiguës lors du contrôle HORS PÉRIMÈTRE. | T-002 (A-01, A-02, A-13, A-16) | 2 | 1 | 2 | FON-PVP-010, FON-PRG-010, CdCF 6.1, 7, 21.5 |
| RSK-42 | **Collisions d'identifiants dans le suivi** *(nouveau v0.2)* : T-002 et T-004 numérotent tous deux leurs hypothèses H-01, H-02, … avec des contenus différents (par exemple H-04 = D-07 dans T-002, consommation DataStore dans T-004). Plusieurs points (H-05 à H-09 de T-002) n'ont pas d'identifiant D-NN. Risque : décision appliquée à la mauvaise hypothèse ; traçabilité des décisions dégradée. | T-002 (section 9) ; T-004 (section 6) | 2 | 1 | 2 | Traçabilité (règles communes 1 et 5), `journal-decisions.md` |
| RSK-43 | **Double attribution ou incohérence d'un achat traité sur deux serveurs** *(nouveau v0.3)*. D'après la référence de l'API relevée par T-004 r2, le callback `ProcessReceipt` d'un **même achat** « peut s'exécuter sur deux serveurs différents en même temps » si le joueur rejoint un second serveur avant la fin du traitement sur le premier. Le callback est aussi rappelé à chaque arrivée du joueur tant que l'achat n'est pas résolu, sans nouvelle tentative temporisée. Si l'idempotence (RG-SHP-03) repose sur la mémoire d'une instance plutôt que sur un enregistrement des reçus traités dans le DataStore, on obtient une double attribution (ou une double compensation en Éclats, cas E2 de FON-SHP-001), ou une écriture concurrente du profil. Le CdCF exige déjà l'idempotence, mais ce cas multi-instances n'est couvert ni par RSK-06 ni par RSK-37 ; TS-FON-04 se déroule sur un seul serveur. CA-SHP-001-2 (achat puis changement d'instance) et H-10 (T-004) en sont les points de vérification. | T-004 r2 (section 3, ligne MarketplaceService ; H-10) | 2 | 2 | 4 | ENF-SEC-004, RG-SHP-03, FON-SHP-001, FON-SHP-003, CA-SHP-001-1, CA-SHP-001-2, FON-PRG-001 (verrou de session), OBJ-06, OBJ-07, CTR-PLT-01, RSK-06, RSK-24 |

### 2.2 Traitement et surveillance

| ID | Prévention (mitigation) | Solution de secours | Propriétaire (agent) | Contributeurs | Étape(s) | Déclencheur de surveillance |
|---|---|---|---|---|---|---|
| RSK-16 | Créer un dépôt distant **privé et gratuit** partagé par les deux membres (décision du propriétaire du projet ; aucune action de l'IA sans accord) ; pousser `main` et `agents-ia` | Copie de sauvegarde régulière du dossier `.git` sur un second support | AG-00 → propriétaire du projet | AG-03 (conventions de branche) | 0 (avant l'étape 4) | `git remote -v` vide à la clôture de l'étape 0 ; premier commit de code de jeu sans distant |
| RSK-17 | Revue puis commit des fiches et rapports ; fusion `agents-ia` → `main` après revue (ENF-MNT-002) | Restauration depuis la copie de travail ; reconstitution depuis le journal des décisions | AG-00 | AG-11 | 0 (clôture) | `git status` montrant des fichiers de suivi non suivis à un passage d'étape |
| RSK-18 | Le propriétaire confirme que `docs/01-CdCF/` est la seule référence ; le `.docx` racine est archivé ou rangé comme document source (sans suppression non autorisée) ; décision sur le versionnement du guide PDF | Table de correspondance entre les deux documents si les deux doivent rester | AG-01 | AG-00 (décision), AG-11 | 0 | Tout livrable citant le `.docx` racine ou une règle absente de `docs/02-Agents/` ; décision non prise à la clôture de l'étape 0 |
| RSK-19 | Obtenir la validation ou les corrections du CdCF avant l'étape 1 (E-06), en y joignant les ambiguïtés A-01 à A-18 de T-002 r2 ; toute modification ultérieure tracée par le propriétaire du CdCF | Gel des exigences déjà découpées ; reprise ciblée par différence de version | AG-00 → propriétaire du projet | AG-01 | 0 → 1 | Démarrage de l'étape 1 avec le CdCF toujours « À valider » ou des ambiguïtés A-xx non traitées |
| RSK-20 | Procédure d'installation gratuite (Studio, Rojo via un gestionnaire d'outils, plugin Studio, extensions VS Code, lint et formatage proposés dans le CdCT) ; déclaration des versions sur PC-A et PC-B (sorties de commande ou capture) | Développement directement dans Studio (sans Rojo) avec export manuel vers Git, au prix d'un risque RSK-13 accru | AG-03 | AG-00 (demande), propriétaire du projet (installation), AG-04 | 0 → 3 (S1) | Versions de Studio et de Rojo non déclarées sur PC-A et PC-B à l'ouverture de l'étape 3 ; premier code livré sans test possible dans Studio |
| RSK-21 | Planifier la rédaction : UB-REQ à l'étape 1 (AG-01), UB-CDCT à l'étape 3 (AG-03), UB-AGILE à l'étape 0 ou 1 (AG-11, à confirmer par AG-00) | Registre des exigences provisoire dans `docs/03-Suivi/` ; conventions minimales dans une fiche de tâche en attendant le CdCT | AG-00 | AG-01, AG-03, AG-11 | 0 → 3 | Démarrage de l'étape 1 sans UB-REQ planifié ; démarrage de l'étape 4 sans CdCT |
| RSK-22 | Soumettre au propriétaire du projet les scénarios A, B et C de T-004 (DP-1) et la formule `N_exp = N_inst × f × I` ; exiger dans tout livrable la distinction entre « capacité d'instance démontrée » et « capacité d'expérience calculée » ; signaler au propriétaire du CdCF la formulation « Illimitée » de 10.9.1 (A-14) | Dérogation écrite de passage de l'étape 0 (règles communes section 5) en attendant DP-1 | AG-12 | AG-03, AG-01, AG-00 ; → propriétaire du projet | 0 (DP-1) ; 3 ; 12 ; 14 (mesure de `f`) | DP-1 non tranché à la clôture de l'étape 0 ; tout document affichant une capacité sans mesure ; CCU observé après publication très différent du palier retenu |
| RSK-23 | Soumettre à AG-00 le choix entre les options A et B (T-002 section 8, H-09 (T-002)) et la lecture des critères des étapes 3 et 8 (DP-4, T-004 section 5) ; avec l'option A, tracer l'interprétation au journal des décisions ; garder MemoryStore et Messaging comme options V2 décrites seulement ; avec l'option B, la faire estimer avant toute décision (charge non chiffrée) | Dérogation écrite sur les critères multi-serveurs des étapes 3 et 8 pour la V1 | AG-01 | AG-12, AG-03, AG-00 ; → propriétaire du projet | 0 ; 3 ; 8 ; 12 | Critère « stratégie multi-serveurs » ou « comportement multi-serveurs testé » évalué sans décision préalable ; apparition de MemoryStore, Messaging ou Teleport entre places dans une conception V1 |
| RSK-24 | Sauvegarde par lots et autosave espacée (CTR-PLT-03) ; verrou de session ; **aucune clé écrite par toutes les instances en V1** (T-004, recommandation 1) ; nouvelles tentatives avec temporisation ; compteur de requêtes par type dans le module de sauvegarde (H-04 (T-004), étape 10) ; budget du journal d'administration à intégrer à l'étape 3 ; quotas revérifiés et datés (CTR-ROB-03) ; tout appel à `SetRateLimitForRequestType()` justifié et documenté à l'étape 3 ; mesures de consommation faites hors mode Run de Studio | Réduire la fréquence d'autosave (valeur de configuration) ; étaler la sauvegarde de fermeture si `N_inst` dépasse environ 30 (`[HYP]` à vérifier par H-06 (T-004)) ; mise en file des écritures non critiques ; RSK-06 (restitution manuelle) | AG-12 | AG-03, AG-04, AG-10 | 3 ; 10 ; 12 | Consommation mesurée supérieure à 0,67 écriture/min/joueur (H-04 (T-004)) ; erreurs 301–306 ; erreur de file à la fermeture d'une instance (H-06 (T-004)) ; profil sérialisé > 50 Ko (H-05 (T-004)) ; conception introduisant une clé partagée ; changement des limites publiées |
| RSK-25 | **Proposition de T-004 (recommandation 2), DP-2 ouverte, non tranchée** : garder `N_inst = 20` sans l'augmenter avant mesure ; mesurer SM-4 et TS-MUL-02 en environnement contrôlé dès S11 (voir RSK-34) ; mesurer l'attente aux disques pendant SM-4 (H-07 (T-004)), seuil à fixer à l'étape 1 ; budgets serveur par match | Réduire le nombre de joueurs par serveur ou d'arènes simultanées (décision du propriétaire du projet, D-03) | AG-12 | AG-10, AG-03, AG-04 ; AG-01 (seuil d'attente à l'étape 1) | 3 ; 5 (SM-1) ; 8 (S11) ; 12 | ENF-PERF-004 non tenue en SM-4 (< 50 Hz en moyenne ou chute < 30 Hz plus de 1 s) ; échec de TS-MUL-02 ; attente aux disques au-dessus du seuil fixé ; proposition d'augmenter `N_inst` sans mesure |
| RSK-26 | Prioriser des modes jouables à faible effectif (1v1) ; mesurer le remplissage `f` et l'attente en file après l'Alpha (H-03 (T-004), Analytics, donc D-09) ; documenter en V2 les mécanismes de regroupement (serveurs réservés, ENF-EVO-004) **sans les avancer en V1** sans décision (RSK-23) | Fermer ou fusionner temporairement les files peu remplies (décision de game design, AG-02) ; réduire `N_inst` pour concentrer les joueurs (décision du propriétaire, D-03) | AG-12 | AG-02, AG-03, AG-11 | 3 ; 8 ; 14 (après l'Alpha) | Temps d'attente en file supérieur à un seuil à fixer par AG-02 ; file FFA ou 2v2 rarement lancée après l'Alpha ; `f` observé bas ; CCU inférieur au palier A |
| RSK-27 | Le propriétaire du projet fournit modèle, GPU, RAM et OS de PC-B et MOB-A et précise le rôle de la machine d'audit (D-08) ; fiches appareils par AG-12 | Mobile emprunté (MOB-B) ; mesures PC seules avec la mention « cible mobile non vérifiée » (pas d'acceptation) | AG-12 | AG-00 ; → propriétaire du projet | 0 → 6 | MOB-A non identifié au démarrage de l'étape 6 ; une mesure ENF-PERF faite sur un appareil non référencé |
| RSK-28 | Le propriétaire du projet tranche D-09 ; création ou confirmation du groupe, des rôles et de l'accès Team Create **avant le premier asset ou produit publié**, et avant le pass Supporter de l'Alpha | Republier les assets sous le groupe et les re-référencer (coût en temps) | AG-00 → propriétaire du projet | AG-11, AG-05, AG-07, AG-12 (place de test) | 0 ; avant la première publication d'asset (étapes 5–6) | Premier asset ou produit publié alors que D-09 n'est pas tranché ; D-09 ouvert à la fin de S1 |
| RSK-29 | Liste unique des décisions ouvertes tenue par AG-00 : D-xx, DP-x, options A/B et A-xx ; chaque fiche de tâche cite les décisions dont elle dépend ; revue à chaque passage d'étape ; identifiants à attribuer par AG-00 à H-05 à H-09 (T-002) | Avancer sur l'hypothèse de travail en marquant le livrable « dépend de … », avec un coût de reprise estimé | AG-00 | AG-01 (périmètre), AG-02 (`[EQ]`), AG-12 (capacité) ; → propriétaire du projet | 0 puis chaque passage d'étape | Tâche bloquée par une décision ; D-07 non tranché au démarrage de l'étape 1 ; D-08 ou D-09 non tranchés à la fin de S1 ; DP-1 ou DP-4 non tranché à la clôture de l'étape 0 |
| RSK-30 | Modèle de registre (source, licence, propriétaire, groupe de publication) créé avant le premier asset ; alimentation à chaque ajout | Retrait et remplacement de l'asset non documenté | AG-11 | AG-05, AG-06, AG-07, AG-02 (revue PI) | 0 → 5 | Premier asset intégré sans ligne au registre ; audio retiré par la modération |
| RSK-31 | Module de configuration `[EQ]` prévu dans l'architecture (étape 3) ; règle de revue de code : aucun littéral d'équilibrage | Extraction des valeurs vers la configuration lors d'un sprint de dette technique | AG-03 | AG-02 (valeurs), AG-04, AG-09 | 3 ; 4 | Valeur d'équilibrage trouvée dans le code en revue ou en test |
| RSK-32 | Vérification sur la documentation officielle avant l'alpha (D-10, CTR-ROB-02) ; questionnaire de maturité au jalon Alpha (TRV-05) ; aucun objet aléatoire payant (RG-SHP-02) | Retirer ou adapter l'offre concernée | AG-11 | AG-00 ; → propriétaire du projet | 14 (Alpha S13, V1 S20) | Début de la phase Alpha ou V1 ; changement des conditions DevEx ou des règles de monétisation |
| RSK-33 | Configurer le connecteur (`.claude/notifications.local.json` à partir de l'exemple) sur décision du propriétaire du projet | Envoi manuel de l'email avec mention dans `journal-decisions.md` ; dérogation écrite | AG-00 | AG-11 | 0 | Passage d'étape avec un email au statut BLOQUÉ |
| RSK-34 | Soumettre DP-3 au propriétaire du projet : date de la première mesure SM-4 (S11 selon D-03, S19 selon la roadmap, ou les deux). T-004 recommande un premier passage en S11 (proposition non décidée) | Publier l'Alpha avec une valeur prudente de `N_inst` marquée « non mesurée » (décision du propriétaire) | AG-12 | AG-00, AG-11 (planning) ; → propriétaire du projet | 0 (DP-3) ; 8 (S11) ; 12 (S19) | Fin de S11 sans mesure SM-4 ; préparation de la publication Alpha sans résultat TS-MUL-02 |
| RSK-35 | Inventaire et plan des moyens de test à l'étape 3 (H-15 (T-004)) : clients locaux, bots, place privée ; autorisation écrite du propriétaire (DP-5) ; aucun test sur un serveur public (règle commune 1) | Mesures partielles (moins de 20 clients, complétés par des bots) explicitement déclarées comme telles ; report de l'acceptation d'ENF-PERF-004 | AG-12 | AG-03, AG-10, AG-09 ; → propriétaire du projet (DP-5, D-08, D-09) | 3 (plan) ; 8 ; 12 | Moyen de test non documenté à la clôture de l'étape 3 ; DP-5 non tranché à l'ouverture de l'étape 8 ; SM-4 impossible à reproduire |
| RSK-36 | Documenter à l'étape 3 (sans l'implémenter) l'architecture V2 : pas de file Ranked unique interrogée par toutes les instances, pas de diffusion de toutes vers toutes (T-004, recommandation 5) ; vérifier H-13 (T-004) dans la documentation | Partitionner les files (par exemple par région ou par niveau) ; réduire la fréquence d'interrogation (configuration) | AG-03 | AG-12, AG-10 | 3 (documentation V2) ; étapes 3 à 12 de la V2 | Conception V2 contenant une structure globale unique ; consommation mesurée supérieure à 50 % d'une partition (H-12 (T-004)) ; choix d'un verrou de session par MemoryStore (vérifier alors les limites par clé des hash maps) |
| RSK-37 | Revérifier les pages officielles à l'étape 3 puis à chaque phase de publication (CTR-ROB-03), avec date ; prévoir nouvelles tentatives et gestion de `Flooded` en V2 ; éviter les API dépréciées dans la conception V2 ; tester Marketplace avec des produits de test (H-10 (T-004)) | Contournement documenté par AG-03 si une API disparaît ; limitation du débit de téléportation côté jeu | AG-12 | AG-03, AG-04 | 3 ; 10 (Marketplace) ; étape 8 de la V2 (Teleport) | Publication d'un quota officiel ; retrait de `ReserveServer` ; erreurs `Flooded` ou échecs d'achat non gérés en test |
| RSK-38 | Soumettre à AG-00 puis au propriétaire les ambiguïtés A-03 à A-08 et A-18 avant l'étape 1 (dont la source de référence des dépendances : catalogue 9.3 ou fiches) : contenu Alpha écrit et relié aux IDs (tutoriel, pass Supporter et ses prérequis, MVP simple, FFA), cohérence avec la roadmap 21.2 et 18.3 ; aucune décision prise par AG-01 | Dérogation écrite sur les TS concernés au jalon Alpha ; Alpha publiée sans le pass Supporter (décision du propriétaire) | AG-01 | AG-00, AG-02, AG-11 ; → propriétaire du projet (D-05, D-09) | 0 → 1 ; 14 (Alpha S13) | Démarrage de l'étape 1 avec A-03 à A-08 ou A-18 ouvertes ; sprint S13 planifié sans FON-NAV-013 ni prérequis du pass |
| RSK-39 | Soumettre A-09 et A-10 au propriétaire : soit adapter les scénarios SM et le critère de sortie V1, soit définir le comportement des Must quand un Should glisse ; à intégrer au découpage des exigences de l'étape 1 (dépendances explicites dans UB-REQ) | Dérogation écrite au jalon V1 pour les TS concernés ; maintien des Should requis dans le périmètre V1 (décision du propriétaire) | AG-01 | AG-00, AG-02, AG-12 (scénarios SM) ; → propriétaire du projet | 1 ; 11 ; 14 (V1 S20) | Recours au secours de RSK-11 (Should → V1.x) ; Should dont dépend un Must ou un TS reporté |
| RSK-40 | Signaler au propriétaire que l'option C de D-07 impose de modifier 6.2, 9.3, 14 et DV-06 ; unifier le vocabulaire V1.x et V1.1 ; aucune option n'est tranchée par AG-01 | Si l'option C est retenue sans modification du CdCF : note de périmètre tracée au journal des décisions | AG-01 | AG-00 ; → propriétaire du projet (D-07) | 0 → 1 | D-07 tranché en faveur de l'option C sans mise à jour du CdCF ; terme « V1.1 » employé dans un livrable |
| RSK-41 | Lister A-01, A-02, A-13 et A-16 pour le propriétaire ; priorisation V2 à faire avant son backlog | Classer « à décider » toute demande V2/V3 ambiguë (statut HORS PÉRIMÈTRE par défaut) | AG-01 | AG-00 | 1 (ou au lancement de la V2) | Ouverture du backlog V2 ; demande touchant un élément ambigu |
| RSK-42 | Toujours qualifier les hypothèses par leur document (« H-04 (T-002) ») ; AG-00 attribue des identifiants uniques (D-NN ou autre) aux décisions sans ID | Table de correspondance des identifiants dans le journal des décisions | AG-00 | AG-01, AG-12, AG-11 | 0 | Décision ou email citant un « H-xx » sans document d'origine |
| RSK-43 | À l'étape 3 : l'idempotence repose sur un **historique des reçus traités stocké dans le DataStore** (écriture atomique avec le profil, sous verrou de session), jamais sur la seule mémoire de l'instance ; `PurchaseGranted` n'est renvoyé qu'après la sauvegarde ; le choix entre `ProcessReceipt` et `BindReceiptHandler` est à examiner à l'étape 3 sans changer le CdCF ; ajouter au plan de test un cas « même reçu traité sur deux instances » (CA-SHP-001-2, H-10 (T-004)) | Journalisation des reçus ; correction manuelle du profil par commande d'administration (secours de RSK-06) ; retrait de l'objet attribué en double | AG-10 | AG-04, AG-03, AG-09, AG-12 | 3 (conception) ; 10 (S18, boutique) ; 8 (test multi-instances) | Échec de CA-SHP-001-1 ou CA-SHP-001-2 ; reçu traité deux fois dans les journaux ; conception où l'état « reçu traité » vit seulement en mémoire ; signalement d'objet ou d'Éclats en double |

### 2.3 Écarts de cotation

**RSK-01 à 15 (CdCF)** : aucun. Les 15 risques du CdCF gardent leurs P, I et criticité. Plutôt que de relever leur cotation, l'audit, le périmètre et la capacité ont fait apparaître des **risques distincts** qui affaiblissent leur prévention :

- RSK-13 (collaboration) : sa prévention (Rojo, Git, Team Create) n'est pas en place (RSK-16, RSK-20, RSK-28). Si ces trois risques restent ouverts à la fin de S1, le propriétaire de RSK-13 pourra proposer P = 3 (criticité 6) ; à décider par lui, pas ici.
- RSK-04 (mobile) : non surveillable tant que RSK-27 est ouvert.
- RSK-06 (données) : à relire avec RSK-24 et RSK-43 ; les tests H-06, H-10 et H-11 (T-004) en deviennent des déclencheurs.
- RSK-11 (disponibilité) : aggravé tant que D-07 n'est pas tranché (RSK-29, RSK-40). Son secours « Should → V1.x » entre en conflit avec le critère de sortie V1 (RSK-39).
- RSK-14 (audience) : conduit directement à RSK-26.

**Nouveaux risques révisés en v0.2** :

| ID | v0.1 | v0.2 | Justification |
|---|---|---|---|
| RSK-22 | 3 × 2 = 6 | 3 × 2 = 6 (inchangé) | T-004 exprime une cible, mais aucune n'est choisie (DP-1). P pourra être ramené à 2 quand DP-1 sera tranché ; décision du propriétaire du risque |
| RSK-23 | 3 × 2 = 6 | 3 × 2 = 6 (inchangé) | Options A et B décrites (T-002) ; aucune choisie |
| RSK-24 | 1 × 3 = 3 | 1 × 3 = 3 (inchangé) | **Calcul corrigé** : la v0.1 indiquait environ 10 écritures/min pour 20 joueurs (autosave seule) ; la v0.2 reprend le modèle de T-004 (0,67 écriture/min/joueur, environ 13 écritures/min par instance, environ 3 % du budget d'expérience). Conclusion inchangée |
| RSK-25 | 2 × 3 = 6 | 2 × 3 = 6 (inchangé) | Contenu enrichi (attente aux disques, Max Players non relevé) |
| RSK-26 | 2 × 2 = 4 | **3 × 2 = 6** | T-004 identifie ce cas comme risque principal du scénario A ; lien direct avec RSK-14 (P = 3) |

**v0.3** : aucune recotation. RSK-19, 24, 25, 36, 37, 38 et 39 sont précisés en texte seulement (T-002 r2, T-004 r2, contrôle AG-09). RSK-43 est ajouté (2 × 2 = 4). Le passage de la file Ranked à environ 67 % (f = 0,75) renforce le constat de RSK-36 (« goulot probable ») sans changer sa cotation, puisque le risque reste propre à la V2 et que sa prévention est documentaire.

---

## 3. Risques de criticité ≥ 6, pour décision du propriétaire

| ID | Crit. | Risque (résumé) | Décision ou action attendue | Propriétaire (agent) |
|---|---|---|---|---|
| RSK-02 | 9 | Production d'animations | Confirmer DV-04 et le repli « roster alpha à 2 combattants » | AG-05 |
| RSK-03 | 9 | Latence, coups injustes | Valider les tests de latence dès le 1ᵉʳ sprint de combat | AG-04 |
| RSK-01 | 6 | Propriété intellectuelle | Revue PI de S1 (D-06) | AG-02 |
| RSK-04 | 6 | Performances mobiles | Dépend de D-08 (RSK-27) | AG-10 |
| RSK-07 | 6 | Triche réseau | Contrats des Remotes à l'étape 3 | AG-10 |
| RSK-11 | 6 | Disponibilité de l'équipe | Trancher D-07 (options B ou C ; voir RSK-40) | AG-00 |
| RSK-12 | 6 | Dépendance à l'IA | Conventions dans le CdCT (RSK-21) | AG-04 |
| RSK-14 | 6 | Audience insuffisante | Valider les cibles OBJ-03 à 05 (`[HYP]`, DP-6) | AG-11 |
| RSK-16 | 6 | Pas de dépôt distant | Autoriser la création d'un dépôt distant privé | AG-00 |
| RSK-20 | 6 | Outillage non installé | Installer et déclarer Studio et Rojo sur PC-A et PC-B | AG-03 |
| RSK-21 | 6 | UB-CDCT, UB-AGILE, UB-REQ absents | Valider le plan de rédaction et l'attribution d'UB-AGILE | AG-00 |
| RSK-22 | 6 | Cible de capacité non décidée | Choisir les paliers N_exp parmi les scénarios A, B, C ou d'autres valeurs (DP-1) | AG-12 |
| RSK-23 | 6 | Écart guide / CdCF multi-serveurs | Choisir l'option A ou B (T-002) et la lecture des critères des étapes 3 et 8 (DP-4) | AG-01 |
| RSK-25 | 6 | Capacité d'une instance | Trancher DP-2 (proposition de T-004 : maintenir D-03 comme hypothèse de travail jusqu'à la mesure) | AG-12 |
| RSK-26 | 6 | Instances trop vides pour FFA et 2v2 | Prendre acte du risque au palier Alpha ; arbitrer les replis (files, `N_inst`) le moment venu | AG-12 |
| RSK-27 | 6 | Appareils de référence | Trancher D-08 | AG-12 |
| RSK-28 | 6 | Groupe Roblox | Trancher D-09 | AG-00 |
| RSK-29 | 6 | Hypothèses non tranchées | Calendrier de décision pour D-01 à D-13, DP-1 à DP-6, H-05 à H-09 (T-002) | AG-00 |
| RSK-35 | 6 | Moyens de test de charge | Autoriser et définir l'environnement de test contrôlé (DP-5) | AG-12 |
| RSK-38 | 6 | Alpha incohérente avec le planning | Trancher A-03 à A-08 et A-18 (tutoriel, pass Supporter, MVP simple, FFA, source des dépendances) | AG-01 |
| RSK-39 | 6 | Sortie V1 dépendante de Should | Trancher A-09 et A-10 | AG-01 |

Bilan v0.3 : **21 risques élevés** (8 du CdCF, 13 nouveaux) sur 43 ; aucun nouveau risque de criticité 9. RSK-43 (criticité 4) n'entre pas dans cette liste.

---

## 4. Couverture des catégories et contraintes exigées par la fiche

### 4.1 Catégories minimales (fiche T-003, « Inclus »)

| Catégorie | Risques |
|---|---|
| Capacité et services partagés : quotas DataStore | RSK-24 (et RSK-06) |
| Services partagés sans quota publié, services V2 | RSK-37 (Teleport, Marketplace) ; RSK-36 (MemoryStore, Messaging) |
| Services partagés : cohérence multi-instances des achats | RSK-43 (`ProcessReceipt` sur deux serveurs) |
| Capacité multi-instances | RSK-26 (instances trop vides) ; RSK-23 (écart guide / CdCF) ; RSK-22 (cible sur l'expérience) |
| Capacité par instance et mesure | RSK-25 ; RSK-34 (calendrier) ; RSK-35 (moyens de test) |
| Dépendance à des documents absents (UB-CDCT, UB-AGILE, UB-REQ) | RSK-21 ; références documentaires : RSK-18, RSK-19 |
| Outillage non installé | RSK-20 ; versionnement : RSK-16, RSK-17 |
| Hypothèses non tranchées | RSK-29 (et RSK-11, RSK-22, RSK-25, RSK-27, RSK-28, RSK-32, RSK-34, RSK-40, RSK-42) |
| Périmètre (T-002) | RSK-38 (Alpha), RSK-39 (V1), RSK-40 (D-07 option C), RSK-41 (V2/V3), RSK-23 |
| Propriété intellectuelle | RSK-01, RSK-30 |
| Règles Roblox | RSK-15, RSK-32, RSK-37 |

### 4.2 Contraintes et exigences citées par la fiche

| Réf. | Risques liés |
|---|---|
| CTR-PLT-01 | RSK-03, RSK-09, RSK-20, RSK-21, RSK-23, RSK-25, RSK-37, RSK-43 |
| CTR-PLT-02 | RSK-02 |
| CTR-PLT-03 | RSK-06, RSK-22, RSK-24 |
| CTR-PLT-04 | RSK-28, RSK-30 |
| CTR-EQP-01 | RSK-11 |
| CTR-EQP-02 | RSK-12, RSK-20 |
| CTR-EQP-03 | RSK-02 |
| CTR-BUD-01 | RSK-02, RSK-16, RSK-20, RSK-30, RSK-35 |
| CTR-MAT-01 | RSK-13, RSK-16, RSK-20, RSK-27, RSK-35 |
| CTR-PI-01 | RSK-01 |
| CTR-PI-02 | RSK-01, RSK-02, RSK-30 |
| CTR-PI-03 | RSK-01, RSK-15, RSK-30 |
| CTR-PI-04 | RSK-01, RSK-14 |
| CTR-PI-05 | RSK-01 |
| CTR-ROB-01 | RSK-01, RSK-15, RSK-32 |
| CTR-ROB-02 | RSK-15, RSK-28, RSK-32 |
| CTR-ROB-03 | RSK-15, RSK-32, RSK-37 |
| ENF-SEC-001, ENF-SEC-002 | RSK-07 |
| ENF-SEC-003 | RSK-06, RSK-24 |
| ENF-SEC-004 | RSK-06, RSK-24, RSK-37, RSK-43 |
| ENF-PERF-004 | RSK-22, RSK-25, RSK-27, RSK-34, RSK-35 |
| OBJ-06 | RSK-06, RSK-24, RSK-43 |
| OBJ-07 | RSK-07, RSK-14, RSK-32, RSK-43 |

---

## 5. Hypothèses et décisions signalées (non tranchées)

| Réf. | Sujet | Risques concernés | À trancher par |
|---|---|---|---|
| D-03 `[HYP]` | 20 joueurs par serveur | RSK-22, RSK-24, RSK-25, RSK-26, RSK-34 | Propriétaire du projet ; mesure prévue en S11 (voir DP-3) |
| D-05 `[HYP]` | Prix en Robux (pass Supporter de l'Alpha) | RSK-38 | Propriétaire du projet, au jalon Alpha |
| D-06 | Noms et designs définitifs des combattants (revue PI S1) | RSK-01 | Propriétaire du projet |
| D-07 | Recalage du planning (options B ou C) | RSK-11, RSK-29, RSK-40 | Propriétaire du projet |
| D-08 | Appareils de référence (PC-B, MOB-A) | RSK-04, RSK-27, RSK-35 | Propriétaire du projet |
| D-09 `[HYP]` | Groupe Roblox commun | RSK-28, RSK-30, RSK-13, RSK-35, RSK-38 | Propriétaire du projet |
| D-10 | Éligibilité DevEx | RSK-32 | Propriétaire du projet |
| D-11 | Rôles Scrum (qui installe quoi, sur quel PC) | RSK-20, RSK-21 | Propriétaire du projet |
| OBJ-03 à OBJ-05 `[HYP]` (DP-6) | Cibles de rétention, de session (base du calcul H-04 (T-004)) et de monétisation | RSK-14, RSK-22, RSK-24 | Propriétaire du projet |
| DP-1 (T-004) | Cible N_exp par palier (scénarios A, B, C) | RSK-22 | Propriétaire du projet |
| DP-2 (T-004) | Maintien de N_inst = 20 jusqu'à la mesure | RSK-25 | Propriétaire du projet |
| DP-3 (T-004) | Date de la première mesure de D-03 (S11 ou S19) | RSK-34 | Propriétaire du projet |
| DP-4 (T-004) / H-09 (T-002) | Option multi-serveurs A ou B et lecture des critères des étapes 3 et 8 | RSK-23, RSK-26 | AG-00, puis propriétaire du projet |
| DP-5 (T-004) | Autorisation et moyens d'un environnement de test contrôlé | RSK-35 | Propriétaire du projet |
| A-03 à A-08, A-18 (T-002 r2) | Contenu de l'Alpha (tutoriel, pass Supporter, MVP simple, FFA, exigences implicites, dépendances 9.3 ou fiches) | RSK-38 | Propriétaire du projet |
| A-09, A-10 (T-002) | Sortie V1 et Must dépendants de Should ou Could | RSK-39 | Propriétaire du projet |
| A-11, A-17 (T-002) | Option C de D-07 et définition de la V1 | RSK-40 | Propriétaire du projet |
| A-14 (T-002) | Capacité « Illimitée » des serveurs réservés (10.9.1) | RSK-22 | Propriétaire du CdCF |
| A-01, A-02, A-13, A-16 (T-002) | Périmètre V2/V3 | RSK-41 | Propriétaire du projet |
| H-05 à H-09 (T-002), sans D-NN | Battle pass, console, voix, contenu V3, option multi-serveurs | RSK-29, RSK-42 | AG-00 (attribution d'identifiants), puis propriétaire du projet |
| Sans ID | CdCF de référence unique (`docs/01-CdCF/` ou `.docx` racine) | RSK-18 | Propriétaire du projet |
| Sans ID | Création d'un dépôt distant | RSK-16 | Propriétaire du projet |

---

## 6. Limites et suite

- Cotations des nouveaux risques **non mesurées** (aucun code, aucun test de charge). Le calcul de RSK-24 reprend celui de T-004 sans le refaire ; il n'a pas valeur de preuve.
- Les contributeurs AG-03 et AG-12 n'ont pas relu les cotations des risques techniques et de capacité (RSK-16, 20, 22 à 26, 34 à 37, 43).
- La v0.3 s'aligne sur T-002 r2 et T-004 r2. Toute révision ultérieure de ces rapports devra être répercutée ici.
- RSK-43 s'appuie sur la lecture de la référence MarketplaceService faite par AG-12 (T-004 r2) ; AG-01 ne l'a pas relue lui-même.

## 7. Auto-contrôle (ne vaut pas validation ; contrôle indépendant par AG-09)

| # | Critère de la fiche | Où |
|---|---|---|
| 1 | 15 / 15 RSK repris avec P, I, criticité identiques | 1.1 ; écarts : 2.3 (aucun pour RSK-01 à 15) |
| 2 | Propriétaire, prévention, secours, étape pour chaque risque | 1.1 + 1.2 (RSK-01 à 15) ; 2.2 (RSK-16 à 43) |
| 3 | Risque multi-instances et risque de quotas de services partagés | RSK-26, RSK-23, RSK-25, RSK-43 ; RSK-24, RSK-36, RSK-37 |
| 4 | Source de chaque nouveau risque (T-001, T-002 ou T-004) | Colonne « Source » de 2.1 |
| 5 | Criticité ≥ 6 listée à part | Section 3 (21 risques) |
