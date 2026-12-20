"""Génère localement les textures de particules des VFX de l'Alpha (T-015). Sans réseau, déterministe (PIL).

Usage : python tools/vfx/gen_textures.py [--out assets/export/vfx]
Écrit UB_Vfx_Particle_Soft.png : disque flou blanc (RGBA, alpha en dégradé), 128x128. La teinte est appliquée en jeu
par le ParticleEmitter (palette de Config/Effects.luau). Origine : création originale (CTR-PI-01), aucune banque.
"""

from __future__ import annotations

import argparse
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SIZE = 128  # px, <= 1024 (asset_limits.json)


def soft_dot(size: int) -> Image.Image:
    image = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    centre = (size - 1) / 2
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            distance = math.hypot(x - centre, y - centre) / centre
            alpha = max(0.0, 1.0 - distance)
            pixels[x, y] = (255, 255, 255, round(255 * alpha * alpha))
    return image


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", default=str(ROOT / "assets" / "export" / "vfx"))
    args = parser.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    path = out / "UB_Vfx_Particle_Soft.png"
    soft_dot(SIZE).save(path, optimize=False)
    print(f"{path} ({SIZE}x{SIZE})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
