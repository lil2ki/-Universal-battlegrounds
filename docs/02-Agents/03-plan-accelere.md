# Plan accéléré — Universal Battlegrounds

| Champ | Valeur |
|---|---|
| Décision source | D-07 tranchée par le propriétaire le 15/12/2026 |
| Objectif | Jeu opérationnel au plus tôt, cible 2 à 4 semaines (fin de l'abonnement du propriétaire) |
| Méthode | Livraison par vagues : Alpha jouable d'abord, puis le reste de la V1 |
| Remplace | Le calendrier S1–S22 de la roadmap du CdCF (section 21) pour l'ordre et le rythme. Le contenu des versions (V1/V2/V3) ne change pas. |

## 1. Décisions appliquées

| ID | Décision |
|---|---|
| DP-1 | Alpha = 100 joueurs simultanés sur toute l'expérience ; V1 = 1 000. |
| D-18 | Option A : serveurs Roblox standards, instances indépendantes. Pas de coordination inter-serveurs en V1. |
| D-07 | Planning accéléré par vagues (ce document). |
| D-19 | `docs/01-CdCF/` est la seule référence. |
| E-06 | CdCF v0.1 validé en l'état. |
| — | Pas d'agent Unreal Engine : aucun contenu Unreal n'est importable dans Roblox. |

## 2. Vagues

### Vague A — Alpha jouable (J1 à J10)

Contenu = jalon Alpha du CdCF (6.2) :

| Bloc | Exigences | Agents |
|---|---|---|
| Socle Rojo, configuration `[EQ]`, réseau sécurisé | ENF-*, CTR-* | AG-03, AG-04, AG-10 |
| Hub et Training | FON-HUB-*, FON-NAV-* (Must Alpha) | AG-04, AG-08, AG-13, AG-14 |
| Combat de base et dash | FON-CBT-* (Must), FON-DSH-* | AG-02, AG-04, AG-05, AG-06, AG-07 |
| Rubber Brawler, Void Sorcerer, ultimes | FON-CHR-001 à 003, FON-ULT-001 | AG-02, AG-04, AG-05, AG-06, AG-07 |
| 1v1 via disques, écran de fin, MVP simple | FON-PVP-001 à 006, FON-MVP-001/002 | AG-04, AG-08 |
| Sauvegarde | FON-PRG-* (persistance) | AG-03, AG-04, AG-10 |
| Contrôles mobiles | FON-NAV-* (mobile) | AG-08, AG-04 |
| Pass Supporter (contenu réduit) | FON-SHP-003 | AG-04, AG-08 |

Sortie de vague A : l'Alpha se joue de bout en bout dans Roblox Studio, en test local multi-clients. Les contrôles AG-09 et AG-10 sont passés.

### Vague B — V1 complète (J11 à J20)

Shade Lord (FON-CHR-004), FFA (FON-PVP-007), MVP complet, cosmétiques et emotes, progression (XP, Éclats), boutique, sons restants, finitions, optimisation. Publication V1.

### Vague C — V1.x (si le temps le permet)

2v2 (FON-PVP-008), spectateur (FON-PVP-009), maîtrise (FON-PRG-003), tutoriel (FON-NAV-013).

## 3. Compression des étapes du guide

| Étapes | Traitement accéléré |
|---|---|
| 1 Analyse fonctionnelle | Pas de document UB-REQ séparé. Les fiches de tâche citent directement les IDs FON/ENF du CdCF et leurs critères d'acceptation. |
| 2 UX/UI | Maquettes filaires livrées en même temps que le code UI, bloc par bloc. |
| 3 Architecture | Document d'architecture court (J1) puis socle de code. Il est validé avant tout code métier. |
| 4 à 10 | Développées en parallèle par blocs indépendants, dans l'ordre de dépendance de la vague. |
| 11 Tests | Continus : chaque tâche passe le contrôle AG-09 avant d'être intégrée. |
| 12 Charge | Test local multi-clients dans Studio, plus calcul de quotas (DataStore, MessagingService). Aucun test massif sur serveurs publics. |
| 13 et 14 | En fin de chaque vague. |

La règle de passage reste : AG-00 valide, AG-09 contrôle, rien n'est accepté sans preuve.

## 4. Agents et modèles

| Agent | Rôle | Modèle |
|---|---|---|
| AG-00 | Chef de projet | opus |
| AG-01 | Analyste fonctionnel | sonnet |
| AG-02 | Game designer | sonnet |
| AG-03 | Architecte Roblox | opus |
| AG-04 | Développeur Luau | opus |
| AG-05 | Animation | sonnet |
| AG-06 | VFX | sonnet |
| AG-07 | Sound designer | sonnet |
| AG-08 | UX/UI | sonnet |
| AG-09 | QA | sonnet |
| AG-10 | Sécurité et performance | opus |
| AG-11 | Documentation et release | haiku |
| AG-12 | Capacité et charge | sonnet |
| AG-13 | Artiste 3D Blender (nouveau) | sonnet |
| AG-14 | Génération d'assets fal.ai (nouveau) | sonnet |
| AG-15 | Intégrateur (nouveau) | opus |

Opus pour le code, l'architecture, la sécurité, l'intégration et la validation, où une erreur coûte cher. Sonnet pour la production de contenu. Haiku pour la documentation de release.

## 5. Pipeline d'intégration (garanti par AG-15)

### 5.1 Arborescence

```
default.project.json        Projet Rojo (source de vérité du code)
src/server/                 ServerScriptService
src/client/                 StarterPlayerScripts
src/shared/                 ReplicatedStorage.Shared (Config, Net, Assets)
assets/source/<type>/       Sources : .blend, sorties brutes fal.ai
assets/export/<type>/       Fichiers prêts pour Roblox : .fbx, .png, .ogg
assets/manifest.json        Registre unique de tous les assets
tools/check/                Vérifications automatiques
tests/                      Tests Luau (Lune)
```

### 5.2 Règles pour les assets

1. Tout asset a une entrée dans `assets/manifest.json` : `id`, `type`, `fichier`, `source` (blender / fal / studio), `agent`, `tache`, `prompt_ou_script`, `licence`, `statut`, `roblox_asset_id`.
2. Nom de fichier : `UB_<Type>_<Nom>_<Variante>` en PascalCase, sans espace ni accent.
3. Le code ne référence jamais un `rbxassetid://` en dur. Il lit `ReplicatedStorage.Shared.Assets`, généré depuis le manifeste par `tools/check/gen_assets.py`.
4. Un asset sans `roblox_asset_id` utilise un placeholder déclaré dans le manifeste. Le jeu reste jouable.
5. Limites vérifiées par `tools/check/validate_assets.py` : triangles par mesh, taille de texture (≤ 1024 px), durée et format audio, échelle, nom.
6. Aucun asset ne reproduit une marque, un personnage ou un style protégé (CTR-PI). Tout asset doit respecter les règles de modération Roblox.

### 5.3 Règles pour le code

1. Chaque fiche liste ses fichiers autorisés. Deux tâches parallèles n'ont jamais de fichier en commun. AG-15 tranche les conflits.
2. Avant d'intégrer : `tools/check/run.sh` passe (StyLua, Selene, tests Lune, validation assets, génération `Assets`).
3. Branche de travail `dev`. Un commit par tâche acceptée. `main` reçoit chaque vague validée.
4. AG-15 rédige un rapport d'intégration par tâche dans `docs/03-Suivi/rapports/T-XXX-integration.md`.

### 5.4 Définition de « terminé »

Code et assets intégrés, vérifications passées, contrôle AG-09 passé, test en jeu décrit (scénario, résultat), fiche ACCEPTÉE par AG-00.

## 6. Décisions ouvertes : défauts appliqués

Pour ne pas bloquer, ces défauts sont appliqués comme hypothèses de travail. Ils restent réversibles et le propriétaire peut les changer à tout moment.

| ID | Défaut appliqué |
|---|---|
| D-01 | Interface en anglais et français, anglais par défaut |
| D-02 | Tous les combattants V1 gratuits |
| D-03 / DP-2 | 20 joueurs par instance jusqu'à la mesure |
| D-04 | Éclats non achetables en Robux en V1 |
| D-05 | Prix du CdCF, en configuration |
| D-06 | Noms de travail des combattants conservés ; revue PI avant publication |
| D-12 | Hub « cité-arène », fin de journée |
| D-13 | Dash sur E, choix E / Q au premier lancement |
| A-03 | Le tutoriel sort des tests de l'Alpha |
| A-04 | Pass Supporter réduit à l'Alpha (avantages cosmétiques seulement) |
| A-05 | Alpha : parade incluse, combos aériens en vague B |
| A-06 | MVP simple = animation par défaut |
| A-07 | FFA en vague B |
| DP-3 | Première mesure de capacité en fin de vague A |
| E-15 | Outillage gratuit adopté : Rojo, StyLua, Selene, Lune |

## 7. Actions du propriétaire

| Action | Pourquoi | Quand |
|---|---|---|
| Installer Roblox Studio et s'y connecter | Tests en jeu, publication | J1 |
| Installer le plugin Rojo dans Studio | Synchroniser le code | J1 |
| Créer une clé fal.ai (`FAL_KEY`) et fixer un budget | Génération d'assets par AG-14 | J1 |
| Créer une clé Roblox Open Cloud (upload d'assets), optionnel | Upload automatique des assets ; sinon import manuel dans Studio | J2 |
| Choisir groupe Roblox ou compte personnel (D-09) | Propriété du jeu, pass Supporter | Avant la fin de la vague A |
| Tester l'Alpha en jeu, 15 min par jour | Seul un humain joue réellement | Dès J5 |

## 8. Risques propres à l'accélération

| Risque | Parade |
|---|---|
| Les agents ne peuvent pas jouer au jeu eux-mêmes | Tests Lune hors Studio, plus scénarios courts exécutés par le propriétaire |
| Assets générés de qualité inégale | AG-15 refuse tout asset hors limites ; les placeholders gardent le jeu jouable |
| Conflits entre agents en parallèle | Fichiers exclusifs par fiche, intégration séquentielle par AG-15 |
| Coût fal.ai | Budget fixé par le propriétaire, coût noté dans le manifeste |
| Animations : le rig R6 vient de Roblox | Export Blender au format FBX pour l'Animation Importer de Studio, ou animations créées dans Studio |
