# Table des chaînes de l'Alpha (EN / FR)

| Champ | Valeur |
|---|---|
| Tâche | T-007 (AG-08) |
| Exigences | RG-GEN-08, D-01 (anglais par défaut, français) |
| Cible de code | `src/shared/Strings.luau` (module `ReplicatedStorage.Shared.Strings`), généré ou recopié depuis ce fichier |
| Statut | NON TESTÉ, proposé pour validation |

## 1. Règles de conversion vers Luau

1. Une ligne de tableau = une entrée. La colonne `Clé` devient la clé et `EN` / `FR` les valeurs : `Strings.EN["loading.play"] = "PLAY"`.
2. Les clés sont en minuscules, avec des points pour séparer les niveaux et des `_` dans les mots. Les clés ne sont jamais affichées.
3. Les variables s'écrivent `{nom}`. Le code les remplace avec `Strings.format(key, {nom = valeur})`. Une variable absente laisse `{nom}` visible : AG-09 peut le détecter en test.
4. Aucune chaîne ne contient de `|`. Les guillemets typographiques français « » sont autorisés (UTF-8).
5. Langue choisie au démarrage : `Player.LocaleId` qui commence par `fr` donne FR, sinon EN (D-01). Le paramètre `Langue` (Paramètres) la remplace ensuite. Une clé absente en FR retombe sur EN, puis sur la clé elle-même.
6. Les nombres sont formatés par le code : séparateur décimal `.` en EN et `,` en FR ; espace avant `%` et `s` en FR (déjà dans les chaînes).
7. Les prix en Robux ne sont jamais écrits ici (RG-NAV-08) : `{price}` vient de `MarketplaceService:GetProductInfo`.
8. Les noms, surnoms, archétypes et descriptions des combattants viennent des fiches `docs/05-Design/fighters/*.md` (T-006), remplis le 20/12/2026 (T-012, AN-04). Les descriptions de capacités ne citent aucun chiffre `[EQ]` (dégâts, portées, durées, cooldowns) : ils vivent en configuration et changent. Les libellés `hud.slot.*` et `touch.*` restent génériques (emplacements communs à tous les combattants).
9. Les textes FR sont en moyenne 25 % plus longs : les maquettes de `alpha-ux.md` sont dimensionnées pour le FR.

Exemple de module attendu (pour AG-04, structure seulement) :

```lua
-- ReplicatedStorage.Shared.Strings (généré depuis docs/06-UX/strings.md)
return {
	EN = { ["loading.play"] = "PLAY", --[[ ... ]] },
	FR = { ["loading.play"] = "JOUER", --[[ ... ]] },
}
```

## 2. Commun

| Clé | EN | FR |
|---|---|---|
| common.close | Close | Fermer |
| common.back | Back | Retour |
| common.confirm | Confirm | Confirmer |
| common.cancel | Cancel | Annuler |
| common.retry | Retry | Réessayer |
| common.loading | Loading… | Chargement… |
| common.saving | Saving… | Enregistrement… |
| common.please_wait | Please wait… | Patientez… |
| common.placeholder_value | — | — |
| common.coming_soon | Coming soon | Bientôt |
| common.yes | Yes | Oui |
| common.no | No | Non |
| common.on | On | Activé |
| common.off | Off | Désactivé |
| common.new_badge | New | Nouveau |
| common.request_timeout | The server did not respond. Please try again. | Le serveur n'a pas répondu. Veuillez réessayer. |
| common.error_generic | Something went wrong. Please try again. | Une erreur est survenue. Veuillez réessayer. |
| common.seconds | {s}s | {s} s |

## 3. Chargement (E-01)

| Clé | EN | FR |
|---|---|---|
| loading.step_assets | Loading assets | Chargement des ressources |
| loading.step_profile | Loading profile | Chargement du profil |
| loading.step_counter | Step {n}/2 | Étape {n}/2 |
| loading.percent | {p}% | {p} % |
| loading.play | PLAY | JOUER |
| loading.skip | Skip | Passer |
| loading.auto_start | Starting in {s}s | Démarrage dans {s} s |
| loading.profile_retry | Your data could not be loaded. Retrying… ({n}/3) | Vos données n'ont pas pu être chargées. Nouvelle tentative… ({n}/3) |
| loading.kick_data_unavailable | Data unavailable, please try again in a few minutes. | Données indisponibles, réessayez dans quelques minutes. |
| loading.tip_1 | Tip: dash toward an opponent to close the distance. | Astuce : dashez vers un adversaire pour réduire la distance. |
| loading.tip_2 | Tip: a heavy attack breaks guard. | Astuce : une attaque lourde brise la garde. |
| loading.tip_3 | Tip: dash sideways to dodge an attack. | Astuce : dashez sur le côté pour esquiver une attaque. |

