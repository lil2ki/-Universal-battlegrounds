# Étape 0 — Périmètre V1 / Alpha / V1.x / V2 / V3

| Champ | Valeur |
|---|---|
| Tâche | T-002 (`docs/03-Suivi/taches/T-002.md`) |
| Exigences liées | CdCF 6.1, 6.2, 7, 9.3, 14, 21.2, 21.5, 18.2, 18.3 ; OBJ-01, OBJ-02, OBJ-07 ; DV-06, DV-07, DV-09, DV-11 ; D-01, D-02, D-04, D-07 ; FON-PVP-010 à 015, FON-CHR-005, FON-PRG-009, FON-PRG-010 |
| Auteur | AG-01 (analyste fonctionnel / PO) |
| Date | 14/12/2026 |
| Source unique | `docs/01-CdCF/` (UB-CDCF v0.1, « Brouillon — À valider »), lu sans modification. Rapport T-001 (`etape-0-inventaire-audit.md`, écarts E-13 et E-14). Guide des agents, via `docs/02-Agents/01-etapes.md`. |
| Statut | prêt pour validation (non auto-validé : contrôle AG-09, puis décision AG-00) |
| Révision | r2 du 14/12/2026 : corrections AN-01 à AN-04 et ajout d'AN-06 (A-18), à la suite du contrôle AG-09 (`T-002-controle-AG-09.md`) |

Règles suivies dans ce document :

- **Aucune exigence n'est ajoutée, supprimée ou repriorisée.** Les versions et priorités MoSCoW sont recopiées du catalogue 9.3 et de la section 14.
- Les éléments du CdCF **sans identifiant `FON-*`** sont listés comme tels (section 5) et ne reçoivent pas de nouvel ID.
- Les ambiguïtés sont signalées avec leur source (fichier et section). Elles ne sont **pas tranchées**.

Fichiers CdCF cités (préfixe `docs/01-CdCF/` omis) :

| Abréviation | Fichier |
|---|---|
| `01-pres` | `01-presentation-perimetre-acteurs.md` (3 à 8) |
| `02-bes` | `02-besoins-fonctionnels.md` (9) |
| `03-nav` | `03-fonctionnalites-navigation-controles.md` (10.0 à 10.2) |
| `04-hub` | `04-fonctionnalites-hub-combat-dash.md` (10.3 à 10.5) |
| `05-chr` | `05-fonctionnalites-combattants-ultimes.md` (10.6 à 10.8) |
| `06-pvp` | `06-fonctionnalites-pvp-mvp.md` (10.9, 10.10) |
| `07-cos` | `07-fonctionnalites-cosmetiques-progression-boutique.md` (10.11 à 10.16) |
| `09-mos` | `09-regles-moscow-parcours-maquettes.md` (13 à 16) |
| `10-enf` | `10-enf-acceptation-contraintes-risques.md` (17 à 20) |
| `11-road` | `11-roadmap-glossaire-decisions.md` (21, 22, annexe A) |

---

## 1. Définition des versions et jalons (d'après le CdCF)

| Version / jalon | Définition CdCF | Source |
|---|---|---|
| **Alpha publique** | Jalon intermédiaire de la V1. Contenu minimal : hub, Training, 2 combattants (Rubber Brawler, Void Sorcerer), combat complet, dash, 1v1 via disques, écran de fin et MVP simple, sauvegarde, contrôles mobiles, pass Supporter. Sortie : exigences du périmètre alpha acceptées et TS « Alpha » réussis. | `01-pres` 6.2 ; `10-enf` 18.3 ; DV-11 ; OBJ-01 |
| **V1** | « Toutes les exigences **Must** du catalogue (section 9) ». Sortie : toutes les Must acceptées, **tous** les TS réussis, aucun bug bloquant ni majeur, registre des assets complet. | `01-pres` 6.2 ; `10-enf` 18.3 ; OBJ-02 |
| **V1.x** | « Exigences **Should** non livrées en V1 ». | `01-pres` 6.2 ; `09-mos` 14 |
| **V2** | Expansion. Voir 6.1 et 21.5. | `01-pres` 6.1 ; `11-road` 21.5 |
| **V3** | Vision long terme. Voir 6.1 et 21.5. | `01-pres` 6.1 ; `11-road` 21.5 |

Remarques :

- Le catalogue 9.3 n'emploie que **trois valeurs de version** : V1, V2, V3. Alpha et V1.x ne sont pas des valeurs de la colonne « Version ». Ce sont des jalons définis en 6.2. Le tableau de la section 2 classe donc chaque ID dans **une seule** version (colonne 9.3) et donne en colonnes séparées son rattachement au jalon Alpha et son créneau dans la roadmap.
- Les exigences V2 et V3 n'ont **pas de priorité MoSCoW** propre : la colonne 9.3 vaut « — » et la section 14 les regroupe en « Won't (V1) ». Aucune priorisation à l'intérieur de V2 ou V3 n'existe dans le CdCF.

---

## 2. Classement de toutes les exigences `FON-*` du catalogue 9.3

Légende des colonnes :

- **Version** et **MoSCoW** : valeurs recopiées du 9.3 (classement unique).
- **Alpha** :
  - « 6.2 » : élément cité dans 6.2 ;
  - « impl. » : exigé indirectement, soit par une dépendance 9.3 d'un élément 6.2, soit par un placement avant S13 dans 21.2, soit par un scénario de recette marqué « Alpha » en 18.2 ;
  - « amb. » : rattachement ambigu (renvoi à la section 6) ;
  - « — » : hors Alpha.
- **Roadmap 21.2** : créneau prévu (phase ou sprint), seulement quand le CdCF l'indique explicitement.

