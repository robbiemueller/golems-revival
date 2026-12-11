class_name UnitVisualManager
extends Node3D

# Automatically loads any Tripo/Blender .glb dropped into res://assets/models/<kind>.glb!
var _custom_scenes: Dictionary = {}
var _unit_nodes: Dictionary = {} # id -> {root, body, sel_ring, core_crystal, owner_mat}
var _barricade_nodes: Dictionary = {} # id -> {root, body, pos, radius, smoke_cd, fire_cd}
var _barricade_aabb_cache: Dictionary = {} # model_key -> {size: Vector3, min_y: float}
var _proj_nodes: Dictionary = {} # id -> MeshInstance3D
var _vfx_rings: Array[Dictionary] = []
var _vfx_beams: Array[Dictionary] = []
var _vfx_shards: Array[Dictionary] = []
var _vfx_slashes: Array[Dictionary] = []
var _vfx_puffs: Array[Dictionary] = []
var _dying_units: Array[Dictionary] = []
var _dying_structures: Array[Dictionary] = []
var _craters: Array[Dictionary] = []

# Shared meshes & materials per player for high-FPS batching
var _stone_dark_mat: StandardMaterial3D
var _stone_mid_mat: StandardMaterial3D
var _stone_light_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _flash_mat: StandardMaterial3D
var _sel_ring_mat: StandardMaterial3D
var _team_mats: Array[StandardMaterial3D] = []
var _team_armor_mats: Array[StandardMaterial3D] = []
var _team_ring_mats: Array[StandardMaterial3D] = []
var _recolor_shader: Shader
var _recolor_mat_cache: Dictionary = {} # "kind_owner_surface" -> ShaderMaterial (GPU-batched!)
var _model_norm_cache: Dictionary = {} # mkey -> {norm_scale, top_y}
var _root_motion_cleaned: Dictionary = {} # mkey -> true
var _shard_mat_cache: Dictionary = {} # html hex -> StandardMaterial3D
var _evo_mats: Dictionary = {} # tag -> StandardMaterial3D
var _proj_mesh: SphereMesh
var _proj_bolt_mesh: BoxMesh
var _proj_lance_mesh: BoxMesh
var _proj_orb_mesh: PrismMesh
var _shard_mesh: BoxMesh
var _beam_mesh: BoxMesh
var _ring_mesh: TorusMesh
var _vfx_ring_mesh: TorusMesh
var _base_ring_mesh: TorusMesh
var _slash_mesh: ArrayMesh
var _puff_mesh: SphereMesh
var _crater_mesh: CylinderMesh
var _shadow_disc_mesh: CylinderMesh
var _shadow_disc_mat: StandardMaterial3D
var _gold_ring_mat: StandardMaterial3D
var _target_ring_mat: StandardMaterial3D
var _hover_ring_mat: StandardMaterial3D
var _neutral_mat: StandardMaterial3D
var _neutral_armor_mat: StandardMaterial3D
var _neutral_ring_mat: StandardMaterial3D
var _elite_mat: StandardMaterial3D
var _elite_armor_mat: StandardMaterial3D
var _elite_ring_mat: StandardMaterial3D
var _debuff_mats: Dictionary = {}
var _clock: float = 0.0
var _cur_map_id: String = "vaelora"

func _init() -> void:
	_init_shared_resources()

func _init_shared_resources() -> void:
	_stone_dark_mat = StandardMaterial3D.new()
	_stone_dark_mat.albedo_color = Color(0.14, 0.18, 0.25)
	_stone_dark_mat.roughness = 0.65
	_stone_dark_mat.metallic = 0.35

	_stone_mid_mat = StandardMaterial3D.new()
	_stone_mid_mat.albedo_color = Color(0.24, 0.30, 0.41)
	_stone_mid_mat.roughness = 0.55
	_stone_mid_mat.metallic = 0.42

	_stone_light_mat = StandardMaterial3D.new()
	_stone_light_mat.albedo_color = Color(0.38, 0.46, 0.60)
	_stone_light_mat.roughness = 0.45
	_stone_light_mat.metallic = 0.5

	_gold_mat = StandardMaterial3D.new()
	_gold_mat.albedo_color = Color("#e2b857")
	_gold_mat.metallic = 0.78
	_gold_mat.roughness = 0.28

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1.0, 0.85, 0.85)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.55, 0.55)
	_flash_mat.emission_energy_multiplier = 2.0

	_sel_ring_mat = StandardMaterial3D.new()
	_sel_ring_mat.albedo_color = Color("#e2f5ff")
	_sel_ring_mat.emission_enabled = true
	_sel_ring_mat.emission = Color("#7dd3fc")
	_sel_ring_mat.emission_energy_multiplier = 1.85

	_gold_ring_mat = StandardMaterial3D.new()
	_gold_ring_mat.albedo_color = Color("#facc15")
	_gold_ring_mat.emission_enabled = true
	_gold_ring_mat.emission = Color("#facc15")
	_gold_ring_mat.emission_energy_multiplier = 1.65
	_gold_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gold_ring_mat.albedo_color.a = 0.82

	_target_ring_mat = StandardMaterial3D.new()
	_target_ring_mat.albedo_color = Color("#ff2d46")
	_target_ring_mat.emission_enabled = true
	_target_ring_mat.emission = Color("#ff2d46")
	_target_ring_mat.emission_energy_multiplier = 2.6
	_target_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_target_ring_mat.albedo_color.a = 0.92

	_hover_ring_mat = StandardMaterial3D.new()
	_hover_ring_mat.albedo_color = Color("#fb7185")
	_hover_ring_mat.emission_enabled = true
	_hover_ring_mat.emission = Color("#fb7185")
	_hover_ring_mat.emission_energy_multiplier = 1.65
	_hover_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hover_ring_mat.albedo_color.a = 0.72

	_shadow_disc_mat = StandardMaterial3D.new()
	_shadow_disc_mat.albedo_color = Color(0.01, 0.015, 0.03, 0.44)
	_shadow_disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var evo_specs := {
		"aura_fire": Color("#fb923c"),
		"aura_storm": Color("#38bdf8"),
		"aura_bulwark": Color("#34d399"),
		"crown": Color("#facc15"),
		"titan": Color("#c084fc"),
	}
	for tag_raw in evo_specs.keys():
		var tag: String = str(tag_raw)
		var col: Color = evo_specs[tag]
		var em := StandardMaterial3D.new()
		em.albedo_color = col
		em.emission_enabled = true
		em.emission = col
		em.emission_energy_multiplier = 2.1
		em.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em.albedo_color.a = 0.78
		_evo_mats[tag] = em

	for c_spec in FactionData.PLAYER_COLORS:
		var col: Color = c_spec["color"]
		# Bright emissive energy core / blades
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.9
		m.roughness = 0.25
		_team_mats.append(m)

		# Bold satin-metallic team-colored armor plating (StarCraft II readability!)
		var armor_m := StandardMaterial3D.new()
		armor_m.albedo_color = col.darkened(0.14)
		armor_m.metallic = 0.35
		armor_m.roughness = 0.42
		armor_m.emission_enabled = true
		armor_m.emission = col
		armor_m.emission_energy_multiplier = 0.32
		_team_armor_mats.append(armor_m)

		# Razor-thin subtle team footprint ring so units pop cleanly above the floor
		var ring_m := StandardMaterial3D.new()
		ring_m.albedo_color = col
		ring_m.emission_enabled = true
		ring_m.emission = col
		ring_m.emission_energy_multiplier = 0.35
		ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_m.albedo_color.a = 0.28
		_team_ring_mats.append(ring_m)

	var neu_col := Color("#f59e0b")
	_neutral_mat = StandardMaterial3D.new()
	_neutral_mat.albedo_color = neu_col
	_neutral_mat.emission_enabled = true
	_neutral_mat.emission = neu_col
	_neutral_mat.emission_energy_multiplier = 1.65
	_neutral_mat.roughness = 0.28

	_neutral_armor_mat = StandardMaterial3D.new()
	_neutral_armor_mat.albedo_color = Color("#5c4428")
	_neutral_armor_mat.metallic = 0.28
	_neutral_armor_mat.roughness = 0.48
	_neutral_armor_mat.emission_enabled = true
	_neutral_armor_mat.emission = neu_col
	_neutral_armor_mat.emission_energy_multiplier = 0.24

	_neutral_ring_mat = StandardMaterial3D.new()
	_neutral_ring_mat.albedo_color = Color(neu_col.r, neu_col.g, neu_col.b, 0.34)
	_neutral_ring_mat.emission_enabled = true
	_neutral_ring_mat.emission = neu_col
	_neutral_ring_mat.emission_energy_multiplier = 0.48
	_neutral_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var eli_col := Color("#e879f9")
	_elite_mat = StandardMaterial3D.new()
	_elite_mat.albedo_color = Color("#facc15")
	_elite_mat.emission_enabled = true
	_elite_mat.emission = eli_col
	_elite_mat.emission_energy_multiplier = 2.2
	_elite_mat.roughness = 0.22

	_elite_armor_mat = StandardMaterial3D.new()
	_elite_armor_mat.albedo_color = Color("#4a2559")
	_elite_armor_mat.metallic = 0.48
	_elite_armor_mat.roughness = 0.32
	_elite_armor_mat.emission_enabled = true
	_elite_armor_mat.emission = Color("#facc15")
	_elite_armor_mat.emission_energy_multiplier = 0.42

	_elite_ring_mat = StandardMaterial3D.new()
	_elite_ring_mat.albedo_color = Color(eli_col.r, eli_col.g, eli_col.b, 0.44)
	_elite_ring_mat.emission_enabled = true
	_elite_ring_mat.emission = eli_col
	_elite_ring_mat.emission_energy_multiplier = 0.85
	_elite_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_proj_mesh = SphereMesh.new()
	_proj_mesh.radius = 0.24
	_proj_mesh.height = 0.48
	_proj_mesh.radial_segments = 8
	_proj_mesh.rings = 6

	_proj_bolt_mesh = BoxMesh.new()
	_proj_bolt_mesh.size = Vector3(0.14, 0.14, 0.95)

	_proj_lance_mesh = BoxMesh.new()
	_proj_lance_mesh.size = Vector3(0.16, 0.16, 1.38)

	_proj_orb_mesh = PrismMesh.new()
	_proj_orb_mesh.size = Vector3(0.44, 0.56, 0.44)

	_shard_mesh = BoxMesh.new()
	_shard_mesh.size = Vector3(0.24, 0.24, 0.24)

	for d_spec in [
		["shred", Color("#fb923c")],
		["sear", Color("#facc15")],
		["slow", Color("#38bdf8")],
	]:
		var dm := StandardMaterial3D.new()
		var dc: Color = d_spec[1]
		dm.albedo_color = dc
		dm.emission_enabled = true
		dm.emission = dc
		dm.emission_energy_multiplier = 2.4
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.albedo_color.a = 0.85
		_debuff_mats[str(d_spec[0])] = dm

	_beam_mesh = BoxMesh.new()
	_beam_mesh.size = Vector3(0.14, 0.14, 1.0)

	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.94
	_ring_mesh.outer_radius = 1.00
	_ring_mesh.rings = 24
	_ring_mesh.ring_segments = 8

	_vfx_ring_mesh = TorusMesh.new()
	_vfx_ring_mesh.inner_radius = 0.972
	_vfx_ring_mesh.outer_radius = 1.00
	_vfx_ring_mesh.rings = 32
	_vfx_ring_mesh.ring_segments = 6

	_base_ring_mesh = TorusMesh.new()
	_base_ring_mesh.inner_radius = 0.93
	_base_ring_mesh.outer_radius = 0.99
	_base_ring_mesh.rings = 22
	_base_ring_mesh.ring_segments = 6

	_slash_mesh = _build_crescent_slash_mesh()

	_puff_mesh = SphereMesh.new()
	_puff_mesh.radius = 0.45
	_puff_mesh.height = 0.82
	_puff_mesh.radial_segments = 8
	_puff_mesh.rings = 6

	_crater_mesh = CylinderMesh.new()
	_crater_mesh.top_radius = 1.0
	_crater_mesh.bottom_radius = 1.15
	_crater_mesh.height = 0.28
	_crater_mesh.radial_segments = 14

	_shadow_disc_mesh = CylinderMesh.new()
	_shadow_disc_mesh.top_radius = 1.0
	_shadow_disc_mesh.bottom_radius = 1.0
	_shadow_disc_mesh.height = 0.02
	_shadow_disc_mesh.radial_segments = 16
	_shadow_disc_mesh.rings = 1

	if ResourceLoader.exists("res://scripts/visuals/team_recolor.gdshader"):
		_recolor_shader = load("res://scripts/visuals/team_recolor.gdshader") as Shader

	# Probe for any drop-in Tripo/Blender .glb models (all archetypes, Race units, structures & Race Hero Deities!)
	var probe_keys := {}
	for k in FactionData.UNIT_ARCHETYPES.keys():
		probe_keys[str(k)] = true
	for r in RaceRegistry.RACES:
		probe_keys[str(r.get("deity_model", "hero_golem"))] = true
		for u_spec in r["units"]:
			probe_keys[str(u_spec["model"])] = true
	for set_raw in RaceRegistry.STRUCTURE_SETS.values():
		var sset: Dictionary = set_raw
		for s_raw in sset.values():
			var sspec: Dictionary = s_raw
			probe_keys[str(sspec["model"])] = true
	for hm_raw in RaceRegistry.HOMEWORLD_MAPS:
		var hm: Dictionary = hm_raw
		var hmid := str(hm.get("id", ""))
		probe_keys["barricade_%s" % hmid] = true
		probe_keys["creep_%s_small" % hmid] = true
		probe_keys["creep_%s_elite" % hmid] = true
	for key_raw in probe_keys.keys():
		var mkey: String = str(key_raw)
		var path := "res://assets/models/%s.glb" % mkey
		if ResourceLoader.exists(path):
			var scn := load(path)
			if scn is PackedScene:
				_custom_scenes[mkey] = scn

