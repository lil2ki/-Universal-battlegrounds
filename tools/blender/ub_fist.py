"""Poing bandé paramétrable (partagé par UB_Mesh_RubberBrawlerFist_Default et UB_Mesh_RubberBrawlerArm_Colossus).

Forme originale (PI, HYP-T006-01) : poing arrondi, manchette de bandages en anneaux, quatre phalanges saillantes.
Axe du coup = +Y Blender (devient Z dans le fichier FBX), poignet en y = -rayon.
"""

from __future__ import annotations

import ub_blender as ub


def build_fist(radius: float, segments: int, wraps: int, knuckle_subdiv_u: int, knuckle_v: int):
    """Retourne un bmesh. `radius` = rayon de la paume ; `wraps` = nombre d'anneaux de bandage sur la manchette."""
    bm = ub.new_bmesh()
    r = radius
    # Manchette (poignet) : cylindre à anneaux de bandage, de y = -1.6 r à y = -0.35 r.
    profile = [(0.0, -1.6 * r), (0.62 * r, -1.6 * r)]
    span = 1.2 * r
    for i in range(wraps):
        y0 = -1.55 * r + span * i / wraps
        y1 = -1.55 * r + span * (i + 1) / wraps
        profile.append((0.74 * r, y0 + 0.15 * (y1 - y0)))
        profile.append((0.74 * r, y0 + 0.65 * (y1 - y0)))
        profile.append((0.64 * r, y1))
    # Paume : arrondi progressif jusqu'à l'avant du poing.
    profile += [
        (0.80 * r, -0.30 * r),
        (0.95 * r, 0.00),
        (1.00 * r, 0.30 * r),
        (0.92 * r, 0.62 * r),
        (0.70 * r, 0.88 * r),
        (0.38 * r, 1.00 * r),
        (0.0, 1.02 * r),
    ]
    ub.lathe(bm, profile, segments=segments, axis="Y")
    # Phalanges : quatre bosses à l'avant, en arc.
    for k in range(4):
        x = (k - 1.5) * 0.46 * r
        z = 0.12 * r - abs(k - 1.5) * 0.06 * r
        ub.add_sphere(bm, 0.24 * r, (x, 0.82 * r, z + 0.28 * r), u=knuckle_subdiv_u, v=knuckle_v)
    return bm
