# 11. Cas d'utilisation

## 11.1 Diagramme

```mermaid
flowchart LR
    J((Joueur))
    JP((Joueur payeur))
    AD((Administrateur))
    RB((Plateforme Roblox))

    subgraph Universal Battlegrounds
        UC01([UC-01 Lancer le jeu])
        UC02([UC-02 Choisir un combattant])
        UC03([UC-03 Rejoindre un combat via un disque])
        UC04([UC-04 Combattre])
        UC05([UC-05 Utiliser un dash])
        UC06([UC-06 Déclencher un ultime])
        UC07([UC-07 Vivre la fin de match et le MVP])
        UC08([UC-08 Équiper un cosmétique])
        UC09([UC-09 Utiliser une emote])
        UC10([UC-10 Acheter un cosmétique])
        UC11([UC-11 S'entraîner])
        UC12([UC-12 Régler les paramètres])
        UC13([UC-13 Consulter son profil])
        UC14([UC-14 Administrer un serveur])
    end

    J --- UC01 & UC02 & UC03 & UC08 & UC09 & UC11 & UC12 & UC13
    UC03 -. inclut .-> UC04
    UC04 -. étend .-> UC05
    UC04 -. étend .-> UC06
    UC03 -. inclut .-> UC07
    JP --- UC10
    UC10 --- RB
    UC01 --- RB
    AD --- UC14
```

## 11.2 Fiches de cas d'utilisation

Les scénarios détaillés figurent dans les fiches de fonctionnalités ; les cas d'utilisation les assemblent du point de vue du joueur.

| UC | Nom | Acteur principal | Préconditions | Scénario résumé | Postcondition | Fonctionnalités |
|---|---|---|---|---|---|---|
| UC-01 | Lancer le jeu | Joueur | Compte Roblox | Rejoindre → chargement des ressources et du profil → (tutoriel) → hub | Joueur dans le hub, profil verrouillé | NAV-001, NAV-013, PRG-001, SPD-001 |
| UC-02 | Choisir un combattant | Joueur | Dans le hub, hors file | Ouvrir Combattants → consulter → Équiper → réapparition | Combattant équipé et sauvegardé | NAV-003, CHR-001 |
| UC-03 | Rejoindre un combat via un disque | Joueur | Dans le hub | Monter sur un disque → file → décompte → arène → match → MVP → retour | Récompenses et statistiques sauvegardées | PVP-001 à 009, MVP-001/002, NAV-009 |
| UC-04 | Combattre | Joueur | En match, Training ou fosse | M1, lourd, garde, capacités, dash, ultime jusqu'au KO | Résultat du round | CBT-001 à 010, CHR-002 à 004 |
| UC-05 | Utiliser un dash | Joueur | État compatible | Appui Dash → classification → exécution | Cooldown du type démarré | DSH-001 à 004 |
| UC-06 | Déclencher un ultime | Joueur | Jauge pleine | Appui G → activation → cinématique ou échec | Jauge à 0 ou 25 | ULT-001, CBT-010 |
| UC-07 | Vivre la fin de match et le MVP | Participants | Match terminé | Annonce MVP → podium → animation → écran de fin | Retour au hub | MVP-001 à 004, NAV-009 |
| UC-08 | Équiper un cosmétique | Joueur | Objet possédé | Cosmétiques → onglet → prévisualiser → Équiper | Équipement sauvegardé | NAV-004, SKN-001, EMO-001, MVP-003 |
| UC-09 | Utiliser une emote | Joueur | Hors combat | Roue → emote → jouée, annulée par toute action | — | EMO-001/002 |
| UC-10 | Acheter un cosmétique | Joueur payeur | Objet non possédé | Boutique → Acheter → fenêtre Roblox → attribution | Objet possédé, sauvegardé | NAV-005, SHP-001 à 003 |
| UC-11 | S'entraîner | Joueur | Dans le hub | Zone Training → mannequins → options | — (aucune récompense) | HUB-002 |
| UC-12 | Régler les paramètres | Joueur | — | Paramètres → modifier → effet immédiat → sauvegarde | Paramètres sauvegardés | NAV-006, AUD-002 |
| UC-13 | Consulter son profil | Joueur | Profil chargé | Profil → onglets | — | NAV-007, PRG-004/006 |
| UC-14 | Administrer un serveur | Administrateur | UserId autorisé | Commande → vérification → exécution | Action journalisée | ADM-001/002 |

