"""
Automated Headless Blender 5.3 Prep Pipeline for Tripo .glb Models -> Godot 4.

Usage:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python scripts/tools/blender_prep_golem.py

Reads raw Tripo .glb files from:   assets/models-raw/<kind>.glb
Exports game-ready .glb files to:  assets/models/<kind>.glb

What it does automatically for every model:
  1. Clears default scene and imports raw .glb
  2. Centers XY bounding box to (0, 0) and places feet/base squarely at Z = 0
  3. Normalizes exact RTS target height (core: 6.0m, pylon: 3.6m, blade: 2.0m, etc.)
  4. Smart-decimates heavy Tripo meshes to RTS-friendly triangle budgets (800-unit 60 FPS!)
  5. Applies all transforms cleanly and exports glTF Binary (.glb) with embedded PBR textures
"""
import os
import sys
import bpy
from mathutils import Vector

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
RAW_DIR = os.path.join(REPO_ROOT, "assets", "models-raw")
ANIM_DIR = os.path.join(REPO_ROOT, "assets", "models-anim")
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models")

# Exact metric heights & RTS triangle budgets matching Golems Revival arena scale
SPECS = {
    "core":                {"height": 6.0,  "max_tris": 10000},
    "pylon":               {"height": 3.6,  "max_tris": 6000},
    "mini_factory":        {"height": 3.4,  "max_tris": 6500},
    "hero_golem":          {"height": 2.85, "max_tris": 7000},
    # Starter Race #1: The Aetherian Conclave
    "blade":               {"height": 2.0,  "max_tris": 6000},
    "hound":               {"height": 1.25, "max_tris": 5000},
    "ember":               {"height": 2.15, "max_tris": 6500},
    "bolt":                {"height": 1.85, "max_tris": 6000},
    # Starter Race #2: The Nocthral Brood (Gothic Alien Beasts)
    "nocthral_ravager":    {"height": 2.15, "max_tris": 6000},
    "nocthral_skitter":    {"height": 1.20, "max_tris": 5000},
    "nocthral_blightmaw":  {"height": 2.10, "max_tris": 6500},
    "nocthral_spinefiend": {"height": 2.05, "max_tris": 6000},
    # Starter Race #3: The Meridian Directorate (Alternate-Universe Humans)
    "meridian_trooper":    {"height": 1.95, "max_tris": 6000},
    "meridian_striker":    {"height": 1.35, "max_tris": 5500},
    "meridian_pyromech":   {"height": 2.25, "max_tris": 6500},
    "meridian_strider":    {"height": 2.30, "max_tris": 6000},
    # Race-specific base structures
    "aetherian_outpost":   {"height": 3.4,  "max_tris": 6500},
    "nocthral_core":       {"height": 6.2,  "max_tris": 10000},
    "nocthral_pylon":      {"height": 3.8,  "max_tris": 6000},
    "nocthral_outpost":    {"height": 3.0,  "max_tris": 6500},
    "meridian_core":       {"height": 5.6,  "max_tris": 10000},
    "meridian_pylon":      {"height": 3.2,  "max_tris": 6000},
    "meridian_outpost":    {"height": 3.0,  "max_tris": 6500},
    # Milestone 5C: 7 Hero Golem Deities
    "hero_nocthral":       {"height": 2.95, "max_tris": 7000},
    "hero_meridian":       {"height": 2.95, "max_tris": 7000},
    "hero_solari":         {"height": 2.95, "max_tris": 7000},
    "hero_cryovex":        {"height": 2.95, "max_tris": 7000},
    "hero_voidborn":       {"height": 2.95, "max_tris": 7000},
    "hero_pyronis":        {"height": 2.95, "max_tris": 7000},
    "hero_sylvanora":      {"height": 2.95, "max_tris": 7000},
    # Launch Race #4: The Solari Dominion
    "solari_sunblade":     {"height": 2.00, "max_tris": 6000},
    "solari_flare":        {"height": 1.35, "max_tris": 5000},
    "solari_mortar":       {"height": 1.90, "max_tris": 6000},
    "solari_lancer":       {"height": 2.15, "max_tris": 6000},
    "solari_core":         {"height": 5.8,  "max_tris": 10000},
    "solari_pylon":        {"height": 3.5,  "max_tris": 6000},
    "solari_outpost":      {"height": 3.2,  "max_tris": 6500},
    # Launch Race #5: The Cryovex Collective
    "cryovex_glacier":     {"height": 2.00, "max_tris": 6000},
    "cryovex_mite":        {"height": 1.30, "max_tris": 5000},
    "cryovex_rime":        {"height": 1.85, "max_tris": 6000},
    "cryovex_spire":       {"height": 2.15, "max_tris": 6000},
    "cryovex_core":        {"height": 5.8,  "max_tris": 10000},
    "cryovex_pylon":       {"height": 3.5,  "max_tris": 6000},
    "cryovex_outpost":     {"height": 3.2,  "max_tris": 6500},
    # Launch Race #6: The Voidborn Covenant
    "voidborn_reaver":     {"height": 2.00, "max_tris": 6000},
    "voidborn_stalker":    {"height": 1.35, "max_tris": 5000},
    "voidborn_weaver":     {"height": 1.90, "max_tris": 6000},
    "voidborn_seer":       {"height": 2.15, "max_tris": 6000},
    "voidborn_core":       {"height": 5.8,  "max_tris": 10000},
    "voidborn_pylon":      {"height": 3.5,  "max_tris": 6000},
    "voidborn_outpost":    {"height": 3.2,  "max_tris": 6500},
    # Launch Race #7: The Pyronis Forge
    "pyronis_cinderknight":{"height": 2.00, "max_tris": 6000},
    "pyronis_emberpup":    {"height": 1.30, "max_tris": 5000},
    "pyronis_magma":       {"height": 1.90, "max_tris": 6000},
    "pyronis_slagbow":     {"height": 2.15, "max_tris": 6000},
    "pyronis_core":        {"height": 5.8,  "max_tris": 10000},
    "pyronis_pylon":       {"height": 3.5,  "max_tris": 6000},
    "pyronis_outpost":     {"height": 3.2,  "max_tris": 6500},
    # Launch Race #8: The Sylvanora Rootbound
    "sylvanora_oakguard":  {"height": 2.05, "max_tris": 6000},
    "sylvanora_thornling": {"height": 1.30, "max_tris": 5000},
    "sylvanora_spore":     {"height": 1.85, "max_tris": 6000},
    "sylvanora_vinebow":   {"height": 2.15, "max_tris": 6000},
    "sylvanora_core":      {"height": 5.8,  "max_tris": 10000},
    "sylvanora_pylon":     {"height": 3.5,  "max_tris": 6000},
    "sylvanora_outpost":   {"height": 3.2,  "max_tris": 6500},
    # Milestone 6B: 8 Homeworld Center Citadels & 8 Biome Cover Monoliths
    "citadel_vaelora":        {"height": 9.5, "max_tris": 10000},
    "citadel_malakor":        {"height": 9.5, "max_tris": 10000},
    "citadel_meridian":       {"height": 9.5, "max_tris": 10000},
    "citadel_helios":         {"height": 9.5, "max_tris": 10000},
    "citadel_glaciar":        {"height": 9.5, "max_tris": 10000},
    "citadel_null_threshold": {"height": 9.5, "max_tris": 10000},
    "citadel_cindervault":    {"height": 9.5, "max_tris": 10000},
    "citadel_verdantia":      {"height": 9.5, "max_tris": 10000},
    "pillar_vaelora":         {"height": 6.2, "max_tris": 5500},
    "pillar_malakor":         {"height": 6.2, "max_tris": 5500},
    "pillar_meridian":        {"height": 6.2, "max_tris": 5500},
    "pillar_helios":          {"height": 6.2, "max_tris": 5500},
    "pillar_glaciar":         {"height": 6.2, "max_tris": 5500},
    "pillar_null_threshold":  {"height": 6.2, "max_tris": 5500},
    "pillar_cindervault":     {"height": 6.2, "max_tris": 5500},
    "pillar_verdantia":       {"height": 6.2, "max_tris": 5500},
    # Milestone 9A: Vaelora & Cindervault AAA Props + Destructible Flank Barricades
    "env_vaelora_cliff":      {"height": 11.5, "max_tris": 5500},
    "env_vaelora_choke":      {"height": 4.2,  "max_tris": 4500},
    "barricade_vaelora":      {"height": 3.8,  "max_tris": 4500},
    "env_vaelora_brazier":    {"height": 2.8,  "max_tris": 3000},
    "env_cindervault_cliff":  {"height": 12.0, "max_tris": 5500},
    "env_cindervault_choke":  {"height": 4.2,  "max_tris": 4500},
    "barricade_cindervault":  {"height": 3.8,  "max_tris": 4500},
    "env_cindervault_brazier":{"height": 2.8,  "max_tris": 3000},
    # Milestone 9B: Remaining 6 Homeworlds (Malakor, Meridian, Helios, Glaciar, Null Threshold, Verdantia)
    "env_malakor_cliff":      {"height": 12.0, "max_tris": 5500},
    "env_malakor_choke":      {"height": 4.2,  "max_tris": 4500},
    "barricade_malakor":      {"height": 3.8,  "max_tris": 4500},
    "env_malakor_brazier":    {"height": 2.8,  "max_tris": 3000},
    "env_meridian_cliff":     {"height": 12.0, "max_tris": 5500},
    "env_meridian_choke":     {"height": 4.2,  "max_tris": 4500},
    "barricade_meridian":     {"height": 3.8,  "max_tris": 4500},
    "env_meridian_brazier":   {"height": 2.8,  "max_tris": 3000},
    "env_helios_cliff":       {"height": 12.0, "max_tris": 5500},
    "env_helios_choke":       {"height": 4.2,  "max_tris": 4500},
    "barricade_helios":       {"height": 3.8,  "max_tris": 4500},
    "env_helios_brazier":     {"height": 2.8,  "max_tris": 3000},
    "env_glaciar_cliff":      {"height": 12.0, "max_tris": 5500},
    "env_glaciar_choke":      {"height": 4.2,  "max_tris": 4500},
    "barricade_glaciar":      {"height": 3.8,  "max_tris": 4500},
    "env_glaciar_brazier":    {"height": 2.8,  "max_tris": 3000},
    "env_null_threshold_cliff":  {"height": 11.5, "max_tris": 5500},
    "env_null_threshold_choke":  {"height": 4.2,  "max_tris": 4500},
    "barricade_null_threshold":  {"height": 3.8,  "max_tris": 4500},
    "env_null_threshold_brazier":{"height": 2.8,  "max_tris": 3000},
    "env_verdantia_cliff":    {"height": 12.0, "max_tris": 5500},
    "env_verdantia_choke":    {"height": 4.2,  "max_tris": 4500},
    "barricade_verdantia":    {"height": 3.8,  "max_tris": 4500},
    "env_verdantia_brazier":  {"height": 2.8,  "max_tris": 3000},
}

