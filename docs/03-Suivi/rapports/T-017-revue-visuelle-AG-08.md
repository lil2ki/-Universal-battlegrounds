# T-017 — Revue visuelle de conformité (AG-08)

| Champ | Valeur |
|---|---|
| Tâche | T-017, réserve R1 (revue visuelle AG-08) |
| Auteur | AG-08 |
| Date | 22/12/2026 |
| Référence | `docs/06-UX/assets-ui.md` (fait foi), `docs/03-Suivi/taches/T-017.md` |
| Statut proposé | prêt pour validation (revue visuelle faite ; revue PI finale au propriétaire, D-06) |

## 1. Méthode et limites

- Chaque PNG a été ouvert avec l'outil de lecture d'images (les 57 images d'interface, 4 textures, 4 concepts) et les planches `T-017-*.png` ont servi pour les rendus à 24 px (fond sombre et fond clair). Des 13 aperçus, j'ai ouvert les 5 planches T-017, l'aperçu du placeholder et 3 aperçus de maillage (bonnet, bras, poing) ; les 4 autres aperçus de maillage (disque de duel, mannequin, cratère) relèvent de T-013.
- **Dimensions** : vérifiées par les mesures du manifeste d'ajouts (`T-017-manifest-ajouts.json`) et par le contrôle `--check` d'AG-14 (preuves §2) ; elles correspondent toutes au tableau d'`assets-ui.md`. Je n'ai pas d'outil de mesure de pixels : je ne les ai pas remesurées moi-même.
- **Fond transparent** : non vérifiable à l'œil (le visionneur affiche le transparent en blanc). Je m'appuie sur `--check` (preuves §2) et sur les planches sur fond sombre, où les glyphes se détachent proprement sans halo ni cadre.
- **Marges des glyphes** : estimées à l'œil sur les planches ; le seuil dur de 7 % est contrôlé par `--check`. Mes remarques de marge sont des estimations.
- **Réserve** : rien n'a été vu en jeu (Studio) ; la lisibilité HUD est jugée sur les rendus à 24 px et 48 px.

## 2. Verdicts par image

Légende : C = conforme ; S = à surveiller (utilisable, point à revoir en jeu) ; R = à reprendre.

### 2.1 Identité

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_UI_Logo_Main | C | 1024×512, fond transparent, texte seul autorisé (logo). Lisible sur fond sombre (contour marine, ombre grise). Étoile orange derrière « UNIVERSAL » dont la pointe basse est masquée par les lettres : défaut mineur. Police générique, rien de reconnaissable. Voir pré-revue PI §4. |
| UB_UI_Loading_Background | C | 1024×576, cité au coucher du soleil (D-12), aucun personnage, plateforme d'arène au centre bas, soleil au centre. Le logo posé au centre masquera le soleil, ce qui reste acceptable. Style aplats vectoriels plutôt que « low-poly » : écart léger avec `assets-ui.md` §2.1, sans effet sur l'usage. |

### 2.2 Menus du hub (glyphes blancs 256×256)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Icon_Menu_Fighters | S | Deux silhouettes sur socle. À 24 px, les têtes et les corps se fondent en blocs : on devine « personnes » mais pas « combattants de profil ». À revoir si le menu est affiché petit (E-03 sur mobile). |
| UB_Icon_Menu_Cosmetics | C | T-shirt avec étoile, lisible à 24 px. |
| UB_Icon_Menu_Shop | C | Sac de boutique, forme simple et nette. |
| UB_Icon_Menu_Profile | C | Buste, lisible. |
| UB_Icon_Menu_Settings | C | Engrenage net. Marge visuellement faible (environ 7 à 8 %), reste lisible. |
| UB_Icon_Menu_Supporter | S | Cœur avec étoile : contour du cœur un peu irrégulier (encoche asymétrique). L'étoile intérieure est petite à 24 px. Lisible, mais aspect moins soigné que les autres. |
| UB_Icon_Menu_Training | C | Mannequin en croix sur pied, lisible. |

### 2.3 Actions de combat (glyphes blancs 256×256)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Icon_Action_Attack | C | Poing net, bien lisible à 24 px. |
| UB_Icon_Action_Heavy | S | Poing dans une étoile à fond plein : à 24 px, le poing devient un bloc (les doigts disparaissent). Distinction avec Attack tenue par l'étoile, mais détail perdu. À regarder sur le bouton mobile réel. |
| UB_Icon_Action_Guard | C | Bouclier avec reflet intérieur, lisible. |
| UB_Icon_Action_Dash | C | Silhouette avec traînées, lisible. |
| UB_Icon_Action_Jump | C | Flèche au-dessus d'un trait de sol. Ressemble à une icône « envoi », mais le trait de sol la distingue ; accepté. |
| UB_Icon_Action_Run | C | Silhouette qui court, très lisible. |
| UB_Icon_Action_Target | C | Losange à double contour, lisible. Proche de `UB_UI_LockOn_Diamond` (usage différent, pas de confusion). |
| UB_Icon_Action_Ultimate | C | Étoile éclatée, lisible. |
| UB_Icon_Action_Close | C | Croix épaisse, très lisible. Marge visuellement faible, sans gêne. |

### 2.4 Types de dash (glyphes blancs 64×64)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Icon_Dash_Offensive | C | Double chevron vers l'avant, net à 24 px. |
| UB_Icon_Dash_Defensive | C | Double chevron vers l'arrière, net ; l'opposition avec Offensive est claire. |
| UB_Icon_Dash_Lateral | C | Double flèche latérale, nette. |

### 2.5 États, file et fil (glyphes blancs)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Icon_Status_Warning | C | Triangle et point d'exclamation, net. |
| UB_Icon_Status_Info | C | Disque plein avec « i » en réserve, net. Le « i » est un glyphe, pas un texte. |
| UB_Icon_Status_Check | C | Coche épaisse, nette. |
| UB_Icon_Status_Lock | C | Cadenas, net. |
| UB_Icon_Status_Star | C | Étoile pleine 64×64, nette. Marge faible, sans gêne. |
| UB_Icon_Status_Crown | C | Couronne simple, lisible. |
| UB_Icon_Feed_KO | S | Deux lames croisées 64×64 : à 24 px, lecture proche d'une croix « ✕ » fine et peut se confondre avec `Action_Close`. Acceptable dans le fil des KO (contexte clair, teinte différente) ; à confirmer en jeu. |
| UB_Icon_Currency_Shards | S | Cristal à facettes en contour : traits fins à 24 px, détail interne qui se perd. Reste reconnaissable comme gemme. P2. |
| UB_Icon_Disc_Free | C | Flèche vers le bas dans un cercle, nette. |
| UB_Icon_Disc_Waiting | C | Sablier, net. |
| UB_Icon_Disc_Countdown | C | Chronomètre, net. |
| UB_Icon_Disc_ArenaWait | C | Trois points en file, nets. |
| UB_Icon_Disc_Launch | C | Éclair, net. |

### 2.6 Éléments techniques

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_UI_LockOn_Diamond | C | Losange en contour pleine taille (exception de marge documentée), net. Absent d'`assets-ui.md` : à ajouter à la liste (R3). |
| UB_UI_Spinner_Default | C | Arc blanc d'environ 270°, extrémités arrondies, net. |
| UB_UI_Cooldown_HalfMask | C | Demi-disque gauche blanc, moitié droite vide, conforme au montage à 2 instances. |
| UB_UI_TouchButton_Base | C | Disque à contour et dégradé radial gris clair, teintable. Prévoir la teinte en jeu : gris clair, pas blanc pur (assumé dans les preuves). |
| UB_UI_Glow_Ultimate | C | Halo radial doux, bien fondu vers le transparent, sans bord dur. |
| UB_UI_Focus_Ring | C | Anneau carré arrondi, trait lisible, adapté au 9-slice 32/96. |
| UB_UI_Panel_Base | C | Rectangle arrondi blanc, adapté au 9-slice 32/96. |
| UB_UI_RoundBar_Pip | C | Pastille en capsule, nette à 24 px. Absente d'`assets-ui.md` : à ajouter (R3). |

### 2.7 Icônes de capacités (couleur 256×256)

Style cohérent entre elles : aplats vectoriels, fond sombre à dégradé radial intégré. Rubber Brawler : marine et orange ; Void Sorcerer : anthracite et cyan. Chaque contenu est dans le cercle inscrit (voir note 1 en fin de §2).

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Icon_RubberBrawler_Ability1 | C | Poing en projection avec traînées, lisible, orange sur marine. |
| UB_Icon_RubberBrawler_Ability2 | C | Rafale de poings sous un arc : lisible, un peu chargé à 48 px mais le groupe de poings reste identifiable. |
| UB_Icon_RubberBrawler_Ability3 | S | Bras tendu en zigzag vers une cible : la forme est lisible, mais le sens (accroche / traction) est abstrait. Dépend de la fiche T-006 : vérifier l'adéquation avec la capacité réelle. |
| UB_Icon_RubberBrawler_Ability4 | C | Ressort et flèche vers le bas sous un arc : lisible, sens « rebond / écrasement » clair. |
| UB_Icon_RubberBrawler_Ultimate | C | Poing dans un disque sombre avec étoile solaire, très lisible, le plus fort de la série. |
| UB_Icon_VoidSorcerer_Ability1 | S | Disque cyan, arc blanc et deux traits en croix : lecture « viseur ». Distinct des autres, mais peu parlant ; vérifier l'adéquation avec T-006. |
| UB_Icon_VoidSorcerer_Ability2 | C | Source et trois ondes, lisible et distincte. |
| UB_Icon_VoidSorcerer_Ability3 | S | Deux anneaux reliés par des points (cyan, un point blanc) : lisible mais abstrait ; à vérifier avec T-006. |
| UB_Icon_VoidSorcerer_Ability4 | S | Cercle fissuré par un éclair et deux chevrons : plus chargé, les chevrons blancs deviennent de petits traits à 48 px. |
| UB_Icon_VoidSorcerer_Ultimate | C | Anneau à pointes et trou noir central, lisible. Les pointes frôlent le bord du cercle inscrit (environ 87 %, dépassement de moins de 3 points). |

### 2.8 Portraits et visuels (couleur)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_UI_Portrait_RubberBrawler | C | 512×512, buste vers la droite, fond marine dégradé. Bonnet/casquette orange, veste marine à bandes crème. Ni chapeau de paille, ni gilet rouge, ni cicatrice (DV-01 respecté). Nez triangulaire un peu abrupt : cosmétique. Voir §4. |
| UB_UI_Portrait_VoidSorcerer | C | 512×512, buste vers la droite, cheveux noirs, bandeau cyan sur l'œil, veste anthracite à étincelles. Cohérent avec les concepts. Voir §4. |
| UB_UI_Portrait_ShadeLord | C | 512×512, silhouette noire seule, arc violet (palette violette du Shade Lord). Bonne lisibilité du « bientôt » : la silhouette ressort peu sur le fond très sombre, mais c'est voulu. |
| UB_UI_Supporter_Preview | S | 1024×512. Avatar R6 générique, titre vierge doré au-dessus (sans texte), conforme sur le fond. Défauts : l'avatar et l'anneau doré sont coupés par le bord bas (jambes tronquées) ; l'« aura dorée » se réduit à un anneau fin, peu perceptible. Ressemble à l'avatar par défaut de la plateforme : sans risque PI, mais peu « premium ». P2, non bloquant. |
| UB_UI_Banner_Mvp | C | 1024×256, bandeau doré à bouts en encoche, centre brun sombre vide pour le texte (lisible avec du texte clair). Pas de texte dans l'image. |

Note 1 (icônes de capacités) : le fond est un carré opaque, pas un disque. C'est conforme à `assets-ui.md` §1.4 (« fond intégré »), mais T-012 doit les afficher dans un cadre rond (`UICorner` à 0,5) pour éviter des coins carrés visibles.

### 2.9 Textures de vêtements R6 (gabarit Roblox 585×559)

Dimensions 585×559 conformes (mesures du manifeste). Zones relues contre le gabarit classique de Roblox, **de mémoire** (je n'ai pas le gabarit officiel dans le dépôt) : torse haut (231,8), face (231,74), bas (231,204) ; flancs (165,74) et (361,74), dos (427,74) ; rangée basse y=355 pour les membres.

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Texture_RubberBrawlerShirt_Default | S | Torse (haut, face, bas, dos, flancs) correctement placé et rempli. Marine avec col en V orange et ceinture orange, manches courtes avec peau. Membres : le bras droit est rempli sur toute sa bande (x19 à 281), mais le bras gauche n'a que sa face avant (x308 à 372) : les autres faces du bras gauche restent vides. Vide = invisible sur l'avatar, donc pas d'erreur de chargement, mais un bras gauche différent du droit si le joueur le regarde de dos ou de côté. |
| UB_Texture_RubberBrawlerPants_Default | S | Même disposition et même remarque sur la jambe gauche (une seule face). Beige kaki avec poches et ourlet marine, jambes lisibles. Beige/kaki acceptable ; aucun gilet rouge. |
| UB_Texture_VoidSorcererShirt_Default | S | Torse bien placé, anthracite avec étincelles cyan et liseré cyan. Même remarque sur le bras gauche. Les poignets blancs de la rangée basse sont cohérents avec le concept. |
| UB_Texture_VoidSorcererPants_Default | S | Anthracite avec coutures et étincelles ; même remarque sur la jambe gauche. Contraste faible avec le haut (ton sur ton), voulu. |

À faire pour lever « S » : confirmer la disposition exacte des faces du membre gauche avec le gabarit officiel, ou remplir les 4 faces du membre gauche par symétrie. Contrôler sur un avatar R6 en Studio. Transparence des zones hors gabarit non vérifiable ici.

### 2.10 Concepts (jamais importés dans le jeu)

| Identifiant | Verdict | Raison |
|---|---|---|
| UB_Image_ConceptRubberBrawler_Main | C | 1024×512, trois avatars R6 marine et kaki, bandeau orange sur le front, palette de 5 pastilles. Pas de chapeau de paille, de gilet rouge ni de cicatrice. Cohérent avec le portrait et les textures. |
| UB_Image_ConceptVoidSorcerer_Main | C | Même gabarit, anthracite et cyan, cheveux noirs, bandeau cyan sur les yeux. Cohérent avec le portrait. |
| UB_Image_ConceptArena_Main | C | Identique à `UB_UI_Loading_Background` (même image) : cité-arène au coucher du soleil, sans personnage. Doublon voulu. |
| UB_Image_ConceptStyle_Palette | C | 10 couleurs et formes (étoile, losange, capsule, disque, rectangles) : aplats, bords arrondis. Référence utile. Les formes se chevauchent (étoile et losange), sans conséquence. |

### 2.11 Aperçus (aucun n'est importé dans le jeu)

| Identifiant | Verdict | Raison |
|---|---|---|
| T-017-glyphes-grands | C | Planche des 16 glyphes de menu et d'action : cohérents (épaisseur, arrondis, blanc pur). |
| T-017-glyphes-24px-dark | C | Planche de contrôle à 24 px et 48 px (critère 4 de la fiche) : lisible, à l'exception des points signalés (Menu_Fighters, Action_Heavy, Feed_KO, Currency_Shards). |
| T-017-glyphes-24px-light | C | Même planche sur fond clair : les glyphes tiennent aussi sur clair, ce qui confirme l'absence de halo parasite. |
| T-017-couleur | C | Planche des icônes de capacités, portraits, bandeau, logo et fond : bon aperçu de la cohérence stylistique. |
| T-017-textures | C | Planche des 4 textures ; sert de support à §2.9. |
| UB_Icon_Placeholder_Preview | C | Carré gris avec « ? » en glyphe, conforme à `assets-ui.md` §2.8. Aperçu seulement (l'entrée de manifeste n'a pas de fichier). Le « ? » a une petite encoche en haut à gauche : défaut visuel mineur. |
| Aperçus de maillage (7 : bonnet, bras Stretch/Colossus, poing, disque de duel, mannequin, cratère) | hors T-017 | Relèvent de T-013. Pour la PI : le bonnet est un bonnet marron avec pompon, le bras un cylindre gris, le poing une sphère à phalanges ; aucun chapeau de paille. Écart de couleur entre le bonnet de maillage (marron) et celui du portrait (orange) : à harmoniser côté T-013/T-017, aperçu seulement. |

## 3. Marges des glyphes (réserve R2)

Estimation visuelle sur 31 glyphes monochromes (seuil de 7 % garanti par `--check`) :

- Marge d'environ 7 à 9 % (sous la cible de 10 %) : `Action_Close`, `Menu_Settings`, `Status_Star`, `Status_Crown`, `Disc_*` (cercle), `Menu_Fighters` (socle large), `Action_Dash`. Aucune n'est illisible : le trait épais compense.
- Aucun glyphe n'est coupé ni collé au bord.
- Je ne peux pas confirmer le chiffre exact de « 17 sur 31 » : la réserve R2 reste acceptable. Les glyphes à reprendre pour une autre raison (finesse, détail) sont signalés en §2 : `Menu_Fighters`, `Action_Heavy`, `Feed_KO`, `Currency_Shards`, `Menu_Supporter`.

## 4. Pré-revue PI (CTR-PI-01, RG-GEN-07) — sans trancher

Revue finale au propriétaire (D-06). Ce que j'ai observé :

| Élément | Observation | Signalement |
|---|---|---|
| Portrait Rubber Brawler et concept | Bonnet/casquette orange (concept : bandeau orange), veste marine. Pas de chapeau de paille, de gilet rouge ni de cicatrice (DV-01 respecté). Personnage générique à visage plat, sans trait distinctif d'une œuvre. | Rien à signaler. Le thème « poing qui s'étire » est un thème commun, non une œuvre. |
| Portrait Void Sorcerer et concept | Cheveux noirs en aplat, bandeau cyan sur l'œil, étincelles. Aucune ressemblance nette avec un personnage connu. | Rien à signaler. |
| Portrait Shade Lord | Silhouette noire anonyme, arc violet. | Rien à signaler. |
| Supporter_Preview | Avatar R6 générique : forme proche de l'avatar par défaut de la plateforme (blocs, corps gris clair). | À surveiller : propre à la plateforme, mais à valider par le propriétaire que cela ne gêne pas (style Roblox, ni logo ni personnage tiers). |
| Logo | Texte « UNIVERSAL BATTLEGROUNDS » en police sans empattement générique avec étoile d'impact. | À surveiller : le nom lui-même et la combinaison « Battlegrounds » relèvent d'une vérification de marque (hors de mon rôle). L'image ne copie aucun logo existant à ma connaissance. |
| Fond de chargement et concept d'arène | Silhouettes de villes en aplats, soleil, étoiles. Aucun personnage. | Rien à signaler. |
| Icônes de capacités, glyphes | Formes génériques (poing, ondes, anneaux). | Rien à signaler. |
| Texte dans les images | Seul le logo contient du texte. Aucun autre texte vu : `Status_Info` (« i ») et le « ? » du placeholder sont des glyphes. | Conforme. |

Limite : je n'ai pas fait de recherche d'images inversée. Mon avis repose sur la seule inspection visuelle.

## 5. Synthèse

- 57 images d'interface : 47 conformes, 10 à surveiller, **0 à reprendre**.
- 4 textures de vêtements : 4 à surveiller (membres gauches incomplets, gabarit à confirmer).
- 4 concepts : 4 conformes. Aperçus : conformes.
- Aucune image bloquante pour l'Alpha. Les points « à surveiller » sont à confirmer sur appareil réel (écran de téléphone, manette) lors de l'intégration T-012.
- Cohérence de style : bonne (aplats, arrondis, palette partagée, blancs purs teintables). Les paires de combattants se distinguent bien par la couleur (orange/marine contre cyan/anthracite).
- Marges (R2) : acceptable ; rien d'illisible.
- PI : aucune alerte bloquante ; deux points soumis au propriétaire (avatar du Supporter, nom du logo).
- Le critère 1 de R1 « revue visuelle AG-08 » peut être déclaré fait ; restent à faire : revue PI finale (D-06) et vérification en jeu.

## 6. Images à surveiller, par priorité

### 6.1 Non bloquantes pour l'Alpha, à regarder à l'intégration (P1)

1. UB_Texture_* (4 textures de vêtements) : vérifier le gabarit officiel et la symétrie des membres gauches. Si le bras ou la jambe gauche est visible de dos ou de côté et reste vide, remplir les faces manquantes. Essai en Studio sur un avatar R6.
2. UB_Icon_Action_Heavy : à tester sur le bouton mobile réel (poing indistinct à 24 px).
3. UB_Icon_Menu_Fighters : à tester dans le menu E-03 sur mobile.
4. UB_Icon_RubberBrawler_Ability3, UB_Icon_VoidSorcerer_Ability1, _Ability3, _Ability4 : vérifier l'adéquation avec les fiches de capacités de T-006 et la lisibilité à 48 px dans la barre de capacités.
5. Les icônes de capacités sont des carrés opaques : T-012 doit les rogner en rond.

### 6.2 Non bloquantes, finition (P2)

6. UB_Icon_Feed_KO : risque de confusion avec la croix de fermeture ; teinter différemment (rouge) en jeu.
7. UB_Icon_Currency_Shards : traits fins.
8. UB_Icon_Menu_Supporter : contour du cœur irrégulier.
9. UB_UI_Supporter_Preview : avatar coupé en bas, aura trop discrète.
10. UB_UI_Logo_Main : pointe basse de l'étoile masquée par les lettres (cosmétique).

### 6.3 Documentaire

11. Ajouter `UB_UI_LockOn_Diamond` et `UB_UI_RoundBar_Pip` à `assets-ui.md` (R3) ; le « fond low-poly » du fond de chargement y est décrit autrement que livré (aplats).

## 7. Format de réponse

```
Agent : AG-08
Tâche : T-017, réserve R1 (exigences : FON-NAV-001 à 010, FON-CHR-002, FON-CHR-003, FON-MVP-002, ENF-VIS-001, CTR-PI-01, RG-GEN-07)
Fichiers modifiés : docs/03-Suivi/rapports/T-017-revue-visuelle-AG-08.md (créé)
Tests exécutés et résultat : revue visuelle de 57 images d'interface, 4 textures, 4 concepts et 9 aperçus ; 0 image à reprendre, 10 + 4 à surveiller
Preuves : ce rapport
Statut proposé : prêt pour validation
Risques / points ouverts : pas de mesure de pixels ni de test en jeu ; gabarit des textures relu de mémoire ; revue PI finale au propriétaire (D-06)
Prochaine action : AG-00 prend acte ; AG-04/T-012 teste les points §6.1 sur appareil ; AG-14 reprend les textures si le membre gauche est visible vide
```
