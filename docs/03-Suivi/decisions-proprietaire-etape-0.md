# Décisions du propriétaire — étape 0 « Cadrage et audit »

| Champ | Valeur |
|---|---|
| Tenu par | AG-00 |
| Date | 14/12/2026 |
| Sources | `docs/03-Suivi/rapports/etape-0-inventaire-audit.md` (T-001), `etape-0-perimetre-v1-v2-v3.md` r2 (T-002), `etape-0-registre-risques.md` v0.3 (T-003), `etape-0-hypotheses-capacite.md` r2 (T-004) ; contrôles AG-09 `T-00X-controle-AG-09.md` |
| Statut | Section 1 tranchée par le propriétaire le 15/12/2026. Les autres décisions restent **ouvertes** ; en mode accéléré, le défaut du CdCF ou la proposition des agents s'applique comme hypothèse de travail réversible (`docs/02-Agents/03-plan-accelere.md` §6). Aucune n'est tranchée par les agents. La colonne « Décision du propriétaire » est réservée au propriétaire. |

Ce document ne modifie pas le CdCF. Les « propositions des agents » sont des propositions, pas des décisions. Une décision du propriétaire est reportée par AG-00 dans `docs/03-Suivi/journal-decisions.md`.

---

## 0. Conventions d'identifiants

### 0.1 Identifiants D-14 à D-22 (suivi, hors CdCF)

L'annexe A du CdCF s'arrête à D-13. AG-00 poursuit la numérotation **dans ce document uniquement**. Si le propriétaire intègre ces décisions au CdCF, il conserve ces numéros pour éviter les collisions.

| ID | Objet | Ancienne référence |
|---|---|---|
| D-14 | Battle pass V3 `[HYP]` | H-05 (T-002) |
| D-15 | Console V3 `[HYP]` | H-06 (T-002) |
| D-16 | Voix de personnages V3 `[HYP]` | H-07 (T-002) |
| D-17 | Contenu V3 dans son ensemble | H-08 (T-002) |
| D-18 | Option multi-serveurs en V1 et lecture des critères des étapes 3 et 8 | H-09 (T-002) = DP-4 (T-004) = options A / B (T-002 §8.3) |
| D-19 | CdCF de référence unique | E-07 (T-001) ; RSK-18 |
| D-20 | Dépôt Git distant | E-03 (T-001) ; RSK-16 |
| D-21 | Fusion de la branche `agents-ia` dans `main` | E-04 (T-001) ; RSK-17 |
| D-22 | Configuration des emails (connecteur, destinataires, mode) | `docs/02-Agents/02-emails.md` ; RSK-33 |

### 0.2 Doublon H-xx entre T-002 et T-004 (RSK-42)

T-002 et T-004 numérotent tous deux leurs hypothèses H-01, H-02… avec des contenus différents. Règle : **toujours écrire « H-xx (T-002) » ou « H-xx (T-004) »**. Un « H-xx » sans document d'origine n'est pas recevable dans une fiche, un email ou le journal.

| Référence | Correspondance |
|---|---|
| H-01 (T-002) | D-01 |
| H-02 (T-002) | D-02 |
| H-03 (T-002) | D-04 |
| H-04 (T-002) | D-07 |
| H-05 à H-09 (T-002) | D-14 à D-18 |
| H-01 à H-15 (T-004) | Hypothèses de **mesure** (capacité, quotas), vérifiées aux étapes indiquées dans T-004 §6. Ce ne sont pas des décisions du propriétaire (voir 4.2). |
| DP-1 à DP-6 (T-004) | Identifiants conservés. DP-4 (T-004) = D-18. |

---

## 1. Décisions bloquantes pour l'étape 0

L'étape 0 ne passe pas tant que ces décisions ne sont pas prises ou qu'une dérogation écrite du propriétaire ne les remplace pas.

