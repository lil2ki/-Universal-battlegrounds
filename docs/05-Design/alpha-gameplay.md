# Spécification jouable de l'Alpha : combat, dash, combattants, ultimes, 1v1, MVP simple

| Champ | Valeur |
|---|---|
| Tâche | T-006 (AG-02) ; contributeur AG-01 (critères d'acceptation) |
| Exigences | FON-CBT-001 à 008, FON-CBT-010, FON-DSH-001 à 004, FON-CHR-001 à 003, FON-ULT-001, FON-PVP-001 à 006, FON-MVP-001, FON-MVP-002 |
| Statut | NON TESTÉ, prêt pour validation AG-00 après relecture AG-09 |
| Date | 15/12/2026 |
| Sources | CdCF `04-*` (10.4, 10.5), `05-*` (10.6, 10.7), `06-*` (10.9, 10.10), `03-*` (10.0.2, 10.0.3, FON-CTL-001), `10-*` (ENF, CTR-PI, RSK) |
| Documents liés | `alpha-config.md` (valeurs), `fighters/rubber-brawler.md`, `fighters/void-sorcerer.md`, `alpha-assets.md` |

## 0. Conventions

- **Valeurs.** Toute valeur chiffrée est notée avec sa clé de configuration entre crochets, par exemple « 0,45 s `[Combat.M1.HitStun]` ». Le code lit la clé et ne connaît jamais la valeur (RG-CHR-06, ENF-MNT-004).
- **Temps.** t = 0 est l'instant où le serveur accepte l'intention. Le client lance l'animation localement dès l'appui (ENF-PERF-007). Les frames sont indiquées à 60 FPS, pour l'animation seulement : 0,05 s = 3 f, 0,10 s = 6 f, 0,15 s = 9 f, 0,20 s = 12 f, 0,25 s = 15 f, 0,35 s = 21 f, 0,45 s = 27 f, 0,50 s = 30 f, 1,0 s = 60 f.
- **Autorité.** Le client envoie des intentions (action, direction, cible visée). Le serveur valide l'état, le cooldown et la portée, puis décide du résultat (RG-GEN-01, RG-CBT-11, ENF-SEC-001).
- **Durée d'une capacité.** La « Durée » du tableau 10.6.1 du CdCF est le temps total pendant lequel le lanceur est occupé, **activation comprise** (point P-07). Le cooldown démarre à la fin de cette durée (RG-CHR-09).
- **Marqueurs.** `[EQ]` : valeur du CdCF. `[EQ-proposé]` : valeur proposée par AG-02. `IC-xx` : incohérence du CdCF levée par une proposition (§11). `P-xx` : point ouvert (§11).
- **Critères d'acceptation.** Les critères du CdCF (`CA-…`) sont repris tels quels. Les critères ajoutés sont notés `TA-<exigence>-n` (test Alpha). Sauf mention contraire, ils se jouent en Training, sur un mannequin Statique, sans latence simulée.

## 1. Périmètre de l'Alpha

| Inclus | Exclus (vague B ou C) |
|---|---|
| M1, lourde, garde, **parade** (A-05), réactions, hitbox, PV et KO, anti-combo, jauge d'Éveil | Combos aériens FON-CBT-009 (A-05) : `Combat.Features.AirCombosEnabled = false` |
| Dash : 3 types plus le dash aérien | Perfect Dash FON-DSH-005 (V2) |
| Rubber Brawler et Void Sorcerer, 4 capacités et 1 ultime chacun | Shade Lord FON-CHR-004 |
| Cadre d'ultime cinématique | Transformations FON-ULT-002 (V2) |
| 1v1 via disque, file, arène, rounds, déconnexions | FFA (A-07), 2v2, spectateur |
| MVP 1v1 = vainqueur ; cérémonie avec l'animation par défaut (A-06) | Catalogue MVP (FON-MVP-003), contenu premium (FON-MVP-004), musique MVP |

**Nombre de capacités (IC-01, corrigé par AG-00).** Chaque combattant a **4 capacités** (slots `Ability1` à `Ability4`, touches 1 à 4) et **1 ultime** (slot `Ultimate`, touche G), comme l'impose le CdCF (FON-CHR-001, 05-* l. 22). Chaque capacité renseigne tous les champs du tableau 10.6.1 et respecte RG-CHR-04 à RG-CHR-10.

## 2. États du combattant (CdCF 10.0.3)

### 2.1 État principal

Le serveur tient **un seul** état principal par combattant. Le tableau 10.0.3 du CdCF s'applique tel quel. Les précisions ci-dessous servent à le coder.

| État | Sous-phases | Sortie |
|---|---|---|
| `Neutre` | — | Selon l'entrée ou le coup reçu |
| `Attaque` | `Startup` (démarrage ou activation), `Active`, `Recovery` | Fin de récupération → `Neutre` ; coup reçu en `Startup` → `Stun` ; dash en `Recovery` d'un M1 → `Dash` |
| `Blocage` | — | Relâchement → `Neutre` ; garde brisée → `Stun` |
| `Dash` | — | Fin → `Neutre`, ou `Attaque` (frappe d'élan) ; coup reçu hors invulnérabilité → `Stun` |
| `Stun` | `Flinch`, `Stun`, `Knockback` (déplacement forcé), `Grabbed` (saisi) | Fin du minuteur → `Neutre` ; réaction ragdoll → `Ragdoll` |
| `Ragdoll` | — | Fin → `Relevé` |
| `Relevé` | — | Après 0,4 s `[Combat.Reactions.WakeUpDuration]` → `Neutre` avec invulnérabilité de 0,5 s `[Combat.Reactions.WakeUpInvulnerability]` |
| `Cinématique` | — | Fin de la cinématique → `Neutre` (lanceur) ou `Relevé` (cible) |
| `Emote`, `Apparition`, `Mort` | — | Selon 10.0.3 |

Le knockback et la saisie sont des sous-phases de `Stun` : la cible ne peut pas agir, comme dans le tableau 10.0.3.

### 2.2 Drapeaux orthogonaux (minuteurs serveur)

Ils s'ajoutent à l'état principal. Chacun est un instant de fin, en temps serveur.

| Drapeau | Effet | Posé par |
|---|---|---|
| `InvulnerableUntil` | Aucun coup ne s'applique (ni dégâts, ni réaction, ni garde) | Relevé, libération, dash latéral, fin d'ultime |
| `UngrabbableUntil` | Les attaques `IsGrab` l'ignorent | Libération (RG-CBT-18) |
| `AntiRagdollUntil` | Une réaction ragdoll devient un flinch de 0,2 s `[Combat.Reactions.AntiReRagdollFlinch]`, sans knockback | Fin de relevé (RG-CBT-19) |
| `ParryLockoutUntil` | Pas de parade possible ; le blocage normal fonctionne | Anti-spam de parade (RG-CBT-07) |
| `M1EndLagUntil` | M1 refusé, le reste autorisé | 4ᵉ coup M1 |
| `BackstabBuffUntil` | Prochain M1 ×1,5 | Pas du Néant (Void Sorcerer) |
| `AirDashUsed` | Dash aérien refusé jusqu'à l'atterrissage | Dash aérien |
| `Cooldowns[action]` | Action refusée | Toutes les actions à cooldown |

### 2.3 Entrées acceptées par état

Le tableau 10.0.3 fait foi, avec deux précisions :
- **Annulation de récupération.** Pendant la `Recovery` d'un **M1** : capacités, ultime et dash sont acceptés et coupent la récupération. Pendant la `Recovery` d'une lourde ou d'une capacité : rien n'est accepté (IC-08). `[Dash.CancelableFrom]`
- **Buffer M1.** Un appui M1 est mémorisé s'il arrive au plus 0,2 s `[Combat.M1.InputBuffer]` avant la fin de la récupération du coup en cours. Il s'exécute à la fin de cette récupération. Un appui plus précoce est ignoré.

**Critères d'acceptation**
- TA-ETAT-1 — Pour chaque état du tableau 10.0.3, une intention interdite (par exemple « capacité » en `Stun`) est refusée par le serveur et ne produit aucun effet (test Lune sur la table des transitions, 12 états × 8 entrées).
- TA-ETAT-2 — Un combattant n'est jamais dans deux états principaux à la fois (assertion serveur journalisée pendant TS-FON-02).

## 3. Combat

### 3.1 FON-CBT-001 — M1 et combo

**Chronologie d'un coup** (cadence 0,35 s = 21 f) :

| Phase | Début | Fin | Clé |
|---|---|---|---|
| Démarrage (avancée scriptée de 1 stud) | 0,00 | 0,10 | `Combat.M1.Startup`, `Combat.M1.StepForward` |
| Actif (hitbox évaluée) | 0,10 | 0,20 | `Combat.M1.Active` |
| Récupération | 0,20 | 0,35 | `Combat.M1.Recovery` |

**Règles**
1. Le serveur accepte un M1 si l'état est `Neutre`, `Recovery` d'un M1 ou fin de dash offensif (§4.2), si `M1EndLagUntil` est passé, et si au moins 0,30 s `[Combat.M1.ServerMinInterval]` se sont écoulées depuis le début du M1 précédent. Sinon : refus (E1 du CdCF). Un intervalle inférieur à 0,30 s ajoute un point de suspicion (FON-ADM-002).
2. **Index de chaîne.** Si l'appui arrive au plus 0,5 s `[Combat.M1.ChainWindow]` après la fin de récupération du coup précédent, l'index passe à n + 1. Sinon il revient à 1. La chaîne avance même si le coup rate `[Combat.M1.ContinueChainOnWhiff]`.
3. **Hitbox** : boîte de 4 × 5 × 5 studs centrée à 2,5 studs devant le `HumanoidRootPart` `[Combat.M1.Hitbox]`, soit une portée de 5 studs `[Combat.M1.Range]`. Jusqu'à 3 cibles `[Combat.M1.MaxTargets]`, une fois chacune par coup (RG-CBT-01, RG-CBT-02).
4. **Dégâts** : 3 / 3 / 3 / 5 `[Combat.M1.Damage]`, multipliés par `Fighters.<Id>.Stats.M1DamageMultiplier`.
5. **Réaction** : coups 1 à 3 → stun de 0,45 s `[Combat.M1.HitStun]`. Coup 4 (finisher) → knockback de 25 studs en 0,4 s, puis ragdoll de 1,0 s `[Combat.M1.Finisher]`. Après le coup 4, `M1EndLagUntil` = fin de récupération + 1,0 s `[Combat.M1.EndLag]`.
6. **Visée** : direction du personnage. Avec une cible verrouillée, le personnage pivote vers elle au début de chaque coup, de 45° au plus `[Combat.M1.LockOnMaxTurnDeg]` (RG-CBT-03).
7. **En l'air** : M1 autorisé. Le 4ᵉ coup reste un finisher normal ; les variantes lanceur et plongeante (A2, A3) sont désactivées.
8. **Interruption** (A5) : un coup non bloqué reçu pendant le démarrage annule le M1. La chaîne revient à 1.

**Vérification du « vrai combo ».** Deux impacts successifs sont séparés de 0,35 s, plus le hit-stop de 0,05 s appliqué à l'attaquant et à la cible (§3.5), alors que le stun dure 0,45 s. La cible reste en `Stun` de l'impact 1 jusqu'à l'impact 4 : marge de 0,10 s (6 f) à latence nulle.

**Critères d'acceptation**
- CA-CBT-001-1 — Le combo complet inflige 14 dégâts à un mannequin Statique.
- CA-CBT-001-2 — Avec 150 ms de latence simulée, la cible ne peut ni bloquer ni dasher entre les coups 1 et 4 au rythme optimal.
- CA-CBT-001-3 — L'animation locale démarre à la frame suivant l'appui.
- TA-CBT-001-1 — Un appui M1 0,6 s après la fin de récupération du coup 2 lance le coup 1 (retour de chaîne).
- TA-CBT-001-2 — Après le coup 4, un M1 pressé 0,9 s après la fin de sa récupération est refusé ; à 1,1 s, il est accepté.
- TA-CBT-001-3 — Un client modifié qui envoie 2 M1 à 0,2 s d'intervalle : le second est refusé et la suspicion augmente.
- TA-CBT-001-4 — Avec 4 mannequins dans la hitbox, exactement 3 sont touchés.

### 3.2 FON-CBT-002 — Attaque lourde

| Phase | Début | Fin | Clé |
|---|---|---|---|
| Démarrage (éclat lumineux + son de charge, visibles par tous) | 0,00 | 0,45 | `Combat.Heavy.Startup` |
| Actif | 0,45 | 0,60 | `Combat.Heavy.Active` |
| Récupération | 0,60 | 1,00 | `Combat.Heavy.Recovery` `[EQ-proposé]` |

**Règles**
1. Uniquement depuis `Neutre`. Cooldown de 5 s `[Combat.Heavy.Cooldown]`, démarré à la fin de l'action, **ou** à son interruption (CA-CBT-002-2).
2. Hitbox : boîte de 5 × 5 × 6 centrée à 3 studs devant, portée de 6 studs `[Combat.Heavy.Hitbox]`.
3. Cible qui ne bloque pas : 8 dégâts `[Combat.Heavy.Damage]`, knockback de 15 studs en 0,30 s, puis stun de 0,25 s `[Combat.Heavy.KnockbackDistance, KnockbackDuration, StunAfterKnockback]`.
4. Cible en `Blocage` de face : **garde brisée** immédiatement (garde → 0), stun de 1,5 s `[Combat.Guard.BreakStun]`, 8 dégâts **non réduits**, sans knockback `[Combat.Heavy.KnockbackOnGuardBreak = false]` (IC-05).
5. Non parable (RG-CBT-04). Esquivable par l'invulnérabilité du dash latéral.
6. Un coup reçu pendant le démarrage annule la lourde. Le cooldown démarre quand même.

**Critères d'acceptation**
- CA-CBT-002-1 — Une lourde sur une cible en garde brise la garde à 100 % des essais (20 essais sur le mannequin Bloqueur).
- CA-CBT-002-2 — Un M1 reçu pendant le démarrage annule la lourde, et son cooldown démarre.
- TA-CBT-002-1 — Sur un mannequin Statique, la lourde inflige 8 dégâts et déplace la cible de 15 ± 2 studs.
- TA-CBT-002-2 — Une seconde lourde 4,5 s après la fin de la première est refusée ; à 5,1 s, elle est acceptée.

### 3.3 FON-CBT-003 — Blocage et jauge de garde

**Règles**
1. Entrée maintenue « Garde » depuis `Neutre` → `Blocage`. Vitesse 8 `[Combat.Movement.GuardWalkSpeed]`. Relâcher → `Neutre` à l'instant (RG-CBT-05). Pas d'attaque ni de dash en `Blocage`.
2. **De face** : l'angle entre le `LookVector` du défenseur et le vecteur défenseur → source est ≤ 90° `[Combat.Guard.FrontHalfAngleDeg]`. La source est l'attaquant (mêlée), le projectile (projectile) ou le centre de la zone (zone). Si ce centre est à moins de 1 stud du défenseur, le coup compte comme de face.
3. Coup bloqué de face : dégâts × 0,2 `[Combat.Guard.DamageMultiplier]`, garde −15 pour un M1 ou −25 pour une capacité `[Combat.Guard.DamageM1, DamageAbility]` (sauf valeur propre à la capacité), recul de 1 stud, pas de stun, VFX « étincelle de garde ».
4. Coup de dos : dégâts pleins et réaction normale (A1).
5. Garde ≤ 0 → **garde brisée** : stun de 1,5 s, VFX et SFX distincts. À la fin du stun, la garde revient à 100 `[Combat.Guard.RestoreAfterBreak]` (IC-06).
6. Régénération : +20 par seconde `[Combat.Guard.RegenPerSecond]` après 1,5 s sans coup bloqué `[Combat.Guard.RegenDelay]`, que la garde soit levée ou non.
7. Les attaques `Unblockable` (saisies, ultimes) ignorent la garde. Elles ont toutes au moins 0,35 s de démarrage visible (RG-CBT-06).

**Critères d'acceptation**
- CA-CBT-003-1 — 7 M1 bloqués consécutifs (7 × 15 = 105) brisent la garde.
- CA-CBT-003-2 — Un coup de dos sur un joueur en garde inflige des dégâts pleins.
- TA-CBT-003-1 — Un M1 de 3 bloqué de face retire 0,6 PV et 15 points de garde.
- TA-CBT-003-2 — Garde à 40 : après 1,5 s sans coup, puis 2,0 s de plus, la garde vaut 80 ± 2.
- TA-CBT-003-3 — Le Grappin Élastique saisit une cible en garde (renvoi vers CA-CHR-002-3).

### 3.4 FON-CBT-004 — Parade parfaite (incluse par défaut A-05)

**Règles**
1. Le serveur date le début de garde `t_g` = instant d'arrivée de l'intention − min(latence aller estimée, 0,15 s) `[Combat.Parry.LatencyCompensationMax]`.
2. Un coup qui arrive à `t_i` est **paré** si toutes ces conditions sont réunies :
   - la cible est en `Blocage` ;
   - 0 ≤ `t_i` − `t_g` ≤ 0,20 s `[Combat.Parry.Window]` ;
   - l'attaque est `Parryable` (M1, Poing Fronde, Onde de Répulsion) ;
   - le coup vient de face `[Combat.Parry.RequiresFront]` ;
   - `ParryLockoutUntil` est passé.
3. Effet : le défenseur ne subit ni dégâts ni perte de garde et reste en `Blocage`. L'attaquant voit son action annulée et passe en `Stun` 1,0 s `[Combat.Parry.AttackerStun]`. Flash blanc et SFX « parade » sur tous les clients proches.
4. Anti-spam : si la garde est relâchée moins de 0,3 s `[Combat.Parry.AntiSpamMinHold]` après `t_g`, alors `ParryLockoutUntil` = instant du relâchement + 1,0 s `[Combat.Parry.AntiSpamLockout]`.
5. Non parables : lourde, saisies, projectiles, ultimes, et toute capacité `Parryable = false`.

**Critères d'acceptation**
- CA-CBT-004-1 — Appuyer sur Garde de façon répétée (> 3 fois/s) ne produit aucune parade. *Protocole :* le testeur commence à marteler Garde 1 s avant la première attaque du mannequin Contre-attaquant et continue pendant 10 attaques.
- TA-CBT-004-1 — Garde levée 0,15 s avant l'impact d'un M1 : parade, 0 dégât, attaquant en stun 1,0 s (± 0,05 s).
- TA-CBT-004-2 — Garde levée 0,30 s avant l'impact : blocage normal (dégâts × 0,2, garde −15).
- TA-CBT-004-3 — Garde levée 0,10 s avant une lourde : garde brisée, pas de parade.

### 3.5 FON-CBT-005 — Réactions : flinch, stun, knockback, ragdoll

Chaque attaque déclare une `Reaction` en configuration : `{ Type = "Stun" | "Knockback" | "Ragdoll", Distance, Duration, StunAfter, LaunchHeight }`.

**Règles**
1. **Stun** : nouvelle durée = max(reste en cours, durée du nouveau coup). L'animation de réaction est jouée de face ou de dos selon la direction du coup.
2. **Knockback** : déplacement de la cible dans la direction attaquant → cible (projetée à l'horizontale), à vitesse constante = distance / durée. La cible est en `Stun/Knockback` pendant le déplacement, puis en `Stun` pendant `StunAfter`. Le serveur calcule la position finale ; le client de la cible joue la trajectoire ; le serveur corrige si l'écart dépasse 4 studs `[Combat.Reactions.KnockbackServerCorrection]` (RG-CBT-10).
3. **Mur** : un test de collision (sphère de rayon 1,5 `[Combat.Reactions.KnockbackProbeRadius]`) arrête le knockback devant l'obstacle. L'impact ajoute 2 dégâts `[Combat.Reactions.WallImpactDamage]`, crédités à l'attaquant, une seule fois par knockback, et déclenche le cratère visuel (RG-CBT-09). La réaction suivante (ragdoll, stun) s'applique normalement.
4. **Ragdoll** : 1,0 s (selon l'attaque). Le corps devient mou sur les clients ; le serveur garde la position. Une cible en `Ragdoll` subit 50 % des dégâts `[Combat.Reactions.RagdollDamageMultiplier]`. Un coup ne prolonge ni ne remplace le ragdoll (RG-CBT-08).
5. **Relevé** : 0,4 s, intouchable, sans action. Puis `Neutre` avec `InvulnerableUntil` = +0,5 s. Le joueur peut agir pendant cette invulnérabilité.
6. **Anti-re-ragdoll** : pendant 2,0 s après le relevé `[Combat.Reactions.AntiReRagdollWindow]`, toute réaction `Ragdoll` (et le knockback qui la précède) est remplacée par un flinch de 0,2 s. Les dégâts restent appliqués (RG-CBT-19).
7. **Hit-stop** : à chaque impact non bloqué, l'attaquant et la cible sont figés `HitStop` secondes (0,05 s par défaut, 0,10 s pour un finisher). Côté serveur, tous leurs minuteurs en cours (phase d'attaque, stun) sont prolongés de cette valeur. Côté clients, les animations sont mises en pause pendant la même durée.

**Critères d'acceptation**
- CA-CBT-005-1 — Un 4ᵉ coup M1 déplace la cible de 25 ± 3 studs en terrain dégagé.
- CA-CBT-005-2 — Avec 150 ms de latence, aucune cible ne finit dans un mur après un knockback (20 essais par mur de l'arène A1).
- TA-CBT-005-1 — Un M1 sur un mannequin en ragdoll inflige 50 % des dégâts, et le ragdoll se termine à l'heure prévue (± 0,05 s).
- TA-CBT-005-2 — Finisher M1 à 10 studs d'un mur : la cible s'arrête devant le mur et perd 5 + 2 = 7 PV.
- TA-CBT-005-3 — Un finisher M1 reçu 1,0 s après un relevé produit un flinch de 0,2 s, sans ragdoll ni knockback.

### 3.6 FON-CBT-006 — Hitbox et détection

**Règles**
1. Chaque attaque déclare `Hitbox` (`Box`, `Sphere`, `Cone`, `Cylinder`, `MovingBox`), dimensions, décalage, fenêtre active et `MaxTargets`.
2. **Hurtbox** : corps R6 plus une marge de 0,5 stud `[Combat.Hitbox.HurtboxMargin]`.
3. Le serveur évalue le chevauchement à chaque pas de simulation pendant la fenêtre active. L'annonce de touche du client (« hit claim ») est acceptée seulement si la distance attaquant–cible ≤ portée + 4 studs `[Combat.Hitbox.ClaimRangeTolerance]`, avec ligne de vue. Sinon : refus et point de suspicion (RG-CBT-12). Le rembobinage éventuel relève du CdCT (T-005).
4. **Ligne de vue** : un rayon du centre de la hitbox vers la cible ne doit pas traverser la géométrie statique. Aucune capacité Alpha n'est `ignoreWalls`.
5. **Projectiles** (Orbe d'Attraction) : simulés par le serveur et affichés par les clients. Ils disparaissent au premier contact (cible ou obstacle).
6. **Échange de coups** : si A touche B pendant que l'attaque de B est déjà en phase `Active`, l'attaque de B reste évaluée encore 0,05 s `[Combat.Hitbox.TradeWindow]` avant d'être annulée. Les deux coups s'appliquent. Si B était encore en `Startup`, son attaque est annulée sans effet.
7. **Training** : l'option « afficher les hitboxes » dessine exactement le volume de configuration utilisé par le serveur (CA-CBT-006-1, à réaliser dans la tâche Training).

**Critères d'acceptation**
- CA-CBT-006-1 — En Training avec affichage des hitboxes, les volumes affichés correspondent à la configuration de chaque attaque.
- CA-CBT-006-2 — Une annonce de coup à 15 studs pour un M1 de portée 5 est refusée (TS-SEC-02).
- CA-CBT-006-3 — Deux joueurs (PC-A, PC-B) qui s'attaquent en même temps reçoivent tous les deux des dégâts.
- TA-CBT-006-1 — Un M1 à travers un mur fin (0,5 stud), cible à 3 studs, ne touche pas.

### 3.7 FON-CBT-007 — Points de vie, dégâts, KO

**Formule** (fonction pure, testable sous Lune) :

```
final = arrondi_0,1( base × attenuation(n) × (Combat.Guard.DamageMultiplier si bloqué de face, sinon 1)
                     × (Combat.Reactions.RagdollDamageMultiplier si cible en Ragdoll, sinon 1)
                     × multiplicateur propre à l'attaque (M1DamageMultiplier, Backstab) )
```

**Règles**
1. 100 PV `[Combat.Health.Max]`, pas de régénération en match. PV ≤ 0 → `Mort` : le corps n'a plus de hurtbox dès cet instant.
2. **Journal** : chaque application de dégâts écrit `{ matchId, t, sourceUserId, targetUserId, attackId, base, final, blocked (bool), prevented (= base − final si bloqué, = base si paré), targetHpAfter }`. Les dégâts de mur sont inscrits avec `attackId = "WallImpact"`.
3. **KO** : crédité au dernier joueur ayant infligé des dégâts dans les 10 s précédentes `[Combat.Credit.KOWindow]`. Sinon, KO environnemental.
4. **Assistance** : tout autre joueur ayant infligé ≥ 15 dégâts dans les 10 s `[Combat.Credit.AssistWindow, AssistMinDamage]`. Sans effet en 1v1, codée dès l'Alpha.

**Critères d'acceptation**
- CA-CBT-007-1 — Le total des dégâts du journal égale les PV perdus par les victimes (vérifié sur 10 matchs de TS-FON-02).
- CA-CBT-007-2 — Un KO après une chute sans coup depuis 10 s n'est crédité à personne.
- TA-CBT-007-1 — Tests Lune de la formule : (3, bloqué) → 0,6 ; (5, ragdoll) → 2,5 ; (1,25, coup n° 9, soit atténuation 0,7) → 0,9 (0,875 arrondi) ; (9, bloqué, coup n° 8) → 1,4 (1,44 arrondi).

### 3.8 FON-CBT-008 — Protection anti-combo

Compteurs par cible : `hitsInChain` (coups non bloqués subis) et `lockedTime` (temps passé en `Stun`, `Knockback` ou `Ragdoll`, mesuré en temps réel, sans additionner des stuns qui se chevauchent).

**Règles**
1. **Pause** : 0,8 s consécutives `[Combat.AntiCombo.PauseReset]` hors `Stun`, `Knockback` et `Ragdoll` remettent les deux compteurs à 0. Le relevé (0,4 s) suivi de l'invulnérabilité (0,5 s) dure 0,9 s : il remet donc toujours les compteurs à 0.
2. **Atténuation** (RG-CBT-17, IC-07, additive) : `attenuation(n) = max(0,5 ; 1 − 0,10 × (n − 6))` pour n ≥ 7, sinon 1 `[Combat.AntiCombo.*]`. Chaque coup de multi-coups (Rafale, Orbe) compte pour 1. Les coups bloqués ne comptent pas `[Combat.AntiCombo.CountBlockedHits = false]`.
3. **Libération** (RG-CBT-18) : dès que `lockedTime` ≥ 3,0 s `[Combat.AntiCombo.ReleaseThreshold]`, la réaction en cours s'arrête. La cible est repoussée de 10 studs en 0,2 s à l'opposé du dernier attaquant, devient invulnérable 1,0 s et insaisissable pendant la même durée. Une onde blanche et un SFX la signalent. Les compteurs reviennent à 0.
4. Les dégâts d'ultime subissent l'atténuation (RG-ULT-05). L'ultime compte pour un coup.

**Critères d'acceptation**
- CA-CBT-008-1 — Sur un mannequin, aucune séquence d'un même combattant ne maintient le stun au-delà de 3,0 s (± 0,05 s). Séquences à tester par combattant, listées dans chaque fiche (§ « Combos de test »).
- CA-CBT-008-2 — Un combo de 12 coups voit les coups 7 à 12 multipliés par 0,9 ; 0,8 ; 0,7 ; 0,6 ; 0,5 ; 0,5.
- TA-CBT-008-1 — Test Lune : `attenuation(6) = 1`, `attenuation(7) = 0,9`, `attenuation(11) = 0,5`, `attenuation(20) = 0,5`.

### 3.9 FON-CBT-010 — Jauge d'Éveil

**Règles**
1. Jauge serveur de 0 à 100 `[Combat.Awakening.Max]`, bornée à 100.
2. Gain : +1,5 par point de dégât **final** infligé, +1,0 par point de dégât **final** subi `[Combat.Awakening.PerDamageDealt, PerDamageTaken]`. Gain nul contre un mannequin (sauf option Training).
3. Les dégâts de l'ultime ne rechargent pas la jauge du lanceur `[Combat.Awakening.UltDamageGivesCasterGauge = false]`. La victime gagne normalement.
4. Conservée entre les rounds ; remise à 0 au début du match et à la sortie de la fosse (RG-CBT-22).
5. Ultime manqué ou annulé → 25. Ultime réussi → 0 (RG-CBT-23).
6. À 100 : bouton Ultime visible, signal visuel et SFX « ultime prêt » (ENF-ACC-004).

**Critères d'acceptation**
- CA-CBT-010-1 — Infliger 40 dégâts et en subir 40 remplit la jauge (60 + 40 = 100).
- TA-CBT-010-1 — La jauge au début du round 2 est égale à sa valeur à la fin du round 1.
- TA-CBT-010-2 — Un ultime manqué laisse la jauge à 25.

## 4. Dash

### 4.1 FON-DSH-001 — Déclenchement et classification

**Fonction pure** `classifyDash(inputDir, characterLook, cameraLook, refTarget)` → `"Offensive" | "Defensive" | "Lateral"`, testable sous Lune.

1. **Direction** : entrée de déplacement relative à la caméra, projetée à l'horizontale ; à défaut, l'avant du personnage.
2. **Cible de référence**, dans l'ordre : la cible verrouillée ; sinon l'adversaire le plus proche à ≤ 40 studs dans un cône de 90° devant la caméra ; sinon le plus proche à ≤ 40 studs ; sinon aucune `[Dash.RefTargetMaxDistance, RefTargetConeDeg]`.
3. **Classification avec cible** : θ = angle horizontal entre la direction du dash et la direction vers la cible. θ ≤ 50° → offensif ; θ ≥ 130° → défensif ; sinon latéral `[Dash.OffensiveMaxAngleDeg, DefensiveMinAngleDeg]`. **Sans cible** : même calcul par rapport à l'avant du personnage, et le dash offensif se fait sans aimantation.
4. **Serveur** : il recalcule avec ses positions. Si son θ diffère d'une frontière de moins de 10° `[Dash.ServerAngleToleranceDeg]`, le type annoncé par le client est accepté ; sinon le serveur impose le sien (A1).
5. **Acceptation** : état `Neutre` ou `Recovery` d'un M1 ; cooldown du type écoulé ; verrou global de 0,4 s écoulé depuis la **fin** du dash précédent `[Dash.GlobalLock]` (IC-09). Refusé en `Stun`, `Ragdoll`, `Relevé`, `Cinématique`, `Blocage`, `Apparition`, `Mort` (RG-DSH-01).
6. **Déplacement** : vitesse constante = distance / durée. Distance et durée sont multipliées par les facteurs du combattant `[Fighters.<Id>.Dash.*Multiplier]`. Un test de collision (rayon 1,5 `[Dash.ObstacleProbeRadius]`) arrête le dash devant un obstacle (A2). Si la position finale du client dépasse 1,2 × la distance prévue `[Dash.ServerDistanceFactorMax]`, le serveur corrige et ajoute un point de suspicion (E2).
7. **Cooldown** par type, démarré à la fin du dash. Les trois cooldowns sont indépendants.
8. **Coup reçu** pendant un dash, hors invulnérabilité : le dash s'arrête et la réaction s'applique (RG-DSH-04, étendu aux trois types `[Dash.InterruptOnHit]`).
9. Un dash n'inflige jamais de dégâts (RG-DSH-02).

| Type | Distance | Durée | Cooldown | Invulnérabilité | Rubber Brawler | Void Sorcerer |
|---|---|---|---|---|---|---|
| Offensif | 24 | 0,35 s (21 f) | 4,0 s | — | 27,6 studs | 24 studs (téléportation sur 80 %) |
| Défensif | 20 | 0,30 s (18 f) | 3,0 s | — | 20 | 20 |
| Latéral | 16 | 0,25 s (15 f) | 2,0 s | 0,12 s (7 f) au début | 16 / 0,25 s | 16 / 0,2125 s (13 f) |
| Aérien | × 0,8 | idem | idem (même cooldown que le type) | idem | — | — |

**Critères d'acceptation**
- CA-DSH-001-1 — Adversaire devant : dash + avant = offensif ; dash + arrière = défensif ; dash + gauche = latéral (10 essais sur 10, PC et mobile).
- CA-DSH-001-2 — Sans adversaire à 40 studs, un dash sans entrée est offensif, sans aimantation.
- CA-DSH-001-3 — Deux appuis à 0,2 s d'intervalle ne produisent qu'un dash.
- TA-DSH-001-1 — Tests Lune de `classifyDash` : θ = 49° → offensif ; 51° → latéral ; 129° → latéral ; 131° → défensif.
- TA-DSH-001-2 — Dash offensif terminé, puis dash latéral demandé 0,3 s après : refusé (verrou global) ; à 0,45 s : accepté.

### 4.2 FON-DSH-002 — Dash offensif

1. Aimantation vers la cible de référence : la direction est corrigée de 15° au plus sur toute la durée `[Dash.Offensive.MaxHomingDeg]`. Arrêt à 3 studs de la cible `[Dash.Offensive.StopDistance]` ou à la distance maximale. Pas de traversée d'obstacle (RG-DSH-05).
2. **Frappe d'élan** : si la cible est à ≤ 5 studs à la fin du dash et qu'un M1 est pressé dans les 0,3 s suivantes `[Dash.Offensive.MomentumStrikeWindow]`, ce M1 a un démarrage de 0 s `[Dash.Offensive.MomentumStrikeStartup]` : il est actif tout de suite. Il compte comme coup 1 de la chaîne.

**Critères d'acceptation**
- CA-DSH-002-1 — Sur un mannequin à 15 studs, le dash s'arrête à 3 ± 1 studs.
- CA-DSH-002-2 — La frappe d'élan raccourcit le premier M1 de 0,10 s (mesure serveur de l'instant d'impact).

### 4.3 FON-DSH-003 — Dash défensif

1. Recul de 20 studs à l'opposé de la cible. Le personnage reste orienté vers la cible pendant tout le dash `[Dash.Defensive.KeepFacingTarget]`.
2. Annule la récupération d'un M1. Aucune invulnérabilité (RG-DSH-06).

**Critère d'acceptation**
- CA-DSH-003-1 — Le combattant reste orienté vers la cible pendant tout le repli (écart ≤ 10° à chaque frame enregistrée).

### 4.4 FON-DSH-004 — Dash latéral et dash aérien

1. Latéral : `InvulnerableUntil` = début du dash + 0,12 s `[Dash.Lateral.Invulnerability]`. C'est la seule esquive avec invulnérabilité (RG-DSH-07).
2. Aérien : dash demandé alors que le personnage n'est pas au sol. Distance × 0,8 `[Dash.Aerial.DistanceFactor]`, même classification et même cooldown que le type. Un seul par saut : `AirDashUsed` est remis à faux à l'atterrissage (RG-DSH-08).

**Critères d'acceptation**
- CA-DSH-004-1 — Une lourde dont l'impact tombe dans les 0,12 s d'invulnérabilité ne touche pas.
- CA-DSH-004-2 — Un second dash aérien avant l'atterrissage est refusé.
- TA-DSH-004-1 — Dash latéral aérien : distance mesurée 12,8 ± 1 studs (16 × 0,8).

## 5. FON-CHR-001 — Cadre modulaire des combattants

1. Un combattant = un module `src/shared/Config/Fighters/<Id>.lua` (`alpha-config.md` §3 et §4) + des assets listés par clé de manifeste. Aucun code système ne teste l'`Id` d'un combattant. Les slots sont nommés `Abilities.Ability1` à `Abilities.Ability4` (touches 1 à 4) et `Ultimate` (touche G).
   - Application de RG-CHR-04 à RG-CHR-10 dans l'Alpha :
     - RG-CHR-04 : chaque combattant a ses propres animations de M1, garde, dash et capacités. Seules les réactions, le ragdoll et le relevé sont communs (voir `alpha-assets.md`).
     - RG-CHR-05 : multiplicateurs bornés, vérifiés au chargement (point 4).
     - RG-CHR-06 : toutes les valeurs sont en configuration.
     - RG-CHR-07 : état et cooldown vérifiés par le serveur.
     - RG-CHR-08 : activation minimale de 0,35 s, vérifiée au chargement (point 4).
     - RG-CHR-09 : départ du cooldown (point 5).
     - RG-CHR-10 : `CancelOnHit` (point 5).
2. Une capacité = un **comportement** réutilisable plus des paramètres. Comportements requis pour l'Alpha : `ExtendingStrike`, `ChanneledCone`, `GrabLine`, `LeapSlam` (Rubber Brawler) ; `ProjectileZone`, `SelfBurst`, `Teleport`, `DelayedGroundZone` (Void Sorcerer) ; ultimes `ConeCinematic` et `PointCinematic`.
3. Champs communs d'une capacité (CdCF 10.6.1, en configuration) : `Id`, `Behavior`, `CanCastInAir`, `Activation`, `Duration`, `Cooldown`, `Damage`, `Hitbox`, `MaxTargets`, `Reaction`, `Blockable`, `Parryable`, `Unblockable`, `GuardDamage`, `CancelOnHit` (`"Activation"`, `"Whole"` ou `"None"`), `HitStop`.
4. **Validation de chargement** (test Lune) : refuser un combattant dont une capacité a `Damage ≥ 10` ou `Unblockable = true` avec `Activation < 0,35` (RG-CHR-08) ; refuser des multiplicateurs hors bornes (RG-CHR-05).
5. RG-CHR-07 : le serveur vérifie toujours l'état et le cooldown. RG-CHR-09 : le cooldown démarre à la fin, ou à l'interruption. RG-CHR-10 : un coup non bloqué reçu pendant la phase indiquée par `CancelOnHit` annule la capacité.
6. RG-CHR-03 : changement de combattant dans le hub seulement, hors file, au plus une fois toutes les 5 s. RG-CHR-01 : combattants gratuits (défaut D-02 appliqué, `[HYP]` non tranché ici).

**Critères d'acceptation**
- CA-CHR-001-1 — Un combattant de test « Mannequin », créé uniquement par configuration et avec des assets existants, est jouable sans modification du code des systèmes.
- CA-CHR-001-2 — Un combattant passé à `retiré` disparaît du menu ; ses joueurs reçoivent le combattant par défaut.
- TA-CHR-001-1 — Le test Lune de chargement rejette une configuration de test « Rafale à 0,25 s d'activation et 10 dégâts ».

Fiches détaillées : `fighters/rubber-brawler.md` (FON-CHR-002) et `fighters/void-sorcerer.md` (FON-CHR-003).

## 6. FON-ULT-001 — Cadre d'ultime cinématique

**Déroulé serveur**
1. Intention Ultime acceptée si la jauge vaut 100, si l'état est `Neutre` ou `Recovery` d'un M1, et si le personnage est au sol `[Combat.Ultimate.CanCastInAir = false]`. La jauge n'est pas consommée à cet instant.
2. **Activation** (0,6 à 0,8 s selon le combattant, RG-ULT-01) : événement diffusé à **tous** les clients de l'arène, avec l'aura, le SFX et le marquage. Un coup non bloqué reçu pendant l'activation annule l'ultime ; la jauge passe à 25 (A2).
3. **Fin d'activation** : évaluation unique de la hitbox. Plusieurs cibles : la plus proche (du lanceur pour un cône, du centre pour une sphère) entre en cinématique ; les autres subissent 10 dégâts et un knockback de 12 studs `[Combat.Ultimate.Secondary*]` (A1).
4. **Touché** : lanceur et cible passent en `Cinématique`, invulnérables aux tiers. La caméra cinématique est imposée **au lanceur et à la cible seulement** ; l'option « secousses réduites » la remplace par un zoom (RG-ULT-04). Les autres clients voient la scène en vue normale. Durée ≤ 3,0 s `[Combat.Ultimate.CinematicMax]`.
5. **Fin de cinématique** : dégâts appliqués en une fois (30, atténuation comprise, garde ignorée). Jauge du lanceur → 0. Le lanceur passe en `Neutre`, la cible en `Relevé` puis en invulnérabilité de 0,5 s (si elle est encore en vie).
6. **Manqué** : récupération de 1,0 s `[Combat.Ultimate.MissRecovery]`, jauge → 25.
7. **Conflit** (A3) : deux ultimes qui se touchent mutuellement — seul celui dont l'activation a commencé en premier (horloge serveur) s'applique. L'autre lanceur retrouve une jauge à 100.
8. **Fin de round pendant une cinématique** (A4) : la fin du round attend la fin de la cinématique.
9. **Déconnexion** (E1) : la cinématique s'arrête. Les dégâts s'appliquent si la cible est encore présente. Le lanceur restant revient au jeu.
10. Une cible libérée (RG-CBT-18) est invulnérable, donc non touchable par l'ultime (RG-ULT-06).

**Critères d'acceptation**
- CA-ULT-001-1 — Un 3ᵉ joueur ne peut ni toucher ni être touché par le lanceur et la cible pendant la cinématique. En Alpha (sans FFA), ce test se fait dans la fosse ou avec un mannequin tiers.
- CA-ULT-001-2 — La cinématique ne dure jamais plus de 3,0 s (10 déclenchements par combattant).
- CA-ULT-001-3 — Avec 200 ms de latence, l'avertissement est visible par la cible au moins 0,4 s avant l'impact. Avec les valeurs Alpha : 0,6 − 0,2 = 0,4 s (Rubber Brawler, à la limite) ; 0,8 − 0,2 = 0,6 s (Void Sorcerer).
- TA-ULT-001-1 — Ultime annulé par un M1 pendant l'activation : jauge à 25, aucune cinématique.
- TA-ULT-001-2 — Ultime réussi sur un mannequin plein : la cible perd 30 PV exactement à la fin de la cinématique, pas avant.

## 7. Mode 1v1

### 7.1 FON-PVP-001 — Présence sur un disque

1. Toutes les 0,25 s `[Match1v1.Disc.PollInterval]`, le serveur teste la position du `HumanoidRootPart` de chaque joueur dans le cylindre du disque (rayon 6, hauteur 8) `[Match1v1.Disc.Radius, Height]`. Pas d'événement `Touched` (RG-PVP-04).
2. Inscription quand deux détections dans le cylindre sont séparées d'au moins 0,5 s, sans détection hors du cylindre entre les deux. Désinscription quand deux détections hors du cylindre sont séparées de plus de 0,5 s `[Match1v1.Disc.EnterDelay, ExitDelay]`.
3. Non inscrit : joueur mort, en `Apparition`, déjà en file ou en match (RG-PVP-03), ou disque plein. Si le disque est plein : message « Disque complet » et poussée douce hors du disque à 6 studs/s `[Match1v1.Disc.FullDiscPushSpeed]`.

**Critères d'acceptation**
- CA-PVP-001-1 — Traverser un disque en courant (24 studs/s, 12 studs de diamètre, soit 0,5 s de présence au plus) ne déclenche pas d'inscription.
- CA-PVP-001-2 — Rester 0,5 s sur le disque inscrit le joueur ; le panneau affiche « 1/2 » en ≤ 0,5 s.

### 7.2 FON-PVP-002 — File et compte à rebours

États `Libre → EnAttente → CompteARebours → (AttenteArene) → Lancement → Libre`, avec les couleurs `[Match1v1.Disc.RingColors]` et les 7 transitions du diagramme du CdCF.

1. Deuxième inscrit → `CompteARebours` de 5 s `[Match1v1.Disc.Countdown]`. Le serveur diffuse l'instant de fin (horloge serveur) ; chaque client affiche le décompte à partir de cet instant.
2. Départ d'un joueur pendant le décompte → `EnAttente`, décompte annulé.
3. Décompte à 0 sans arène libre → `AttenteArene` (« Arène occupée — position N »). Priorité par ordre d'arrivée dans cet état.
4. Seul depuis 120 s → suggestion « Essayez la fosse » (le FFA n'existe pas en Alpha), sans annulation.
5. Déconnexion d'un inscrit → désinscription immédiate. Changement de combattant refusé pendant l'inscription (RG-CHR-03).
6. Le combattant utilisé est celui équipé au lancement (RG-PVP-06).

**Critères d'acceptation**
- CA-PVP-002-1 — Les 7 transitions sont testées et correctes, avec 2 PC et 1 mobile.
- CA-PVP-002-2 — Le décompte affiché est identique (± 0,3 s) sur tous les clients concernés.

### 7.3 FON-PVP-003 — Allocation d'arène et téléportation

1. Première arène libre parmi A1, A2, puis A4 `[Match1v1.Arena.Compatible]`, réservée de façon atomique (une seule réservation à la fois, sous verrou serveur).
2. Réinitialisation de l'arène, téléportation sur les points d'apparition (équipe 1 et équipe 2), orientation vers le centre.
3. **Préparation** de 3 s `[Match1v1.Arena.Preparation]` : « 3, 2, 1, COMBAT ! », animations d'apparition (RG-SPD-02), joueurs immobiles. Toute intention de combat est refusée.
4. Client qui n'a pas confirmé le chargement : le match commence après 5 s ; le joueur est retiré (déconnexion) après 15 s (RG-PVP-08).

**Critères d'acceptation**
- CA-PVP-003-1 — Deux matchs lancés pendant la même seconde ne reçoivent jamais la même arène (test : 3 disques 1v1 lancés ensemble, 2 arènes libres → le 3ᵉ passe en `AttenteArene`).
- CA-PVP-003-2 — Pendant la Préparation, aucune entrée de combat n'a d'effet.

### 7.4 FON-PVP-004 et FON-PVP-006 — Gestionnaire de match et règles 1v1

**Machine d'états du match** : `Preparation → Fighting → RoundEnd → (Preparation | MatchEnd) → MvpCeremony → EndScreen → ReturnToHub`.

1. **Début de round** (RG-PVP-01) : PV 100, garde 100, cooldowns à 0, drapeaux transitoires effacés (`BackstabBuff`, `ParryLockout`, `AntiRagdoll`, invulnérabilités, compteurs anti-combo), orbes et marquages supprimés, arène réinitialisée, joueurs replacés. **Jauge d'Éveil conservée.**
2. **Round** : 90 s `[Match1v1.Rounds.RoundDuration]`.
3. **Fin de round**, évaluée à chaque pas serveur dans cet ordre :
   1. KO simultanés (les deux à 0 PV dans le même pas) → égalité ;
   2. un KO → le survivant gagne le round ;
   3. chrono à 0 → le plus haut pourcentage de PV gagne ; écart < 0,05 PV `[Match1v1.Rounds.HpTieEpsilon]` → égalité.
   
   Un KO dans le même pas que la fin du chrono l'emporte `[Match1v1.Rounds.KOPrecedenceOverTimeout]`. Une cinématique d'ultime en cours retarde l'évaluation jusqu'à sa fin (A4 d'ULT).
4. **Égalité** → le round est rejoué. Il compte dans le total : au-delà de 5 rounds `[Match1v1.Rounds.MaxRounds]` sans vainqueur à 2 manches, le match est **nul**.
5. Annonce « ROUND N — Joueur X » (ou « ÉGALITÉ ») pendant 2 s `[Match1v1.Rounds.RoundEndAnnounce]`. L'animation de mort se joue pendant ce temps.
6. Match gagné à 2 rounds `[Match1v1.Rounds.RoundsToWin]` → calcul du MVP (§8), cérémonie, écran de fin (FON-NAV-009, hors T-006), retour au hub, arène libérée.
7. **Unicité** : un `matchId` unique (GUID serveur). La fin de match est idempotente : un drapeau `ended` posé avant toute attribution empêche une double fin (RG-PVP-10).
8. Barre de rounds en haut de l'écran (FON-PVP-006 ; maquette par AG-08).

**Critères d'acceptation**
- CA-PVP-004-1 — 50 matchs 1v1 enchaînés (dont 10 avec un mobile) se terminent tous par un retour au hub et une arène libérée.
- CA-PVP-004-2 — Un match n'attribue jamais deux fois ses récompenses, même avec KO et fin de chrono simultanés.
- CA-PVP-006-1 — Au temps, le joueur qui a le plus haut pourcentage de PV gagne le round.
- TA-PVP-006-1 — Test Lune de `resolveRound(hpA, hpB, koA, koB, timeUp)` : (50, 50, faux, faux, vrai) → égalité ; (0, 30, vrai, faux, vrai) → B ; (0, 0, vrai, vrai, faux) → égalité.
- TA-PVP-006-2 — Suite de rounds A, égalité, B, égalité, égalité → match nul après le round 5.
- TA-PVP-006-3 — La jauge d'Éveil de chaque joueur est identique à la fin du round 1 et au début du round 2.

### 7.5 FON-PVP-005 — Déconnexions et abandons

1. Déconnexion (ou retrait RG-PVP-08) pendant le match : le restant gagne par **forfait** en ≤ 2 s `[Match1v1.Forfeit.MaxResolveDelay]`. Récompenses de victoire × 0,5. La cérémonie MVP a lieu.
2. Le partant perd, ne reçoit rien, et le match est compté comme « abandon » dans ses statistiques.
3. Commande « Reset » de Roblox désactivée en match `[Match1v1.Forfeit.ResetCharacterDisabled]`.

**Critères d'acceptation**
- CA-PVP-005-1 — Fermer le jeu au milieu d'un 1v1 donne la victoire à l'autre joueur en ≤ 2 s.
- TA-PVP-005-1 — Pendant un match, le menu Reset ne tue pas le personnage.

### 7.6 Récompenses et anti-farm (RG-PVP-02)

Les valeurs sont en configuration `[Match1v1.Rewards, Match1v1.AntiFarm]`. Leur attribution effective (XP, Éclats) dépend de la progression, prévue en vague B (P-04). En Alpha, le gestionnaire calcule les gains, les inscrit au journal du match et les transmet à l'écran de fin.

## 8. MVP simple

### 8.1 FON-MVP-001 — Calcul

1. 1v1 : MVP = vainqueur du match, y compris par forfait `[MVP.Rule1v1]` (RG-MVP-01).
2. Match nul : pas de MVP et pas de cérémonie `[MVP.Ceremony.OnDraw]` (P-03).
3. Le score RG-MVP-02 est calculé pour chaque joueur à partir du journal (KO, assistances, dégâts infligés, dégâts **empêchés** par la garde ou la parade = champ `prevented`, victoire, survie), avec les poids `[MVP.ScoreWeights]`. En 1v1, il sert seulement à l'affichage (RG-MVP-05).

**Critères d'acceptation**
- TA-MVP-001-1 — En 1v1, le MVP est toujours le vainqueur (10 matchs de TS-FON-02, dont 1 forfait).
- TA-MVP-001-2 — Le score affiché se recalcule à la main depuis le journal (adaptation de CA-MVP-001-1 au 1v1).

### 8.2 FON-MVP-002 — Cérémonie (animation par défaut, A-06)

| Temps (depuis `T0` serveur) | Action |
|---|---|
| — | Fin du combat : tous les participants sont figés (état `Cinématique`, sans dégâts possibles) |
| T0 = envoi + 0,3 s `[MVP.Ceremony.StartDelay]` | Instant de départ commun diffusé à tous |
| T0 → T0 + 1,0 | Le MVP est placé sur le point de podium, l'autre joueur à 8 studs face à lui `[MVP.Ceremony.OthersArcRadius]`. Travelling de caméra de 1,0 s vers le MVP. |
| T0 + 1,0 | Bandeau « MVP — Nom — Combattant » (2 s) ; lancement de `UB_Anim_MvpVictoryPose_Default` (5 s) et de son VFX |
| T0 + 2,0 | Bouton « Passer » disponible `[MVP.Ceremony.SkipAvailableAfter]` |
| T0 + 6,0 → T0 + 6,5 | Fin d'animation, sortie |
| T0 + 6,5 (≤ 8,0) | Écran de fin (FON-NAV-009) |

1. Toutes les animations démarrent à `T0` sur chaque client (écart toléré ≤ 0,2 s, RG-MVP-07).
2. « Passer » : le joueur va à l'écran de fin ; les autres continuent (A1).
3. MVP déconnecté : la cérémonie est annulée, écran de fin direct (A2).
4. Pas de musique MVP en Alpha `[MVP.Ceremony.MusicEnabled = false]` (P-05). Pas de catalogue : tout le monde joue l'animation par défaut, valable pour tous les combattants (RG-MVP-08).

**Critères d'acceptation**
- CA-MVP-002-1 — PC-A, PC-B et MOB-A voient la même animation à ± 0,2 s (enregistrement vidéo simultané).
- CA-MVP-002-2 — « Passer » à 2 s fonctionne sans perturber les autres participants.
- TA-MVP-002-1 — La durée totale de la cérémonie, de `T0` à l'écran de fin, est ≤ 8,0 s (mesurée : 6,5 ± 0,2 s).

## 9. Équité et cosmétiques

Aucun cosmétique dans l'Alpha (vague B). Règle pour la suite : un skin ne modifie que des clés d'assets (animations, VFX, sons, maillages, teinte) ; jamais une clé de `Combat`, `Dash`, `Abilities` ou `Ultimate`. La teinte d'un VFX ne doit pas réduire la lisibilité d'une télégraphie (ENF-VIS-003). Test prévu en vague B : un skin de test ne change aucune valeur lue par le serveur (RG-GEN-04, ENF-ACC-005).

## 10. Ordre de résolution serveur (par pas de simulation)

1. Déconnexions et retraits.
2. Expiration des minuteurs (états, drapeaux, cooldowns, zones).
3. Intentions dans l'ordre d'arrivée : validation (état, cooldown, verrous), puis démarrage.
4. Évaluation des hitboxes actives et des projectiles. Collecte des couples (attaque, cible).
5. Pour chaque couple, dans l'ordre : cible touchable ? (`Relevé`, `Cinématique` vis-à-vis d'un tiers, `Apparition`, `Mort`, `InvulnerableUntil`) → déjà touchée par cette activation ? → saisie sur cible insaisissable ? → **parade** → **blocage** (et garde brisée) → **dégâts et réaction**.
6. Interruption des actions des cibles (`CancelOnHit`, avec la fenêtre d'échange du §3.6).
7. Journal, jauges d'Éveil, compteurs anti-combo, libération.
8. KO, puis conditions de fin de round (§7.4).

## 11. Incohérences levées, points ouverts, hypothèses

### 11.1 Incohérences du CdCF levées par une proposition `[EQ-proposé]`

| ID | Constat | Proposition | Réversible par |
|---|---|---|---|
| IC-01 | La fiche T-006 disait « 3 capacités » ; le CdCF en définit 4. Erreur de fiche confirmée par AG-00 (correction du 15/12/2026). | 4 capacités, slots `Ability1` à `Ability4`, plus `Ultimate` | Clos (AG-00) |
| IC-02 | Rafale Caoutchouc : 10 dégâts avec 0,25 s d'activation, contraire à RG-CHR-08 (≥ 10 dégâts → ≥ 0,35 s) | Activation 0,35 s | `Fighters.RubberBrawler.Abilities.Ability2.Activation` (ou dégâts à 9,6) |
| IC-03 | Rafale : 8 coups toutes les 0,15 s impossibles dans une durée de 1,2 s | Durée 1,55 s (0,35 + 7 × 0,15 + 0,15) | `…Abilities.Ability2.Duration` |
| IC-04 | Fracture : « durée 0,8 s » et « lanceur libre pendant le marquage » | Lanceur occupé 0,8 s (activation comprise) ; marquage de 0,4 à 1,2 s ; libre de 0,8 à 1,2 s | `…VoidSorcerer.Abilities.Ability4` |
| IC-05 | Lourde sur une garde : le knockback s'applique-t-il ? | Non : la cible reste à portée de punition | `Combat.Heavy.KnockbackOnGuardBreak` |
| IC-06 | Valeur de garde après une garde brisée : non définie | 100 à la fin du stun | `Combat.Guard.RestoreAfterBreak` |
| IC-07 | « −10 % cumulatif » : additif ou multiplicatif ? | Additif (CA-CBT-008-2 lisible) | `Combat.AntiCombo.AttenuationStep` |
| IC-08 | Tableau 10.0.3 : dash depuis toute récupération ; FON-DSH-001 : depuis la récupération d'un M1 seulement | M1 seulement (la fiche est plus précise) | `Dash.CancelableFrom` |
| IC-09 | Verrou global de 0,4 s : depuis le début ou la fin du dash ? | Depuis la fin | `Dash.GlobalLock` (doc) |
| IC-10 | Orbe : « garde −25 » ; on ne sait pas si c'est par coup ou une fois | Une fois par activation | `…VoidSorcerer.Abilities.Ability1.GuardDamageOnce` |

### 11.2 Points ouverts (décision AG-00 ou propriétaire)

| ID | Point | Proposition AG-02 |
|---|---|---|
| P-01 | **RSK-01 / CTR-PI-01.** Les deux kits du CdCF restent proches, par archétype, de personnages d'anime connus (combattant élastique ; sorcier de l'attraction et de la répulsion). Les noms et les visuels sont originaux, mais le risque n'est pas nul. | Appliquer les garde-fous visuels de chaque fiche (§ « Revue PI ») ; revue PI par AG-00 avant publication (D-06) |
| P-02 | Les vêtements R6 (Shirt/Pants) n'entrent dans aucun type de la convention (`Anim`, `VFX`, `SFX`, `Mesh`, `Icon`, `UI`) | Ajouter un type `Tex` ou les classer en `Mesh` ; en attendant, ils sont listés à part dans `alpha-assets.md` |
| P-03 | MVP en cas de match nul : non défini par le CdCF | Pas de MVP et pas de cérémonie |
| P-04 | Les récompenses (XP, Éclats) relèvent de la progression, prévue en vague B | Calcul et journal en Alpha, attribution en vague B |
| P-05 | Musique MVP (FON-AUD-002) hors Alpha | Cérémonie sans musique en Alpha |
| P-06 | Écran de fin (FON-NAV-009) et apparition et mort (FON-SPD-001/002) sont utilisés par le 1v1 mais n'appartiennent pas à T-006 | À couvrir par T-007 (UI) et par une fiche SPD ; les assets sont listés ici en P2 |
| P-07 | Convention « Durée = activation comprise » déduite du tableau 10.6.1 | À confirmer par AG-00 |

### 11.3 Hypothèses

- **Aucun `[HYP]` du CdCF n'est tranché ici** en dehors des défauts du plan accéléré §6 : A-05 (parade incluse, aériens exclus), A-06 (MVP simple), A-07 (FFA exclu), D-02 (combattants gratuits), D-13 (dash sur E).
- Les identités visuelles `[HYP]` de FON-CHR-002 et FON-CHR-003 sont reprises telles quelles.
- **Nouvelle hypothèse HYP-T006-01** : les garde-fous visuels PI proposés dans les fiches (motifs, couleurs, gestes interdits). Ils ne changent aucune règle de jeu. À valider en revue PI.

## 12. Table de couverture des IDs

| Exigence | Section | Critères d'acceptation |
|---|---|---|
| FON-CBT-001 | §3.1 | CA-CBT-001-1 à 3 ; TA-CBT-001-1 à 4 |
| FON-CBT-002 | §3.2 | CA-CBT-002-1, 2 ; TA-CBT-002-1, 2 |
| FON-CBT-003 | §3.3 | CA-CBT-003-1, 2 ; TA-CBT-003-1 à 3 |
| FON-CBT-004 | §3.4 | CA-CBT-004-1 ; TA-CBT-004-1 à 3 |
| FON-CBT-005 | §3.5 | CA-CBT-005-1, 2 ; TA-CBT-005-1 à 3 |
| FON-CBT-006 | §3.6 | CA-CBT-006-1 à 3 ; TA-CBT-006-1 |
| FON-CBT-007 | §3.7 | CA-CBT-007-1, 2 ; TA-CBT-007-1 |
| FON-CBT-008 | §3.8 + combos de test des fiches | CA-CBT-008-1, 2 ; TA-CBT-008-1 |
| FON-CBT-010 | §3.9 | CA-CBT-010-1 ; TA-CBT-010-1, 2 |
| FON-DSH-001 | §4.1 | CA-DSH-001-1 à 3 ; TA-DSH-001-1, 2 |
| FON-DSH-002 | §4.2 | CA-DSH-002-1, 2 |
| FON-DSH-003 | §4.3 | CA-DSH-003-1 |
| FON-DSH-004 | §4.4 | CA-DSH-004-1, 2 ; TA-DSH-004-1 |
| FON-CHR-001 | §5 | CA-CHR-001-1, 2 ; TA-CHR-001-1 |
| FON-CHR-002 | `fighters/rubber-brawler.md` | CA-CHR-002-1 à 3 ; TA-CHR-002-1 à 6 |
| FON-CHR-003 | `fighters/void-sorcerer.md` | CA-CHR-003-1 à 3 ; TA-CHR-003-1 à 6 |
| FON-ULT-001 | §6 + fiches | CA-ULT-001-1 à 3 ; TA-ULT-001-1, 2 |
| FON-PVP-001 | §7.1 | CA-PVP-001-1, 2 |
| FON-PVP-002 | §7.2 | CA-PVP-002-1, 2 |
| FON-PVP-003 | §7.3 | CA-PVP-003-1, 2 |
| FON-PVP-004 | §7.4 | CA-PVP-004-1, 2 |
| FON-PVP-005 | §7.5 | CA-PVP-005-1 ; TA-PVP-005-1 |
| FON-PVP-006 | §7.4 | CA-PVP-006-1 ; TA-PVP-006-1 à 3 |
| FON-MVP-001 | §8.1 | TA-MVP-001-1, 2 (CA-MVP-001-1 porte sur le FFA, vague B) |
| FON-MVP-002 | §8.2 | CA-MVP-002-1, 2 ; TA-MVP-002-1 |
