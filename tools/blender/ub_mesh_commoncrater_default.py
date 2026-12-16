"""UB_Mesh_CommonCrater_Default : cratère à bord relevé et fissures radiales (rayon 10 studs, comme l'onde du Ressort Météore).

Origine au centre, plan du bord à Y = 0 (fichier), fond du cratère en dessous. Déterministe (graine fixe).
"""

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402

ASSET_ID = "UB_Mesh_CommonCrater_Default"
SEGMENTS = 28
# (rayon, hauteur) des anneaux, du centre vers l'extérieur
RINGS = [(0.0, -0.55), (1.8, -0.50), (3.6, -0.35), (5.4, -0.10), (7.0, 0.25), (8.2, 0.55), (9.0, 0.40), (9.6, 0.12), (10.0, 0.0)]
BOTTOM = -1.4
FISSURE_COLUMNS = (2, 7, 12, 17, 22, 26)


def build():
    ub.new_scene()
    rng = random.Random(13)
    bm = ub.new_bmesh()
    ring_verts = []
    for radius, height in RINGS:
        if radius == 0.0:
            ring_verts.append([bm.verts.new((0.0, 0.0, height))])
            continue
        ring = []
        for i in range(SEGMENTS):
            angle = 2.0 * math.pi * i / SEGMENTS
            jitter = rng.uniform(-0.12, 0.12) if 5.0 < radius < 9.5 else 0.0
            r = radius + jitter
            z = height
            if i in FISSURE_COLUMNS and 1.5 < radius < 9.7:
                z -= 0.35 + 0.15 * rng.random()  # rainure de fissure
            ring.append(bm.verts.new((r * math.cos(angle), r * math.sin(angle), z)))
        ring_verts.append(ring)
    for lower, upper in zip(ring_verts, ring_verts[1:]):
        for i in range(SEGMENTS):
            j = (i + 1) % SEGMENTS
            if len(lower) == 1:
                bm.faces.new((lower[0], upper[i], upper[j]))
            else:
                bm.faces.new((lower[i], upper[i], upper[j], lower[j]))
    # Flanc et dessous plat (solide fermé, volume non nul).
    outer = ring_verts[-1]
    bottom_ring = [bm.verts.new((v.co.x, v.co.y, BOTTOM)) for v in outer]
    centre = bm.verts.new((0.0, 0.0, BOTTOM))
    for i in range(SEGMENTS):
        j = (i + 1) % SEGMENTS
        bm.faces.new((outer[i], bottom_ring[i], bottom_ring[j], outer[j]))
        bm.faces.new((centre, bottom_ring[j], bottom_ring[i]))
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_DarkStone", ub.PALETTE["dark_stone"]), smooth=False)
    return ub.finish_asset(ASSET_ID, obj, "Cratère rayon 10 studs, bord relevé, 6 fissures radiales, fond plat à -1,4")


if __name__ == "__main__":
    build()
