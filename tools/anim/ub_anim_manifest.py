"""Genere docs/03-Suivi/rapports/T-014-manifest-ajouts.json (ajouts a fusionner par AG-15) et le tableau des preuves.

    python tools/anim/ub_anim_manifest.py

Lit tools/anim/ub_anim_catalog.py et assets/source/animation/measures.json (produit par ub_anim_build.py).
Camera (P2) : pas de contenu Blender R6, statut a_produire, repli PH-A (orbite scriptee cote client).
"""

from __future__ import annotations

import json
from pathlib import Path

import ub_anim_catalog as cat

ROOT = Path(__file__).resolve().parents[2]
MEASURES = json.loads((ROOT / "assets/source/animation/measures.json").read_text(encoding="utf-8"))
PH = "UB_Anim_Placeholder_Default"
LICENCE = "Création originale (keyframes générées par script, rig R6 Blender ; CTR-PI-01 et CTR-PI-02 : aucune capture, aucune pose emblématique)"

assets = [
    {
        "id": PH,
        "type": "animation",
        "fichier": None,
        "source": "studio",
        "agent": "AG-05",
        "tache": "T-014",
        "prompt_ou_script": "Aucun contenu : pose R6 par défaut (PH-A), durée de l'action conservée par src/client/Animation/AnimationPlayer.luau",
        "licence": "Sans objet (aucun contenu)",
        "statut": "placeholder",
        "roblox_asset_id": None,
        "placeholder": None,
        "mesures": {},
    }
]
rows = []
for e in cat.ENTRIES:
    m = MEASURES.get(e["id"])
    entry = {
        "id": e["id"],
        "type": "animation",
        "fichier": f"assets/export/animation/{e['id']}.fbx" if m else None,
        "source": "blender",
        "agent": "AG-05",
        "tache": "T-014",
        "prompt_ou_script": (
            "blender -b -P tools/anim/ub_anim_build.py -- --only " + e["id"] + " (catalogue tools/anim/ub_anim_catalog.py)"
            if m
            else "Trajectoire de caméra : non produite en Blender R6 ; repli = orbite lente scriptée côté client (alpha-assets.md)"
        ),
        "licence": LICENCE,
        "statut": "exporte" if m else "a_produire",
        "roblox_asset_id": None,
        "placeholder": PH,
        "mesures": {},
    }
    if m:
        entry["mesures"] = {
            "duree_s": m["duree_s"],
            "frames_60fps": m["frames"],
            "duree_fbx_relue_s": m["duree_fbx_s"],
            "boucle": m["boucle"],
            "priorite_roblox": m["priorite_roblox"],
            "marqueurs_frames": m["marqueurs"],
        }
    assets.append(entry)
    rows.append((e, m))

out = {"description": "Entrées de manifeste de T-014 à fusionner par AG-15 dans assets/manifest.json (ajouts seulement).", "assets": assets}
(ROOT / "docs/03-Suivi/rapports/T-014-manifest-ajouts.json").write_text(json.dumps(out, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

lines = ["| ID | Prio | Config (f) | Durée (s) | FBX relu (s) | Écart (f) | Boucle | Marqueurs | Statut |", "|---|---|---|---|---|---|---|---|---|"]
for e, m in rows:
    if m:
        gap = round((m["duree_fbx_s"] - e["frames"] / cat.FPS) * cat.FPS, 2)
        mk = ", ".join(f"{n}@{f}" for f, n in m["marqueurs"])
        lines.append(f"| {e['id']} | {e['prio']} | {e['frames']} | {m['duree_s']} | {m['duree_fbx_s']} | {gap} | {'oui' if m['boucle'] else 'non'} | {mk} | exporte |")
    else:
        lines.append(f"| {e['id']} | {e['prio']} | {e['frames']} | - | - | - | non | - | a_produire (caméra) |")
(ROOT / "docs/03-Suivi/rapports/T-014-tableau.md.tmp").write_text("\n".join(lines) + "\n", encoding="utf-8")
print(len(assets), "entrées")
