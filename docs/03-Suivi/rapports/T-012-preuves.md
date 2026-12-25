# T-012 — Preuves (AG-04)

| Champ | Valeur |
|---|---|
| Tâche | T-012 « Interface client de l'Alpha » (FON-NAV-008, FON-NAV-010 pour cette livraison) |
| Auteur | AG-04 |
| Date | 21/12/2026 |
| Base | branche `dev`, commit `beb1994`, arbre de travail **non commité** |
| Périmètre de cette livraison | Consigne AG-00 du 20/12/2026, priorités 1 (E-10 bloc tactile, PO-08), 2 (E-09 HUD PC et HUD mobile) et 4 (textes). Priorités 3, 5 et 6 **non traitées** |
| Statut proposé | NON TESTÉ en Studio ; logique pure testée sous Lune ; contrôle AG-09 à faire |
| Mise à jour | 25/12/2026 : priorité 3 (E-07, E-08, E-12, E-13), base `d97cf4b`, non commitée : §10 |

## 1. Fichiers

| Fichier | Nature |
|---|---|
| `src/client/Controllers/UI/TouchController.luau` | nouveau : E-10, `UB_TouchGui`, 12 boutons, PO-08 |
| `src/client/Controllers/UI/TouchModel.luau` | nouveau : logique pure du bloc tactile |
| `src/client/Controllers/UI/HudController.luau` | nouveau : E-09 (PC) et HUD d'E-10 (mobile), `UB_HudGui` |
| `src/client/Controllers/UI/HudModel.luau` | modifié : disposition du HUD, jauges au maximum de `Config.Combat`, traînée des PV, chrono en préparation |
| `src/client/Controllers/UI/Slot.luau` | modifié : `Slot.shake` partagé (vibration au refus serveur) |
| `src/client/Input/TouchBehavior.luau` | modifié : `TouchBehavior.RepeatAction` exposé |
| `src/shared/Config/UI.luau` | modifié : entrées `Touch.*` (PO-08, info-bulle, lueur), `Hud.*` (RoundInfo, chrono, menu Paramètres, motif de cinématique, `PerfTouch`), `AwakeningKey.Z = 5` |
| `tests/UILayout.spec.luau`, `tests/UITouch.spec.luau`, `tests/UIHud.spec.luau` | nouveaux : 62 tests |

Les deux contrôleurs sont chargés automatiquement par `Main.client.luau` (nom en « Controller »).

## 2. E-10 : bloc tactile et saut Roblox (priorité 1)

