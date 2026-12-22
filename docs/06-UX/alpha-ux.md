# UX/UI de l'Alpha : parcours, écrans, HUD, contrôles mobiles

| Champ | Valeur |
|---|---|
| Tâche | T-007 (AG-08), contributeur AG-02 |
| Exigences | FON-NAV-001, 002, 003, 006, 008, 009, 010 ; FON-SHP-003 (réduit, A-04) ; aussi FON-PVP-001/002 (MQ-09), FON-MVP-002 (MQ-10), FON-HUB-002 (MQ-14) |
| Défauts appliqués | D-01 (EN + FR, anglais par défaut), D-13 (dash sur E, choix E / Q au premier lancement), A-03 (pas de tutoriel), A-04 (Supporter réduit, cosmétique), A-06 (MVP simple) |
| Fichiers liés | `docs/06-UX/strings.md` (textes EN / FR), `docs/06-UX/assets-ui.md` (icônes et visuels pour AG-14) |
| Lecteurs | AG-04 (intégration), AG-09 (contrôle), AG-14 (assets), AG-03 (contrat réseau) |
| Statut | NON TESTÉ, proposé « prêt pour validation » à AG-00 |

Les noms de capacités ne sont pas encore fixés (T-006). Ce document utilise `Ability1`, `Ability2`, `Ability3`, `Ability4` et `Ultimate`.

Révision r2 (15/12/2026, décisions AG-00) : 4 capacités + 1 ultime par combattant (CdCF 10.6, PO-01 tranché) ; bloc tactile redessiné en 12 boutons (§3.10) ; barre de capacités PC à 6 emplacements avec variante écran étroit (§3.9) ; PO-02, PO-03 et PO-04 acceptés ; PO-05 et PO-08 confiés à AG-04 ; PO-06, PO-07 et PO-09 conservés, valeurs en configuration.

