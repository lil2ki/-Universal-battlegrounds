"""Valide assets/manifest.json (plan accéléré §5.2, ENF-MNT-005).

Usage : python tools/check/validate_assets.py [--manifest CHEMIN] [--budget CHEMIN] [--limits CHEMIN]
Code de sortie 0 si le manifeste est valide, 1 sinon (erreurs listées).
"""

from __future__ import annotations

import argparse
import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

REQUIRED_FIELDS = (
    "id",
    "type",
    "fichier",
    "source",
    "agent",
    "tache",
    "prompt_ou_script",
    "licence",
    "statut",
    "roblox_asset_id",
)
TEXT_FIELDS = ("id", "type", "source", "agent", "tache", "prompt_ou_script", "licence", "statut")

PREFIX_TO_TYPE = {
    "Mesh": "mesh",
    "Texture": "texture",
    "Image": "image",
    "Icon": "image",
    "UI": "image",
    "Vfx": "vfx",
    "Anim": "animation",
    "Sfx": "audio",
    "Music": "audio",
}
SOURCES = {"blender", "fal", "studio"}
STATUSES = {"placeholder", "a_produire", "produit", "exporte", "publie", "rejete"}
STATUSES_WITHOUT_FILE = {"placeholder", "a_produire"}
STATUSES_FILE_MUST_EXIST = {"exporte", "publie"}
STATUSES_WITHOUT_MEASURES = {"placeholder", "a_produire", "rejete"}

ID_RE = re.compile(r"^UB_(?P<prefix>[A-Z][A-Za-z]*)_[A-Z][A-Za-z0-9]*_[A-Z][A-Za-z0-9]*$")
AGENT_RE = re.compile(r"^AG-\d{2}$")
TASK_RE = re.compile(r"^T-\d{3}$")


def _is_positive_int(value) -> bool:
    return isinstance(value, int) and not isinstance(value, bool) and value > 0


