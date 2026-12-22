# État du projet

Tenu à jour par AG-00.

| Champ | Valeur |
|---|---|
| Mise à jour | 22/12/2026 (champ Dépôt, étape 7, lignes de T-006, T-010, T-014 et T-018, rang 5 bis de l'ordre de travail, points de suivi de T-010 et T-018, D-20 retirée des attentes du propriétaire) ; 21/12/2026 (lignes des étapes 1 et 2, autres points de suivi) |
| Phase | Plan accéléré, vague A (Alpha jouable) en cours (`docs/02-Agents/03-plan-accelere.md`) |
| Référence | CdCF v0.2 du 20/12/2026 (3 décisions du propriétaire ; `docs/01-CdCF/00-garde-historique.md`) |
| Dépôt | Branche `dev`. Point de synchronisation du 22/12/2026 : tout le travail en cours est commité (`bash tools/check/run.sh` : 458 tests réussis, build Rojo réussi) ; les statuts des fiches sont inchangés. Dépôt distant : GitHub privé `https://github.com/lil2ki/-Universal-battlegrounds` (D-20, décision du propriétaire du 22/12/2026) ; branches `main`, `dev` et `agents-ia` envoyées le 22/12/2026 (`dev` au commit `80d4879`) ; chaque envoi reste soumis à l'accord du propriétaire. Travail à deux : `CLAUDE.md`. |
| Sources de cet état | Fiches `docs/03-Suivi/taches/T-001` à `T-019` et `journal-decisions.md` |

## 1. Étapes

| Étape | Nom | Statut | Date | Commentaire |
|---|---|---|---|---|
| 0 | Cadrage et audit | ACCEPTÉE | 15/12/2026 | Critères satisfaits après les décisions DP-1, D-18, D-07, D-19 et E-06 du propriétaire (journal du 15/12/2026). |
| 1 | Analyse fonctionnelle | En cours (compressée 1-2-3) | 21/12/2026 | T-006 (spécification de l'Alpha, étapes 1 et 2) ACCEPTÉ avec réserves le 21/12. Passage refusé le 21/12 (journal) : FON-CTL-001, FON-CTL-002, FON-ADM-001, FON-ADM-002, FON-SPD-001 et FON-SPD-002 (Must V1) ne sont citées par aucune fiche et n'ont pas de responsable. Les exigences de la vague B n'ont pas de fiche, ce qui est normal en plan accéléré. Clore l'étape pour la seule vague A demanderait une dérogation du propriétaire (non demandée). |
| 2 | Conception UX/UI | En cours | 21/12/2026 | T-007 (15/12) et T-006 (21/12) ACCEPTÉS avec réserves. Passage refusé le 21/12 (journal) : maquettes de l'Alpha ni rendues en Studio ni essayées sur MOB-A (réserves de T-007) ; textes de `docs/06-UX/` modifiés le 20/12 sous T-012 (AN-04), à recontrôler ; parcours de la vague B non conçus. |
| 3 | Architecture Roblox et capacité | En cours (compressée) | 18/12/2026 | T-005 ACCEPTÉ avec réserves R1 à R3 (architecture courte, socle Rojo, réseau sécurisé). Critères de passage non évalués. |
| 4 | Prototype jouable | Non démarrée | | Aucune fiche dédiée : en plan accéléré, le prototype est couvert par la sortie de la vague A. |
| 5 | Fondations et hub | En cours (vague A) | 20/12/2026 | T-011 (hub gris, disques, match, MVP) À CORRIGER (revue AG-10 : S-01 à S-04). T-012 (interface client) À CORRIGER. T-019 (Training complet, FON-HUB-002, repris de T-011) créée. |
| 6 | Combat de base | En cours (vague A) | 20/12/2026 | T-009 ACCEPTÉ avec réserves (17/12). T-013 ACCEPTÉ avec réserves (16/12). T-014 à T-017 ACCEPTÉS avec réserves (18/12) et intégrés par AG-15. T-018 (buffer M1, anti-spam de parade) créée. Aucun scénario de combat joué en Studio. |
| 7 | Personnages et capacités | En cours (vague A) | 22/12/2026 | T-010 À CORRIGER (22/12) : lots 1 et 2 corrigés (S-05, S-06, S-07, AN-01 levés ; Poing Colosse à 0,7 s dans le code) ; reste le lot 2 bis (N-01, majeur, revue AG-10), puis le lot 3. |
| 8 | Modes PVP et matchmaking | En cours (vague A) | 20/12/2026 | 1v1 via disques dans T-011, À CORRIGER (voir l'étape 5). AN-01 de T-011 (traversée d'un disque à la marche) : décision du propriétaire du 20/12/2026, rien à changer ; à vérifier en Studio. Règle anti-farm robuste exigée avant la vague B. |
| 9 | MVP, cosmétiques et emotes | En cours (vague A, partiel) | 20/12/2026 | MVP simple : logique dans T-011, écran E-12 dans T-012. Cosmétiques et emotes en vague B. |
| 10 | Progression, boutique et sauvegarde | En cours (vague A, partiel) | 18/12/2026 | T-008 (sauvegarde) ACCEPTÉ avec réserves. Pass Supporter réduit : écran E-06 livré dans T-012. Progression et boutique en vague B. |
| 11 | Tests fonctionnels et de régression | Non démarrée | | En plan accéléré, les tests sont continus : chaque tâche passe le contrôle AG-09. |
| 12 | Tests de charge et capacité | Non démarrée | | Première mesure prévue en fin de vague A (DP-3). |
| 13 | Optimisation et validation finale | Non démarrée | | |
| 14 | Préparation et publication | Non démarrée | | |

## 2. Tâches

| Tâche | Objet | Responsable | Statut | Date | Prochaine action |
|---|---|---|---|---|---|
| T-001 à T-004 | Cadrage : inventaire, périmètre, risques, capacité | AG-03, AG-01, AG-12 | ACCEPTÉ | 14/12/2026 | Aucune |
| T-005 | Architecture courte et socle | AG-03 / AG-04 | ACCEPTÉ avec réserves | 18/12/2026 | Réserves R1 à R3 |
| T-006 | Spécification jouable de l'Alpha | AG-02 | ACCEPTÉ avec réserves | 22/12/2026 | R-01, R-03, R-04, R-05, R-08 et R-09 levées le 22/12 (V-01, V-02, V-04 écrits dans la spec ; `ChainWindow` depuis la fin réelle). Restent R-02 et R-06 (après les décisions sur T-010 et T-011) et R-10 (formulations de §3.1 et du bloc `Parry`, AG-02 avec R-02) |
| T-007 | UX/UI de l'Alpha | AG-08 | ACCEPTÉ avec réserves | 15/12/2026 | Rendu Studio et appareil MOB-A |
| T-008 | Sauvegarde et profil | AG-04 | ACCEPTÉ avec réserves | 18/12/2026 | Réserve R3 traitée sous T-012 (AN-05, AN-07) |
| T-009 | Combat et dash | AG-04 | ACCEPTÉ avec réserves | 17/12/2026 | Scénario Studio (R1) ; R4 levée par T-019 |
| T-010 | Rubber Brawler, Void Sorcerer, capacités et ultimes | AG-04 | À CORRIGER | 22/12/2026 | Lots 1 et 2 corrigés (recontrôle AG-09 et revue ciblée AG-10 du 22/12). Lot 2 bis : N-01 (victime déplacée à travers un mur, majeur), AN-09, N-02 (b), N-03, N-04 ; puis contrôle AG-09 et relecture AG-10 de N-01. Lot 3 après T-018 |
| T-011 | Hub, disques, match, MVP (Training complet passé à T-019) | AG-04 | À CORRIGER | 20/12/2026 | Lots 1 à 3 de la fiche, puis recontrôle AG-09 et revue ciblée AG-10 ; AN-01 fermée (propriétaire, 20/12), à vérifier en Studio |
| T-012 | Interface client de l'Alpha | AG-04 | À CORRIGER | 20/12/2026 | Priorités 1 à 6 de la fiche, puis recontrôle AG-09 |
| T-013 | Meshes Blender | AG-13 | ACCEPTÉ avec réserves | 16/12/2026 | Import Studio (R1), orientation des bras (R3) |
| T-014 | Animations R6 | AG-05 | ACCEPTÉ avec réserves | 22/12/2026 | Reprise du Poing Colosse à 42 f acceptée le 22/12, R5 levée. R6 : AG-15 remplace l'entrée `_Cast` du manifeste à l'intégration de T-010. R1 (rendu et import Studio, propriétaire) à R4 inchangées |
| T-015 | VFX | AG-06 | ACCEPTÉ avec réserves | 18/12/2026 | Lisibilité et performance en Studio |
| T-016 | Sons | AG-07 | ACCEPTÉ avec réserves | 18/12/2026 | Écoute en Studio |
| T-017 | Icônes, UI, textures | AG-14 | ACCEPTÉ avec réserves | 18/12/2026 | Revue visuelle AG-08, revue PI |
| T-018 | Combat commun : buffer M1, anti-spam de parade, filtre M1 du client | AG-04 | NON TESTÉ (fiche alignée) | 22/12/2026 | Rang 8 de l'ordre de travail. Fiche complétée le 22/12 après la levée de R-09 (règle de `ChainWindow`, réglage d'essai, suite à donner après l'acceptation). Exécutable en l'état |
| T-019 | Training complet et HUD Training | AG-04 | NON TESTÉ (créée) | 20/12/2026 | Dernière de l'ordre de travail d'AG-04 (après les corrections de T-011) |

## 3. Ordre de travail d'AG-04 (décision AG-00 du 20/12/2026)

1. T-010, lot 1 : S-07, S-05, S-06, AN-01 (bloquants ; S-06 protège aussi la boucle de match).
2. T-011, lot 1 : S-01, S-02, S-03 (robustesse de la boucle de match, limites de l'arène).
3. T-012, priorité 1 : bloc tactile à 12 boutons, saut Roblox masqué (jouable sur mobile).
4. T-012, priorité 2 : HUD de combat PC et mobile.
5. T-010, lot 2 : S-04 avec le module `Fighters/Pin`, S-03, S-01, Poing Colosse à 0,7 s. Livré et recontrôlé le 22/12/2026 (lots 1 et 2).
   - Rang 5 bis, T-010, lot 2 bis (décision AG-00 du 22/12/2026) : N-01, AN-09, N-02 (b), N-03, N-04, dès la fin de la passe en cours sur T-011. N-04 avant le branchement de `Pin` par T-011.
6. T-011, lot 2 : S-04 avec `Pin`, S-05, S-07 (réapparition), AN-06 et S-08 (éligibilité).
7. T-012, priorité 3 : disque et file, rounds, fin de partie, cérémonie MVP.
8. T-018 : buffer M1 à l'exécution, anti-spam de parade.
9. T-010, lot 3 : AN-02 à AN-04, test P-08.
10. T-011, lot 3 : AN-02, AN-03, AN-05, AN-07, purge de l'historique anti-farm, S-09 à S-13.
11. T-012, priorités 4 à 6 : régénération des textes (faisable à tout moment), tests et preuves, mineurs.
12. T-019 : Training complet.

Chaque fiche terminée passe au recontrôle AG-09, et à la revue ciblée AG-10 pour T-010, T-011, T-018 et T-019, avant la décision d'AG-00.

## 4. Sortie de la vague A : non atteinte

Condition (plan accéléré §2) : l'Alpha se joue de bout en bout dans Roblox Studio, en test local multi-clients, et les contrôles AG-09 et AG-10 sont passés.

Où en est-on au 20/12/2026 :
- aucun scénario Studio n'a été joué (T-009 à T-012, import des meshes de T-013, assets de T-014 à T-017) ;
- T-010, T-011 et T-012 sont à corriger ;
- T-018 et T-019 restent à faire.

## 5. En attente du propriétaire

- **Règle anti-farm robuste** (S-06 de T-011), avant toute attribution de gains en vague B : décision du propriétaire si elle change RG-PVP-02 ou RG-PVP-15.
- **Scénarios Studio** de T-009, T-010, T-011 et T-012, à jouer dès que le lot 1 de T-010 et les priorités 1 et 2 de T-012 sont livrés.
- **D-06**, revue PI (noms, designs, garde-fous HYP-T006-01, identités visuelles `[HYP]`), avant toute publication.
- **D-09** (groupe Roblox ou compte personnel), avant la fin de la vague A (plan accéléré §7).
- **D-22** (emails) : connecteur non configuré, aucun email envoyé.
- **Hypothèses `[HYP]` du CdCF** appliquées comme défauts réversibles, non tranchées : D-01, D-02 (RG-CHR-01), D-03 / DP-2 (20 joueurs par instance), D-04, D-05, D-12, D-13.

## 6. Points de suivi

- CdCF v0.2 : exports DOCX et PDF non régénérés. Ne sont pas reportés au CdCF : I-2 de T-009 (état `Cinématique` dans le diagramme 10.0.3, décision du propriétaire du 17/12/2026) et IC-02 à IC-11 (défauts réversibles, dans `docs/05-Design/`).
- Dette I-4 de T-010 : champ `point?` dans `UltimateCast` avant le FFA (vague B).
- S-02 de T-010 : contrat d'exemption pour l'anti-mouvement, à publier par AG-03 avant la fiche ADM. S-08 à S-14 avant la mesure SM-4.
- Interface : traduction EN du surnom et de l'archétype du Void Sorcerer, et doute PI sur « giant fist » (AG-08) : à faire valider par AG-02 et en revue PI.
- T-018 (22/12/2026) : R-03, R-05 et R-09 de T-006 sont levées ; V-01, V-02 et V-04 sont dans la spec, et la fiche porte la règle de `ChainWindow` (fin réelle). Le démarrage n'attend plus aucun document : il suit l'ordre de travail (§3, rang 8). Suites : après l'acceptation de T-018, AG-02 retire les mentions « code actuel » de la spec ; la mesure des points d'un client honnête faite sous T-018 (V-03) servira d'entrée à la future fiche FON-ADM-002 (voir le dernier point).
- T-010 (22/12/2026) : E-5 est inscrit au lot 3 de la fiche ; E-1 (`Ultimate.Activation` 0.70) est fait. À ajouter par AG-00 à la fiche T-011 après la passe en cours d'AG-04, pour son lot 2 : appeler `Pin.refresh` après chaque placement d'un personnage figé (`MatchFreeze`), et ne jamais appeler `clearFor` depuis un abonné d'un signal de `CombatApi` (N-03). AG-10 vérifie les deux à la revue de ce lot.
- E-6 fermé (21/12/2026) : le Training fait partie du hub au sens du CdCF (FON-HUB-001, FON-HUB-002, UC-11, FON-NAV-003 A2), donc `SwapContexts = { "Hub", "Training" }` est conforme. Reste à vérifier : la réapparition au point de la zone Training après un changement de combattant en Training. Sous T-011 (S-07) et T-012 (FON-NAV-003).
- Exigences Must V1 qu'aucune fiche ne cite (21/12/2026) : FON-CTL-001, FON-CTL-002, FON-ADM-001, FON-ADM-002, FON-SPD-001 et FON-SPD-002. AG-00 doit les rattacher à une fiche, ou constater leur couverture, et dire lesquelles relèvent de la vague A. C'est une condition du passage de l'étape 1.
