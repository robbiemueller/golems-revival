# Tripo Max 3D Production Pipeline (`golems-revival`)

This document defines the production parameters and best practices for generating and optimizing **Golems Revival** RTS units, Hero Deities, structures, and environment props using **Tripo Max** via `tripo-studio-mcp`.

---

## 1. Plan Concurrency & Queue Throughput

- **Max Plan Limits**: Up to **100 concurrent tasks**, **Dedicated Queue Priority**, **25,000 monthly credits**, **Smart Mesh P2** (`Nexus-v2.0-20260801`), **Ultra Mesh Quality**, **Multi-view to 3D**, **Smart Segmentation**, **Smart UV**, **4K/8K textures**, and **unlimited batch exports / free retries**.
- **Batch Strategy**: Submit entire race kits (8–12 models) or full 24–32 prop environment batches in parallel waves of **16–30 concurrent tasks** instead of 8-slot chunks, polling `tripo_get_model_task` in batched intervals.
- **Stable Idempotency**: Always pass deterministic `idempotency_key` values (e.g., `race_<id>_<slot>_v1`) when queuing large batches so transient disconnects recover without duplicate billing.

---

## 2. Server-Side Model Selection & Topology Budgets

Never pull multi-million-triangle raw meshes directly into Godot when server-side `face_limit` and `Smart Mesh` topology options produce cleaner RTS assets out of the box:

| Asset Tier | `family` | `model_version` | Topology (`quad`) | `geometry_quality` | Target `face_limit` | Key Options |
| --- | --- | --- | --- | --- | --- | --- |
| **Regular Army Units** | `smart_mesh` | `Nexus-v2.0-20260801` (P2) | `quad: true` | *(omit)* | `5,000–8,000` | `symmetry: true`, `pbr: true`, `texture: true`, `delight: true` |
| **Hero Deities & Bosses** | `smart_mesh` | `Nexus-v2.0-20260801` (P2) | `quad: true` | *(omit)* | `10,000–16,000` | `symmetry: true`, `pbr: true`, `texture: true`, `delight: true` |
| **Structures & Static Obstacles** | `hd` | `v3.5-20261108` | Triangles (`false`/omit) | `standard` | `6,000–12,000` | `pbr: true`, `texture: true`, `delight: true` |
| **Flagship Landmarks / Citadels** | `hd` | `v3.5-20261108` | Triangles (`false`/omit) | `detailed` (up to 5M raw -> Smart Low Poly / `face_limit` `12K–20K`) | `12,000–20,000` | `pbr: true`, `texture: true`, `delight: true` |

### Critical Rules from `tripo-studio-mcp` Contract
- **Lighting Consistency (`delight: true`)**: Always enable `delight: true` when `texture: true` so Tripo strips baked overhead shadows from diffuse/albedo maps. In Godot's isometric RTS arena, our live `DirectionalLight3D` then casts clean directional shadows without double-dark artifacts.
- **Parameter Compatibility**:
  - `HD v3.5` (`v3.5-20261108`) supports triangles only (`quad: true` is rejected); omit `symmetry`.
  - `Smart Mesh P2` (`Nexus-v2.0-20260801`) defaults to clean animation-ready quads (`quad: true`, `500–25,000` range) and supports `symmetry: true`; omit `geometry_quality`.
  - With `texture: false` (e.g., `generate_parts: true`), omit `pbr`, `texture_quality`, and `delight` completely.

---

## 3. Multi-View Concept Art -> Clean 3D Workflow

1. Generate crisp orthographic concept art (or run `tripo_generate_multiview_images` as a non-credit member feature from a front reference image).
2. Feed Front + Left/Right/Back views into `tripo_multiview_to_model` using `Smart Mesh P2` (`quad: true`, `symmetry: true`, `delight: true`) so Hero Deities and mechanical vehicles never hallucinate flat or asymmetrical backsides.
3. Verify view labels match `result_key` before submission.

---

## 4. Rigging, Retargeting & Direct `.glb` Delivery

- **Clean Rigging Order**:
  1. Generate or remesh with `Smart Mesh P2` (`quad: true`) ->
  2. Rig via `tripo_rig_model` (`spec` / `topology`) ->
  3. Apply motion presets or `tripo_text_to_motion` via `tripo_retarget_model` ->
  4. Bake clips into final `.glb` via `tripo_export_model` passing `animations: [retarget_task_ids...]`.
- **Avoid Extra Export Round-Trips on Static Props**:
  - Triangle models (`HD v3.5`) natively deliver `.glb` via `tripo_get_model_asset.model_url` — download directly when no export format conversion or baked animations are needed.
  - Quad models (`Smart Mesh P2`) natively deliver `.fbx` via `model_url` — call `tripo_export_model(format="glb")` (plus `animations` if rigged) before running [blender_prep_golem.py](file:///c:/Projects/golems-revival/scripts/tools/blender_prep_golem.py).

---

## 5. Texture Resolution & Godot VRAM Budgeting

- **2K Textures (`texture_quality`)**: Default for army squads, towers, pillars, chokes, barricades, and braziers — keeps 64–160 active units rendering smoothly in Godot's OpenGL 3.3 Compatibility renderer.
- **4K Textures**: Reserved for Hero Deities, Center Citadels, and Main Menu race showcases.
- **8K Textures**: Use only when authoring source masters or turntable showcases; downsample to `<= 2048px` before committing runtime `.glb` / `.png` assets.
- **Local Blender Normalization**: Run [blender_prep_golem.py](file:///c:/Projects/golems-revival/scripts/tools/blender_prep_golem.py) (`ratio = max(0.002, max_tris / tris)`) to center XY, ground `Z = 0`, enforce meter height, and keep static props within `3,000–5,500` triangles.

> **Tooling Note**: Local `tripo-studio-mcp` Skill is currently `0.1.9` (latest documented `0.1.11`); update via Antigravity Plugins Manager when convenient.
