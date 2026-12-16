"""UB_Mesh_RubberBrawlerFist_Default : poing bandé détaché (~1,2 stud). Origine au centre de la paume."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402
import ub_fist  # noqa: E402

ASSET_ID = "UB_Mesh_RubberBrawlerFist_Default"


def build():
    ub.new_scene()
    bm = ub_fist.build_fist(radius=0.6, segments=12, wraps=2, knuckle_subdiv_u=8, knuckle_v=5)
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Bandage", ub.PALETTE["bandage"]), smooth=True)
    return ub.finish_asset(ASSET_ID, obj, "Poing bandé détaché, rayon de paume 0,6 stud, coup vers +Z du fichier")


if __name__ == "__main__":
    build()