| Point de la consigne | Livré | Où |
|---|---|---|
| `UB_TouchGui` créé depuis `Layout.touchCluster` / `Config.UI.Touch` | cadre `Cluster` RelativeYY 0,858 × 0,66, ancre (1, 1) en (0,985 ; 0,97), `UIAspectRatioConstraint 1,3`, `UISizeConstraint` 312×240 à 442×340 ; 12 boutons ronds en unités de S (`TouchModel.buttonScale`) | `TouchController.Start`, `build` |
| Actions branchées sur les contrôleurs | publication sur `Input/Actions` (source `"Touch"`) : Combat (M1, Heavy, Block, LockOn, LockOnNext), Dash (Dash), Fighters (Ability1 à 4, Ultimate) | `dispatch` |
| Garde en maintien | Begin à l'appui, End au relâchement (suivi par `InputObject`, multi-touch, doigt qui glisse hors du bouton) | `TouchBehavior`, `wire` |
| Course en bascule | Begin au 1er appui, End au 2e ; contour accent quand active | `refreshToggles` |
| Cible : court = verrouille, long = cible suivante | décidé au relâchement (seuil `TooltipHold` 0,4 s) | `TouchBehavior.release` |
| Attaque maintenue (PO-09) | End puis Begin toutes les `AttackRepeatInterval`, une seule connexion `Heartbeat` tant que le doigt est posé | `startRepeat` |
| Saut | `Humanoid.Jump = true` + action `Jump` | `press` |
| PO-08 : bouton de saut Roblox masqué avec repli | `PlayerGui.TouchGui` puis `Touch.JumpPath` (attente `JumpButtonWait` par niveau), sinon recherche par nom `JumpButton` ; trouvé : `Visible = false`, re-masqué si Roblox le réaffiche (signal, pas de boucle), refait à chaque personnage et changement de profil ; introuvable : repli, bouton Roblox laissé tel quel, notre Saut gardé (`JumpFallbackKeepOurs`) et un avertissement console | `applyJumpPlan`, `TouchModel.jumpPlan` |
| Temps de recharge sur les boutons | Lourd, Capacités 1 à 4, Dash (+ 3 points de type, marqueur aérien) via `Slot` + `Cooldowns` | `build` |
| Ultime | visible seulement à Éveil plein (`Config.Combat.Awakening.Max`), apparition `UIScale` 0 → 1 en 0,2 s + lueur pulsée | `onAwakening` |
| §3.10 « Vide » / « Erreur » | capacité absente du kit : bouton masqué ; refus serveur (`Actions.onRejected`) : vibration du bon bouton | `applyButtons` |
| Opacité, info-bulle | `settings.touchOpacity` (bornée 30 à 100 %) ; nom du bouton au premier appui long | `applyOpacity`, `showTooltip` |
| RG-NAV-03 / RG-NAV-12 | bloc désactivé si menu ouvert, cinématique, MVP, fin, profil non tactile ou personnage absent ; tout est relâché à la désactivation | `refreshEnabled` |

## 3. E-09 et HUD mobile (priorité 2)

