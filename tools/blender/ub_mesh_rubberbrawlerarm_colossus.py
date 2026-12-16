"""UB_Mesh_RubberBrawlerArm_Colossus : poing géant de bandages (ultime, ~6 studs de large)."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402
import ub_fist  # noqa: E402

ASSET_ID = "UB_Mesh_RubberBrawlerArm_Colossus"


def build():
    ub.new_scene()
    bm = ub_fist.build_fist(radius=3.0, segments=24, wraps=5, knuckle_subdiv_u=12, knuckle_v=8)
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Bandage", ub.PALETTE["bandage"]), smooth=True)
    return ub.finish_asset(ASSET_ID, obj, "Poing géant de bandages enroulés, rayon de paume 3 studs, coup vers +Z du fichier")


if __name__ == "__main__":
    build()
