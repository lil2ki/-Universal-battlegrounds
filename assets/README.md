# Assets — règles du pipeline

Référence : `docs/02-Agents/03-plan-accelere.md` §5.2. Résumé opérationnel pour AG-05, AG-06, AG-07, AG-13, AG-14 et AG-15.

## Où ranger

| Dossier | Contenu |
|---|---|
| `assets/source/<type>/` | Sources : `.blend`, sorties brutes fal.ai |
| `assets/export/<type>/` | Fichiers prêts pour Roblox : `.fbx`, `.png`, `.ogg` |
| `assets/manifest.json` | Registre unique de tous les assets |
| `assets/fal-budget.json` | Budget fal.ai fixé par le propriétaire |

`<type>` : `mesh`, `texture`, `image`, `vfx`, `animation`, `audio`.

## Ajouter un asset

1. Nommer le fichier `UB_<Type>_<Nom>_<Variante>` en PascalCase (ex. `UB_Icon_Dash_Default.png`). `<Type>` : `Mesh`, `Texture`, `Image`, `Icon`, `UI`, `Vfx`, `Anim`, `Sfx`, `Music`.
2. Ajouter une entrée dans `assets/manifest.json` avec tous les champs décrits dans sa clé `schema`. Tant que `roblox_asset_id` est `null`, le champ `placeholder` désigne une entrée `statut: "placeholder"` du **même type** (en créer une si besoin).
3. Renseigner `mesures` dès le statut `produit` : triangles et dimensions (mesh), largeur et hauteur (images, ≤ 1024 px), durée (audio, animation).
4. Source `fal` : renseigner `cout_usd`. Aucun asset fal payant n'est accepté tant que le propriétaire n'a pas fixé `budget_total`.
5. Lancer `bash tools/check/run.sh`. Il valide le manifeste puis régénère `src/shared/Assets.luau`.

## Dans le code

Jamais de `rbxassetid://` en dur (refusé par `tools/check/check_source.py`) :

```lua
local Assets = require(ReplicatedStorage.Shared.Assets)
icon.Image = Assets.get("UB_Icon_Dash_Default")
```

Un asset non publié renvoie le contenu de son placeholder : le jeu reste jouable.

## Limites

`tools/check/asset_limits.json` (triangles, taille de texture, durée, extensions, échelle). Aucun asset ne reproduit une marque, un personnage ou un style protégé (CTR-PI). Licence obligatoire pour chaque entrée (ENF-MNT-005).