| Point de la consigne | Livré | Où |
|---|---|---|
| PV | barre, traînée grise qui rattrape en 0,5 s après une perte, rouge sous 30 %, « 72 / 100 », « — » tant que le personnage manque | `setHealth` |
| Garde | visible en garde ou si non pleine, clignote orange sous 25 ; maximum lu dans `Config.Combat.Guard.Max` | `refreshGuard` |
| Éveil | jauge, lueur pulsée et « [G] · ULTIME PRÊT » (PC) ou « ULTIME PRÊT » (mobile) à plein ; maximum `Config.Combat.Awakening.Max` | `refreshAwakening` |
| 4 capacités, ultime, dash avec recharge | PC : barre de 6 emplacements (Heavy, Ability1 à 4, Dash) branchée sur `Slot` et `Cooldowns`, touches `[R] [1]…[4] [E/Q]` selon `settings.dashKey` ; ultime sur la jauge d'Éveil. Mobile : barre masquée, les boutons tactiles portent les recharges et l'Ultime | `buildAbilityBar`, `refreshKeys` |
| Règle « écran étroit » | bord gauche mesuré de la barre comparé à 0,65 × L + 16 px (`Layout.isNarrow`), recalculé sur `AbsoluteSize` de la barre et de l'écran ; attribut de lecture `UB_HudNarrow` sur `UB_HudGui` | `computeNarrow`, `applyLayout` |
| Fil des KO selon `Layout.mobileHud` | 4 lignes (PC), 3 (mobile), 5 s chacune ; masqué en mobile si le bloc tactile le recouvrirait, en Training, et quand il est vide | `refreshVisibility`, `pushFeed` |
| Disposition mobile §3.10 et cohabitation avec le hub | Vitals en haut à gauche (y 0,17 avec le hub), RoundInfo, combo au centre haut, bouton Paramètres en haut à droite (masqué avec le hub) ; PC avec hub : fil des KO à y 0,12 | `HudModel.hudLayout` |
| Aussi livré (E-09) | RoundInfo « 1 – 0 · 01:12 » + « ROUND n » (Match ; durée d'un round affichée en préparation) ; compteur de combo dès 3 coups, remis à 0 après 1,5 s (PO-06) ; annonces « GARDE BRISÉE » / « PARADE ! » ; bouton Paramètres ; mesure ping/FPS si `settings.showPerf` | `onMatchEvent`, `onCombatEvent`, `setPerf` |
| Cinématique | `UB_State = "Cinematic"` pose le motif `UIState` « Cinematic » : HUD et bloc tactile masqués (RG-NAV-12) | `onState` |

**Non livré dans E-09** (à faire) : barres de PV des adversaires (`BillboardGui` sur la tête) et nombres de dégâts (`settings.show_damage`), §3.9 dernier paragraphe.

## 4. Tests ajoutés (Lune)

| Fichier | Tests | Contenu |
|---|---|---|
| `tests/UILayout.spec.luau` | 19 | bloc tactile sur 800×360, 844×390, 1024×768 (S, bords, tailles ≥ 56 / 80 px, écart ≥ 8 px : 9,6 / 10,3 / 13,6, boutons dans le cadre, aucun bouton sous les toasts) ; HUD mobile (fil des KO visible, masqué sur 800×340 et 640×300, Vitals dégagés, cohabitation hub) ; HUD PC sur les 6 tailles (bord gauche, largeur, variante étroite, écart) ; seuil strict de la règle ; texte, fraction et balayage des recharges (EN et FR) ; dash ; décompte ; rangée du hub mobile |
| `tests/UITouch.spec.luau` | 22 | 12 boutons et actions connues, emplacements à recharge, cadre et exemple Ability2 de la spec, Ultime à Éveil plein, capacité absente, PO-08 (trouvé, repli, config), opacité, refus => bon bouton, icônes présentes dans le manifeste pour les 2 combattants, activation, clés EN/FR ; `TouchBehavior` (maintien, bascule, court/long, répétition PO-09, Lourd non répété, `clear`, double appui) ; bus `Actions` (garde relâchée à l'ouverture d'un menu, Begin bloqué, LockOnNext, refus) |
| `tests/UIHud.spec.luau` | 21 | couches par contexte et RG-NAV-12, chargement, disposition PC large / étroite / mobile / avec hub (config non modifiée), règle « écran étroit » de bout en bout sur 6 tailles, fil des KO, PV, traînée, garde, Éveil (maximum de `Config.Combat`), emplacements et touches, icônes, kits réels et kit incomplet, RoundInfo, gabarits, fil des KO, combo PO-06, annonces, clés EN/FR |

Mutations rejouées **dans une copie** du dépôt (suite Lune complète à chaque fois) :

| ID | Mutation | Résultat |
|---|---|---|
| M1 (AG-09) | `Layout.isNarrow` : `<` devient `>` | tuée |
| M2 (AG-09) | `Layout.cooldownText` : seuil 1 s porté à 2 s | tuée |
| M5 (AG-09) | `Layout.hubTouchMenuBar` : espace 8 px mis à 0 | tuée |
| M6 (AG-09) | `TouchBehavior` : répétition sur `Heavy` au lieu de `M1` | tuée |
| M8 (AG-09) | `Layout.countdown` : `floor` au lieu de `ceil` | tuée |
| X1 | `HudModel.killFeedVisible` ignore le bloc tactile | tuée |
| X2 | `TouchModel.buttonVisible` : Ultime toujours visible | tuée |
| X3 | `HudModel.guard` : garde cachée en position de garde | tuée |

M3, M4 (Strings) et M7 (`ShowProgression`) relèvent de la priorité 5 et ne sont pas couvertes par cette livraison.

## 5. Vérifications du 21/12/2026

| Commande | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 1** : 2 étapes en échec, **toutes deux hors T-012** : StyLua `--check` sur `tests/FighterKits.spec.luau` et Selene (2 avertissements) sur `src/shared/Fighters/Runtime.luau` et `tests/FighterKits.spec.luau`, fichiers en cours de modification par l'agent AG-04 de T-010. Toutes les autres étapes OK : manifeste, `gen_assets`, tests Python, `check_source` (106 fichiers), **Lune 442 réussis, 0 échec**, Rojo build |
| `stylua --check` et `selene` sur `src/client/Controllers/UI`, `src/client/Input`, `src/shared/Config/UI.luau`, `src/shared/Strings`, `tests/UI*.spec.luau` | OK, 0 erreur, 0 avertissement |
| `python tools/check/check_source.py` | OK (aucun nombre en dur hors Config, aucun rbxassetid) |
| Critère 4 (texte en dur) | aucun `Text = "…"` dans les nouveaux contrôleurs ; tout passe par `Kit.setText` (clés Strings ou gabarits neutres de `Strings/Formats`). Seules chaînes en clair : 2 journaux console `warn` (développeur) |

Journal complet de `run.sh` : dossier temporaire de session de AG-04 (`run-T012-21-12.log`), non versionné.

## 6. Textes (priorité 4, AN-04)

- `python tools/gen_strings.py --check` : « 236 clé(s) EN/FR, table à jour », code 0. `Table.luau` n'a pas eu besoin d'être régénéré une nouvelle fois.
- « (T-006) » : 0 occurrence dans `Table.luau`. « to be provided » : 0.
- « Ability 1 » à « Ability 4 » n'apparaissent plus que dans `hud.slot.ability1..4` (EN), libellés génériques d'emplacement admis par `strings.md` règle 8 et par AG-09 (AN-04). Les noms réels sont en place : Poing Fronde / Sling Fist, Poing Colosse / Colossus Fist, Orbe d'Attraction / Pull Orb, Implosion ; surnoms et archétypes des deux combattants en EN et FR.

## 7. API des autres contrôleurs (lecture seule)

| Action du bloc | Abonné | État |
|---|---|---|
| M1, Heavy, Block, LockOn, LockOnNext | `CombatController.Init` (`Actions.bind`) | branché |
| Dash | `DashController.Init` | branché |
| Ability1 à 4, Ultimate | `FighterController.Init` (aussi `cast(slotIndex)`, `castUltimate()`) | branché |
| Jump | aucun abonné ; `Humanoid.Jump = true` posé par le bloc (mouvement du personnage, géré par Roblox) | fonctionne |
| **Sprint (Course)** | **aucun abonné**. Aucune course n'existe côté client ni serveur (ni Maj gauche au clavier) ; `Combat.Movement.RunSpeed` existe en config, `WalkSpeed` appartient au serveur (`CombatService`) | **manque** : le bouton bascule et publie `Sprint`, sans effet en jeu |
| Refus serveur | `Actions.reject` appelé par Combat (M1, Heavy, Block), Dash, Fighters (slots) | branché (vibration) |

## 8. Scénario Studio à jouer par le propriétaire

Préalable : `rojo build default.project.json -o build/UB.rbxlx`, ouvrir le fichier, Play Solo. Pour RoundInfo et le fil des KO : Test > Local Server à 2 clients et un disque 1v1. Émulateur d'appareil : onglet Test > appareil. Option : réglage du lieu `StarterPlayer.DevTouchMovementMode = DynamicThumbstick` (non posé par le projet Rojo ; voir §9).

**A. Téléphone 800×360 (paysage)**

1. Au hub : le bloc de 12 boutons apparaît en bas à droite, bord droit presque collé au bord de l'écran, le joystick à gauche reste libre. Aucun bouton Ultime (jauge vide). Le bouton de saut rond de Roblox **n'est pas visible** ; dans la Sortie, pas d'avertissement « PO-08 ». Si l'avertissement apparaît : le bouton Roblox reste et notre Saut aussi (repli), noter la capture.
2. Appuyer sur Saut : le personnage saute. Appuyer sur Attaque : coup ; maintenir Attaque : coups enchaînés. Lourd, Capacité 1 à 4, Dash : animation et balayage de recharge avec les secondes (« 0.4 » sous 1 s) ; Dash : 3 points au-dessus.
3. Garde : maintenir = garde, relâcher = fin. Course : 1er appui = contour doré, 2e = contour retiré (aucun effet de vitesse attendu, §7). Cible près d'un mannequin : appui court = verrouillage, appui long (> 0,4 s) = cible suivante. Premier appui long sur un bouton : son nom s'affiche en info-bulle.
4. Entrer au Training ou dans la Fosse : HUD en haut à gauche sous la rangée du hub (PV, Éveil, garde), pas de bouton engrenage du HUD (celui du hub suffit). Prendre des coups : la barre de PV baisse, la traînée grise la rattrape ; garde entamée visible, orange clignotant sous 25.
5. Remplir l'Éveil (option Training ou combat) : bouton Ultime qui grossit depuis 0 avec une lueur ; « ULTIME PRÊT » sur la jauge. Appuyer : cinématique ; pendant la cinématique, HUD et bloc disparaissent, puis reviennent.
6. Ouvrir Paramètres : le bloc disparaît ; refermer : il revient, aucune garde ni course restée active. Régler l'opacité tactile à 30 % puis 100 % : les boutons suivent.
7. En match (2 clients) : RoundInfo en haut au centre (« 0 – 0 · 01:30 » en préparation, puis le chrono qui descend), fil des KO à droite au-dessus du bloc, sans le toucher. 3 coups de suite : « 3 COUPS » au centre haut.
8. Recommencer avec une hauteur de 340 px (appareil personnalisé 800×340) : le fil des KO n'apparaît pas.

**B. PC 1366×768**

1. Training ou Fosse : Vitals centrés en bas (Éveil, PV, garde), barre de 6 emplacements en bas à droite avec `[R] [1] [2] [3] [4] [E]` ; pas de bloc tactile. Dans l'Explorateur, `UB_HudGui` porte l'attribut `UB_HudNarrow = false`.
2. Paramètres > touche de dash Q : l'emplacement Dash affiche `[Q]`.
3. Utiliser chaque capacité : balayage et secondes sur l'emplacement ; Dash grisé pendant le verrou et si les 3 types rechargent, les 3 points suivent chaque type.
4. Éveil plein : « [G] · ULTIMATE READY » (EN) et lueur sur la jauge.
5. Redimensionner la fenêtre en 1024×768 (ou appareil 1024×576) : les Vitals passent en bas à gauche, `UB_HudNarrow = true`, aucun chevauchement avec la barre. Revenir en 1366×768 : retour au centre.
6. En match : bouton engrenage en haut à gauche (ouvre Paramètres), RoundInfo en haut au centre, fil des KO en haut à droite, « GARDE BRISÉE » / « PARADE ! » au centre.
7. Paramètres > afficher les performances : « xx ms · yy FPS » à côté de l'engrenage, rafraîchi chaque seconde.
8. Passer la langue en `fr` : tous les textes du HUD changent sans redémarrer.

Consigner captures et notes dans ce fichier (section à ajouter : « Résultats Studio »).

## 9. Points ouverts

1. **Course (Sprint)** : aucune implémentation côté combat (T-009). À attribuer par AG-00 (intention serveur et `WalkSpeed` = `RunSpeed` côté `CombatService`).
2. **Barres de PV adverses et nombres de dégâts** (§3.9) : non codés.
3. **PO-08** : chemin interne non garanti ; repli codé, à vérifier sur appareil MOB-A. Interprétation du repli : la spec dit « garder le bouton Roblox et décaler notre Jump » ; introuvable, on ne connaît pas la position du bouton Roblox, donc notre Saut reste à sa place (`JumpFallbackKeepOurs`, modifiable en config).
4. **`DevTouchMovementMode = DynamicThumbstick`** (§3.10) : réglage de `StarterPlayer`, hors des fichiers autorisés (projet Rojo) ; à poser par AG-03 ou AG-15.
5. **`PerfTouch`** : §3.10 ne place pas la mesure de performance sur mobile ; position proposée au centre haut sous le combo, à confirmer par AG-08.
6. Rendu réel (contraintes, zone sûre, encoche) jamais exécuté : scénario §8.