# Accept common Tripo download filenames too (e.g. blade_golem.glb -> blade.glb)
ALIASES = {
    "golem_core": "core",
    "defense_pylon": "pylon",
    "blade_golem": "blade",
    "hound_golem": "hound",
    "ember_golem": "ember",
    "bolt_golem": "bolt",
}


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def get_world_bbox(mesh_objs):
    min_v = Vector((float("inf"), float("inf"), float("inf")))
    max_v = Vector((float("-inf"), float("-inf"), float("-inf")))
    for obj in mesh_objs:
        for corner in obj.bound_box:
            wc = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)
    return min_v, max_v


def count_tris(mesh_objs):
    total = 0
    for obj in mesh_objs:
        mesh = obj.data
        for poly in mesh.polygons:
            total += max(1, len(poly.vertices) - 2)
    return total


def process_model(in_path: str, kind: str):
    spec = SPECS.get(kind, {"height": 2.0, "max_tris": 6500})
    out_path = os.path.join(OUT_DIR, f"{kind}.glb")
    print(f"[BlenderPrep] Processing {os.path.basename(in_path)} -> {kind}.glb (target H={spec['height']}m)")

    reset_scene()
    bpy.ops.import_scene.gltf(filepath=in_path)
    bpy.context.view_layer.update()

    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not mesh_objs:
        print(f"  [WARN] No mesh objects found in {in_path}, skipping.")
        return

    # Decimate heavy meshes gently while preserving UVs (skip if rigged/armature present to avoid skin corruption)
    has_armature = any(o.type == "ARMATURE" for o in bpy.context.scene.objects)
    tris = count_tris(mesh_objs)
    if not has_armature and tris > spec["max_tris"]:
        ratio = max(0.002, spec["max_tris"] / float(tris))
        print(f"  Decimating {tris} tris -> ~{spec['max_tris']} tris (ratio={ratio:.3f})")
        for obj in mesh_objs:
            bpy.context.view_layer.objects.active = obj
            mod = obj.modifiers.new(name="RTS_Decimate", type="DECIMATE")
            mod.ratio = ratio
            bpy.ops.object.modifier_apply(modifier=mod.name)

    # Normalize height & place feet squarely at Z=0, centered at XY=(0,0)
    root_objs = [o for o in bpy.context.scene.objects if o.parent is None]
    min_v, max_v = get_world_bbox(mesh_objs)
    cur_h = max(0.001, max_v.z - min_v.z)
    scale_f = spec["height"] / cur_h
    center_xy = Vector(((min_v.x + max_v.x) * 0.5, (min_v.y + max_v.y) * 0.5, min_v.z))

    for obj in root_objs:
        obj.location -= center_xy
    bpy.context.view_layer.update()

    for obj in root_objs:
        obj.scale *= scale_f
        obj.location *= scale_f
    bpy.context.view_layer.update()

    # Apply transforms if static mesh (keeps rigged armatures clean)
    if not has_armature:
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    final_min, final_max = get_world_bbox(mesh_objs)
    final_tris = count_tris(mesh_objs)
    if has_armature:
        action_names = [a.name for a in bpy.data.actions]
        print(
            f"  Done: H={final_max.z - final_min.z:.2f}m, Z=[{final_min.z:.2f}, {final_max.z:.2f}], tris={final_tris}, actions={action_names}"
        )
    else:
        print(
            f"  Done: H={final_max.z - final_min.z:.2f}m, Z=[{final_min.z:.2f}, {final_max.z:.2f}], tris={final_tris}"
        )

    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_animations=True,
        export_animation_mode="ACTIONS",
    )


