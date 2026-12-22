# T-012 AN-04 : textes des combattants (AG-08, 20/12/2026)

Source modifiée : `docs/06-UX/strings.md` (§1 règle 8, §6). `tools/gen_strings.py` lit bien ce fichier. Les clés sont inchangées (aucune ajoutée ni retirée dans §6).
Sources des textes : `docs/05-Design/fighters/rubber-brawler.md` (RB) et `void-sorcerer.md` (VS). Les noms FR viennent des fiches. Les noms EN sont les noms de travail anglais des fiches (RB §4, VS §4).

## Commande de régénération (à lancer par AG-04 ou AG-15)

```
python tools/gen_strings.py
```
(depuis la racine du dépôt ; produit `src/shared/Strings/Table.luau`, à relire puis tester.)

## Clés modifiées

Ancien texte, sauf mention : EN « Ability n » / FR « Capacité n » (noms), « Short description (T-006). » / « Description courte (T-006). » (desc), « Description to be provided by T-006. » / « Description à fournir par T-006. » (description).

| Clé | Nouveau EN | Nouveau FR | Source |
|---|---|---|---|
| fighter.rubber_brawler.description | Elastic brawler in docker gear. Stretches his bandaged arms to strike from afar and grab foes. | Bagarreur élastique en tenue de docker. Étire ses bras bandés pour frapper de loin et saisir ses adversaires. | RB en-tête (archétype, identité visuelle), §2 |
| fighter.rubber_brawler.ability1.name | Sling Fist | Poing Fronde | RB §2.1, §4 |
| fighter.rubber_brawler.ability2.name | Spring Barrage | Rafale Caoutchouc | RB §2.2, §4 |
| fighter.rubber_brawler.ability3.name | Elastic Grapple | Grappin Élastique | RB §2.3, §4 |
| fighter.rubber_brawler.ability4.name | Meteor Spring | Ressort Météore | RB §2.4, §4 |
| fighter.rubber_brawler.ultimate.name | Colossus Fist | Poing Colosse | RB §3, §4 |
| fighter.rubber_brawler.ability1.desc | Launches a stretched fist in a straight line and knocks the target back. | Lance un poing étiré en ligne droite et repousse la cible. | RB §2.1 |
| fighter.rubber_brawler.ability2.desc | Rapid piston punches in a cone. Wears down guard. | Rafale de coups de piston en cône. Entame la garde. | RB §2.2 |
| fighter.rubber_brawler.ability3.desc | Grabs a foe with both arms, then headbutts. Cannot be blocked. | Saisit un adversaire à deux bras, puis coup de tête. Ne peut pas être bloqué. | RB §2.3 |
| fighter.rubber_brawler.ability4.desc | Leaps and slams the ground, knocking down nearby foes. | Bondit et écrase le sol, ce qui projette à terre les ennemis proches. | RB §2.4 |
| fighter.rubber_brawler.ultimate.desc | Bandages coil into a giant fist that crushes one target. Cannot be blocked. | Les bandages forment un poing géant qui écrase une cible. Ne peut pas être bloqué. | RB §3 |
| fighter.void_sorcerer.nickname (ancien : « Nickname (T-006) » / « Surnom (T-006) ») | The Sorcerer of the Void | Le Sorcier du Néant | VS en-tête (FR) ; EN traduit par AG-08 |
| fighter.void_sorcerer.archetype (ancien : « Archetype (T-006) » / « Archétype (T-006) ») | Space manipulator, mid-range zone control | Manipulateur de l'espace, contrôle de zone à moyenne portée | VS en-tête (FR) ; EN traduit par AG-08 |
| fighter.void_sorcerer.description | Space manipulator in a starry coat. Pulls, pushes and teleports to control the fight. | Manipulateur de l'espace en manteau étoilé. Attire, repousse et se téléporte pour contrôler le combat. | VS en-tête |
| fighter.void_sorcerer.ability1.name | Pull Orb | Orbe d'Attraction | VS §2.1, §4 |
| fighter.void_sorcerer.ability2.name | Repulse Wave | Onde de Répulsion | VS §2.2, §4 |
| fighter.void_sorcerer.ability3.name | Void Step | Pas du Néant | VS §2.3, §4 |
| fighter.void_sorcerer.ability4.name | Fracture | Fracture | VS §2.4, §4 |
| fighter.void_sorcerer.ultimate.name | Implosion | Implosion | VS §3, §4 |
| fighter.void_sorcerer.ability1.desc | Throws an orb that pulls foes to its center and stuns them. | Lance un orbe qui attire les ennemis en son centre et les étourdit. | VS §2.1 |
| fighter.void_sorcerer.ability2.desc | Shockwave around you that pushes foes away. | Onde de choc autour de vous qui repousse les ennemis. | VS §2.2 |
| fighter.void_sorcerer.ability3.desc | Teleports forward. Behind a foe, your next basic hit is stronger. | Téléportation vers l'avant. Dans le dos d'un ennemi, votre prochain coup simple est renforcé. | VS §2.3 |
| fighter.void_sorcerer.ability4.desc | Marks the ground; after a delay it ruptures and launches foes upward. | Marque le sol ; après un délai, il se fracture et projette les ennemis en l'air. | VS §2.4 |
| fighter.void_sorcerer.ultimate.desc | Collapses space on a target area. Cannot be blocked; leave the circle to dodge it. | Replie l'espace sur une zone. Ne peut pas être bloqué ; sortez du cercle pour l'éviter. | VS §3 |

