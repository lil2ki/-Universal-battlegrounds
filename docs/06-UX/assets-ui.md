# Icônes et visuels d'interface de l'Alpha (pour AG-14)

| Champ | Valeur |
|---|---|
| Tâche | T-007 (AG-08) |
| Destinataires | AG-14 (génération fal.ai), AG-15 (manifeste, contrôle) |
| Référence d'usage | `docs/06-UX/alpha-ux.md` (chaque asset y est cité) |
| Statut | NON TESTÉ, proposé pour validation |

## 1. Règles de production

1. Nom : `UB_<Type>_<Nom>_<Variante>` en PascalCase, sans espace ni accent (plan accéléré §5.2). Les noms ci-dessous sont déjà conformes.
2. Format : PNG 32 bits avec transparence, sRGB. Taille maximale 1024 px de côté (limite `validate_assets.py`). Dimensions en puissances de 2 quand c'est possible.
3. **Glyphes monochromes** (`Icon_Menu`, `Icon_Action`, `Icon_Status`, `Icon_Disc`, `Icon_Dash`, `Icon_Feed`, `Icon_Currency`) : blanc pur `#FFFFFF` sur transparent, teintés en jeu par `ImageColor3`. Trait épais (≥ 8 % de la taille), lisible à 24 px. Marge intérieure de 10 % sur chaque bord.
4. **Icônes de capacités** : couleur, fond intégré, contenu important dans le cercle inscrit à 85 % (elles sont affichées dans des boutons ronds). Palette du combattant : Rubber Brawler bleu marine / orange ; Void Sorcerer à préciser par T-006.
5. Propriété intellectuelle (CTR-PI, RG-GEN-07) : aucun personnage, logo ou style protégé. Rubber Brawler : pas de chapeau de paille, gilet rouge ni cicatrice (DV-01). Aucun texte dans les images (les textes passent par `strings.md`), sauf le logo.
6. Source conseillée : `fal` pour les illustrations (logo, fond, portraits, icônes de capacités, visuel Supporter) ; `studio` ou vectoriel simple pour les glyphes et éléments techniques (les générateurs d'images produisent mal des glyphes nets). Le champ `source` du manifeste l'indique.
7. Tant qu'un asset n'a pas de `roblox_asset_id`, le jeu utilise `UB_Icon_Placeholder_Default` (§2.8).

## 2. Liste

Priorité : P1 = bloquant pour un écran jouable, P2 = finition Alpha.

### 2.1 Identité

| Nom | Taille (px) | Contenu | Source | Prio | Écran |
|---|---|---|---|---|---|
| UB_UI_Logo_Main | 1024×512 | Logo « Universal Battlegrounds », lisible sur fond sombre, transparent | fal + retouche | P1 | E-01 |
| UB_UI_Loading_Background | 1024×576 | Cité-arène au coucher du soleil (D-12), style low-poly, sans personnage reconnaissable ; zone centrale calme pour le logo | fal | P2 | E-01 |

### 2.2 Menus du hub (glyphes, 256×256)

| Nom | Contenu | Prio | Écran |
|---|---|---|---|
| UB_Icon_Menu_Fighters | Deux silhouettes de combattants de profil | P1 | E-03 |
| UB_Icon_Menu_Cosmetics | Cintre ou étoile sur t-shirt | P2 | E-03 |
| UB_Icon_Menu_Shop | Sac de boutique | P2 | E-03 |
| UB_Icon_Menu_Profile | Buste de personnage | P2 | E-03 |
| UB_Icon_Menu_Settings | Engrenage | P1 | E-03, E-09 |
| UB_Icon_Menu_Supporter | Cœur avec étoile | P1 | E-03 |
| UB_Icon_Menu_Training | Mannequin d'entraînement | P1 | E-11 |

### 2.3 Actions de combat (glyphes, 256×256)

| Nom | Contenu | Prio | Écran |
|---|---|---|---|
| UB_Icon_Action_Attack | Poing | P1 | E-10 |
| UB_Icon_Action_Heavy | Poing avec éclat d'impact | P1 | E-09, E-10 |
| UB_Icon_Action_Guard | Bouclier | P1 | E-10 |
| UB_Icon_Action_Dash | Silhouette avec traînées de vitesse | P1 | E-09, E-10 |
| UB_Icon_Action_Jump | Flèche vers le haut au-dessus d'un trait de sol | P1 | E-10 |
| UB_Icon_Action_Run | Silhouette qui court | P1 | E-10 |
| UB_Icon_Action_Target | Viseur en losange | P1 | E-10 |
| UB_Icon_Action_Ultimate | Étoile éclatée | P1 | E-10 |
| UB_Icon_Action_Close | Croix ✕ | P1 | tous les menus |

### 2.4 Types de dash (glyphes, 64×64)

| Nom | Contenu | Prio | Écran |
|---|---|---|---|
| UB_Icon_Dash_Offensive | Chevron vers l'avant | P2 | E-09, E-10 |
| UB_Icon_Dash_Defensive | Chevron vers l'arrière | P2 | E-09, E-10 |
| UB_Icon_Dash_Lateral | Double flèche latérale | P2 | E-09, E-10 |

### 2.5 Capacités par combattant (couleur, 256×256)

Noms génériques en attendant T-006 ; le contenu visuel suit la fiche de capacité de T-006.

| Nom | Prio | Écran |
|---|---|---|
| UB_Icon_RubberBrawler_Ability1 | P1 | E-04, E-09, E-10 |
| UB_Icon_RubberBrawler_Ability2 | P1 | idem |
| UB_Icon_RubberBrawler_Ability3 | P1 | idem |
| UB_Icon_RubberBrawler_Ability4 | P1 | idem |
| UB_Icon_RubberBrawler_Ultimate | P1 | E-04, E-10 |
| UB_Icon_VoidSorcerer_Ability1 | P1 | idem |
| UB_Icon_VoidSorcerer_Ability2 | P1 | idem |
| UB_Icon_VoidSorcerer_Ability3 | P1 | idem |
| UB_Icon_VoidSorcerer_Ability4 | P1 | idem |
| UB_Icon_VoidSorcerer_Ultimate | P1 | E-04 |

### 2.6 Portraits et visuels (couleur)

| Nom | Taille (px) | Contenu | Prio | Écran |
|---|---|---|---|---|
| UB_UI_Portrait_RubberBrawler | 512×512 | Buste, regard vers la droite, fond uni sombre dégradé | P1 | E-04 |
| UB_UI_Portrait_VoidSorcerer | 512×512 | Idem | P1 | E-04 |
| UB_UI_Portrait_ShadeLord | 512×512 | Silhouette noire seule (« bientôt ») | P2 | E-04 |
| UB_UI_Supporter_Preview | 1024×512 | Avatar générique avec aura dorée et titre vierge au-dessus (sans texte) | P2 | E-06 |
| UB_UI_Banner_Mvp | 1024×256 | Bandeau doré horizontal, centre vide pour le texte | P2 | E-12 |

### 2.7 États et file (glyphes)

| Nom | Taille (px) | Contenu | Prio | Écran |
|---|---|---|---|---|
| UB_Icon_Status_Warning | 128×128 | Triangle avec point d'exclamation | P1 | tous |
| UB_Icon_Status_Info | 128×128 | Cercle avec « i » | P1 | E-04 |
| UB_Icon_Status_Check | 128×128 | Coche | P1 | E-06 |
| UB_Icon_Status_Lock | 128×128 | Cadenas | P1 | E-03, E-04, E-07 |
| UB_Icon_Status_Star | 64×64 | Étoile pleine (difficulté) | P1 | E-04 |
| UB_Icon_Status_Crown | 128×128 | Couronne (MVP) | P1 | E-12, E-13 |
| UB_Icon_Feed_KO | 64×64 | Deux lames croisées (fil des KO, remplace le caractère ⚔) | P2 | E-09 |
| UB_Icon_Currency_Shards | 64×64 | Éclat de cristal (Éclats) | P2 | E-03, E-13 |
| UB_Icon_Disc_Free | 128×128 | Flèche vers le bas sur un cercle | P1 | E-07 |
| UB_Icon_Disc_Waiting | 128×128 | Sablier | P1 | E-07 |
| UB_Icon_Disc_Countdown | 128×128 | Chronomètre | P1 | E-07 |
| UB_Icon_Disc_ArenaWait | 128×128 | Trois points en file | P1 | E-07 |
| UB_Icon_Disc_Launch | 128×128 | Éclair | P1 | E-07 |

### 2.8 Éléments techniques (studio ou vectoriel, pas fal)

| Nom | Taille (px) | Contenu | Réglage Roblox | Prio |
|---|---|---|---|---|
| UB_Icon_Placeholder_Default | 256×256 | Carré gris avec « ? » en glyphe. Entrée de manifeste au statut `placeholder`, sans fichier : le repli est rendu par le code (PH-I : texte ou carré gris) | — | P1 |
| UB_UI_Spinner_Default | 128×128 | Arc de cercle à 270°, blanc | rotation par tween | P1 |
| UB_UI_Cooldown_HalfMask | 256×256 | Demi-disque blanc (moitié gauche), moitié droite transparente | teint noir, transparence 0,45 ; 2 instances + `UIGradient` | P1 |
| UB_UI_TouchButton_Base | 256×256 | Disque blanc avec contour 6 px et léger dégradé radial | teint par `ImageColor3` | P1 |
| UB_UI_Glow_Ultimate | 256×256 | Halo radial doux, blanc vers transparent | `ImageColor3` violet ; pulsation par tween | P2 |
| UB_UI_Focus_Ring | 128×128 | Anneau carré arrondi, 3 px à 64 px | `ScaleType = Slice`, `SliceCenter Rect.new(32, 32, 96, 96)` | P1 |
| UB_UI_Panel_Base | 128×128 | Rectangle arrondi (rayon 24) blanc | `ScaleType = Slice`, `SliceCenter Rect.new(32, 32, 96, 96)` | P2 (repli : Frame + `UICorner`) |

Révision r3 (AG-15, 18/12/2026, intégration de T-017) : `UB_Icon_Placeholder` devient `UB_Icon_Placeholder_Default` et `UB_UI_Spinner` devient `UB_UI_Spinner_Default` (format `UB_<Type>_<Nom>_<Variante>` à 3 segments exigé par `validate_assets.py`). Ces deux ids sont ceux du manifeste et de `src/shared/Config/UI.luau` ; les anciens noms cités dans `alpha-ux.md` désignent les mêmes assets.

Total : 56 assets (42 P1, 14 P2). Révision r2 : ajout des icônes `Ability4` (4 capacités par combattant, décision AG-00). Les assets P2 ont un repli (Frame, `UICorner`, texte) qui garde l'écran utilisable.

## 3. Entrée de manifeste attendue (exemple)

```json
{
  "id": "UB_Icon_Action_Dash",
  "type": "icon",
  "fichier": "assets/export/icon/UB_Icon_Action_Dash.png",
  "source": "studio",
  "agent": "AG-14",
  "tache": "T-007",
  "prompt_ou_script": "glyphe blanc, silhouette avec traînées de vitesse, 256x256, transparent",
  "licence": "original",
  "statut": "a_produire",
  "roblox_asset_id": null
}
```