def main():
    os.makedirs(RAW_DIR, exist_ok=True)
    os.makedirs(ANIM_DIR, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)

    cli_args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only_anim = "--only-anim" in cli_args
    redecimate_out = "--redecimate-out" in cli_args
    target_stems = {a.lower() for a in cli_args if not a.startswith("--")}

    if redecimate_out:
        out_files = sorted(f for f in os.listdir(OUT_DIR) if f.lower().endswith((".glb", ".gltf")))
        if target_stems:
            out_files = [
                f for f in out_files
                if os.path.splitext(f)[0].lower() in target_stems
                or ALIASES.get(os.path.splitext(f)[0].lower(), "") in target_stems
            ]
        for fname in out_files:
            stem = os.path.splitext(fname)[0].lower()
            kind = ALIASES.get(stem, stem)
            process_model(os.path.join(OUT_DIR, fname), kind)
        print("[BlenderPrep] Re-decimated output models cleanly for Godot 4!")
        return

    raw_files = (
        set()
        if only_anim
        else {f for f in os.listdir(RAW_DIR) if f.lower().endswith((".glb", ".gltf"))}
    )
    anim_files = {
        f for f in os.listdir(ANIM_DIR) if f.lower().endswith((".glb", ".gltf"))
    }
    files = sorted(raw_files | anim_files)
    if target_stems:
        files = [
            f
            for f in files
            if os.path.splitext(f)[0].lower() in target_stems
            or ALIASES.get(os.path.splitext(f)[0].lower(), "") in target_stems
        ]
    if not files:
        print(f"[BlenderPrep] No matching .glb files found in {RAW_DIR} or {ANIM_DIR}.")
        return

    for fname in files:
        stem = os.path.splitext(fname)[0].lower()
        kind = ALIASES.get(stem, stem)
        src_dir = ANIM_DIR if fname in anim_files else RAW_DIR
        process_model(os.path.join(src_dir, fname), kind)

    print("[BlenderPrep] All models prepped cleanly for Godot 4!")


if __name__ == "__main__":
    main()
