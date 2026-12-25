# État du projet

Tenu à jour par AG-00.

| Champ | Valeur |
|---|---|
| Mise à jour | 25/12/2026 (ligne de T-011 ; étapes 5 et 8 ; ordre de travail : rangs 2, 6 et 10, passes en parallèle ; attentes du propriétaire : ajouts au scénario Studio de T-011 ; point de suivi de T-011 ; ligne et point de suivi de T-017) ; 22/12/2026 (champ Dépôt ; étapes 1, 3, 5, 6, 7 et 13 ; lignes de T-006, T-010 à T-012, T-014, T-017, T-018 et T-020 à T-024 ; ordre de travail : rangs 5 bis, 8 bis et 13, passes en parallèle ; sortie de la vague A ; attentes du propriétaire ; points de suivi de T-010, T-011, T-017, T-018 et des exigences sans fiche ; D-20 retirée des attentes du propriétaire) ; 21/12/2026 (ligne de l'étape 2, autres points de suivi) |
| Phase | Plan accéléré, vague A (Alpha jouable) en cours (`docs/02-Agents/03-plan-accelere.md`) |
| Référence | CdCF v0.2 du 20/12/2026 (3 décisions du propriétaire ; `docs/01-CdCF/00-garde-historique.md`) |
| Dépôt | Branche `dev`. Point de synchronisation `d97cf4b` du 22/12/2026 : lots 1 et 2 de T-011, compléments de T-010, revue visuelle d'AG-08 pour T-017, fiches T-020 à T-024. `bash tools/check/run.sh`, d'après le message du commit : toutes les vérifications passent (Lune 508/508, build Rojo réussi). Les statuts des fiches y sont inchangés. **Non envoyé** : `dev` a un commit d'avance sur `origin/dev` (`ab8b501`, d'après la référence locale). Les inscriptions d'AG-00 faites après ce point (journal, état, fiche T-017) ne sont pas commitées. Dépôt distant : GitHub privé `https://github.com/lil2ki/-Universal-battlegrounds` (D-20, décision du propriétaire du 22/12/2026) ; branches `main`, `dev` et `agents-ia` envoyées le 22/12/2026 ; chaque envoi reste soumis à l'accord du propriétaire. Travail à deux : `CLAUDE.md`. |
| Sources de cet état | Fiches `docs/03-Suivi/taches/T-001` à `T-024` et `journal-decisions.md` |

## 1. Étapes