## 4. Choix de la touche de dash (E-02, D-13)

| Clé | EN | FR |
|---|---|---|
| dashkey.title | Choose your dash key | Choisissez votre touche de dash |
| dashkey.body | You can change it at any time in Settings. | Vous pourrez la modifier à tout moment dans les Paramètres. |
| dashkey.option_e | E | E |
| dashkey.option_e_hint | Recommended for AZERTY keyboards | Conseillé pour les claviers AZERTY |
| dashkey.option_q | Q | Q |
| dashkey.option_q_hint | Common on QWERTY keyboards | Courant sur les claviers QWERTY |
| dashkey.saved | Dash key: {key} | Touche de dash : {key} |

## 5. Hub (E-03)

| Clé | EN | FR |
|---|---|---|
| hub.menu.fighters | Fighters | Combattants |
| hub.menu.cosmetics | Cosmetics | Cosmétiques |
| hub.menu.shop | Shop | Boutique |
| hub.menu.profile | Profile | Profil |
| hub.menu.settings | Settings | Paramètres |
| hub.menu.supporter | Supporter | Supporter |
| hub.header.level | Lv. {n} | Niv. {n} |
| hub.header.xp | {cur} / {max} XP | {cur} / {max} XP |
| hub.header.shards | {n} Shards | {n} Éclats |
| hub.header.fighter | Fighter: {name} | Combattant : {name} |
| hub.prompt.open | Open | Ouvrir |
| hub.zone.safe | Safe zone | Zone sûre |
| hub.zone.training | Training zone | Zone d'entraînement |
| hub.zone.pit | The Pit: free combat | La Fosse : combat libre |
| hub.zone.pit_locked | You can't leave while fighting ({s}s) | Impossible de sortir en plein combat ({s} s) |
| hub.menus_locked_match | Not available during a match | Indisponible pendant un match |

## 6. Combattants (E-04)