Total : 25 clés modifiées. Clés laissées telles quelles : `fighter.*.name`, `fighter.rubber_brawler.nickname` et `.archetype` (déjà réels, conformes aux fiches), `fighter.shade_lord.name` (combattant non Alpha), `hud.slot.*` et `touch.*` (libellés génériques d'emplacement, communs aux combattants).

## Points de contrôle

1. Clé `server.kick_outdated_server` (AN-05, réserve R3 de T-008) : déjà présente dans `strings.md` §14 (EN « This server is out of date. Please rejoin. » / FR « Ce serveur n'est plus à jour. Reconnectez-vous. »). Rien à ajouter. Si elle manque dans `Table.luau`, la régénération la fournira.
2. Poing Colosse à 0,7 s : aucune description ne cite la durée d'activation. Plus généralement, aucun chiffre `[EQ]` (dégâts, portées, durées, cooldowns) n'est écrit dans les textes, pour qu'un réglage de configuration ne les rende pas faux. Pour la même raison, « Entame la garde » remplace une valeur chiffrée.
3. Longueurs (maquette `alpha-ux.md` §E-04, `Detail.Description` en `TextWrapped`) : descriptions de combattant de 94 à 112 caractères, descriptions de capacité de 44 à 95 caractères, noms de 4 à 19 caractères (FR le plus long : « Rafale Caoutchouc »). Pas de limite chiffrée explicite dans la spécification ; ces longueurs tiennent sur 2 lignes sur la carte de détail. Le test d'AG-09 sur mobile (FR) reste à faire.
4. Écarts fiche de design / spécification UX : aucun nom divergent (la spécification UX n'avait que des noms génériques). Les fiches de design ne donnent pas les surnoms et archétypes en anglais : les versions EN du surnom et de l'archétype du Void Sorcerer sont une traduction de travail d'AG-08, à confirmer par AG-02. Les fiches ne fournissent pas de description courte : les descriptions sont rédigées par AG-08 à partir des règles de chaque fiche (écart à valider par AG-02).
5. Pas de `|` dans les textes (règle 4), pas de variable `{}` ajoutée. Les entrées ont 3 colonnes.

## Conformité PI (garde-fous HYP-T006-01)

Aucun terme interdit par les fiches (« Pistol », « Gatling », « Gum », « Gear », « Giant », « Bazooka », « Lapse », « Reversal », « Hollow », « Infinity », « Domain », nom de couleur de technique) n'apparaît dans les noms. Doute relevé : « giant fist » / « poing géant » dans la description de l'ultime du Rubber Brawler. Le mot « Giant » est interdit dans les noms de technique ; ici il ne figure que dans la description, et la fiche elle-même emploie « poing géant ». À soumettre à la revue PI D-06 ; formulation de repli : « un énorme poing de bandages » / « an enormous bandage fist ». Les surnoms « Le Poing Élastique » et « Le Sorcier du Néant » sont aussi à soumettre à D-06. La revue PI D-06 reste à faire avant publication.

## Historique

Note datée du 20/12/2026 ajoutée dans `docs/06-UX/alpha-ux.md` (en-tête, après la révision r2). Règle 8 de `strings.md` §1 mise à jour.