func _create_barricade_node(b: GolemSim.BarricadeData) -> Dictionary:
	var root := Node3D.new()
	var gy := ArenaMap.get_terrain_height(b.pos, _cur_map_id)
	root.position = Vector3(b.pos.x, gy, b.pos.y)
	var body := Node3D.new()
	body.rotation.y = b.yaw
	root.add_child(body)

	var scn: PackedScene = _custom_scenes.get(b.model_key, null)
	if scn != null:
		if not _barricade_aabb_cache.has(b.model_key):
			var probe := scn.instantiate() as Node3D
			var mn := Vector3(1e9, 1e9, 1e9)
			var mx := Vector3(-1e9, -1e9, -1e9)
			var found := false
			if probe != null:
				for ch in probe.find_children("*", "MeshInstance3D", true, false):
					var mi := ch as MeshInstance3D
					if mi != null and mi.mesh != null:
						var ab := mi.mesh.get_aabb()
						mn = mn.min(ab.position)
						mx = mx.max(ab.position + ab.size)
						found = true
				probe.free()
			_barricade_aabb_cache[b.model_key] = {"size": (mx - mn) if found else Vector3(2.0, 2.0, 2.0), "min_y": mn.y if found else 0.0}
		var binfo: Dictionary = _barricade_aabb_cache[b.model_key]
		var bsz: Vector3 = binfo["size"]
		var bmin_y: float = float(binfo["min_y"])
		var xz_span := maxf(0.4, maxf(bsz.x, bsz.z))
		var bsc := clampf((b.radius * 2.05) / xz_span, 0.8, 8.5)
		var inst := scn.instantiate() as Node3D
		if inst != null:
			inst.scale = Vector3(bsc, bsc * 0.92, bsc)
			inst.position.y = -bmin_y * (bsc * 0.92) - 0.12
			if bsz.z > bsz.x * 1.08:
				inst.rotation.y = PI * 0.5
			body.add_child(inst)
	else:
		var brng := RandomNumberGenerator.new()
		brng.seed = b.id * 97 + 13
		for k in range(4):
			var boulder := MeshInstance3D.new()
			var bm := BoxMesh.new()
			var rx := brng.randf_range(1.6, 2.6)
			var ry := brng.randf_range(1.8, 3.3)
			bm.size = Vector3(rx, ry, brng.randf_range(1.6, 2.5))
			boulder.mesh = bm
			boulder.material_override = _stone_dark_mat if k % 2 == 0 else _stone_mid_mat
			boulder.position = Vector3(lerpf(-2.4, 2.4, float(k) / 3.0), ry * 0.45, brng.randf_range(-0.9, 0.9))
			boulder.rotation = Vector3(brng.randf_range(-0.18, 0.18), brng.randf_range(-0.6, 0.6), brng.randf_range(-0.18, 0.18))
			body.add_child(boulder)
		var shard := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(1.5, 2.8, 1.5)
		shard.mesh = sm
		shard.material_override = _gold_ring_mat
		shard.position = Vector3(0.0, 2.1, 0.0)
		body.add_child(shard)

	add_child(root)
	return {
		"root": root, "body": body, "pos": b.pos,
		"radius": b.radius, "smoke_cd": 0.0, "fire_cd": 0.0,
	}

func clear_all() -> void:
	for rec in _unit_nodes.values():
		(rec["root"] as Node3D).queue_free()
	_unit_nodes.clear()
	for brec in _barricade_nodes.values():
		(brec["root"] as Node3D).queue_free()
	_barricade_nodes.clear()
	for pnode in _proj_nodes.values():
		(pnode as Node3D).queue_free()
	_proj_nodes.clear()
	for v in _vfx_rings:
		(v["node"] as Node3D).queue_free()
	_vfx_rings.clear()
	for b in _vfx_beams:
		(b["node"] as Node3D).queue_free()
	_vfx_beams.clear()
	for s in _vfx_shards:
		(s["node"] as Node3D).queue_free()
	_vfx_shards.clear()
	for sl in _vfx_slashes:
		(sl["node"] as Node3D).queue_free()
	_vfx_slashes.clear()
	for pf in _vfx_puffs:
		(pf["node"] as Node3D).queue_free()
	_vfx_puffs.clear()
	for du in _dying_units:
		(du["root"] as Node3D).queue_free()
	_dying_units.clear()
	for ds in _dying_structures:
		(ds["root"] as Node3D).queue_free()
	_dying_structures.clear()
	for cr in _craters:
		(cr["node"] as Node3D).queue_free()
	_craters.clear()

func add_ground_ping(world_pos: Vector2, color: Color) -> void:
	_spawn_ring(world_pos, color, 1.45, 0.14, 0.40)
	_spawn_ring(world_pos, color.lightened(0.35), 0.22, 1.25, 0.34)
	_spawn_shards(world_pos, color.lightened(0.2), 3, 0.55)

func ingest_events(events: Array[Dictionary]) -> void:
	for ev in events:
		match ev.get("type", ""):
			"attack_fx":
				_spawn_attack_vfx(ev)
			"hero_slam":
				var spos: Vector2 = ev.get("pos", Vector2.ZERO)
				var scol: Color = ev.get("color", Color("#facc15"))
				_spawn_ring(spos, Color("#fef08a"), 1.35, 5.4, 0.52)
				_spawn_ring(spos, scol, 0.95, 4.1, 0.42)
				_spawn_shards(spos, Color("#fef08a"), 12, 1.65)
				_spawn_puff(spos, 0.95, scol.lightened(0.28), true, 2.25, 0.42, Vector2.ZERO, 2.0)
				_spawn_crater(spos, 2.35)
			"hit":
				_spawn_hit_vfx(ev)
			"unit_died":
				var is_big: bool = bool(ev.get("is_hero", false)) or bool(ev.get("is_structure", false))
				var r := 4.8 if ev["is_structure"] else maxf(1.0, float(ev["radius"]) * (3.0 if ev.get("is_hero", false) else 2.1))
				var die_pos: Vector2 = ev["pos"]
				var die_col: Color = ev["color"]
				_spawn_ring(die_pos, die_col, 0.3, r, 0.62 if is_big else 0.34)
				_spawn_shards(die_pos, Color("#facc15") if bool(ev.get("is_hero", false)) else die_col, 12 if is_big else 5, 1.45 if is_big else 0.9)
				if bool(ev.get("is_structure", false)):
					_spawn_puff(die_pos, 1.4, Color("#ff6a1a"), true, 1.85, 0.45, Vector2.ZERO, 2.2)
					_spawn_puff(die_pos + Vector2(0.8, -0.5), 1.8, Color("#262228"), false, 2.1, 0.85, Vector2(0.35, 0.2), 1.8)
			"core_destroyed":
				var cpos: Vector2 = ev["pos"]
				_spawn_ring(cpos, Color("#ff4d5e"), 0.5, 10.5, 0.92)
				_spawn_ring(cpos, Color("#facc15"), 0.3, 6.8, 0.65)
				_spawn_shards(cpos, Color("#ff4d5e"), 18, 1.9)
				for _k in range(4):
					var off := Vector2(randf_range(-1.6, 1.6), randf_range(-1.6, 1.6))
					_spawn_puff(cpos + off, randf_range(1.2, 2.4), Color("#ff5a1f"), true, 2.4, 0.55, off * 0.4, 2.6)
					_spawn_puff(cpos + off, randf_range(2.0, 3.4), Color("#1e1b22"), false, 2.8, 1.05, off * 0.3, 2.1)
			"hero_respawned":
				_spawn_ring(ev["pos"], Color("#facc15"), 0.4, 5.2, 0.65)
				_spawn_shards(ev["pos"], Color("#facc15"), 10, 1.2)
			"deity_proc":
				_spawn_ring(ev["pos"], ev.get("color", Color("#34d399")), 0.4, 4.6, 0.48)
			"chain_arc":
				_spawn_beam(ev["from"], ev["to"], ev.get("color", Color("#38bdf8")))
			"camp_cleared":
				var cc_pos: Vector2 = ev.get("pos", Vector2.ZERO)
				_spawn_ring(cc_pos, Color("#fbbf24"), 0.5, 6.2, 0.58)
				_spawn_shards(cc_pos, Color("#fbbf24"), 10, 1.35)
			"elite_spawned":
				var es_pos: Vector2 = ev.get("pos", Vector2.ZERO)
				_spawn_ring(es_pos, Color("#e879f9"), 1.0, 9.5, 0.85)
				_spawn_ring(es_pos, Color("#facc15"), 0.6, 6.4, 0.65)
				_spawn_shards(es_pos, Color("#e879f9"), 14, 1.5)
			"elite_slain":
				var ek_pos: Vector2 = ev.get("pos", Vector2.ZERO)
				_spawn_ring(ek_pos, Color("#facc15"), 0.8, 11.5, 0.90)
				_spawn_ring(ek_pos, Color("#e879f9"), 0.5, 8.2, 0.72)
				_spawn_shards(ek_pos, Color("#facc15"), 18, 1.85)

func _race_fx_color(race_id: String, fallback: Color) -> Color:
	match race_id:
		"aetherian":
			return Color("#38bdf8")
		"pyronis":
			return Color("#ff5a1f")
		"cryovex":
			return Color("#7dd3fc")
		"sylvanora":
			return Color("#4ade80")
		"meridian":
			return Color("#22d3ee")
		"nocthral":
			return Color("#e11d48")
		"solari":
			return Color("#facc15")
		"voidborn":
			return Color("#c026d3")
		_:
			return fallback

func _spawn_attack_vfx(ev: Dictionary) -> void:
	var pos: Vector2 = ev.get("pos", Vector2.ZERO)
	var target_pos: Vector2 = ev.get("target_pos", pos)
	var facing: float = float(ev.get("facing", 0.0))
	var team_col: Color = ev.get("color", Color("#38bdf8"))
	var race_id: String = str(ev.get("race_id", "aetherian"))
	var slot: String = str(ev.get("slot", ""))
	var is_hero: bool = bool(ev.get("is_hero", false))
	var is_ranged: bool = bool(ev.get("is_ranged", false))
	var style: String = str(ev.get("style", ""))
	var splash: float = float(ev.get("splash", 0.0))
	var passive_id: String = str(ev.get("passive_id", ""))
	var fx_col := _race_fx_color(race_id, team_col)
	var dir_v := target_pos - pos
	var dir_n := dir_v.normalized() if dir_v.length_squared() > 0.001 else Vector2(sin(facing), cos(facing))

	if not is_ranged:
		# Signature Melee Crescent Slash Arc + Race Burst
		var slash_r := 3.40 if is_hero else 2.15
		var tilt := 0.24 if is_hero else randf_range(-0.32, 0.32)
		_spawn_slash(pos, facing, fx_col.lerp(team_col, 0.28), slash_r, tilt, 0.20 if is_hero else 0.16)
		if is_hero:
			_spawn_slash(pos, facing + 0.18, Color("#fef08a") if race_id == "solari" else fx_col.lightened(0.32), slash_r * 0.86, -tilt, 0.22)
		match race_id:
			"pyronis":
				_spawn_puff(pos + dir_n * 0.9, 1.05, Color("#ff5a1f"), true, 0.85, 0.24, dir_n * 2.2, 1.4)
				_spawn_shards(target_pos, Color("#fb923c"), 3, 0.65)
			"cryovex":
				_spawn_puff(target_pos, 0.95, Color("#bae6fd"), true, 0.72, 0.26, dir_n * 1.1, 0.9)
			"voidborn":
				_spawn_slash(target_pos, facing + PI * 0.65, Color("#7c3aed"), slash_r * 0.75, -0.4, 0.18)
			"sylvanora", "nocthral":
				var sc := Color("#bef264") if race_id == "sylvanora" else Color("#e11d48")
				_spawn_puff(target_pos, 0.9, sc, true, 0.82, 0.28, Vector2.ZERO, 1.0)
			"solari":
				_spawn_ring(target_pos, Color("#fef08a"), 0.18, 1.35 if is_hero else 0.85, 0.18)
	else:
		# Signature Ranged Muzzle Flash + Beams / Cones / Race Trails
		var muzzle := pos + dir_n * (1.05 if is_hero else 0.68)
		_spawn_puff(muzzle, 1.22, fx_col.lightened(0.28), true, 0.52, 0.14, dir_n * 1.4, 0.35)
		if race_id == "meridian" or race_id == "solari":
			if style == "bolt" or is_hero:
				_spawn_beam(muzzle, target_pos, fx_col.lightened(0.2))
		if (race_id == "pyronis" or race_id == "meridian") and (splash > 0.0 or slot == "disruptor"):
			var cone_col := Color("#ff6a1a") if race_id == "pyronis" else Color("#22d3ee")
			for step_i in range(1, 4):
				var frac := float(step_i) / 3.2
				var cpos := muzzle.lerp(target_pos, frac)
				_spawn_puff(cpos, 1.05 + 0.15 * float(step_i), cone_col, true, 0.55 + 0.22 * float(step_i), 0.22, dir_n * 2.8, 0.6)
		elif race_id == "cryovex":
			_spawn_ring(muzzle, Color("#bae6fd"), 0.12, 0.65, 0.16)
		elif race_id == "voidborn":
			_spawn_ring(target_pos, Color("#c026d3"), 0.55, 0.12, 0.18)
			_spawn_puff(target_pos, 1.0, Color("#7c3aed"), true, 0.68, 0.20, Vector2.ZERO, 0.5)

	if passive_id != "":
		match passive_id:
			"radiant_flare":
				_spawn_ring(target_pos, Color("#facc15"), 0.4, 2.8, 0.34)
				_spawn_puff(target_pos, 1.4, Color("#fef08a"), true, 1.65, 0.32, Vector2.ZERO, 1.8)
			"caldera_cleave":
				_spawn_ring(target_pos, Color("#ff5a1f"), 0.3, 2.3, 0.28)
				_spawn_puff(target_pos, 1.15, Color("#fb923c"), true, 1.25, 0.28, Vector2.ZERO, 1.5)
			"phase_strike":
				_spawn_slash(target_pos, facing + 0.9, Color("#e879f9"), 1.9, 0.5, 0.22)
			"blood_hunt":
				_spawn_shards(target_pos, Color("#e11d48"), 4, 0.9)