| Étape | Nom | Statut | Date | Commentaire |
|---|---|---|---|---|
| 0 | Cadrage et audit | ACCEPTÉE | 15/12/2026 | Critères satisfaits après les décisions DP-1, D-18, D-07, D-19 et E-06 du propriétaire (journal du 15/12/2026). |
| 1 | Analyse fonctionnelle | En cours (compressée 1-2-3) | 22/12/2026 | T-006 (spécification de l'Alpha, étapes 1 et 2) ACCEPTÉ avec réserves le 21/12. Passage refusé le 21/12, puis réévalué le 22/12 : NON ACCORDÉ (journal). Le motif du 21/12 est levé : les six exigences Must V1 sans fiche (FON-CTL-001, FON-CTL-002, FON-ADM-001, FON-ADM-002, FON-SPD-001, FON-SPD-002) sont rattachées à T-020 à T-024, avec un responsable, et chaque exigence FON Must V1 de la vague A a une fiche. Le critère n'est pas satisfait pour autant : 14 exigences Must V1 de la vague B n'ont pas de fiche, ce qui est normal en plan accéléré, alors que le critère vise chaque exigence. Clore l'étape pour la seule vague A demanderait une dérogation du propriétaire (non demandée). |
| 2 | Conception UX/UI | En cours | 21/12/2026 | T-007 (15/12) et T-006 (21/12) ACCEPTÉS avec réserves. Passage refusé le 21/12 (journal) : maquettes de l'Alpha ni rendues en Studio ni essayées sur MOB-A (réserves de T-007) ; textes de `docs/06-UX/` modifiés le 20/12 sous T-012 (AN-04), à recontrôler ; parcours de la vague B non conçus. |
| 3 | Architecture Roblox et capacité | En cours (compressée) | 22/12/2026 | T-005 ACCEPTÉ avec réserves R1 à R3 (architecture courte, socle Rojo, réseau sécurisé). T-022 (contrat d'exemption de l'anti-mouvement, AG-03, documents seulement) créée le 22/12, en cours. Critères de passage non évalués. |
| 4 | Prototype jouable | Non démarrée | | Aucune fiche dédiée : en plan accéléré, le prototype est couvert par la sortie de la vague A. |
| 5 | Fondations et hub | En cours (vague A) | 25/12/2026 | T-011 (hub gris, disques, match, MVP) À CORRIGER, limité au lot 3 : lots 1 et 2 corrigés pour la logique (décision AG-00 du 25/12), NON TESTÉS en jeu ; lot 3 complété le 25/12 (points 8 à 23). T-012 (interface client) À CORRIGER : priorités 1, 2 et 4 livrées le 21/12, priorité 3 en cours. T-019 (Training complet, FON-HUB-002, repris de T-011) à faire. Créées le 22/12 : T-020 (déplacement, course, caméra, entrées PC) et T-021 (socle d'administration). |
| 6 | Combat de base | En cours (vague A) | 22/12/2026 | T-009 ACCEPTÉ avec réserves (17/12). T-013 ACCEPTÉ avec réserves (16/12). T-014 à T-017 ACCEPTÉS avec réserves (18/12) et intégrés par AG-15. T-018 (buffer M1, anti-spam de parade) en cours depuis le 22/12. Aucun scénario de combat joué en Studio. |
| 7 | Personnages et capacités | En cours (vague A) | 22/12/2026 | T-010 À CORRIGER (22/12) : lots 1 et 2 corrigés (S-05, S-06, S-07, AN-01 levés ; Poing Colosse à 0,7 s dans le code) ; lot 2 bis en cours (N-01, majeur, revue AG-10), puis le lot 3. T-024 (apparition et mort, FON-SPD-001 et FON-SPD-002) créée le 22/12, en vague B par défaut réversible, en attente du propriétaire (§5). |
| 8 | Modes PVP et matchmaking | En cours (vague A) | 25/12/2026 | 1v1 via disques dans T-011, À CORRIGER, limité au lot 3 (voir l'étape 5). AN-01 de T-011 (traversée d'un disque à la marche) : décision du propriétaire du 20/12/2026, rien à changer ; à vérifier en Studio. Avant toute attribution de gains (vague B) : règle anti-farm robuste, N-04 (zones de l'arène inatteignables pour un joueur honnête) et choix des gains d'une fin forcée. |
| 9 | MVP, cosmétiques et emotes | En cours (vague A, partiel) | 20/12/2026 | MVP simple : logique dans T-011, écran E-12 dans T-012. Cosmétiques et emotes en vague B. |
| 10 | Progression, boutique et sauvegarde | En cours (vague A, partiel) | 18/12/2026 | T-008 (sauvegarde) ACCEPTÉ avec réserves. Pass Supporter réduit : écran E-06 livré dans T-012. Progression et boutique en vague B. |
| 11 | Tests fonctionnels et de régression | Non démarrée | | En plan accéléré, les tests sont continus : chaque tâche passe le contrôle AG-09. |
| 12 | Tests de charge et capacité | Non démarrée | | Première mesure prévue en fin de vague A (DP-3). |
| 13 | Optimisation et validation finale | Non démarrée | 22/12/2026 | T-023 (anti-triche et administration complète, FON-ADM-002) créée le 22/12, vague B, fiche courte. Préalable : T-022. |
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
| T-010 | Rubber Brawler, Void Sorcerer, capacités et ultimes | AG-04 | À CORRIGER | 22/12/2026 | Lots 1 et 2 corrigés (recontrôle AG-09 et revue ciblée AG-10 du 22/12). Lot 2 bis en cours (passe d'AG-04 lancée le 22/12, copie séparée) : N-01 (victime déplacée à travers un mur, majeur), AN-09, N-02 (b), N-03, N-04 ; puis contrôle AG-09 et relecture AG-10 de N-01. Lot 3 après T-018 |
| T-011 | Hub, disques, match, MVP (Training complet passé à T-019) | AG-04 | À CORRIGER | 25/12/2026 | Lots 1 et 2 corrigés pour la logique (décision AG-00 du 25/12, après le recontrôle AG-09 et la revue ciblée AG-10 du 22/12) ; S-03, S-04, S-07 NON TESTÉS en jeu. Lot 3 à faire (rang 10) : points 8 à 12, plus les points 13 à 23 (tests RC-01 à RC-05, gardes RC-06, RC-07, RC-08, N-01 avec le seuil de 30 studs, N-02, N-03, N-05 à N-07, perdant visible à la cérémonie). Ensuite : AG-09, AG-10, scénario Studio du propriétaire. AN-01 fermée (propriétaire, 20/12), à vérifier en Studio |
| T-012 | Interface client de l'Alpha | AG-04 | À CORRIGER | 22/12/2026 | Priorités 1, 2 et 4 livrées le 21/12 (à recontrôler). Priorité 3 en cours (passe d'AG-04 lancée le 22/12, copie séparée). Ensuite : priorités 5 et 6, recontrôle AG-09 |
| T-013 | Meshes Blender | AG-13 | ACCEPTÉ avec réserves | 16/12/2026 | Import Studio (R1), orientation des bras (R3) |
| T-014 | Animations R6 | AG-05 | ACCEPTÉ avec réserves | 22/12/2026 | Reprise du Poing Colosse à 42 f acceptée le 22/12, R5 levée. R6 : AG-15 remplace l'entrée `_Cast` du manifeste à l'intégration de T-010. R1 (rendu et import Studio, propriétaire) à R4 inchangées |
| T-015 | VFX | AG-06 | ACCEPTÉ avec réserves | 18/12/2026 | Lisibilité et performance en Studio |
| T-016 | Sons | AG-07 | ACCEPTÉ avec réserves | 18/12/2026 | Écoute en Studio |
| T-017 | Icônes, UI, textures | AG-14 | ACCEPTÉ avec réserves | 25/12/2026 | R1 : volets « revue visuelle AG-08 » (22/12) et « gabarit des vêtements » (25/12) levés. Restent : revue PI au propriétaire (D-06) ; vérification en jeu (rendu Studio et MOB-A ; CT-26, textures sur un avatar R6, pendant la séance d'import de T-013 et de T-014) ; R3 (`assets-ui.md`, AG-08) ; R5 (points à surveiller en jeu avec T-012 ; finitions P2 en vague B). AN-07 (étoiles du Void Sorcerer pas en miroir exact) : pour information au propriétaire, reprise courte par AG-14 s'il en veut un. Reprise, contrôle et intégration non commités |
| T-018 | Combat commun : buffer M1, anti-spam de parade, filtre M1 du client | AG-04 | NON TESTÉ (en cours) | 22/12/2026 | Rang 8 de l'ordre de travail : passe d'AG-04 lancée le 22/12, copie séparée. Ensuite : contrôle AG-09 et revue ciblée AG-10 |
| T-019 | Training complet et HUD Training | AG-04 | NON TESTÉ (créée) | 20/12/2026 | Rang 12 de l'ordre de travail d'AG-04 (après les corrections de T-011) |
| T-020 | Déplacement, course, caméra et schéma d'entrées PC (FON-CTL-001, FON-CTL-002) | AG-04 | NON TESTÉ (créée) | 22/12/2026 | Vague A, rang 8 bis, après T-018. Le point 2 (verrouillage, dans `CombatController.luau`) attend l'acceptation de T-018. P-1 et P-2 pour AG-02, non bloquants |
| T-021 | Outils d'administration : socle de l'Alpha (FON-ADM-001, partie vague A ; TS-SEC-05) | AG-04 | NON TESTÉ (créée) | 22/12/2026 | Vague A, rang 13, après T-019 ; accesseur de `MatchService` après la clôture de T-011. UserId des administrateurs : propriétaire (§5) |
| T-022 | Contrat d'exemption de l'anti-mouvement (S-02 de la revue de T-010) | AG-03 | NON TESTÉ (en cours) | 22/12/2026 | Documents seulement (`architecture-v1.md`). Lancée le 22/12, en parallèle d'AG-04. Ensuite : relecture AG-09 et revue AG-10 |
| T-023 | Anti-triche et administration complète (FON-ADM-002, reste de FON-ADM-001) | AG-04 | NON TESTÉ (créée) | 22/12/2026 | Vague B, fiche courte, à compléter par AG-00 au démarrage de la vague B. Préalables : T-022, T-021 |
| T-024 | Animations d'apparition et de mort (FON-SPD-001, FON-SPD-002) | AG-04 | NON TESTÉ (créée) | 22/12/2026 | Vague B par défaut réversible, en attente du propriétaire (§5). Fiche courte, à compléter au démarrage ; code après la clôture de T-010, T-011 et T-019 |

## 3. Ordre de travail d'AG-04 (décision AG-00 du 20/12/2026, complétée le 22/12/2026)

1. T-010, lot 1 : S-07, S-05, S-06, AN-01 (bloquants ; S-06 protège aussi la boucle de match). Livré et recontrôlé le 22/12/2026.
2. T-011, lot 1 : S-01, S-02, S-03 (robustesse de la boucle de match, limites de l'arène). Livré le 22/12/2026 avec le lot 2 ; décision au rang 6.
3. T-012, priorité 1 : bloc tactile à 12 boutons, saut Roblox masqué (jouable sur mobile). Livrée le 21/12/2026, à recontrôler.
4. T-012, priorité 2 : HUD de combat PC et mobile. Livrée le 21/12/2026, à recontrôler.
5. T-010, lot 2 : S-04 avec le module `Fighters/Pin`, S-03, S-01, Poing Colosse à 0,7 s. Livré et recontrôlé le 22/12/2026 (lots 1 et 2).
   - Rang 5 bis, T-010, lot 2 bis (décision AG-00 du 22/12/2026) : N-01, AN-09, N-02 (b), N-03, N-04. **En cours** depuis le 22/12/2026. La condition « N-04 avant le branchement de `Pin` par T-011 » est dépassée : T-011 a branché `Pin` dans sa passe des lots 1 et 2, avec la seule clé `Player` (preuves §7.4, contrat 3). AG-10 vérifie ce point à la revue en cours (journal du 22/12/2026).
6. T-011, lot 2 : S-04 avec `Pin`, S-05, S-07 (réapparition), AN-06 et S-08 (éligibilité). Livré le 22/12/2026, avec le lot 1 ; recontrôlé par AG-09 et revu par AG-10 le 22/12/2026. **Lots 1 et 2 corrigés pour la logique** (décision AG-00 du 25/12/2026) ; S-03, S-04 et S-07 NON TESTÉS en jeu (scénario du propriétaire).
7. T-012, priorité 3 : disque et file, rounds, fin de partie, cérémonie MVP. **En cours** depuis le 22/12/2026.
8. T-018 : buffer M1 à l'exécution, anti-spam de parade. **En cours** depuis le 22/12/2026.
   - Rang 8 bis, T-020 (décision AG-00 du 22/12/2026) : course, verrouillage de cible, caméra, schéma d'entrées PC. Peut commencer dès la livraison de T-018 ; son point 2 (verrouillage, dans `CombatController.luau`) attend l'acceptation de T-018.
9. T-010, lot 3 : AN-02 à AN-04, test P-08, E-5.
10. T-011, lot 3 (complété le 25/12/2026, fiche T-011, points 8 à 23) :
    - points d'origine : AN-02, AN-03, AN-05, AN-07, purge de l'historique anti-farm, S-09 à S-13 ;
    - ajouts : tests RC-01 à RC-05, gardes RC-06 de l'adaptateur, `CountdownCancelled` en attente d'arène (RC-07), expiration des demandes de réapparition (RC-08), N-01 avec le seuil de 30 studs, N-02, N-03, N-05 à N-07, perdant visible à la cérémonie.

    Fichiers disjoints des passes en cours (rangs 5 bis, 7 et 8, et T-022) : la passe peut être lancée en parallèle (plan accéléré §5.3, règle 1).
11. T-012, priorités 4 à 6 : régénération des textes (priorité 4 livrée le 21/12/2026), tests et preuves, mineurs.
12. T-019 : Training complet.
13. T-021 (décision AG-00 du 22/12/2026) : socle d'administration (contrôle d'accès, `kick`, `status`, `cooldowns`, `hitboxes`), après T-019 ; accesseur de `MatchService` après la clôture de T-011.

**Passes en parallèle (22/12/2026).** Les rangs 5 bis, 7 et 8 ont été lancés en parallèle par la session coordinatrice, dans des copies séparées, avec des périmètres de fichiers disjoints (plan accéléré §5.3, règle 1). Le rang 6, alors au contrôle, est décidé le 25/12/2026 (rang 10 ensuite). T-022 (AG-03, documents seulement) avance en parallèle. L'intégration reste séquentielle, par AG-15.

Chaque fiche terminée passe au recontrôle AG-09, et à la revue ciblée AG-10 pour T-010, T-011, T-018, T-019, T-020 et T-021, avant la décision d'AG-00.

## 4. Sortie de la vague A : non atteinte

Condition (plan accéléré §2) : l'Alpha se joue de bout en bout dans Roblox Studio, en test local multi-clients, et les contrôles AG-09 et AG-10 sont passés.

Où en est-on au 22/12/2026 :
- aucun scénario Studio n'a été joué (T-009 à T-012, import des meshes de T-013, assets de T-014 à T-017) ;
- T-010, T-011 et T-012 sont à corriger, et des passes de correction ou de contrôle sont en cours sur les trois ;
- T-018 est en cours ; T-019, T-020 et T-021 restent à faire (T-020 et T-021 sont entrées dans la vague A le 22/12/2026) ;
- T-024 (apparition et mort) est hors de la vague A, sauf décision contraire du propriétaire (§5).

## 5. En attente du propriétaire

- **Règle anti-farm robuste** (S-06 de T-011), avant toute attribution de gains en vague B : décision du propriétaire si elle change RG-PVP-02 ou RG-PVP-15.
- **Scénarios Studio** de T-009, T-010, T-011 et T-012, à jouer dès que le lot 1 de T-010 et les priorités 1 et 2 de T-012 sont livrés. Condition remplie : livraisons du 21/12/2026 (T-012) et du 22/12/2026 (T-010), au point de synchronisation `d97cf4b`. Des corrections sont encore en cours sur ces fiches.
- **Scénario Studio de T-011 : ajouts des lots 1 et 2** (22/12/2026, inscrits le 25/12/2026). Ils s'ajoutent au scénario existant (`T-011-preuves.md` §5 et §7.6 ; §7 du contrôle AG-09) :
  - **R.6 du recontrôle AG-09** :
    - 4 b : garde tenue sur un disque, `queue.not_ready` ;
    - 4 c : mort d'un inscrit juste avant le lancement ; noter ce que voit l'autre joueur (RC-07) ;
    - 5 et 6 : `Anchored` pendant la préparation, puis `GetNetworkOwner()` au `RoundStart` des rounds 1 et 2 ;
    - 6 b : `PivotTo` hors de l'arène depuis la console client, intrus venu du hub, chute dans le vide, et 2 s contre le mur sans signal ;
    - 6 c : un seul `CharacterAdded` après un KO ; Reset au hub, réapparition après 3 s ;
    - 6 d : combat réactivé au retour au hub (RC-01) ;
    - 9 : forfait pendant un Grappin ;
    - 9 b : reconnexion avant la fin du match.
  - **§G de la revue ciblée AG-10** :
    - 6 b : répétition du signal en replaçant J1 hors de l'arène à chaque image ;
    - 6 c : relever `workspace.SignalBehavior` ;
    - 6 e : suppression de la `HumanoidRootPart` par le client ;
    - mémoire : compteur d'instances avant et après 50 réapparitions, et `workspace.PlayerCharacterDestroyBehavior`.
  - **Calendrier** : le lot 3 change les résultats attendus de 6 b (un seul signal par sortie), de 6 c (aucun passage par le hub) et de l'étape 7 (perdant visible face au MVP). AG-00 conseille une seule séance après le lot 3. Les autres étapes peuvent être jouées dès maintenant.
- **Contenu de l'Alpha publique face à la roadmap du CdCF** (journal du 22/12/2026). FON-SPD-001 et FON-SPD-002 (Must V1, apparition et mort) sont placées en vague B (T-024), par défaut réversible. Ce n'est pas un changement du périmètre V1 : elles restent livrées avant la V1. Mais c'est un écart avec le CdCF sur le contenu de l'Alpha publique : la roadmap (21.2, phase 3a) les met avant le jalon Alpha, et l'étape 5 de FON-NAV-001 et de FON-NAV-003 joue l'animation d'apparition. Même question, de moindre portée, pour le reste de FON-ADM-001 (T-023). Option : les faire entrer en vague A. Animations et sons sont exportés, 3 VFX restent à produire, et le code viendrait après la clôture de T-010, T-011 et T-019. E6 BLOQUÉ (connecteur non configuré).
- **UserId des administrateurs** (T-021 ; FON-ADM-001 : « Lil2ki et Léo »). En attendant, la liste reste vide ; les essais à plusieurs clients passent par le drapeau Studio.
- **Publication de l'Alpha avant T-023** (vague B) : la triche de déplacement (vitesse, téléportation) reste possible. À décider avant toute publication sur Roblox.
- **D-06**, revue PI (noms, designs, garde-fous HYP-T006-01, identités visuelles `[HYP]`), avant toute publication. Deux points soumis par AG-08 pour T-017 (22/12/2026) : `UB_UI_Supporter_Preview` (avatar proche de l'avatar par défaut de Roblox) et le logo, dont le nom relève d'une vérification de marque.
- **D-09** (groupe Roblox ou compte personnel), avant la fin de la vague A (plan accéléré §7).
- **D-22** (emails) : connecteur non configuré, aucun email envoyé.
- **Hypothèses `[HYP]` du CdCF** appliquées comme défauts réversibles, non tranchées : D-01, D-02 (RG-CHR-01), D-03 / DP-2 (20 joueurs par instance), D-04, D-05, D-12, D-13.

## 6. Points de suivi

- CdCF v0.2 : exports DOCX et PDF non régénérés. Ne sont pas reportés au CdCF : I-2 de T-009 (état `Cinématique` dans le diagramme 10.0.3, décision du propriétaire du 17/12/2026) et IC-02 à IC-11 (défauts réversibles, dans `docs/05-Design/`).
- Dette I-4 de T-010 : champ `point?` dans `UltimateCast` avant le FFA (vague B).
- S-02 de T-010 : le contrat d'exemption pour l'anti-mouvement est désormais T-022 (AG-03, documents seulement, en cours depuis le 22/12/2026). C'est le préalable de T-023, la fiche ADM de la vague B. S-08 à S-14 avant la mesure SM-4.
- Interface : traduction EN du surnom et de l'archétype du Void Sorcerer, et doute PI sur « giant fist » (AG-08) : à faire valider par AG-02 et en revue PI.
- T-018 (22/12/2026) : R-03, R-05 et R-09 de T-006 sont levées ; V-01, V-02 et V-04 sont dans la spec, et la fiche porte la règle de `ChainWindow` (fin réelle). Le démarrage n'attendait plus aucun document : la passe d'AG-04 est en cours depuis le 22/12/2026 (§3, rang 8). Suites : après l'acceptation de T-018, AG-02 retire les mentions « code actuel » de la spec ; la mesure des points d'un client honnête faite sous T-018 (V-03) servira d'entrée à T-023 (FON-ADM-002, vague B).
- T-010 (22/12/2026) : E-5 est inscrit au lot 3 de la fiche ; E-1 (`Ultimate.Activation` 0.70) est fait.
- T-011 (25/12/2026) :
  - **Contrats de `Pin`** : vérifiés par AG-09 (R-08 à R-10) et AG-10 (§B) le 22/12, et inscrits dans la fiche avec la décision d'AG-00 du 25/12. La clé `Player` seule ne dépend pas de N-04 du lot 2 bis de T-010. NON TESTÉ en jeu.
  - **Catégorie `Teleport` confirmée pour `arena_bounds`** (journal du 25/12/2026). Le §8.11 d'`architecture-v1.md` (T-022) l'annonce déjà.
  - **Avant que T-023 compte ces points** : points 17 et 18 du lot 3 de T-011, N-01 de T-010, règles 6 et 7 du §8.11.
  - **Avant toute attribution de gains (vague B)** : règle anti-farm (S-06), N-04, et le choix des gains d'une fin forcée (nul ou aucun gain), par AG-00.
  - **Renvois** : texte `queue.not_ready` à AG-08 (T-012) ; désancrage des mannequins par `Pin` à T-019, à son démarrage.
- T-017 (22/12/2026, mis à jour le 25/12/2026) : à inscrire par AG-00 dans la fiche T-012 après la passe en cours d'AG-04 (priorité 3) : afficher les icônes de capacités, qui sont des carrés opaques, dans un cadre rond (`UICorner` 0,5). Source : rapport AG-08, §2.7 note 1 et §6.1 point 5 ; réserve R5 de T-017. La reprise des textures de vêtements par AG-14 (R1, volet gabarit) est faite : volet levé le 25/12/2026 (journal).
- E-6 fermé (21/12/2026) : le Training fait partie du hub au sens du CdCF (FON-HUB-001, FON-HUB-002, UC-11, FON-NAV-003 A2), donc `SwapContexts = { "Hub", "Training" }` est conforme. Reste à vérifier : la réapparition au point de la zone Training après un changement de combattant en Training. Sous T-011 (S-07) et T-012 (FON-NAV-003).
- Exigences Must V1 qu'aucune fiche ne citait le 21/12/2026 : rattachées le 22/12/2026 (journal). **Vague A** : FON-CTL-001 et FON-CTL-002 (T-020), socle de FON-ADM-001 (T-021). **Vague B** : FON-ADM-002 et le reste de FON-ADM-001 (T-023, avec le préalable T-022 dès maintenant), FON-SPD-001 et FON-SPD-002 (T-024, en attente du propriétaire, §5). Ce motif du refus de passage de l'étape 1 est levé. Reste, pour le critère de l'étape 1 : les 14 exigences Must V1 de la vague B sans fiche, dont les fiches se créent au démarrage de la vague B. Points P-1 et P-2 de T-020 : à écrire par AG-02 dans `alpha-gameplay.md`, avec R-02 et R-10 de T-006.
