"""Contrôle des sources Luau (T-005 critère 4, RG-GEN-03, plan accéléré §5.2 point 3).

1. Aucun littéral numérique autre que 0 et 1 hors src/shared/Config/ (valeurs [EQ] en configuration).
2. Aucun « rbxassetid » hors src/shared/Assets.luau (généré depuis le manifeste).

Commentaires et chaînes sont ignorés. Usage : python tools/check/check_source.py [racine_src]
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ALLOWED_NUMBERS = {"0", "1"}
CONFIG_DIR = Path("src/shared/Config")
GENERATED_ASSETS = Path("src/shared/Assets.luau")

NUMBER_RE = re.compile(r"(?<![\w.])(0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*(?:\.\d*)?(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)")


def strip_comments_and_strings(source: str) -> str:
    """Remplace commentaires et chaînes par des espaces (les sauts de ligne sont conservés)."""
    out: list[str] = []
    i, n = 0, len(source)

    def blank(text: str) -> str:
        return "".join("\n" if c == "\n" else " " for c in text)

    while i < n:
        c = source[i]
        if source.startswith("--", i):
            long_match = re.match(r"--\[(=*)\[", source[i:])
            if long_match:
                close = "]" + long_match.group(1) + "]"
                end = source.find(close, i + long_match.end())
                end = n if end == -1 else end + len(close)
            else:
                end = source.find("\n", i)
                end = n if end == -1 else end
            out.append(blank(source[i:end]))
            i = end
        elif c == "[" and re.match(r"\[(=*)\[", source[i:]):
            m = re.match(r"\[(=*)\[", source[i:])
            close = "]" + m.group(1) + "]"
            end = source.find(close, i + m.end())
            end = n if end == -1 else end + len(close)
            out.append(blank(source[i:end]))
            i = end
        elif c in ("'", '"', "`"):
            j = i + 1
            while j < n and source[j] != c:
                j += 2 if source[j] == "\\" else 1
            out.append(blank(source[i : j + 1]))
            i = j + 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def check_file(path: Path, rel: Path) -> list[str]:
    errors: list[str] = []
    text = path.read_text(encoding="utf-8")
    is_generated = rel == GENERATED_ASSETS
    if not is_generated and "rbxassetid" in text.lower():
        for number, line in enumerate(text.splitlines(), 1):
            if "rbxassetid" in line.lower():
                errors.append(f"{rel}:{number} : rbxassetid en dur (utiliser Shared.Assets)")
    is_config = CONFIG_DIR in rel.parents
    if not is_config and not is_generated:
        code = strip_comments_and_strings(text)
        for number, line in enumerate(code.splitlines(), 1):
            for match in NUMBER_RE.finditer(line):
                if match.group(1) not in ALLOWED_NUMBERS:
                    errors.append(f"{rel}:{number} : nombre en dur '{match.group(1)}' (déplacer dans src/shared/Config)")
    return errors


def main(argv: list[str]) -> int:
    root = Path(argv[1]).resolve() if len(argv) > 1 else ROOT
    files = sorted((root / "src").rglob("*.luau")) + sorted((root / "src").rglob("*.lua"))
    errors: list[str] = []
    for path in files:
        errors.extend(check_file(path, path.relative_to(root)))
    if errors:
        print(f"check_source : {len(errors)} problème(s)")
        for error in errors:
            print(f"  - {error}")
        return 1
    print(f"check_source : {len(files)} fichier(s) Luau conformes (aucun nombre en dur hors Config, aucun rbxassetid en dur)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
