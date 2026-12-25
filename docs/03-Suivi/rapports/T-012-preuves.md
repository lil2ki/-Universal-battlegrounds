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

## 10. Priorité 3 : boucle de match lisible (passe du 25/12/2026)

| Champ | Valeur |
|---|---|
| Date | 25/12/2026 (reprise de la passe du 22/12/2026, interrompue avant la fin) |
| Base | `d97cf4b` (copie de travail séparée, HEAD détachée), **non commité** |
| Périmètre | Consigne AG-00 du 20/12/2026, priorité 3 : E-07 (disque et file), E-08 (préparation, rounds, forfait), E-12 (cérémonie MVP), E-13 (fin de partie). Entrées nouvelles : RC-07 du recontrôle AG-09 de T-011, décision AG-00 du 25/12/2026 sur le lot 3 de T-011 (point 15), R5 de T-017 |
| Statut proposé | Logique pure testée sous Lune ; rendu NON TESTÉ en Studio ; contrôle AG-09 à faire |

### 10.1 Fichiers

| Fichier | Nature |
|---|---|
| `src/client/Controllers/UI/DiscController.luau` | nouveau : E-07, un `BillboardGui` par disque tagué `UB_Disc` (mode, « n/max », icône et texte d'état) |
| `src/client/Controllers/UI/OverlayController.luau` | nouveau : `UB_OverlayGui` (bannière de file, grand décompte, chargement d'arène, « 3, 2, 1, COMBAT ! », annonces de fin de round, forfait) |
| `src/client/Controllers/UI/OverlayModel.luau` | nouveau : logique pure d'E-07 (bannière) et d'E-08 |
| `src/client/Controllers/UI/EndController.luau` | nouveau : `UB_EndGui`, E-12 (bandes noires, bandeau MVP, « Passer ») et E-13 (bandeau, tableau, gains, retour) |
| `src/client/Controllers/UI/EndModel.luau` | nouveau : machine à états pure Idle -> Mvp -> End -> Idle |
| `src/client/Controllers/UI/HudModel.luau` | modifié : `roundBanner` déplacé dans `OverlayModel.roundSteps` (« TEMPS ! » puis gagnant) ; ajout de `textSignature` |
| `src/client/Controllers/UI/Kit.luau` | modifié : `Kit.setTextIfChanged` (un décompte rafraîchi à chaque image ne réécrit le texte que s'il change) |
| `src/client/Controllers/UI/UIState.luau` | modifié : drapeaux sans masquage (`setFlag`, `hasFlag`, `onFlagsChanged`), drapeau `Prep` |
| `src/client/Controllers/UI/TouchController.luau`, `TouchModel.luau` | modifiés : pendant la préparation, bloc à opacité 0,5 au plus et appuis sans effet (§3.8, CA-PVP-003-2) |
| `src/shared/Config/UI.luau` | modifié : contenus non chiffrés par la spec (texte de bannière, spinner, couronne, cellules), `Arena.TimeUpShow`, `Arena.LoadingGrace`, `Arena.PrepFlag`, `End.EarlyReturnBelow`, `Mvp.Reason`, `End.Reason`, `Attributes.DiscId` |
| `tests/UIOverlay.spec.luau` | nouveau : 25 tests |
| `tests/UIEnd.spec.luau` | nouveau : 17 tests |

Les trois contrôleurs sont chargés par `Main.client.luau` (nom en « Controller »). Aucun fichier serveur touché (`src/server/Services/Match/**` en lecture seule).

### 10.2 Ce qui est livré, point par point

| Point de la spec | Livré | Où |
|---|---|---|
| §3.7 panneau de disque | `BillboardGui` 7 × 3 studs, 7 studs au-dessus de la `PrimaryPart`, `MaxDistance` 60, `AlwaysOnTop = false`, `LightInfluence = 0` ; 6 états avec icône **et** texte (lisible sans la couleur) ; « Chargement » : `common.placeholder_value` partout ; « Début dans {s} » rafraîchi par un seul `RenderStepped` tant qu'un disque est en décompte | `DiscController`, `HudModel.discView` |
| §3.7 bannière de file | visible en `UB_Context = "Queue"` ; `queue.banner_waiting {n, max}` ou `queue.arena_wait {n}`, avec l'indication de sortie ; lue sur les **attributs du disque** du joueur (`UB_DiscId`), évènements en repli seulement | `OverlayModel.queueView` |
| §3.7 grand décompte | `ceil(UB_CountdownEnd - GetServerTimeNow())`, 5 à 1, coupé à 0, animation d'échelle 1,2 -> 1 à chaque seconde | `OverlayModel.queueView`, `pulse` |
| §3.7 « Erreur » | `queue.countdown_cancelled` (toast sur `CountdownCancelled`) ; `disc.full`, `queue.not_ready`, `queue.long_wait` arrivent déjà du serveur par `Notify` (`Config.Pvp.Tech.Notify`), sans doublon côté client | `OverlayModel.onEvent`, `ToastController` |
| RC-07 | voir §10.3 | |
| §3.8 ArenaLoading | spinner + `match.loading_arena` de `Launch` à `Prep` ; sans préparation à `LoadKickAfter + LoadingGrace` (17 s), spinner retiré et toast `common.error_generic` ; joueur retiré du match (`UB_MatchId` effacé sans `Results`) : même toast | `OverlayModel.tick`, `onMatchId` |
| §3.8 PrepCount | « 3 », « 2 », « 1 » puis « COMBAT ! » 0,6 s | `OverlayModel.view` |
| §3.8 RoundBanner | `match.round_winner`, `match.round_draw` ; fin du chrono : « TEMPS ! » 0,8 s puis gagnant ou égalité, 2 s au total (= `Config.Pvp.Modes.Duel.RoundEndAnnounce`) | `OverlayModel.roundSteps` |
| §3.8 ForfeitBanner | `match.opponent_left` 2 s, pour le joueur resté seulement, gardé quand `MvpStart` suit dans le même pas | `OverlayModel.onEvent` |
| §3.8 bloc tactile pendant la préparation | opacité 0,5 au plus (une opacité réglée plus basse est gardée), appuis ignorés, actions maintenues relâchées à l'entrée | `TouchModel.prepTransparency`, `acceptsPress` |
| §3.8 Reset Roblox désactivé | déjà fait par `MatchController` (T-011, RG-PVP-15) | lecture seule |
| §3.12 E-12 | bandes noires (entrée 0,3 s), bandeau `mvp.banner {name, fighter}` à `startAt + CameraTravel` pendant `BannerDuration`, « Passer » à `startAt + SkipAfter` (focus dessus), fin forcée à `startAt + min(duration, MaxDuration)` (RG-MVP-06) ; « Passer » : `MvpSkip { matchId }` par `Requests.skipMvp` et E-13 pour ce joueur seul ; HUD, hub et bloc tactile masqués (motif `Mvp`) ; caméra : `MatchController` (T-011) | `EndModel.ceremony`, `skip`, `EndController` |
| §3.12 « Vide » et « Erreur » | nul (pas de MVP) ou MVP parti : `Results` sans `MvpStart`, donc E-13 direct | `EndModel.onEvent` |
| §3.13 déroulé | bandeau seul 1,5 s (entrée en échelle 1,3 -> 1), puis tableau ; « Retour dans {s} s » de 10 à 0 ; écran fermé au `ReturnToHub` du serveur | `EndModel.view`, `tableAt`, `returnAt` |
| §3.13 tableau | joueur local d'abord (ligne en accent), puis score décroissant ; couronne + `end.mvp_tag` ; 1v1 avec la règle `Winner` : score « — » et `end.mvp_rule_1v1` ; autres modes : bouton `end.mvp_detail` -> `end.mvp_formula` avec les poids de `Results.mvpWeights` (RG-MVP-05) ; sous 640 px de large, Assist. et Bloqués passent sous le nom | `EndModel.rows`, `columns`, `formulaArgs` |
| §3.13 gains | masqués tant que `UI.ShowProgression = false` (PO-03) ; note selon `rewards.reason` | `EndModel.rewards` |
| §3.13 « Chargement » / « Erreur » | bandeau provisoire si connu (MVP du 1v1 = vainqueur, forfait), sinon spinner `end.results_loading` ; 2 lignes squelettes ; `end.results_error` après 5 s, retour automatique conservé | `EndModel.view` |
| Fin anticipée (S-02 de T-011) | `Results` et `ReturnToHub` dans le même pas : l'écran reste jusqu'à l'échéance des 10 s ou jusqu'au bouton | `EndModel.returned` |
| Nouveau match pendant un écran de fin resté ouvert | `UB_MatchId` posé à un autre match : l'ancien écran se ferme (il masquerait la préparation) | `EndModel.onMatchId` (ajout du 25/12) |

### 10.3 RC-07 et lot 3 de T-011

Constat AG-09 : quand un inscrit est exclu au lancement (S-08), le disque est en `ArenaWait`. Le joueur resté inscrit ne reçoit aucun `CountdownCancelled` ; seuls les attributs du disque repassent en `Waiting`.

- **Modèle** : la bannière et le décompte suivent les attributs du disque (`UB_State`, `UB_Count`, `UB_Max`, `UB_CountdownEnd`, `UB_QueuePos`) dès qu'ils sont lus. Les évènements `CountdownStarted` et `ArenaWait` ne servent que de repli si les attributs manquent. Ce repli est effacé à la première lecture des attributs (`onDisc`) ou à la sortie de la file (`onContext`).
- **Décision AG-00 du 25/12/2026** (lot 3 de T-011, point 15) : le serveur émettra aussi `CountdownCancelled` depuis `ArenaWait`. Le modèle a été adapté : `CountdownCancelled` efface maintenant les deux replis, décompte et attente d'arène, et pas seulement le décompte. Évènement et attribut coexistent : l'évènement donne le seul toast, l'attribut fait foi pour l'affichage, et le résultat est identique dans les deux ordres d'arrivée.
- **Tests** (`UIOverlay`) : 
  - « RC-07 (Matchmaker réel, ArenaWait) » : vrai `Matchmaker` sans arène libre. Le disque passe en `ArenaWait`, l'adversaire meurt et il est exclu au relevé suivant. Le test vérifie que le joueur resté ne reçoit aucun évènement (comportement actuel du serveur) ou seulement `CountdownCancelled` (après le lot 3), puis que l'attribut `Waiting` efface l'annonce d'attente d'arène, y compris si les attributs manquent ensuite.
  - « RC-07 (lot 3) » : départ en `Countdown` puis en `ArenaWait`, avec l'évènement d'abord puis l'attribut d'abord. Le test vérifie que l'affichage final est le même dans les deux cas, avec un seul toast. Il vérifie aussi que l'évènement seul (sans attributs) efface l'attente d'arène.
  - Les trois tests RC-07 antérieurs sont conservés : bannière qui suit l'état du disque, sortie de file, exclusion à la fin du décompte avec le vrai `Matchmaker`.
- **Essai de compatibilité** (copie) : j'ai simulé le lot 3 dans `Matchmaker._unregister` (`CountdownCancelled` aussi depuis `ArenaWait`). La suite complète passe, 550/550 : l'interface est prête pour le lot 3, et le test RC-07 ne casse pas quand le serveur change.

### 10.4 Vérifications rejouées le 25/12/2026

| Commande (copie de travail imposée) | Résultat |
|---|---|
| `bash tools/check/run.sh` | **code 0**, « toutes les vérifications passent » : manifeste, `gen_assets`, tests Python, `check_source`, StyLua `--check` (2.7.0), Selene (0.33.0, 0 erreur, 0 avertissement), **Lune 550 réussis, 0 échec** (lune 0.11.2), Rojo build |
| État trouvé au début de la passe | Lune 530/530, mais StyLua `--check` (formatage de `tests/UIOverlay.spec.luau`) et Selene (`has` non utilisé dans le même fichier) en échec ; corrigés |
| `python tools/gen_strings.py --check` | « 236 clé(s) EN/FR, table à jour » |
| Critère 4 (texte en dur) | aucune affectation de `.Text` dans les 5 nouveaux modules ; tout passe par `Kit.label`, `Kit.setText`, `Kit.setTextIfChanged` ou `Kit.setTextFn` (clés Strings ou gabarits neutres de `Strings/Formats`) |
| `git status` après `run.sh` | seuls les fichiers de T-012 listés en §10.1 (aucun fichier hors périmètre modifié) |

Suites UI : `UILayout` 19, `UITouch` 22, `UIHud` 21, `UIOverlay` 25, `UIEnd` 17 (104 tests).

Journaux (dossier temporaire de session, non versionnés) : `scratchpad/t012/run-T012-25-12.log`, `mutations-final-25-12.log`.

### 10.5 Tests ajoutés

| Fichier | Tests | Contenu |
|---|---|---|
| `tests/UIOverlay.spec.luau` | 25 | contrat avec T-011 (attributs, tag, évènements, durées) ; panneau de disque (6 états, icône du manifeste, « 0/2 », « Chargement ») ; inscription réelle (`Matchmaker`) affichée au relevé suivant (CA-PVP-001-2) ; bannière (file seulement, `n/max`, attente d'arène) ; décompte 5 à 1, coupé à 0, chaque chiffre à ±0,3 s à 30 FPS (CA-PVP-002-2) ; animation par seconde ; `Kit.setTextIfChanged` (signature) ; 5 tests RC-07 (§10.3) ; `roundSteps` (KO, chrono, égalité, double KO) ; chargement -> préparation -> COMBAT ; fin de round et forfait ; toasts d'erreur ; RG-PVP-08 (retrait, délai de grâce) ; séquence de bout en bout avec le vrai `MatchFlow` ; drapeau `Prep` et motifs `Mvp` et `End` (RG-NAV-12) ; bloc tactile en préparation (CA-PVP-003-2) ; textes EN et FR |
| `tests/UIEnd.spec.luau` | 17 | contrat (`EndScreenDuration`, clés de résultat produites par `MatchFlow`, motifs de `Rewards`, largeurs des colonnes) ; chronologie de cérémonie comparée au vrai `Mvp.timeline` ; RG-MVP-06 ; « Passer » (CA-MVP-002-2 : trop tôt, une fois, pour ce joueur seul) ; « Chargement » et « Erreur » ; déroulé et retour automatique (CA-NAV-009-2) ; bouton « Retour au hub » ; `UB_MatchId` ; fin anticipée avec le vrai `MatchFlow` (chien de garde S-02) ; **de bout en bout avec le vrai `MatchFlow`** : MVP, un seul joueur passe, décompte client et `ReturnToHub` serveur au même instant (à un pas de simulation près) ; résultats réels (bandeau par joueur, MVP, « — ») ; tableau ; colonnes sur 800×360 (720 px), 1366×768 et 640 / 639 px ; PO-03 et formule ; bandeau MVP et forfait ; RG-NAV-12 et charges invalides ; textes EN et FR |

### 10.6 Mutations (copie dans le dossier temporaire, suite Lune complète à chaque fois)

Base de la copie : 550 réussis, 0 échec, fichiers identiques à la copie de travail (comparaison `cmp`). Première tentative : un échec de base dans `Effects`, sans rapport avec le code. Ce test lit `docs/03-Suivi/rapports/T-015-manifest-ajouts.json` et `assets/manifest.json`, que la copie ne contenait pas ; les deux fichiers ont été ajoutés à la copie, puis toute la campagne a été rejouée.

| ID | Mutation | Résultat |
|---|---|---|
| P1 | RC-07 : le repli par évènement passe avant les attributs du disque | tuée (2 échecs) |
| P2 | RC-07 : `onDisc` n'efface plus le repli | tuée (2) |
| P3 | bannière : état `ArenaWait` du disque ignoré | tuée (4) |
| P4 | « TEMPS ! » jamais affiché | tuée (1) |
| P5 | RG-PVP-08 : délai de grâce ignoré | tuée (1) |
| P6 | CA-PVP-003-2 : bloc non atténué en préparation | tuée (1) |
| P7 | CA-PVP-003-2 : appuis acceptés en préparation | tuée (1) |
| P8 | bandeau de forfait montré au partant aussi | tuée (1) |
| L1 | `CountdownCancelled` n'efface que le décompte (comportement d'avant le 25/12) | tuée (1) |
| S1 à S3 | `textSignature` : arguments ignorés ; tri des noms retiré ; clé absente non vide | tuées (1 chacune). S2 survivait d'abord : avec 2 arguments, l'ordre de parcours de la table coïncidait. Le test vérifie maintenant le format trié sur 6 arguments |
| E1 | « Passer » à `CameraTravel` au lieu de `SkipAfter` | tuée (3) |
| E2 | durée de cérémonie non bornée à 8 s | tuée (1) |
| E3 | fin anticipée refermée tout de suite | tuée (2) |
| E4 | échéance du retour sans la fin de cérémonie après « Passer » | tuée (1) |
| E5 | nouveau match : ancien écran de fin gardé | tuée (1) |
| E6 | gains affichés malgré `ShowProgression = false` | tuée (1) |
| E7 | 1v1 : score MVP affiché au lieu de « — » | tuée (1) |
| E8 | « Passer » accepté avant `SkipAfter` | tuée (1) |
| E9 | tableau sans le bandeau seul de 1,5 s | tuée (1) |
| E10 | « Erreur » jamais affichée | tuée (1) |
| E11 | seuil de 640 px inclus | tuée (1) |
| E12 | bandeau provisoire : forfait ignoré | tuée (1) |
| E13 | `matchId` de `Results` non retenu | tuée (1) |

**25 mutations, 25 tuées.** Tous les fichiers ont été restaurés après chaque mutation (suite finale : 550/550). Scripts : `scratchpad/t012/mutate.py`, `lot3.py`, `sig.py`.

### 10.7 NON TESTÉ en jeu (aucun rendu Studio, aucun appareil)

1. Tout ce qui crée ou anime des instances Roblox : `DiscController`, `OverlayController`, `EndController`. Restent à voir en jeu : positions et tailles réelles, `TextScaled` et limites de taille, `SafeArea`, entrée des bandes noires, mise à l'échelle du bandeau, spinner, squelettes, couronne, ligne en accent, focus manette sur « Passer » et « Retour au hub ».
2. Accroche du panneau de disque sur la `PrimaryPart` avec `StudsOffsetWorldSpace`, au lieu d'une `Attachment` comme dans la spec. Ce choix évite d'ajouter une instance au modèle du serveur ; à vérifier avec le streaming.
3. Envoi réel de `MvpSkip`, et cohabitation avec la caméra de `MatchController` (T-011) pendant la cérémonie et après « Passer ».
4. Reconstruction du tableau sur un changement de `AbsoluteSize`, quand la largeur passe sous ou au-dessus de 640 px (rotation, redimensionnement).
5. Ordre réel d'arrivée entre attributs répliqués et `RemoteEvent`. Les deux ordres sont couverts en logique (§10.3), pas en réseau.
6. Opacité du bloc tactile pendant la préparation sur un vrai écran tactile (MOB-A).

### 10.8 Scénario Studio pour le propriétaire (PC 1366×768, téléphone 800×360, puis MOB-A)

Préalable : `rojo build default.project.json -o build/UB.rbxlx`, ouvrir le fichier, Test > Local Server à **2 clients** (J1, J2), plus un 3e pour l'étape 6. J1 en émulation téléphone 800×360 (paysage), J2 en fenêtre PC 1366×768. Les textes ci-dessous sont en FR (Paramètres > langue) ; en EN, mêmes écrans.

**E-07, disque et file**

1. Au hub, s'approcher d'un disque 1v1 : panneau au-dessus du disque, « 1V1 » à gauche, « 0/2 » à droite, flèche + « Montez pour rejoindre ». Il disparaît au-delà de 60 studs et ne se voit pas à travers les murs.
2. J1 reste 0,5 s sur le disque : panneau « 1/2 », sablier + « En attente d'un adversaire » ; chez J1, bannière en haut au centre « En attente d'un adversaire… 1/2 » et, dessous, « Descendez du disque pour quitter ».
3. J2 monte : panneau « 2/2 », chrono + « Début dans 5 » ; chez J1 et J2, grand chiffre au centre (40 % de la hauteur) 5, 4, 3, 2, 1, avec un petit grossissement à chaque seconde, et bannière « 2/2 ».
4. Recommencer, et J2 descend pendant le décompte : chez J1, toast « Décompte annulé », le grand chiffre disparaît, bannière « 1/2 ».
5. **RC-07** (étape 4 c du scénario de T-011) : décompte en cours, J2 fait Échap > Reset juste avant la fin. Attendu chez J1 : plus aucun chiffre au plus tard à 0, bannière revenue à « 1/2 », aucune « Arène occupée » restée affichée ; chez J2, toast « Impossible de rejoindre pendant l'apparition ». Noter si J1 voit aussi « Décompte annulé » : non avant le lot 3 de T-011, oui après.
6. Avec 3 clients : J3 monte sur un disque complet, toast « Disque complet ». Seul plus de 120 s : toast « Essayez la Fosse ou l'entraînement en attendant ».

**E-08, arène**

7. Fin du décompte : « Chargement de l'arène… » avec spinner au centre, puis téléportation ; « 3 », « 2 », « 1 », « COMBAT ! » (0,6 s). Chez J1 (téléphone), pendant « 3, 2, 1 », le bloc tactile est à moitié transparent et les appuis ne font rien ; à « COMBAT ! », il redevient normal. Le Reset du menu Roblox est désactivé (T-011).
8. KO : bannière « ROUND 1 — <nom> » 2 s, au tiers haut de l'écran. Laisser finir un round au chrono : « TEMPS ! » puis le gagnant, ou « Égalité, round rejoué ».
9. Forfait : dans un autre match, fermer le client de J2 en plein combat ; chez J1 : « Votre adversaire est parti. Victoire par forfait. » pendant 2 s, puis la cérémonie.

**E-12, cérémonie MVP**

10. J1 gagne 2 rounds : bandes noires qui entrent en haut et en bas ; HUD, hub et bloc tactile disparaissent ; après 1 s environ, bandeau « MVP — <nom de J1> — Rubber Brawler » avec couronne ; bouton « Passer » en bas à droite à 2 s.
11. J2 appuie sur « Passer » : J2 passe tout de suite à l'écran de fin ; J1 reste dans la cérémonie jusqu'au bout (8 s au plus).

**E-13, fin de partie**

12. Bandeau « VICTOIRE » chez J1 (« DÉFAITE » chez J2), qui entre en rétrécissant ; tableau après 1,5 s : colonnes Joueur, Combattant, KO, Assist., Dégâts, Bloqués, Score MVP ; ligne du joueur local en doré ; couronne et « MVP » sur le vainqueur ; Score MVP « — » ; sous le tableau, « En 1v1, le MVP est le vainqueur. ». Aucun bloc « Gains » (progression masquée à l'Alpha).
13. « Retour dans 10 s » qui descend ; à 0, retour au hub et l'écran se ferme, le HUD et le bloc reviennent. Appuyer sur « Retour au hub » avant : le bouton passe à « Patientez… » jusqu'au retour du serveur (le contrat n'a pas de requête de retour anticipé, voir §10.9).
14. Téléphone 800×360 : tableau de 720 px, 7 colonnes lisibles, aucun texte sous 14 px. Refaire avec un appareil 667×375 (tableau de 600 px) : Assist. et Bloqués passent sous le nom, sur une 2e ligne.
15. Passer la langue en EN pendant l'écran de fin : tous les textes changent sans redémarrer.

**MOB-A (appareil réel)** : refaire 2 à 5, 7, 10 à 14 ; vérifier au doigt « Passer » (120×44 px au moins) et « Retour au hub » (180×52 px au moins), et la lisibilité du panneau de disque en extérieur.

Consigner captures et notes dans la section « Résultats Studio » à ajouter à ce fichier.

### 10.9 Points ouverts

1. **R5 de T-017 (icônes de capacités dans un cadre rond, `UICorner` 0,5) : non fait.** Aucun écran de la priorité 3 n'affiche d'icône de capacité. Les icônes sont dans `Slot.decorate` (`ImageLabel` « Icon » sans `UICorner`, utilisé par le HUD PC et les boutons tactiles), dans `TouchController.build` (icônes hors `Slot`) et dans les lignes de capacités de `FightersMenuController`. Ces fichiers relèvent des priorités 1 et 2 et d'E-04. AG-00 doit inscrire la consigne dans la fiche T-012 avant qu'elle soit faite (environ une ligne par endroit).
2. **Bouton « Retour au hub »** : le contrat réseau n'a aucune requête de retour anticipé (`Net/Remotes`). Avant le retour du serveur, le bouton passe donc à l'état « en cours » ; il ne ferme l'écran qu'après une fin anticipée. Un vrai retour anticipé demande un Remote (AG-03) et une évolution de `MatchService` (T-011).
3. **Valeurs [proposé] de `Config.UI`** à confirmer par AG-08 ou AG-00 : `Arena.TimeUpShow = 0,8` s (« TEMPS ! » avant le gagnant), `Arena.LoadingGrace = 2` s (délai ajouté à `LoadKickAfter` avant l'erreur de chargement), `End.EarlyReturnBelow = 2` s (seuil de la fin anticipée).
4. **Lot 3 de T-011** : l'interface est prête (§10.3) ; aucune action côté T-012 quand le serveur émettra `CountdownCancelled` depuis `ArenaWait`.
5. Hors priorité 3, toujours ouverts : priorité 5 (tests Strings, mutations M3, M4, M7), priorité 6 (AN-05 à AN-08), barres de PV adverses et nombres de dégâts (§9 point 2), course (§9 point 1).
