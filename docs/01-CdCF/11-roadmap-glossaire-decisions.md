# 21. Roadmap

## 21.1 Hypothèses de planification

- La somme des charges des phases (≈ 1 160 h) recouvre les 1 150 h du périmètre Must + transverse (section 9.5), à l'arrondi près.
- Capacité : **30 h par semaine** pour l'équipe (15 h chacun, milieu de la fourchette DV-03), soit **60 h par sprint** de 2 semaines. La vélocité réelle sera mesurée sur les sprints 1 et 2, et la roadmap recalée ensuite.
- Aucune date calendaire n'est fixée : la roadmap est exprimée en **sprints** et en **semaines depuis le démarrage**.
- L'ordre suit les dépendances (section 9.3) : on ne développe pas les cosmétiques avant que les combattants existent, ni le PVP avant le combat.
- Le planning détaillé (tâches, responsables, sprint backlog) est dans le plan de projet Agile (UB-AGILE).

## 21.2 Phases et sprints (périmètre Must, 1 150 h)

| Phase | Sprints | Semaines | Contenu principal | Charge (h) |
|---|---|---|---|---|
| 0 — Préproduction | S1 | 1–2 | Validation CdCF/CdCT, installation (Git, Rojo, groupe Roblox), prototype R6, apprentissage | ≈ 60 |
| 1 — Fondations | S2–S3 | 3–6 | Architecture, déplacement/caméra/inputs, chargement, menu principal, paramètres, hub en maquette grise (« greybox »), sauvegarde du profil, outils admin | ≈ 136 |
| 2 — Combat | S4–S6 | 7–12 | M1, lourd, garde, réactions, hitbox, dégâts, anti-combo, Éveil, dash (4 types), HUD, contrôles mobiles, Training | ≈ 188 |
| 3a — Combattants 1 et 2 | S7–S9 | 13–18 | Cadre modulaire, Rubber Brawler, Void Sorcerer, cadre d'ultime, apparitions/morts par défaut, sons de combat | ≈ 179 |
| 4 — PVP | S10–S12 | 19–24 | Disques, files, arènes, gestionnaire de match, 1v1, FFA, déconnexions, calcul et cérémonie MVP, écran de fin | ≈ 144 |
| **Jalon Alpha** | S13 | 25–26 | Stabilisation, statistiques, pass Supporter, musiques, tests de recette Alpha, publication | ≈ 60 |
| 3b — Combattant 3 | S14–S15 | 27–30 | Shade Lord (invocation), apparitions/morts complètes, sons restants, menu Combattants complet | ≈ 100 |
| 5 — Personnalisation | S16–S17 | 31–34 | Skins, emotes et roue, catalogue et contenu MVP, menu Cosmétiques | ≈ 121 |
| 6–7 — Progression et boutique | S18 | 35–36 | XP/niveaux, Éclats, boutique Robux et Éclats | ≈ 50 |
| 8 — Optimisation et sécurité | S19 | 37–38 | Anti-triche, optimisation mobile, tests de charge SM-1 à SM-4 | ≈ 60 |
| 9 — Publication V1 | S20 | 39–40 | Recette V1 complète, corrections, page du jeu, lancement, surveillance | ≈ 60 |
| V1.x — Should | S21–S22 | 41–44 | 2v2, parade, fosse, destruction décorative, maîtrise, titres, connexion quotidienne, tutoriel, spectateur | ≈ 118 |

> **Écarts volontaires avec l'ordre proposé dans le master prompt** : (1) le 3ᵉ combattant est placé **après** l'alpha pour publier plus tôt (DV-11) ; (2) le PVP précède la personnalisation, car les cosmétiques MVP ont besoin de la cérémonie MVP ; (3) la sauvegarde arrive dès les fondations, car le chargement du jeu en dépend (RG-NAV-05).

## 21.3 Vue d'ensemble

```mermaid
flowchart LR
    P0[S1<br/>Préproduction] --> P1[S2–S3<br/>Fondations] --> P2[S4–S6<br/>Combat] --> P3a[S7–S9<br/>Combattants 1–2] --> P4[S10–S12<br/>PVP + MVP] --> A{{S13<br/>ALPHA PUBLIQUE<br/>≈ semaine 26}}
    A --> P3b[S14–S15<br/>Combattant 3] --> P5[S16–S17<br/>Personnalisation] --> P67[S18<br/>Progression + boutique] --> P8[S19<br/>Optimisation + sécurité] --> V1{{S20<br/>V1<br/>≈ semaine 40}} --> V1x[S21–S22<br/>V1.x Should]
```