func _spawn_hit_vfx(ev: Dictionary) -> void:
	var hpos: Vector2 = ev["pos"]
	var hcol: Color = ev["color"]
	var radius := maxf(0.75, float(ev["radius"]))
	var is_blast := str(ev.get("style", "")) == "blast"
	var race_id := str(ev.get("race_id", ""))
	var rcol := _race_fx_color(race_id, hcol) if race_id != "" else hcol
	_spawn_ring(hpos, rcol, 0.2, radius, 0.30 if is_blast else 0.18)
	_spawn_shards(hpos, rcol, 4 if is_blast else 2, 0.85 if is_blast else 0.6)
	if is_blast or radius >= 1.5:
		match race_id:
			"cryovex":
				_spawn_puff(hpos, 0.95, Color("#bae6fd"), true, 1.45, 0.34, Vector2.ZERO, 0.9)
			"sylvanora", "nocthral":
				var acol := Color("#4ade80") if race_id == "sylvanora" else Color("#be123c")
				_spawn_puff(hpos, 1.0, acol, true, 1.55, 0.42, Vector2.ZERO, 1.2)
			"pyronis":
				_spawn_puff(hpos, 1.15, Color("#ff5a1f"), true, 1.45, 0.32, Vector2.ZERO, 1.8)
				_spawn_puff(hpos, 1.5, Color("#292524"), false, 1.6, 0.52, Vector2.ZERO, 1.4)
			"voidborn":
				_spawn_ring(hpos, Color("#a855f7"), radius * 1.1, 0.15, 0.26)
				_spawn_puff(hpos, 1.0, Color("#9333ea"), true, 1.2, 0.28, Vector2.ZERO, 0.8)
			"meridian", "solari":
				_spawn_puff(hpos, 1.1, rcol.lightened(0.35), true, 1.25, 0.24, Vector2.ZERO, 1.0)

func _spawn_shards(pos: Vector2, col: Color, count: int, speed_scale: float) -> void:
	if _vfx_shards.size() >= 160:
		return
	var ckey := col.to_html(false)
	var mat: StandardMaterial3D
	if _shard_mat_cache.has(ckey):
		mat = _shard_mat_cache[ckey]
	else:
		mat = StandardMaterial3D.new()
		mat.albedo_color = col.lightened(0.25)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.6
		_shard_mat_cache[ckey] = mat
	for _k in range(mini(count, 165 - _vfx_shards.size())):
		var m := MeshInstance3D.new()
		m.mesh = _shard_mesh
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := randf_range(0.0, TAU)
		var spd := randf_range(3.2, 8.8) * speed_scale
		var vy := randf_range(4.5, 10.5) * speed_scale
		var sc := randf_range(0.6, 1.35) * (0.75 + speed_scale * 0.35)
		m.position = Vector3(pos.x, ArenaMap.get_terrain_height(pos, _cur_map_id) + 0.9, pos.y)
		m.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		m.scale = Vector3(sc, sc, sc)
		add_child(m)
		_vfx_shards.append({
			"node": m, "vel": Vector3(cos(a) * spd, vy, sin(a) * spd),
			"age": 0.0, "dur": randf_range(0.32, 0.58), "base_sc": sc,
		})

func _spawn_beam(from_p: Vector2, to_p: Vector2, col: Color) -> void:
	if _vfx_beams.size() > 40:
		return
	var delta := to_p - from_p
	var dist := delta.length()
	if dist < 0.1:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col.lightened(0.35)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var m := MeshInstance3D.new()
	m.mesh = _beam_mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (from_p + to_p) * 0.5
	m.position = Vector3(mid.x, ArenaMap.get_terrain_height(mid, _cur_map_id) + 1.35, mid.y)
	m.rotation.y = atan2(delta.x, delta.y)
	m.scale = Vector3(1.0, 1.0, dist)
	add_child(m)
	_vfx_beams.append({"node": m, "mat": mat, "age": 0.0, "dur": 0.22})

func _spawn_ring(pos: Vector2, col: Color, start_r: float, end_r: float, dur: float) -> void:
	if _vfx_rings.size() > 48:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.40)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.92
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var m := MeshInstance3D.new()
	m.mesh = _vfx_ring_mesh if _vfx_ring_mesh != null else _ring_mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(pos.x, ArenaMap.get_terrain_height(pos, _cur_map_id) + 0.14, pos.y)
	m.scale = Vector3(start_r, 0.18, start_r)
	add_child(m)

	_vfx_rings.append({
		"node": m, "mat": mat, "start": start_r, "end": end_r, "age": 0.0, "dur": dur,
	})