| ID | Question | Options | Proposition des agents | Motif du blocage | Source | Décision du propriétaire |
|---|---|---|---|---|---|---|
| DP-1 | Quelle cible de joueurs simultanés sur toute l'expérience (N_exp) pour chaque palier : Alpha, V1, objectif ? | Scénario A 100 CCU ; B 1 000 CCU ; C 10 000 CCU ; autres valeurs. N_inst reste 20 `[HYP]` dans tous les cas. | AG-12 : Alpha = A et V1 = B comme cibles de dimensionnement ; C comme contrôle de conception seulement, pas comme objectif de fréquentation. | Critère de passage « cible de capacité exprimée sur toute l'expérience, pas par instance » | T-004 §4.2, §7.1, §8 ; T-003 RSK-22 ; T-004-controle §4 | **TRANCHÉE 15/12/2026** : Alpha = 100 CCU (scénario A), V1 = 1 000 CCU (scénario B). C = contrôle de conception seulement. |
| D-18 | En V1, « multi-serveurs » veut-il dire des instances indépendantes (option A) ou une coordination inter-serveurs (option B) ? Comment lire les critères des étapes 3 et 8 ? | A : instances indépendantes, conforme à DV-09 ; les critères des étapes 3 et 8 sont lus comme « plusieurs instances sans conflit », avec une interprétation écrite tracée au journal. B : serveurs réservés, file globale, téléportation en V1 ; c'est un changement de périmètre (E6), avec modification de DV-09, de la section 7 et de 10.9.1. | T-002 : aucune (neutre). AG-12 (T-004 §7.4) : lecture A, « à confirmer avec T-002 ». | Critère « périmètre V1/V2/V3 clair » ; déclencheur RSK-29 « DP-1 ou DP-4 non tranché à la clôture de l'étape 0 » | T-002 §8, §9 (H-09 (T-002)) ; T-004 §5, §7.4, §8 (DP-4) ; T-003 RSK-23 | **TRANCHÉE 15/12/2026** : option A. Hébergement sur les serveurs Roblox standards, instances indépendantes (DV-09 inchangé). Critères des étapes 3 et 8 lus comme « plusieurs instances sans conflit ». |
| D-07 | Recalage du planning : 1 150 h de charge détaillée contre 850 h dans la synthèse initiale. | Hypothèse du CdCF : Must conservé, V1 ≈ 9 mois à 30 h/semaine. D-07 option B : 20 h/semaine chacun, V1 ≈ 7 mois. D-07 option C : V1 réduite (Shade Lord, FFA, contenu MVP en « V1.1 »), ≈ 8 mois. L'option C reporte des Must (voir A-11). | Aucune. | Critère « périmètre V1 clair » : l'option C change le contenu Must de la V1. Déclencheur RSK-29 : D-07 non tranchée au démarrage de l'étape 1. | CdCF annexe A ; T-002 §9 (H-04 (T-002)), A-11, A-17 ; T-003 RSK-11, RSK-40 | **TRANCHÉE 15/12/2026** : planning accéléré, livraison au plus tôt (2 à 4 semaines), par vagues : Alpha jouable d'abord, puis reste de la V1. Voir `docs/02-Agents/03-plan-accelere.md`. |
| D-19 | Quel est le CdCF de référence unique ? | `docs/01-CdCF/` (UB-CDCF v0.1) seule référence, le `.docx` racine étant archivé ou rangé comme document source ; autre choix. Rien n'est supprimé sans autorisation. | AG-03 (E-07) : confirmer `docs/01-CdCF/` comme seule référence. | Règle commune 1 : le CdCF est la référence de l'étape 1. Les deux fichiers ont des empreintes différentes (T-001 annexe A.6). | T-001 §6 E-07 ; T-003 RSK-18 | **TRANCHÉE 15/12/2026** : `docs/01-CdCF/` seule référence. Le `.docx` racine est archivé dans `docs/00-Sources/` (non supprimé). |
| E-06 | Le CdCF v0.1 « À valider » est-il validé ? | Validé en l'état ; validé avec corrections (par exemple les incohérences de la section 2 ci-dessous) ; non validé. | AG-03 (E-06) : obtenir la validation ou les corrections avant l'étape 1. | Prérequis au démarrage de l'étape 1 (roadmap 21, S1). | T-001 §6 E-06 ; T-003 RSK-19 | **TRANCHÉE 15/12/2026** : CdCF v0.1 validé en l'état. |

---

## 2. Incohérences du CdCF à arbitrer

