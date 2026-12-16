"""Génère src/shared/Assets.luau depuis assets/manifest.json (plan accéléré §5.2 point 3).

Le code du jeu ne contient jamais de rbxassetid en dur : il appelle Assets.get("UB_...").
Un asset sans roblox_asset_id reçoit le contenu de son placeholder (chaîne vide si le placeholder
n'est pas publié) : le jeu reste jouable.

Usage : python tools/check/gen_assets.py [--check]
  --check : n'écrit rien, code 1 si le fichier généré n'est pas à jour.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "assets" / "manifest.json"
OUTPUT = ROOT / "src" / "shared" / "Assets.luau"


def _content(entry: dict, by_id: dict, depth: int = 0) -> str:
    if entry.get("roblox_asset_id") is not None:
        return f"rbxassetid://{int(entry['roblox_asset_id'])}"
    ref = entry.get("placeholder")
    if depth < 4 and isinstance(ref, str) and ref in by_id and ref != entry["id"]:
        return _content(by_id[ref], by_id, depth + 1)
    return ""


def render(manifest: dict) -> str:
    entries = [e for e in manifest["assets"] if e.get("statut") != "rejete"]
    by_id = {e["id"]: e for e in entries}
    lines = [
        "--!strict",
        "-- FICHIER GÉNÉRÉ par tools/check/gen_assets.py depuis assets/manifest.json. Ne pas modifier à la main.",
        '-- Usage : local Assets = require(ReplicatedStorage.Shared.Assets) ; label.Image = Assets.get("UB_Icon_Dash_Default")',
        "-- Un id inconnu renvoie une chaîne vide (jeu jouable) et un avertissement.",
        "",
        "local CONTENT: { [string]: string } = {",
    ]
    for asset_id in sorted(by_id):
        lines.append(f'\t{asset_id} = "{_content(by_id[asset_id], by_id)}",')
    lines += [
        "}",
        "",
        "local Assets = {}",
        "",
        "function Assets.get(id: string): string",
        "\tlocal content = CONTENT[id]",
        "\tif content == nil then",
        '\t\twarn("[Assets] id inconnu : " .. id)',
        '\t\treturn ""',
        "\tend",
        "\treturn content",
        "end",
        "",
        "function Assets.has(id: string): boolean",
        "\treturn CONTENT[id] ~= nil",
        "end",
        "",
        "return table.freeze(Assets)",
        "",
    ]
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)

    with MANIFEST.open(encoding="utf-8") as handle:
        manifest = json.load(handle)
    text = render(manifest)
    current = OUTPUT.read_text(encoding="utf-8") if OUTPUT.exists() else None

    if args.check:
        if current != text:
            print("gen_assets : src/shared/Assets.luau n'est pas à jour (lancer gen_assets.py)")
            return 1
        print("gen_assets : Assets.luau à jour")
        return 0

    if current != text:
        OUTPUT.write_bytes(text.encode("utf-8"))
        print(f"gen_assets : Assets.luau régénéré ({len(manifest['assets'])} entrée(s))")
    else:
        print("gen_assets : Assets.luau déjà à jour")
    return 0


if __name__ == "__main__":
    sys.exit(main())
