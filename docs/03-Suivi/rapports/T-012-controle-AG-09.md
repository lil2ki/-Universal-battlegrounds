# T-012 — Contrôle indépendant (AG-09)

| Champ | Valeur |
|---|---|
| Tâche | T-012 « Interface client de l'Alpha : écrans, HUD, contrôles mobiles, textes » (FON-NAV-001, 002, 003, 006, 008, 009, 010 ; FON-SHP-003 réduit A-04) |
| Contrôleur | AG-09 (n'a écrit aucun code de T-012) |
| Date | 20/12/2026 |
| Version contrôlée | commit `beb1994` (branche `dev`) |
| Documents lus | fiche T-012, `docs/06-UX/alpha-ux.md` (titres, §3.9, §3.10), `strings.md`, `T-007-controle-AG-09.md`, `T-008-controle-AG-09.md` (R3), `T-010-controle-AG-09.md` (modèle), fiches `rubber-brawler.md` et `void-sorcerer.md`, `src/client/Controllers/UI/**`, `src/client/Input/**`, `src/shared/Strings/**`, `src/shared/Config/UI.luau`, `tools/gen_strings.py` |
| Modifications de livrables | Aucune. Tout a été exécuté dans une **copie** du dépôt (dossier temporaire), y compris `run.sh` (qui régénère `Assets.luau` et écrit `build/`) et les mutations |
| Limites | Aucun rendu Studio, aucun appareil. Le dépôt contient des modifications d'autres agents non commitées (`docs/05-Design/**`, `T-006.md`, `T-010.md`) : la copie les contient, aucune n'agit sur le code de T-012 |

## 1. Synthèse

**Verdict proposé à AG-00 : À CORRIGER.** Le code existant est propre et sa logique pure est correcte (voir §4), mais :

1. la tâche n'est livrée que **en partie** : 7 écrans sur 13, le HUD PC, le bloc tactile à 12 boutons et l'essentiel de FON-NAV-008, 009 et 010 n'existent pas dans le code (AN-01) ;
2. les **critères 2, 3 et 5 de la fiche n'ont aucune preuve** : aucun test `UI*.spec.luau` ni `Strings*.spec.luau`, pas de `T-012-preuves.md`, pas de scénario Studio (AN-02, AN-03) ;
3. les textes de combattants sont encore provisoires alors que leurs sources existent (AN-04).

| Résultat | Nombre |
|---|---|
| Cas passés | 12 (CT-01 à CT-07, CT-09, CT-10, CT-12, CT-13, CT-14) |
| Cas échoués | 4 (CT-08, CT-11, CT-15, CT-16) |
| Cas non testés | 3 (CT-17 à CT-19 : rendu Studio, mise en page réelle, appareil MOB-A) |
| Anomalies ouvertes | 0 bloquante, 1 critique, 3 majeures, 4 mineures |

## 2. Preuves rejouées

| Commande (dans la copie) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0**, « toutes les vérifications passent » : manifeste d'assets OK, `gen_assets` OK, tests Python OK, `check_source` OK, StyLua `--check` OK, Selene OK, Lune **375 réussis, 0 échec**, Rojo build OK |
| `python tools/gen_strings.py --check` | « 236 clé(s) EN/FR, table à jour » : la table générée correspond à `strings.md` |
| Comparaison des 4 fichiers formatés par AG-15 contre les originaux (`scratchpad/stylua-T012/orig`) | Identiques une fois les blancs retirés **et** identiques une fois blancs, virgules et parenthèses retirés ; **liste des littéraux chaînes identique** (HudModel 55, HubController 49, FightersMenuController 91, SupporterMenuController 59). Le formatage de AG-15 est neutre |

Observation : une première exécution dans une copie faite par `git archive` a échoué sur StyLua (fins de ligne du dépôt de travail contre extraction en LF) ; sans lien avec le code, l'exécution dans une copie fidèle de l'arbre de travail passe. À savoir pour qui rejoue `run.sh` depuis un export.

## 3. Critères de la fiche

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | `run.sh` code 0 | **PASSÉ** | §2 |
| 2 | Toutes les clés de `strings.md` présentes en EN et FR dans la table, **testé** | **ÉCHOUÉ (partiel)** : la table est complète et à jour (`gen_strings --check` : 236 clés, aucune cellule vide par construction du générateur), mais **aucun test** n'existe (`tests/Strings*.spec.luau` absent) | `ls tests` : aucun fichier `UI*` ni `Strings*`. Seule vérification possible : le contrôle de génération, pas un test Lune |
| 3 | Calculs de disposition testés sur 3 tailles mobiles et 6 tailles PC | **ÉCHOUÉ** : la logique est correcte (CT-05 à CT-07) mais **aucun test** ne la couvre ; les 8 mutations de §5 survivent toutes | §4, §5 |
| 4 | Aucun texte affiché en dur hors Strings (grep) | **PASSÉ pour le code UI** : aucun `Text = "…"` ni chaîne multi-mots dans `Controllers/UI` et `Input` ; tout passe par `Kit.label(..., clé)`. Hors périmètre T-012 : les textes d'expulsion de `ProfileService` sont en dur (AN-07) | CT-12 |
| 5 | Scénario Studio écrit (téléphone 800×360, PC 1366×768) | **ÉCHOUÉ** : `T-012-preuves.md` n'existe pas, aucun scénario dans le dépôt. Un scénario est rédigé en §8 de ce rapport par AG-09 pour ne pas bloquer le propriétaire ; il ne remplace pas le livrable de AG-04 | `docs/03-Suivi/rapports/` |

## 4. Plan de test et résultats

Légende : P = passé, E = échoué, NT = non testé.

| Cas | Objet | Exigence | Résultat |
|---|---|---|---|
| CT-01 | `run.sh` complet, copie fidèle | critère 1 | P |
| CT-02 | Table des textes à jour (`gen_strings --check`) | RG-GEN-08, D-01 | P |
| CT-03 | Chaque clé utilisée par le code existe dans la table (script) | D-01 | P : 133 clés citées, 0 absente ; les 2 préfixes `dashkey.option_` et `loading.tip_` sont construits par concaténation, leurs clés existent |
| CT-04 | Mise en forme AG-15 neutre | intégration | P (§2) |
| CT-05 | Bloc tactile sur 800×360, 844×390, 1024×768 (appel de `Layout.touchCluster`, `minButtonGap`, `mobileHud`) | CA-NAV-010-2 ; critère 3 | P : S = 240 / 257,4 / 340 ; écart mini 9,6 / 10,3 / 13,6 px (paire Ability1-Heavy) ; bouton mini 57,6 / 61,8 / 81,6 ; Attaque 81,6 / 87,5 / 115,6 ; bord droit = 0,985 × L ; fil des KO visible et Vitals dégagés. Valeurs identiques au recalcul indépendant de T-007 |
| CT-06 | HUD PC sur 1920×1080, 1366×768, 1280×720, 1280×1024, 1024×576, 1024×768 (`Layout.pcHud`) | FON-NAV-008, règle « écran étroit » | P : barre 400×60 sauf 1024×576 (357×52) ; bord gauche 1482 / 939 / 854 / 854 / 646 / 604 ; étroite seulement sur 1024×576 et 1024×768 ; écart Vitals 234 / 51 / 22 / 22 / 216 / 173 ; 6 emplacements tiennent partout. Conforme à T-007 §3.4 |
| CT-07 | Hub mobile et menus (`hubTouchMenuBar`, `fightersGrid`, `fightersDetail`) | CA-NAV-002-2, §1.4 | P (logique) : rangée du hub 320,8 px de large, boutons 46,8 / 50,7 / 64 px, espace 8 px ; détail Combattants empilé sans recouvrement, défilement assumé (contenu 424 px sur 800×360) |
| CT-08 | Les 13 écrans du CdCF/UX sont codés | critère de la fiche (« 13 écrans ») | **E** : AN-01 |
| CT-09 | Sécurité client : aucun état de jeu décidé ou écrit | RG-NAV-04, règles communes | P : voir §6 |
| CT-10 | Envois au serveur uniquement par `Net` | RG-NAV-04 | P : voir §6 |
| CT-11 | Textes de combattants finaux (4 capacités, ultime, surnom, archétype, description) | FON-NAV-003, `strings.md` règle 8 | **E** : AN-04 |
| CT-12 | Aucun texte en dur dans `Controllers/UI` et `Input` | critère 4 | P |
| CT-13 | `UI.ShowProgression = false` respecté | PO-03 | P : drapeau dans `Config/UI.luau`, lu par `HubController` (l. 208) |
| CT-14 | Corrections AN-01 à AN-05 de T-007 dans le code | T-007 | P en logique pure ; non rendu (§7) |
| CT-15 | Masquage du bouton de saut Roblox avec repli | PO-08 | **E** : AN-01 (seule la configuration existe : `JumpButtonWait`, `JumpPath` ; aucun code ne l'utilise) |
| CT-16 | Textes de serveur obsolète (réserve R3 de T-008) | R3 | **E** : AN-05 |
| CT-17 | Rendu réel des couches, `UIAspectRatioConstraint`, `UISizeConstraint`, zone sûre | FON-NAV-001 à 010 | NT |
| CT-18 | Émulateur Studio 800×360 et 1366×768 | critère 5 | NT |
| CT-19 | Appareil réel MOB-A | CA-NAV-010-1 | NT |

## 5. Mutations (copie uniquement, suite Lune complète relancée à chaque fois)

Base de la copie : 375 réussis, 0 échec. Aucun test ne cible l'interface, donc **toute mutation de la logique d'interface survit**.

| ID | Mutation | Règle visée | Résultat |
|---|---|---|---|
| M1 | `Layout.isNarrow` : `<` devient `>` | règle « écran étroit » (FON-NAV-008) | **Survivante** |
| M2 | `Layout.cooldownText` : seuil de 1 s porté à 2 s | texte du temps de recharge | **Survivante** |
| M3 | `Strings.Core` : repli sur EN supprimé | règle 5 de `strings.md` | **Survivante** |
| M4 | `Strings.Core.setLanguage("fr")` refusé | D-01 | **Survivante** |
| M5 | `Layout.hubTouchMenuBar` : espace de 8 px mis à 0 | §1.4 (T-007 AN-02) | **Survivante** |
| M6 | `TouchBehavior` : répétition de l'attaque maintenue sur `Heavy` au lieu de `M1` | PO-09 | **Survivante** |
| M7 | `Config.UI.ShowProgression = true` | PO-03 | **Survivante** |
| M8 | `Layout.countdown` : `floor` au lieu de `ceil` | CA-PVP-002-2 | **Survivante** |

0 tuée sur 8. Tous les fichiers modifiés ont été restaurés dans la copie ; l'arbre de travail du dépôt n'a pas été touché (`git status` : seules des modifications d'autres agents sur `docs/`).

## 6. Sécurité côté client

- Aucun `FireServer` / `InvokeServer` direct dans `Controllers/UI` ni `Input`. Les envois passent par `Net/Client` (`Requests.lua` : `SettingsUpdate`, `FighterSelect`, `MvpSkip`) avec refus de débit géré (`throttled`).
- Aucune écriture d'attribut (`SetAttribute`) ni de PV ; le client lit `UB_*` et affiche. Le succès d'un changement n'est montré qu'après confirmation (profil synchronisé, attribut `UB_FighterId`, `IntentResult`), délai `RequestTimeout`.
- Achat Supporter : `PromptGamePassPurchase` côté client est l'API normale de Roblox ; le succès n'est affiché qu'à `UB_IsSupporter = true`, prix lu par `GetProductInfo`. Conforme à RG-NAV-08.
- Constat à surveiller (AN-08, mineur) : `Requests` valide `SettingsUpdate` dès qu'un changement de la section `settings` arrive du profil, sans comparer la valeur demandée. Une autre mise à jour de `settings` pendant l'attente peut produire un faux « succès ». Sans effet sur la sécurité (le serveur reste maître).

## 7. Anomalies T-007 AN-01 à AN-05 : vérification dans le code

| T-007 | Correction attendue | Constat | Verdict |
|---|---|---|---|
| AN-01 (MenuBar `RelativeYY`) | rangée contenue | `Layout.hubTouchMenuBar` calcule en px (largeur 6 × bouton + 5 × 8 = 320,8 px sur 800×360, boutons 46,8 px) | CORRIGÉ (calcul pur) ; rendu NT |
| AN-02 (écarts < 8 px) | 8 px fixes | `MarginPx = 8` en `Config/UI` ; `fightersGrid` (`CellPadding` en offset), `SettingsMenuController` (`Padding = UDim.new(0, MarginPx)`) | CORRIGÉ ; rendu NT |
| AN-03 (détail Combattants 800×360) | pas de recouvrement | `fightersDetail` empile les blocs, la liste fait 5 × 40 px, « Équiper » après la liste, défilement du panneau (contenu 424 px) | CORRIGÉ par le défilement ; rendu NT |
| AN-04 (`IgnoreGuiInset` contre `ScreenInsets`) | valeurs cohérentes | `Kit.screenGui` déduit `IgnoreGuiInset = (Insets ~= "CoreUISafeInsets")` et pose `ScreenInsets` ; `UB_TouchGui` en `DeviceSafeInsets` donne `IgnoreGuiInset = true`, ce qui est cohérent avec §1.2 | CORRIGÉ ; comportement réel NT |
| AN-05 (hauteur < 348) | KillFeed masqué ou hauteur minimale | `Layout.mobileHud` renvoie `killFeedVisible = killFeed.bottom <= cluster.top` | CORRIGÉ en logique ; **aucun code HUD ne l'utilise** (AN-01 de ce rapport) |
| AN-06 (traçabilité textes/assets) | clés rattachées | La table contient les 236 clés, dont 97 ne sont citées par aucun code : 29 de combattants (lecture dynamique), le reste correspond aux écrans E-07 à E-13 non codés | NON CLOS (dépend de AN-01 ci-dessous) |

Les corrections de T-007 existent donc, mais seules les parties pures sont vérifiables, et aucune n'est protégée par un test.

## 8. Scénario Studio pour le propriétaire (CT-17 à CT-19, rédigé par AG-09)

Préalable : Rojo build du commit, ouvrir le `.rbxlx`, Play Solo (un joueur), puis un second test à 2 joueurs (Local Server, 2 clients) pour la file. Émulateur d'appareil : onglet Test, liste des appareils.

1. **Téléphone 800×360** (émulateur, orientation paysage). Lancement : l'écran de chargement s'affiche avec « PLAY » ; « Skip » n'apparaît qu'à 10 s ; clic sur PLAY. Pas de choix de touche de dash au premier lancement sur téléphone (le choix E/Q ne concerne que PC/clavier).
2. Hub : 6 boutons de menu visibles dans la zone sûre, aucun débordement, espace visuel entre boutons. Ouvrir Combattants : 3 colonnes, le détail défile, « Équiper » ne recouvre aucune ligne. Ouvrir Paramètres : onglets et lignes espacés. Ouvrir Supporter : le prix vient de Roblox.
3. **PC 1366×768**. Même parcours avec la souris. Au premier lancement, l'écran de choix E / Q apparaît ; choisir E ; vérifier dans Paramètres que la touche enregistrée est E. Passer en `fr` dans Paramètres : tous les textes changent sans redémarrage ; vérifier les débordements en FR.
4. Zone sûre : activer l'émulation d'une encoche (appareil avec encoche) ; aucun élément coupé.
5. **À constater comme absent aujourd'hui** (AN-01) : HUD de combat PC, bloc tactile de 12 boutons, panneau de disque, fin de partie, cérémonie MVP, HUD Training. Ces vérifications reprennent après livraison du code manquant : en combat, mesurer à l'œil le bloc tactile (bord droit à 0,985 de la largeur, aucun recouvrement avec le fil des KO), appuyer sur chaque bouton, vérifier que Garde reste maintenue, Course bascule, Cible : appui court = verrouillage, long = cible suivante.
6. Appareil réel MOB-A : refaire 1 à 2 et la phase 5 ; relever tout bouton difficile à toucher.
7. Consigner captures et notes dans `T-012-preuves.md`.

## 9. Anomalies

| ID | Gravité | Constat | Étapes / preuve | Attendu | Obtenu | Renvoi |
|---|---|---|---|---|---|---|
| AN-01 | **Critique** | Livraison partielle : seuls E-01 (Loading), E-02 (choix du dash), E-03 (Hub), E-04 (Combattants), E-05 (Paramètres), E-06 (Supporter) et les toasts sont codés. **Absents** : E-07 (panneau de disque, bannière de file), E-08 (arène : annonces de round), E-09 (HUD PC), E-10 (HUD mobile et bloc tactile de 12 boutons), E-11 (HUD Training), E-12 (cérémonie MVP), E-13 (fin de partie). Aucun `UB_HudGui` ni `UB_TouchGui` n'est instancié ; `Slot.luau`, `Cooldowns.luau` et `Input/TouchBehavior.luau` ne sont requis par aucun module ; le masquage du bouton de saut Roblox (PO-08) n'a pas de code ; la configuration le prévoit (`Touch.JumpPath`) mais aucun module ne la lit | Liste des contrôleurs de `Controllers/UI` ; `grep` de `require` sur `Slot`, `Cooldowns`, `TouchBehavior` : aucun résultat ; `ScreenGui` créés seulement via `Kit.screenGui` des 6 écrans | 13 écrans, HUD PC, bloc tactile (fiche « Résultat attendu ») | 6 écrans plus toasts ; FON-NAV-008, 009, 010 non couverts en code | AG-04 : coder ou obtenir de AG-00 une redéfinition écrite du périmètre (par exemple : écrans de combat dans une tâche suivante) |
| AN-02 | **Majeur** | Aucun test `UI*.spec.luau` ni `Strings*.spec.luau`. Les commentaires du code citent des tests inexistants : `UIHud`, `UILayout`, `UISettings`, `UIState`, `UIActions`. Critères 2 et 3 sans preuve ; 8 mutations sur 8 survivent (§5) | `ls tests` ; `grep "spec.luau" src/client` ; M1 à M8 | Un test par module pur : Layout sur 3 + 6 tailles, Strings (clés, repli, langue, format), UIState, Actions, TouchBehavior, HudModel, SettingsModel | Aucun | AG-04 |
| AN-03 | **Majeur** | Pas de `T-012-preuves.md` ni de scénario Studio (critère 5) | `ls docs/03-Suivi/rapports` | Fichier de preuves et scénario Studio | Absents ; scénario rédigé par AG-09 en §8 | AG-04 (preuves), propriétaire (exécution) |
| AN-04 | **Majeur** (textes provisoires) | Dans `Strings/Table.luau` (généré depuis `strings.md`) : `fighter.rubber_brawler` et `fighter.void_sorcerer` `ability1..4.name` = « Ability 1 » à « Ability 4 » ; `ultimate.name` = « Ultimate » ; descriptions « Description to be provided by T-006. » et « Short description (T-006). » ; Void Sorcerer : surnom « Nickname (T-006) », archétype « Archetype (T-006) » (FR « Surnom (T-006) », « Archétype (T-006) »). Les libellés `hud.slot.ability1..4` restent génériques, ce qui est acceptable pour un emplacement. Les sources existent : fiches de combattants (Rubber Brawler : Poing Fronde, Rafale Caoutchouc, Grappin Élastique, Ressort Météore, Poing Colosse, surnom « Le Poing Élastique » ; Void Sorcerer : Orbe d'Attraction, Onde de Répulsion, Pas du Néant, Fracture, Implosion, surnom « Le Sorcier du Néant »). Le Rubber Brawler a déjà son surnom et son archétype EN, pas le Void Sorcerer | `Table.luau` l. 75 à 102, 313 à 341 ; fiches `docs/05-Design/fighters/*.md` | Noms, surnoms, descriptions réels, en EN et FR | Marqueurs de lot affichés en jeu dans le menu Combattants | **AG-08** : compléter `strings.md` (propriétaire des textes, avec la source AG-02/T-006 : noms des fiches, textes courts de description) ; **AG-04** : relancer `tools/gen_strings.py` ; **AG-00** : confirmer la traduction anglaise des noms propres (D-06 : nom de travail, revue PI) |
| AN-05 | Mineur | Réserve R3 de T-008 : la clé `server.kick_outdated_server` existe maintenant (`strings.md` l. 331, EN et FR) mais rien ne l'utilise : `ProfileService` expulse toujours avec le texte générique « Data unavailable » pour `newer_schema` | `grep kick_outdated src` : seulement `Table.luau` | Message « serveur obsolète » en cas de schéma plus récent | Texte générique | **AG-04** (T-008 : `ProfileService`, choisir le message selon la cause) ; ajout de texte déjà fait par AG-08 |
| AN-06 | Mineur | Les commentaires de code citent `Controllers/UI/TouchController` (absent) et des tests inexistants : trompeur pour le prochain lecteur | `Input/Actions.luau` l. 3, `Layout.luau` l. 4, `HudModel.luau` l. 4 | Références exactes | Références mortes | AG-04 |
| AN-07 | Mineur (hors périmètre T-012) | Les messages d'expulsion de `ProfileService` sont des chaînes en dur EN/FR (`KICK_DATA_UNAVAILABLE`), hors table Strings (critère 4 vise l'UI affichée) | `ProfileService.luau` l. 27 | Pas de doublon de texte | Doublon avec `server.kick_data_unavailable` | AG-04 (T-008), à traiter avec AN-05 |
| AN-08 | Mineur | `Requests.settings` confirme sur tout changement de la section `settings` sans comparer la valeur demandée (faux succès possible, §6) | `Requests.luau` l. 41-45 | Comparaison de la valeur | Confirmation globale | AG-04 |

Bilan : **bloquant 0, critique 1, majeur 3, mineur 4**. Les points de AN-02 et AN-04 sont des corrections rapides ; AN-01 est le point décisif.

## 10. Verdict et suite

À CORRIGER. La partie livrée (chargement, choix de touche, hub, combattants, paramètres, Supporter, toasts, table de textes, module d'actions, bus, calculs de mise en page) est cohérente avec la spécification et avec les corrections de T-007, mais la tâche ne remplit ni le périmètre de la fiche ni ses critères 2, 3 et 5. Le recontrôle doit porter sur : écrans E-07 à E-13, bloc tactile, saut Roblox (PO-08), tests, preuves, textes de combattants, puis rejouer les 8 mutations.

```
Agent : AG-09
Tâche : T-012 (exigences : FON-NAV-001, 002, 003, 006, 008, 009, 010 ; FON-SHP-003 réduit)
Fichiers modifiés : docs/03-Suivi/rapports/T-012-controle-AG-09.md (créé) ; ligne d'historique dans docs/03-Suivi/taches/T-012.md. Aucun livrable touché.
Tests exécutés et résultat : run.sh code 0 dans une copie (Lune 375/375, StyLua, Selene, check_source, Rojo OK) ; gen_strings --check OK ; 19 cas : 12 passés, 4 échoués, 3 non testés (Studio, mise en page réelle, MOB-A) ; 8 mutations, 0 tuée sur 8
Preuves : ce rapport ; journal d'exécution dans le dossier temporaire de session (run-T012.log)
Statut proposé : À CORRIGER (le champ Statut de la fiche n'est pas modifié)
Risques / points ouverts : AN-01 (critique), AN-02 à AN-04 (majeurs), AN-05 à AN-08 (mineurs) ; rendu Studio et appareil jamais exécutés ; la décision sur le périmètre (livrer le reste en T-012 ou le reporter) revient à AG-00
Prochaine action : AG-00 tranche le périmètre ; AG-04 code les écrans manquants, ajoute les tests et T-012-preuves.md ; AG-08 complète les textes de combattants ; AG-09 recontrôle ; le propriétaire exécute le scénario Studio du §8
```
