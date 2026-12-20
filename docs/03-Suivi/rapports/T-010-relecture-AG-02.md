# T-010 — Relecture game design (AG-02)

| Champ | Valeur |
|---|---|
| Tâche | T-010 (FON-CHR-001 à 003, FON-ULT-001) |
| Relecteur | AG-02 (contributeur) |
| Date | 18/12/2026 |
| Documents lus | CdCF `05-*` (FON-CHR-002/003, FON-ULT-001, RG-CHR-03, RG-ULT-01 à 06) ; `docs/05-Design/alpha-gameplay.md`, `alpha-config.md` §3 et §4, `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md` ; `T-010-preuves.md` ; `src/shared/Config/Fighters.luau` ; extraits de `Fighters/Runtime.luau` et `Registry.luau` |
| Code modifié | Aucun |

## 1. Verdict global

**Conforme, sous réserve de 4 corrections de cohérence documentaires et d'un écart mineur (I-4).** Aucune interprétation I-1 à I-7 n'exige de décision du propriétaire.

## 2. Conformité des kits (lecture de `Config/Fighters.luau`)

- Les 8 capacités et les 2 ultimes reprennent **toutes** les valeurs de `alpha-config.md` §3 et §4 : activations, durées, cooldowns, dégâts, portées, hitbox, réactions, drapeaux Blockable, Parryable et Unblockable, `CancelOnHit`, valeurs `[EQ-proposé]` (dont IC-02 : Rafale à 0,35 s, IC-03 : 1,55 s, IC-04 : Fracture, IC-10 : garde −25 une seule fois).
- Les ajouts de T-010 sont tous techniques ou des clés `[EQ-proposé]` déclarées (`ZoneStunDuration`, `GrabRangeTolerance` = tolérance RG-CBT-12, `CancelOnHit = "None"` pour le Pas du Néant, qui traduit « non annulable »). Aucun ne change une règle.
- Les clés d'assets suivent la casse du manifeste (`UB_Vfx_`, `UB_Sfx_`), alors que `alpha-assets.md` et les fiches écrivent `UB_VFX_` et `UB_SFX_`. Écart de forme entre documents, sans effet sur le jeu (**C-5**, correction de cohérence à faire dans les documents).
- Aucun cosmétique ne touche une clé de jeu : les `Assets` sont isolés des champs `[EQ]`. Aucune exigence d'équité n'est affectée.
- Réserve non liée aux interprétations : les critères sans test automatique (CA-CHR-002-1, -002-2, CA-CHR-003-3 affichage, CA-ULT-001-2, -001-3) restent à jouer en Studio (scénario §6 des preuves). Je ne les déclare pas passés.

## 3. Statut des interprétations I-1 à I-7

Légende : **Conforme** = déjà permis par les documents ; **Cohérence** = correction de documentation ou de test que je tranche (AG-02) ; **Décision** = à remonter au propriétaire.

