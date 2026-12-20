"""Génère src/shared/Strings/Table.luau depuis docs/06-UX/strings.md (T-012, RG-GEN-08, D-01).

Règles (strings.md §1) : chaque ligne d'un tableau « | Clé | EN | FR | » devient une entrée.
Les clés sont uniques ; EN et FR non vides ; aucune clé hors du motif minuscules.points_tirets.

Usage :
  python tools/gen_strings.py          écrit le fichier
  python tools/gen_strings.py --check  code 1 si le fichier n'est pas à jour (pour run.sh)
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "docs" / "06-UX" / "strings.md"
TARGET = ROOT / "src" / "shared" / "Strings" / "Table.luau"

HEADER_RE = re.compile(r"^\|\s*Clé\s*\|\s*EN\s*\|\s*FR\s*\|\s*$")
SEPARATOR_RE = re.compile(r"^\|\s*-+\s*\|")
KEY_RE = re.compile(r"^[a-z0-9_]+(\.[a-z0-9_]+)+$")


def parse(text: str) -> list[tuple[str, str, str]]:
    entries: list[tuple[str, str, str]] = []
    seen: set[str] = set()
    in_table = False
    for number, raw in enumerate(text.splitlines(), 1):
        line = raw.strip()
        if HEADER_RE.match(line):
            in_table = True
            continue
        if not in_table:
            continue
        if not line.startswith("|"):
            in_table = False
            continue
        if SEPARATOR_RE.match(line):
            continue
        cells = [cell.strip() for cell in line.strip("|").split("|")]
        if len(cells) != 3:
            raise ValueError(f"strings.md:{number} : 3 colonnes attendues, {len(cells)} trouvées")
        key, en, fr = cells
        if not KEY_RE.match(key):
            raise ValueError(f"strings.md:{number} : clé invalide « {key} »")
        if key in seen:
            raise ValueError(f"strings.md:{number} : clé en double « {key} »")
        if en == "" or fr == "":
            raise ValueError(f"strings.md:{number} : valeur vide pour « {key} »")
        seen.add(key)
        entries.append((key, en, fr))
    if not entries:
        raise ValueError("strings.md : aucune entrée trouvée")
    return entries


def lua_string(value: str) -> str:
    """Littéral Luau au format StyLua « AutoPreferDouble » : guillemets simples si la chaîne contient
    des guillemets doubles et aucun simple (sinon StyLua --check échoue sur la table générée)."""
    escaped = value.replace("\\", "\\\\").replace("\n", "\\n")
    if '"' in value and "'" not in value:
        return f"'{escaped}'"
    escaped = escaped.replace('"', '\\"')
    return f'"{escaped}"'


def render(entries: list[tuple[str, str, str]]) -> str:
    lines = [
        "--!strict",
        "-- FICHIER GÉNÉRÉ par tools/gen_strings.py depuis docs/06-UX/strings.md. Ne pas modifier à la main.",
        "-- Usage : passer par ReplicatedStorage.Shared.Strings (get, format, langue), jamais par cette table.",
        "",
        "local EN: { [string]: string } = {",
    ]
    for key, en, _ in entries:
        lines.append(f"\t[{lua_string(key)}] = {lua_string(en)},")
    lines.append("}")
    lines.append("")
    lines.append("local FR: { [string]: string } = {")
    for key, _, fr in entries:
        lines.append(f"\t[{lua_string(key)}] = {lua_string(fr)},")
    lines.append("}")
    lines.append("")
    lines.append("local Keys: { string } = {")
    for key, _, _ in entries:
        lines.append(f"\t{lua_string(key)},")
    lines.append("}")
    lines.append("")
    lines.append("return table.freeze({")
    lines.append("\tEN = table.freeze(EN),")
    lines.append("\tFR = table.freeze(FR),")
    lines.append("\tKeys = table.freeze(Keys),")
    lines.append("})")
    return "\n".join(lines) + "\n"


def main(argv: list[str]) -> int:
    try:
        entries = parse(SOURCE.read_text(encoding="utf-8"))
    except ValueError as error:
        print(f"gen_strings : {error}")
        return 1
    content = render(entries)
    current = TARGET.read_text(encoding="utf-8") if TARGET.exists() else None
    if "--check" in argv:
        if current != content:
            print("gen_strings : src/shared/Strings/Table.luau n'est pas à jour (lancer python tools/gen_strings.py)")
            return 1
        print(f"gen_strings : {len(entries)} clé(s) EN/FR, table à jour")
        return 0
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    if current != content:
        TARGET.write_text(content, encoding="utf-8", newline="\n")
    print(f"gen_strings : {len(entries)} clé(s) EN/FR écrites dans {TARGET.relative_to(ROOT).as_posix()}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