## 21.4 Sensibilité à la disponibilité

| Disponibilité équipe | Alpha (≈ 770 h) | V1 Must (1 150 h) | V1 + Should (1 268 h) |
|---|---|---|---|
| 20 h / semaine | ≈ semaine 39 (9 mois) | ≈ semaine 58 (13 mois) | ≈ semaine 64 |
| **30 h / semaine** | **≈ semaine 26 (6 mois)** | **≈ semaine 39–40 (9 mois)** | ≈ semaine 42–43 (10 mois) |
| 40 h / semaine | ≈ semaine 20 (4,5 mois) | ≈ semaine 29 (7 mois) | ≈ semaine 32 |

Avec la marge pessimiste (×1,5), la V1 à 30 h/semaine peut atteindre **≈ 14 mois**. Les postes les plus incertains (Fo) sont : hitbox/réactions/latence, les 3 combattants, le cadre d'ultime, la sauvegarde et l'anti-triche.

## 21.5 Vision V2 / V3

| Version | Contenu |
|---|---|
| V2 | Serveurs réservés et Ranked, 4v4, Kill Cam, Perfect Dash, transformations, support manette, classements, défis quotidiens/hebdo, packs, MVP événementiels, zones secrètes, 1 nouveau combattant toutes les 4 à 8 semaines |
| V3 | Univers « comics » (archétypes originaux), Boss Raid, Tournoi, replays, saisons, variantes cachées d'ultimes, interactions entre combattants, VFX propres aux skins |

---

# 22. Glossaire