Aucune n'est tranchée. Les options reprennent les constats des sources ; elles ne constituent pas une recommandation, sauf mention dans la colonne « Proposition ». Échéance générale proposée par AG-00 : avant la fin de l'étape 1 (découpage UB-REQ), sauf mention contraire.

| ID | Question | Options | Proposition des agents | Échéance | Source | Décision du propriétaire |
|---|---|---|---|---|---|---|
| A-01 | Les skins à VFX dédiés sont-ils en V2 (6.1) ou en V3 (21.5) ? | V2 ; V3 | Aucune | Avant le backlog V2 | T-002 §7 A-01 ; RSK-41 | |
| A-02 | Les saisons Ranked sont-elles en V2 (FON-PVP-010, 10.9.2) ou en V3 (FON-PRG-010) ? | V2 avec PVP-010 ; V3 avec PRG-010 ; scinder (titres en V2, remise à zéro en V3) | Aucune | Avant le backlog V2 | T-002 §7 A-02 ; RSK-41 | |
| A-03 | Le tutoriel (NAV-013, Should, V1.x) est exigé par TS-FON-01 et TS-FON-05 pour sortir de l'Alpha. Que faire ? | Avancer NAV-013 à l'Alpha ; retirer le tutoriel des TS de l'Alpha ; dérogation écrite au critère de sortie Alpha | Aucune | Étape 1 | T-002 §7 A-03 ; RSK-38 | |
| A-04 | Quel est le contenu du pass Supporter à l'Alpha (SHP-003), alors que SHP-001 et la boutique sont prévus en S18 ? | Pass Alpha réduit, contenu à définir ; avancer SHP-001 ; reporter SHP-003 après S18 | Aucune (lié à D-05 et D-09) | Étape 1, avant S13 | T-002 §7 A-04 ; RSK-38 | |
| A-05 | Le « combat complet » de l'Alpha inclut-il la parade (CBT-004) et les combos aériens (CBT-009), tous deux Should ? | Oui ; non ; l'un des deux | Aucune | Étape 1 | T-002 §7 A-05 ; RSK-38 | |
| A-06 | Que contient le « MVP simple » de l'Alpha (MVP-002 dépend de MVP-003, prévu en S16–S17) ? | Animation par défaut seulement (exemple cité par T-002) ; autre contenu à définir | Aucune | Étape 1 | T-002 §7 A-06 ; RSK-38 | |
| A-07 | Le FFA (PVP-007) fait-il partie de l'Alpha ? | Oui ; non (lié à D-07 option C) | Aucune | Étape 1 | T-002 §7 A-07 ; RSK-38 | |
| A-08 | Le contenu implicite de l'Alpha (PVP-004 dépend de XP, statistiques et Éclats prévus en S18) est-il accepté ? | Écrire la liste implicite (T-002 §6) dans le périmètre Alpha ; versions partielles ; suivre les dépendances du 9.3 | Aucune | Étape 1 | T-002 §6, §7 A-08 ; RSK-38 | |
| A-09 | La sortie V1 (« tous les TS réussis ») dépend de deux Should (PVP-008 2v2, HUB-005 destruction) via SM-2 à SM-4. Que faire ? | Adapter les scénarios SM et le critère de sortie V1 ; maintenir ces Should dans la V1 ; dérogation écrite au jalon V1 | AG-01 (RSK-39) : soumettre au propriétaire et rendre les dépendances explicites dans UB-REQ | Étape 1 | T-002 §7 A-09 ; T-003 RSK-39 | |
| A-10 | Que deviennent les Must qui dépendent de Should ou Could (RG-PRG-06 titres, MVP-003 « Rares », sources d'Éclats de PRG-008 ; SKN-002 de façon partielle) si ces Should glissent ? | Définir le comportement des Must sans le Should ; maintenir les Should concernés en V1 | AG-01 (RSK-39), comme pour A-09 | Étape 1 | T-002 §7 A-10 ; T-003 RSK-39 | |
| A-11 | Vocabulaire « V1.x » (6.2, 14) ou « V1.1 » (D-07) ; l'option C de D-07 contredit « V1 = toutes les Must » et DV-06. | Unifier le terme ; si l'option C de D-07 est retenue, modifier 6.2, 9.3, 14 et DV-06 | Aucune | Avec D-07 | T-002 §7 A-11 ; RSK-40 | |
| A-13 | Les échanges entre joueurs sont « V3 éventuellement », sans ID. | V3 ; non prévu | Aucune | Avant la planification V3 | T-002 §7 A-13 ; RSK-41 | |
| A-14 | La capacité des serveurs réservés est dite « Illimitée » (10.9.1), ce que contredit la règle commune 2. | Corriger la formulation du CdCF (par exemple « non mesurée ») ; la conserver | T-002 : formulation à corriger par le propriétaire | Révision du CdCF (E-06) | T-002 §7 A-14 ; RSK-22 | |
| A-15 | Le tournoi V3 (PVP-014) suppose un serveur dédié ; ENF-EVO-004 (V1) demande que le gestionnaire de match soit réutilisable en serveur réservé. | Confirmer que ENF-EVO-004 = préparation sans implémentation en V1 ; autre lecture | Aucune (lié à D-18) | Avec D-18 | T-002 §7 A-15 | |
| A-17 | Charge Must 948 h + 202 h transverse = 1 150 h, contre 850 h annoncées. | Voir D-07 | — | Avec D-07 | T-002 §7 A-17 ; RSK-40 | (voir D-07) |
| A-18 | Les dépendances du 9.3 et celles des fiches diffèrent (PVP-004, MVP-002). Quelle source fait foi ? | Le 9.3 ; les fiches ; aligner les deux dans le CdCF | T-002 s'appuie sur les fiches, sans recommandation | Étape 1 | T-002 §7 A-18 ; T-002-controle AN-06 ; RSK-38 | |
| DP-3 | Incohérence C-6 : D-03 prévoit la mesure de la capacité d'instance en S11, la roadmap place SM-1 à SM-4 en S19. Quand faire la première mesure ? | S11 ; S19 ; les deux | AG-12 (T-004 §7.3) : premier passage SM-4 en S11 (étape 8), en plus de S19 | Étape 3 (plan de test) | T-004 §1 C-6, §7.3, §8 ; RSK-34 | |

A-12 (« V2 / V3 » regroupé en section 7) est une information, résolue par ID dans le 9.3 : aucune décision requise. A-16 est traitée en section 5.

---

## 3. Organisation et outillage

| ID | Question | Options | Proposition des agents | Échéance | Source | Décision du propriétaire |
|---|---|---|---|---|---|---|
| D-20 | Faut-il créer un dépôt Git distant ? Tout l'historique n'existe que sur une machine. | Dépôt distant privé partagé par les deux membres ; rester en local | AG-03 (E-03) : dépôt distant privé (risque RSK-16, criticité 6) | Au plus tôt, avant tout code (étape 4) | T-001 §6 E-03 ; RSK-16 | |
| D-21 | Faut-il fusionner la branche `agents-ia` dans `main` ? Les fiches, rapports et fichiers de suivi ne sont pas commités. | Revue, commit puis fusion ; garder la branche séparée ; commit sans fusion | AG-03 (E-04) : revue, puis commit et fusion, sur décision d'AG-00 et du propriétaire. Aucun commit sans autorisation. | Avant l'étape 1 | T-001 §6 E-04 ; RSK-17 | |
| D-22 | Quelle configuration pour les emails obligatoires ? | Créer `.claude/notifications.local.json` (destinataires, mode `draft` ou `send`), autoriser le connecteur Gmail, faire un envoi de test tracé au journal ; ou continuer sans email (traçabilité par le journal seul) | Aucune. Prérequis décrits dans `02-emails.md`. | Avant l'email E7 de clôture de l'étape 0 | `docs/02-Agents/02-emails.md` ; T-003 RSK-33 | |
| D-11 | Rôles Scrum : qui installe et déclare les outils, et sur quel PC ? | Confirmer l'hypothèse de l'annexe A ; la modifier | Aucune | Fin de S1 | T-001 §7 ; RSK-20, RSK-21 | |
| D-08 | Quels sont les appareils de référence (PC-B, MOB-A) ? Quel est le rôle de la machine d'audit (HP mt46, ≈ 7,3 Gio de RAM) ? | Fournir modèles, GPU, RAM, OS ; désigner MOB-A | Aucune | Fin de S1 (déclencheur RSK-29) | T-001 §5, E-12 ; RSK-27 ; T-004 H-09 (T-004), H-15 (T-004) | |
| D-09 | Le jeu est-il publié depuis un groupe Roblox commun ? | Groupe commun (hypothèse du CdCF) ; compte personnel | Aucune | Fin de S1 (déclencheur RSK-29) ; conditionne le pass Supporter (A-04) et DP-5 | T-001 §5, E-11 ; RSK-28 | |
| E-05 | Plan de rédaction des documents liés absents : UB-REQ (étape 1), UB-CDCT (étape 3), UB-AGILE (étape 0 ou 1). | Valider le plan ; le modifier | AG-03 (E-05) : ce plan ; UB-AGILE proposé à AG-11, attribution à confirmer par AG-00 | Avant l'étape 1 (UB-REQ) | T-001 §4, E-05 ; RSK-21 | |
| E-08 | Le guide des agents v1.1 (PDF) doit-il être versionné ? | Le versionner (par exemple `docs/02-Agents/sources/`) ; le référencer seulement | Aucune | Avec D-21 | T-001 §6 E-08 ; RSK-18 | |
| E-02 | Action du propriétaire (pas un arbitrage) : déclarer les versions de Roblox Studio, Rojo et des extensions installées sur PC-A et PC-B. | — | AG-03 (E-02, E-16) | S1 | T-001 §2, E-02, E-16 ; RSK-20 | |

---

## 4. Hypothèses à confirmer

### 4.1 Hypothèses du CdCF et de T-004

| ID | Question | Options | Proposition des agents | Échéance | Source | Décision du propriétaire |
|---|---|---|---|---|---|---|
| D-01 | Langue de l'interface : anglais et français, anglais par défaut ? | Confirmer ; autre choix | Aucune | Étape 1 | CdCF annexe A ; T-002 H-01 (T-002) | |
| D-02 | Accès aux combattants : tous gratuits en V1 ; modèle V2 à décider ? | Confirmer ; autre choix (modèle V2 : gratuit, Éclats, ou Éclats + Robux) | Aucune | Étape 1 (V1) ; avant le backlog V2 (modèle V2) | CdCF annexe A ; T-002 H-02 (T-002) | |
| D-03 / DP-2 | 20 joueurs par instance : maintenu comme hypothèse de travail jusqu'à la mesure ? | Oui ; autre valeur | AG-12 (T-004 §7.2) : garder N_inst = 20 jusqu'à la mesure SM-4 / TS-MUL-02 | Étape 3 | CdCF annexe A ; T-004 §8 DP-2 ; RSK-25 | |
| D-04 | Éclats non achetables en Robux en V1 ? | Confirmer ; autre choix | Aucune | Étape 1 | CdCF annexe A ; T-002 H-03 (T-002) | |
| D-12 | Direction artistique du hub « cité-arène », fin de journée ? | Confirmer ; autre thème | Aucune | Étape 2 | CdCF annexe A | |
| D-13 | Touche de dash sur PC : E par défaut, choix E / Q au premier lancement ? | Confirmer ; autre choix | Aucune | Étape 2 | CdCF annexe A | |
| DP-6 | OBJ-03 à OBJ-05 (rétention D1 ≥ 15 %, session ≥ 12 min, payeurs ≥ 1 %) sont-ils confirmés comme indicateurs ? OBJ-04 sert de base au calcul H-04 (T-004). | Oui ; autres valeurs | Aucune | Étape 1 | T-004 §8 DP-6 ; RSK-14 | |
| RSK-02 | Confirmer DV-04 et le repli « roster Alpha à 2 combattants » (risque de criticité 9). | Confirmer ; autre repli | Registre T-003 §3 (risque porté par AG-05) | Étape 1 | T-003 §3 RSK-02 | |
| RSK-26 | Prendre acte du risque d'instances trop vides pour le FFA et le 2v2 au palier Alpha ; replis à arbitrer le moment venu. | Prise d'acte ; autre traitement | Registre T-003 §3 (risque porté par AG-12) | Étape 3 | T-003 §3 RSK-26 ; T-004 §4.2 | |

### 4.2 Hypothèses de mesure (pour information, pas de décision du propriétaire)

H-01 à H-15 (T-004) sont vérifiées par mesure, aux étapes et selon les scénarios indiqués en T-004 §6 (SM-1 à SM-4, TS-MUL-02, étapes 5, 8, 10 et 12). Elles ne demandent pas de décision, sauf DP-5 pour les moyens de test (section 5). H-03 (T-004) (remplissage f ≈ 0,75) ne pourra être mesurée qu'après publication.

---

## 5. Décisions différées, avec échéance

| ID | Question | Options | Proposition des agents | Échéance | Source | Décision du propriétaire |
|---|---|---|---|---|---|---|
| D-05 | Prix en Robux (emote 49–79, MVP 99, skin 149, pass 199) | Confirmer ; ajuster (configuration) | Aucune | Jalon Alpha (S13), selon le CdCF | CdCF annexe A ; A-04 ; RSK-38 | |
| D-06 | Noms et designs définitifs des 3 combattants (revue PI) | Confirmer les noms de travail ; renommer ou redessiner | Aucune | Revue PI en S1, selon le CdCF | CdCF annexe A ; RSK-01 | |
| D-10 | Éligibilité DevEx | Vérifier sur la documentation officielle Roblox | Aucune | Avant l'Alpha, selon le CdCF | CdCF annexe A ; RSK-32 | |
| DP-5 | Autorisation et moyens d'un environnement de test contrôlé (place privée, propriété du jeu, nombre de clients et de bots) | À définir | Aucune | Plan à l'étape 3 ; décision avant l'étape 12 ; dépend de D-08 et D-09 | T-004 §8 DP-5, H-15 (T-004) ; RSK-35 | |
| E-15 | Outillage gratuit de qualité de code (lint, formatage, LSP Luau), non exigé par le CdCF | Adopter la proposition du CdCT ; refuser | AG-03 : proposition dans le CdCT (CTR-BUD-01) | Étape 3 | T-001 §6 E-15 | |
| D-14 | Battle pass en V3 `[HYP]` | Confirmer en V3 ; non prévu | Aucune | Avant la planification V3 (après V1, S20) | T-002 §9 H-05 (T-002) ; CdCF 6.1 | |
| D-15 | Console en V3 `[HYP]` | Confirmer en V3 ; non prévu | Aucune | Avant la planification V3 | T-002 §9 H-06 (T-002) ; CdCF 6.1 | |
| D-16 | Voix de personnages en V3 `[HYP]` (contrainte CTR-PI-03) | Confirmer en V3 ; non prévu | Aucune | Avant la planification V3 | T-002 §9 H-07 (T-002) ; CdCF 7 | |
| D-17 | Contenu V3 dans son ensemble (univers « comics », hub saisonnier, collections saisonnières, contenus limités, échanges ; 5 IDs V3) | Confirmer ; réduire ; reporter | Aucune | Avant la planification V3 | T-002 §9 H-08 (T-002), §3.5, §5 ; A-13 | |
| A-16 | Priorisation interne de la V2 (les exigences V2 et V3 n'ont pas de MoSCoW) | Prioriser avant le backlog V2 | Aucune | Avant le backlog V2 | T-002 §7 A-16 ; RSK-41 | |

---

## 6. Risques de criticité ≥ 6 (T-003 §3) : renvois

| Risque | Décision correspondante |
|---|---|
| RSK-01 | D-06 |
| RSK-02 | Section 4.1 |
| RSK-03, RSK-07, RSK-12, RSK-20 | Actions d'agents aux étapes 3 et 6, sans décision du propriétaire (RSK-20 : déclaration E-02) |
| RSK-04, RSK-27 | D-08 |
| RSK-11, RSK-40 | D-07 |
| RSK-14 | DP-6 |
| RSK-16 | D-20 |
| RSK-21 | E-05 |
| RSK-22 | DP-1 |
| RSK-23 | D-18 |
| RSK-25 | D-03 / DP-2 |
| RSK-26 | Section 4.1 |
| RSK-28 | D-09 |
| RSK-29 | Ensemble de ce document |
| RSK-35 | DP-5 |
| RSK-38 | A-03 à A-08, A-18 |
| RSK-39 | A-09, A-10 |