| Clé | EN | FR |
|---|---|---|
| fighters.title | Fighters | Combattants |
| fighters.equipped | Equipped | Équipé |
| fighters.equip | Equip | Équiper |
| fighters.equipping | Equipping… | Équipement… |
| fighters.equip_success | {name} equipped | {name} équipé |
| fighters.difficulty | Difficulty | Difficulté |
| fighters.archetype | Archetype | Archétype |
| fighters.abilities | Abilities | Capacités |
| fighters.ultimate | Ultimate | Ultime |
| fighters.key | Key: {key} | Touche : {key} |
| fighters.locked_queue | Leave the queue to change fighter | Quittez la file pour changer de combattant |
| fighters.wait_cooldown | Wait {s}s before changing fighter | Patientez {s} s avant de changer de combattant |
| fighters.locked_soon | This fighter is coming soon | Ce combattant arrive bientôt |
| fighters.empty | No fighters available. | Aucun combattant disponible. |
| fighters.error_load | Fighters could not be loaded. | Les combattants n'ont pas pu être chargés. |
| fighters.select_hint | Select a fighter to see details | Sélectionnez un combattant pour voir le détail |
| fighter.rubber_brawler.name | Rubber Brawler | Rubber Brawler |
| fighter.rubber_brawler.nickname | The Elastic Fist | Le Poing Élastique |
| fighter.rubber_brawler.archetype | Elastic brawler, close range and reach | Bagarreur élastique, corps à corps et allonge |
| fighter.rubber_brawler.description | Elastic brawler in docker gear. Stretches his bandaged arms to strike from afar and grab foes. | Bagarreur élastique en tenue de docker. Étire ses bras bandés pour frapper de loin et saisir ses adversaires. |
| fighter.rubber_brawler.ability1.name | Sling Fist | Poing Fronde |
| fighter.rubber_brawler.ability2.name | Spring Barrage | Rafale Caoutchouc |
| fighter.rubber_brawler.ability3.name | Elastic Grapple | Grappin Élastique |
| fighter.rubber_brawler.ability4.name | Meteor Spring | Ressort Météore |
| fighter.rubber_brawler.ultimate.name | Colossus Fist | Poing Colosse |
| fighter.rubber_brawler.ability1.desc | Launches a stretched fist in a straight line and knocks the target back. | Lance un poing étiré en ligne droite et repousse la cible. |
| fighter.rubber_brawler.ability2.desc | Rapid piston punches in a cone. Wears down guard. | Rafale de coups de piston en cône. Entame la garde. |
| fighter.rubber_brawler.ability3.desc | Grabs a foe with both arms, then headbutts. Cannot be blocked. | Saisit un adversaire à deux bras, puis coup de tête. Ne peut pas être bloqué. |
| fighter.rubber_brawler.ability4.desc | Leaps and slams the ground, knocking down nearby foes. | Bondit et écrase le sol, ce qui projette à terre les ennemis proches. |
| fighter.rubber_brawler.ultimate.desc | Bandages coil into a giant fist that crushes one target. Cannot be blocked. | Les bandages forment un poing géant qui écrase une cible. Ne peut pas être bloqué. |
| fighter.void_sorcerer.name | Void Sorcerer | Void Sorcerer |
| fighter.void_sorcerer.nickname | The Sorcerer of the Void | Le Sorcier du Néant |
| fighter.void_sorcerer.archetype | Space manipulator, mid-range zone control | Manipulateur de l'espace, contrôle de zone à moyenne portée |
| fighter.void_sorcerer.description | Space manipulator in a starry coat. Pulls, pushes and teleports to control the fight. | Manipulateur de l'espace en manteau étoilé. Attire, repousse et se téléporte pour contrôler le combat. |
| fighter.void_sorcerer.ability1.name | Pull Orb | Orbe d'Attraction |
| fighter.void_sorcerer.ability2.name | Repulse Wave | Onde de Répulsion |
| fighter.void_sorcerer.ability3.name | Void Step | Pas du Néant |
| fighter.void_sorcerer.ability4.name | Fracture | Fracture |
| fighter.void_sorcerer.ultimate.name | Implosion | Implosion |
| fighter.void_sorcerer.ability1.desc | Throws an orb that pulls foes to its center and stuns them. | Lance un orbe qui attire les ennemis en son centre et les étourdit. |
| fighter.void_sorcerer.ability2.desc | Shockwave around you that pushes foes away. | Onde de choc autour de vous qui repousse les ennemis. |
| fighter.void_sorcerer.ability3.desc | Teleports forward. Behind a foe, your next basic hit is stronger. | Téléportation vers l'avant. Dans le dos d'un ennemi, votre prochain coup simple est renforcé. |
| fighter.void_sorcerer.ability4.desc | Marks the ground; after a delay it ruptures and launches foes upward. | Marque le sol ; après un délai, il se fracture et projette les ennemis en l'air. |
| fighter.void_sorcerer.ultimate.desc | Collapses space on a target area. Cannot be blocked; leave the circle to dodge it. | Replie l'espace sur une zone. Ne peut pas être bloqué ; sortez du cercle pour l'éviter. |
| fighter.shade_lord.name | Shade Lord | Shade Lord |

## 7. Paramètres (E-05)

| Clé | EN | FR |
|---|---|---|
| settings.title | Settings | Paramètres |
| settings.tab.audio | Audio | Audio |
| settings.tab.video | Video | Vidéo |
| settings.tab.controls | Controls | Contrôles |
| settings.tab.language | Language | Langue |
| settings.volume_master | Master volume | Volume général |
| settings.volume_sfx | Sound effects | Effets sonores |
| settings.volume_music | Ambient music | Musique d'ambiance |
| settings.volume_mvp | MVP music | Musiques MVP |
| settings.volume_emotes | Other players' music emotes | Emotes musicales des autres joueurs |
| settings.vfx_quality | Visual effects quality | Qualité des effets visuels |
| settings.vfx_auto | Auto | Auto |
| settings.vfx_low | Low | Bas |
| settings.vfx_medium | Medium | Moyen |
| settings.vfx_high | High | Élevé |
| settings.camera_shake | Camera shake | Secousses de caméra |
| settings.shake_on | On | Activées |
| settings.shake_reduced | Reduced | Réduites |
| settings.shake_off | Off | Désactivées |
| settings.flash_reduction | Reduce flashes | Réduction des flashs |
| settings.show_damage | Show damage numbers | Afficher les dégâts |
| settings.show_perf | Show ping and FPS | Afficher ping et FPS |
| settings.dash_key | Dash key (PC) | Touche de dash (PC) |
| settings.touch_opacity | Touch button opacity | Opacité des boutons tactiles |
| settings.language | Language | Langue |
| settings.lang_en | English | English |
| settings.lang_fr | Français | Français |
| settings.saved | Settings saved | Paramètres enregistrés |
| settings.save_error | Settings could not be saved. They are kept for this session. | Les paramètres n'ont pas pu être enregistrés. Ils restent actifs pour cette session. |
| settings.value_percent | {p}% | {p} % |