| ID | Statut | Analyse | Action |
|---|---|---|---|
| I-1 | **Cohérence** (je tranche) | Les critères imposent la mesure au centre pour les capacités : TA-CHR-002-1 exige 29 studs touché, 31 studs manqué avec une portée de 30. Si on ajoutait la marge corps de T-009 (1,5 stud), la cible à 31 serait touchée et le critère échouerait. Les M1 (T-009) gardent la marge FON-CBT-006 (corps + 0,5). Le bord exact (≤) n'est exigé nulle part, donc « bord inclus » est acceptable. | Ajouter à `alpha-gameplay.md` §3.6 : « portées de capacité mesurées au centre de la cible (`Fighters.Tech.AbilityHurtboxMargin = 0`) ; bord inclus ; M1 : hurtbox corps + marge ». Pas d'assertion sur le bord (déjà fait). À revoir en playtest : une cible dont le corps chevauche l'anneau visible de 10 studs sans que son centre y soit n'est pas touchée (réglage `[EQ]` possible). |
| I-2 | **Cohérence** (je tranche, correction de ma fiche) | CA-CBT-008-1 exige que le stun ne dépasse jamais 3,0 s ± 0,05, pas qu'une libération se déclenche. Le VS-C1 de la fiche écrivait « Libération » : c'est une attente trop forte, qui dépend du rythme du joueur. Le combo réel plafonne à environ 2,85 s s'il démarre dès que le lanceur est libre : la protection est respectée sans libération. Le choix du test (marcher 7 studs avant le 1er M1) est légitime pour exercer la libération. | Reformuler VS-C1 : « temps bloqué ≤ 3,05 s dans tous les cas ; libération à 3,0 s si le premier M1 démarre au plus tôt environ 0,36 s après l'Orbe ». Garder le test actuel, ajouter un test « lancement immédiat : pas de dépassement ». Aucun changement de valeur `[EQ]`. |
| I-3 | **Conforme** (précision de fiche) | La fiche dit « dernier point libre » et, pour le Pas du Néant, « jamais dans un mur » (CA-CHR-003-2). Garder une marge d'un demi-corps (1 stud) est dans l'esprit. Effet limité : TA-CHR-002-3 se joue en terrain dégagé. | Ajouter une phrase à la fiche Rubber Brawler §2.4 : « le point libre garde la demi-largeur du corps (`Tech.HurtboxBodyRadius`) ». |
| I-4 | **Cohérence** (écart mineur à la fiche) | La fiche Implosion dit : cible verrouillée ≤ 40 studs, sinon **point visé** ramené à 40 studs. Le Remote `UltimateCast` ne porte que `aim` : le serveur choisit la cible la plus proche dans le cône de verrouillage (pas forcément la cible réellement verrouillée) et, sans cible, vise 40 studs droit devant (pas le point de la souris ou du viseur mobile). En 1v1 il n'y a qu'un adversaire, donc le comportement est équivalent ; l'écart se voit seulement avec plusieurs mannequins en Training ou si le joueur vise le sol autour de la cible. Le point reste calculé côté serveur, donc sûr. | Alpha : accepté tel quel. Avant la vague B (FFA, 2v2), demander à AG-00 d'ajouter au schéma `UltimateCast` un champ `point?` borné (comme `AbilityCast`) et une préférence pour la cible verrouillée côté client. À consigner comme dette dans le journal. |
| I-5 | **Conforme** | La fiche précise « stun maintenu, renouvelé toutes les 0,2 s, 1,5 s au plus » et « une cible en garde est attirée quand même, mais pas étourdie ». `ZoneStunDuration` 0,25 s n'est qu'une durée technique supérieure à l'intervalle de renouvellement. Les 3 coups de zone de 2 dégâts et la garde −25 une seule fois (IC-10) sont respectés. | Aucune. Point de vigilance pour AG-09 : vérifier que le renouvellement du stun (attackId `_Hold`, 0 dégât) ne compte pas comme coups supplémentaires de l'atténuation anti-combo (RG-CBT-17) ni dans la jauge d'Éveil. |
| I-6 | **Cohérence** (garde-fou, pas une mécanique) | RG-CHR-03 limite le changement au hub, hors file, toutes les 5 s. Refuser aussi hors état `Neutre` empêche de changer de kit au milieu d'une capacité, ce qui casserait les invariants serveur (capacité en cours d'un autre combattant). C'est une validation d'intention, pas une règle de jeu nouvelle, et elle ne pénalise pas le joueur (il suffit de reprendre le contrôle). | Faire inscrire par AG-00 la précision dans RG-CHR-03 (« et seulement si le combattant est libre de toute action »). Le message d'UI `not_ready` doit rester distinct du refus de délai (T-012). |
| I-7 | **Conforme** (placeholder) | RG-ULT-04 : caméra imposée au lanceur et à la cible seulement ; « secousses réduites » = zoom simple : respecté. La fiche prévoit à terme une trajectoire authored (`UB_Anim_*_Camera`, 150 f) : l'orbite 16 / 7 / 24 °/s est un repli technique, qui ne dépend d'aucune valeur d'équilibrage. | Aucune pour T-010. Remplacer l'orbite par l'animation de caméra quand AG-05 la livre. |

