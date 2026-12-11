# 9. Besoins fonctionnels — catalogue des exigences

## 9.1 Nomenclature des identifiants

| Préfixe | Signification | Exemple | Document de référence |
|---|---|---|---|
| `FON-<DOM>-NNN` | Exigence fonctionnelle, par domaine | FON-DSH-002 | CdCF |
| `ENF-<CAT>-NNN` | Exigence non fonctionnelle | ENF-PERF-001 | CdCF |
| `TEC-<DOM>-NNN` | Exigence technique | TEC-CBT-001 | CdCT |
| `RG-<DOM>-NN` | Règle métier | RG-DSH-03 | CdCF |
| `CA-<DOM>-NNN-n` | Critère d'acceptation n de l'exigence | CA-DSH-002-1 | CdCF |
| `US-NNN` | User Story | US-014 | CdCF / Plan Agile |
| `UC-NN` | Cas d'utilisation | UC-04 | CdCF |
| `CTR-<CAT>-NN` | Contrainte | CTR-PI-01 | CdCF |
| `RSK-NN` | Risque | RSK-03 | CdCF |
| `TRV-NN` | Charge transverse (non rattachée à une fonctionnalité) | TRV-03 | Plan Agile |
| `D-NN` | Décision à confirmer | D-07 | Annexe A |
| `MQ-NN` | Maquette fonctionnelle | MQ-05 | CdCF |

Domaines : **NAV** navigation & interfaces · **CTL** contrôles · **HUB** map & environnements · **CBT** combat · **DSH** dash · **CHR** combattants · **ULT** ultimes · **SPD** apparition & mort · **PVP** disques, files & modes · **MVP** · **EMO** emotes · **SKN** skins · **AUD** audio · **PRG** progression & données · **SHP** boutique · **ADM** administration & anti-triche.

## 9.2 Méthode d'estimation

- **Unité** : heures de travail **humain** (Lil2ki + Léo), pas le temps de génération du code par l'IA. Une heure comprend : rédiger la demande à l'IA, intégrer dans Studio, créer ou importer les assets (animations, VFX, sons), tester, déboguer, documenter.
- **Base** : équipe débutante (DV-05), code produit par l'IA. Les postes les plus lourds sont les animations, les VFX, le réglage du ressenti et les bugs réseau, que l'IA ne peut ni voir ni tester elle-même.
- **Incertitude** : F (faible, ±20 %), M (moyenne, ±35 %), Fo (forte, ±60 %). Les estimations globales optimistes et pessimistes appliquent respectivement ×0,75 et ×1,5.
- **Jour-personne** : 1 j·p = 6 h productives (hypothèse étudiante).

## 9.3 Catalogue

