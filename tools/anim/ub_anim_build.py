"""Construit les animations R6 de l'Alpha avec Blender (T-014, AG-05) : un .fbx par animation.

    blender -b -P tools/anim/ub_anim_build.py [-- --only UB_Anim_X ...]

Entree : tools/anim/ub_anim_catalog.py (poses par cle). Sorties :
  assets/export/animation/<id>.fbx          une animation, squelette R6 (Torso, Head, Right Arm, ...), 60 FPS
  assets/source/animation/UB_Anim_R6Rig.blend   rig et toutes les actions (source de travail)
  assets/source/animation/measures.json     durees relues apres re-import des FBX + marqueurs (sert a ub_anim_manifest.py)
Les marqueurs ne sont pas portes par le FBX : ils sont dans measures.json et dans le manifeste ; le lecteur
client les rejoue avec les instants de la configuration. Un marqueur est cosmetique (le serveur decide des impacts).
Axes : Blender, Z haut, personnage face a -Y, bras droit a -X (devient Z avant / X droite dans Roblox).
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Quaternion, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import ub_anim_catalog as cat  # noqa: E402

ROOT = HERE.parents[1]
EXPORT_DIR = ROOT / "assets" / "export" / "animation"
SOURCE_DIR = ROOT / "assets" / "source" / "animation"

# Articulations R6 (studs, Blender) : nom -> (origine absolue, parent)
JOINTS = {
    "Torso": ((0, 0, 3.0), None),
    "Head": ((0, 0, 4.0), "Torso"),
    "Right Arm": ((-1.5, 0, 4.0), "Torso"),
    "Left Arm": ((1.5, 0, 4.0), "Torso"),
    "Right Leg": ((-0.5, 0, 2.0), "Torso"),
    "Left Leg": ((0.5, 0, 2.0), "Torso"),
}
# Tous les os pointent vers -Z : meme orientation de repos C, donc rotation locale = C^-1 q C.
C = Quaternion((1, 0, 0), math.pi)  # os Blender le long de +Y par defaut -> on fixe via roll/tail ci-dessous
OUT_DIR = {"Right Arm": Vector((-1, 0, 0)), "Left Arm": Vector((1, 0, 0)), "Right Leg": Vector((-1, 0, 0)), "Left Leg": Vector((1, 0, 0))}
FORWARD = Vector((0, -1, 0))
UP = Vector((0, 0, 1))


def limb_quat(side: str, elevation: float, azimuth: float) -> Quaternion:
    """Rotation (repere du torse) qui amene un membre pendant (-Z) vers (elevation, azimut)."""
    e, a = math.radians(elevation), math.radians(azimuth)
    d = -math.cos(e) * UP + math.sin(e) * (math.cos(a) * FORWARD + math.sin(a) * OUT_DIR[side])
    return (-UP).rotation_difference(d.normalized())


def build_rig():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = cat.FPS
    arm_data = bpy.data.armatures.new("UB_R6")
    rig = bpy.data.objects.new("UB_R6", arm_data)
    scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (origin, parent) in JOINTS.items():
        bone = arm_data.edit_bones.new(name)
        bone.head = Vector(origin)
        bone.tail = Vector(origin) + Vector((0, 0, -0.5))
        bone.roll = 0.0
        if parent:
            bone.parent = arm_data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return rig


def rest_rotation(rig) -> Quaternion:
    return rig.data.bones["Torso"].matrix_local.to_quaternion()


def local_q(c: Quaternion, q: Quaternion) -> Quaternion:
    """Rotation exprimee dans le repere armature -> repere local d'un os de repos c."""
    return c.inverted() @ q @ c


