# T-006 — Traitement des réserves R-01, R-03, R-04, R-05, R-08 (AG-02, 21/12/2026)

Consigne : section « Décision AG-00 du 21/12/2026 » de `docs/03-Suivi/taches/T-006.md`. Fichiers modifiés : `docs/05-Design/**` uniquement. Aucun code, aucun CdCF. Chemins abrégés : GP = `docs/05-Design/alpha-gameplay.md`, CFG = `docs/05-Design/alpha-config.md`, VS = `docs/05-Design/fighters/void-sorcerer.md`.

## R-03 (IC-11) : définition d'un appui, appuis pendant le verrou

| Emplacement | Avant | Après |
|---|---|---|
| GP §3.4 règle 4 | Verrou = « instant du 4ᵉ appui + 1,0 s » ; « Variante possible : une fenêtre de parade qui ne se rouvre pas avant 0,x s après un relâchement » ; pas de définition d'appui | Verrou posé à chaque appui au-delà du 3ᵉ dans les 1,0 s qui le précèdent : `ParryLockoutUntil` = max(valeur actuelle ; appui + `AntiSpamLockout`), comparé à `t_i`. Cinq puces : **Appui** (entrée en `Blocage` acceptée par le serveur, nouveau `t_g` ; intention refusée ou garde déjà tenue : ne comptent pas), **Datation** (arrivée au serveur, sans compensation de latence), **Appuis pendant le verrou** (comptés), **Portée du verrou** (parade seulement, jamais le blocage), **Raison**. « Variante possible » supprimée |
| CFG bloc `Parry` (commentaire) | « PROPOSITION NON APPLIQUÉE : absente du code, à valider par AG-00 (HYP-T006-02) » | « ... retenue par AG-00 le 20/12/2026 (HYP-T006-02), à appliquer sous T-018 », plus la définition d'appui, le max(...) et la portée du verrou. Valeurs des clés inchangées |
| GP §3.4, critères | TA-CBT-004-1 à 3 ; CA-CBT-004-1 série (b) sans mention des appuis pendant le verrou | **TA-CBT-004-4** ajouté (série (b) tenue 3 s : aucune parade après le 4ᵉ appui, y compris à 1,96 s ; garde tenue pendant le verrou : blocage normal). CA-CBT-004-1 renvoie à la règle 4 et à TA-CBT-004-4 |
| GP §11.1 | IC-11 rangée avant IC-09 ; proposition « verrou après plus de 3 appuis en 1,0 s » | IC-11 rangée après IC-10 (voir R-04) ; proposition complétée (appuis acceptés, appuis pendant le verrou comptés, max, parade seulement) |
| GP §2.2, §12 | « Anti-spam de parade (RG-CBT-07) » ; « TA-CBT-004-1 à 3 » | « (RG-CBT-07, IC-11) » ; « TA-CBT-004-1 à 4 » |

Vérification à la main de la raison : appuis à 0 / 0,32 / 0,64 / 0,96 s, verrou à 1,96 s au 4ᵉ ; le 5ᵉ (1,28 s) a 4 appuis dans (0,28 ; 1,28], verrou à 2,28 s ; le 6ᵉ (1,60 s) donne 2,60 s. Aucune fenêtre ne se rouvre.

Choix de rédaction à confirmer par AG-09 : la fenêtre glissante est lue comme « les 1,0 s qui précèdent l'appui, appui compris ». La consigne dit « au-delà du 3ᵉ en 1,0 s » sans préciser les bornes.

## R-05 : points de suspicion et cas (c)

| Emplacement | Avant | Après |
|---|---|---|
| GP §3.1 règle 1 | « ajoute un point de suspicion (FON-ADM-002) lorsque l'intervalle entre deux appuis est inférieur à 0,30 s » | Le refus ajoute les points de la catégorie « intention refusée » : `Security.Points.IntentRefused`, **2 points** `[EQ]`, si l'intervalle est < 0,30 s. **L'intervalle se mesure depuis l'appui M1 précédent reçu par le serveur, quel qu'ait été son sort** (accepté, mémorisé ou refusé), et non depuis le début du dernier coup |
| GP TA-CBT-001-3 (b) | « le second est refusé et la suspicion augmente » | « ... augmente de 2 points (`Security.Points.IntentRefused`) » |
| GP TA-CBT-001-3 (c) | « 5 M1 en 0,5 s : au plus un coup démarre par intervalle de 0,35 s, les autres sont refusés avec suspicion » | Instants d'envoi 0,00 / 0,10 / 0,20 / 0,30 / 0,40 s. **2 coups démarrés** (0,00 s et 0,35 s), **3 refus** (0,10, 0,30 et 0,40 s), **6 points** (3 × 2) ; le 0,20 s est mémorisé sans point. Détail par appui dans la spec |
| CFG §8.1 | (absente) | Ligne `Security.Points.IntentRefused` = 2 points `[EQ]` (la valeur existe déjà dans `Config/Security.luau`) |