| Terme | Définition |
|---|---|
| Archétype | Type de personnage générique (ex. combattant élastique) qui n'appartient à aucune œuvre, à la base des combattants originaux |
| Arène | Zone de combat isolée où se joue un match |
| Assistance | Participation à un KO : ≥ 15 dégâts infligés à la victime dans les 10 s précédentes |
| BO3 | *Best of 3* : premier à 2 rounds gagnés |
| Buffer (mémoire d'entrée) | Entrée enregistrée pendant une animation et exécutée dès que possible |
| Cinématique | Courte séquence mise en scène (caméra imposée) d'un ultime réussi |
| Combattant | Personnage jouable |
| Cooldown | Temps d'attente avant de pouvoir réutiliser une action |
| Dash | Déplacement rapide et court ; offensif, défensif, latéral ou aérien |
| Disque de PVP | Plateforme circulaire du hub qui inscrit les joueurs dans une file de combat |
| Éclats | Monnaie gagnée en jouant |
| Éveil (jauge d') | Ressource de 0 à 100 qui débloque l'ultime |
| FFA | *Free For All* : chacun pour soi |
| Fosse | Zone du hub où le combat entre joueurs est libre, sans récompense |
| Garde | Blocage ; jauge de garde : résistance du blocage |
| Greybox (maquette grise) | Version de la map en formes simples, sans décoration, pour tester le gameplay |
| Hit-stop | Micro-gel de l'image à l'impact pour donner du poids aux coups |
| Hitbox | Volume d'une attaque qui détermine ce qu'elle touche |
| Hub | Map commune où les joueurs se retrouvent |
| Hurtbox | Volume vulnérable d'un combattant |
| Invulnérabilité (i-frames) | Courte période pendant laquelle un combattant ne peut pas être touché |
| KO | Élimination d'un combattant (PV ≤ 0) |
| Knockback | Recul forcé causé par un coup |
| M1 | Attaque légère (clic gauche) |
| Mannequin | Cible d'entraînement contrôlée par le serveur |
| Maîtrise | Progression propre à un combattant |
| MoSCoW | Priorisation : Must, Should, Could, Won't |
| MVP | *Most Valuable Player* : meilleur joueur du match selon le score pondéré |
| Parade parfaite | Garde déclenchée juste avant un impact, qui étourdit l'attaquant |
| Profil | Données sauvegardées d'un joueur |
| PV | Points de vie |
| R6 | Rig Roblox à 6 parties (tête, torse, 2 bras, 2 jambes) |
| Ragdoll | Effet « poupée de chiffon » où le corps devient mou |
| Rig | Squelette articulé d'un personnage |
| Round | Manche d'un match |
| Score de suspicion | Compteur de comportements anormaux d'un joueur, utilisé par l'anti-triche |
| Skin | Apparence alternative d'un combattant |
| Studs | Unité de distance de Roblox |
| Stun | Étourdissement : impossibilité d'agir pendant une durée |
| Télégraphie | Signal visuel et sonore qui annonce une attaque dangereuse |
| Ultime | Attaque la plus puissante d'un combattant, souvent cinématique |
| VFX | Effets visuels (particules, traînées, ondes, éclairs) |

---

# Annexe A — Décisions à confirmer

| ID | Sujet | Hypothèse retenue dans ce document | Justification | Conséquence si refusée | À confirmer par |
|---|---|---|---|---|---|
| D-01 | Langue de l'interface | Anglais + français, anglais par défaut si la langue du compte n'est pas le français | La majorité des joueurs Roblox ne parle pas français | Français seul : audience fortement réduite | Lil2ki + Léo |
| D-02 | Accès aux combattants | Tous gratuits en V1 ; modèle des combattants V2 à décider (gratuit, Éclats, ou Éclats + Robux) | Équité ; roster réduit en V1 | Vendre des combattants en Robux crée un risque de pay-to-win perçu | Lil2ki + Léo |
| D-03 | Taille des serveurs | 20 joueurs | 4 arènes + hub vivant ; à valider par ENF-PERF-004 | Plus de joueurs : risque de performance ; moins : hub vide | Mesure en S11 |
| D-04 | Éclats achetables en Robux | Non en V1 | Évite une monnaie payante et ses risques d'équilibre | Si oui : revenu supplémentaire, mais à encadrer | Lil2ki + Léo |
| D-05 | Prix en Robux | Emote 49–79, MVP 99, skin 149, pass 199 | Fourchettes habituelles des jeux du genre | Ajustables à tout moment par configuration | Lil2ki + Léo, au jalon Alpha |
| D-06 | Noms et designs définitifs des 3 combattants | Noms de travail et pistes visuelles de la section 10.6 | Respect de DV-01 | Renommer est simple (configuration) ; redessiner coûte du temps d'animation | Revue PI en S1 |
| D-07 | **Recalage du planning** | Périmètre Must conservé, V1 ≈ 9 mois à 30 h/semaine | La synthèse (850 h / 7 mois) sous-estimait ; détail = 1 150 h | **Option B** : 20 h/semaine chacun → V1 ≈ 7 mois. **Option C** : réduire la V1 (ex. Shade Lord en V1.1 −88 h, FFA en V1.1 −10 h, contenu MVP réduit −10 h) → ≈ 8 mois | Lil2ki + Léo |
| D-08 | Appareils de référence | PC-B = EliteBook de Lil2ki, MOB-A = téléphone d'un membre | Mesures reproductibles | Sans MOB-A, les cibles mobiles ne sont pas vérifiables | Lil2ki + Léo (modèles exacts) |
| D-09 | Propriété du jeu | Publication depuis un groupe Roblox commun | Assets et revenus partagés, pas de dépendance à un seul compte | Publication depuis un compte personnel : transfert compliqué plus tard | Lil2ki + Léo |
| D-10 | Éligibilité DevEx | À vérifier sur la documentation officielle Roblox avant l'alpha | Les conditions (âge, vérification, seuil) conditionnent la conversion des revenus | Revenus non convertibles tant que les conditions ne sont pas remplies | Lil2ki + Léo |
| D-11 | Rôles Scrum | Lil2ki = Product Owner et pilotage de l'IA ; Léo = intégration Studio, tests et animations ; Scrum Master tournant | Matériel et disponibilités respectifs | Répartition à ajuster après les 2 premiers sprints | Lil2ki + Léo |
| D-12 | Direction artistique du hub | « Cité-arène » stylisée, fin de journée | Lisible, adaptée à un jeu de combat, peu coûteuse | Autre thème : impact limité à la map | Lil2ki + Léo |
| D-13 | Touche de dash sur PC | E par défaut, choix E/Q au premier lancement | Q sert au déplacement en AZERTY | Q par défaut : gêne pour les joueurs AZERTY | Lil2ki + Léo |