func sync_visuals(sim: GolemSim, alpha: float, dt: float, selected_ids: Dictionary, cam: Camera3D = null, hovered_uid: int = -1, target_uids: Dictionary = {}, flash_uid: int = -1, flash_t: float = 0.0) -> void:
	_clock += dt
	_cur_map_id = sim.map_id
	var alive_ids := {}
	var vp_rect := Rect2()
	var use_frustum := false
	if cam != null and cam.get_viewport() != null:
		vp_rect = cam.get_viewport().get_visible_rect().grow(240.0)
		use_frustum = vp_rect.size.x > 16.0 and vp_rect.size.y > 16.0

	for u in sim.units:
		if not u.alive:
			continue
		alive_ids[u.id] = true
		var rec: Dictionary
		if _unit_nodes.has(u.id):
			rec = _unit_nodes[u.id]
		else:
			var pl := sim.players[u.owner] if (u.owner >= 0 and u.owner < sim.players.size()) else null
			rec = _create_unit_node(u, pl.hero_skin if (u.is_hero and pl != null) else "monolith", pl.race_id if pl != null else "neutral")
			_unit_nodes[u.id] = rec

		var root: Node3D = rec["root"]
		var body: Node3D = rec["body"]
		var sel_ring: MeshInstance3D = rec["sel_ring"]

		var sim_p2 := u.prev_pos.lerp(u.pos, alpha)
		var prev_vis: Vector2 = rec.get("vis_pos", sim_p2) as Vector2
		var p2 := sim_p2 if prev_vis.distance_squared_to(sim_p2) > 20.25 else prev_vis.lerp(sim_p2, clampf(dt * 42.0, 0.0, 1.0))
		rec["vis_pos"] = p2
		rec["last_pos"] = sim_p2
		var terrain_y := ArenaMap.get_terrain_height(p2, _cur_map_id)
		root.position = Vector3(p2.x, terrain_y + 0.08, p2.y)

		var in_view := true
		if use_frustum:
			var wp := Vector3(p2.x, 2.0, p2.y)
			if cam.is_position_behind(wp):
				in_view = false
			else:
				var sp := cam.unproject_position(wp)
				if not vp_rect.has_point(sp):
					in_view = false

		var norm_sc := float(rec.get("norm_scale", 1.0))

		if not u.is_structure:
			var anim_p: AnimationPlayer = rec.get("anim_player", null)
			if anim_p != null:
				anim_p.active = in_view
			if not in_view:
				sel_ring.visible = false
				var tr_off: MeshInstance3D = rec.get("target_ring", null)
				if tr_off != null:
					tr_off.visible = false
				continue

			var real_spd := u.pos.distance_to(u.prev_pos) / GolemSim.SIM_DT
			var vis_spd := lerpf(float(rec.get("vis_speed", real_spd)), real_spd, clampf(dt * 14.0, 0.0, 1.0))
			rec["vis_speed"] = vis_spd

			var vis_yaw: float = lerp_angle(float(rec.get("vis_yaw", u.facing)), u.facing, clampf(dt * 18.0, 0.0, 1.0))
			rec["vis_yaw"] = vis_yaw
			body.rotation.y = vis_yaw

			var walking: bool = bool(rec.get("is_walking", false))
			if vis_spd > 1.35:
				walking = true
			elif vis_spd < 0.55:
				walking = false
			rec["is_walking"] = walking

			var has_skel := bool(rec.get("has_skeletal", false))
			var is_quad := bool(rec.get("is_quad", false))
			var anim_clips_dict: Dictionary = rec.get("anim_clips", {}) as Dictionary
			var prev_atk := float(rec.get("prev_atk_anim", 0.0))
			var atk_started := u.attack_anim > prev_atk + 0.05
			rec["prev_atk_anim"] = u.attack_anim

			var atk_dur := 0.62 if u.is_hero else clampf(u.attack_cd * 0.68, 0.36, 0.56)
			var atk_t := clampf(1.0 - (u.attack_anim / maxf(0.1, atk_dur)), 0.0, 1.0) if u.attack_anim > 0.0 else 0.0
			var lunge_amp := 0.72 if is_quad else (0.16 if (has_skel and anim_clips_dict.has("attack")) else 0.42)
			var lunge := sin(atk_t * PI) * lunge_amp if u.attack_anim > 0.0 else 0.0
			var hop := sin(atk_t * PI) * 0.42 if (is_quad and u.attack_anim > 0.0) else 0.0
			var walk_phase := _clock * 12.0 + float(u.id) * 0.7
			var bob := hop if has_skel else (absf(sin(walk_phase)) * 0.16 if walking else sin(_clock * 2.4 + float(u.id)) * 0.028)
			var fwd := Vector3(sin(vis_yaw), 0.0, cos(vis_yaw))
			body.position = fwd * lunge + Vector3(0.0, bob, 0.0)
			if not has_skel:
				body.rotation.z = sin(walk_phase) * 0.08 if walking else 0.0
				body.rotation.x = 0.09 if walking else (-0.12 * sin(atk_t * PI) if u.attack_anim > 0.0 else 0.0)
			elif is_quad:
				body.rotation.z = 0.0
				# Fierce predatory pounce pitch: rear up slightly then snap jaws down on strike!
				var pounce_pitch := -0.26 * sin(atk_t * PI) if atk_t < 0.5 else 0.22 * sin((atk_t - 0.5) * PI)
				body.rotation.x = pounce_pitch if u.attack_anim > 0.0 else (0.04 * sin(_clock * 11.0 + float(u.id)) if walking else 0.0)
			else:
				body.rotation.z = 0.0
				body.rotation.x = 0.0

			var idle_breath := 1.0 + (sin(_clock * 3.1 + float(u.id)) * 0.02 if (is_quad and not walking and u.attack_anim <= 0.0) else 0.0)
			var recoil := (1.0 + (u.flash_timer * 0.40 if u.flash_timer > 0.0 else 0.0) + (sin(atk_t * PI) * 0.065 if u.attack_anim > 0.0 else 0.0)) * idle_breath
			if u.is_hero:
				var hb := sim.players[u.owner].hero_build
				var hsc := norm_sc * (1.0 + hb.scale_bonus * 0.42) * recoil
				body.scale = Vector3(hsc, hsc, hsc)
				_sync_hero_evolutions(rec, u.owner, hb)
			else:
				var sc := norm_sc * (1.0 + float(u.tier - 1) * 0.055) * recoil
				body.scale = Vector3(sc, sc, sc)

			var tr_ring: MeshInstance3D = rec.get("target_ring", null)
			if tr_ring != null:
				var is_exp := str(target_uids.get(u.id, "")) == "explicit"
				var is_flashing := (u.id == flash_uid and flash_t > 0.0)
				var is_auto := target_uids.has(u.id)
				var is_hov := (u.id == hovered_uid)
				if is_exp or is_flashing or is_auto or is_hov:
					tr_ring.visible = true
					tr_ring.material_override = _target_ring_mat if (is_exp or is_flashing or is_auto) else _hover_ring_mat
					var pulse := 1.0 + (sin(_clock * 12.0) * 0.09 if (is_exp or is_flashing) else 0.0)
					var tr_base := maxf(1.15, u.radius * 1.32) * pulse
					tr_ring.scale = Vector3(tr_base, 0.25, tr_base)
				else:
					tr_ring.visible = false

			var dr: MeshInstance3D = rec.get("debuff_ring", null)
			if dr != null:
				if u.shred_timer > 0.0:
					dr.visible = true
					dr.material_override = _debuff_mats["shred"]
				elif u.sear_timer > 0.0:
					dr.visible = true
					dr.material_override = _debuff_mats["sear"]
				elif u.slow_timer > 0.0:
					dr.visible = true
					dr.material_override = _debuff_mats["slow"]
				else:
					dr.visible = false
			if anim_p != null:
				_update_anim_state(anim_p, anim_clips_dict, walking, u.attack_anim > 0.0, atk_started, vis_spd, u.move_speed, u.attack_cd, is_quad)
		else:
			body.scale = Vector3(norm_sc, norm_sc, norm_sc)
			var tr_s: MeshInstance3D = rec.get("target_ring", null)
			if tr_s != null:
				var is_targeted_s := target_uids.has(u.id) or (u.id == flash_uid and flash_t > 0.0) or (u.id == hovered_uid)
				tr_s.visible = is_targeted_s
				if is_targeted_s:
					tr_s.material_override = _target_ring_mat if (target_uids.has(u.id) or u.id == flash_uid) else _hover_ring_mat
			var crystal: Node3D = rec["crystal"]
			if crystal != null:
				if u.model_key.begins_with("meridian_"):
					crystal.rotation.y = sin(_clock * 0.6 + float(u.id)) * 1.1
				else:
					crystal.rotation.y = _clock * 1.6
					crystal.position.y = float(rec["crystal_y"]) + sin(_clock * 2.8 + float(u.id)) * 0.22
			# Progressive building damage: smoke (<65% HP) + fire plumes & structural shudder (<35% HP)
			var hp_ratio := u.hp / maxf(1.0, u.max_hp)
			var sr := u.radius
			var h_top := 3.8 if u.kind == "core" else 2.5
			if hp_ratio < 0.65:
				var scd := float(rec.get("smoke_cd", 0.0)) - dt
				if scd <= 0.0:
					scd = 0.14 if hp_ratio < 0.35 else 0.28
					var sx := randf_range(-sr * 0.65, sr * 0.65)
					var sz := randf_range(-sr * 0.65, sr * 0.65)
					_spawn_puff(p2 + Vector2(sx, sz), randf_range(h_top * 0.65, h_top + 0.6), Color("#1c191d"), false, 1.75 if u.kind == "core" else 1.25, 1.15, Vector2(0.55, 0.30), 2.5)
				rec["smoke_cd"] = scd
			if hp_ratio < 0.35:
				var fcd := float(rec.get("fire_cd", 0.0)) - dt
				if fcd <= 0.0:
					fcd = 0.13
					var fx := randf_range(-sr * 0.55, sr * 0.55)
					var fz := randf_range(-sr * 0.55, sr * 0.55)
					var fcol := Color("#ff5a1f") if randf() > 0.35 else Color("#fbbf24")
					_spawn_puff(p2 + Vector2(fx, fz), randf_range(h_top * 0.55, h_top + 0.3), fcol, true, 1.35 if u.kind == "core" else 0.95, 0.55, Vector2.ZERO, 2.8)
				rec["fire_cd"] = fcd
				body.position = Vector3(sin(_clock * 46.0 + float(u.id)) * 0.08, 0.0, cos(_clock * 53.0 + float(u.id)) * 0.08)
			else:
				body.position = Vector3.ZERO

		# Selection ring visibility
		sel_ring.visible = selected_ids.has(u.id)

		# Subtle hit flash tint on primary mesh if damaged
		var primary: MeshInstance3D = rec["primary"]
		if primary != null:
			primary.material_override = _flash_mat if u.flash_timer > 0.0 else rec["base_mat"]

	# Transition newly dead units & collapsing structures instead of popping out instantly
	var to_remove: Array = []
	for uid in _unit_nodes.keys():
		if not alive_ids.has(uid):
			to_remove.append(uid)
	for uid in to_remove:
		var rec: Dictionary = _unit_nodes[uid]
		_unit_nodes.erase(uid)
		(rec["sel_ring"] as MeshInstance3D).visible = false
		var dr_old: MeshInstance3D = rec.get("debuff_ring", null)
		if dr_old != null:
			dr_old.visible = false
		if bool(rec.get("is_structure", false)):
			var is_core := bool(rec.get("is_core", false))
			_dying_structures.append({
				"root": rec["root"],
				"body": rec["body"],
				"pos": rec.get("last_pos", Vector2.ZERO),
				"radius": float(rec.get("radius", 1.8)),
				"is_core": is_core,
				"age": 0.0,
				"dur": 1.65 if is_core else 1.35,
				"tilt_dir": randf_range(0.0, TAU),
				"stage": 0,
			})
		else:
			var ap_dead: AnimationPlayer = rec.get("anim_player", null)
			var clips_dead: Dictionary = rec.get("anim_clips", {})
			var death_clip := str(clips_dead.get("death", ""))
			var has_death := (ap_dead != null and death_clip != "")
			if has_death:
				var d_anim := ap_dead.get_animation(death_clip)
				if d_anim != null:
					d_anim.loop_mode = Animation.LOOP_NONE
				ap_dead.play(death_clip, 0.10)
			_dying_units.append({
				"root": rec["root"],
				"body": rec["body"],
				"age": 0.0,
				"dur": 1.05 if has_death else 0.92,
				"has_death_clip": has_death,
				"start_rot_x": (rec["body"] as Node3D).rotation.x,
				"fall_side": 1.0 if (int(uid) % 2 == 0) else -1.0,
			})

	# Sync Destructible Flank Barricades (progressive smoke/fire & collapse crater!)
	var alive_bars := {}
	for b in sim.barricades:
		if not b.alive:
			continue
		alive_bars[b.id] = true
		var brec: Dictionary
		if _barricade_nodes.has(b.id):
			brec = _barricade_nodes[b.id]
		else:
			brec = _create_barricade_node(b)
			_barricade_nodes[b.id] = brec
		var bbody: Node3D = brec["body"]
		var bhp_ratio := b.hp / maxf(1.0, b.max_hp)
		if bhp_ratio < 0.65:
			var scd := float(brec.get("smoke_cd", 0.0)) - dt
			if scd <= 0.0:
				scd = 0.16 if bhp_ratio < 0.35 else 0.32
				var ox := randf_range(-b.radius * 0.55, b.radius * 0.55)
				var oz := randf_range(-b.radius * 0.55, b.radius * 0.55)
				_spawn_puff(b.pos + Vector2(ox, oz), randf_range(1.6, 2.9), Color("#1c191d"), false, 1.4, 1.1, Vector2(0.45, 0.25), 2.2)
			brec["smoke_cd"] = scd
		if bhp_ratio < 0.35:
			var fcd := float(brec.get("fire_cd", 0.0)) - dt
			if fcd <= 0.0:
				fcd = 0.14
				var fx := randf_range(-b.radius * 0.45, b.radius * 0.45)
				var fz := randf_range(-b.radius * 0.45, b.radius * 0.45)
				var fcol := Color("#ff5a1f") if randf() > 0.35 else Color("#fbbf24")
				_spawn_puff(b.pos + Vector2(fx, fz), randf_range(1.4, 2.4), fcol, true, 1.0, 0.52, Vector2.ZERO, 2.6)
			brec["fire_cd"] = fcd
		if b.flash_timer > 0.0:
			var shake := (b.flash_timer / 0.14) * 0.14
			bbody.position = Vector3(sin(_clock * 58.0 + float(b.id)) * shake, 0.0, cos(_clock * 64.0 + float(b.id)) * shake)
		else:
			bbody.position = Vector3.ZERO

	var dead_bars: Array = []
	for bid in _barricade_nodes.keys():
		if not alive_bars.has(bid):
			dead_bars.append(bid)
	for bid in dead_bars:
		var brec: Dictionary = _barricade_nodes[bid]
		_barricade_nodes.erase(bid)
		_dying_structures.append({
			"root": brec["root"],
			"body": brec["body"],
			"pos": brec.get("pos", Vector2.ZERO),
			"radius": float(brec.get("radius", 3.6)),
			"is_core": false,
			"age": 0.0,
			"dur": 1.35,
			"tilt_dir": randf_range(0.0, TAU),
			"stage": 0,
		})

	# Sync projectiles
	var alive_projs := {}
	for pr in sim.projectiles:
		if not pr.alive:
			continue
		alive_projs[pr.id] = true
		var pnode: MeshInstance3D
		if _proj_nodes.has(pr.id):
			pnode = _proj_nodes[pr.id]
		else:
			pnode = MeshInstance3D.new()
			pnode.mesh = _proj_lance_mesh if pr.style == "bolt" else (_proj_orb_mesh if pr.style == "plasma" else _proj_mesh)
			pnode.material_override = _team_mats[pr.owner] if (pr.owner >= 0 and pr.owner < _team_mats.size()) else _elite_mat
			pnode.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if pr.style == "ember":
				pnode.scale = Vector3(2.0, 2.0, 2.0)
			elif pr.style == "plasma":
				pnode.scale = Vector3(1.55, 1.55, 1.55)
			else:
				pnode.scale = Vector3(1.3, 1.3, 1.3)
			add_child(pnode)
			_proj_nodes[pr.id] = pnode
		var pp := pr.prev_pos.lerp(pr.pos, alpha)
		pnode.position = Vector3(pp.x, ArenaMap.get_terrain_height(pp, _cur_map_id) + 1.15, pp.y)
		if pr.style == "bolt":
			var d := pr.target_pos - pr.pos
			if d.length_squared() > 0.01:
				pnode.rotation.y = atan2(d.x, d.y)
		elif pr.style == "plasma":
			pnode.rotation.y = _clock * 8.0
			pnode.rotation.x = _clock * 5.0

	var dead_p: Array = []
	for pid in _proj_nodes.keys():
		if not alive_projs.has(pid):
			dead_p.append(pid)
	for pid in dead_p:
		(_proj_nodes[pid] as Node3D).queue_free()
		_proj_nodes.erase(pid)

	# Animate VFX beams
	for i in range(_vfx_beams.size() - 1, -1, -1):
		var b := _vfx_beams[i]
		b["age"] = float(b["age"]) + dt
		var t := float(b["age"]) / float(b["dur"])
		if t >= 1.0:
			(b["node"] as Node3D).queue_free()
			_vfx_beams.remove_at(i)
		else:
			var bm: StandardMaterial3D = b["mat"]
			bm.albedo_color.a = 1.0 - t

	# Animate VFX rings
	for i in range(_vfx_rings.size() - 1, -1, -1):
		var v := _vfx_rings[i]
		v["age"] = float(v["age"]) + dt
		var t := float(v["age"]) / float(v["dur"])
		if t >= 1.0:
			(v["node"] as Node3D).queue_free()
			_vfx_rings.remove_at(i)
		else:
			var r := lerpf(float(v["start"]), float(v["end"]), t)
			(v["node"] as Node3D).scale = Vector3(r, 0.22, r)
			var mat: StandardMaterial3D = v["mat"]
			mat.albedo_color.a = 1.0 - t

	# Animate melee crescent slash arcs
	for i in range(_vfx_slashes.size() - 1, -1, -1):
		var sl := _vfx_slashes[i]
		sl["age"] = float(sl["age"]) + dt
		var t := float(sl["age"]) / float(sl["dur"])
		var snode: Node3D = sl["node"]
		if t >= 1.0:
			snode.queue_free()
			_vfx_slashes.remove_at(i)
		else:
			var sc := float(sl["base_sc"]) * (0.72 + t * 0.52)
			snode.scale = Vector3(sc, sc, sc)
			snode.rotation.y = float(sl["start_yaw"]) + lerpf(-0.65, 0.85, t)
			var smat: StandardMaterial3D = sl["mat"]
			smat.albedo_color.a = (1.0 - t) * 0.92

	# Animate smoke, fire, frost & spore puffs
	for i in range(_vfx_puffs.size() - 1, -1, -1):
		var pf := _vfx_puffs[i]
		pf["age"] = float(pf["age"]) + dt
		var t := float(pf["age"]) / float(pf["dur"])
		var pnode: Node3D = pf["node"]
		if t >= 1.0:
			pnode.queue_free()
			_vfx_puffs.remove_at(i)
		else:
			var vel: Vector3 = pf["vel"]
			pnode.position += vel * dt
			var sc := lerpf(float(pf["base_sc"]) * 0.65, float(pf["base_sc"]) * 1.85, t)
			pnode.scale = Vector3(sc, sc * 0.92, sc)
			var pmat: StandardMaterial3D = pf["mat"]
			pmat.albedo_color.a = (1.0 - t * t) * float(pf["base_alpha"])

	# Animate flying debris & impact spark shards
	for i in range(_vfx_shards.size() - 1, -1, -1):
		var sh := _vfx_shards[i]
		sh["age"] = float(sh["age"]) + dt
		var t := float(sh["age"]) / float(sh["dur"])
		var node: Node3D = sh["node"]
		if t >= 1.0:
			node.queue_free()
			_vfx_shards.remove_at(i)
		else:
			var vel: Vector3 = sh["vel"]
			vel.y -= 24.0 * dt
			sh["vel"] = vel
			node.position += vel * dt
			if node.position.y < 0.14:
				node.position.y = 0.14
				vel.y = absf(vel.y) * 0.35
				sh["vel"] = vel
			node.rotation.x += dt * 7.5
			node.rotation.y += dt * 9.0
			var sc: float = float(sh["base_sc"]) * (1.0 - t * t)
			node.scale = Vector3(sc, sc, sc)

	# Animate unit death transitions (baked death clip or tip & sink)
	for i in range(_dying_units.size() - 1, -1, -1):
		var du := _dying_units[i]
		du["age"] = float(du["age"]) + dt
		var t := float(du["age"]) / float(du["dur"])
		var root: Node3D = du["root"]
		if t >= 1.0:
			root.queue_free()
			_dying_units.remove_at(i)
		else:
			var body: Node3D = du["body"]
			if not bool(du["has_death_clip"]):
				var fall_t := clampf(t / 0.42, 0.0, 1.0)
				body.rotation.x = float(du["start_rot_x"]) - fall_t * 1.42
				body.rotation.z = fall_t * 0.28 * float(du["fall_side"])
			var sink_t := clampf((t - 0.45) / 0.55, 0.0, 1.0)
			body.position.y = -sink_t * 0.95
			var sc_f := 1.0 - clampf((t - 0.72) / 0.28, 0.0, 1.0) * 0.45
			root.scale = Vector3(sc_f, sc_f, sc_f)

	# Animate multi-stage building tilt, secondary blasts, collapse & scorched craters
	for i in range(_dying_structures.size() - 1, -1, -1):
		var ds := _dying_structures[i]
		ds["age"] = float(ds["age"]) + dt
		var t := float(ds["age"]) / float(ds["dur"])
		var root: Node3D = ds["root"]
		var pos: Vector2 = ds["pos"]
		var rad := float(ds["radius"])
		var stage := int(ds["stage"])
		if t >= 0.32 and stage < 1:
			ds["stage"] = 1
			_spawn_puff(pos + Vector2(randf_range(-0.9, 0.9), randf_range(-0.9, 0.9)), 1.5, Color("#ff6a1a"), true, rad * 0.95, 0.45, Vector2.ZERO, 2.2)
			_spawn_shards(pos, Color("#fb923c"), 6, 1.15)
		elif t >= 0.68 and stage < 2:
			ds["stage"] = 2
			_spawn_ring(pos, Color("#ff5a1f"), 0.4, rad * 2.2, 0.48)
			_spawn_puff(pos, 1.8, Color("#262228"), false, rad * 1.25, 0.95, Vector2(0.3, 0.2), 1.9)
		if t >= 1.0:
			_spawn_crater(pos, rad * 1.15)
			root.queue_free()
			_dying_structures.remove_at(i)
		else:
			var body: Node3D = ds["body"]
			var tilt_a := float(ds["tilt_dir"])
			var shake := (1.0 - t) * 0.14
			body.position = Vector3(sin(_clock * 54.0) * shake, -t * t * (3.6 if bool(ds["is_core"]) else 2.5), cos(_clock * 49.0) * shake)
			body.rotation.x = cos(tilt_a) * t * 0.34
			body.rotation.z = sin(tilt_a) * t * 0.34

	# Slowly fade older scorched craters
	for i in range(_craters.size() - 1, -1, -1):
		var cr := _craters[i]
		cr["age"] = float(cr["age"]) + dt
		var t := float(cr["age"]) / float(cr["dur"])
		if t >= 1.0:
			(cr["node"] as Node3D).queue_free()
			_craters.remove_at(i)
		elif t > 0.7:
			var cmat: StandardMaterial3D = cr["mat"]
			cmat.albedo_color.a = (1.0 - (t - 0.7) / 0.3) * 0.85

