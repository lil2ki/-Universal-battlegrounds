"""UB_Mesh_TrainingDummy_Default : mannequin d'entraînement (5,15 studs de haut : tête à 4,5 + rayon 0,65), formes simples.

Socle, poteau, tonneau de paille cerclé, traverse (bras), tête ronde, cible sur la poitrine (face +Y Blender).
Origine au centre du socle, au sol.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402

ASSET_ID = "UB_Mesh_TrainingDummy_Default"


def build():
    ub.new_scene()
    bm = ub.new_bmesh()
    # Socle : disque biseauté.
    ub.lathe(bm, [(0.0, 0.0), (1.6, 0.0), (1.6, 0.25), (1.35, 0.4), (0.0, 0.4)], segments=16, axis="Z")
    # Poteau.
    ub.lathe(bm, [(0.0, 0.3), (0.28, 0.3), (0.28, 2.0), (0.0, 2.0)], segments=8, axis="Z")
    # Torse : tonneau de paille avec deux cerclages.
    ub.lathe(
        bm,
        [(0.0, 1.7), (0.8, 1.7), (0.95, 1.9), (0.95, 2.2), (1.0, 2.3), (1.0, 2.5), (0.95, 2.6), (0.95, 3.3), (1.0, 3.4), (1.0, 3.6), (0.9, 3.8), (0.0, 3.8)],
        segments=14,
        axis="Z",
    )
    # Traverse (bras) le long de X.
    ub.lathe(bm, [(0.0, -1.9), (0.2, -1.9), (0.2, 1.9), (0.0, 1.9)], segments=8, axis="X", offset=(0.0, 0.0, 3.2))
    # Tête.
    ub.add_sphere(bm, 0.65, (0.0, 0.0, 4.5), u=12, v=8)
    # Cible sur la poitrine, face +Y.
    ub.lathe(bm, [(0.0, 0.85), (0.55, 0.85), (0.55, 1.05), (0.0, 1.05)], segments=12, axis="Y", offset=(0.0, 0.0, 2.8))
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Straw", ub.PALETTE["straw"]), smooth=False)
    return ub.finish_asset(ASSET_ID, obj, "Mannequin d'entraînement : socle, poteau, torse paille, traverse, tête, cible")


if __name__ == "__main__":
    build()
