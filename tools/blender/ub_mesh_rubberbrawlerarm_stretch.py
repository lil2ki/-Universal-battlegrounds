"""UB_Mesh_RubberBrawlerArm_Stretch : segment de bras étiré (CA-CHR-002-2).

Tube bandé de section 1 x 1 stud, 4 studs de long, origine à l'extrémité côté épaule.
S'étire en changeant la Size.Z du MeshPart. Commande : blender -b -P tools/blender/ub_mesh_rubberbrawlerarm_stretch.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ub_blender as ub  # noqa: E402

ASSET_ID = "UB_Mesh_RubberBrawlerArm_Stretch"


def build():
    ub.new_scene()
    bm = ub.new_bmesh()
    profile = [(0.0, 0.0), (0.44, 0.0)]
    # 4 bandes de 1 stud : anneau saillant au centre, creux aux jonctions.
    for i in range(4):
        y = float(i)
        profile += [(0.46, y + 0.1), (0.5, y + 0.3), (0.5, y + 0.7), (0.46, y + 0.9)]
    profile += [(0.44, 4.0), (0.0, 4.0)]
    ub.lathe(bm, profile, segments=8, axis="Y")
    obj = ub.bmesh_to_object(bm, ASSET_ID, ub.make_material("UB_Bandage", ub.PALETTE["bandage"]))
    return ub.finish_asset(ASSET_ID, obj, "Segment de bras bandé étirable, section 1x1, longueur 4 studs sur Z, origine côté épaule")


if __name__ == "__main__":
    build()
