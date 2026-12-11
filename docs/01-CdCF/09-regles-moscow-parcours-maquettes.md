# 13. Règles métier transverses

Les règles propres à une fonctionnalité figurent dans sa fiche (`RG-<DOM>-NN`). Les règles ci-dessous s'appliquent à tout le jeu.

| ID | Règle |
|---|---|
| RG-GEN-01 | **Autorité serveur** : dégâts, KO, résultats, score MVP, récompenses, achats, inventaire, déblocages et validation des capacités sont décidés par le serveur. Le client envoie des intentions, jamais des résultats. |
| RG-GEN-02 | **Retour local immédiat** : toute action du joueur produit un retour visuel/sonore local dès la frame suivante ; si le serveur refuse, le client annule proprement. |
| RG-GEN-03 | **Configuration** : toute valeur d'équilibrage ou de contenu (dégâts, cooldowns, prix, récompenses, seuils) est en configuration, jamais en dur. |
| RG-GEN-04 | **Équité** : aucun achat ni niveau ne donne d'avantage de combat. |
| RG-GEN-05 | **Lisibilité** : toute attaque dangereuse (≥ 10 dégâts, non bloquable, ultime) est télégraphiée visuellement et auditivement ; aucun cosmétique ne peut masquer une télégraphie. |
| RG-GEN-06 | **Idempotence** : toute attribution (récompense de match, achat, récompense quotidienne) a un identifiant unique et ne s'applique qu'une fois. |
| RG-GEN-07 | **Propriété intellectuelle** : aucun nom, design, son, musique ou réplique protégé n'est intégré sans licence (CTR-PI). |
| RG-GEN-08 | **Langue** : tout texte affiché passe par une table de traduction (anglais + français `[HYP]`). |
| RG-GEN-09 | **Journalisation** : les refus serveur, achats, expulsions et erreurs de sauvegarde sont journalisés avec UserId et horodatage. |

---

# 14. Priorisation MoSCoW

| Catégorie | Définition | Fonctionnalités V1 | Charge |
|---|---|---|---|
| **Must** | Sans elle, la V1 ne sort pas | NAV-001/002/003/004/005/006/008/009/010, CTL-001/002, HUB-001/002/004, CBT-001/002/003/005/006/007/008/010, DSH-001 à 004, CHR-001 à 004, ULT-001, SPD-001/002, PVP-001 à 007, MVP-001 à 004, EMO-001 à 003, SKN-001/002, AUD-001/002, PRG-001/002/004/008, SHP-001/002, ADM-001/002 | 948 h |
| **Should** | Importante, peut glisser en V1.x | NAV-007, NAV-013, HUB-003, HUB-005, CBT-004, CBT-009, PVP-008, PVP-009, AUD-003, PRG-003, PRG-006, PRG-007, SHP-003 | 118 h |
| **Could** | Bonus si le temps le permet | PRG-005 | 12 h |
| **Won't (V1)** | Explicitement reportée | NAV-011/012, HUB-006, DSH-005, CHR-005, ULT-002/003, PVP-010 à 015, MVP-005, PRG-009/010, SHP-004 | — |

**Justification des choix sensibles**
- *Destruction décorative en Should* : forte valeur visuelle mais incertitude forte et coût en performance ; le combat reste complet sans elle.
- *2v2 en Should* : 1v1 et FFA couvrent duel et chaos ; le 2v2 ajoute la logique d'équipe (alliés, tir allié, équilibrage).
- *Parade en Should* : profondeur appréciée mais le combat fonctionne avec garde + attaque lourde.
- *Pass Supporter en Should mais prévu dans l'alpha* : seul revenu de l'alpha (DV-02) pour un coût faible (6 h).

---

# 15. Parcours utilisateurs

## 15.1 Première session (nouveau joueur)

```mermaid
journey
    title Première session d'un nouveau joueur
    section Arrivée
      Chargement avec logo et progression: 4: Joueur
      Tutoriel guidé en 5 étapes: 4: Joueur
    section Découverte
      Combo M1 sur mannequin: 5: Joueur
      Dash vers et loin du mannequin: 5: Joueur
      Capacité 1: 5: Joueur
    section Premier combat
      Monter sur un disque 1v1: 4: Joueur
      Décompte puis arène: 4: Joueur
      Combat en 3 rounds: 5: Joueur
      Cérémonie MVP: 5: Joueur
    section Après
      Gains XP et Éclats: 4: Joueur
      Ouvrir Cosmétiques et voir ce qui est débloquable: 3: Joueur
```