## 8. Pass Supporter (E-06, FON-SHP-003, A-04)

| Clé | EN | FR |
|---|---|---|
| supporter.title | Supporter Pass | Pass Supporter |
| supporter.body | Support the creators and stand out in the hub. | Soutenez les créateurs et démarquez-vous dans le hub. |
| supporter.benefit_title | "Supporter" title under your name | Titre « Supporter » sous votre nom |
| supporter.benefit_aura | Golden aura in the hub | Aura dorée dans le hub |
| supporter.no_advantage | Cosmetic only: no combat advantage. | Cosmétique uniquement : aucun avantage en combat. |
| supporter.buy | Buy for {price} | Acheter pour {price} |
| supporter.owned | Owned | Possédé |
| supporter.pending | Confirming purchase… | Confirmation de l'achat… |
| supporter.thanks | Thank you for your support! | Merci pour votre soutien ! |
| supporter.confirm_delayed | Purchase received. Your benefits will appear shortly. | Achat reçu. Vos avantages apparaîtront sous peu. |
| supporter.price_unavailable | Price unavailable | Prix indisponible |
| supporter.title_tag | Supporter | Supporter |

## 9. Disques et file (E-07, FON-PVP-001/002)

| Clé | EN | FR |
|---|---|---|
| disc.mode_1v1 | 1V1 | 1V1 |
| disc.mode_2v2 | 2V2 | 2V2 |
| disc.mode_ffa | FFA | FFA |
| disc.mode_ranked | RANKED | CLASSÉ |
| disc.count | {n}/{max} | {n}/{max} |
| disc.state.free | Step on to join | Montez pour rejoindre |
| disc.state.waiting | Waiting for an opponent | En attente d'un adversaire |
| disc.state.countdown | Starting in {s} | Début dans {s} |
| disc.state.arena_wait | Arena busy — position {n} | Arène occupée — position {n} |
| disc.state.launch | Launching! | Lancement ! |
| disc.state.soon | Coming soon | Bientôt |
| disc.full | Disc full | Disque complet |
| queue.banner_waiting | Waiting for an opponent… {n}/{max} | En attente d'un adversaire… {n}/{max} |
| queue.leave_hint | Step off the disc to leave | Descendez du disque pour quitter |
| queue.countdown_cancelled | Countdown cancelled | Décompte annulé |
| queue.arena_wait | Arena busy — position {n} | Arène occupée — position {n} |
| queue.long_wait | Try the Pit or Training while you wait | Essayez la Fosse ou l'entraînement en attendant |
| queue.not_ready | You can't join while respawning | Impossible de rejoindre pendant l'apparition |

## 10. Match et HUD (E-08 à E-10)

| Clé | EN | FR |
|---|---|---|
| match.loading_arena | Loading arena… | Chargement de l'arène… |
| match.fight | FIGHT! | COMBAT ! |
| match.round | ROUND {n} | ROUND {n} |
| match.round_winner | ROUND {n} — {name} | ROUND {n} — {name} |
| match.round_draw | ROUND {n} — Draw, round replayed | ROUND {n} — Égalité, round rejoué |
| match.time_up | TIME! | TEMPS ! |
| match.opponent_left | Your opponent left. Victory by forfeit. | Votre adversaire est parti. Victoire par forfait. |
| match.reset_disabled | Reset is disabled during a match | La réinitialisation est désactivée en match |
| hud.ultimate_ready | ULTIMATE READY | ULTIME PRÊT |
| hud.guard_broken | GUARD BROKEN | GARDE BRISÉE |
| hud.parry | PARRY! | PARADE ! |
| hud.combo | {n} HITS | {n} COUPS |
| hud.ko_env | {name} was knocked out | {name} est K.O. |
| hud.perf | {ping} ms · {fps} FPS | {ping} ms · {fps} FPS |
| hud.slot.heavy | Heavy | Lourd |
| hud.slot.dash | Dash | Dash |
| hud.slot.ability1 | Ability 1 | Capacité 1 |
| hud.slot.ability2 | Ability 2 | Capacité 2 |
| hud.slot.ability3 | Ability 3 | Capacité 3 |
| hud.slot.ability4 | Ability 4 | Capacité 4 |
| hud.slot.ultimate | Ultimate | Ultime |

## 11. Boutons tactiles (E-10, FON-NAV-010)