| ID | Exigence | MoSCoW | Version | Estim. (h) | Incert. | Dépend de |
|---|---|---|---|---|---|---|
| **NAV — Navigation et interfaces** ||||||| 
| FON-NAV-001 | Écran de lancement et chargement initial | Must | V1 | 8 | F | PRG-001 |
| FON-NAV-002 | Menu principal du hub | Must | V1 | 16 | F | NAV-001 |
| FON-NAV-003 | Menu des combattants | Must | V1 | 10 | F | CHR-001 |
| FON-NAV-004 | Menu Cosmétiques (Skins, Emotes, MVP) | Must | V1 | 14 | F | SKN-001, EMO-001, MVP-003 |
| FON-NAV-005 | Interface Boutique | Must | V1 | 12 | F | SHP-001 |
| FON-NAV-006 | Paramètres | Must | V1 | 14 | F | PRG-001 |
| FON-NAV-007 | Profil et statistiques | Should | V1 | 8 | F | PRG-004 |
| FON-NAV-008 | HUD de combat | Must | V1 | 16 | M | CBT-007, CBT-010 |
| FON-NAV-009 | Interface de fin de partie | Must | V1 | 10 | F | PVP-004, MVP-001 |
| FON-NAV-010 | Contrôles tactiles mobiles | Must | V1 | 14 | M | CTL-001 |
| FON-NAV-011 | Classements | — | V2 | 10 | M | PRG-004 |
| FON-NAV-012 | Support manette | — | V2 | 16 | M | CTL-002 |
| FON-NAV-013 | Tutoriel de première session | Should | V1 | 8 | F | HUB-002 |
| **CTL — Contrôles** ||||||| 
| FON-CTL-001 | Déplacement (marche, course, saut) et caméra | Must | V1 | 18 | M | — |
| FON-CTL-002 | Schéma d'inputs PC | Must | V1 | 6 | F | — |
| **HUB — Map et environnements** ||||||| 
| FON-HUB-001 | Map du hub | Must | V1 | 32 | M | — |
| FON-HUB-002 | Zone d'entraînement (mode Training) | Must | V1 | 16 | F | CBT-001 |
| FON-HUB-003 | Fosse de combat libre | Should | V1 | 8 | F | CBT-007 |
| FON-HUB-004 | Arènes de combat | Must | V1 | 30 | M | — |
| FON-HUB-005 | Destruction décorative | Should | V1 | 20 | Fo | HUB-004 |
| FON-HUB-006 | Zones secrètes | — | V2 | 12 | M | HUB-001 |
| **CBT — Combat** ||||||| 
| FON-CBT-001 | Attaques légères et combo M1 | Must | V1 | 24 | M | CBT-006 |
| FON-CBT-002 | Attaque lourde (brise-garde) | Must | V1 | 8 | F | CBT-006 |
| FON-CBT-003 | Blocage et jauge de garde | Must | V1 | 12 | M | CBT-007 |
| FON-CBT-004 | Parade parfaite (contre) | Should | V1 | 8 | M | CBT-003 |
| FON-CBT-005 | Réactions aux coups : stun, knockback, ragdoll | Must | V1 | 20 | Fo | CBT-007 |
| FON-CBT-006 | Hitbox et détection des impacts | Must | V1 | 24 | Fo | — |
| FON-CBT-007 | Points de vie, dégâts, KO | Must | V1 | 8 | F | — |
| FON-CBT-008 | Protection anti-combo infini | Must | V1 | 8 | M | CBT-005 |
| FON-CBT-009 | Combos aériens (lanceur, attaque plongeante) | Should | V1 | 10 | M | CBT-001 |
| FON-CBT-010 | Jauge d'Éveil (ultime) | Must | V1 | 6 | F | CBT-007 |
| **DSH — Dash** ||||||| 
| FON-DSH-001 | Dash : déclenchement, direction, classification | Must | V1 | 14 | M | CTL-001 |
| FON-DSH-002 | Dash offensif | Must | V1 | 8 | M | DSH-001 |
| FON-DSH-003 | Dash défensif (repli) | Must | V1 | 6 | F | DSH-001 |
| FON-DSH-004 | Dash latéral et dash aérien | Must | V1 | 4 | F | DSH-001 |
| FON-DSH-005 | Perfect Dash | — | V2 | 10 | M | DSH-004 |
| **CHR — Combattants** ||||||| 
| FON-CHR-001 | Cadre modulaire des combattants | Must | V1 | 24 | M | — |
| FON-CHR-002 | Combattant « Rubber Brawler » | Must | V1 | 55 | Fo | CHR-001, CBT, DSH, ULT-001 |
| FON-CHR-003 | Combattant « Void Sorcerer » | Must | V1 | 50 | Fo | CHR-001, CBT, DSH, ULT-001 |
| FON-CHR-004 | Combattant « Shade Lord » (invocations) | Must | V1 | 60 | Fo | CHR-001, CBT, DSH, ULT-001 |
| FON-CHR-005 | Combattants supplémentaires | — | V2 | 50 à 60 / combattant | Fo | CHR-001 |
| **ULT — Ultimes** ||||||| 
| FON-ULT-001 | Cadre d'ultime cinématique | Must | V1 | 20 | Fo | CBT-010 |
| FON-ULT-002 | Transformations | — | V2 | 30 | Fo | ULT-001 |
| FON-ULT-003 | Variantes cachées et capacités secrètes | — | V3 | — | Fo | ULT-001 |
| **SPD — Apparition et mort** ||||||| 
| FON-SPD-001 | Animations d'apparition | Must | V1 | 14 | M | CHR-001 |
| FON-SPD-002 | Animations de mort | Must | V1 | 14 | M | CHR-001, CBT-007 |
| **PVP — Disques, files et modes** ||||||| 
| FON-PVP-001 | Détection de présence sur un disque | Must | V1 | 8 | F | HUB-001 |
| FON-PVP-002 | File d'attente et compte à rebours | Must | V1 | 16 | M | PVP-001 |
| FON-PVP-003 | Allocation d'arène et téléportation | Must | V1 | 14 | M | PVP-002, HUB-004 |
| FON-PVP-004 | Gestionnaire de match (rounds, fin, retour) | Must | V1 | 20 | M | PVP-003, CBT-007 |
| FON-PVP-005 | Déconnexions et abandons | Must | V1 | 8 | M | PVP-004 |
| FON-PVP-006 | Mode 1v1 | Must | V1 | 8 | F | PVP-004 |
| FON-PVP-007 | Mode FFA | Must | V1 | 10 | F | PVP-004 |
| FON-PVP-008 | Mode 2v2 | Should | V1 | 14 | M | PVP-004 |
| FON-PVP-009 | Mode spectateur simple | Should | V1 | 10 | F | PVP-004 |
| FON-PVP-010 | Ranked | — | V2 | — | Fo | PVP-004, serveurs réservés |
| FON-PVP-011 | 4v4 | — | V2 | — | M | PVP-008 |
| FON-PVP-012 | Kill Cam | — | V2 | — | Fo | PVP-004 |
| FON-PVP-013 | Boss Raid | — | V3 | — | Fo | — |
| FON-PVP-014 | Tournoi | — | V3 | — | M | PVP-006 |
| FON-PVP-015 | Replays | — | V3 | — | Fo | PVP-012 |
| **MVP** ||||||| 
| FON-MVP-001 | Calcul du score MVP | Must | V1 | 10 | F | PVP-004 |
| FON-MVP-002 | Cérémonie MVP | Must | V1 | 20 | M | MVP-001 |
| FON-MVP-003 | Catalogue MVP et équipement | Must | V1 | 10 | F | PRG-001 |
| FON-MVP-004 | Contenu MVP V1 (3 gratuits, 2 premium) | Must | V1 | 25 | M | MVP-002 |
| FON-MVP-005 | MVP musicaux étendus et événementiels | — | V2 | — | M | MVP-004 |
| **EMO — Emotes** ||||||| 
| FON-EMO-001 | Roue d'emotes et équipement | Must | V1 | 16 | F | PRG-001 |
| FON-EMO-002 | Règles d'usage des emotes en combat | Must | V1 | 4 | F | EMO-001, CBT |
| FON-EMO-003 | Contenu : 8 emotes V1 | Must | V1 | 16 | M | EMO-001 |
| **SKN — Skins** ||||||| 
| FON-SKN-001 | Système de skins | Must | V1 | 16 | M | CHR-001, PRG-001 |
| FON-SKN-002 | Contenu : 9 skins V1 | Must | V1 | 20 | M | SKN-001 |
| **AUD — Audio** ||||||| 
| FON-AUD-001 | Effets sonores de combat et des combattants | Must | V1 | 20 | M | CHR |
| FON-AUD-002 | Musiques et volumes par catégorie | Must | V1 | 8 | F | NAV-006 |
| FON-AUD-003 | Sons d'interface | Should | V1 | 4 | F | NAV |
| **PRG — Progression et données** ||||||| 
| FON-PRG-001 | Profil joueur : sauvegarde et chargement | Must | V1 | 30 | Fo | — |
| FON-PRG-002 | Expérience et niveau de compte | Must | V1 | 10 | F | PRG-001, PVP-004 |
| FON-PRG-003 | Maîtrise par combattant | Should | V1 | 10 | F | PRG-002 |
| FON-PRG-004 | Statistiques | Must | V1 | 8 | F | PRG-001, PVP-004 |
| FON-PRG-005 | Succès | Could | V1 | 12 | F | PRG-004 |
| FON-PRG-006 | Titres | Should | V1 | 6 | F | PRG-002 |
| FON-PRG-007 | Récompense de connexion quotidienne | Should | V1 | 6 | F | PRG-001 |
| FON-PRG-008 | Monnaie « Éclats » | Must | V1 | 8 | F | PRG-001 |
| FON-PRG-009 | Défis quotidiens et hebdomadaires | — | V2 | — | M | PRG-004 |
| FON-PRG-010 | Saisons | — | V3 | — | Fo | — |
| **SHP — Boutique** ||||||| 
| FON-SHP-001 | Achat de cosmétiques en Robux | Must | V1 | 14 | M | PRG-001 |
| FON-SHP-002 | Achat de cosmétiques en Éclats | Must | V1 | 6 | F | PRG-008 |
| FON-SHP-003 | Pass « Supporter » | Should | V1 | 6 | F | SHP-001 |
| FON-SHP-004 | Packs | — | V2 | — | F | SHP-001 |
| **ADM — Administration et anti-triche** ||||||| 
| FON-ADM-001 | Outils d'administration et de debug | Must | V1 | 12 | F | — |
| FON-ADM-002 | Détection et sanction des comportements suspects | Must | V1 | 16 | Fo | CBT, DSH |

