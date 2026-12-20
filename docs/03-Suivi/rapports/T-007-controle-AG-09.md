# T-007 — Rapport de contrôle indépendant AG-09

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-007 « UX/UI de l'Alpha : parcours, HUD, menus, mobile » (`docs/03-Suivi/taches/T-007.md`) |
| Livrable contrôlé | `docs/06-UX/alpha-ux.md` (r2, 857 lignes), `docs/06-UX/strings.md`, `docs/06-UX/assets-ui.md` (AG-08, contributeur AG-02, 15/12/2026) |
| Exigences | FON-NAV-001, 002, 003, 006, 008, 009, 010 ; FON-SHP-003 (réduit, A-04) ; CA-NAV-002-2, CA-NAV-008-2, CA-NAV-010-2 ; RG-NAV-01 à 12 ; D-01, D-13 ; CdCF 10.6 (4 capacités + 1 ultime) |
| Contrôleur | AG-09 (n'a pas participé à la rédaction du livrable) |
| Date du contrôle | 15/12/2026 |
| Références lues | `00-regles-communes.md` ; fiche T-007 (historique : 4 capacités, PO-02/03/04 acceptés) ; CdCF `03-*` (10.0.2, 10.1), `05-*` (10.6, FON-CHR-001/002/003), `09-*` (MQ-01 à MQ-16) |
| Méthode | Trois scripts Python indépendants (`python -I`), écrits par AG-09 à partir des seules données du livrable (centres et diamètres du §3.10 ; formules de taille du §1.3 ; tables `strings.md` et `assets-ui.md`). Les résultats d'AG-08 (tableaux « Vérification ») n'ont pas été recopiés : ils ont été comparés après calcul. Scripts dans le répertoire temporaire de session ; leur logique et leurs sorties sont reprises en section 3 |
| Fichiers modifiés | Ce rapport uniquement (création). Livrables, fiche et CdCF non modifiés |

## 1. Synthèse

| Résultat | Nombre |
|---|---|
| Cas passés | 11 (CT-01 à CT-07, CT-09 à CT-11, CT-13) |
| Cas échoués | 2 (CT-08, CT-12), tous deux mineurs |
| Cas non testés | 3 (CT-14 à CT-16 : rendu Studio, appareil MOB-A, comportement de `ScreenInsets`) |
| Anomalies ouvertes | 0 bloquante, 0 critique, 0 majeure, 6 mineures (AN-01 à AN-06) |

**Verdict proposé à AG-00 : prêt pour validation**, avec 6 anomalies mineures à corriger par AG-08 ou à accepter par écrit. Les 4 critères mesurables de la fiche sont satisfaits sur les preuves ci-dessous. La preuve du critère 3 est documentaire et calculée : elle ne remplace pas l'essai sur appareil (CT-14, non testé).

## 2. Critères mesurables de la fiche T-007

| # | Critère | Résultat | Preuve |
|---|---|---|---|
| 1 | Chaque exigence citée est couverte par un écran | **PASSÉ** | CT-01 : les 8 exigences de la fiche figurent dans la table §0 avec écran et section ; chaque écran cité existe (E-01 à E-13 en §3.1 à §3.13) |
| 2 | Chaque écran a ses états chargement / vide / erreur | **PASSÉ** | CT-02 : 13 écrans sur 13, les trois lignes présentes. Trois lignes « Vide : sans objet » (E-02, E-06, E-08), motivées dans le texte |
| 3 | Boutons tactiles ≥ 44 px (fiche), ≥ 56 px et Attaque ≥ 80 px (CdCF), écart ≥ 8 px, zone sûre | **PASSÉ pour le combat et le hub mobile** ; **écart < 8 px dans deux menus mobiles** (AN-02, mineur) | CT-03 à CT-08 : recalcul sur 800×360, 844×390 et 1024×768 |
| 4 | Textes EN et FR fournis | **PASSÉ** | CT-09 : 142 clés citées présentes en EN et FR, 1 faux positif (`settings.dashKey`, champ de profil) ; 235 entrées sans cellule vide |

## 3. Cas de test et preuves

### 3.1 Plan et résultats

| ID | Objet | Exigence ou critère | Résultat |
|---|---|---|---|
| CT-01 | Couverture des exigences par un écran | Critère 1 ; FON-NAV-001/002/003/006/008/009/010, FON-SHP-003 | PASSÉ |
| CT-02 | États chargement / vide / erreur par écran | Critère 2 | PASSÉ |
| CT-03 | Diamètres des 12 boutons tactiles, par script | CA-NAV-010-2 ; critère 3 | PASSÉ |
| CT-04 | Écart bord à bord des 66 paires, 3 écrans, par script | Critère 3 ; §1.4 (≥ 8 px) | PASSÉ |
| CT-05 | Bloc dans la zone sûre et dans ses propres bornes | Critère 3 ; CA-NAV-002-2 | PASSÉ |
| CT-06 | HUD mobile, KillFeed, Vitals, toasts contre le bloc | CA-NAV-008-2 ; V-5 | PASSÉ |
| CT-07 | Barre PC à 6 emplacements, règle « écran étroit » | FON-NAV-008 ; V-7 | PASSÉ |
| CT-08 | Boutons du hub et des menus mobiles : taille et écart | CA-NAV-002-2 ; §1.4 | **ÉCHOUÉ (mineur)** : AN-01, AN-02 |
| CT-09 | Clés de texte citées présentes en EN et FR | Critère 4 ; D-01 | PASSÉ |
| CT-10 | Cohérence 4 capacités + ultime (HUD PC, mobile, Combattants, attributs, assets, textes) | CdCF 10.6, 10.0.2 ; décision AG-00 r2 | PASSÉ |
| CT-11 | Assets : noms cités / listés, décompte | `assets-ui.md` ; plan §5.2 | PASSÉ (traçabilité : AN-06) |
| CT-12 | Menu Combattants sur 800×360 : disposition du panneau de détail | FON-NAV-003 ; MQ-05 | **ÉCHOUÉ (mineur)** : AN-03 |
| CT-13 | Conformité des maquettes avec le CdCF (10.0.2, NAV-008, NAV-010, MQ-01 à MQ-14) | Critère 1 | PASSÉ |
| CT-14 | Essai sur appareil MOB-A, CA-NAV-010-1, émulateur Studio | CA-NAV-010-1/2 | **NON TESTÉ** (pas de code, pas d'appareil) |
| CT-15 | Rendu réel `UIAspectRatioConstraint` / `RelativeYY` / `UISizeConstraint` | §1.3, §3.10 | **NON TESTÉ** (Studio non disponible, lot sans code) |
| CT-16 | Comportement de `ScreenInsets = DeviceSafeInsets` avec `IgnoreGuiInset = false` | §1.1 | **NON TESTÉ** (API Roblox, non vérifiée ici) : AN-04 |

### 3.2 CT-01 et CT-02 : couverture et états

Table §0 : FON-NAV-001 → E-01 ; 002 → E-03 ; 003 → E-04 ; 006 → E-05 (+ E-02) ; 008 → E-09, E-10, E-11 ; 009 → E-12, E-13 ; 010 → E-10 ; FON-SHP-003 → E-06. Script `states.py` (recherche des lignes `| Chargement |`, `| Vide |`, `| Erreur |` dans chaque section §3.x) :

```
3.1 E-01 : Chargement OK, Vide OK, Erreur OK (deux lignes : « Erreur asset », « Erreur profil »)
3.2 E-02 : OK / OK (sans objet, motivé : 2 options fixes) / OK
3.3 E-03 : OK / OK / OK
3.4 E-04 : OK / OK / OK
3.5 E-05 : OK / OK / OK
3.6 E-06 : OK / OK (sans objet, motivé : une seule offre ; cas « pass non configuré » traité) / OK
3.7 E-07 : OK / OK / OK
3.8 E-08 : OK / OK (sans objet) / OK
3.9 E-09 : OK / OK / OK   3.10 E-10 : OK / OK / OK   3.11 E-11 : OK / OK / OK
3.12 E-12 : OK / OK / OK  3.13 E-13 : OK / OK / OK
```

Jugement : un état « sans objet » motivé est accepté, car le critère demande que l'état soit traité, pas qu'il existe artificiellement. À confirmer par AG-00.

### 3.3 CT-03 à CT-06 : cibles tactiles, recalcul par AG-09

Hypothèses de calcul (lues dans §3.10 et §1.3, pas dans les résultats d'AG-08) : bloc de hauteur S = `clamp(0,66 × H, 240, 340)`, largeur 1,30 × S (min 312, max 442), ancre (1, 1), position (0,985 ; 0,97) ; chaque bouton `centre (x, y) × S`, diamètre `d × S`. Calcul fait deux fois : H complète, puis H diminuée d'une barre haute de 36 px (hypothèse défavorable sur `ScreenInsets`).

| Écran | S (px) | Bloc (px) | Gauche du bloc | Haut du bloc | Bouton mini / Attaque | Écart mini bord à bord | Paires < 8 px |
|---|---|---|---|---|---|---|---|
| 800×360 | 240,0 | 312 × 240 | 476 (0,595) | 109,2 (0,303) | 57,6 / 81,6 | **9,6** | 0 sur 66 |
| 844×390 | 257,4 | 334,6 × 257,4 | 496,7 (0,589) | 120,9 (0,310) | 61,8 / 87,5 | **10,3** | 0 sur 66 |
| 1024×768 | 340,0 | 442 × 340 | 566,6 (0,553) | 405,0 (0,527) | 81,6 / 115,6 | **13,6** | 0 sur 66 |

Avec 36 px de barre haute : 800×360 et 1024×768 inchangés (haut du bloc 110,3 px et 406 px) ; 844×390 passe à S = 240 (bloc 312 × 240, bouton mini 57,6, Attaque 81,6, écart 9,6 px, haut du bloc 139,4 px). Aucun cas ne descend sous 56 / 80 / 8 px.

Les cinq plus petits écarts (identiques sur les trois écrans, en proportion) sont Ability1–Heavy, Ability2–Guard, Heavy–Run, Ability4–Jump, Guard–Target, tous à 0,04 × S. Cela retrouve la valeur annoncée par AG-08 (0,28 de distance minimale). Écart entre Attaque et sa voisine la plus proche (Ability1 / Ability3) : 0,07 × S = 16,8 px sur 800×360.

Bornes : les 12 boutons restent dans le bloc (x de 0,04 à 1,26 × S, y de 0,02 à 0,95 × S) ; bord droit du bloc à 788 px sur 800 (0,985), soit dans la zone sûre. Le rapport Attaque / autres vaut 0,34 / 0,24 = 1,42 (CdCF : 1,4×).

Chevauchements (CT-06), sur les trois écrans, avec et sans barre haute :

| Contrôle | 800×360 | 844×390 | 1024×768 |
|---|---|---|---|
| Bas du KillFeed (0,28 H) sous le haut du bloc | 100,8 < 109,2 : oui | 109,2 < 120,9 : oui | 215 < 405 : oui |
| Bord droit de Vitals (0,36 L) à gauche du bloc | 288 < 476 : oui | 303,8 < 496,7 : oui | 368,6 < 566,6 : oui |
| Boutons dans la bande des toasts (x 0,25–0,75, y 0,17–0,35) | aucun | aucun | aucun |
| Haut du bouton Saut | 128,4 px (0,357) | 141,5 px (0,363) | 432,2 px (0,563) |

Les valeurs 0,356 et 0,363 du §3.10 sont retrouvées. Marge sur la bande des toasts : 2,4 px sur 800×360 (128,4 contre 126), faible mais positive ; les toasts sont non cliquables, et PO-07 reste une vérification en test.

Limite trouvée (AN-05) : en dessous d'une hauteur logique de 348 px, la contrainte minimale S = 240 fait passer le haut du bloc sous le bas du KillFeed (calcul : `0,97 H − 240 ≥ 0,28 H` ⇔ H ≥ 347,8).

### 3.4 CT-07 : HUD PC à 6 emplacements

Calcul : barre = `clamp(0,62 H, 328, 400)` × `clamp(0,09 H, 48, 60)` ; 6 emplacements de la hauteur de la barre + 5 × 8 px ; bord gauche = 0,98 L − largeur ; variante étroite si bord gauche < 0,65 L + 16.

| Écran | Barre (px) | 6 emplacements | Bord gauche | Seuil | Variante | Écart avec Vitals |
|---|---|---|---|---|---|---|
| 1920×1080 | 400 × 60 | 400 (tient) | 1 482 | 1 264 | large | 234 |
| 1366×768 | 400 × 60 | 400 (tient) | 939 | 904 | large | 51 |
| 1280×720 | 400 × 60 | 400 (tient) | 854 | 848 | large | 22 |
| 1280×1024 | 400 × 60 | 400 (tient) | 854 | 848 | large | 22 |
| 1024×576 | 357 × 52 | 351 (tient) | 646 | 682 | étroite | 216 |
| 1024×768 | 400 × 60 | 400 (tient) | 604 | 682 | étroite | 173 |

Identique à la table du §3.9 (écarts à 1 px près : 234 contre 233, 173 conforme). La règle garantit un écart d'au moins 16 px en variante large. Le choix de variante est cohérent sur tous les profils testés.

### 3.5 CT-08 : hub et menus sur mobile (800×360)

| Contrôle | Calcul AG-09 | Résultat |
|---|---|---|
| Bouton du bandeau, 0,13 × H écran | 46,8 px | ≥ 44, mais voir AN-01 |
| Même bouton, `RelativeYY` relatif à la hauteur de son parent `MenuBar` (46,8 px) | 6,1 px, remonté à 44 px par `UISizeConstraint` | 44 px effectifs, pas 47 |
| Largeur de `MenuBar` (0,80 × H en `RelativeYY`) | 288 px | contenu : 6 × 44 + 5 × 8 = 304 px, déborde de 16 px (321 px si 46,8 px) |
| Bouton `SettingsButton` (0,12 × H) | 43,2 px, remonté à 44 par la contrainte | OK |
| `CloseButton` E-04 (0,09 de `Root`) | 29,2 px, remonté à 44 | OK |
| `Tabs` E-05, padding 0,02 de la hauteur de `Tabs` | 5,3 px | **< 8 px** (AN-02) |
| `Grid` E-04, `CellPadding (0,02 ; 0,03)` | 7,8 px horizontal, 8,0 px vertical | **7,8 px < 8 px** (AN-02) |
| Carte du combattant | 121,2 px de large | ≥ 120 (min 120×166) |

Les 44 px minimum sont donc respectés grâce aux `UISizeConstraint`, jamais grâce aux proportions décrites.

### 3.6 CT-09 : clés de texte (script `keys.py`)

Méthode : analyse des tables de `strings.md` (clé, EN, FR) ; extraction de toutes les clés entre accents graves dans `alpha-ux.md` dont l'espace de noms est celui des textes (`common`, `loading`, `dashkey`, `hub`, `fighters`, `fighter`, `settings`, `supporter`, `disc`, `queue`, `match`, `hud`, `touch`, `training`, `mvp`, `end`, `server`) ; vérification de présence ; vérification des jokers (`*`, `<id>`).

```
keys in strings.md: 235   anomalies d'analyse: []
cellules EN/FR vides: []
variables {x} différentes entre EN et FR: []
clés citées (exactes): 143  présentes en EN+FR: 142  absentes: ['settings.dashKey']
jokers: disc.state.* (6), end.col.* (7), settings.tab.* (4), training.dummy.* (6), fighter.<id>.name / .description (29 clés par préfixe)
rubber_brawler : name, nickname, archetype, description, ability1..4 (name, desc), ultimate (name, desc) : complets
void_sorcerer  : idem, complets
hud.slot.heavy / dash / ability1 / ability2 / ability3 / ability4 / ultimate : présents
```

`settings.dashKey` est un champ de profil (`settings.dashKey` dans le slot de touche du §3.9 et `SetDashKey`), pas une clé de texte : faux positif écarté. Aucune clé `ability5` : cohérent avec 4 capacités.

### 3.7 CT-10 : cohérence 4 capacités + 1 ultime

| Zone | Constat | Résultat |
|---|---|---|
| CdCF 10.6 | FON-CHR-001 « 4 capacités (slots 1–4) » ; Rubber Brawler et Void Sorcerer ont 4 colonnes de capacité + un ultime | référence |
| CdCF 10.0.2 | Capacités 1 à 4 sur 1, 2, 3, 4 ; ultime sur G ; mobile : 4 boutons en arc, ultime apparaît quand la jauge est pleine | référence |
| HUD PC (§3.9) | `Slot (×6)` = Heavy, Ability1 à 4, Dash ; touches `[R][1][2][3][4][E/Q]` ; ultime sans emplacement, jauge d'Éveil avec « G » ; 6 × 60 + 5 × 8 = 400 px | PASSÉ |
| HUD mobile (§3.10) | 12 boutons : Attaque, Ability1 à 4, Ultimate, Heavy, Guard, Jump, Dash, Target, Run ; ultime visible à `UB_Awakening = 100` | PASSÉ |
| Menu Combattants (§3.4) | `AbilityList` à 5 lignes (Ability1–4 + Ultimate), `KeyTag` `[1]`–`[4]` et `[G]` | PASSÉ |
| Attributs (§1.9) | `UB_CdEnd_Ability1` à `Ability4`, pas d'`Ability5` ; ultime par `UB_Awakening` | PASSÉ |
| Textes | `hud.slot.ability1–4`, `.ultimate`, `fighter.<id>.ability1–4.name/desc`, `.ultimate.name/desc` pour les deux combattants actifs | PASSÉ |
| Assets | `UB_Icon_RubberBrawler_Ability1–4` + `_Ultimate`, idem `VoidSorcerer` : 10 icônes ; recherche de « 3 capacités » / « Ability5 » dans les trois fichiers : aucune occurrence | PASSÉ (ambiguïté d'écran : AN-06) |
| Historique de la fiche | « Correction AG-00 : 4 capacités (CdCF 10.6) » reprise en r2 du document (l. 14, PO-01 tranché) | PASSÉ |

Aucune trace résiduelle de l'ancien schéma à 3 capacités dans les trois fichiers.

### 3.8 CT-11 : assets (script `assets.py`)

```
assets listés: 56  uniques: 56  P1: 42  P2: 14  sans priorité: []   (conforme à « 56 assets (42 P1, 14 P2) »)
noms UB_Icon_* / UB_UI_* cités dans alpha-ux.md et absents de assets-ui.md: []
```

Les 29 noms listés mais non cités littéralement dans `alpha-ux.md` sont en grande partie couverts par des motifs (`UB_Icon_<Fighter>_<Slot>`, `UB_UI_Portrait_<Id>`, `UB_Icon_Dash_*`). Restent six glyphes sans élément d'écran nommé : voir AN-06.

### 3.9 CT-13 : conformité CdCF

| CdCF | Constat | Résultat |
|---|---|---|
| NAV-008 : PV bas centre, Éveil au-dessus des PV, capacités et dash bas droite, chrono haut centre « 1 – 0 · 01:12 », fil des KO haut droite (4 lignes, 5 s), combo centre droit (≥ 3 coups), dégâts désactivables | Tous présents (§3.9) ; barre PC ajoute Heavy (extension compatible) | PASSÉ |
| NAV-010 : Attaque 1,4×, capacités en arc, Lourd et Garde à gauche, Dash et Saut au-dessus, Ultime au-dessus d'Attaque, joystick dynamique, Garde en maintien, Course en bascule | 0,34 / 0,24 = 1,42 ; ultime en haut à droite, au-dessus de la colonne d'Attaque ; RG-NAV-11 reprise | PASSÉ |
| NAV-003 : grille, détail, 4 capacités + ultime, « Équiper » désactivé en file, message d'attente | §3.4 | PASSÉ |
| NAV-001 : « Passer » à 10 s, « JOUER », 3 s, erreur profil 15 s puis expulsion après 3 essais | §3.1 | PASSÉ |
| NAV-009 : bandeau 1,5 s, tableau, gains, retour 10 s | §3.13 | PASSÉ |
| NAV-006 : 13 paramètres, défauts | Les 13 lignes de FON-NAV-006 présentes avec les défauts du CdCF | PASSÉ |
| MQ-02 : « 5 boutons » | Le bandeau en a 6 (Supporter ajouté pour FON-SHP-003) | OBS-02 |

## 4. Anomalies et observations

| ID | Gravité | Constat | Attendu | Obtenu | Preuve |
|---|---|---|---|---|---|
| AN-01 | mineur | §3.3 (hub mobile) : `MenuBar` et ses boutons en `RelativeYY` sont relatifs à la hauteur de leur parent, pas à celle de l'écran. Le §1.3 point 2 affirme l'inverse pour tous les éléments carrés | Rangée contenue dans `MenuBar`, boutons à ≈ 47 px comme annoncé | `MenuBar` = 288 px de large pour 304 à 321 px de contenu (débord de 16 à 33 px) ; boutons calculés à 6,1 px, donc 44 px par la contrainte minimale, pas 47 | §3.5 ; `geom.py` : `MenuButton ... 6.1`, `MenuBar largeur=.80*H=288.0` |
| AN-02 | mineur | Écarts entre cibles tactiles inférieurs à 8 px dans deux menus mobiles (règle §1.4) | ≥ 8 px entre deux cibles | `Tabs` E-05 : 5,3 px ; `Grid` E-04 : 7,8 px (horizontal), 8,0 px (vertical, au seuil). Calcul avec zone sûre = écran, donc valeurs plus basses avec une barre haute | §3.5 ; `geom.py` |
| AN-03 | mineur | Menu Combattants sur 800×360 : le panneau de détail ne tient pas | Les 5 lignes de capacité lisibles, bouton « Équiper » sans recouvrement | `AbilityList` = 96 px pour 5 lignes de 40 px minimum (200 px) : défilement permanent ; bouton « Équiper » (48 px) recouvre 11 px de la liste (8 px sur 844×390) ; portrait de 74 px recouvre `Meta` de 5 px. À 1024×768 : aucun défaut | script de calcul, `Detail H=266 liste=96 ... chevauchement=11 px` |
| AN-04 | mineur | §1.1 : `UB_TouchGui` déclaré `IgnoreGuiInset = false` et `ScreenInsets = DeviceSafeInsets`. Le §1.2 décrit pourtant `DeviceSafeInsets` comme pouvant descendre sous la barre Roblox, ce qui correspond à `IgnoreGuiInset = true` | Valeurs cohérentes entre elles | Contradiction apparente ; non vérifiée sur l'API (CT-16). Impact calculé nul : avec 36 px de barre, les positions et tailles restent conformes (§3.3) | `alpha-ux.md` l. 52 et 64 |
| AN-05 | mineur | Bloc tactile : la contrainte minimale S = 240 empêche le bloc de rétrécir | V-5 (aucun recouvrement HUD / bloc) vrai sur tout écran mobile pris en charge | Faux sous 348 px de hauteur logique (exemple 740×320 : haut du bloc 70 px contre bas du KillFeed 90 px). Le document ne fixe pas de hauteur minimale prise en charge | §3.3 ; `geom.py` : `Hauteur logique mini pour V-5 ... 348` |
| AN-06 | mineur | Traçabilité texte et assets | Chaque clé et chaque asset rattaché à un élément d'écran ; icône du bouton Ultime tactile non ambiguë | 48 clés sans écran (par exemple `hub.zone.*`, `hub.menus_locked_match`, `match.reset_disabled`, `fighters.locked_soon`, `training.toggle_panel`). `fighter.shade_lord.*` : seule `.name` existe, or le comportement d'une carte « bientôt » sélectionnée (panneau de détail) n'est pas décrit : repli sur la clé affichée (règle 5 de `strings.md`). Six glyphes `UB_Icon_Action_Attack / Guard / Jump / Run / Target / Ultimate` et `UB_Icon_Feed_KO` (le HUD montre « ⚔ »), `UB_Icon_Currency_Shards` sans élément nommé. Icône du bouton Ultime : `UB_Icon_Action_Ultimate` ou `UB_Icon_<Fighter>_Ultimate` ? `assets-ui.md` place `VoidSorcerer_Ultimate` sur E-04 seulement et `RubberBrawler_Ultimate` sur E-04 et E-10 | `keys.py` (liste des 48), `assets.py` (liste des non cités) |
| OBS-01 | information | Les textes de capacités et de description (`Description to be provided by T-006`, `Short description (T-006)`) sont des marqueurs de lot, pas des textes finaux | À remplacer à la clôture de T-006 | Dépendance connue, signalée dans `strings.md` règle 8 | `strings.md` l. 128–152 |
| OBS-02 | information | MQ-02 du CdCF dit « 5 boutons » ; le hub en a 6 avec Supporter | Écart assumé par FON-SHP-003 | À consigner par AG-00 | `09-*` MQ-02 ; `alpha-ux.md` §3.3 |
| OBS-03 | information | PO-05, PO-07, PO-08 (E contre borne, toasts, bouton de saut Roblox) restent ouverts ; PO-06 et PO-09 en configuration | À vérifier en test par AG-04 puis AG-09 | Hors périmètre de ce contrôle documentaire | `alpha-ux.md` §6 |

Bugs ouverts : bloquant 0, critique 0, majeur 0, **mineur 6** (AN-01 à AN-06), information 3 (OBS-01 à OBS-03).

Propositions de correction pour AG-08 (non appliquées, hors périmètre AG-09) : AN-01 donner à `MenuBar` une largeur d'au moins 0,9 × H et des boutons en offset 44–47 px, ou préciser « relatif à l'écran » uniquement pour les enfants directs des ScreenGui ; AN-02 passer les paddings en offset fixe de 8 px ; AN-03 donner à `AbilityList` plus de hauteur et plafonner « Équiper » sans recouvrement, ou défilement assumé de tout le détail ; AN-04 aligner `IgnoreGuiInset` et `ScreenInsets` après vérification dans la documentation Roblox ; AN-05 écrire une hauteur logique minimale (≥ 348) ou masquer le KillFeed en dessous ; AN-06 lister les clés et assets « hors écran Alpha » ou les rattacher à un élément, et décrire la carte « bientôt ».

## 5. Limites du contrôle

- Contrôle documentaire et de calcul : aucun code UI n'existe à ce stade, aucun rendu Studio ni appareil réel n'a été utilisé (CT-14 à CT-16 non testés, jamais comptés comme passés).
- Les chiffres reposent sur la lecture des formules `UDim2` du document, avec la zone sûre prise égale à l'écran puis réduite de 36 px en haut. Les encoches latérales d'appareils réels ne sont pas modélisées.
- La valeur des clés « T-006 » (noms et descriptions de capacités) n'est pas jugée.
- Les critères de la fiche portent sur 44 px ; la barre de 56 / 80 px du CdCF a été appliquée en plus pour les boutons de combat, comme demandé.

## 6. Verdict proposé

**Prêt pour validation** par AG-00, les 4 critères mesurables étant satisfaits, sous réserve de décider pour chacune des 6 anomalies mineures : correction par AG-08 (recontrôle ciblé de §3.3, §3.4, §3.5, §1.1 et §3.10, sans nouveau contrôle complet) ou acceptation écrite. Aucune décision `[HYP]` n'a été tranchée par ce contrôle. Le statut ACCEPTÉ revient à AG-00 ; la validation sur appareil (CA-NAV-010-1) reste à faire avec le code (T-0xx d'intégration UI, AG-04).

```
Agent : AG-09
Tâche : T-007 (exigences : FON-NAV-001, 002, 003, 006, 008, 009, 010 ; FON-SHP-003 ; CA-NAV-002-2, CA-NAV-008-2, CA-NAV-010-2 ; RG-NAV-01 à 12 ; D-01 ; CdCF 10.6)
Fichiers modifiés : docs/03-Suivi/rapports/T-007-controle-AG-09.md (création)
Tests exécutés et résultat : 16 cas ; 11 passés, 2 échoués (mineurs), 3 non testés (Studio, appareil, API ScreenInsets) ; anomalies : 0 bloquante, 0 critique, 0 majeure, 6 mineures
Preuves : ce rapport (sections 3 et 4) ; scripts Python keys.py, assets.py, geom.py, states.py exécutés en `python -I`
Statut proposé : prêt pour validation (6 anomalies mineures à corriger ou accepter)
Risques / points ouverts : AN-01 à AN-06 ; PO-05, PO-07, PO-08 à tester avec le code ; textes de capacités en attente de T-006 ; essai sur appareil MOB-A non fait
Prochaine action : AG-00 décide corrections ou acceptation des anomalies ; AG-08 corrige si demandé ; recontrôle ciblé AG-09 ; essai en Studio et sur appareil à l'étape d'intégration
```