| # | ID | Exigence | Version | MoSCoW | Alpha | Roadmap 21.2 |
|---|---|---|---|---|---|---|
| 1 | FON-NAV-001 | Écran de lancement et chargement initial | V1 | Must | impl. | Fondations S2–S3 |
| 2 | FON-NAV-002 | Menu principal du hub | V1 | Must | impl. | Fondations S2–S3 |
| 3 | FON-NAV-003 | Menu des combattants | V1 | Must | amb. (A-08) | 3b S14–S15 « menu Combattants complet » |
| 4 | FON-NAV-004 | Menu Cosmétiques | V1 | Must | — | Personnalisation S16–S17 |
| 5 | FON-NAV-005 | Interface Boutique | V1 | Must | amb. (A-04) | Progression et boutique S18 |
| 6 | FON-NAV-006 | Paramètres | V1 | Must | impl. | Fondations S2–S3 |
| 7 | FON-NAV-007 | Profil et statistiques | V1 | Should | — | non placé (A-10) |
| 8 | FON-NAV-008 | HUD de combat | V1 | Must | impl. | Combat S4–S6 |
| 9 | FON-NAV-009 | Interface de fin de partie | V1 | Must | 6.2 | PVP S10–S12 |
| 10 | FON-NAV-010 | Contrôles tactiles mobiles | V1 | Must | 6.2 | Combat S4–S6 |
| 11 | FON-NAV-011 | Classements | V2 | — (Won't V1) | — | — |
| 12 | FON-NAV-012 | Support manette | V2 | — (Won't V1) | — | — |
| 13 | FON-NAV-013 | Tutoriel de première session | V1 | Should | amb. (A-03) | V1.x S21–S22 |
| 14 | FON-CTL-001 | Déplacement et caméra | V1 | Must | impl. | Fondations S2–S3 |
| 15 | FON-CTL-002 | Schéma d'inputs PC | V1 | Must | impl. | Fondations S2–S3 |
| 16 | FON-HUB-001 | Map du hub | V1 | Must | 6.2 | Fondations (greybox) |
| 17 | FON-HUB-002 | Zone d'entraînement (Training) | V1 | Must | 6.2 | Combat S4–S6 |
| 18 | FON-HUB-003 | Fosse de combat libre | V1 | Should | — | V1.x S21–S22 |
| 19 | FON-HUB-004 | Arènes de combat | V1 | Must | impl. (dépendance de PVP-003) | PVP S10–S12 |
| 20 | FON-HUB-005 | Destruction décorative | V1 | Should | — | V1.x S21–S22 |
| 21 | FON-HUB-006 | Zones secrètes | V2 | — (Won't V1) | — | — |
| 22 | FON-CBT-001 | Attaques légères et combo M1 | V1 | Must | 6.2 (« combat complet ») | Combat S4–S6 |
| 23 | FON-CBT-002 | Attaque lourde | V1 | Must | 6.2 | Combat S4–S6 |
| 24 | FON-CBT-003 | Blocage et jauge de garde | V1 | Must | 6.2 | Combat S4–S6 |
| 25 | FON-CBT-004 | Parade parfaite | V1 | Should | amb. (A-05) | V1.x S21–S22 |
| 26 | FON-CBT-005 | Réactions : stun, knockback, ragdoll | V1 | Must | 6.2 | Combat S4–S6 |
| 27 | FON-CBT-006 | Hitbox et détection des impacts | V1 | Must | 6.2 | Combat S4–S6 |
| 28 | FON-CBT-007 | Points de vie, dégâts, KO | V1 | Must | 6.2 | Combat S4–S6 |
| 29 | FON-CBT-008 | Protection anti-combo infini | V1 | Must | 6.2 | Combat S4–S6 |
| 30 | FON-CBT-009 | Combos aériens | V1 | Should | amb. (A-05) | non placé (A-10) |
| 31 | FON-CBT-010 | Jauge d'Éveil | V1 | Must | 6.2 | Combat S4–S6 |
| 32 | FON-DSH-001 | Dash : déclenchement, direction, classification | V1 | Must | 6.2 | Combat S4–S6 |
| 33 | FON-DSH-002 | Dash offensif | V1 | Must | 6.2 | Combat S4–S6 |
| 34 | FON-DSH-003 | Dash défensif | V1 | Must | 6.2 | Combat S4–S6 |
| 35 | FON-DSH-004 | Dash latéral et aérien | V1 | Must | 6.2 | Combat S4–S6 |
| 36 | FON-DSH-005 | Perfect Dash | V2 | — (Won't V1) | — | — |
| 37 | FON-CHR-001 | Cadre modulaire des combattants | V1 | Must | impl. (dépendance de CHR-002/003) | 3a S7–S9 |
| 38 | FON-CHR-002 | Rubber Brawler | V1 | Must | 6.2 | 3a S7–S9 |
| 39 | FON-CHR-003 | Void Sorcerer | V1 | Must | 6.2 | 3a S7–S9 |
| 40 | FON-CHR-004 | Shade Lord | V1 | Must | — | 3b S14–S15 (après Alpha) |
| 41 | FON-CHR-005 | Combattants supplémentaires | V2 | — (Won't V1) | — | — |
| 42 | FON-ULT-001 | Cadre d'ultime cinématique | V1 | Must | impl. (dépendance de CHR-002/003) | 3a S7–S9 |
| 43 | FON-ULT-002 | Transformations | V2 | — (Won't V1) | — | — |
| 44 | FON-ULT-003 | Variantes cachées et capacités secrètes | V3 | — (Won't V1) | — | — |
| 45 | FON-SPD-001 | Animations d'apparition | V1 | Must | impl. (partiel : « par défaut ») | 3a « par défaut », 3b « complètes » |
| 46 | FON-SPD-002 | Animations de mort | V1 | Must | impl. (partiel : « par défaut ») | 3a « par défaut », 3b « complètes » |
| 47 | FON-PVP-001 | Détection de présence sur un disque | V1 | Must | 6.2 (« via disques ») | PVP S10–S12 |
| 48 | FON-PVP-002 | File d'attente et compte à rebours | V1 | Must | 6.2 | PVP S10–S12 |
| 49 | FON-PVP-003 | Allocation d'arène et téléportation | V1 | Must | 6.2 | PVP S10–S12 |
| 50 | FON-PVP-004 | Gestionnaire de match | V1 | Must | 6.2 | PVP S10–S12 |
| 51 | FON-PVP-005 | Déconnexions et abandons | V1 | Must | impl. | PVP S10–S12 |
| 52 | FON-PVP-006 | Mode 1v1 | V1 | Must | 6.2 | PVP S10–S12 |
| 53 | FON-PVP-007 | Mode FFA | V1 | Must | amb. (A-07) | PVP S10–S12 (avant Alpha) |
| 54 | FON-PVP-008 | Mode 2v2 | V1 | Should | — | V1.x S21–S22 |
| 55 | FON-PVP-009 | Mode spectateur simple | V1 | Should | — | V1.x S21–S22 |
| 56 | FON-PVP-010 | Ranked | V2 | — (Won't V1) | — | — |
| 57 | FON-PVP-011 | 4v4 | V2 | — (Won't V1) | — | — |
| 58 | FON-PVP-012 | Kill Cam | V2 | — (Won't V1) | — | — |
| 59 | FON-PVP-013 | Boss Raid | V3 | — (Won't V1) | — | — |
| 60 | FON-PVP-014 | Tournoi | V3 | — (Won't V1) | — | — |
| 61 | FON-PVP-015 | Replays | V3 | — (Won't V1) | — | — |
| 62 | FON-MVP-001 | Calcul du score MVP | V1 | Must | 6.2 (« MVP simple ») | PVP S10–S12 |
| 63 | FON-MVP-002 | Cérémonie MVP | V1 | Must | 6.2 (« MVP simple ») | PVP S10–S12 |
| 64 | FON-MVP-003 | Catalogue MVP et équipement | V1 | Must | amb. (A-06) | Personnalisation S16–S17 |
| 65 | FON-MVP-004 | Contenu MVP V1 | V1 | Must | amb. (A-06) | Personnalisation S16–S17 |
| 66 | FON-MVP-005 | MVP musicaux étendus et événementiels | V2 | — (Won't V1) | — | — |
| 67 | FON-EMO-001 | Roue d'emotes et équipement | V1 | Must | amb. (A-04) | Personnalisation S16–S17 |
| 68 | FON-EMO-002 | Règles d'usage des emotes en combat | V1 | Must | — | Personnalisation S16–S17 |
| 69 | FON-EMO-003 | Contenu : 8 emotes V1 | V1 | Must | — | Personnalisation S16–S17 |
| 70 | FON-SKN-001 | Système de skins | V1 | Must | — | Personnalisation S16–S17 |
| 71 | FON-SKN-002 | Contenu : 9 skins V1 | V1 | Must | — | Personnalisation S16–S17 |
| 72 | FON-AUD-001 | Effets sonores de combat et des combattants | V1 | Must | impl. (« sons de combat ») | 3a S7–S9, puis 3b « sons restants » |
| 73 | FON-AUD-002 | Musiques et volumes par catégorie | V1 | Must | impl. (« musiques » au jalon Alpha) | Alpha S13 |
| 74 | FON-AUD-003 | Sons d'interface | V1 | Should | — | non placé (A-10) |
| 75 | FON-PRG-001 | Profil : sauvegarde et chargement | V1 | Must | 6.2 (« sauvegarde ») | Fondations S2–S3 |
| 76 | FON-PRG-002 | Expérience et niveau de compte | V1 | Must | amb. (A-08) | S18 |
| 77 | FON-PRG-003 | Maîtrise par combattant | V1 | Should | — | V1.x S21–S22 |
| 78 | FON-PRG-004 | Statistiques | V1 | Must | impl. (TS-FON-02 Alpha ; « statistiques » S13) | Alpha S13 |
| 79 | FON-PRG-005 | Succès | V1 | Could | — | non placé (A-10) |
| 80 | FON-PRG-006 | Titres | V1 | Should | amb. (A-04) | V1.x S21–S22 |
| 81 | FON-PRG-007 | Récompense de connexion quotidienne | V1 | Should | — | V1.x S21–S22 |
| 82 | FON-PRG-008 | Monnaie « Éclats » | V1 | Must | amb. (A-04, A-08) | S18 |
| 83 | FON-PRG-009 | Défis quotidiens et hebdomadaires | V2 | — (Won't V1) | — | — |
| 84 | FON-PRG-010 | Saisons | V3 | — (Won't V1) | — | — |
| 85 | FON-SHP-001 | Achat de cosmétiques en Robux | V1 | Must | amb. (A-04) | S18 |
| 86 | FON-SHP-002 | Achat de cosmétiques en Éclats | V1 | Must | — | S18 |
| 87 | FON-SHP-003 | Pass « Supporter » | V1 | Should | 6.2 | Alpha S13 |
| 88 | FON-SHP-004 | Packs | V2 | — (Won't V1) | — | — |
| 89 | FON-ADM-001 | Outils d'administration et de debug | V1 | Must | impl. (TS-SEC-05 Alpha) | Fondations S2–S3 |
| 90 | FON-ADM-002 | Détection et sanction des comportements suspects | V1 | Must | — | Optimisation et sécurité S19 |

### 2.1 Comptage et recoupement (preuve du critère 1)

Commande exécutée le 14/12/2026 (Grep, mode `count`) : motif `^\| FON-[A-Z]{3}-\d{3} \|` sur `docs/01-CdCF/02-besoins-fonctionnels.md` → **90 lignes**. Une seconde extraction (motif incluant les colonnes MoSCoW et Version) renvoie les mêmes 90 IDs, recopiés ci-dessus.

| Version (9.3) | Must | Should | Could | — (Won't V1) | Total |
|---|---|---|---|---|---|
| V1 | 59 | 13 | 1 | 0 | **73** |
| V2 | — | — | — | 12 | **12** |
| V3 | — | — | — | 5 | **5** |
| **Total** | 59 | 13 | 1 | 17 | **90** |

Recoupement avec la section 14 (`09-mos`) :

- Must : 59 IDs, somme des estimations 9.3 = **948 h**, identique à la section 14.
- Should : 13 IDs, somme = **118 h**, identique.
- Could : 1 ID (PRG-005, 12 h), identique.
- Won't (V1) : 17 IDs, identiques à la liste de la section 14.

Par domaine :

| Domaine | NAV | CTL | HUB | CBT | DSH | CHR | ULT | SPD | PVP | MVP | EMO | SKN | AUD | PRG | SHP | ADM |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| IDs | 13 | 2 | 6 | 10 | 5 | 5 | 3 | 2 | 15 | 5 | 3 | 2 | 3 | 10 | 4 | 2 |

Chaque ID figure **exactement une fois** dans le tableau et reçoit une seule version.

---

## 3. Vues par version

### 3.1 V1 — inclus (73 IDs)

- **Must (59)** : NAV-001/002/003/004/005/006/008/009/010 ; CTL-001/002 ; HUB-001/002/004 ; CBT-001/002/003/005/006/007/008/010 ; DSH-001 à 004 ; CHR-001 à 004 ; ULT-001 ; SPD-001/002 ; PVP-001 à 007 ; MVP-001 à 004 ; EMO-001 à 003 ; SKN-001/002 ; AUD-001/002 ; PRG-001/002/004/008 ; SHP-001/002 ; ADM-001/002. Ensemble requis pour sortir la V1 (6.2, 18.3).
- **Should (13)**, qui peuvent glisser en V1.x : NAV-007, NAV-013, HUB-003, HUB-005, CBT-004, CBT-009, PVP-008, PVP-009, AUD-003, PRG-003, PRG-006, PRG-007, SHP-003.
- **Could (1)** : PRG-005.
- **Contenu V1 (6.1)** :
  - 3 combattants (DV-06, DV-10) ;
  - rig R6 (DV-08) ;
  - PC et mobile (DV-07) ;
  - 9 skins, 8 emotes, 5 célébrations MVP ;
  - anglais et français `[HYP]` (D-01).
- **Contenu V1 hors 6.1** : hub et arènes dans le même serveur (DV-09) ; 4 arènes dans la même place que le hub et 20 joueurs par serveur `[HYP]` (10.9.1, `06-pvp` ; D-03).

### 3.2 V1 — exclus

- Les 17 IDs « Won't (V1) » listés en 3.4 et 3.5.
- Les éléments de la section 7 (tableau en section 4).
- Les règles d'exclusion explicites :
  - RG-SHP-02 : pas d'objet aléatoire payant ;
  - RG-GEN-04 et OBJ-07 : aucun avantage de combat payant ;
  - RG-PRG-11 : pas d'Éclats achetables en Robux `[HYP]` (D-04) ;
  - RG-CHR-01 : combattants V1 gratuits `[HYP]` (D-02).

### 3.3 V1.x

Définition (6.2) : les Should non livrées en V1.

La roadmap 21.2 (S21–S22, environ 118 h) en cite explicitement 9 :

| Libellé de la roadmap | ID |
|---|---|
| 2v2 | PVP-008 |
| parade | CBT-004 |
| fosse | HUB-003 |
| destruction décorative | HUB-005 |
| maîtrise | PRG-003 |
| titres | PRG-006 |
| connexion quotidienne | PRG-007 |
| tutoriel | NAV-013 |
| spectateur | PVP-009 |

SHP-003 est prévu au jalon Alpha. NAV-007, CBT-009 et AUD-003 ne sont placés nulle part (A-10). Le Could PRG-005 n'a pas de créneau.

### 3.4 V2 — inclus (12 IDs, sans MoSCoW)

| ID | Contenu | Correspondance 6.1 / 21.5 / 7 |
|---|---|---|
| FON-NAV-011 | Classements | 6.1 Progression V2 ; 21.5 |
| FON-NAV-012 | Support manette | 6.1 Plateformes V2 ; 7 ; DV-07 ; 21.5 |
| FON-HUB-006 | Zones secrètes | 6.1 Hub V2 ; 21.5 |
| FON-DSH-005 | Perfect Dash | 6.1 Combat et Dash V2 ; 21.5 |
| FON-CHR-005 | Combattants supplémentaires (candidats `[HYP]`) | 6.1 Combattants V2 ; 21.5 ; modèle d'accès D-02 |
| FON-ULT-002 | Transformations | 6.1 Combat V2 ; 21.5 |
| FON-PVP-010 | Ranked (file globale, serveurs réservés) | 6.1 Modes V2 ; 7 ; DV-09 ; 21.5 |
| FON-PVP-011 | 4v4 | 6.1 Modes V2 ; 7 ; 21.5 |
| FON-PVP-012 | Kill Cam | 6.1 Modes V2 ; 7 ; 21.5 |
| FON-MVP-005 | MVP musicaux étendus et événementiels | 6.1 Cosmétiques V2 ; 21.5 |
| FON-PRG-009 | Défis quotidiens et hebdomadaires | 6.1 Progression V2 ; 21.5 |
| FON-SHP-004 | Packs | 6.1 Boutique V2 ; 21.5 |

**V2 — exclus** : tout ce qui est classé V3 (3.5) et ce que la section 7 déclare « jamais » ou « non prévu ».

### 3.5 V3 — inclus (5 IDs, sans MoSCoW)

| ID | Contenu | Correspondance |
|---|---|---|
| FON-ULT-003 | Variantes cachées, capacités secrètes, interactions entre combattants | 6.1 Combattants et Combat V3 ; 21.5 |
| FON-PVP-013 | Boss Raid | 6.1 Modes V3 ; 7 ; 21.5 |
| FON-PVP-014 | Tournoi (« dans un serveur dédié ») | 6.1 Modes V3 ; 7 ; 21.5 |
| FON-PVP-015 | Replays | 6.1 Modes V3 ; 7 ; 21.5 |
| FON-PRG-010 | Saisons | 6.1 Progression V3 ; 21.5 (voir A-02) |

Le reste du contenu V3 décrit par le CdCF (battle pass `[HYP]`, console `[HYP]`, voix `[HYP]`, univers « comics », hub saisonnier, collections saisonnières, contenus limités, échanges entre joueurs) **n'a pas d'ID `FON-*`** (section 5). Le contenu V3 reste donc à préciser par le propriétaire (section 7, H-05 à H-07).

---

## 4. Section 7 « Hors périmètre (V1) » : version cible et IDs (critère 3)

| # | Élément (section 7, `01-pres`) | Version envisagée par le CdCF | IDs reliés |
|---|---|---|---|
| 1 | Personnages sous licence reproduits fidèlement | **Jamais** sans licence officielle | DV-01, CTR-PI-01, RG-GEN-07 ; aucun FON |
| 2 | Musiques commerciales non licenciées | **Seulement si une licence est obtenue** (sinon jamais) | CTR-PI-03, RG-MVP-10, RG-GEN-07 ; aucun FON |
| 3 | Voix de personnages | **V3 `[HYP]`** | Aucun FON ni D-NN (H-07) ; CTR-PI-03 (pas de voix d'anime) |
| 4 | Destruction physique complète des bâtiments | **Non prévu** (destruction décorative seulement) | FON-HUB-005 (destruction décorative, Should V1) |
| 5 | Serveurs réservés / matchmaking inter-serveurs | **V2** | DV-09 ; FON-PVP-010 (dépend de « serveurs réservés ») ; ENF-EVO-004 (préparation en V1). Voir section 8. |
| 6 | Ranked, 4v4, Boss Raid, Tournoi | **V2 / V3** : Ranked et 4v4 en V2, Boss Raid et Tournoi en V3 (9.3) | FON-PVP-010, FON-PVP-011 (V2) ; FON-PVP-013, FON-PVP-014 (V3) |
| 7 | Kill Cam rejouée, replays | **V2 / V3** : Kill Cam en V2, replays en V3 (9.3) | FON-PVP-012 (V2) ; FON-PVP-015 (V3) |
| 8 | Loot boxes payantes | **Non prévu** | RG-SHP-02, CTR-ROB-02 |
| 9 | Avantages payants en combat | **Jamais** | OBJ-07, RG-GEN-04, RG-SHP-01, ENF-ACC-005 |
| 10 | Échanges entre joueurs | **V3 éventuellement** | Aucun FON ni D-NN (A-13) |
| 11 | Support manette | **V2** | FON-NAV-012 ; DV-07 |

Les 11 éléments de la section 7 sont reliés à une version cible ou à « jamais / non prévu ».

---

## 5. Contenu de 6.1 et 21.5 sans ID `FON-*`

Ces éléments sont cités comme périmètre V2 ou V3 mais **n'ont pas d'exigence au catalogue**. Ils ne sont pas créés ici. Leur ajout en exigence relève du propriétaire, puis de l'étape 1.

| Élément | Version | Source |
|---|---|---|
| Spectateur avancé | V2 | `01-pres` 6.1 Modes |
| Événements (hub) | V2 | `01-pres` 6.1 Hub |
| Skins à VFX dédiés | V2 en 6.1 / **V3** en 21.5 | voir A-01 |
| Succès étendus | V2 | `01-pres` 6.1 Progression (PRG-005 « Succès » est Could V1) |
| Tablettes optimisées | V2 | `01-pres` 6.1 Plateformes |
| Espagnol, portugais | V2 | `01-pres` 6.1 Langues |
| Réattribution de touche (« rebinding ») du dash | V2 | `03-nav` 10.0.2 |
| Serveurs réservés (infrastructure) | V2 | DV-09, 7, 10.9.1 ; seule dépendance textuelle de PVP-010 |
| Univers « comics » (archétypes originaux) | V3 | `01-pres` 6.1 ; `11-road` 21.5 |
| Hub saisonnier | V3 | `01-pres` 6.1 |
| Collections saisonnières | V3 | `01-pres` 6.1 |
| Battle pass `[HYP]` | V3 | `01-pres` 6.1 Progression |
| Contenus limités | V3 | `01-pres` 6.1 Boutique |
| Console `[HYP]` | V3 | `01-pres` 6.1 Plateformes |
| Autres langues | V3 | `01-pres` 6.1 |
| Voix de personnages `[HYP]` | V3 | `01-pres` 7 |
| Échanges entre joueurs | V3 « éventuellement » | `01-pres` 7 |

---

## 6. Jalon Alpha (6.2) relié aux IDs (critère 2)

| # | Élément 6.2 | IDs directs | IDs exigés par dépendance 9.3 ou fiche |
|---|---|---|---|
| 1 | Hub | FON-HUB-001 | FON-NAV-002 (menu du hub, Fondations) |
| 2 | Training | FON-HUB-002 | FON-CBT-001 |
| 3 | 2 combattants (Rubber Brawler, Void Sorcerer) | FON-CHR-002, FON-CHR-003 | FON-CHR-001, FON-ULT-001, FON-CBT-010 |
| 4 | Combat complet | FON-CBT-001, 002, 003, 005, 006, 007, 008, 010 (Must) | FON-CBT-004 et 009 (Should) : ambigu, voir A-05 |
| 5 | Dash | FON-DSH-001 à 004 | FON-CTL-001 |
| 6 | 1v1 via disques | FON-PVP-001, 002, 003, 004, 006 | FON-HUB-004, FON-PVP-005 |
| 7 | Écran de fin | FON-NAV-009 | FON-PVP-004, FON-MVP-001 |
| 8 | MVP simple | FON-MVP-001, FON-MVP-002 | FON-MVP-003 (dépendance de la fiche MVP-002) et FON-AUD-002 : voir A-06 |
| 9 | Sauvegarde | FON-PRG-001 | — |
| 10 | Contrôles mobiles | FON-NAV-010 | FON-CTL-001 |
| 11 | Pass Supporter | FON-SHP-003 (Should) | FON-SHP-001 (dépendance 9.3) ; titre (PRG-006), emote (EMO), +10 % d'Éclats (PRG-008) : voir A-04 |

Les 11 éléments de 6.2 sont reliés à au moins un ID.

**Exigences implicites de l'Alpha** (valeur « impl. » au tableau de la section 2, 16 IDs). Elles ne sont pas citées en 6.2 mais sont exigées par une dépendance 9.3 ou une fiche, placées avant S13 dans 21.2, ou requises par un scénario de recette « Alpha » de 18.2 :

- Fondations S2–S3 : FON-NAV-001, NAV-002, NAV-006, CTL-001, CTL-002, ADM-001 (ADM-001 est aussi requis par TS-SEC-05) ;
- Combat S4–S6 : FON-NAV-008 ;
- dépendances d'éléments 6.2 : FON-HUB-004 (PVP-003), FON-CHR-001 et ULT-001 (CHR-002/003) ;
- PVP S10–S12 : FON-PVP-005 ;
- 3a S7–S9 : FON-SPD-001 et 002 (« par défaut ») et FON-AUD-001 (« sons de combat ») ;
- jalon Alpha S13 : FON-AUD-002 (« musiques ») et FON-PRG-004 (« statistiques » ; TS-FON-02).

**Rattachements ambigus à l'Alpha** (valeur « amb. » au tableau de la section 2, 13 IDs). Ils ne sont **ni inclus ni exclus** tant que l'ambiguïté n'est pas tranchée :

- FON-NAV-013 (A-03) ; FON-PVP-007 (A-07) ;
- FON-CBT-004 et CBT-009 (A-05) ; FON-MVP-003 et MVP-004 (A-06) ;
- FON-NAV-005, EMO-001, PRG-006 et SHP-001 (A-04) ; FON-PRG-008 (A-04, A-08) ;
- FON-NAV-003 et PRG-002 (A-08).

---

## 7. Ambiguïtés et incohérences de périmètre (critère 4)

Aucune n'est tranchée. Chacune est à soumettre à AG-00, puis au propriétaire.

| # | Constat | Source | Impact sur le périmètre |
|---|---|---|---|
| A-01 | « Skins à VFX dédiés » sont en V2 dans 6.1, mais « VFX propres aux skins » sont en V3 dans 21.5. | `01-pres` 6.1 ; `11-road` 21.5 | Version cible indéterminée (V2 ou V3). Pas d'ID. |
| A-02 | FON-PVP-010 (V2) inclut des « saisons de 8 semaines » et des « titres de saison » (10.9.2). FON-PRG-010 « Saisons » (remise à zéro du Ranked) est V3, comme 6.1 et 21.5. | `06-pvp` 10.9.2 et fiches courtes PVP ; `07-cos` fiches courtes PRG ; `02-bes` 9.3 | Les saisons Ranked sont à la fois V2 et V3. |
| A-03 | Le tutoriel FON-NAV-013 est Should et planifié en V1.x (S21–S22). Pourtant TS-FON-01 (« arrivée → tutoriel → … ») et TS-FON-05 (« tutoriel + 3 matchs ») sont des scénarios du jalon **Alpha**, que 18.3 exige pour sortir de l'Alpha. ENF-ERG-002 dépend aussi du tutoriel. | `03-nav` FON-NAV-013 ; `11-road` 21.2 ; `10-enf` 18.2, 18.3 | Critère de sortie de l'Alpha impossible à remplir tel qu'écrit si le tutoriel reste en V1.x. |
| A-04 | Le pass Supporter (SHP-003, Should) est exigé à l'Alpha. Or il dépend de FON-SHP-001 (9.3), planifié en S18, après l'Alpha. Il donne aussi un titre (PRG-006, Should, V1.x), une emote exclusive (EMO-001, S16–S17) et +10 % d'Éclats (PRG-008, S18). La boutique (NAV-005) est en S18. | `07-cos` FON-SHP-003 ; `02-bes` 9.3 ; `11-road` 21.2 ; `09-mos` 14 | Contenu exact du pass Alpha et prérequis non définis. Lié à D-05 et D-09 (produits publiés depuis un groupe). |
| A-05 | « Combat complet » (Alpha) n'indique pas si la parade (CBT-004) et les combos aériens (CBT-009), tous deux Should, sont inclus. 6.1 liste aussi « parade » et « combos aériens simples » en V1 sans la mention (Should) portée sur d'autres lignes. | `01-pres` 6.1, 6.2 ; `02-bes` 9.3 | Contenu Alpha et V1 du combat ambigu. |
| A-06 | « MVP simple » n'est pas défini. La fiche FON-MVP-002 dépend de FON-MVP-003 (catalogue), planifié en Personnalisation (S16–S17), après l'Alpha. FON-MVP-004 (contenu) est dans la même phase. | `01-pres` 6.2 ; `06-pvp` FON-MVP-002 ; `11-road` 21.2 | Contenu MVP Alpha à préciser (par exemple animation par défaut seulement). |
| A-07 | 6.2 ne cite que le 1v1 pour l'Alpha, mais la phase 4 (S10–S12, avant l'Alpha) contient le FFA (PVP-007). L'option C de D-07 propose au contraire de reporter le FFA en « V1.1 ». | `01-pres` 6.2 ; `11-road` 21.2, annexe A D-07 | FFA dans l'Alpha : oui ou non. |
| A-08 | La fiche FON-PVP-004 (Alpha) dépend de FON-PRG-002, 004 et 008 (XP, statistiques, Éclats), dont XP et Éclats sont planifiés en S18. NAV-003 est « complet » en 3b, ce qui laisse supposer une version partielle avant. Liste des exigences implicites de l'Alpha en section 6. | `06-pvp` FON-PVP-004 ; `11-road` 21.2 | Le contenu Alpha dépasse la liste 6.2 sans être écrit. |
| A-09 | Critère de sortie V1 : « tous les TS réussis ». Or TS-MUL-02 et TS-PERF-01 utilisent SM-2, SM-3 et SM-4, qui contiennent du 2v2 (PVP-008, Should) et de la destruction décorative (HUB-005, Should). | `10-enf` 17.1, 18.2, 18.3 | La sortie V1 dépend de deux Should qui peuvent glisser en V1.x. |
| A-10 | Des exigences Must dépendent de fonctions Should ou Could : RG-PRG-06 (titres aux niveaux 10, 25, 50, dans PRG-002 Must) dépend de PRG-006 (Should) ; les skins alternatifs (SKN-002) s'obtiennent par « maîtrise 5 **ou** 500 Éclats » (`07-cos` 10.12, tableau des skins) : la voie par les Éclats (PRG-008, Must) reste disponible, donc la dépendance à la maîtrise (PRG-003, Should) n'est que **partielle** ; seule la voie « maîtrise 5 » disparaît si PRG-003 glisse ; la catégorie MVP « Rares » (MVP-003) dépend de la maîtrise ou des succès (Should, Could, V2) ; les gains d'Éclats (PRG-008) incluent connexion quotidienne, succès et tutoriel (Should, Could). Par ailleurs, NAV-007, CBT-009 et AUD-003 (Should) et PRG-005 (Could) n'ont pas de créneau dans 21.2. | `07-cos` PRG-002, PRG-008, SKN-002, MVP-003 ; `11-road` 21.2 | Comportement attendu des exigences Must si les Should glissent, non décrit. |
| A-11 | Vocabulaire : 6.2 et 14 parlent de « V1.x », D-07 option C de « V1.1 ». L'option C reporte des **Must** (CHR-004 Shade Lord, PVP-007 FFA, une partie de MVP-004), ce qui contredit la définition « V1 = toutes les Must » (6.2) et DV-06 (3 combattants). | `11-road` annexe A D-07 ; `01-pres` 6.2, DV-06 | Si l'option C est retenue, il faut modifier 6.2, 9.3, 14 et DV-06. |
| A-12 | La section 7 regroupe « V2 / V3 » pour deux lignes. Le détail est résolu par le 9.3, par ID (section 4). | `01-pres` 7 ; `02-bes` 9.3 | Aucun (pour information). |
| A-13 | « Échanges entre joueurs : V3 éventuellement » : ni ID FON ni D-NN. | `01-pres` 7 | Statut V3 non décidé. |
| A-14 | 10.9.1 qualifie la capacité des serveurs réservés d'« Illimitée ». Cela contredit la règle commune 2 (« ne jamais promettre une capacité non mesurée ») et rejoint l'écart E-13. | `06-pvp` 10.9.1 ; `docs/02-Agents/00-regles-communes.md` §2 | À traiter dans T-004 (AG-12). Formulation à corriger dans le CdCF par le propriétaire. |
| A-15 | FON-PVP-014 Tournoi (V3) se déroule « dans un serveur dédié », donc il suppose lui aussi une coordination inter-serveurs. ENF-EVO-004 (V1) exige que le gestionnaire de match fonctionne en serveur réservé, ce qui revient à **préparer** le multi-serveurs en V1 sans l'implémenter. | `06-pvp` fiches courtes PVP ; `10-enf` 17.6 | Voir section 8. |
| A-16 | Les exigences V2 et V3 n'ont pas de MoSCoW (« — »). Aucun ordre de priorité n'est défini à l'intérieur de V2. | `02-bes` 9.3 ; `09-mos` 14 | Priorisation V2 à faire avant son backlog (étape 1 ou plus tard). |
| A-17 | Charge : 948 h Must, plus 202 h de transverse, soit 1 150 h. La synthèse initiale annonçait 850 h. Le recalage D-07 n'est pas tranché (RSK-11). | `02-bes` 9.5 ; `11-road` D-07 ; `10-enf` RSK-11 | Le périmètre V1 dépend de D-07. |
| A-18 | Les dépendances du catalogue 9.3 et celles des fiches diffèrent. FON-PVP-004 : PVP-003 et CBT-007 au 9.3 ; la fiche ajoute MVP-001 et PRG-002/004/008. FON-MVP-002 : MVP-001 au 9.3 ; la fiche ajoute MVP-003 et AUD-002. Ce rapport s'appuie sur les fiches (A-06, A-08). Constat relevé par AG-09 (AN-06). | `02-bes` 9.3 ; `06-pvp` fiches FON-PVP-004 et FON-MVP-002 | Ordre de réalisation et contenu de l'Alpha différents selon la source retenue. À signaler au propriétaire. |

---

## 8. Point de vigilance : multi-serveurs (guide, étapes 3 et 8) et CdCF (DV-09, section 7)

### 8.1 Faits

**Côté CdCF**

- DV-09 : hub et arènes dans le même serveur en V1 ; serveurs réservés en V2 (Ranked).
- Section 7 : « Serveurs réservés / matchmaking inter-serveurs : V2 ».
- 10.9.1 : V1 = 4 arènes dans la même place, 20 joueurs par serveur `[HYP]` (D-03) ; le gestionnaire de match est conçu pour être réutilisé en serveur réservé.
- ENF-EVO-004 : cette réutilisation est une exigence V1, vérifiée par revue d'architecture.
- FON-PVP-010 (V2) dépend des serveurs réservés.
- Le CdCF ne cite ni MessagingService ni MemoryStoreService (E-14).
- Il ne fixe pas de cible de fréquentation sur toute l'expérience (E-13).

**Côté guide** (`docs/02-Agents/01-etapes.md`, `00-regles-communes.md` §2)

| Étape | Tâches | Critères de passage |
|---|---|---|
| 0 | — | « cible de capacité exprimée sur toute l'expérience, pas par instance » |
| 3 | « répartition entre instances, services inter-serveurs » | « stratégie multi-serveurs ; quotas des services vérifiés ; pas de point central unique non maîtrisé » |
| 8 | « répartition entre serveurs/instances » | « comportement multi-serveurs testé » |

La règle commune 2 rappelle que des milliers de joueurs se répartissent sur plusieurs instances.

**Constat d'AG-03 (T-001, section 3, E-14)** : en V1, seuls DataStoreService et MarketplaceService sont partagés entre instances. TeleportService, MemoryStoreService, MessagingService et OrderedDataStore ne servent qu'en V2.

### 8.2 Nature de l'écart

Le guide emploie « multi-serveurs » sans préciser s'il s'agit :

- **(a)** de plusieurs instances **indépendantes**, réparties par le matchmaking natif de Roblox, qui ne partagent que les services de données ;
- **(b)** d'une **coordination entre instances** (file globale, serveurs réservés, téléportation, messagerie inter-serveurs).

Le CdCF admet (a) implicitement en V1 et repousse (b) en V2. Les critères des étapes 3 et 8, lus littéralement, peuvent s'entendre comme (b).

### 8.3 Options (non tranchées)

| | **Option A — garder le CdCF : instances indépendantes en V1** | **Option B — avancer en V1 une coordination inter-serveurs** |
|---|---|---|
| Lecture des étapes 3 et 8 | Étape 3 : la « stratégie multi-serveurs » documente la répartition native des joueurs, les limites d'une instance (D-03), les quotas DataStore et Marketplace et le verrou de session. Le DataStore est le seul point central, protégé. Les options V2 (serveurs réservés, MemoryStore, MessagingService) sont seulement **décrites**. Étape 8 : « comportement multi-serveurs testé » = plusieurs instances simultanées sans conflit (un profil non chargé deux fois, quotas respectés, files et arènes propres à chaque instance). Pas de matchmaking inter-serveurs. | Introduire en V1 tout ou partie du matchmaking inter-serveurs : serveurs réservés, file globale, téléportation hub ↔ arène, services de coordination (MemoryStore, MessagingService). |
| Avantages (d'après le CdCF et le guide) | Conforme à DV-09, décision déjà validée par l'équipe (3.4). Lancement immédiat des matchs, sans téléportation entre places (10.9.1). Une seule place et un seul jeu de scripts (10.9.1). Essentiel testable en local dans Studio à plusieurs clients (10.9.1). | File globale adaptée au Ranked ; le Ranked est jugé « difficile » avec les seuls joueurs du même serveur (10.9.1). Charge répartie entre serveurs (10.9.1). Capacité non limitée à 4 arènes et 20 joueurs par instance (10.9.1 dit « Illimitée », valeur non mesurée, voir A-14). Critères des étapes 3 et 8 satisfaits en lecture littérale, sans interprétation ni dérogation. |
| Modifications du CdCF | Aucune sur le périmètre. Le propriétaire peut préciser dans le CdCT ou une note le sens retenu pour « multi-serveurs ». | Modifier DV-09, la section 7, 10.9.1 et éventuellement FON-PVP-003 (téléportation entre places). Créer ou avancer des exigences sans estimation au 9.3 (FON-PVP-010 vaut « — »). Intégrer des services absents du CdCF (E-14). |
| Charge et planning | Effort de documentation (étape 3) et de tests multi-instances (étape 8). Il n'est pas chiffré dans le CdCF : son rattachement à TRV-03 et TRV-04 est une supposition, et l'impact sur les 1 150 h est **non mesuré** (évaluation AG-12 et AG-03 à faire). | Charge **non estimée** dans le CdCF (FON-PVP-010 : « — »), qui s'ajoute aux 1 150 h déjà contestées (D-07, RSK-11). L'impact sur les dates de l'Alpha et de la V1 est **non mesuré** (évaluation AG-12 et AG-03 à faire). |
| Tests | Testables en local dans Studio pour l'essentiel (10.9.1). Tests multi-instances sur une place publiée, en environnement contrôlé (règle commune 1). | 10.9.1 : « nécessite des tests publiés », téléportation de 5 à 15 s et échecs possibles. Dépend d'une expérience publiée, donc de D-09 (groupe). |
| Risques | Le critère de l'étape 8 peut être jugé non satisfait en lecture littérale. Il faut alors une **interprétation écrite ou une dérogation** d'AG-00, tracée au journal (règle commune 5). Le Ranked reste difficile tant que les joueurs sont limités au même serveur (10.9.1). | Complexité contraire au principe de DV-09. Nouveaux points d'échec (téléportation, file globale). Risque plus élevé pour une équipe débutante (CTR-EQP-01). L'exigence d'équipe DV-09 est remise en cause alors qu'elle est « validée » (3.4). |
| Préparation V2 | ENF-EVO-004 reste l'exigence de préparation, vérifiée par revue d'architecture. | Ranked (PVP-010) éventuellement avancé : changement de version d'une exigence V2. |

**Décision attendue** : le propriétaire (Lil2ki et Léo), par l'intermédiaire d'AG-00, choisit l'option et l'interprétation des critères des étapes 3 et 8. La décision est tracée dans `docs/03-Suivi/journal-decisions.md`. AG-12 (T-004) et AG-03 apportent l'évaluation de capacité et de faisabilité. Rien n'est tranché ici.

---

## 9. Hypothèses `[HYP]` et décisions de périmètre à soumettre au propriétaire (critère 5)

Toutes ont le statut **« à trancher par le propriétaire »** (Lil2ki et Léo, via AG-00).

| # | D-NN | Sujet | Hypothèse du CdCF | Exigences et périmètre concernés | Source |
|---|---|---|---|---|---|
| H-01 | **D-01** | Langue de l'interface | Anglais et français, anglais par défaut | RG-GEN-08, toutes les interfaces NAV ; 6.1 Langues (V2 : espagnol et portugais, sans ID) | `01-pres` 6.1 ; `09-mos` RG-GEN-08 ; `11-road` annexe A |
| H-02 | **D-02** | Accès aux combattants | Tous gratuits en V1 ; modèle V2 à décider (gratuit, Éclats, ou Éclats + Robux) | RG-CHR-01 (FON-CHR-001 à 004) ; **FON-CHR-005 (V2)** ; OBJ-07 | `05-chr` RG-CHR-01 ; `11-road` annexe A |
| H-03 | **D-04** | Éclats achetables en Robux | Non en V1 | RG-PRG-11 (FON-PRG-008), FON-SHP-001 ; FON-SHP-004 Packs (V2) possiblement concerné | `07-cos` RG-PRG-11 ; `11-road` annexe A |
| H-04 | **D-07** | Recalage du planning | Must conservé, V1 ≈ 9 mois à 30 h par semaine ; option B à 20 h par semaine chacun ; option C : CHR-004, PVP-007 et une partie de MVP-004 en « V1.1 » | Tout le périmètre V1 Must ; A-07, A-11, A-17 ; RSK-11 | `02-bes` 9.5 ; `11-road` 21.4, annexe A |
| H-05 | *aucun D-NN* | Battle pass V3 `[HYP]` | Prévu en V3 | Aucun FON (section 5) | `01-pres` 6.1 Progression |
| H-06 | *aucun D-NN* | Console V3 `[HYP]` | Prévue en V3 | Aucun FON (section 5) | `01-pres` 6.1 Plateformes |
| H-07 | *aucun D-NN* | Voix de personnages V3 `[HYP]` | Prévues en V3 | Aucun FON ; CTR-PI-03 | `01-pres` 7 |
| H-08 | *aucun D-NN* | Contenu V3 dans son ensemble | Univers « comics », hub saisonnier, collections saisonnières, contenus limités, échanges entre joueurs (« éventuellement ») : sans ID ; 5 IDs V3 seulement | Section 3.5 et section 5 ; A-13 | `01-pres` 6.1, 7 ; `11-road` 21.5 |
| H-09 | *aucun D-NN* | Option multi-serveurs V1 | — (écart guide / CdCF) | DV-09, section 7, FON-PVP-010, ENF-EVO-004 ; section 8 | `01-pres` 3.4, 7 ; `01-etapes.md` |

Pour H-05 à H-09, l'annexe A ne contient **aucun identifiant D-NN**. Je propose qu'AG-00 attribue les identifiants (je n'en invente pas) ou rattache ces points à une décision existante.

Hypothèses liées, signalées pour information. Elles sont hors du champ demandé ou traitées ailleurs :

- D-03 : 20 joueurs par serveur, base de 10.9.1 (T-004) ;
- D-05 : prix, à confirmer au jalon Alpha (lié à A-04) ;
- D-09 : groupe Roblox, nécessaire au pass Supporter de l'Alpha et à l'option B.

---

## 10. Correspondance avec les critères mesurables de T-002

| # | Critère | Où dans ce rapport |
|---|---|---|
| 1 | 100 % des `FON-*` du 9.3 classées dans une seule version | Section 2 et comptage 2.1 (90 sur 90) |
| 2 | 100 % des éléments du jalon Alpha reliés à au moins un ID | Section 6 (11 sur 11) |
| 3 | 100 % des éléments de la section 7 reliés à une version cible ou à « jamais / non prévu » | Section 4 (11 sur 11) |
| 4 | Chaque ambiguïté listée avec sa source | Section 7 (A-01 à A-18) ; section 5 |
| 5 | Chaque `[HYP]` de périmètre avec son D-NN et le statut « à trancher » | Section 9 (H-01 à H-09 ; absence de D-NN signalée pour H-05 à H-09) |
| 6 | Aucune exigence absente du CdCF introduite | Aucun nouvel ID ; les éléments sans ID sont listés en section 5 |

L'évaluation de ces critères revient à AG-09 (`T-002-controle-AG-09.md`), puis à AG-00.