def _is_number(value) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _png_size(path: Path):
    """Retourne (largeur, hauteur) d'un PNG, ou None si le fichier n'est pas un PNG lisible."""
    with path.open("rb") as handle:
        header = handle.read(24)
    if len(header) < 24 or header[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", header[16:24])


def _check_measures(entry: dict, limits: dict, root: Path, where: str) -> list[str]:
    errors: list[str] = []
    kind = entry["type"]
    measures = entry.get("mesures")
    if not isinstance(measures, dict):
        return [f"{where} : 'mesures' manquant ou invalide (obligatoire au statut {entry['statut']})"]

    if kind == "mesh":
        triangles = measures.get("triangles")
        if not _is_positive_int(triangles):
            errors.append(f"{where} : mesures.triangles manquant")
        elif triangles > limits["mesh_triangles_max"]:
            errors.append(f"{where} : {triangles} triangles > {limits['mesh_triangles_max']}")
        dims = measures.get("dimensions_studs")
        if not (isinstance(dims, list) and len(dims) == 3 and all(_is_number(d) and d > 0 for d in dims)):
            errors.append(f"{where} : mesures.dimensions_studs [x, y, z] manquant (échelle)")
        elif max(dims) > limits["mesh_dimension_studs_max"]:
            errors.append(f"{where} : échelle {max(dims)} studs > {limits['mesh_dimension_studs_max']}")
    elif kind in ("texture", "image", "vfx"):
        width, height = measures.get("largeur"), measures.get("hauteur")
        if not (_is_positive_int(width) and _is_positive_int(height)):
            errors.append(f"{where} : mesures.largeur / mesures.hauteur manquants")
        else:
            px_max = limits["texture_px_max"]
            if width > px_max or height > px_max:
                errors.append(f"{where} : texture {width}x{height} > {px_max} px")
            fichier = entry.get("fichier")
            if fichier and fichier.lower().endswith(".png") and (root / fichier).is_file():
                real = _png_size(root / fichier)
                if real is not None and real != (width, height):
                    errors.append(f"{where} : taille déclarée {width}x{height} ≠ fichier {real[0]}x{real[1]}")
                if real is not None and max(real) > px_max:
                    errors.append(f"{where} : fichier {real[0]}x{real[1]} > {px_max} px")
    elif kind in ("audio", "animation"):
        duration = measures.get("duree_s")
        if not (_is_number(duration) and duration > 0):
            errors.append(f"{where} : mesures.duree_s manquant")
        else:
            if kind == "animation":
                limit = limits["animation_duration_max_s"]
            elif entry["id"].startswith("UB_Music_"):
                limit = limits["music_duration_max_s"]
            else:
                limit = limits["sfx_duration_max_s"]
            if duration > limit:
                errors.append(f"{where} : durée {duration} s > {limit} s")
    return errors


def validate_manifest(manifest: dict, budget: dict, limits: dict, root: Path = ROOT) -> list[str]:
    """Retourne la liste des erreurs (vide si le manifeste est valide)."""
    errors: list[str] = []
    if not isinstance(manifest, dict) or not isinstance(manifest.get("assets"), list):
        return ["manifeste : clé 'assets' (liste) absente"]
    if manifest.get("version") != 1:
        errors.append("manifeste : version attendue 1")

    entries = manifest["assets"]
    by_id: dict[str, dict] = {}
    fal_total = 0.0

    for index, entry in enumerate(entries):
        where = f"assets[{index}]"
        if not isinstance(entry, dict):
            errors.append(f"{where} : entrée non objet")
            continue
        missing = [field for field in REQUIRED_FIELDS if field not in entry]
        if missing:
            errors.append(f"{where} : champs manquants : {', '.join(missing)}")
            continue
        empty = [f for f in TEXT_FIELDS if not isinstance(entry[f], str) or not entry[f].strip()]
        if empty:
            errors.append(f"{where} : champs vides ou non textuels : {', '.join(empty)}")
            continue

        asset_id = entry["id"]
        where = f"{where} ({asset_id})"
        if asset_id in by_id:
            errors.append(f"{where} : id en double")
        by_id[asset_id] = entry

        match = ID_RE.match(asset_id)
        if not match:
            errors.append(f"{where} : nom hors convention UB_<Type>_<Nom>_<Variante>")
        else:
            expected_type = PREFIX_TO_TYPE.get(match.group("prefix"))
            if expected_type is None:
                errors.append(f"{where} : <Type> inconnu '{match.group('prefix')}'")
            elif expected_type != entry["type"]:
                errors.append(f"{where} : type '{entry['type']}' incohérent avec le préfixe (attendu {expected_type})")

        if entry["type"] not in limits["extensions"]:
            errors.append(f"{where} : type inconnu '{entry['type']}'")
            continue
        if entry["source"] not in SOURCES:
            errors.append(f"{where} : source '{entry['source']}' hors {sorted(SOURCES)}")
        if not AGENT_RE.match(entry["agent"]):
            errors.append(f"{where} : agent attendu AG-XX")
        if not TASK_RE.match(entry["tache"]):
            errors.append(f"{where} : tâche attendue T-XXX")
        status = entry["statut"]
        if status not in STATUSES:
            errors.append(f"{where} : statut '{status}' hors {sorted(STATUSES)}")
            continue

        asset_id_value = entry["roblox_asset_id"]
        if asset_id_value is not None and not _is_positive_int(asset_id_value):
            errors.append(f"{where} : roblox_asset_id doit être un entier positif ou null")
        if status == "publie" and asset_id_value is None:
            errors.append(f"{where} : statut publie sans roblox_asset_id")

        fichier = entry["fichier"]
        if fichier is None:
            if status not in STATUSES_WITHOUT_FILE:
                errors.append(f"{where} : fichier obligatoire au statut {status}")
        elif not isinstance(fichier, str):
            errors.append(f"{where} : fichier doit être un chemin ou null")
        else:
            path = Path(fichier)
            if not (fichier.startswith(f"assets/export/{entry['type']}/") or fichier.startswith("assets/source/")):
                errors.append(f"{where} : fichier hors assets/export/{entry['type']}/ et assets/source/")
            if path.stem != asset_id:
                errors.append(f"{where} : nom de fichier '{path.name}' ≠ id")
            if path.suffix.lower() not in limits["extensions"][entry["type"]]:
                errors.append(f"{where} : extension {path.suffix} non admise pour {entry['type']}")
            if status in STATUSES_FILE_MUST_EXIST and not (root / fichier).is_file():
                errors.append(f"{where} : fichier introuvable {fichier}")

        if status not in STATUSES_WITHOUT_MEASURES:
            errors.extend(_check_measures(entry, limits, root, where))

        if entry["source"] == "fal":
            cost = entry.get("cout_usd")
            if not (_is_number(cost) and cost >= 0):
                errors.append(f"{where} : cout_usd obligatoire pour une source fal")
            else:
                fal_total += cost
                cap = budget.get("plafond_par_asset")
                if cap is not None and cost > cap:
                    errors.append(f"{where} : coût {cost} > plafond par asset {cap}")

    # Placeholders : un asset non publié doit pointer vers un placeholder du même type (jeu toujours jouable).
    for asset_id, entry in by_id.items():
        if entry["statut"] in ("placeholder", "rejete") or entry["roblox_asset_id"] is not None:
            continue
        ref = entry.get("placeholder")
        target = by_id.get(ref) if isinstance(ref, str) else None
        if target is None or target["statut"] != "placeholder":
            errors.append(f"{asset_id} : 'placeholder' doit désigner une entrée statut placeholder")
        elif target["type"] != entry["type"]:
            errors.append(f"{asset_id} : placeholder '{ref}' de type {target['type']} ≠ {entry['type']}")

    total_budget = budget.get("budget_total")
    if fal_total > 0 and total_budget is None:
        errors.append(f"budget fal : dépense {fal_total} USD alors que budget_total n'est pas fixé")
    elif total_budget is not None and fal_total > total_budget:
        errors.append(f"budget fal : dépense {fal_total} USD > budget {total_budget} USD")

    return errors


def _load(path: Path) -> dict:
    with path.open(encoding="utf-8") as handle:
        return json.load(handle)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", default=str(ROOT / "assets" / "manifest.json"))
    parser.add_argument("--budget", default=str(ROOT / "assets" / "fal-budget.json"))
    parser.add_argument("--limits", default=str(ROOT / "tools" / "check" / "asset_limits.json"))
    args = parser.parse_args(argv)

    try:
        manifest = _load(Path(args.manifest))
        budget = _load(Path(args.budget))
        limits = _load(Path(args.limits))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"validate_assets : lecture impossible : {exc}")
        return 1

    errors = validate_manifest(manifest, budget, limits, ROOT)
    if errors:
        print(f"validate_assets : {len(errors)} erreur(s)")
        for error in errors:
            print(f"  - {error}")
        return 1
    print(f"validate_assets : manifeste valide ({len(manifest['assets'])} entrée(s))")
    return 0


if __name__ == "__main__":
    sys.exit(main())