## 15.2 Boucle de jeu principale

```mermaid
flowchart LR
    HUB[Hub] --> CHOIX{Envie ?}
    CHOIX -- s'entraîner --> TR[Training] --> HUB
    CHOIX -- combat rapide --> FO[Fosse] --> HUB
    CHOIX -- combat classé du serveur --> DQ[Disque] --> MATCH[Match] --> MVP[MVP + fin] --> GAINS[XP, Éclats, maîtrise] --> HUB
    CHOIX -- personnaliser --> COS[Cosmétiques / Boutique] --> HUB
```

La boucle de **rétention** repose sur : la progression visible à chaque match (XP, maîtrise), les objectifs de déblocage (skins alternatifs à 500 Éclats ou maîtrise 5), la récompense quotidienne et la célébration MVP qui donne envie de posséder une animation premium.

## 15.3 Parcours d'achat

```mermaid
sequenceDiagram
    actor J as Joueur
    participant UI as Boutique (client)
    participant RB as Roblox
    participant S as Serveur
    J->>UI: Sélectionne « Éclipse » (149 R$)
    UI->>UI: Prévisualisation
    J->>UI: Acheter
    UI->>RB: Afficher la fenêtre d'achat officielle
    J->>RB: Confirme
    RB->>S: Reçu d'achat (identifiant unique)
    S->>S: Reçu déjà traité ? Non → ajoute à l'inventaire
    S->>S: Sauvegarde immédiate du profil
    S-->>RB: Achat traité
    S-->>UI: Objet débloqué
    UI-->>J: « Objet débloqué ! Équiper ? »
```

## 15.4 Parcours d'un joueur mobile

Identique au parcours 15.1, avec : qualité VFX « Auto » qui choisit Bas ou Moyen, visée assistée des capacités (RG-NAV-10), bouton « Cible » mis en avant dans le tutoriel.

---

# 16. Maquettes fonctionnelles à prévoir

Les maquettes sont à réaliser **avant** le développement de l'interface concernée (Definition of Ready). Format conseillé : croquis papier photographié ou maquette rapide dans Studio, en version PC et mobile.

| ID | Écran | Éléments obligatoires | Fonctionnalité | Sprint cible `[HYP]` |
|---|---|---|---|---|
| MQ-01 | Écran de chargement | Logo, barre en 2 étapes, bouton « Passer » à 10 s, bouton « JOUER » | NAV-001 | Fondations |
| MQ-02 | Hub — bandeau de menu | 5 boutons, niveau, XP, Éclats, pastilles de nouveauté | NAV-002 | Fondations |
| MQ-03 | HUD de combat PC | PV, garde, Éveil, capacités 1–4, dash, chrono, score, fil des KO, combo | NAV-008 | Combat |
| MQ-04 | HUD de combat mobile | Même contenu + joystick, boutons tactiles (FON-NAV-010) sans chevauchement | NAV-008/010 | Combat |
| MQ-05 | Menu Combattants | Grille de cartes, panneau de détail, capacités, maîtrise, « Équiper » | NAV-003 | Combattants |
| MQ-06 | Menu Cosmétiques | 3 onglets, grille d'objets, statuts, prévisualisation 3D, boutons | NAV-004 | Personnalisation |
| MQ-07 | Boutique | En vedette, sections, fiche d'offre, prix R$/Éclats | NAV-005 | Boutique |
| MQ-08 | Paramètres | Toutes les lignes de FON-NAV-006, regroupées Audio / Vidéo / Contrôles / Langue | NAV-006 | Fondations |
| MQ-09 | Panneau de disque | Mode, joueurs « x/y », état, décompte ; couleurs d'état de l'anneau | PVP-001/002 | PVP |
| MQ-10 | Cérémonie MVP | Cadrage caméra, bandeau MVP, bouton « Passer » | MVP-002 | MVP |
| MQ-11 | Écran de fin | Résultat, tableau des scores avec détail MVP, gains, bouton retour | NAV-009 | PVP |
| MQ-12 | Roue d'emotes | 8 emplacements, sélection souris/pouce, emplacement vide « + » | EMO-001 | Personnalisation |
| MQ-13 | Profil | Onglets Général / Combattants / Titres | NAV-007 | Progression |
| MQ-14 | Panneau Training | Options, compteurs | HUB-002 | Combat |
| MQ-15 | Tutoriel | 5 bulles d'étapes, bouton « Passer » | NAV-013 | Personnalisation |
| MQ-16 | Plan du hub | Vue de dessus avec les 6 zones et les distances | HUB-001 | Fondations |
