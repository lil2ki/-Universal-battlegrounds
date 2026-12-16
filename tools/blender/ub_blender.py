"""Module commun des scripts Blender d'Universal Battlegrounds (T-013, AG-13).

Utilisation dans un script d'asset (mode console) :
    blender -b -P tools/blender/ub_mesh_xxx.py

Sortie hors dépôt (facultatif) : définir UB_BLENDER_OUT=<dossier> avant l'appel ; sans elle,
les fichiers sont écrits dans assets/ du dépôt (comportement par défaut).

Conventions (source : documentation officielle Roblox, voir CONVENTIONS ci-dessous) :
- 1 unité Blender = 1 stud ; système d'unités Blender sur « None » ;
- modélisation Blender : Z vers le haut, +Y = avant de l'objet (convention Blender) ;
- export FBX : Apply Scalings = FBX Unit Scale, Up = Y, Forward = Z, sans leaf bones, sans animation,
  un seul objet par fichier, transformations appliquées ;
- une mesure « dimensions_studs » est exprimée dans les axes du fichier exporté (Roblox) : [X, Y (haut), Z].
"""

from __future__ import annotations

import json
import math
import os
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
# Racine de sortie : variable d'environnement UB_BLENDER_OUT (rejeu hors dépôt, contrôle),
# sinon la racine du dépôt. Les sous-dossiers assets/source/mesh et assets/export/mesh y sont créés.
OUT_ROOT = Path(os.environ["UB_BLENDER_OUT"]).resolve() if os.environ.get("UB_BLENDER_OUT") else ROOT
SOURCE_DIR = OUT_ROOT / "assets" / "source" / "mesh"
EXPORT_DIR = OUT_ROOT / "assets" / "export" / "mesh"
PREVIEW_DIR = SOURCE_DIR / "previews"
MEASURE_DIR = SOURCE_DIR / "measures"

# Sources :
#  - https://create.roblox.com/docs/art/blender (sections « Configure units », « Export settings », « Adjust scale (FBX) »)
#  - https://create.roblox.com/docs/art/modeling/export-requirements (réglages d'export Blender)
#  - https://create.roblox.com/docs/art/modeling/specifications (budget : 20 000 triangles par mesh, étanche, volume)
CONVENTIONS = {
    "unit_system": "NONE",  # 1 unité Blender = 1 stud
    "axis_forward": "Z",  # « Set Forward to Z Forward » (art/blender, Export settings)
    "axis_up": "Y",  # « Set Up to Y Up »
    "apply_scale_options": "FBX_SCALE_UNITS",  # « Apply Scalings : FBX Unit Scale »
    "add_leaf_bones": False,
    "bake_anim": False,
}

SEGMENTS_DEFAULT = 12


def script_args() -> list[str]:
    """Arguments après `--` dans la ligne de commande Blender."""
    argv = sys.argv
    return argv[argv.index("--") + 1 :] if "--" in argv else []


# ---------------------------------------------------------------------------
# Scène
# ---------------------------------------------------------------------------