func _create_unit_node(u: GolemSim.UnitData, skin_id: String = "monolith", race_id: String = "aetherian") -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var is_neutral := u.is_neutral or u.owner < 0 or u.owner >= _team_mats.size()
	var team_mat := _elite_mat if u.is_elite else (_neutral_mat if is_neutral else _team_mats[u.owner])
	var armor_mat := _elite_armor_mat if u.is_elite else (_neutral_armor_mat if is_neutral else _team_armor_mats[u.owner])
	var ring_mat := _elite_ring_mat if u.is_elite else (_neutral_ring_mat if is_neutral else _team_ring_mats[u.owner])
	var team_col: Color = Color("#e879f9") if u.is_elite else (Color("#f59e0b") if is_neutral else FactionData.PLAYER_COLORS[u.owner]["color"])
	var recolor_owner := (-2 if u.is_elite else -1) if is_neutral else u.owner
	var primary: MeshInstance3D = null
	var base_mat: Material = armor_mat
	var crystal: Node3D = null
	var crystal_y := 0.0
	var anim_player: AnimationPlayer = null
	var anim_clips: Dictionary = {}
	var has_skeletal := false
	var is_quad := false
	var norm_scale := 1.0
	var top_y := 3.0

	# Grounded contact shadow + single clean team ring (single Hero gold ring + clean selection/target rings)
	if not u.is_structure:
		var sdisc := MeshInstance3D.new()
		sdisc.mesh = _shadow_disc_mesh
		sdisc.material_override = _shadow_disc_mat
		sdisc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sd_r := maxf(0.85, u.radius * 1.06)
		sdisc.scale = Vector3(sd_r, 1.0, sd_r)
		sdisc.position.y = 0.02
		root.add_child(sdisc)

		var team_ring := MeshInstance3D.new()
		team_ring.mesh = _base_ring_mesh
		team_ring.material_override = ring_mat
		team_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tr := maxf(0.82, u.radius * 1.02)
		team_ring.scale = Vector3(tr, 0.20, tr)
		team_ring.position.y = 0.04
		root.add_child(team_ring)
		if u.is_hero:
			var gold_ring := MeshInstance3D.new()
			gold_ring.mesh = _ring_mesh
			gold_ring.material_override = _gold_ring_mat
			gold_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var gr := maxf(1.38, u.radius * 0.94)
			gold_ring.scale = Vector3(gr, 0.24, gr)
			gold_ring.position.y = 0.06
			root.add_child(gold_ring)

	# Crisp bright white selection ring when selected
	var sel_ring := MeshInstance3D.new()
	sel_ring.mesh = _ring_mesh
	sel_ring.material_override = _sel_ring_mat
	sel_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sr := maxf(1.06, u.radius * 1.15)
	sel_ring.scale = Vector3(sr, 0.26, sr)
	sel_ring.position.y = 0.09
	sel_ring.visible = false
	root.add_child(sel_ring)

	# Bold crimson target / hover ring when focus-targeted or hovered
	var target_ring := MeshInstance3D.new()
	target_ring.mesh = _ring_mesh
	target_ring.material_override = _target_ring_mat
	target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tr2 := maxf(1.12, u.radius * 1.24)
	target_ring.scale = Vector3(tr2, 0.25, tr2)
	target_ring.position.y = 0.11
	target_ring.visible = false
	root.add_child(target_ring)

	var debuff_ring: MeshInstance3D = null
	if not u.is_structure:
		debuff_ring = MeshInstance3D.new()
		debuff_ring.mesh = _ring_mesh
		debuff_ring.material_override = _debuff_mats["shred"]
		debuff_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dr_sc := maxf(0.92, u.radius * 1.12)
		debuff_ring.scale = Vector3(dr_sc, 0.22, dr_sc)
		debuff_ring.position.y = 0.10
		debuff_ring.visible = false
		root.add_child(debuff_ring)

	# Drop-in Tripo / Blender .glb check first, with clean starter archetype fallback while custom kits finish
	var raw_key: String = u.model_key if u.model_key != "" else u.kind
	var mkey: String = raw_key
	if not _custom_scenes.has(mkey):
		if u.is_hero and _custom_scenes.has("hero_golem"):
			mkey = "hero_golem"
		elif not u.is_hero and not u.is_structure and _custom_scenes.has(u.kind):
			mkey = u.kind
		elif u.is_structure and _custom_scenes.has(u.kind):
			mkey = u.kind
	if _custom_scenes.has(mkey):
		var inst: Node3D = (_custom_scenes[mkey] as PackedScene).instantiate()
		_apply_team_materials_recursive(inst, raw_key, recolor_owner, armor_mat, team_mat, team_col, skin_id, true)
		anim_player = _find_anim_player(inst)
		if anim_player != null:
			_strip_horizontal_root_motion(inst, anim_player, mkey)
			var resolved := _resolve_anim_clips(anim_player)
			anim_clips = resolved["clips"]
			has_skeletal = bool(resolved["has_skeletal"])
			is_quad = bool(resolved.get("is_quad", false))
			var start_clip := str(anim_clips.get("idle", ""))
			if start_clip != "":
				anim_player.play(start_clip)
			elif has_skeletal:
				var alist := anim_player.get_animation_list()
				if alist.size() > 0:
					anim_player.play(alist[0])
		if has_skeletal:
			var arm := inst.find_child("Armature", true, false) as Node3D
			if arm != null and arm.position.y > 0.25:
				inst.position.y = -arm.position.y
			if not is_quad:
				inst.rotation.y = -PI * 0.5
			else:
				var meshes := inst.find_children("*", "MeshInstance3D", true, false)
				if not meshes.is_empty():
					var mi0 := meshes[0] as MeshInstance3D
					if mi0 != null and mi0.mesh != null:
						var sz: Vector3 = mi0.mesh.get_aabb().size
						if sz.x > sz.z * 1.15:
							inst.rotation.y = -PI * 0.5
		var norm_info := _compute_model_norm(inst, mkey, u, is_quad)
		norm_scale = float(norm_info["norm_scale"])
		top_y = float(norm_info["top_y"])
		if u.is_structure and norm_info.has("min_y"):
			var s_min_y := float(norm_info["min_y"])
			if absf(s_min_y) > 0.03:
				inst.position.y = -s_min_y
		body.add_child(inst)
	else:
		if u.is_hero:
			mkey = "hero_golem"
		match mkey:
			"core":
				primary = _add_cyl(body, 2.7, 3.2, 1.35, 8, Vector3(0, 0.68, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				_add_cyl(body, 1.9, 2.4, 1.6, 8, Vector3(0, 1.95, 0), armor_mat)
				_add_torus(body, 2.05, 2.3, Vector3(0, 1.48, 0), _gold_mat)
				# Floating rotating Nexus Crystal
				var cm := PrismMesh.new()
				cm.size = Vector3(1.8, 2.7, 1.8)
				var cnode := MeshInstance3D.new()
				cnode.mesh = cm
				cnode.material_override = team_mat
				cnode.position = Vector3(0, 4.6, 0)
				body.add_child(cnode)
				crystal = cnode
				crystal_y = 4.6
			"pylon":
				primary = _add_cyl(body, 1.0, 1.35, 0.75, 6, Vector3(0, 0.38, 0), armor_mat)
				base_mat = armor_mat
				var cm := PrismMesh.new()
				cm.size = Vector3(1.1, 2.6, 1.1)
				var cnode := MeshInstance3D.new()
				cnode.mesh = cm
				cnode.material_override = team_mat
				cnode.position = Vector3(0, 2.2, 0)
				body.add_child(cnode)
				crystal = cnode
				crystal_y = 2.2
			# --- Nocthral Brood structures: organic bone hive ---
			"nocthral_core":
				primary = _add_cyl(body, 2.4, 3.3, 1.1, 7, Vector3(0, 0.55, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				for si in range(7):
					var sa := float(si) * TAU / 7.0
					var spire := _add_cyl(body, 0.05, 0.42, 4.6, 5, Vector3(cos(sa) * 2.3, 2.9, sin(sa) * 2.3), _stone_light_mat if si % 2 == 0 else armor_mat)
					spire.rotation = Vector3(sin(sa) * 0.32, 0.0, -cos(sa) * 0.32)
				var heart := _add_sphere(body, 1.25, Vector3(0, 3.4, 0), team_mat)
				crystal = heart
				crystal_y = 3.4
			"nocthral_pylon":
				primary = _add_cyl(body, 0.55, 1.25, 0.7, 5, Vector3(0, 0.35, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				var spine_t := _add_cyl(body, 0.32, 0.62, 2.6, 5, Vector3(0, 1.95, 0), armor_mat)
				spine_t.rotation.z = 0.12
				_add_cyl(body, 0.03, 0.22, 1.1, 4, Vector3(-0.45, 2.6, 0.2), _stone_light_mat)
				_add_cyl(body, 0.03, 0.22, 1.1, 4, Vector3(0.45, 2.4, -0.2), _stone_light_mat)
				var maw := _add_sphere(body, 0.5, Vector3(0, 3.45, 0), team_mat)
				crystal = maw
				crystal_y = 3.45
			"nocthral_outpost":
				primary = _add_cyl(body, 1.3, 1.75, 0.5, 6, Vector3(0, 0.25, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				for ri in range(5):
					var ra := float(ri) * TAU / 5.0
					var rib := _add_cyl(body, 0.04, 0.2, 2.2, 4, Vector3(cos(ra) * 1.1, 1.4, sin(ra) * 1.1), _stone_light_mat)
					rib.rotation = Vector3(-sin(ra) * 0.45, 0.0, cos(ra) * 0.45)
				var egg := _add_sphere(body, 0.62, Vector3(0, 1.05, 0), team_mat)
				crystal = egg
				crystal_y = 1.05
			# --- Meridian Directorate structures: welded steel fortifications ---
			"meridian_core":
				primary = _add_cyl(body, 2.8, 3.2, 1.6, 8, Vector3(0, 0.8, 0), _stone_mid_mat)
				base_mat = _stone_mid_mat
				_add_cyl(body, 2.2, 2.6, 1.4, 8, Vector3(0, 2.3, 0), armor_mat)
				_add_cyl(body, 2.35, 2.35, 0.18, 8, Vector3(0, 3.08, 0), _stone_dark_mat)
				_add_box(body, Vector3(1.4, 0.9, 0.3), Vector3(0, 1.0, 3.05), team_mat)
				_add_cyl(body, 0.06, 0.06, 2.6, 6, Vector3(-1.5, 4.3, -0.9), _stone_light_mat)
				var dish := _add_cyl(body, 0.85, 0.2, 0.32, 10, Vector3(1.2, 3.75, -0.8), _stone_light_mat)
				crystal = dish
				crystal_y = 3.75
			"meridian_pylon":
				primary = _add_box(body, Vector3(2.0, 1.1, 2.0), Vector3(0, 0.55, 0), _stone_mid_mat)
				base_mat = _stone_mid_mat
				var turret := Node3D.new()
				turret.position = Vector3(0, 1.55, 0)
				_add_box(turret, Vector3(1.2, 0.8, 1.3), Vector3.ZERO, armor_mat)
				_add_box(turret, Vector3(0.16, 0.16, 2.0), Vector3(-0.26, 0.1, 1.2), _stone_dark_mat)
				_add_box(turret, Vector3(0.16, 0.16, 2.0), Vector3(0.26, 0.1, 1.2), _stone_dark_mat)
				_add_box(turret, Vector3(0.5, 0.12, 0.9), Vector3(0, 0.1, 0.9), team_mat)
				body.add_child(turret)
				crystal = turret
				crystal_y = 1.55
			"meridian_outpost":
				primary = _add_box(body, Vector3(2.6, 0.4, 2.6), Vector3(0, 0.2, 0), _stone_mid_mat)
				base_mat = _stone_mid_mat
				_add_box(body, Vector3(0.5, 1.8, 2.2), Vector3(-1.05, 1.3, 0), armor_mat)
				_add_box(body, Vector3(0.5, 1.8, 2.2), Vector3(1.05, 1.3, 0), armor_mat)
				_add_box(body, Vector3(2.6, 0.3, 2.2), Vector3(0, 2.35, 0), _stone_dark_mat)
				var lights := _add_box(body, Vector3(1.4, 0.08, 1.4), Vector3(0, 0.45, 0), team_mat)
				crystal = lights
				crystal_y = 0.45
			"mini_factory", "aetherian_outpost":
				primary = _add_cyl(body, 1.5, 1.8, 0.6, 8, Vector3(0, 0.3, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				_add_box(body, Vector3(0.55, 2.4, 0.55), Vector3(-1.05, 1.5, 0), armor_mat)
				_add_box(body, Vector3(0.55, 2.4, 0.55), Vector3(1.05, 1.5, 0), armor_mat)
				var portal := _add_torus(body, 0.65, 0.92, Vector3(0, 1.75, 0), team_mat)
				portal.rotation.x = PI * 0.5
				crystal = portal
				crystal_y = 1.75
			"hero_golem":
				# Unadorned Carved Monolith Stone Vessel fallback (until hero_golem.glb is loaded)
				primary = _add_box(body, Vector3(1.12, 1.55, 0.82), Vector3(0, 1.38, 0), _stone_light_mat)
				base_mat = _stone_light_mat
				_add_box(body, Vector3(0.54, 0.50, 0.54), Vector3(0, 2.38, 0), _stone_mid_mat)
				_add_box(body, Vector3(0.32, 0.12, 0.56), Vector3(0, 2.40, 0.06), team_mat)
				_add_box(body, Vector3(0.38, 0.52, 0.86), Vector3(0, 1.50, 0.04), team_mat)
				_add_box(body, Vector3(0.48, 1.18, 0.48), Vector3(-0.84, 1.35, 0), _stone_mid_mat)
				_add_box(body, Vector3(0.48, 1.18, 0.48), Vector3(0.84, 1.35, 0), _stone_mid_mat)
				_add_box(body, Vector3(0.44, 0.88, 0.46), Vector3(-0.34, 0.44, 0), _stone_dark_mat)
				_add_box(body, Vector3(0.44, 0.88, 0.46), Vector3(0.34, 0.44, 0), _stone_dark_mat)
			"blade":
				# Broad team-armored warrior monolith + bright plasma blades
				primary = _add_box(body, Vector3(0.86, 1.15, 0.66), Vector3(0, 0.85, 0), armor_mat)
				base_mat = armor_mat
				_add_box(body, Vector3(1.28, 0.46, 0.62), Vector3(0, 1.32, 0), armor_mat)
				_add_box(body, Vector3(0.46, 0.42, 0.46), Vector3(0, 1.7, 0), _stone_dark_mat)
				_add_box(body, Vector3(0.36, 0.36, 0.72), Vector3(0, 1.0, 0), team_mat)
				_add_box(body, Vector3(0.16, 0.18, 1.2), Vector3(-0.68, 0.92, 0.48), team_mat)
				_add_box(body, Vector3(0.16, 0.18, 1.2), Vector3(0.68, 0.92, 0.48), team_mat)
			"hound":
				# Fast team-plated razor hound + glowing dorsal ridge
				primary = _add_box(body, Vector3(0.58, 0.46, 1.1), Vector3(0, 0.46, 0), armor_mat)
				base_mat = armor_mat
				_add_box(body, Vector3(0.28, 0.38, 0.98), Vector3(0, 0.76, -0.05), team_mat)
				_add_box(body, Vector3(0.4, 0.28, 0.46), Vector3(0, 0.54, 0.62), _stone_dark_mat)
			"ember":
				# Heavy team-armored pyromancer + bright molten core
				primary = _add_cyl(body, 0.68, 0.78, 1.28, 8, Vector3(0, 0.78, 0), armor_mat)
				base_mat = armor_mat
				_add_sphere(body, 0.48, Vector3(0, 0.98, 0.28), team_mat)
				_add_box(body, Vector3(0.32, 0.34, 0.88), Vector3(-0.66, 0.88, 0.35), _stone_dark_mat)
				_add_box(body, Vector3(0.32, 0.34, 0.88), Vector3(0.66, 0.88, 0.35), _stone_dark_mat)
			"bolt":
				# Quad-legged team-armored Dragoon walker + bright glowing orb dome
				primary = _add_cyl(body, 0.72, 0.52, 0.58, 6, Vector3(0, 0.62, 0), armor_mat)
				base_mat = armor_mat
				_add_sphere(body, 0.48, Vector3(0, 1.22, 0), team_mat)
				_add_box(body, Vector3(0.18, 0.6, 0.18), Vector3(-0.56, 0.32, 0.48), _stone_dark_mat)
				_add_box(body, Vector3(0.18, 0.6, 0.18), Vector3(0.56, 0.32, 0.48), _stone_dark_mat)
				_add_box(body, Vector3(0.18, 0.6, 0.18), Vector3(-0.56, 0.32, -0.48), _stone_dark_mat)
				_add_box(body, Vector3(0.18, 0.6, 0.18), Vector3(0.56, 0.32, -0.48), _stone_dark_mat)
			# --- Starter Race #2: The Nocthral Brood (Gothic Alien Beasts) ---
			"nocthral_ravager":
				primary = _add_box(body, Vector3(0.95, 1.15, 0.72), Vector3(0, 0.92, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				_add_box(body, Vector3(1.38, 0.42, 0.68), Vector3(0, 1.48, 0.05), armor_mat)
				_add_cyl(body, 0.06, 0.22, 0.72, 5, Vector3(-0.52, 1.88, 0.18), _stone_light_mat)
				_add_cyl(body, 0.06, 0.22, 0.72, 5, Vector3(0.52, 1.88, 0.18), _stone_light_mat)
				_add_box(body, Vector3(0.18, 0.24, 1.25), Vector3(-0.74, 0.85, 0.56), team_mat)
				_add_box(body, Vector3(0.18, 0.24, 1.25), Vector3(0.74, 0.85, 0.56), team_mat)
			"nocthral_skitter":
				primary = _add_box(body, Vector3(0.52, 0.40, 1.18), Vector3(0, 0.42, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				_add_cyl(body, 0.06, 0.22, 0.65, 5, Vector3(0, 0.72, -0.15), armor_mat)
				_add_sphere(body, 0.24, Vector3(0, 0.55, 0.52), team_mat)
			"nocthral_blightmaw":
				primary = _add_sphere(body, 0.72, Vector3(0, 0.95, -0.1), armor_mat)
				base_mat = armor_mat
				_add_sphere(body, 0.52, Vector3(0, 1.38, -0.22), team_mat)
				_add_box(body, Vector3(0.86, 0.58, 0.95), Vector3(0, 0.55, 0.35), _stone_dark_mat)
			"nocthral_spinefiend":
				primary = _add_cyl(body, 0.42, 0.56, 1.55, 6, Vector3(0, 0.88, 0), _stone_dark_mat)
				base_mat = _stone_dark_mat
				_add_box(body, Vector3(1.02, 0.36, 0.52), Vector3(0, 1.48, 0), armor_mat)
				_add_box(body, Vector3(0.24, 0.26, 1.48), Vector3(0.48, 1.22, 0.55), team_mat)
			# --- Starter Race #3: The Meridian Directorate (Alternate-Universe Humans) ---
			"meridian_trooper":
				primary = _add_box(body, Vector3(0.82, 1.12, 0.62), Vector3(0, 0.88, 0), armor_mat)
				base_mat = armor_mat
				_add_sphere(body, 0.28, Vector3(0, 1.62, 0), _stone_light_mat)
				_add_box(body, Vector3(0.28, 0.12, 0.32), Vector3(0, 1.64, 0.14), team_mat)
				_add_box(body, Vector3(0.18, 0.95, 0.72), Vector3(-0.62, 0.88, 0.28), _stone_light_mat)
				_add_box(body, Vector3(0.20, 0.20, 1.12), Vector3(0.58, 0.95, 0.42), team_mat)
			"meridian_striker":
				primary = _add_box(body, Vector3(0.66, 0.36, 1.38), Vector3(0, 0.55, 0), armor_mat)
				base_mat = armor_mat
				_add_box(body, Vector3(0.42, 0.44, 0.46), Vector3(0, 0.92, -0.08), _stone_dark_mat)
				_add_box(body, Vector3(0.56, 0.16, 0.28), Vector3(0, 0.55, -0.74), team_mat)
			"meridian_pyromech":
				primary = _add_box(body, Vector3(1.08, 1.18, 0.92), Vector3(0, 1.12, 0), armor_mat)
				base_mat = armor_mat
				_add_cyl(body, 0.28, 0.28, 0.95, 8, Vector3(-0.34, 1.25, -0.56), team_mat)
				_add_cyl(body, 0.28, 0.28, 0.95, 8, Vector3(0.34, 1.25, -0.56), team_mat)
				_add_box(body, Vector3(0.24, 0.26, 1.15), Vector3(-0.74, 1.05, 0.48), _stone_dark_mat)
				_add_box(body, Vector3(0.24, 0.26, 1.15), Vector3(0.74, 1.05, 0.48), _stone_dark_mat)
			"meridian_strider":
				primary = _add_box(body, Vector3(0.92, 0.62, 0.98), Vector3(0, 1.48, 0), armor_mat)
				base_mat = armor_mat
				_add_box(body, Vector3(0.22, 1.28, 0.26), Vector3(-0.42, 0.64, 0), _stone_dark_mat)
				_add_box(body, Vector3(0.22, 1.28, 0.26), Vector3(0.42, 0.64, 0), _stone_dark_mat)
				_add_box(body, Vector3(0.14, 0.16, 1.65), Vector3(-0.38, 1.56, 0.82), team_mat)
				_add_box(body, Vector3(0.14, 0.16, 1.65), Vector3(0.38, 1.56, 0.82), team_mat)
	if primary == null and body.get_child_count() == 0:
		if u.kind == "creep_elite":
			primary = _add_cyl(body, 0.95, 1.35, 3.2, 8, Vector3(0, 1.85, 0), armor_mat)
			base_mat = armor_mat
			_add_box(body, Vector3(2.8, 0.95, 1.35), Vector3(0, 3.1, 0), armor_mat)
			_add_sphere(body, 0.72, Vector3(0, 4.15, 0.25), team_mat)
			_add_torus(body, 1.15, 1.45, Vector3(0, 3.35, 0), _gold_mat)
		else:
			primary = _add_cyl(body, 0.55, 0.82, 1.75, 7, Vector3(0, 0.95, 0), armor_mat)
			base_mat = armor_mat
			_add_sphere(body, 0.48, Vector3(0, 2.05, 0.15), team_mat)
			_add_box(body, Vector3(1.45, 0.42, 0.75), Vector3(0, 1.55, 0), _stone_dark_mat)

	var evo_root: Node3D = null
	var evo_auras: Node3D = null
	if u.is_hero:
		evo_root = Node3D.new()
		body.add_child(evo_root)
		evo_auras = Node3D.new()
		root.add_child(evo_auras)

	add_child(root)
	return {
		"root": root,
		"body": body,
		"sel_ring": sel_ring,
		"target_ring": target_ring,
		"primary": primary,
		"base_mat": base_mat,
		"crystal": crystal,
		"crystal_y": crystal_y,
		"evo_root": evo_root,
		"evo_auras": evo_auras,
		"evo_tags": {},
		"evo_crown": null,
		"evo_titan": null,
		"anim_player": anim_player,
		"anim_clips": anim_clips,
		"has_skeletal": has_skeletal,
		"is_quad": is_quad,
		"norm_scale": norm_scale,
		"top_y": top_y,
		"vis_pos": u.pos,
		"vis_speed": 0.0,
		"vis_yaw": u.facing,
		"is_walking": false,
		"prev_atk_anim": 0.0,
		"debuff_ring": debuff_ring,
		"is_structure": u.is_structure,
		"is_core": u.kind == "core",
		"is_hero": u.is_hero,
		"radius": u.radius,
		"race_id": race_id,
		"last_pos": u.pos,
		"smoke_cd": randf_range(0.0, 0.25),
		"fire_cd": randf_range(0.0, 0.15),
	}

func _sync_hero_evolutions(rec: Dictionary, owner_id: int, hb: GolemSim.HeroBuild) -> void:
	var evo_root: Node3D = rec["evo_root"]
	var evo_auras: Node3D = rec["evo_auras"]
	if evo_root == null or evo_auras == null:
		return
	var applied: Dictionary = rec["evo_tags"]
	var team_mat := _team_mats[owner_id]

	for tag_raw in hb.visual_tags.keys():
		var tag: String = str(tag_raw)
		if applied.has(tag):
			continue
		applied[tag] = true
		match tag:
			"blades":
				# Sculpted twin PrismMesh energy glaive blades + gold crossguards on forearms
				var blade_m := PrismMesh.new()
				blade_m.size = Vector3(0.24, 1.55, 0.14)
				for side: float in [-1.0, 1.0]:
					_add_box(evo_root, Vector3(0.28, 0.18, 0.42), Vector3(1.02 * side, 1.22, 0.25), _gold_mat)
					var bm := MeshInstance3D.new()
					bm.mesh = blade_m
					bm.material_override = team_mat
					bm.position = Vector3(1.02 * side, 1.22, 1.08)
					bm.rotation.x = PI * 0.5
					evo_root.add_child(bm)
			"pauldrons":
				# Layered angled shoulder plates + floating golden shard spikes
				var spike_m := PrismMesh.new()
				spike_m.size = Vector3(0.26, 0.58, 0.26)
				for side: float in [-1.0, 1.0]:
					var p1 := _add_box(evo_root, Vector3(0.72, 0.46, 0.82), Vector3(0.98 * side, 2.18, 0.0), _team_armor_mats[owner_id])
					p1.rotation.z = -0.22 * side
					var p2 := _add_box(evo_root, Vector3(0.76, 0.14, 0.86), Vector3(1.02 * side, 2.44, 0.0), _gold_mat)
					p2.rotation.z = -0.22 * side
					var sp := MeshInstance3D.new()
					sp.mesh = spike_m
					sp.material_override = _gold_mat
					sp.position = Vector3(1.08 * side, 2.75, 0.0)
					sp.rotation.z = -0.28 * side
					evo_root.add_child(sp)
			"crown":
				# 4-point orbiting crystal diadem & golden halo above Hero head
				var crown_node := Node3D.new()
				crown_node.position = Vector3(0.0, 3.12, 0.0)
				_add_torus(crown_node, 0.52, 0.64, Vector3.ZERO, _evo_mats["crown"])
				var shard_m := PrismMesh.new()
				shard_m.size = Vector3(0.18, 0.46, 0.18)
				for k in range(4):
					var ka := float(k) * (PI * 0.5)
					var sh := MeshInstance3D.new()
					sh.mesh = shard_m
					sh.material_override = _gold_mat if (k % 2 == 0) else _evo_mats["crown"]
					sh.position = Vector3(cos(ka) * 0.58, 0.24, sin(ka) * 0.58)
					crown_node.add_child(sh)
				evo_root.add_child(crown_node)
				rec["evo_crown"] = crown_node
			"titan":
				# Dual counter-rotating gyroscopic astrolabe rings behind Hero's back
				var titan_node := Node3D.new()
				titan_node.position = Vector3(0.0, 2.05, -0.58)
				var r1 := _add_torus(titan_node, 1.15, 1.30, Vector3.ZERO, _evo_mats["titan"])
				r1.rotation.x = PI * 0.5
				var r2 := _add_torus(titan_node, 0.82, 0.94, Vector3.ZERO, _gold_mat)
				r2.rotation.x = PI * 0.38
				r2.rotation.z = PI * 0.25
				evo_root.add_child(titan_node)
				rec["evo_titan"] = titan_node
			"aura_fire":
				var r := _add_torus(evo_auras, 2.2, 2.45, Vector3(0.0, 0.12, 0.0), _evo_mats["aura_fire"])
				r.scale.y = 0.25
			"aura_storm":
				var r := _add_torus(evo_auras, 2.65, 2.88, Vector3(0.0, 0.14, 0.0), _evo_mats["aura_storm"])
				r.scale.y = 0.25
			"aura_bulwark":
				var r := _add_torus(evo_auras, 3.1, 3.3, Vector3(0.0, 0.10, 0.0), _evo_mats["aura_bulwark"])
				r.scale.y = 0.25

	# Animate crown, titan rings & pulsing ground auras smoothly
	var crown_n: Node3D = rec["evo_crown"]
	if crown_n != null:
		crown_n.rotation.y = _clock * 2.2
		crown_n.position.y = 3.12 + sin(_clock * 3.5) * 0.12
	var titan_n: Node3D = rec.get("evo_titan", null)
	if titan_n != null:
		titan_n.rotation.z = _clock * 1.4
	if evo_auras.get_child_count() > 0:
		evo_auras.rotation.y = _clock * 0.85
		var pulse := 1.0 + sin(_clock * 4.2) * 0.06
		evo_auras.scale = Vector3(pulse, 1.0, pulse)

func _build_crescent_slash_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var span := deg_to_rad(140.0)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := (t0 - 0.5) * span
		var a1 := (t1 - 0.5) * span
		var w0 := sin(t0 * PI) * 0.34
		var w1 := sin(t1 * PI) * 0.34
		var r_out := 1.0
		var r_in0 := r_out - w0
		var r_in1 := r_out - w1
		var p_out0 := Vector3(sin(a0) * r_out, 0.0, cos(a0) * r_out)
		var p_out1 := Vector3(sin(a1) * r_out, 0.0, cos(a1) * r_out)
		var p_in0 := Vector3(sin(a0) * r_in0, 0.0, cos(a0) * r_in0)
		var p_in1 := Vector3(sin(a1) * r_in1, 0.0, cos(a1) * r_in1)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_in0)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_out0)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_out1)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_in0)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_out1)
		st.set_normal(Vector3.UP)
		st.add_vertex(p_in1)
	return st.commit()

func _spawn_slash(pos: Vector2, facing: float, col: Color, radius: float, tilt: float, dur: float) -> void:
	if _vfx_slashes.size() >= 48:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.lightened(0.25).r, col.lightened(0.25).g, col.lightened(0.25).b, 0.92)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var m := MeshInstance3D.new()
	m.mesh = _slash_mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(pos.x, ArenaMap.get_terrain_height(pos, _cur_map_id) + 1.08, pos.y)
	m.rotation = Vector3(tilt * 0.45, facing - 0.65, tilt)
	m.scale = Vector3(radius * 0.72, radius * 0.72, radius * 0.72)
	add_child(m)
	_vfx_slashes.append({
		"node": m, "mat": mat, "start_yaw": facing, "base_sc": radius, "age": 0.0, "dur": dur,
	})

func _spawn_puff(pos: Vector2, y_h: float, col: Color, emissive: bool, radius: float, dur: float, drift_xz: Vector2, rise_y: float) -> void:
	if _vfx_puffs.size() >= 110:
		return
	var mat := StandardMaterial3D.new()
	var alpha := 0.84 if emissive else 0.78
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	if emissive:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var m := MeshInstance3D.new()
	m.mesh = _puff_mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(pos.x, ArenaMap.get_terrain_height(pos, _cur_map_id) + y_h, pos.y)
	m.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), 0.0)
	m.scale = Vector3(radius * 0.65, radius * 0.65, radius * 0.65)
	add_child(m)
	_vfx_puffs.append({
		"node": m, "mat": mat, "vel": Vector3(drift_xz.x, rise_y, drift_xz.y),
		"base_sc": radius, "base_alpha": alpha, "age": 0.0, "dur": dur,
	})

func _spawn_crater(pos: Vector2, radius: float) -> void:
	while _craters.size() >= 28:
		(_craters[0]["node"] as Node3D).queue_free()
		_craters.remove_at(0)
	var holder := Node3D.new()
	holder.position = Vector3(pos.x, ArenaMap.get_terrain_height(pos, _cur_map_id) + 0.08, pos.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.05, 0.07, 0.92)
	mat.roughness = 0.96
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var m := MeshInstance3D.new()
	m.mesh = _crater_mesh
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.scale = Vector3(radius, 1.0, radius)
	holder.add_child(m)
	var ember := MeshInstance3D.new()
	ember.mesh = _crater_mesh
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color("#ea580c")
	emat.emission_enabled = true
	emat.emission = Color("#ff5a1f")
	emat.emission_energy_multiplier = 1.6
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.albedo_color.a = 0.72
	ember.material_override = emat
	ember.position.y = 0.02
	ember.scale = Vector3(radius * 0.42, 1.0, radius * 0.42)
	holder.add_child(ember)
	add_child(holder)
	_craters.append({"node": holder, "mat": mat, "age": 0.0, "dur": 26.0})

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null

func _strip_horizontal_root_motion(inst: Node3D, ap: AnimationPlayer, mkey: String) -> void:
	if _root_motion_cleaned.has(mkey):
		return
	_root_motion_cleaned[mkey] = true
	var skel := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	var hip_idx := skel.find_bone("Hip")
	var root_idx := skel.find_bone("BoneRoot")
	if hip_idx < 0:
		return
	var default_root_q := skel.get_bone_rest(root_idx).basis.get_rotation_quaternion() if root_idx >= 0 else Quaternion.IDENTITY

	for a_raw in ap.get_animation_list():
		var an := str(a_raw)
		if an == "RESET":
			continue
		var low := an.to_lower()
		if "death" in low or "die" in low or "dead" in low or "fall" in low:
			continue
		var anim := ap.get_animation(an)
		if anim == null:
			continue

		var hip_pos_t := -1
		var root_pos_t := -1
		var root_rot_t := -1
		for ti in range(anim.get_track_count()):
			var tp := String(anim.track_get_path(ti))
			var tt := anim.track_get_type(ti)
			if tt == Animation.TYPE_POSITION_3D:
				if tp.ends_with(":Hip"):
					hip_pos_t = ti
				elif tp.ends_with(":BoneRoot"):
					root_pos_t = ti
			elif tt == Animation.TYPE_ROTATION_3D and tp.ends_with(":BoneRoot"):
				root_rot_t = ti

		if root_pos_t >= 0 and anim.track_get_key_count(root_pos_t) > 0:
			var r0: Vector3 = anim.track_get_key_value(root_pos_t, 0)
			for rk in range(anim.track_get_key_count(root_pos_t)):
				var rv: Vector3 = anim.track_get_key_value(root_pos_t, rk)
				anim.track_set_key_value(root_pos_t, rk, Vector3(r0.x, rv.y, r0.z))

		if hip_pos_t >= 0 and anim.track_get_key_count(hip_pos_t) > 0:
			var t0 := anim.track_get_key_time(hip_pos_t, 0)
			var q0: Quaternion = anim.rotation_track_interpolate(root_rot_t, t0) if root_rot_t >= 0 else default_root_q
			var v0: Vector3 = anim.track_get_key_value(hip_pos_t, 0)
			var p0_skel := Basis(q0) * v0
			for k in range(anim.track_get_key_count(hip_pos_t)):
				var tk := anim.track_get_key_time(hip_pos_t, k)
				var qk: Quaternion = anim.rotation_track_interpolate(root_rot_t, tk) if root_rot_t >= 0 else default_root_q
				var bk := Basis(qk)
				var vk: Vector3 = anim.track_get_key_value(hip_pos_t, k)
				var pk_skel := bk * vk
				var pk_inplace := Vector3(p0_skel.x, pk_skel.y, p0_skel.z)
				anim.track_set_key_value(hip_pos_t, k, bk.inverse() * pk_inplace)

func _resolve_anim_clips(ap: AnimationPlayer) -> Dictionary:
	var list := ap.get_animation_list()
	var clips := {}
	var valid_count := 0
	var is_quad := false
	for a_raw in list:
		var an := str(a_raw)
		if an == "RESET":
			continue
		valid_count += 1
		var low := an.to_lower()
		if "quadruped" in low:
			is_quad = true
		var anim_res := ap.get_animation(an)
		if "death" in low or "die" in low or "dead" in low or "fall" in low:
			if not clips.has("death"):
				clips["death"] = an
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_NONE
		elif "attack" in low or "slash" in low or "punch" in low or "cast" in low or "shoot" in low or "strike" in low:
			if not clips.has("attack"):
				clips["attack"] = an
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_NONE
		elif "walk" in low or "run" in low or "move" in low:
			if not clips.has("walk"):
				clips["walk"] = an
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR
		elif "idle" in low or "stand" in low or "breath" in low:
			if not clips.has("idle"):
				clips["idle"] = an
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR
	var has_skeletal := valid_count >= 1 or clips.has("idle") or clips.has("walk")
	return {"clips": clips, "has_skeletal": has_skeletal, "is_quad": is_quad}

func _compute_model_norm(inst: Node3D, mkey: String, u: GolemSim.UnitData, is_quad: bool) -> Dictionary:
	if _model_norm_cache.has(mkey):
		return _model_norm_cache[mkey]
	var min_v := Vector3(1e9, 1e9, 1e9)
	var max_v := Vector3(-1e9, -1e9, -1e9)
	var has_mesh := false
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null:
			var ab := mi.mesh.get_aabb()
			min_v = min_v.min(ab.position)
			max_v = max_v.max(ab.position + ab.size)
			has_mesh = true
	var raw_sz := (max_v - min_v) if has_mesh else Vector3(1.0, 1.0, 1.0)
	var arm := inst.find_child("Armature", true, false) as Node3D
	var arm_sc := arm.scale if arm != null else Vector3.ONE
	var eff_sz := Vector3(raw_sz.x * absf(arm_sc.x), raw_sz.y * absf(arm_sc.y), raw_sz.z * absf(arm_sc.z))
	var norm_sc := 1.0
	if u.is_hero:
		norm_sc = 5.4 / maxf(0.25, eff_sz.y)
	elif u.kind == "creep_elite":
		var e_span := maxf(eff_sz.y, maxf(eff_sz.x, eff_sz.z) * 0.78)
		norm_sc = clampf(4.9 / maxf(0.3, e_span), 1.6, 5.2)
	elif u.kind == "creep_small":
		if maxf(eff_sz.x, eff_sz.z) > eff_sz.y * 1.35:
			norm_sc = clampf(3.0 / maxf(0.2, maxf(eff_sz.x, eff_sz.z)), 1.0, 2.8)
		else:
			norm_sc = 2.45 / maxf(0.25, eff_sz.y)
	elif u.kind == "core":
		norm_sc = clampf(9.6 / maxf(0.4, eff_sz.y), 0.85, 14.0)
	elif u.is_structure:
		norm_sc = clampf(4.8 / maxf(0.35, eff_sz.y), 0.85, 10.0)
	elif is_quad:
		var len_xz := maxf(eff_sz.x, eff_sz.z)
		norm_sc = 2.75 / maxf(0.15, len_xz)
		var out_h := eff_sz.y * norm_sc
		if out_h < 1.45:
			norm_sc = 1.45 / maxf(0.15, eff_sz.y)
		elif out_h > 2.15:
			norm_sc = 2.15 / maxf(0.15, eff_sz.y)
	else:
		var target_h := 3.12 if u.attack_range > 4.5 else 3.02
		norm_sc = target_h / maxf(0.25, eff_sz.y)
	var min_y_eff := (min_v.y * absf(arm_sc.y)) if has_mesh else 0.0
	var res := {"norm_scale": norm_sc, "top_y": eff_sz.y * norm_sc, "min_y": min_y_eff}
	_model_norm_cache[mkey] = res
	return res

func _update_anim_state(ap: AnimationPlayer, clips: Dictionary, walking: bool, attacking: bool, atk_started: bool = false, spd: float = 0.0, move_speed: float = 4.6, attack_cd: float = 0.9, is_quad: bool = false) -> void:
	var list := ap.get_animation_list()
	if list.is_empty():
		return
	if is_quad or not clips.has("idle"):
		var wclip := str(clips.get("walk", ""))
		if wclip == "":
			for a_raw in list:
				if str(a_raw) != "RESET":
					wclip = str(a_raw)
					break
		if wclip == "":
			return
		var a := ap.get_animation(wclip)
		if a != null:
			a.loop_mode = Animation.LOOP_LINEAR
		if walking or attacking:
			ap.speed_scale = 1.65 if attacking else clampf(spd / maxf(2.4, move_speed * 0.65), 0.90, 1.75)
			if ap.current_animation != wclip or not ap.is_playing():
				ap.play(wclip, 0.12)
		elif ap.is_playing():
			ap.seek(0.0, true)
			ap.pause()
		return

	var atk_clip := str(clips.get("attack", ""))
	if atk_started and atk_clip != "":
		var a_res := ap.get_animation(atk_clip)
		var alen := a_res.length if a_res != null else 0.75
		ap.speed_scale = clampf(alen / maxf(0.42, attack_cd * 0.78), 0.95, 1.85)
		if ap.current_animation == atk_clip:
			ap.stop(false)
			ap.play(atk_clip, 0.05)
		else:
			ap.play(atk_clip, 0.08)
		return

	if attacking and atk_clip != "" and ap.current_animation == atk_clip and ap.is_playing():
		return

	if walking and clips.has("walk"):
		var walk_clip := str(clips["walk"])
		ap.speed_scale = clampf(spd / maxf(2.4, move_speed * 0.72), 0.78, 1.45)
		if ap.current_animation != walk_clip or not ap.is_playing():
			ap.play(walk_clip, 0.14)
	elif clips.has("idle"):
		var idle_clip := str(clips["idle"])
		ap.speed_scale = 1.0
		if ap.current_animation != idle_clip or not ap.is_playing():
			ap.play(idle_clip, 0.18)

func _apply_team_materials_recursive(node: Node, kind: String, owner_id: int, armor_mat: Material, glow_mat: Material, team_col: Color, skin_id: String = "monolith", cast_shadows: bool = true) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			var is_hero_mdl := (kind == "hero_golem" or kind.begins_with("hero_"))
			var skin := RaceRegistry.get_hero_skin(skin_id) if is_hero_mdl else {}
			var use_team := true if skin.is_empty() else bool(skin.get("use_team_color", true))
			var stone_tint: Color = Color(1.0, 1.0, 1.0) if skin.is_empty() else skin.get("stone_tint", Color(1.0, 1.0, 1.0))
			var armor_col := team_col.darkened(0.06) if use_team else (skin.get("armor_tint", team_col) as Color)
			var glow_col := team_col.lightened(0.20) if use_team else (skin.get("glow_tint", team_col) as Color)
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat == null:
					continue
				var mname := mat.resource_name.to_lower()
				if "teamglow" in mname or "team_glow" in mname:
					mi.set_surface_override_material(s, glow_mat)
				elif "teamarmor" in mname or "team_armor" in mname:
					mi.set_surface_override_material(s, armor_mat)
				elif owner_id >= 0 and _recolor_shader != null and mat is BaseMaterial3D:
					var cache_key := "%s_%s_%d_%d" % [kind, skin_id, owner_id, s]
					var sm: ShaderMaterial
					if _recolor_mat_cache.has(cache_key):
						sm = _recolor_mat_cache[cache_key]
					else:
						var bmat := mat as BaseMaterial3D
						sm = ShaderMaterial.new()
						sm.shader = _recolor_shader
						if bmat.albedo_texture != null:
							sm.set_shader_parameter("albedo_tex", bmat.albedo_texture)
							sm.set_shader_parameter("has_albedo_tex", true)
						else:
							sm.set_shader_parameter("base_albedo", bmat.albedo_color)
							sm.set_shader_parameter("has_albedo_tex", false)
						if bmat.normal_enabled and bmat.normal_texture != null:
							sm.set_shader_parameter("normal_tex", bmat.normal_texture)
							sm.set_shader_parameter("has_normal_tex", true)
						if bmat.roughness_texture != null:
							sm.set_shader_parameter("roughness_tex", bmat.roughness_texture)
							sm.set_shader_parameter("has_roughness_tex", true)
							sm.set_shader_parameter("roughness_channel", int(bmat.roughness_texture_channel))
						if bmat.metallic_texture != null:
							sm.set_shader_parameter("metallic_tex", bmat.metallic_texture)
							sm.set_shader_parameter("has_metallic_tex", true)
							sm.set_shader_parameter("metallic_channel", int(bmat.metallic_texture_channel))
						if bmat.ao_texture != null:
							sm.set_shader_parameter("ao_tex", bmat.ao_texture)
							sm.set_shader_parameter("has_ao_tex", true)
							sm.set_shader_parameter("ao_channel", int(bmat.ao_texture_channel))
						elif bmat.roughness_texture != null and int(bmat.roughness_texture_channel) == 1:
							sm.set_shader_parameter("ao_tex", bmat.roughness_texture)
							sm.set_shader_parameter("has_ao_tex", true)
							sm.set_shader_parameter("ao_channel", 0)
						if bmat.emission_enabled:
							sm.set_shader_parameter("native_emission_color", bmat.emission)
							sm.set_shader_parameter("native_emission_energy", bmat.emission_energy_multiplier)
							if bmat.emission_texture != null:
								sm.set_shader_parameter("emission_tex", bmat.emission_texture)
								sm.set_shader_parameter("has_emission_tex", true)
						sm.set_shader_parameter("metallic_val", bmat.metallic)
						sm.set_shader_parameter("roughness_val", maxf(0.24, bmat.roughness))
						sm.set_shader_parameter("stone_tint", Vector3(stone_tint.r, stone_tint.g, stone_tint.b))
						sm.set_shader_parameter("team_armor_color", armor_col)
						sm.set_shader_parameter("team_glow_color", glow_col)
						sm.set_shader_parameter("rim_strength", 0.22 if is_hero_mdl else 0.12)
						sm.set_shader_parameter("is_hero_rim", 1.0 if is_hero_mdl else 0.0)
						_recolor_mat_cache[cache_key] = sm
					mi.set_surface_override_material(s, sm)
	for child in node.get_children():
		_apply_team_materials_recursive(child, kind, owner_id, armor_mat, glow_mat, team_col, skin_id, cast_shadows)

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func _add_cyl(parent: Node3D, tr: float, br: float, h: float, segs: int, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = tr
	cm.bottom_radius = br
	cm.height = h
	cm.radial_segments = segs
	m.mesh = cm
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func _add_sphere(parent: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 8
	m.mesh = sm
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func _add_torus(parent: Node3D, ir: float, orad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = ir
	tm.outer_radius = orad
	tm.rings = 24
	tm.ring_segments = 8
	m.mesh = tm
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m
