"""Produit les entrées de manifeste des VFX de l'Alpha (T-015) depuis src/shared/Config/Effects.luau.

Usage : python tools/vfx/gen_manifest_additions.py
Écrit docs/03-Suivi/rapports/T-015-manifest-ajouts.json (au schéma de tools/check/validate_assets.py) ;
AG-15 le fusionne dans assets/manifest.json. Un effet sans texture : fichier null, statut a_produire, placeholder PH-V.
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG = ROOT / "src" / "shared" / "Config" / "Effects.luau"
OUT = ROOT / "docs" / "03-Suivi" / "rapports" / "T-015-manifest-ajouts.json"
PLACEHOLDER = "UB_Vfx_Placeholder_Default"
LICENCE = "Création originale (code Luau, CTR-PI-01, CTR-ROB-01)"
FAMILY_DOC = {
    "Burst": "éclat Neon qui grossit et s'efface + particules",
    "Wave": "onde Neon (sphère ou disque) qui grossit ou rétrécit",
    "Zone": "disque plat Neon de la zone",
    "Cone": "cône plat en lamelles Neon + particules",
    "Orb": "sphère Neon + particules",
    "Trail": "Trail entre deux Attachment",
    "Highlight": "Highlight de la cible",
}


def catalog() -> list[tuple[str, str, int]]:
    text = CONFIG.read_text(encoding="utf-8")
    starts = list(re.finditer(r"^\t\t(UB_Vfx_\w+) = \{", text, re.MULTILINE))
    entries = []
    for index, match in enumerate(starts):
        end = starts[index + 1].start() if index + 1 < len(starts) else len(text)
        body = text[match.end() : end]
        family = re.search(r'Family = "(\w+)"', body).group(1)
        prio = int(re.search(r"Prio = (\d)", body).group(1))
        entries.append((match.group(1), family, prio))
    return entries


def main() -> int:
    assets = [
        {
            "id": PLACEHOLDER,
            "type": "vfx",
            "fichier": None,
            "source": "studio",
            "agent": "AG-06",
            "tache": "T-015",
            "prompt_ou_script": "Aucun fichier : Part Neon, transparence 0,5, forme et couleur du combattant (PH-V de alpha-assets.md §0), construite par src/client/Effects",
            "licence": "Sans objet (primitive Roblox)",
            "statut": "placeholder",
            "roblox_asset_id": None,
            "placeholder": None,
            "mesures": {},
        },
        {
            "id": "UB_Vfx_Particle_Soft",
            "type": "vfx",
            "fichier": "assets/export/vfx/UB_Vfx_Particle_Soft.png",
            "source": "studio",
            "agent": "AG-06",
            "tache": "T-015",
            "prompt_ou_script": "python tools/vfx/gen_textures.py (PIL, disque flou blanc 128x128, teinté par le ParticleEmitter)",
            "licence": "Création originale (script PIL, CTR-PI-01)",
            "statut": "produit",
            "roblox_asset_id": None,
            "placeholder": PLACEHOLDER,
            "mesures": {"largeur": 128, "hauteur": 128},
        },
    ]
    for effect_id, family, prio in catalog():
        assets.append(
            {
                "id": effect_id,
                "type": "vfx",
                "fichier": None,
                "source": "studio",
                "agent": "AG-06",
                "tache": "T-015",
                "prompt_ou_script": f"Module de code src/client/Effects (famille {family} : {FAMILY_DOC[family]}), réglages dans "
                f"src/shared/Config/Effects.luau ; priorité P{prio}",
                "licence": LICENCE,
                "statut": "a_produire",
                "roblox_asset_id": None,
                "placeholder": PLACEHOLDER,
            }
        )
    OUT.write_text(json.dumps({"assets": assets}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{OUT} : {len(assets)} entrée(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