def apply_pose(rig, c: Quaternion, pose: dict, frame: float) -> None:
    g = lambda k: pose.get(k, 0.0)  # noqa: E731
    torso_q = (
        Euler((0, 0, math.radians(g("twist")))).to_quaternion()
        @ Euler((0, math.radians(g("tilt")), 0)).to_quaternion()
        @ Euler((math.radians(g("lean")), 0, 0)).to_quaternion()
    )
    head_q = (
        Euler((0, 0, math.radians(g("turn")))).to_quaternion()
        @ Euler((0, math.radians(g("htilt")), 0)).to_quaternion()
        @ Euler((math.radians(g("nod")), 0, 0)).to_quaternion()
    )
    shift = Vector((g("side"), -g("fwd"), g("up")))  # gauche = +X, avant = -Y
    targets = {
        "Torso": (local_q(c, torso_q), c.inverted() @ shift),
        "Head": (local_q(c, head_q), None),
    }
    for key, bone, side in (("ra", "Right Arm", "Right Arm"), ("la", "Left Arm", "Left Arm"), ("rl", "Right Leg", "Right Leg"), ("ll", "Left Leg", "Left Leg")):
        e, a = pose.get(key, (0.0, 0.0))
        targets[bone] = (local_q(c, limb_quat(side, e, a)), None)
    for name, (q, loc) in targets.items():
        pb = rig.pose.bones[name]
        pb.rotation_quaternion = q
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if loc is not None:
            pb.location = loc
            pb.keyframe_insert("location", frame=frame)


def key_action(rig, entry: dict, c: Quaternion):
    action = bpy.data.actions.new(entry["id"])
    rig.animation_data_create()
    rig.animation_data.action = action
    for pb in rig.pose.bones:
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
        pb.location = (0, 0, 0)
    keys = sorted(entry["keys"], key=lambda k: k[0])
    if keys[0][0] > 0:
        keys = [(0, {})] + keys
    for frame, pose in keys:
        apply_pose(rig, c, pose, frame)
    return action


def export_fbx(rig, action, path: Path) -> None:
    for obj in bpy.context.scene.objects:
        obj.select_set(obj is rig)
    bpy.context.view_layer.objects.active = rig
    rig.animation_data.action = action
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 0, int(round(action.frame_range[1]))
    bpy.ops.export_scene.fbx(
        filepath=str(path),
        use_selection=True,
        object_types={"ARMATURE"},
        bake_anim=True,
        bake_anim_use_all_actions=False,
        bake_anim_use_nla_strips=False,
        bake_anim_simplify_factor=0.0,
        bake_anim_step=1.0,
        add_leaf_bones=False,
        apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="Z",
        axis_up="Y",
        use_armature_deform_only=False,
    )


def measure_fbx(path: Path) -> float:
    """Re-importe le FBX dans une scene vide et relit la duree de l'action (secondes)."""
    scene = bpy.context.scene
    before = set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=str(path), automatic_bone_orientation=False)
    new = [a for a in bpy.data.actions if a not in before]
    if not new:
        return 0.0
    lo, hi = new[0].frame_range
    seconds = (hi - lo) / scene.render.fps
    for obj in [o for o in bpy.context.scene.objects if o.name.startswith("UB_R6.")]:
        bpy.data.objects.remove(obj, do_unlink=True)
    return seconds


def main() -> None:
    argv = sys.argv
    args = argv[argv.index("--") + 1 :] if "--" in argv else []
    only = {args[i + 1] for i, a in enumerate(args) if a == "--only"}
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    rig = build_rig()
    c = rest_rotation(rig)
    measures_path = SOURCE_DIR / "measures.json"
    measures = json.loads(measures_path.read_text(encoding="utf-8")) if measures_path.exists() else {}
    for entry in cat.ENTRIES:
        if entry["camera"] or (only and entry["id"] not in only):
            continue
        action = key_action(rig, entry, c)
        path = EXPORT_DIR / f"{entry['id']}.fbx"
        export_fbx(rig, action, path)
        # Mesure : le FBX relu dans le meme process pollue la scene ; les os re-importes sont retires.
        measured = measure_fbx(path)
        measures[entry["id"]] = {
            "frames": entry["frames"],
            "duree_s": round(entry["frames"] / cat.FPS, 4),
            "duree_fbx_s": round(measured, 4),
            "taille_octets": path.stat().st_size,
            "marqueurs": entry["markers"],
            "boucle": entry["loop"],
            "priorite_roblox": entry["priority"],
        }
        print(f"OK {entry['id']} {entry['frames']} f, FBX relu {measured:.4f} s")
        rig.animation_data.action = action
    measures_path.write_text(json.dumps(measures, indent=1, sort_keys=True), encoding="utf-8")
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_DIR / "UB_Anim_R6Rig.blend"))


main()