## 4. Corrections de cohérence à appliquer (hors code, AG-02 et AG-00)

| ID | Document | Correction | Qui |
|---|---|---|---|
| C-1 | `alpha-gameplay.md` §3.6 (I-1) | Mesure au centre pour les capacités, bord inclus | AG-02 |
| C-2 | `fighters/void-sorcerer.md` §5 (I-2) | Reformuler VS-C1 (plafond 3,0 s, libération conditionnelle) | AG-02 |
| C-3 | `fighters/rubber-brawler.md` §2.4 (I-3) | Marge d'un demi-corps sur le point libre | AG-02 |
| C-4 | RG-CHR-03 (I-6) | Préciser « combattant libre de toute action » | AG-00 (CdCF, changement approuvé) |
| C-5 | `alpha-assets.md` et fiches | Aligner la casse sur le manifeste (`UB_Vfx_`, `UB_Sfx_`) | AG-02 |

Je n'ai pas appliqué C-1 à C-5 : la demande portait sur la relecture et le périmètre de cette tâche exclut les fichiers `docs/05-Design/`. À faire sous une fiche dédiée si AG-00 le valide. La dette I-4 (champ `point?` de `UltimateCast`) est à tracer par AG-00.

## 5. Décisions requises du propriétaire

**Aucune.** Aucune interprétation ne change une valeur visible du jeu, une règle du CdCF ni l'équilibrage au-delà de ce qui est déjà `[EQ-proposé]`. La seule question de fond (I-4, avant le FFA) se traite par un ajout de schéma, qui relève de AG-00.

## 6. Scénarios testables pour AG-09

1. **I-1** : mannequin à 29 et 31 studs du Poing Fronde (fait). Ajouter : cible à 9 et 11 studs de l'impact du Ressort Météore (fait). Aucun test sur le bord exact.
2. **I-2** : (a) VS-C1 avec M1 dès la fin de l'Orbe : temps bloqué ≤ 3,05 s, pas de dépassement ; (b) avec marche de 7 studs : libération à 3,0 ± 0,05 s.
3. **I-3** : Ressort Météore vers un mur à 25 studs : le lanceur atterrit devant le mur, jamais derrière ni dedans (20 essais).
4. **I-4** : en Training avec 2 mannequins dans le cône, l'Implosion vise le plus proche ; sans mannequin, le point est à 40 studs droit devant ; le point ne bouge plus pendant l'activation.
5. **I-5** : cible en garde dans l'Orbe : attirée au centre, jamais en `Stun` ; garde −25 une seule fois ; coups de zone à +0,25 / +0,75 / +1,25 s.
6. **I-6** : `FighterSelect` pendant une capacité, un stun ou une garde : refus `not_ready`, aucun changement d'attribut ; après retour à `Neutre` et 5 s : accepté.
7. **I-7** : cinématique d'ultime : P1 et la cible voient l'orbite ; P2 voit la vue normale ; option « secousses réduites » : zoom seul.

```
Agent : AG-02
Tâche : T-010 (exigences : FON-CHR-001, FON-CHR-002, FON-CHR-003, FON-ULT-001, RG-CHR-03, RG-ULT-04)
Fichiers modifiés : docs/03-Suivi/rapports/T-010-relecture-AG-02.md (créé). Aucun code.
Tests exécutés et résultat : aucun (relecture documentaire ; les tests Lune de T-010 sont ceux de AG-04 : 365/0)
Preuves : docs/03-Suivi/rapports/T-010-relecture-AG-02.md
Statut proposé : prêt pour validation (relecture des kits conforme, 5 corrections de cohérence documentaires, aucune décision propriétaire)
Risques / points ouverts : I-4 (point de l'Implosion, schéma UltimateCast, avant le FFA) ; critères Studio non joués ; casse des clés d'assets entre docs et manifeste
Prochaine action : AG-00 valide C-1 à C-5 (fiche dédiée) ; AG-09 reprend les scénarios du §6
```