## 9.4 Charges transverses V1

| ID | Charge | Estim. (h) | Justification |
|---|---|---|---|
| TRV-01 | Apprentissage et recherche technique | 40 | Rojo, Git, Animation Editor, Developer Console, publication |
| TRV-02 | Cérémonies Scrum | 56 | ≈ 1 h par personne et par semaine, sur environ 28 semaines |
| TRV-03 | Tests multijoueurs et recette | 50 | Sessions à 2 PC + mobile, campagnes de recette par jalon |
| TRV-04 | Optimisation des performances | 40 | Mesures sur appareils de référence (ENF-PERF), corrections |
| TRV-05 | Publication | 16 | Page du jeu, icône, vignettes, questionnaire de maturité, réglages |

## 9.5 Synthèse de la charge V1

| Périmètre | Optimiste (×0,75) | **Réaliste** | Pessimiste (×1,5) |
|---|---|---|---|
| Must (948 h) + transverse (202 h) | 863 h | **1 150 h** (≈ 192 j·p) | 1 725 h |
| + Should (118 h) | 951 h | **1 268 h** | 1 902 h |
| + Could (12 h) | 960 h | **1 280 h** | 1 920 h |

**Durée calendaire du périmètre Must + transverse (1 150 h)**, selon la disponibilité réelle de l'équipe (DV-03 : 10 à 20 h chacun) :

| Disponibilité équipe | Semaines | Sprints de 2 semaines | Durée |
|---|---|---|---|
| 20 h / semaine (10 h chacun) | 57,5 | 29 | ≈ 13 mois |
| **30 h / semaine (15 h chacun)** — hypothèse de planification | **38,3** | **19 à 20** | **≈ 9 mois** |
| 40 h / semaine (20 h chacun) | 28,8 | 15 | ≈ 7 mois |

> ⚠️ **Écart avec la synthèse de conception.** La synthèse validée le 11/12/2026 annonçait environ 850 h et 7 mois. La ventilation détaillée fait apparaître **1 150 h pour le seul périmètre Must**. Ce n'est atteignable en 7 mois qu'à 20 h par semaine **chacun**. Les options de recalage sont présentées en annexe A (D-07). Aucune date n'est fixée tant que la disponibilité réelle n'a pas été mesurée sur les 2 premiers sprints (vélocité).
