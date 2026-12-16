"""UB_Mesh_DuelDisc_Default : disque d'inscription 1v1 (rayon 6 studs = Match1v1.Disc.Radius, FON-PVP-001).

Dalle épaisse 0,4 stud, anneau extérieur surélevé et plateau central en creux (pour un liseré lumineux de couleur d'état).
Origine au centre de la face inférieure.
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402

ASSET_ID = "UB_Mesh_DuelDisc_Default"


def build():
    ub.new_scene()
    bm = ub.new_bmesh()
    profile = [
        (0.0, 0.0),
        (5.9, 0.0),
        (6.0, 0.08),
        (6.0, 0.38),
        (5.8, 0.42),  # bord extérieur
        (5.2, 0.42),
        (5.1, 0.34),  # gorge de l'anneau
        (4.9, 0.34),
        (4.8, 0.40),
        (4.4, 0.40),
        (4.3, 0.30),  # plateau en creux
        (0.0, 0.30),
    ]
    ub.lathe(bm, profile, segments=48, axis="Z")
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Stone", ub.PALETTE["stone"]), smooth=False)
    return ub.finish_asset(ASSET_ID, obj, "Disque 1v1 rayon 6 studs, hauteur 0,42, anneau et plateau en creux")


if __name__ == "__main__":
    build()