| Clé | EN | FR |
|---|---|---|
| touch.attack | Attack | Attaque |
| touch.heavy | Heavy | Lourd |
| touch.guard | Guard | Garde |
| touch.dash | Dash | Dash |
| touch.jump | Jump | Saut |
| touch.run | Run | Course |
| touch.target | Target | Cible |
| touch.ultimate | Ultimate | Ultime |

## 12. Training (E-11, FON-HUB-002)

| Clé | EN | FR |
|---|---|---|
| training.title | Training | Entraînement |
| training.toggle_panel | Training options | Options d'entraînement |
| training.instant_cd | Instant cooldowns | Recharges instantanées |
| training.full_awakening | Full Awakening gauge | Jauge d'Éveil pleine |
| training.show_hitboxes | Show hitboxes | Afficher les hitboxes |
| training.combo | Combo: {n} | Combo : {n} |
| training.damage | Damage: {n} | Dégâts : {n} |
| training.reset_note | Options reset when you leave the zone | Les options sont réinitialisées à la sortie de la zone |
| training.no_rewards | No rewards in Training | Aucune récompense en entraînement |
| training.dummy.static | Static dummy | Mannequin statique |
| training.dummy.blocker | Blocker | Bloqueur |
| training.dummy.counter | Counter-attacker | Contre-attaquant |
| training.dummy.mobile | Mobile | Mobile |
| training.dummy.dodger | Dodger | Esquiveur |
| training.dummy.damage | {n} dmg | {n} dégâts |

## 13. Cérémonie MVP et fin de partie (E-12, E-13)

| Clé | EN | FR |
|---|---|---|
| mvp.label | MVP | MVP |
| mvp.banner | MVP — {name} — {fighter} | MVP — {name} — {fighter} |
| mvp.skip | Skip | Passer |
| end.victory | VICTORY | VICTOIRE |
| end.defeat | DEFEAT | DÉFAITE |
| end.draw | DRAW | MATCH NUL |
| end.forfeit_win | VICTORY BY FORFEIT | VICTOIRE PAR FORFAIT |
| end.forfeit_loss | DEFEAT (LEFT) | DÉFAITE (ABANDON) |
| end.col.player | Player | Joueur |
| end.col.fighter | Fighter | Combattant |
| end.col.ko | KOs | KO |
| end.col.assists | Assists | Assist. |
| end.col.damage_dealt | Damage | Dégâts |
| end.col.damage_blocked | Blocked | Bloqués |
| end.col.mvp_score | MVP score | Score MVP |
| end.mvp_tag | MVP | MVP |
| end.mvp_rule_1v1 | In 1v1, the MVP is the winner. | En 1v1, le MVP est le vainqueur. |
| end.mvp_detail | MVP score detail | Détail du score MVP |
| end.mvp_formula | {ko}×KO + {assist}×assists + {dmg}×damage + {block}×blocked + {win}×win + {surv}×survival | {ko}×KO + {assist}×assist. + {dmg}×dégâts + {block}×bloqués + {win}×victoire + {surv}×survie |
| end.rewards | Rewards | Gains |
| end.xp | +{n} XP | +{n} XP |
| end.shards | +{n} Shards | +{n} Éclats |
| end.level_up | LEVEL {n}! | NIVEAU {n} ! |
| end.no_rewards_short | No rewards: match too short | Aucune récompense : match trop court |
| end.rewards_halved | Rewards halved: same opponent too often | Récompenses divisées par 2 : même adversaire trop souvent |
| end.rewards_forfeit | Forfeit victory: rewards halved | Victoire par forfait : récompenses divisées par 2 |
| end.return | Return to hub | Retour au hub |
| end.auto_return | Returning in {s}s | Retour dans {s} s |
| end.results_loading | Loading results… | Chargement des résultats… |
| end.results_error | Results could not be displayed. | Les résultats n'ont pas pu être affichés. |

## 14. Messages serveur (expulsion, refus)

Le serveur choisit la langue avec le `LocaleId` du joueur (règle 5) avant d'appeler `Player:Kick(message)`.

| Clé | EN | FR |
|---|---|---|
| server.kick_data_unavailable | Data unavailable, please try again in a few minutes. | Données indisponibles, réessayez dans quelques minutes. |
| server.kick_outdated_server | This server is out of date. Please rejoin. | Ce serveur n'est plus à jour. Reconnectez-vous. |
| server.rejected_not_owned | Item not owned | Objet non possédé |
| server.rejected_state | Action not available right now | Action indisponible pour le moment |