Le résultat du cas (c) est le même si l'intervalle est mesuré depuis le dernier appui accepté ou mémorisé (0,10 ; 0,10 ; 0,20 s, tous < 0,30 s). Le choix de l'appui de référence est donc sans effet sur ce cas, mais il compte pour d'autres séquences (T-018 doit suivre la définition écrite).

## R-01 : `AimWallMargin`

| Emplacement | Avant | Après |
|---|---|---|
| CFG §8.1 | clé absente | `Fighters.Tech.AimWallMargin` = 1,5 stud, `[EQ-proposé T-010]` (décision S-05 d'AG-00, 20/12/2026) |
| GP §3.6 règle 4 | « Aucune capacité Alpha n'est `ignoreWalls`. » | Phrase ajoutée : le point visé de la Fracture et de l'Implosion s'arrête au premier obstacle, reculé de 1,5 stud ; cible hors de vue non verrouillable, candidat suivant, sinon point droit devant le lanceur, borné au mur |
| VS §2.4 (Fracture), ligne Déclenchement | « ... point visé ramené à 15 studs ; sur mobile, RG-NAV-10. » | Même texte, plus : arrêt au premier obstacle, recul de 1,5 stud, cible hors de vue (candidat suivant, sinon point droit devant, borné au mur) |
| VS §3 (Implosion), ligne Point | « ... Le point est figé : il ne suit pas la cible. » | Même texte, plus la même précision |

## R-04 : formulations

| Emplacement | Avant | Après |
|---|---|---|
| GP §2.1 (dernière phrase) | « Le tableau ci-dessus a 11 lignes ; le CdCF 10.0.3 compte 12 états car il sépare `Attaque` en deux. » | « 9 lignes pour 11 états (la dernière ligne réunit `Emote`, `Apparition`, `Mort`). Le tableau 10.0.3 du CdCF a 12 lignes pour ces 11 états, car il sépare `Attaque` en deux lignes » |
| GP TA-ETAT-1 | « les 12 états du CdCF 10.0.3, `Attaque` comptée en deux, × 8 entrées » | « 12 lignes (11 états) × 8 entrées = 96 cas ». Entrées : Bouger, M1, Lourd, Capacités, Bloquer, Dash, Ultime, Emote. M1 et Lourd comptés à part (comptés ensemble : 7 entrées, 84 cas). `Touchable` n'est pas une entrée |
| GP §11.1 | IC-11 avant IC-09 | IC-11 après IC-10 |

## R-08 : Training dans le hub, `SwapContexts`

| Emplacement | Avant | Après |
|---|---|---|
| GP §5 point 6 | « changement de combattant dans le hub seulement, hors file » | « ... dans le hub, zone Training comprise, hors file ... » ; phrase ajoutée sur les sources (FON-HUB-001, FON-NAV-003 A2) et sur `Fighters.Tech.SwapContexts` |
| CFG §8.2 | clé absente | `Fighters.Tech.SwapContexts` = `{ "Hub", "Training" }` |

## Statut des 5 livrables

Champ Statut de `alpha-gameplay.md`, `alpha-config.md`, `alpha-assets.md`, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` : remplacé par « ACCEPTÉ avec réserves (AG-00, 21/12/2026), voir `docs/03-Suivi/taches/T-006.md` » (pour `alpha-gameplay.md`, une mention des réserves traitées et en suspens est ajoutée).

## Points en suspens, non appliqués

- R-02 (blocs §3 et §4 de `alpha-config.md`) et R-06 (clés `Pvp.Arenas`) : non touchés, conformément à la consigne.
- R-07 : hors T-006.
- `Fighters.Tech.AimWallMargin` et `SwapContexts` existent déjà dans le code (d'après le contrôle AG-09) : aucune modification de code demandée. `AntiSpamMaxPresses` et `AntiSpamPressWindow` restent à créer sous T-018.
- Les lignes d'historique de `alpha-gameplay.md` (HYP-T006-02, point 3 de la liste des hypothèses) ne sont pas réécrites : elles restent exactes.
- Vérification documentaire ciblée AG-09 (points 1 à 5) à faire ensuite ; AG-00 aligne ensuite la fiche T-018.

## Bloc de fin

```
Agent : AG-02
Tâche : T-006 (réserves R-01, R-03, R-04, R-05, R-08 ; statut des 5 livrables)
Fichiers modifiés : docs/05-Design/alpha-gameplay.md, alpha-config.md, alpha-assets.md, fighters/rubber-brawler.md, fighters/void-sorcerer.md ; docs/03-Suivi/rapports/T-006-reserves-AG-02.md ; docs/03-Suivi/taches/T-006.md (historique seulement)
Tests exécutés et résultat : relecture documentaire et recalcul à la main (série (b) de la parade, cas (c) du M1) ; aucun test automatique (livrable documentaire)
Preuves : ce rapport
Statut proposé : prêt pour vérification AG-09 puis levée des réserves par AG-00
Risques / points ouverts : bornes de la fenêtre glissante (appui compris) et appui de référence de l'intervalle M1 à confirmer ; R-02 et R-06 en réserve
Prochaine action : AG-09 vérifie les points 1 à 5 ; AG-00 lève les réserves et aligne T-018
```