Note du 20/12/2026 (AG-08, correction AN-04 de T-012) : les textes provisoires des combattants de `strings.md` (noms de capacités et d'ultimes, surnom et archétype du Void Sorcerer, descriptions) sont remplacés par ceux des fiches de design de T-006. Les libellés `hud.slot.*` restent génériques. L'ultime du Rubber Brawler s'active en 0,7 s (décision du propriétaire) : aucune chaîne ne cite cette durée. Détail : `docs/03-Suivi/rapports/T-012-AN-04-textes-AG-08.md`.

---

## 0. Couverture des exigences

| Exigence | Écran(s) | Section |
|---|---|---|
| FON-NAV-001 Chargement | E-01 | §3.1 |
| FON-NAV-002 Menu du hub | E-03 | §3.3 |
| FON-NAV-003 Combattants | E-04 | §3.4 |
| FON-NAV-006 Paramètres | E-05 (et E-02 pour D-13) | §3.5, §3.2 |
| FON-NAV-008 HUD de combat | E-09 (PC), E-10 (mobile), E-11 (Training) | §3.9 à §3.11 |
| FON-NAV-009 Fin de partie | E-12 (cérémonie), E-13 (écran de fin) | §3.12, §3.13 |
| FON-NAV-010 Contrôles tactiles | E-10 | §3.10 |
| FON-SHP-003 Pass Supporter (réduit) | E-06 | §3.6 |
| FON-PVP-001/002 (MQ-09, appui) | E-07, E-08 | §3.7, §3.8 |
| RG-NAV-01 à 04, 12 | Tous | §1.7, §1.8 |

Hors Alpha (exclus par la fiche ou le plan) : Cosmétiques (NAV-004), Boutique (NAV-005), Profil (NAV-007), tutoriel (NAV-013, A-03), roue d'emotes (EMO-001). Leurs boutons existent dans le bandeau du hub, désactivés avec le libellé `common.coming_soon`, pour que la disposition ne change pas en vague B.

---

## 1. Conventions globales (à lire avant tout écran)

### 1.1 ScreenGui : un par couche

Tous les ScreenGui sont créés par le client dans `PlayerGui`. Propriétés communes : `ResetOnSpawn = false` (les contrôleurs UI survivent à la mort et se rebranchent sur `CharacterAdded`), `ZIndexBehavior = Enum.ZIndexBehavior.Sibling`, `SafeAreaCompatibility = FullscreenExtension` (valeur par défaut).

| ScreenGui | Contenu | DisplayOrder | IgnoreGuiInset | ScreenInsets | Enabled au départ |
|---|---|---|---|---|---|
| `UB_LoadingGui` | E-01 | 100 | true | `None` | true (créé depuis `ReplicatedFirst`) |
| `UB_ModalGui` | E-02, boîtes de confirmation | 90 | true | `None` (fond) ; contenu dans un cadre `SafeArea` | false |
| `UB_ToastGui` | Messages courts (§1.8) | 80 | false | `CoreUISafeInsets` | true |
| `UB_EndGui` | E-12 bandeau MVP, E-13 | 60 | true | `None` (fond) ; contenu dans `SafeArea` | false |
| `UB_OverlayGui` | E-08 décomptes et annonces de round, bannière de file | 50 | false | `CoreUISafeInsets` | true |
| `UB_MenuGui` | E-04, E-05, E-06 (un seul visible, RG-NAV-01) | 40 | true | `None` (fond) ; contenu dans `SafeArea` | true, menus masqués |
| `UB_HubGui` | E-03 bandeau et en-tête | 20 | false | `CoreUISafeInsets` | false |
| `UB_TouchGui` | E-10 boutons tactiles | 15 | false | `DeviceSafeInsets` | false |
| `UB_HudGui` | E-09 HUD de combat, E-11 Training | 10 | false | `CoreUISafeInsets` | false |

Les BillboardGui du monde (disques E-07, mannequins E-11, barres de PV ennemies) ne sont pas des ScreenGui (§3.7, §3.9).

### 1.2 Zone sûre

- `CoreUISafeInsets` exclut la barre Roblox du haut et les encoches. Avec ce réglage, `UDim2.fromScale(0, 0)` est déjà sous la barre.
- Les fonds plein écran (`IgnoreGuiInset = true`) couvrent tout l'écran. Leur contenu interactif est placé dans un Frame enfant `SafeArea` :
  - `SafeArea.Position = UDim2.fromOffset(inset.Min.X, inset.Min.Y)`, `SafeArea.Size = UDim2.new(1, -(inset.Min.X + inset.Max.X), 1, -(inset.Min.Y + inset.Max.Y))`, avec `inset = GuiService.TopbarInset` pour le haut et `GuiService:GetGuiInset()` en repli.
  - Recalcul sur `GuiService:GetPropertyChangedSignal("TopbarInset")` et sur `workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize")` (rotation, redimensionnement). Pas de boucle.
- Marges internes : 2 % de la largeur et 2 % de la hauteur de la zone sûre (`0.02`) pour tout élément collé à un bord.
- `UB_TouchGui` utilise `DeviceSafeInsets` : il évite les encoches mais peut descendre sous la barre Roblox (il n'en a pas besoin, il est en bas à droite).

### 1.3 Mise à l'échelle

1. Positions et tailles en `UDim2` **échelle d'abord** (`UDim2.fromScale`). Les offsets ne servent que pour les marges fixes (8 px) et la zone sûre.
2. Les éléments carrés (boutons ronds, icônes) utilisent `SizeConstraint = Enum.SizeConstraint.RelativeYY` : leur taille est une fraction de la **hauteur** de l'écran, ce qui garde la même taille physique en 16:9, 19,5:9 et 4:3.
3. Chaque bouton interactif a un `UISizeConstraint` (min et max en pixels logiques), indiqué dans les tableaux.
4. Textes : `TextScaled = true` et `UITextSizeConstraint` (`MinTextSize = 14` sur mobile, 12 sur PC ; `MaxTextSize` indiqué). Police : `Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)` pour les titres, `Medium` pour le corps.
5. Les tailles sont calculées pour le FR (plus long) et vérifiées sur 4 profils : PC 1920×1080, PC 1280×1024, mobile 800×360 (logique, pire cas Android), tablette 1024×768.

### 1.4 Tailles tactiles

| Élément | Minimum (px logiques) | Source |
|---|---|---|
| Tout bouton de menu, onglet, case, ✕ | 44 × 44 | CA-NAV-002-2, fiche T-007 |
| Bouton de combat tactile | 56 × 56 | CA-NAV-010-2 |
| Bouton Attaque | 80 × 80 | CA-NAV-010-2 |
| Espace entre deux cibles tactiles | 8 | Choix AG-08 (erreurs d'appui) |

Une zone tactile peut dépasser le visuel : on place un `ImageButton` transparent de 44 px minimum autour d'une petite icône.

### 1.5 Profil d'entrée et manette

- Profil actif : `UserInputService.PreferredInput` (`KeyboardAndMouse`, `Touch`, `Gamepad`) et son signal de changement. Repli si l'API n'est pas disponible : `Touch` si `TouchEnabled and not KeyboardEnabled`, sinon `KeyboardAndMouse`, et `Gamepad` à la première entrée manette (`LastInputTypeChanged`).
- Le profil choisit : disposition PC ou mobile du HUD, affichage des touches (`[1]`, `[E]`) ou non, `UB_TouchGui` actif ou non.
- Manette (support complet en V2, FON-NAV-012) : à l'Alpha, les menus sont navigables. À l'ouverture d'un menu, `GuiService.SelectedObject` = premier élément de l'ordre de focus indiqué dans chaque écran ; `ButtonB` ferme le menu ; `NextSelectionUp/Down/Left/Right` sont posés quand l'ordre automatique ne suit pas l'ordre indiqué. Le focus est visible : `SelectionImageObject` = cadre `UB_UI_Focus_Ring` (doré, 3 px).

### 1.6 Palette et couches (ZIndex)

| Rôle | Couleur | Remarque |
|---|---|---|
| Fond de panneau | `#141824`, transparence 0,15 | |
| Fond plein écran | `#0B0D14`, transparence 0,35 sur le monde | |
| Texte principal | `#FFFFFF` ; secondaire `#B8C0D6` | Contraste ≥ 4,5:1 sur fond de panneau |
| Accent (boutons principaux, focus) | `#FFC94D` | Texte noir `#14110A` dessus |
| PV | `#4CD964` ; < 30 % `#FF4D4D` ; traînée de perte `#9AA0AE` | |
| Garde | `#5AC8FA` ; < 25 % clignote `#FF9F0A` | |
| Éveil | `#B36BFF` ; pleine : lueur `UB_UI_Glow_Ultimate` | |
| Désactivé | Opacité 0,5 + icône cadenas | Jamais la couleur seule |

ZIndex à l'intérieur de chaque ScreenGui : 1 fond, 2 panneaux, 3 contenus, 4 textes et icônes, 5 surcouches (cooldown, cadenas, pastille), 6 focus et info-bulles.

### 1.7 États standard d'un écran (chargement, vide, erreur)

Chaque écran ci-dessous indique ces trois états. Composants communs :

- **Chargement** : `UB_UI_Spinner` (48 px, rotation par `TweenService`, boucle tant que l'état dure) + texte `common.loading`. Pour une liste : 3 cartes squelettes grises.
- **Vide** : icône + phrase + action possible (ex. bouton ✕).
- **Erreur** : icône `UB_Icon_Status_Warning` + message + bouton `common.retry` quand une nouvelle tentative a du sens.
- **Requête en cours** (RG-NAV-04) : le bouton qui a envoyé la requête passe à l'état « en cours » (texte dédié, spinner, `Active = false`). Délai d'attente côté client : 5 s, puis toast `common.request_timeout` et retour à l'état précédent. Le succès n'est affiché qu'après confirmation du serveur.

### 1.8 Toasts (messages courts)

- `UB_ToastGui.Stack` : Frame, `AnchorPoint (0.5, 0)`, `Position UDim2.fromScale(0.5, 0.17)`, `Size UDim2.fromScale(0.5, 0.18)`, `UIListLayout` vertical centré, 3 toasts maximum (le plus ancien sort).
- Un toast : hauteur `0.055` (RelativeYY), min 32 px ; fond de panneau ; icône 24 px + texte ; durée 3 s ; non cliquable (`Active = false`) pour ne pas voler les appuis.
- Placé sous le chrono (E-09) et au-dessus du bloc tactile (le haut du bloc est à 30 % de la hauteur depuis le bas, soit y = 0,70).

### 1.9 Pilotage par événements (contrat proposé à AG-03)

Le HUD ne lit jamais l'état en boucle. Il s'abonne à des **attributs** répliqués et à des **RemoteEvent**. Les noms ci-dessous sont des propositions ; AG-03 fixe le contrat final dans l'architecture et AG-04 n'invente pas d'autre nom.

**Attributs du `Player`** (écrits par le serveur) : `UB_ProfileReady` (bool), `UB_FighterId` (string), `UB_Context` (`"Hub"`, `"Training"`, `"Pit"`, `"Queue"`, `"Match"`), `UB_IsSupporter` (bool), `UB_Level`, `UB_XP`, `UB_XPNext`, `UB_Shards` (nombres, vague B possible), `UB_FighterSwapReadyAt` (horodatage serveur).

**Attributs du personnage** : `UB_State` (état 10.0.3), `UB_Guard` (0–100), `UB_Awakening` (0–100), `UB_CdEnd_Heavy`, `UB_CdEnd_Ability1`, `UB_CdEnd_Ability2`, `UB_CdEnd_Ability3`, `UB_CdEnd_Ability4`, `UB_CdEnd_DashOffensive`, `UB_CdEnd_DashDefensive`, `UB_CdEnd_DashLateral`, `UB_DashLockEnd`, `UB_AirDashUsed` (bool). Les PV viennent de `Humanoid.HealthChanged` et `Humanoid.MaxHealth`.

Les `UB_CdEnd_*` contiennent l'**heure de fin** en temps serveur (`workspace:GetServerTimeNow()`), pas une durée. Le client calcule `restant = fin - workspace:GetServerTimeNow()` : l'écart reste sous ±0,1 s (CA-NAV-008-1) sans resynchronisation. Pour animer le balayage, le contrôleur ouvre **une seule** connexion `RunService.RenderStepped` tant qu'au moins un cooldown est actif, et la ferme quand tous sont à 0. Les durées totales (pour le pourcentage) viennent de la configuration du combattant (`ReplicatedStorage.Shared.Config`), jamais d'une valeur dans l'UI.

**Attributs d'un disque** (modèle du disque dans `workspace`) : `UB_Mode`, `UB_State` (`Free`, `Waiting`, `Countdown`, `ArenaWait`, `Launch`, `Soon`), `UB_Count`, `UB_Max`, `UB_CountdownEnd`, `UB_QueuePos`.

**RemoteEvent `MatchEvent`** (serveur → client), champ `type` : `Prep {endsAt}`, `RoundStart {round, endsAt}`, `RoundEnd {round, winnerUserId | nil, reason}`, `Score {scores}`, `KO {killerUserId | nil, victimUserId}`, `MvpStart {userId, fighterId, startAt, duration}`, `Results {result, rows, rewards, mvpWeights}`, `ReturnToHub {}`.

**RemoteEvent `CombatEvent`** (serveur → clients concernés) : `HitConfirmed {attacker, target, damage, blocked, parried}`, `GuardBroken {userId}`, `Rejected {action, reason}`. Le compteur de combo et les nombres de dégâts se basent sur `HitConfirmed`.

**Requêtes client → serveur** (RemoteFunction ou RemoteEvent avec réponse, choix AG-03) : `EquipFighter(fighterId)`, `SaveSettings(settings)`, `SetDashKey("E" | "Q")`, `SetTrainingOption(name, bool)`, `SkipMvp()`, `ReturnToHub()`.

---

## 2. Parcours de l'Alpha

```mermaid
flowchart TD
    J([Rejoint le serveur]) --> L[E-01 Chargement<br/>ressources puis profil]
    L -- profil KO x3 --> K([Expulsion : données indisponibles])
    L -- prêt --> P{PC avec clavier<br/>et touche de dash non choisie ?}
    P -- oui --> D[E-02 Choix E / Q]
    P -- non --> H
    D --> H[E-03 Hub : bandeau + en-tête<br/>HUD hub + boutons tactiles]
    H <--> F[E-04 Combattants]
    H <--> S[E-05 Paramètres]
    H <--> SP[E-06 Pass Supporter]
    H -- entre en Training --> T[E-11 HUD Training]
    T --> H
    H -- entre dans la Fosse --> FO[E-09 / E-10 HUD de combat sans chrono]
    FO --> H
    H -- reste 0,5 s sur un disque 1v1 --> Q[E-07 Panneau de disque<br/>+ bannière de file]
    Q -- descend du disque --> H
    Q -- 2/2, décompte 5 s --> A[E-08 Chargement d'arène<br/>Préparation 3, 2, 1, COMBAT]
    A --> M[E-09 / E-10 HUD de combat<br/>rounds BO3]
    M -- fin de round --> R[E-08 Annonce de round 2 s] --> M
    M -- fin de match --> MVP[E-12 Cérémonie MVP ≤ 8 s<br/>Passer après 2 s]
    MVP --> E[E-13 Fin de partie<br/>résultat, tableau, gains]
    E -- bouton ou 10 s --> H
    S -. accessible partout, y compris en match .- M
```

Règles de navigation :

- RG-NAV-01 : un seul menu de `UB_MenuGui` est visible. Ouvrir un menu ferme le précédent. Le ✕ ramène au hub.
- RG-NAV-02 : en `UB_Context = "Queue"` ou `"Match"`, les boutons Combattants et Supporter sont désactivés (file) ou masqués (match). Paramètres reste accessible partout, y compris en match (bouton engrenage du HUD).
- RG-NAV-03 : menu ouvert → les entrées de combat locales sont ignorées (`ContextActionService` : les actions de combat retournent `Pass` quand `MenuOpen = true`) et `UB_TouchGui.Enabled = false` (RG-NAV-12).
- RG-NAV-12 : `UB_TouchGui` est aussi masqué pendant les cinématiques (`UB_State = "Cinematic"`), la cérémonie MVP et l'écran de fin.

---

## 3. Écrans

Notation des tableaux : `Pos` = `Position`, `Taille` = `Size`, `AP` = `AnchorPoint`, `Z` = `ZIndex`, `YY` = `SizeConstraint RelativeYY`. Les valeurs sont des `UDim2.fromScale(x, y)` relatives au parent indiqué. Les clés de texte renvoient à `strings.md`.

### 3.1 E-01 Écran de lancement et chargement (MQ-01, FON-NAV-001)

**Création** : un `LocalScript` dans `ReplicatedFirst` appelle `ReplicatedFirst:RemoveDefaultLoadingScreen()`, crée `UB_LoadingGui` et précharge avec `ContentProvider:PreloadAsync(liste, callback)`. La liste ne contient que l'UI, les sons d'interface et le combattant équipé (RG-NAV-06).

```
+----------------------------------------------------------------------+
| (fond plein écran UB_UI_Loading_Background, voile sombre)            |
|                                                                      |
|                     [   UB_UI_Logo_Main   ]                          |
|                                                                      |
|            Étape 1/2 · Chargement des ressources       62 %          |
|            [=====================--------------]                     |
|                                                                      |
|            Astuce : une attaque lourde brise la garde.               |
|                                                                      |
|                        [   JOUER   ]        [ Passer ]               |
+----------------------------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Background | ImageLabel | UB_LoadingGui | (0.5, 0.5) | (0.5, 0.5) | (1, 1) | 1 | `UB_UI_Loading_Background`, `ScaleType = Crop` |
| Veil | Frame | UB_LoadingGui | (0, 0) | (0, 0) | (1, 1) | 2 | `#0B0D14`, transparence 0,35 |
| SafeArea | Frame | UB_LoadingGui | §1.2 | §1.2 | §1.2 | 3 | transparent |
| Logo | ImageLabel | SafeArea | (0.5, 0.5) | (0.5, 0.30) | (0.5, 0.30) | 4 | `UB_UI_Logo_Main`, `UIAspectRatioConstraint 2.0`, `ScaleType = Fit` |
| StepLabel | TextLabel | SafeArea | (0, 0.5) | (0.2, 0.56) | (0.45, 0.05) | 4 | `loading.step_counter` + ` · ` + `loading.step_assets` / `loading.step_profile` ; MaxTextSize 28 |
| PercentLabel | TextLabel | SafeArea | (1, 0.5) | (0.8, 0.56) | (0.12, 0.05) | 4 | `loading.percent`, aligné à droite |
| ProgressTrack | Frame | SafeArea | (0.5, 0.5) | (0.5, 0.62) | (0.6, 0.025) | 4 | min hauteur 8 px, `UICorner` 0.5 |
| ProgressFill | Frame | ProgressTrack | (0, 0) | (0, 0) | (p, 1) | 5 | accent ; `Size.X.Scale` animé par tween 0,15 s |
| Tip | TextLabel | SafeArea | (0.5, 0.5) | (0.5, 0.70) | (0.6, 0.04) | 4 | `loading.tip_1` à `_3` au hasard ; secondaire |
| PlayButton | TextButton | SafeArea | (0.5, 0.5) | (0.5, 0.84) | (0.22, 0.10) | 4 | `loading.play` ; accent ; min 160×56, max 360×96 ; `Visible = false` au départ |
| AutoStartLabel | TextLabel | PlayButton | (0.5, 0) | (0.5, 1.05) | (1, 0.4) | 4 | `loading.auto_start` (3 s) |
| SkipButton | TextButton | SafeArea | (1, 0.5) | (0.95, 0.84) | (0.14, 0.08) | 4 | `loading.skip` ; secondaire ; min 120×44 ; `Visible = false` au départ |
| StatusPanel | Frame | SafeArea | (0.5, 0.5) | (0.5, 0.62) | (0.6, 0.12) | 6 | état erreur, masqué par défaut |

**Déroulé** : étape 1 = ressources (pourcentage = éléments traités / total, via le callback de `PreloadAsync`). Étape 2 = profil : attente de `UB_ProfileReady = true` (signal `GetAttributeChangedSignal`). Quand les deux sont finis : `PlayButton` visible, décompte 3 s, puis fondu de 0,4 s (`GroupTransparency` d'un `CanvasGroup` parent, ou tween de `Veil` vers opaque), puis `UB_LoadingGui:Destroy()`.

**Focus** : PlayButton, puis SkipButton. Manette : `ButtonA` = JOUER.

| État | Affichage |
|---|---|
| Chargement | Barre et étape en cours. À 10 s sans fin du préchargement : `SkipButton` visible (CA-NAV-001-3). Passer saute la fin de l'étape 1 (le reste charge en arrière-plan) mais **n'entre pas** avant le profil (RG-NAV-05). |
| Vide | Liste de préchargement vide : l'étape 1 passe directement à 100 %. |
| Erreur asset | Ignoré, journalisé côté client, le chargement continue (E2). Rien n'est affiché. |
| Erreur profil | À 15 s sans profil : `StatusPanel` avec `UB_Icon_Status_Warning` + `loading.profile_retry` (n = tentative, signal serveur). Après 3 échecs, le serveur expulse avec `server.kick_data_unavailable` (message Roblox natif). |

Icônes : `UB_UI_Logo_Main`, `UB_UI_Loading_Background`, `UB_Icon_Status_Warning`, `UB_UI_Spinner`.

### 3.2 E-02 Choix de la touche de dash (D-13)

Affiché une fois, après E-01, si `settings.dashKey` est absent du profil **et** que le profil d'entrée est `KeyboardAndMouse`. Sur mobile ou manette, le choix est sauté et la valeur `E` est enregistrée par défaut. Le choix reste modifiable dans E-05.

```
+--------------------------------------------------+
|           Choisissez votre touche de dash        |
|   Vous pourrez la modifier à tout moment dans    |
|                 les Paramètres.                  |
|                                                  |
|   +-------------+          +-------------+       |
|   |      E      |          |      Q      |       |
|   | Conseillé   |          | Courant sur |       |
|   | AZERTY      |          | QWERTY      |       |
|   +-------------+          +-------------+       |
+--------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Dim | Frame | UB_ModalGui | (0, 0) | (0, 0) | (1, 1) | 1 | noir, transparence 0,4 ; `Active = true` (bloque les clics) |
| Panel | Frame | SafeArea | (0.5, 0.5) | (0.5, 0.5) | (0.5, 0.5) | 2 | fond de panneau ; `UIAspectRatioConstraint 1.6` ; min 420×260 |
| Title | TextLabel | Panel | (0.5, 0) | (0.5, 0.06) | (0.9, 0.14) | 3 | `dashkey.title` ; MaxTextSize 32 |
| Body | TextLabel | Panel | (0.5, 0) | (0.5, 0.22) | (0.9, 0.12) | 3 | `dashkey.body` ; secondaire |
| OptionE | TextButton | Panel | (0.5, 0.5) | (0.28, 0.66) | (0.38, 0.46) | 3 | grand `E` (`dashkey.option_e`) + `dashkey.option_e_hint` ; min 140×100 |
| OptionQ | TextButton | Panel | (0.5, 0.5) | (0.72, 0.66) | (0.38, 0.46) | 3 | `dashkey.option_q` + `dashkey.option_q_hint` |

Raccourcis : appuyer sur la touche E ou Q du clavier choisit l'option correspondante (`Enum.KeyCode.E` / `Q`, qui sont des positions de touches physiques ; c'est voulu : la touche choisie est celle sous le doigt).

**Focus** : OptionE (défaut), OptionQ.

| État | Affichage |
|---|---|
| Chargement | Après un clic : bouton en « en cours » (`common.please_wait`), envoi `SetDashKey`. |
| Vide | Sans objet (2 options fixes). |
| Erreur | Refus ou délai : la touche est appliquée localement quand même, toast `settings.save_error` ; nouvel essai avec la prochaine sauvegarde des paramètres. Succès : toast `dashkey.saved`. |

### 3.3 E-03 Hub : bandeau de menu et en-tête (MQ-02, FON-NAV-002)

Visible quand `UB_Context` vaut `"Hub"`, `"Training"`, `"Pit"` ou `"Queue"`. Masqué en `"Match"`.

**PC** : bandeau vertical à gauche, icône + libellé. **Mobile** : rangée horizontale en haut à gauche, icônes seules (libellé dans l'info-bulle d'appui long, 0,4 s).

```
PC                                                   Mobile (paysage)
+--------------------------------------------+      +----------------------------------------+
|                    Niv. 4 [====--] 1 240 É |      |[F][C][S][P][⚙][★]   Niv.4 [===-] 1240 É|
|[F] Combattants                             |      |                                        |
|[C] Cosmétiques (Bientôt)                   |      |                                        |
|[S] Boutique   (Bientôt)                    |      |                                        |
|[P] Profil     (Bientôt)                    |      |   (joystick)               (bloc E-10) |
|[⚙] Paramètres                              |      |                                        |
|[★] Supporter                               |      +----------------------------------------+
+--------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos (PC) | Taille (PC) | Pos (mobile) | Taille (mobile) | Z |
|---|---|---|---|---|---|---|---|---|
| MenuBar | Frame | UB_HubGui | (0, 0.5) PC ; (0, 0) mobile | (0.01, 0.5) | (0.16, 0.62) | (0.01, 0.02) | (0.80, 0.13) YY | 2 |
| MenuBarLayout | UIListLayout | MenuBar | | vertical, `Padding UDim.new(0.015, 0)` | | horizontal, `Padding UDim.new(0, 8)` | | |
| MenuButton (×6) | ImageButton + TextLabel | MenuBar | | | (1, 0.15) ; min 160×44, max 260×64 | | (0.13, 0.13) YY ; min 44×44, max 64×64 | 3 |
| NewBadge | Frame | MenuButton | (0.5, 0.5) | (0.92, 0.12) | (0.22, 0.22) YY, min 10 px | idem | idem | 5 |
| LockOverlay | ImageLabel | MenuButton | (0.5, 0.5) | (0.85, 0.5) | (0.35, 0.35) YY | idem | idem | 5 |
| Header | Frame | UB_HubGui | (1, 0) | (0.98, 0.02) | (0.30, 0.08) | (0.98, 0.02) | (0.34, 0.11) | 2 |
| LevelLabel | TextLabel | Header | (0, 0.5) | (0, 0.5) | (0.22, 0.8) | idem | idem | 3 |
| XPBar | Frame + Fill | Header | (0, 0.5) | (0.24, 0.5) | (0.42, 0.35) | idem | idem | 3 |
| ShardsLabel | TextLabel + icône | Header | (1, 0.5) | (1, 0.5) | (0.32, 0.8) | idem | idem | 3 |

Ordre des 6 boutons : Combattants (`hub.menu.fighters`, `UB_Icon_Menu_Fighters`), Cosmétiques (`hub.menu.cosmetics`, désactivé), Boutique (`hub.menu.shop`, désactivé), Profil (`hub.menu.profile`, désactivé), Paramètres (`hub.menu.settings`), Supporter (`hub.menu.supporter`, `UB_Icon_Menu_Supporter`). Les boutons désactivés ont `LockOverlay` + texte `common.coming_soon` (PC) ou info-bulle (mobile) et ne déclenchent rien.

Vérification mobile (CA-NAV-002-2) sur 800×360 : bouton = 0,13 × 360 = 47 px ≥ 44 ; 6 boutons + 5 espaces = 6 × 47 + 40 = 322 px, soit 40 % de la largeur. La rangée est en haut, le joystick dynamique en bas à gauche : pas de chevauchement. L'en-tête (34 % à droite) ne touche pas la rangée (x 0,01 à 0,41 contre 0,64 à 0,98).

**En-tête à l'Alpha** : la progression (XP, Éclats) est en vague B. Drapeau de configuration `UI.ShowProgression` (défaut `false` à l'Alpha) : s'il est faux, `Header` n'affiche que `hub.header.fighter` (combattant équipé) et masque `LevelLabel`, `XPBar` et `ShardsLabel`. Voir point ouvert PO-03.

**Bornes du hub** (A1) : `ProximityPrompt` natif sur chaque borne (`ActionText = hub.prompt.open`, `ObjectText` = nom du menu, `KeyboardKeyCode = E`, `HoldDuration = 0`). Le prompt gère seul PC, mobile et manette. Attention : E est aussi la touche de dash par défaut ; dans les zones à bornes (galerie, combat interdit), le dash est inutile, mais AG-04 doit vérifier qu'un appui sur E près d'une borne ouvre le menu **et** ne lance pas de dash (`ContextActionService` priorité du prompt). Point ouvert PO-05.

**Focus** : boutons du bandeau de haut en bas (PC) ou de gauche à droite (mobile).

| État | Affichage |
|---|---|
| Chargement | Valeurs d'en-tête non reçues : `common.placeholder_value` « — » (E1). |
| Vide | Aucune nouveauté : pas de pastille. |
| Erreur | Données d'en-tête absentes : « — », rafraîchi au prochain changement d'attribut (pas de bouton). Bouton désactivé en file : info-bulle `fighters.locked_queue`. |

Événements : `UB_Level`, `UB_XP`, `UB_XPNext`, `UB_Shards`, `UB_FighterId`, `UB_Context` (attributs du Player).

### 3.4 E-04 Menu Combattants (MQ-05, FON-NAV-003)

Plein écran dans `UB_MenuGui`. Ouverture : tween de `Position` de (0.5, 0.55) à (0.5, 0.5) et de la transparence en 0,18 s (≤ 0,2 s).

```
+--------------------------------------------------------------------------+
| Combattants                                                         [✕]  |
+------------------------------------+-------------------------------------+
| +--------+ +--------+ +--------+   |  [portrait]  Rubber Brawler         |
| |portrait| |portrait| |  ???   |   |              Le Poing Élastique     |
| | Rubber | | Void   | | Shade  |   |  Archétype : Bagarreur élastique…   |
| | ★      | | ★★     | |Bientôt |   |  Difficulté : ★                     |
| |ÉQUIPÉ  | |        | | [cad.] |   |  Description…                       |
| +--------+ +--------+ +--------+   |  [1] Capacité 1 — description       |
|                                    |  [2] Capacité 2 — description       |
|                                    |  [3] Capacité 3 — description       |
|                                    |  [4] Capacité 4 — description       |
|                                    |  [G] Ultime — description           |
|                                    |                  [   Équiper   ]    |
+------------------------------------+-------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Dim | Frame | UB_MenuGui | (0, 0) | (0, 0) | (1, 1) | 1 | fond plein écran, `Active = true` |
| Root | Frame | SafeArea | (0.5, 0.5) | (0.5, 0.5) | (0.94, 0.90) | 2 | fond de panneau, `UICorner` 12 px |
| Title | TextLabel | Root | (0, 0) | (0.03, 0.03) | (0.5, 0.08) | 3 | `fighters.title` ; MaxTextSize 36 |
| CloseButton | ImageButton | Root | (1, 0) | (0.985, 0.025) | (0.09, 0.09) YY | 4 | `UB_Icon_Action_Close` ; min 44×44, max 64×64 |
| Grid | ScrollingFrame | Root | (0, 0) | (0.03, 0.14) | (0.52, 0.82) | 3 | `UIGridLayout` : `CellSize (0.31, 0.46)`, `CellPadding (0.02, 0.03)`, `UIAspectRatioConstraint 0.72` sur la cellule ; `ScrollingDirection = Y`, `AutomaticCanvasSize = Y` |
| Card | ImageButton | Grid | | | cellule | 3 | min 120×166 |
| Card.Portrait | ImageLabel | Card | (0.5, 0) | (0.5, 0.04) | (0.92, 0.62) | 4 | `UB_UI_Portrait_<Id>` |
| Card.Name | TextLabel | Card | (0.5, 0) | (0.5, 0.68) | (0.92, 0.12) | 4 | `fighter.<id>.name` |
| Card.Stars | Frame | Card | (0.5, 0) | (0.5, 0.81) | (0.6, 0.08) | 4 | 1 à 3 × `UB_Icon_Status_Star` |
| Card.EquippedTag | TextLabel | Card | (0.5, 1) | (0.5, 0.98) | (0.8, 0.09) | 5 | `fighters.equipped`, accent |
| Card.Lock | ImageLabel | Card | (0.5, 0.5) | (0.5, 0.35) | (0.3, 0.3) YY | 5 | statut `bientôt` (RG-CHR-02), carte à opacité 0,5 |
| Detail | Frame | Root | (1, 0) | (0.97, 0.14) | (0.40, 0.82) | 3 | |
| Detail.Portrait | ImageLabel | Detail | (0, 0) | (0, 0) | (0.28, 0.28) YY | 4 | |
| Detail.Name / Nickname | TextLabel | Detail | (0, 0) | (0.32, 0.00) / (0.32, 0.07) | (0.68, 0.07) / (0.68, 0.05) | 4 | `fighter.<id>.name`, `.nickname` |
| Detail.Meta | TextLabel | Detail | (0, 0) | (0, 0.26) | (1, 0.10) | 4 | `fighters.archetype` + `.archetype`, `fighters.difficulty` + étoiles |
| Detail.Description | TextLabel | Detail | (0, 0) | (0, 0.37) | (1, 0.12) | 4 | `fighter.<id>.description`, `TextWrapped` |
| Detail.AbilityList | ScrollingFrame | Detail | (0, 0) | (0, 0.50) | (1, 0.36) | 4 | `UIListLayout`, 5 lignes (Ability1–4, Ultimate), `AutomaticCanvasSize = Y` (défilement si le texte FR déborde sur mobile) |
| AbilityRow | Frame | AbilityList | | | (1, 0.19) ; min hauteur 40 px | 4 | icône 0,9 de la hauteur (`UB_Icon_<Fighter>_<Slot>`), `KeyTag` (`[1]`, `[2]`, `[3]`, `[4]`, `[G]`, PC seulement), nom + description |
| EquipButton | TextButton | Detail | (1, 1) | (1, 1) | (0.5, 0.12) | 4 | `fighters.equip` ; accent ; min 160×48 |

**Comportement** : à l'ouverture, la carte équipée est sélectionnée et surlignée. Un clic sur une carte met à jour `Detail` (local, immédiat). `EquipButton` :

- carte équipée : texte `fighters.equipped`, `Active = false` ;
- `UB_Context = "Queue"` : désactivé, info-bulle `fighters.locked_queue` (A1, CA-NAV-003-3) ;
- `UB_FighterSwapReadyAt` dans le futur : désactivé, texte `fighters.wait_cooldown` avec décompte (RG-CHR-03) ;
- sinon : `EquipFighter(id)` → état `fighters.equipping` → à la confirmation, toast `fighters.equip_success` et fermeture du menu (étape 6).

Sur mobile, mêmes proportions (paysage). La grille garde 3 colonnes ; sur 800×360 une carte fait environ 0,31 × 0,52 × 0,94 × 800 ≈ 121 px de large, au-dessus du minimum.

**Focus** : carte équipée → autres cartes (ordre de grille) → EquipButton → CloseButton. Manette : `ButtonB` = fermer.

| État | Affichage |
|---|---|
| Chargement | Configuration présente dans `Shared.Config` (pas de réseau). Si `UB_FighterId` n'est pas encore reçu : aucune carte surlignée, `EquipButton` désactivé avec spinner. |
| Vide | Aucun combattant `actif` dans la config : `UB_Icon_Status_Info` + `fighters.empty`, panneau de détail masqué. Aucune carte sélectionnée : `fighters.select_hint`. |
| Erreur | Config illisible : `fighters.error_load`. Refus serveur : `fighters.wait_cooldown` (RG-CHR-03) ou `fighters.locked_queue` ; délai : `common.request_timeout`. |

### 3.5 E-05 Paramètres (MQ-08, FON-NAV-006)

Plein écran dans `UB_MenuGui`, accessible partout (y compris en match, depuis l'engrenage du HUD). Onglets : Audio, Vidéo, Contrôles, Langue.

```
+--------------------------------------------------------------------------+
| Paramètres                                                          [✕]  |
+--------------+-----------------------------------------------------------+
| [Audio]      |  Volume général               [-]  [=======o---]  80 % [+]|
| [Vidéo]      |  Effets sonores               [-]  [==========o]  100 %[+]|
| [Contrôles]  |  Musique d'ambiance           [-]  [=====o-----]  50 % [+]|
| [Langue]     |  Musiques MVP                 [-]  [=======o---]  80 % [+]|
|              |  Emotes musicales des autres  [-]  [======o----]  60 % [+]|
+--------------+-----------------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Root, Title, CloseButton | | | | comme E-04 | | | `settings.title` |
| Tabs | Frame | Root | (0, 0) | (0.03, 0.14) | (0.20, 0.82) | 3 | `UIListLayout` vertical, padding 0,02 |
| TabButton (×4) | TextButton | Tabs | | | (1, 0.13) | 3 | `settings.tab.*` ; min 120×44 ; onglet actif : accent |
| Rows | ScrollingFrame | Root | (1, 0) | (0.97, 0.14) | (0.72, 0.82) | 3 | `UIListLayout`, `AutomaticCanvasSize = Y` |
| Row | Frame | Rows | | | (1, 0.13) ; min hauteur 52 px | 3 | `Label` (0, 0) taille (0.42, 1) + `Control` (0.44, 0) taille (0.56, 1) |

**Types de contrôle** (dans `Row.Control`) :

| Type | Composition | Interaction |
|---|---|---|
| Curseur 0–100 % | bouton `−` (44×44), piste + poignée (poignée 28 px visuel, zone 44 px), valeur `settings.value_percent`, bouton `+` | glisser (souris ou doigt), clic sur la piste, `−`/`+` par pas de 5 ; manette gauche/droite = pas de 5 |
| Choix | flèche `<` (44×44), valeur, flèche `>` | cycle des valeurs ; manette gauche/droite |
| Interrupteur | bouton 88×44 `common.on` / `common.off` | appui ; manette A |

**Lignes par onglet** (valeurs et défauts du CdCF) :

| Onglet | Ligne (clé) | Contrôle | Défaut |
|---|---|---|---|
| Audio | `settings.volume_master` | Curseur | 80 % |
| Audio | `settings.volume_sfx` | Curseur | 100 % |
| Audio | `settings.volume_music` | Curseur | 50 % |
| Audio | `settings.volume_mvp` | Curseur | 80 % |
| Audio | `settings.volume_emotes` | Curseur | 60 % |
| Vidéo | `settings.vfx_quality` | Choix : Auto / Bas / Moyen / Élevé | Auto |
| Vidéo | `settings.camera_shake` | Choix : Activées / Réduites / Désactivées | Activées |
| Vidéo | `settings.flash_reduction` | Interrupteur | Non |
| Vidéo | `settings.show_damage` | Interrupteur | Oui |
| Vidéo | `settings.show_perf` | Interrupteur | Non |
| Contrôles | `settings.dash_key` | Choix : E / Q (masqué si le profil est `Touch`) | Choix E-02 |
| Contrôles | `settings.touch_opacity` | Curseur 30–100 % (masqué si aucun écran tactile) | 80 % |
| Langue | `settings.language` | Choix : English / Français | `LocaleId` (D-01) |

Chaque changement s'applique **immédiatement** côté client (volumes des `SoundGroup`, langue : tous les textes se rafraîchissent via un signal `Strings.Changed`). À la fermeture, un seul envoi `SaveSettings(bloc)`.

**Focus** : onglet actif → lignes de haut en bas → CloseButton.

| État | Affichage |
|---|---|
| Chargement | Bloc `settings` non reçu : valeurs par défaut affichées, contrôles actifs (rien n'est perdu, l'envoi se fait à la fermeture). |
| Vide | Onglet sans ligne applicable (ex. Contrôles sur mobile sans dash clavier) : seule l'opacité tactile reste ; jamais d'onglet vide (Langue a toujours une ligne). |
| Erreur | Sauvegarde refusée ou délai : toast `settings.save_error`, valeurs gardées pour la session. Valeur ramenée par le serveur (E1) : le contrôle se met à jour avec la valeur renvoyée. Succès : toast `settings.saved`. |

### 3.6 E-06 Pass Supporter (FON-SHP-003, contenu réduit A-04)

Contenu Alpha (cosmétique seulement, A-04) : titre « Supporter » sous le nom, aura dorée au hub. Le bonus de +10 % d'Éclats et l'emote exclusive du CdCF ne sont pas affichés à l'Alpha (voir PO-02).

Panneau centré dans `UB_MenuGui` (compte comme un menu pour RG-NAV-01).

```
+-----------------------------------------------+
| Pass Supporter                           [✕]  |
|  [ visuel UB_UI_Supporter_Preview ]           |
|  Soutenez les créateurs et démarquez-vous…    |
|  ✓ Titre « Supporter » sous votre nom         |
|  ✓ Aura dorée dans le hub                     |
|  Cosmétique uniquement : aucun avantage…      |
|            [  Acheter pour R$ 199  ]          |
+-----------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Panel | Frame | SafeArea | (0.5, 0.5) | (0.5, 0.5) | (0.48, 0.80) | 2 | `UIAspectRatioConstraint 0.95` ; min 340×360 |
| Title, CloseButton | | Panel | | comme E-04 | | 3–4 | `supporter.title` |
| Preview | ImageLabel | Panel | (0.5, 0) | (0.5, 0.14) | (0.9, 0.32) | 3 | `UB_UI_Supporter_Preview` |
| Body | TextLabel | Panel | (0.5, 0) | (0.5, 0.48) | (0.9, 0.08) | 3 | `supporter.body` |
| Benefits | Frame | Panel | (0.5, 0) | (0.5, 0.57) | (0.9, 0.16) | 3 | 2 lignes, `UB_Icon_Status_Check` + `supporter.benefit_title` / `_aura` |
| Fairness | TextLabel | Panel | (0.5, 0) | (0.5, 0.74) | (0.9, 0.06) | 3 | `supporter.no_advantage`, secondaire |
| BuyButton | TextButton | Panel | (0.5, 1) | (0.5, 0.95) | (0.6, 0.12) | 3 | `supporter.buy` ; accent ; min 200×52 |

**Comportement** :

1. À l'ouverture : `MarketplaceService:GetProductInfo(passId, Enum.InfoType.GamePass)` (dans un `pcall`), `passId` lu dans `Shared.Config` (jamais en dur) ; `{price}` = `"R$ " .. PriceInRobux`.
2. Achat : `MarketplaceService:PromptGamePassPurchase(player, passId)`. Le dialogue est celui de Roblox.
3. `PromptGamePassPurchaseFinished(player, id, purchased)` : si `purchased`, `BuyButton` passe à `supporter.pending` jusqu'à `UB_IsSupporter = true` (le serveur vérifie avec `UserOwnsGamePassAsync`), puis `supporter.thanks`. Si l'attribut n'arrive pas en 10 s : `supporter.confirm_delayed`. Si `purchased = false` : retour à l'état initial, sans message.
4. Déjà possédé (`UB_IsSupporter = true`, y compris acheté hors jeu, CA-SHP-003-1) : `BuyButton` = `supporter.owned`, `Active = false`.

**Focus** : BuyButton → CloseButton.

| État | Affichage |
|---|---|
| Chargement | Prix en attente : `BuyButton` avec spinner et texte `common.loading`, désactivé. |
| Vide | Sans objet (une seule offre). Pass non configuré (`passId` absent) : bouton Supporter du bandeau masqué. |
| Erreur | `GetProductInfo` échoue : `supporter.price_unavailable`, bouton désactivé, `common.retry` en dessous. |

### 3.7 E-07 Panneau de disque et bannière de file (MQ-09, FON-PVP-001/002)

**Panneau du disque (monde)** : `BillboardGui` sur une `Attachment` à 7 studs au-dessus du centre du disque.

| Propriété | Valeur |
|---|---|
| `Size` | `UDim2.fromScale(7, 3)` (studs, taille constante dans le monde) |
| `MaxDistance` | 60 studs |
| `AlwaysOnTop` | false |
| `LightInfluence` | 0 |
| Contenu | `ModeLabel` (0, 0) taille (0.5, 0.4) : `disc.mode_1v1` ; `CountLabel` (1, 0) taille (0.4, 0.4) : `disc.count` ; `StateIcon` (0, 0.45) taille (0.28, 0.5) YY ; `StateLabel` (0.3, 0.45) taille (0.7, 0.5) : `disc.state.*` |

| `UB_State` | Couleur de l'anneau (CdCF) | Icône (lisible sans la couleur) | Texte |
|---|---|---|---|
| Free | blanc | `UB_Icon_Disc_Free` (flèche vers le bas) | `disc.state.free` |
| Waiting | jaune | `UB_Icon_Disc_Waiting` (sablier) | `disc.state.waiting` |
| Countdown | vert | `UB_Icon_Disc_Countdown` (chrono) | `disc.state.countdown` |
| ArenaWait | orange | `UB_Icon_Disc_ArenaWait` (file) | `disc.state.arena_wait` |
| Launch | rouge | `UB_Icon_Disc_Launch` (éclair) | `disc.state.launch` |
| Soon (Ranked, 2v2 et FFA à l'Alpha) | gris | `UB_Icon_Status_Lock` | `disc.state.soon` |

**Bannière de file (écran)** dans `UB_OverlayGui`, visible pour le joueur inscrit (`UB_Context = "Queue"`).

| Nom | Classe | AP | Pos | Taille | Z | Texte |
|---|---|---|---|---|---|---|
| QueueBanner | Frame | (0.5, 0) | (0.5, 0.02) | (0.40, 0.08) ; min hauteur 40 px | 2 | `queue.banner_waiting` |
| QueueHint | TextLabel | (0.5, 0) | (0.5, 1.05) dans la bannière | (1, 0.6) | 3 | `queue.leave_hint` |
| CountdownBig | TextLabel | (0.5, 0.5) | (0.5, 0.40) | (0.20, 0.20) YY | 4 | chiffre 5 à 1, `MaxTextSize 120`, animation d'échelle 1,2 → 1 sur `UIScale` à chaque seconde |

Le décompte affiché = `ceil(UB_CountdownEnd - GetServerTimeNow())` ; un seul `RenderStepped` pendant le décompte, coupé à 0 (CA-PVP-002-2, ±0,3 s).

| État | Affichage |
|---|---|
| Chargement | Panneau sans attributs : `common.placeholder_value`. |
| Vide | Disque Libre : `disc.state.free`, `disc.count` « 0/2 ». |
| Erreur | Disque complet : toast `disc.full`. Joueur en apparition ou mort : toast `queue.not_ready`. Décompte annulé : toast `queue.countdown_cancelled`. Plus de 120 s seul : toast `queue.long_wait` (le CdCF propose le FFA, absent de l'Alpha, voir PO-04). AttenteArene : bannière `queue.arena_wait`. |

### 3.8 E-08 Arène : chargement, préparation et annonces de round

Tous dans `UB_OverlayGui`, centrés.

| Nom | Déclencheur | AP | Pos | Taille | Durée | Texte |
|---|---|---|---|---|---|---|
| ArenaLoading | téléportation demandée, avant `Prep` | (0.5, 0.5) | (0.5, 0.5) | (0.4, 0.1) | jusqu'à `Prep` | spinner + `match.loading_arena` |
| PrepCount | `MatchEvent Prep` | (0.5, 0.5) | (0.5, 0.40) | (0.22, 0.22) YY | 3 s | « 3 », « 2 », « 1 » puis `match.fight` (0,6 s) |
| RoundBanner | `MatchEvent RoundEnd` | (0.5, 0.5) | (0.5, 0.30) | (0.7, 0.12) | 2 s | `match.round_winner`, `match.round_draw` ou `match.time_up` puis gagnant |
| ForfeitBanner | adversaire parti | (0.5, 0.5) | (0.5, 0.30) | (0.7, 0.10) | 2 s | `match.opponent_left` |

Pendant `Prep`, `UB_TouchGui` reste visible mais à opacité 0,5 et sans effet (CA-PVP-003-2). Le bouton Reset de Roblox est désactivé en match : `StarterGui:SetCore("ResetButtonCallback", false)` à l'entrée en match, `true` à la sortie (RG-PVP-15).

| État | Affichage |
|---|---|
| Chargement | `ArenaLoading`. Au-delà de 5 s (RG-PVP-08) le match commence côté serveur ; le client garde le spinner jusqu'à l'apparition. |
| Vide | Sans objet. |
| Erreur | Retiré après 15 s (RG-PVP-08) : le serveur renvoie au hub, toast `common.error_generic`. |

### 3.9 E-09 HUD de combat PC (MQ-03, FON-NAV-008)

Visible quand `UB_Context` vaut `"Match"`, `"Pit"` ou `"Training"`. Masqué pendant les cinématiques et E-12/E-13.

```
+-----------------------------------------------------------------------------+
|                         [ 1 – 0 · 01:12 ]                  A ⚔ B            |
|  [⚙]                    (ROUND 2)                          C ⚔ D            |
|                                                                             |
|                                                                   12 COUPS  |
|                                                                             |
|                                                                             |
|                  [=========== ÉVEIL (G) ===========]                         |
|                  [############ PV 72/100 ####------]  [R][1][2][3][4][E·•••]|
|                  [====== garde ======]                                      |
+-----------------------------------------------------------------------------+

Variante écran étroit (règle ci-dessous) : Vitals en bas à gauche.
+--------------------------------------------------------------+
| [⚙]                 [ 1 – 0 · 01:12 ]               A ⚔ B    |
|                                                              |
| [== ÉVEIL (G) ==]                                            |
| [### PV 72/100 ##---]               [R][1][2][3][4][E·•••]   |
| [== garde ==]                                                |
+--------------------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / comportement |
|---|---|---|---|---|---|---|---|
| Vitals | Frame | UB_HudGui | (0.5, 1) large ; (0, 1) étroit | (0.5, 0.97) large ; (0.02, 0.97) étroit | (0.30, 0.12) large ; (0.40, 0.12) étroit | 2 | max 600×140 px ; variante choisie par la règle « écran étroit » ci-dessous |
| AwakeningBar | Frame + Fill | Vitals | (0.5, 0) | (0.5, 0) | (0.9, 0.20) | 3 | violet ; `Fill.Size.X = UB_Awakening/100` (tween 0,2 s) |
| AwakeningKey | TextLabel | AwakeningBar | (0.5, 0.5) | (0.5, 0.5) | (0.2, 1.6) | 4 | « G » (`hud.ultimate_ready` à côté quand pleine) ; visible à 100 seulement ; lueur `UB_UI_Glow_Ultimate` pulsée (tween en boucle **démarré** à 100, **arrêté** sous 100) |
| HealthBar | Frame | Vitals | (0.5, 0) | (0.5, 0.28) | (1, 0.42) | 3 | fond sombre |
| HealthTrail | Frame | HealthBar | (0, 0) | (0, 0) | (hpPrev, 1) | 4 | gris ; rattrape `HealthFill` en 0,5 s après la perte |
| HealthFill | Frame | HealthBar | (0, 0) | (0, 0) | (hp, 1) | 5 | vert, rouge < 30 % ; mis à jour immédiatement |
| HealthText | TextLabel | HealthBar | (0.5, 0.5) | (0.5, 0.5) | (0.5, 0.8) | 6 | « 72 / 100 » |
| GuardBar | Frame + Fill | Vitals | (0.5, 0) | (0.5, 0.78) | (0.7, 0.16) | 3 | bleu ; visible si `UB_State = "Blocking"` ou `UB_Guard < 100` ; < 25 : clignote orange (tween en boucle) |
| AbilityBar | Frame | UB_HudGui | (1, 1) | (0.98, 0.97) | (0.62, 0.09) YY | 2 | `UISizeConstraint` min 328×48, max 400×60 px ; `UIListLayout` horizontal, `Padding UDim.new(0, 8)`, `HorizontalAlignment = Right` |
| Slot (×6) | ImageButton | AbilityBar | | | (1, 1) + `UIAspectRatioConstraint 1`, `DominantAxis = Height` | 3 | carré de la hauteur de la barre (48 à 60 px) ; 6 × 60 + 5 × 8 = 400 px au maximum ; ordre : Heavy, Ability1, Ability2, Ability3, Ability4, Dash |
| Slot.Icon | ImageLabel | Slot | (0.5, 0.5) | (0.5, 0.5) | (0.82, 0.82) | 4 | `UB_Icon_<Fighter>_<Slot>` ou `UB_Icon_Action_Heavy` / `_Dash` |
| Slot.Sweep | Frame (2 moitiés) | Slot | (0.5, 0.5) | (0.5, 0.5) | (1, 1) | 5 | balayage circulaire (§3.9.1) |
| Slot.Timer | TextLabel | Slot | (0.5, 0.5) | (0.5, 0.5) | (0.7, 0.5) | 6 | secondes restantes (§3.9.1) |
| Slot.Key | TextLabel | Slot | (1, 1) | (1, 1) | (0.38, 0.38) | 6 | `[R]`, `[1]`, `[2]`, `[3]`, `[4]`, `[E]` ou `[Q]` selon `settings.dashKey` |
| Dash.Pips | Frame | Slot Dash | (0.5, 0) | (0.5, -0.22) | (1, 0.2) | 6 | 3 points : offensif, défensif, latéral (`UB_Icon_Dash_*`), chacun plein si prêt, vide si en recharge |
| RoundInfo | TextLabel | UB_HudGui | (0.5, 0) | (0.5, 0.02) | (0.20, 0.06) ; min hauteur 32 | 2 | « 1 – 0 · 01:12 » (Match seulement) ; ligne 2 `match.round` |
| KillFeed | Frame | UB_HudGui | (1, 0) | (0.98, 0.02) | (0.22, 0.16) | 2 | 4 lignes max, 5 s chacune, `UIListLayout` |
| ComboCounter | TextLabel | UB_HudGui | (1, 0.5) | (0.96, 0.45) | (0.12, 0.08) | 3 | `hud.combo` à partir de 3 coups (`HitConfirmed` du joueur), remise à 0 après 1,5 s sans coup `[EQ]` (PO-06) ; masqué en Training (le panneau E-11 le montre) |
| SettingsButton | ImageButton | UB_HudGui | (0, 0) | (0.01, 0.02) | (0.07, 0.07) YY | 3 | `UB_Icon_Menu_Settings` ; min 44×44 ; ouvre E-05 |
| PerfLabel | TextLabel | UB_HudGui | (0, 0) | (0.07, 0.025) | (0.12, 0.04) | 3 | `hud.perf` si `settings.show_perf` ; rafraîchi 1 fois par seconde (`task.delay` en chaîne, arrêté si l'option est coupée) |
| StatusFlash | TextLabel | UB_HudGui | (0.5, 0.5) | (0.5, 0.62) | (0.3, 0.06) | 4 | `hud.guard_broken`, `hud.parry` (0,8 s) |

Barres de PV des adversaires : `BillboardGui` sur la tête (`StudsOffset (0, 3, 0)`, `Size UDim2.fromScale(4, 0.5)`, `MaxDistance 60`), nom + barre, abonnées au `HealthChanged` de l'adversaire. Nombres de dégâts : `BillboardGui` éphémère sur la cible à chaque `HitConfirmed` (montée 1,5 stud, fondu 0,6 s), seulement si `settings.show_damage`.

Ultime sur PC : pas d'emplacement dans `AbilityBar` ; la jauge d'Éveil affiche « G » quand elle est pleine (FON-NAV-008).

**Règle « écran étroit »** : à chaque changement de `AbilityBar.AbsoluteSize` ou de `Camera.ViewportSize` (signal, pas de boucle), le contrôleur calcule `bordGauche = AbilityBar.AbsolutePosition.X`. Si `bordGauche < 0,65 × largeur + 16 px` (la barre toucherait `Vitals` centré), il passe `Vitals` en variante étroite (bas gauche). Sinon, variante large (bas centre, conforme à FON-NAV-008).

| Écran PC | Barre (px) | Bord gauche de la barre | Variante | Vitals (x) | Écart |
|---|---|---|---|---|---|
| 1920×1080 | 400 | 0,77 (1 482 px) | large | 0,35 à 0,65 | 233 px |
| 1366×768 | 400 | 0,69 (939 px) | large | 0,35 à 0,65 | 51 px |
| 1280×720 | 400 | 0,67 (854 px) | large | 0,35 à 0,65 | 22 px |
| 1280×1024 | 400 | 0,67 (854 px) | large (seuil 848 px) | 0,35 à 0,65 | 22 px |
| 1024×576 (fenêtre) | 357 | 0,63 (646 px) | étroite (seuil 682 px) | 0,02 à 0,42 | 216 px |
| 1024×768 | 400 | 0,59 (604 px) | étroite | 0,02 à 0,42 | 173 px |

En variante étroite, `Vitals` (y 0,85 à 0,97) reste sous le bandeau du hub (y ≤ 0,81) quand celui-ci est visible.

**Cohabitation avec le hub** (`UB_Context` = `"Training"` ou `"Pit"`, où `UB_HubGui` reste visible) : `SettingsButton` du HUD est masqué (le bandeau a déjà Paramètres) et `KillFeed` descend à `Pos (0.98, 0.12)` sous l'en-tête du hub. Le bandeau PC (x ≤ 0,17, y 0,19 à 0,81) ne croise ni `Vitals` ni `AbilityBar`.

#### 3.9.1 Cooldowns : affichage

- Balayage circulaire : deux moitiés `UB_UI_Cooldown_HalfMask` (demi-disque sombre, transparence 0,45), chacune avec un `UIGradient` dont `Rotation` passe de 0 à 180° ; la première moitié couvre 0 à 50 %, la seconde 50 à 100 %. C'est la méthode courante sous Roblox, sans image par angle.
- Texte : `ceil(restant)` au-dessus de 1 s, une décimale en dessous (« 0.4 » EN, « 0,4 » FR) ; vide à 0.
- À la fin : flash blanc de 0,15 s sur l'icône (retour « prêt »).
- Refus serveur (`CombatEvent Rejected`) : le client annule son retour local (RG-GEN-02) et affiche le cooldown réel déjà porté par l'attribut.
- Dash : l'icône principale est grisée si les trois types sont en recharge **ou** pendant `UB_DashLockEnd` (verrou global 0,4 s). Le balayage du slot montre le type qui sera prêt **le plus tôt**. Les trois points montrent chaque type. En l'air, si `UB_AirDashUsed = true`, l'icône porte un petit marqueur « sol ».

| État | Affichage |
|---|---|
| Chargement | Personnage pas encore chargé : HUD masqué jusqu'à `CharacterAdded` + attributs initiaux lus une fois. Valeur manquante : barre pleine et « — ». |
| Vide | Fil des KO vide : cadre invisible. Capacité absente de la config d'un combattant (cas d'erreur de config, chaque combattant V1 en a 4) : le slot est retiré (la barre se resserre, `UIListLayout`) et l'absence est journalisée. |
| Erreur | Icône absente du manifeste : placeholder `UB_Icon_Placeholder` (règle 5.2-4 du plan). Attribut de cooldown absent : slot considéré prêt. |

### 3.10 E-10 HUD de combat mobile et contrôles tactiles (MQ-04, FON-NAV-008, FON-NAV-010)

Le HUD mobile reprend E-09 avec une autre disposition, pour ne jamais recouvrir les boutons (CA-NAV-008-2). `UB_TouchGui` est actif quand le profil est `Touch`.

```
Mobile paysage 800×360 (logique)
+--------------------------------------------------------------------------------+
| [PV 72/100 ===========---]      [1 – 0 · 01:12]                       [⚙]      |
| [Éveil ============]            12 COUPS                               A ⚔ B   |
| [garde ======]                                                         C ⚔ D   |
|                              (toasts)                                          |
|                                                  [Dash]  [Saut]  [Cap.4] [ULT]  |
|                                                [Cible] [Garde] [Cap.2] [Cap.3]  |
|   ( joystick dynamique                                                         |
|     zone gauche )                             [Course] [Lourd] [Cap.1](ATTAQUE)|
+--------------------------------------------------------------------------------+

Bloc tactile seul (unités : côté S ; 1,30 S de large, 1 S de haut)
x:   0.16  0.24 0.30  0.44 0.52 0.58  0.72 0.80 0.86  1.08 1.14
y 0.14-0.22 :      [Dash]         [Saut]          [Cap.4]    [ULT]
y 0.42-0.50 :  [Cible]     [Garde]         [Cap.2]     [Cap.3]
y 0.78      : [Course]  [Lourd]       [Cap.1]         ( ATTAQUE )
```

**Disposition du HUD sur mobile** (`UB_HudGui`, profil `Touch`) :

| Nom | AP | Pos | Taille | Remarque |
|---|---|---|---|---|
| Vitals | (0, 0) | (0.02, 0.02) | (0.34, 0.20) | mêmes enfants que PC, ordre vertical : PV, Éveil, garde |
| RoundInfo | (0.5, 0) | (0.5, 0.02) | (0.24, 0.08) | |
| ComboCounter | (0.5, 0) | (0.5, 0.11) | (0.16, 0.07) | déplacé au centre haut (le centre droit est au bloc tactile) |
| SettingsButton | (1, 0) | (0.98, 0.02) | (0.12, 0.12) YY ; min 44×44 | |
| KillFeed | (1, 0) | (0.98, 0.16) | (0.26, 0.12) | 3 lignes max |
| AbilityBar | — | — | — | masquée : les boutons tactiles portent les cooldowns |

Cohabitation avec le hub (Training, Fosse) : la rangée du bandeau occupe le haut gauche (y 0,02 à 0,15), donc `Vitals` descend à `Pos (0.02, 0.17)` (fin à y 0,37, côté gauche, au-dessus de la zone du joystick) ; `SettingsButton` du HUD est masqué (l'en-tête du hub occupe le haut droit jusqu'à y 0,13) ; `KillFeed` reste à y 0,16.

Limite basse des éléments du côté droit : y ≤ 0,28 (KillFeed finit à 0,28). Le cadre du bloc tactile commence à y ≥ 0,30 (ci-dessous). Les toasts (§1.8) occupent x 0,25 à 0,75 et y 0,17 à 0,35 : ils croisent le **cadre** du bloc (x ≥ 0,595) mais aucun **bouton** (le haut du bouton le plus haut dans cette bande, Saut, est à y 0,356 sur 800×360 et 0,363 sur 844×390). Ils sont en plus non cliquables. PO-07 reste une vérification en test.

**Bloc tactile** `UB_TouchGui.Cluster` (12 boutons : Attaque, 4 capacités, Ultime, Lourd, Garde, Dash, Saut, Cible, Course) :

| Propriété | Valeur |
|---|---|
| Classe | Frame transparent |
| `AnchorPoint` | (1, 1) |
| `Position` | `UDim2.fromScale(0.985, 0.97)` |
| `Size` | `UDim2.fromScale(0.858, 0.66)`, `SizeConstraint = RelativeYY` (66 % de la hauteur, largeur 1,30 × la hauteur du bloc) |
| `UIAspectRatioConstraint` | `AspectRatio = 1.3` |
| `UISizeConstraint` | Min 312×240, Max 442×340 |

On note S la **hauteur** du bloc. Les positions sont données en unités de S : `Position = UDim2.fromScale(x / 1.30, y)` et `Size = UDim2.fromScale(d / 1.30, d)` dans le bloc, avec `UIAspectRatioConstraint 1` sur chaque bouton. `AnchorPoint (0.5, 0.5)` pour tous ; boutons ronds (`UICorner` 0.5). Disposition en 3 rangées ; la colonne de droite (Attaque, Capacité 3, Ultime) suit la règle du CdCF : Ultime au-dessus d'Attaque, capacités en arc autour d'Attaque.

| Bouton | Clé | Centre (x, y) en S | Diamètre d en S | Px au min (S = 240) | Action |
|---|---|---|---|---|---|
| Attack | `touch.attack` | (1.08, 0.78) | 0.34 | 81,6 ≥ 80 | M1 (appui ; maintien : PO-09, en configuration) |
| Ability1 | `hud.slot.ability1` | (0.72, 0.78) | 0.24 | 57,6 ≥ 56 | Capacité 1 (visée assistée RG-NAV-10) |
| Ability2 | `hud.slot.ability2` | (0.80, 0.50) | 0.24 | 57,6 | Capacité 2 |
| Ability3 | `hud.slot.ability3` | (1.08, 0.42) | 0.24 | 57,6 | Capacité 3 |
| Ability4 | `hud.slot.ability4` | (0.86, 0.20) | 0.24 | 57,6 | Capacité 4 |
| Ultimate | `touch.ultimate` | (1.14, 0.14) | 0.24 | 57,6 | emplacement réservé ; visible seulement si `UB_Awakening = 100` (apparition : `UIScale` 0 → 1 en 0,2 s + lueur) |
| Heavy | `touch.heavy` | (0.44, 0.78) | 0.24 | 57,6 | Attaque lourde |
| Guard | `touch.guard` | (0.52, 0.50) | 0.24 | 57,6 | **maintien** (RG-NAV-11) |
| Jump | `touch.jump` | (0.58, 0.20) | 0.24 | 57,6 | Saut |
| Dash | `touch.dash` | (0.30, 0.22) | 0.24 | 57,6 | Dash (+ 3 points de type) |
| Target | `touch.target` | (0.24, 0.50) | 0.24 | 57,6 | Verrouillage ; appui long 0,4 s = cible suivante |
| Run | `touch.run` | (0.16, 0.78) | 0.24 | 57,6 | **bascule** (RG-NAV-11), état actif = contour accent |

Exemple pour AG-04 : Ability2 → `Position = UDim2.fromScale(0.80 / 1.30, 0.50)` = `(0.615, 0.50)`, `Size = UDim2.fromScale(0.24 / 1.30, 0.24)` = `(0.185, 0.24)`.

Chaque bouton : `ImageButton` (fond `UB_UI_TouchButton_Base`), icône centrée à 0,6 de la taille, `Sweep` et `Timer` comme §3.9.1 pour Heavy, Ability1–4 et Dash. Pas de libellé de touche ; le nom (clé ci-dessus) sert d'info-bulle au premier appui long et d'`AccessibleName` si disponible. Opacité : `ImageTransparency = 1 - settings.touchOpacity`. Les capacités sont groupées à droite, près d'Attaque ; les actions de mouvement et de défense (Course, Cible, Dash, Garde, Lourd, Saut) sont à gauche du bloc, plus près du centre de l'écran.

**Vérification des distances** (centres, en S ; il faut ≥ 0,24 + 0,03 = 0,27 entre deux boutons de 0,24, et ≥ 0,29 + 0,03 = 0,32 avec Attaque) :

| Paire | Distance | Paire | Distance |
|---|---|---|---|
| Attaque–Ability1 | 0,36 | Heavy–Ability1 | 0,28 |
| Attaque–Ability2 | 0,40 | Heavy–Guard | 0,29 |
| Attaque–Ability3 | 0,36 | Heavy–Target | 0,34 |
| Ability1–Ability2 | 0,29 | Guard–Ability1 | 0,34 |
| Ability2–Ability3 | 0,29 | Guard–Ability2 | 0,28 |
| Ability2–Ability4 | 0,31 | Guard–Jump | 0,31 |
| Ability3–Ability4 | 0,31 | Guard–Target | 0,28 |
| Ability3–Ultimate | 0,29 | Guard–Dash | 0,36 |
| Ability4–Ultimate | 0,29 | Jump–Dash | 0,28 |
| Ability4–Jump | 0,28 | Jump–Ability2 | 0,37 |
| Run–Heavy | 0,28 | Dash–Target | 0,29 |
| Run–Target | 0,29 | | |

Toutes les autres paires sont plus éloignées. Distance minimale 0,28 → écart minimal entre bords 0,04 × S, soit 9,6 px au minimum (S = 240) ≥ 8. Tous les boutons tiennent dans le bloc : x de 0,04 (Course) à 1,26 (Ultime), y de 0,02 (Ultime) à 0,95 (Attaque).

**Vérification par écran** :

| Écran logique | S × largeur du bloc | Bouton / Attaque | Écart min | Bord gauche du bloc | Haut du bloc | Haut du premier bouton |
|---|---|---|---|---|---|---|
| 800×360 | 240 × 312 (min) | 57,6 / 81,6 px | 9,6 px | x = 788 − 312 = 476 px (0,595) | y = 349 − 240 = 109 px (0,30) | 0,32 (Ultime, x 0,94) |
| 844×390 | 257 × 335 | 61,8 / 87,5 | 10,3 | 0,59 | 0,31 | 0,32 |
| 1024×768 (tablette) | 340 × 442 (max) | 81,6 / 115,6 | 13,6 | 0,55 | 0,53 | 0,54 |

Le bloc reste à droite de x 0,55 : le joystick dynamique à gauche n'est jamais recouvert, et la caméra se glisse sur la zone libre entre les deux. Le HUD mobile reste à gauche (`Vitals` x ≤ 0,36) ou au-dessus (y ≤ 0,28).

**Mise en place Roblox** :

- `StarterPlayer.DevTouchMovementMode = DynamicThumbstick` (joystick dynamique à gauche).
- Le bouton de saut par défaut de Roblox est masqué : `PlayerGui:WaitForChild("TouchGui").TouchControlFrame.JumpButton.Visible = false`, refait à chaque `CharacterAdded`. Notre bouton Jump met `Humanoid.Jump = true`. Ce chemin d'instance n'est pas une API garantie : AG-04 prévoit un repli (garder le bouton Roblox et décaler notre Jump) si l'instance n'existe pas. Voir PO-08.
- Actions liées via `ContextActionService:BindAction` avec les mêmes noms que les touches PC, pour que la priorité RG-CTL-04 s'applique pareil.
- Masquage (RG-NAV-12) : `UB_TouchGui.Enabled = false` quand un menu est ouvert, en cinématique (`UB_State = "Cinematic"`), en E-12 et E-13.

| État | Affichage |
|---|---|
| Chargement | Avant `CharacterAdded` : `UB_TouchGui` désactivé. |
| Vide | Capacité absente de la config (erreur de config) : son bouton est masqué, les autres ne bougent pas. Ultime : emplacement vide tant que la jauge n'est pas pleine. Hub en zone interdite : boutons actifs (les animations sont jouables, RG-HUB-01). |
| Erreur | Refus serveur : le bouton vibre légèrement (décalage de 2 px, 0,1 s) et montre le cooldown réel. |

### 3.11 E-11 HUD Training (MQ-14, FON-HUB-002)

HUD E-09 / E-10 sans `RoundInfo` ni `KillFeed`, plus le panneau Training.

| Nom | Classe | Parent | AP | Pos (PC) | Taille (PC) | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| TrainingPanel | Frame | UB_HudGui | (1, 0.5) | (0.98, 0.42) | (0.20, 0.36) | 3 | `training.title` ; min 220×240 |
| Toggle (×3) | TextButton | TrainingPanel | | liste | (1, 0.16) ; min hauteur 44 | 4 | `training.instant_cd`, `training.full_awakening`, `training.show_hitboxes` + `common.on/off` |
| Counters | TextLabel ×2 | TrainingPanel | | liste | (1, 0.12) | 4 | `training.combo`, `training.damage` |
| Note | TextLabel | TrainingPanel | | liste | (1, 0.10) | 4 | `training.reset_note` + `training.no_rewards`, secondaire |

Sur mobile, le panneau ne tient pas à côté du bloc tactile : il est replié derrière un bouton `TrainingToggle` (`AP (1, 0)`, `Pos (0.98, 0.16)` à la place du fil des KO, taille 0,12 YY, min 44×44, `UB_Icon_Menu_Training`). Ouvert, il s'affiche comme un menu centré (`Pos (0.5, 0.5)`, `Taille (0.5, 0.7)`) et masque le bloc tactile (RG-NAV-12) tant qu'il est ouvert.

Chaque bouton envoie `SetTrainingOption` ; état « en cours » puis valeur confirmée (RG-NAV-04). À la sortie de la zone, le serveur remet les options à « non » et l'UI suit (CA-HUB-002-3).

Mannequins : `BillboardGui` (`Size UDim2.fromScale(4, 1.2)`, `MaxDistance 60`) avec `training.dummy.*` et `training.dummy.damage` (dégâts cumulés, remis à 0 après 5 s sans coup).

| État | Affichage |
|---|---|
| Chargement | Interrupteurs désactivés tant que l'état initial n'est pas reçu. |
| Vide | Compteurs à 0. |
| Erreur | Refus ou délai : interrupteur revenu à sa valeur, toast `common.request_timeout`. |

### 3.12 E-12 Cérémonie MVP (MQ-10, FON-MVP-002, MVP simple A-06)

Le HUD et `UB_TouchGui` sont masqués. Caméra pilotée par le client (travelling 1 s vers le podium, `TweenService` sur `Camera.CFrame` en `Scriptable`), départ à `MvpStart.startAt` (horloge serveur, RG-MVP-07).

```
+--------------------------------------------------------------+
|##############################################################|  bande noire
|                                                              |
|                     (MVP sur le podium)                      |
|                                                              |
|          [ MVP — PlayerName — Rubber Brawler ]               |
|##############################################[ Passer ]######|  bande noire
+--------------------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| LetterboxTop | Frame | UB_EndGui | (0, 0) | (0, 0) | (1, 0.10) | 1 | noir ; entre par tween 0,3 s |
| LetterboxBottom | Frame | UB_EndGui | (0, 1) | (0, 1) | (1, 0.12) | 1 | noir |
| MvpBanner | Frame | SafeArea | (0.5, 1) | (0.5, 0.86) | (0.6, 0.10) | 2 | `UB_UI_Banner_Mvp` + `UB_Icon_Status_Crown` + `mvp.banner` |
| SkipButton | TextButton | SafeArea | (1, 1) | (0.97, 0.97) | (0.14, 0.08) | 3 | `mvp.skip` ; min 120×44 ; visible après 2 s |

**Focus** : SkipButton dès qu'il apparaît. `Passer` envoie `SkipMvp()` et passe à E-13 **pour ce joueur seulement** (CA-MVP-002-2).

| État | Affichage |
|---|---|
| Chargement | `MvpStart` reçu mais personnage MVP pas encore placé : bandeau affiché, caméra fixe sur le podium. |
| Vide | Pas de MVP (match nul) : cérémonie sautée, E-13 direct. |
| Erreur | MVP déconnecté (A2) : E-13 direct. Durée maximale 8 s (RG-MVP-06) : passage forcé à E-13 à `startAt + duration`. |

### 3.13 E-13 Écran de fin de partie (MQ-11, FON-NAV-009)

Plein écran dans `UB_EndGui`. Déroulé : bandeau de résultat 1,5 s, puis tableau, puis gains ; `ReturnButton` visible tout de suite ; retour automatique à 10 s (CA-NAV-009-2).

```
+---------------------------------------------------------------------------+
|                               VICTOIRE                                    |
+---------------------------------------------------------------------------+
| Joueur        Combattant      KO  Assist.  Dégâts  Bloqués  Score MVP     |
| [♛] Toi       Rubber Brawler   2     0       96      18       —          |
|     Rival     Void Sorcerer    1     0       71      30       —          |
|   En 1v1, le MVP est le vainqueur.                                        |
+---------------------------------------------------------------------------+
| Gains : +100 XP  [=======>---]  +20 Éclats                                |
|                                      [ Retour au hub ]  Retour dans 7 s   |
+---------------------------------------------------------------------------+
```

| Nom | Classe | Parent | AP | Pos | Taille | Z | Contraintes / texte |
|---|---|---|---|---|---|---|---|
| Dim | Frame | UB_EndGui | (0, 0) | (0, 0) | (1, 1) | 1 | fond plein écran |
| ResultBanner | TextLabel | SafeArea | (0.5, 0) | (0.5, 0.04) | (0.7, 0.14) | 3 | `end.victory`, `end.defeat`, `end.draw`, `end.forfeit_win`, `end.forfeit_loss` ; MaxTextSize 72 ; entrée en échelle 1,3 → 1 |
| ScoreTable | Frame | SafeArea | (0.5, 0) | (0.5, 0.21) | (0.90, 0.44) | 2 | en-tête + lignes, `UIListLayout` |
| HeaderRow | Frame | ScoreTable | | | (1, 0.16) | 3 | colonnes `end.col.*`, largeurs : 0,22 / 0,22 / 0,08 / 0,10 / 0,12 / 0,12 / 0,14 |
| PlayerRow (×n) | Frame | ScoreTable | | | (1, 0.20) ; min hauteur 32 | 3 | ligne du joueur local en accent ; MVP : `UB_Icon_Status_Crown` + `end.mvp_tag` |
| MvpDetail | TextLabel / TextButton | ScoreTable | | | (1, 0.14) | 3 | 1v1 : `end.mvp_rule_1v1`. Autres modes (vague B) : bouton `end.mvp_detail` qui affiche `end.mvp_formula` avec les poids reçus dans `Results.mvpWeights` (jamais en dur, RG-MVP-05) |
| Rewards | Frame | SafeArea | (0.5, 0) | (0.5, 0.68) | (0.90, 0.14) | 2 | `end.rewards`, `end.xp` + barre, `end.shards`, `end.level_up` animé ; masqué si `UI.ShowProgression = false` (PO-03) |
| RewardNote | TextLabel | Rewards | (0, 1) | (0, 1) | (1, 0.3) | 3 | `end.no_rewards_short`, `end.rewards_halved` ou `end.rewards_forfeit` selon `Results.rewards.reason` |
| ReturnButton | TextButton | SafeArea | (1, 1) | (0.95, 0.96) | (0.24, 0.10) | 3 | `end.return` ; accent ; min 180×52 |
| AutoReturn | TextLabel | SafeArea | (1, 1) | (0.95, 0.85) | (0.24, 0.04) | 3 | `end.auto_return` (décompte 10 s) |

Sur mobile, les colonnes Assist. et Bloqués passent sous le nom (ligne sur 2 niveaux) si la largeur du tableau est inférieure à 640 px ; aucune police sous 14 px.

**Focus** : ReturnButton (défaut), puis MvpDetail.

| État | Affichage |
|---|---|
| Chargement | `Results` pas encore reçu : bandeau affiché si connu (`RoundEnd`), sinon spinner `end.results_loading` ; lignes squelettes. |
| Vide | Aucune récompense : `end.no_rewards_short` (RG-PVP-02). |
| Erreur | `Results` absent après 5 s : `end.results_error`, `ReturnButton` actif, retour automatique conservé. |

---

## 4. Ordre de priorité d'affichage (rappel pour l'intégration)

Du plus haut au plus bas : expulsion Roblox (natif) > `UB_LoadingGui` > `UB_ModalGui` > `UB_ToastGui` > `UB_EndGui` > `UB_OverlayGui` > `UB_MenuGui` > `UB_HubGui` > `UB_TouchGui` > `UB_HudGui`. Un seul plein écran de `UB_MenuGui` à la fois.

## 5. Vérifications proposées à AG-09

| # | Vérification | Méthode |
|---|---|---|
| V-1 | Chaque exigence de la fiche a un écran | Table §0 |
| V-2 | Chaque écran a ses états chargement, vide et erreur | Tables « État » de §3.1 à §3.13 |
| V-3 | Boutons tactiles ≥ 56 px (Attaque ≥ 80), boutons de menu ≥ 44 px, dans la zone sûre | Tables §1.4, §3.3, §3.10 (vérification par écran) ; en Studio : émulateur d'appareil 800×360 et 1024×768 |
| V-4 | Textes EN et FR | Toutes les clés citées existent dans `strings.md` |
| V-5 | Aucun élément du HUD ne recouvre le bloc tactile | §3.10 : côté droit, HUD mobile y ≤ 0,28 et bloc y ≥ 0,30 ; côté gauche, `Vitals` x ≤ 0,36 et bloc x ≥ 0,55 |
| V-6 | HUD sans scrutation en boucle | §1.9 : attributs et RemoteEvent ; `RenderStepped` limité aux cooldowns et décomptes actifs |
| V-7 | Barre PC à 6 emplacements sans recouvrement de `Vitals` | §3.9, table « écran étroit » ; en Studio : fenêtres 1920×1080, 1280×1024, 1024×576 |

## 6. Points ouverts

| ID | Point | Décision / proposition | Statut |
|---|---|---|---|
| PO-01 | Nombre de capacités : 4 + 1 ultime (CdCF 10.6). | HUD PC à 6 emplacements (§3.9), bloc tactile de 12 boutons en 3 rangées (§3.10). | Tranché par AG-00 (r2) |
| PO-02 | Pass Supporter à l'Alpha. | Titre + aura seulement (A-04). | Accepté par AG-00 |
| PO-03 | XP et Éclats en vague B. | Drapeau `UI.ShowProgression = false` à l'Alpha ; en-tête et gains masqués. | Accepté par AG-00 |
| PO-04 | `queue.long_wait` sans FFA. | « la Fosse ou l'entraînement ». | Accepté par AG-00 |
| PO-05 | E à la fois touche de dash (D-13) et touche des bornes (`ProximityPrompt`). | Priorité au prompt près d'une borne. | Confié à AG-04 (implémentation) |
| PO-06 | Remise à zéro du compteur de combo. | 1,5 s, valeur `[EQ]` en configuration. | Proposition conservée (AG-00) |
| PO-07 | Toasts proches du cadre du bloc tactile. | Aucun bouton recouvert (§3.10) ; toasts non cliquables ; largeur réductible à 0,4 sur mobile via la configuration si gênant. | Proposition conservée, à vérifier en test |
| PO-08 | Masquage du bouton de saut Roblox par une instance interne. | Repli prévu (§3.10). | Confié à AG-04 (implémentation) |
| PO-09 | Maintien du bouton Attaque mobile. | Comportement réglé en configuration (`Touch.AttackHoldRepeats`, défaut `true`) ; T-006 peut le changer. | Proposition conservée (AG-00) |