---

# 12. User Stories

Format : *En tant que [acteur], je veux [action] afin de [bénéfice].* Les critères d'acceptation sont ceux des fonctionnalités référencées. Les estimations sont portées par les fonctionnalités (section 9) ; le découpage en tâches est fait dans le plan Agile.

| US | En tant que… | je veux… | afin de… | Fonctionnalité | MoSCoW |
|---|---|---|---|---|---|
| US-001 | nouveau joueur | voir un écran de chargement qui m'indique la progression | savoir que le jeu charge | FON-NAV-001 | Must |
| US-002 | nouveau joueur | un tutoriel de moins de 90 s que je peux passer | apprendre les bases sans perdre de temps | FON-NAV-013 | Should |
| US-003 | joueur | ouvrir tous les menus depuis le hub en une interaction | naviguer rapidement | FON-NAV-002 | Must |
| US-004 | joueur | consulter les capacités d'un combattant avant de l'équiper | choisir celui qui me correspond | FON-NAV-003 | Must |
| US-005 | joueur | changer de combattant dans le hub | varier mon style de jeu | FON-NAV-003, CHR-001 | Must |
| US-006 | joueur | prévisualiser un skin, une emote ou un MVP | savoir ce que j'obtiens avant d'équiper ou d'acheter | FON-NAV-004 | Must |
| US-007 | joueur | régler séparément les volumes et la qualité des effets | adapter le jeu à mon appareil et à mes goûts | FON-NAV-006 | Must |
| US-008 | joueur | voir mes PV, ma garde, ma jauge d'Éveil et mes cooldowns | prendre les bonnes décisions en combat | FON-NAV-008 | Must |
| US-009 | joueur | voir le détail du score MVP en fin de match | comprendre pourquoi un joueur est MVP | FON-NAV-009, MVP-001 | Must |
| US-010 | joueur mobile | des boutons tactiles larges et bien placés | combattre confortablement au pouce | FON-NAV-010 | Must |
| US-011 | joueur | verrouiller ma caméra sur un adversaire | suivre le combat et viser facilement | FON-CTL-001 | Must |
| US-012 | joueur | rejoindre un combat en marchant sur un disque | lancer une partie sans menu | FON-PVP-001 | Must |
| US-013 | joueur | voir combien de joueurs attendent et le décompte | savoir quand le combat commence | FON-PVP-002 | Must |
| US-014 | joueur | quitter une file simplement en descendant du disque | changer d'avis sans pénalité | FON-PVP-002 | Must |
| US-015 | joueur | jouer en 1v1 au meilleur des 3 rounds | prouver que je suis le meilleur | FON-PVP-006 | Must |
| US-016 | joueur | jouer en FFA jusqu'à 8 joueurs | vivre des combats chaotiques | FON-PVP-007 | Must |
| US-017 | joueur | jouer en 2v2 avec un coéquipier | combattre en équipe | FON-PVP-008 | Should |
| US-018 | joueur | gagner par forfait si mon adversaire quitte | ne pas perdre mon temps | FON-PVP-005 | Must |
| US-019 | joueur éliminé | regarder la suite du combat | rester impliqué | FON-PVP-009 | Should |
| US-020 | joueur | enchaîner 4 coups M1 fluides | faire des combos satisfaisants | FON-CBT-001 | Must |
| US-021 | joueur | briser la garde d'un adversaire passif | ne pas être bloqué indéfiniment | FON-CBT-002 | Must |
| US-022 | joueur | bloquer les attaques de face | me défendre | FON-CBT-003 | Must |
| US-023 | joueur expérimenté | contrer une attaque au bon moment | récompenser ma lecture du jeu | FON-CBT-004 | Should |
| US-024 | joueur | ressentir chaque impact (hit-stop, knockback, ragdoll) | que le combat soit percutant | FON-CBT-005 | Must |
| US-025 | joueur | que les coups touchent ce que je vois toucher | trouver le combat juste | FON-CBT-006 | Must |
| US-026 | joueur | être libéré d'un combo trop long | ne jamais mourir sans pouvoir agir | FON-CBT-008 | Must |
| US-027 | joueur | faire des combos aériens | approfondir mon jeu | FON-CBT-009 | Should |
| US-028 | joueur | dasher vers un adversaire pour l'engager | lancer un combo à distance | FON-DSH-002 | Must |
| US-029 | joueur | dasher en arrière pour me replier | sortir d'une situation dangereuse | FON-DSH-003 | Must |
| US-030 | joueur | dasher sur le côté pour esquiver | éviter une attaque | FON-DSH-004 | Must |
| US-031 | joueur | que chaque combattant ait un dash qui lui ressemble | sentir l'identité du personnage | FON-DSH (10.5.3) | Must |
| US-032 | joueur | jouer un combattant élastique au corps à corps | profiter d'un style accessible et spectaculaire | FON-CHR-002 | Must |
| US-033 | joueur | jouer un sorcier de l'espace qui contrôle la zone | jouer un style technique | FON-CHR-003 | Must |
| US-034 | joueur | jouer un assassin qui invoque des ombres | jouer un style mobile et sournois | FON-CHR-004 | Must |
| US-035 | joueur | déclencher un ultime cinématique quand ma jauge est pleine | vivre un moment fort | FON-ULT-001, CBT-010 | Must |
| US-036 | joueur ciblé | voir et entendre l'ultime adverse arriver | pouvoir l'esquiver | FON-ULT-001 | Must |
| US-037 | joueur | que mon combattant apparaisse et meure de façon unique | renforcer son identité | FON-SPD-001/002 | Must |
| US-038 | MVP | que tous voient ma célébration avec sa musique | être récompensé de ma performance | FON-MVP-002 | Must |
| US-039 | joueur | choisir ma célébration MVP | personnaliser mon moment de gloire | FON-MVP-003 | Must |
| US-040 | joueur | utiliser une roue de 8 emotes | m'exprimer rapidement | FON-EMO-001 | Must |
| US-041 | joueur | qu'une emote s'annule dès que j'agis | ne jamais être pénalisé par une emote | FON-EMO-002 | Must |
| US-042 | joueur | équiper un skin par combattant | personnaliser mon apparence | FON-SKN-001 | Must |
| US-043 | joueur | entendre des sons distincts pour chaque action | lire le combat à l'oreille | FON-AUD-001 | Must |
| US-044 | joueur | ne jamais perdre ma progression ni mes achats | avoir confiance dans le jeu | FON-PRG-001 | Must |
| US-045 | joueur | gagner de l'XP et monter de niveau | sentir que je progresse | FON-PRG-002 | Must |
| US-046 | joueur | progresser en maîtrise sur mon combattant préféré | débloquer des récompenses liées à lui | FON-PRG-003 | Should |
| US-047 | joueur | consulter mes statistiques | suivre mes performances | FON-PRG-004, NAV-007 | Must |
| US-048 | joueur | recevoir une récompense chaque jour de connexion | avoir une raison de revenir | FON-PRG-007 | Should |
| US-049 | joueur | gagner des Éclats en jouant | débloquer des cosmétiques sans payer | FON-PRG-008, SHP-002 | Must |
| US-050 | joueur payeur | acheter un cosmétique en Robux en toute sécurité | soutenir le jeu et me démarquer | FON-SHP-001 | Must |
| US-051 | joueur payeur | acheter un pass Supporter | soutenir les créateurs | FON-SHP-003 | Should |
| US-052 | joueur | m'entraîner sur des mannequins variés | apprendre les combos | FON-HUB-002 | Must |
| US-053 | joueur | me battre librement sans file | m'amuser immédiatement | FON-HUB-003 | Should |
| US-054 | administrateur | des commandes de test et de modération | tester vite et gérer les incidents | FON-ADM-001 | Must |
| US-055 | joueur honnête | que les tricheurs soient détectés et expulsés | jouer dans un environnement juste | FON-ADM-002 | Must |
| US-056 | joueur | des arènes lisibles et des impacts visibles sur le décor | que les combats soient spectaculaires | FON-HUB-004/005 | Must / Should |