def new_scene() -> None:
    """Scène vide, unités sans système (1 unité = 1 stud)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "NONE"
    scene.unit_settings.scale_length = 1.0
    scene.unit_settings.system_rotation = "DEGREES"


def make_material(name: str, rgb: tuple[float, float, float]) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
        bsdf.inputs["Roughness"].default_value = 0.8
    return mat


# Palette D-12 : cité-arène en fin de journée (tons chauds, ombres bleutées). Couleurs de repère
# pour l'aperçu ; en jeu, la couleur est portée par la propriété Color du MeshPart.
PALETTE = {
    "orange": (0.93, 0.45, 0.10),
    "bandage": (0.86, 0.80, 0.66),
    "skin": (0.85, 0.62, 0.48),
    "navy": (0.10, 0.16, 0.34),
    "stone": (0.52, 0.47, 0.44),
    "dark_stone": (0.25, 0.23, 0.24),
    "straw": (0.80, 0.66, 0.30),
    "wood": (0.45, 0.28, 0.15),
    "cyan": (0.10, 0.80, 0.90),
}


# ---------------------------------------------------------------------------
# Géométrie (bmesh)
# ---------------------------------------------------------------------------


def new_bmesh() -> bmesh.types.BMesh:
    return bmesh.new()


def lathe(
    bm: bmesh.types.BMesh,
    profile: list[tuple[float, float]],
    segments: int = SEGMENTS_DEFAULT,
    axis: str = "Z",
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> None:
    """Solide de révolution. `profile` = [(rayon, hauteur)] de bas en haut.

    Un rayon nul donne un pôle (un seul sommet). Fermer le solide : premier et dernier rayon à 0.
    """
    rings: list[list] = []
    for radius, height in profile:
        if radius < 1e-6:
            rings.append([bm.verts.new(_axis_point(0.0, 0.0, height, axis, offset))])
            continue
        ring = []
        for i in range(segments):
            angle = 2.0 * math.pi * i / segments
            ring.append(bm.verts.new(_axis_point(radius * math.cos(angle), radius * math.sin(angle), height, axis, offset)))
        rings.append(ring)
    for lower, upper in zip(rings, rings[1:]):
        for i in range(segments):
            j = (i + 1) % segments
            if len(lower) == 1 and len(upper) == 1:
                continue
            if len(lower) == 1:
                bm.faces.new((lower[0], upper[j], upper[i]))
            elif len(upper) == 1:
                bm.faces.new((lower[i], lower[j], upper[0]))
            else:
                bm.faces.new((lower[i], lower[j], upper[j], upper[i]))
    bm.normal_update()


def _axis_point(a: float, b: float, h: float, axis: str, offset: tuple[float, float, float]) -> tuple[float, float, float]:
    if axis == "Z":
        point = (a, b, h)
    elif axis == "Y":
        point = (a, h, b)
    else:  # "X"
        point = (h, a, b)
    return (point[0] + offset[0], point[1] + offset[1], point[2] + offset[2])


def add_sphere(bm: bmesh.types.BMesh, radius: float, center: tuple[float, float, float], u: int = 10, v: int = 6, scale=(1.0, 1.0, 1.0)) -> None:
    matrix = Matrix.Translation(Vector(center)) @ Matrix.Diagonal(Vector((*scale, 1.0)))
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=radius, matrix=matrix)


def add_box(bm: bmesh.types.BMesh, size: tuple[float, float, float], center: tuple[float, float, float]) -> None:
    matrix = Matrix.Translation(Vector(center)) @ Matrix.Diagonal(Vector((size[0], size[1], size[2], 1.0)))
    bmesh.ops.create_cube(bm, size=1.0, matrix=matrix)


def bmesh_to_object(bm: bmesh.types.BMesh, name: str, material: bpy.types.Material | None = None, smooth: bool = False) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if material is not None:
        obj.data.materials.append(material)
    for poly in mesh.polygons:
        poly.use_smooth = smooth
    return obj


def finalize(obj: bpy.types.Object, merge_distance: float = 1e-5) -> bpy.types.Object:
    """Soude les doublons, triangule, recalcule les normales, déplie les UV, applique les transformations."""
    bpy.context.view_layer.objects.active = obj
    for other in bpy.context.scene.objects:
        other.select_set(other is obj)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=merge_distance)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()

    # UV : projection intelligente (déterministe), nécessaire au rendu Roblox des textures futures.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def triangle_count(obj: bpy.types.Object) -> int:
    obj.data.calc_loop_triangles()
    return len(obj.data.loop_triangles)


def bounds_blender(obj: bpy.types.Object) -> tuple[Vector, Vector]:
    coords = [obj.matrix_world @ v.co for v in obj.data.vertices]
    low = Vector((min(c.x for c in coords), min(c.y for c in coords), min(c.z for c in coords)))
    high = Vector((max(c.x for c in coords), max(c.y for c in coords), max(c.z for c in coords)))
    return low, high


def dimensions_roblox(obj: bpy.types.Object) -> list[float]:
    """Dimensions en studs dans les axes du fichier exporté : [X, Y (haut), Z]. Blender (x, y, z) -> (x, z, y)."""
    low, high = bounds_blender(obj)
    size = high - low
    return [round(size.x, 3), round(size.z, 3), round(size.y, 3)]


# ---------------------------------------------------------------------------
# Export, aperçu, mesures
# ---------------------------------------------------------------------------


def export_fbx(obj: bpy.types.Object, filepath: Path) -> None:
    filepath.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(
        filepath=str(filepath),
        check_existing=False,
        use_selection=True,
        object_types={"MESH"},
        use_mesh_modifiers=True,
        mesh_smooth_type="FACE",
        use_tspace=False,
        apply_scale_options=CONVENTIONS["apply_scale_options"],
        global_scale=1.0,
        apply_unit_scale=True,
        use_space_transform=True,
        bake_space_transform=False,
        axis_forward=CONVENTIONS["axis_forward"],
        axis_up=CONVENTIONS["axis_up"],
        add_leaf_bones=CONVENTIONS["add_leaf_bones"],
        bake_anim=CONVENTIONS["bake_anim"],
        path_mode="COPY",
        embed_textures=False,
    )


def render_preview(obj: bpy.types.Object, filepath: Path, size: int = 512) -> None:
    """Aperçu PNG (moteur Workbench, sans GPU), caméra orthographique 3/4 avant-droite."""
    filepath.parent.mkdir(parents=True, exist_ok=True)
    scene = bpy.context.scene
    low, high = bounds_blender(obj)
    center = (low + high) / 2.0
    diag = (high - low).length

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = diag * 1.15
    cam_data.clip_start = 0.01
    cam_data.clip_end = diag * 20.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    scene.collection.objects.link(cam)
    direction = Vector((1.0, 1.3, 0.9)).normalized()
    cam.location = center + direction * diag * 4.0
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    world = bpy.data.worlds.new("PreviewWorld")
    world.color = (0.22, 0.24, 0.30)
    scene.world = world

    scene.render.engine = "BLENDER_WORKBENCH"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.color_type = "MATERIAL"
    shading.show_cavity = False
    scene.display.shading.show_shadows = False
    scene.render.resolution_x = size
    scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(filepath)
    bpy.ops.render.render(write_still=True)

    bpy.data.objects.remove(cam)


def finish_asset(asset_id: str, obj: bpy.types.Object, description: str) -> dict:
    """Finalise, enregistre .blend / .fbx / aperçu / mesures, et renvoie les mesures."""
    obj.name = asset_id
    obj.data.name = asset_id
    finalize(obj)
    triangles = triangle_count(obj)
    dims = dimensions_roblox(obj)
    measures = {
        "id": asset_id,
        "description": description,
        "triangles": triangles,
        "vertices": len(obj.data.vertices),
        "dimensions_studs": dims,
        "fichier_fbx": f"assets/export/mesh/{asset_id}.fbx",
        "conventions": CONVENTIONS,
        "blender": bpy.app.version_string,
    }
    export_fbx(obj, EXPORT_DIR / f"{asset_id}.fbx")
    MEASURE_DIR.mkdir(parents=True, exist_ok=True)
    (MEASURE_DIR / f"{asset_id}.json").write_text(json.dumps(measures, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    render_preview(obj, PREVIEW_DIR / f"{asset_id}.png")
    SOURCE_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE_DIR / f"{asset_id}.blend"), check_existing=False)
    print(f"[UB] {asset_id} : {triangles} triangles, dimensions {dims} studs")
    return measures
