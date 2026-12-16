"""UB_Mesh_RubberBrawlerBeanie_Default : bonnet orange (accessoire). Origine au centre de la base, sommet vers +Y du fichier."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402

ASSET_ID = "UB_Mesh_RubberBrawlerBeanie_Default"


def build():
    ub.new_scene()
    bm = ub.new_bmesh()
    profile = [
        (0.0, 0.0),
        (0.70, 0.0),
        (0.74, 0.04),
        (0.74, 0.26),  # revers (bord retroussé)
        (0.70, 0.30),
        (0.66, 0.34),
        (0.67, 0.45),
        (0.62, 0.60),
        (0.50, 0.74),
        (0.32, 0.84),
        (0.12, 0.89),
        (0.0, 0.90),
    ]
    ub.lathe(bm, profile, segments=16, axis="Z")
    ub.add_sphere(bm, 0.14, (0.0, 0.0, 0.95), u=10, v=6)  # pompon
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Orange", ub.PALETTE["orange"]), smooth=True)
    return ub.finish_asset(ASSET_ID, obj, "Bonnet à revers et pompon, largeur 1,48 stud, hauteur ~1,1 stud")


if __name__ == "__main__":
    build()
