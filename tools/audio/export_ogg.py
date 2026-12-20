"""Export des sons de l'Alpha (T-016) : WAV source -> OGG Vorbis, contrôles et entrées de manifeste.

Usage : python tools/audio/export_ogg.py [--src assets/source/audio] [--out assets/export/audio]
        [--manifest-out docs/03-Suivi/rapports/T-016-manifest-ajouts.json] [--check-only]
Dépendances : numpy, soundfile (libsndfile avec Vorbis). Aucun réseau.
Contrôles (code de sortie 1 en cas d'échec) : effet <= 3 s, boucle <= 8 s, pic <= -1 dBFS,
boucle sans saut audible entre la dernière et la première valeur.
Les mesures du manifeste (duree_s, pic_dbfs, rms_dbfs, saut_boucle) sont prises sur l'OGG exporté puis décodé ;
avec --check-only, elles portent sur le WAV source. Les mesures du WAV restent dans tools/audio/measures.json.
Reproductibilité : les WAV sont identiques bit à bit (graine = CRC32 de l'id, voir synth.py) ;
les OGG en dérivent mais Vorbis écrit un numéro de série de flux aléatoire : on compare les WAV, pas les OGG.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parent))
import synth  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
MAX_EFFECT_S = 3.0
MAX_LOOP_S = 8.0
MAX_PEAK_DBFS = -1.0
MAX_LOOP_JUMP = 0.05  # écart relatif maximal entre dernier et premier échantillon d'une boucle
LICENCE = "Création originale (synthèse procédurale locale, tools/audio/synth.py ; CTR-PI-03, RG-AUD-04 ; aucune banque, aucune voix)"
BLIP = "UB_Sfx_Placeholder_Blip"
SILENT = "UB_Sfx_Placeholder_Silent"

# Repli déclaré dans le manifeste (alpha-assets.md) : PH-S0 pour les sons secondaires, PH-S1 sinon.
SILENT_FALLBACK = {
    "UB_Sfx_CommonWhiff_Default",
    "UB_Sfx_RubberBrawlerM1_Swing",
    "UB_Sfx_RubberBrawlerM1_FinisherTwang",
    "UB_Sfx_RubberBrawlerDash_Twang",
    "UB_Sfx_RubberBrawlerSpawn_Bounce",
    "UB_Sfx_RubberBrawlerDeath_Default",
    "UB_Sfx_VoidSorcererM1_Swing",
    "UB_Sfx_VoidSorcererDash_Zip",
    "UB_Sfx_VoidSorcererSpawn_Rift",
    "UB_Sfx_VoidSorcererDeath_Default",
}


def measure(x: np.ndarray, loop: bool) -> tuple[dict, list[str]]:
    stats = synth.stats(x)
    errors: list[str] = []
    limit = MAX_LOOP_S if loop else MAX_EFFECT_S
    if stats["duree_s"] > limit:
        errors.append(f"durée {stats['duree_s']} s > {limit} s")
    if stats["pic_dbfs"] > MAX_PEAK_DBFS:
        errors.append(f"pic {stats['pic_dbfs']} dBFS > {MAX_PEAK_DBFS}")
    if loop:
        jump = abs(float(x[0]) - float(x[-1])) / max(float(np.max(np.abs(x))), 1e-9)
        stats["saut_boucle"] = round(jump, 4)
        if jump > MAX_LOOP_JUMP:
            errors.append(f"saut au bouclage {jump:.3f} > {MAX_LOOP_JUMP}")
    return stats, errors


def entry(sound_id: str, stats: dict, loop: bool) -> dict:
    is_blip = sound_id == BLIP
    fallback = None if is_blip else (SILENT if sound_id in SILENT_FALLBACK else BLIP)
    return {
        "id": sound_id,
        "type": "audio",
        "fichier": f"assets/export/audio/{sound_id}.ogg",
        "source": "studio",
        "agent": "AG-07",
        "tache": "T-016",
        "prompt_ou_script": f"python tools/audio/synth.py --only {sound_id} puis python tools/audio/export_ogg.py (graine = CRC32 de l'id)",
        "licence": LICENCE,
        "statut": "placeholder" if is_blip else "exporte",
        "roblox_asset_id": None,
        "placeholder": fallback,
        "mesures": {
            "duree_s": stats["duree_s"],
            "pic_dbfs": stats["pic_dbfs"],
            "rms_dbfs": stats["rms_dbfs"],
            "boucle": loop,
            "format": "ogg vorbis mono 44100 Hz",
        },
    }


def silent_entry() -> dict:
    return {
        "id": SILENT,
        "type": "audio",
        "fichier": None,
        "source": "studio",
        "agent": "AG-07",
        "tache": "T-016",
        "prompt_ou_script": "Aucun contenu : silence (PH-S0 de alpha-assets.md), le lecteur ne crée aucun Sound",
        "licence": "Sans objet (aucun contenu)",
        "statut": "placeholder",
        "roblox_asset_id": None,
        "placeholder": None,
        "mesures": {},
    }


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--src", default=str(ROOT / "assets" / "source" / "audio"))
    p.add_argument("--out", default=str(ROOT / "assets" / "export" / "audio"))
    p.add_argument("--manifest-out", default=str(ROOT / "docs" / "03-Suivi" / "rapports" / "T-016-manifest-ajouts.json"))
    p.add_argument("--check-only", action="store_true")
    args = p.parse_args(argv)
    src, out = Path(args.src), Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    failures = 0
    entries = [silent_entry()]
    for sound_id, (_fn, loop) in synth.SOUNDS.items():
        wav = src / f"{sound_id}.wav"
        if not wav.is_file():
            print(f"MANQUE  {sound_id}")
            failures += 1
            continue
        x, rate = sf.read(str(wav), dtype="float64")
        if rate != synth.SR or x.ndim != 1:
            print(f"FORMAT  {sound_id} : {rate} Hz, {x.ndim} canal(aux)")
            failures += 1
            continue
        stats, errors = measure(x, loop)
        if not args.check_only:
            target = out / f"{sound_id}.ogg"
            sf.write(str(target), x, rate, format="OGG", subtype="VORBIS")
            back, back_rate = sf.read(str(target), dtype="float64")
            if back_rate != synth.SR:
                errors.append(f"OGG relu à {back_rate} Hz")
            else:
                # Mesures et contrôles sur l'OGG exporté (décodé), pas sur le WAV source (T-016 AN-01, AG-15).
                stats, errors = measure(back, loop)
        for e in errors:
            print(f"ECHEC   {sound_id} : {e}")
        failures += len(errors)
        entries.append(entry(sound_id, stats, loop))
        print(f"ok      {sound_id:46s} {stats}")

    if not args.check_only:
        doc = {
            "description": "Entrées de manifeste de T-016 à fusionner par AG-15 dans assets/manifest.json (ajouts seulement).",
            "assets": entries,
        }
        Path(args.manifest_out).write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"{len(entries)} entrée(s), {failures} échec(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
