class_name ArenaWorld
extends Node3D

var _center_ring: MeshInstance3D
var _center_ring_mat: StandardMaterial3D
var _center_seal_ring: MeshInstance3D
var _center_seal_mat: StandardMaterial3D
var _center_prog_ring: MeshInstance3D
var _center_crystal: MeshInstance3D
var _center_crystal_mat: StandardMaterial3D
var _center_outer_halo: MeshInstance3D
var _citadel_light: OmniLight3D
var _crystal_base_y: float = 6.2
var _halo_base_y: float = 5.4
var _victory_stage: Node3D
var _victory_t: float = 0.0
var _victory_lair: Node3D
var _victory_lair_target_y: float = 0.0
var _victory_lair_start_y: float = -10.0
var _victory_lair_mats: Array[Dictionary] = []
var _victory_deity: Node3D
var _victory_deity_anim: AnimationPlayer
var _victory_rings: Array[MeshInstance3D] = []
var _victory_beams: Array[MeshInstance3D] = []
var _victory_shockwave: MeshInstance3D
var _victory_shock_mat: StandardMaterial3D
var _victory_shock_done: bool = false
var _victory_col: Color = Color("#facc15")
var _floating_spires: Array[Dictionary] = []
var _rally_beacon: Node3D
var _rally_mat: StandardMaterial3D
var _weather_mm: MultiMeshInstance3D
var _weather_pts: Array[Dictionary] = []
var _weather_rise_speed: float = 1.0
var _weather_drift_amp: float = 1.0
var _clock: float = 0.0

# Shared procedural textures & materials per Homeworld biome
var _stone_floor_mat: Material
var _stone_dark_mat: StandardMaterial3D
var _bronze_mat: StandardMaterial3D
var _gold_rune_mat: StandardMaterial3D
var _cyan_rune_mat: StandardMaterial3D
var _conduit_mat: Material
var _map_id: String = "vaelora"
var _has_pbr_terrain: bool = false
var _critters: Array[Dictionary] = []
var _critter_scn: PackedScene = null
var _critter_norm_sc: float = 1.0

func _is_cosmic_world() -> bool:
	return _map_id == "vaelora" or _map_id == "null_threshold"

func _terrain_height(pos2: Vector2) -> float:
	return ArenaMap.get_terrain_height(pos2, _map_id)

func build_arena(sim: GolemSim) -> void:
	clear_victory_cinematic()
	_center_seal_ring = null
	_center_seal_mat = null
	_stair_mat = null
	_stair_cap_mat = null
	for c in get_children():
		c.queue_free()
	_floating_spires.clear()
	_weather_pts.clear()
	_critters.clear()
	_critter_scn = null
	_critter_norm_sc = 1.0
	_weather_mm = null
	_citadel_light = null
	_has_pbr_terrain = false
	_map_id = sim.map.map_id

	_init_sanctuary_materials()
	_setup_lighting_and_sky()
	_build_island_and_parapet(sim)
	_build_center_citadel()
	_build_lanes_and_bases(sim)
	_build_moat_bridges_and_landmarks(sim)
	_build_obstacles(sim)
	_build_biome_set_dressing(sim)
	if _map_id == "vaelora":
		_build_vaelora_sanctuary_architecture(sim)
	_build_reactive_critters(sim)
	_build_floating_background_spires()
	_build_biome_weather()
	_build_rally_beacon(sim)

func _get_planet_palette() -> Dictionary:
	match _map_id:
		"malakor":
			return {
				"seed": 6661, "sky_seed": 999,
				"base": Color(0.175, 0.115, 0.135), "dark": Color(0.11, 0.075, 0.095),
				"trim": Color(0.36, 0.24, 0.28), "trim_met": 0.55, "trim_rough": 0.44,
				"rune1": Color("#fb7185"), "rune1_em": Color("#e11d48"),
				"rune2": Color("#f43f5e"), "rune2_em": Color("#fb7185"),
				"sky_low": Color(0.08, 0.02, 0.04), "sky_mid": Color(0.22, 0.05, 0.08), "sky_neb": Color(0.16, 0.02, 0.04),
				"amb": Color(0.56, 0.30, 0.34), "sun": Color(1.0, 0.82, 0.80), "fill": Color(0.95, 0.32, 0.38),
				"rough": 0.76, "met": 0.14, "segs": 5, "height": 7.4, "taper": 0.28,
			}
		"meridian":
			return {
				"seed": 4044, "sky_seed": 555,
				"base": Color(0.20, 0.225, 0.255), "dark": Color(0.14, 0.16, 0.19),
				"trim": Color(0.46, 0.51, 0.56), "trim_met": 0.82, "trim_rough": 0.32,
				"rune1": Color("#fbbf24"), "rune1_em": Color("#f59e0b"),
				"rune2": Color("#38bdf8"), "rune2_em": Color("#0ea5e9"),
				"sky_low": Color(0.04, 0.06, 0.09), "sky_mid": Color(0.11, 0.15, 0.21), "sky_neb": Color(0.08, 0.07, 0.04),
				"amb": Color(0.42, 0.48, 0.56), "sun": Color(0.98, 0.96, 0.92), "fill": Color(0.95, 0.76, 0.50),
				"rough": 0.55, "met": 0.36, "segs": 4, "height": 3.6, "taper": 0.94,
			}
		"helios":
			return {
				"seed": 3101, "sky_seed": 818,
				"base": Color(0.32, 0.28, 0.22), "dark": Color(0.21, 0.18, 0.13),
				"trim": Color(0.88, 0.72, 0.34), "trim_met": 0.86, "trim_rough": 0.24,
				"rune1": Color("#fef08a"), "rune1_em": Color("#facc15"),
				"rune2": Color("#7dd3fc"), "rune2_em": Color("#38bdf8"),
				"sky_low": Color(0.10, 0.06, 0.02), "sky_mid": Color(0.28, 0.17, 0.06), "sky_neb": Color(0.22, 0.12, 0.03),
				"amb": Color(0.62, 0.52, 0.36), "sun": Color(1.0, 0.94, 0.82), "fill": Color(1.0, 0.82, 0.42),
				"rough": 0.62, "met": 0.22, "segs": 8, "height": 5.6, "taper": 0.72,
			}
		"glaciar":
			return {
				"seed": 5022, "sky_seed": 412,
				"base": Color(0.16, 0.24, 0.32), "dark": Color(0.09, 0.15, 0.22),
				"trim": Color(0.55, 0.78, 0.90), "trim_met": 0.68, "trim_rough": 0.18,
				"rune1": Color("#a5f3fc"), "rune1_em": Color("#22d3ee"),
				"rune2": Color("#e0f2fe"), "rune2_em": Color("#67e8f9"),
				"sky_low": Color(0.02, 0.07, 0.13), "sky_mid": Color(0.06, 0.18, 0.28), "sky_neb": Color(0.04, 0.20, 0.26),
				"amb": Color(0.42, 0.58, 0.72), "sun": Color(0.88, 0.96, 1.0), "fill": Color(0.45, 0.82, 0.95),
				"rough": 0.36, "met": 0.28, "segs": 6, "height": 6.4, "taper": 0.36,
			}
		"null_threshold":
			return {
				"seed": 7711, "sky_seed": 313,
				"base": Color(0.14, 0.11, 0.22), "dark": Color(0.08, 0.06, 0.14),
				"trim": Color(0.46, 0.36, 0.65), "trim_met": 0.72, "trim_rough": 0.34,
				"rune1": Color("#d8b4fe"), "rune1_em": Color("#a855f7"),
				"rune2": Color("#67e8f9"), "rune2_em": Color("#38bdf8"),
				"sky_low": Color(0.03, 0.01, 0.08), "sky_mid": Color(0.12, 0.05, 0.24), "sky_neb": Color(0.18, 0.06, 0.26),
				"amb": Color(0.42, 0.32, 0.62), "sun": Color(0.92, 0.88, 1.0), "fill": Color(0.76, 0.42, 0.98),
				"rough": 0.70, "met": 0.22, "segs": 6, "height": 5.8, "taper": 0.48,
			}
		"cindervault":
			return {
				"seed": 8842, "sky_seed": 222,
				"base": Color(0.16, 0.12, 0.11), "dark": Color(0.09, 0.065, 0.06),
				"trim": Color(0.58, 0.34, 0.18), "trim_met": 0.78, "trim_rough": 0.38,
				"rune1": Color("#fdba74"), "rune1_em": Color("#f97316"),
				"rune2": Color("#7dd3fc"), "rune2_em": Color("#fb923c"),
				"sky_low": Color(0.09, 0.025, 0.015), "sky_mid": Color(0.24, 0.08, 0.03), "sky_neb": Color(0.22, 0.06, 0.02),
				"amb": Color(0.58, 0.34, 0.24), "sun": Color(1.0, 0.86, 0.74), "fill": Color(0.98, 0.46, 0.16),
				"rough": 0.80, "met": 0.18, "segs": 8, "height": 4.2, "taper": 0.90,
			}
		"verdantia":
			return {
				"seed": 9155, "sky_seed": 616,
				"base": Color(0.12, 0.20, 0.16), "dark": Color(0.075, 0.13, 0.10),
				"trim": Color(0.56, 0.50, 0.30), "trim_met": 0.48, "trim_rough": 0.52,
				"rune1": Color("#6ee7b7"), "rune1_em": Color("#10b981"),
				"rune2": Color("#67e8f9"), "rune2_em": Color("#34d399"),
				"sky_low": Color(0.02, 0.08, 0.06), "sky_mid": Color(0.06, 0.20, 0.14), "sky_neb": Color(0.04, 0.18, 0.12),
				"amb": Color(0.36, 0.56, 0.46), "sun": Color(0.92, 1.0, 0.92), "fill": Color(0.28, 0.88, 0.62),
				"rough": 0.82, "met": 0.08, "segs": 7, "height": 5.2, "taper": 0.65,
			}
	return {
		"seed": 2026, "sky_seed": 777,
		"base": Color(0.165, 0.205, 0.295), "dark": Color(0.11, 0.14, 0.21),
		"trim": Color(0.72, 0.54, 0.29), "trim_met": 0.76, "trim_rough": 0.34,
		"rune1": Color("#fbbf24"), "rune1_em": Color("#f59e0b"),
		"rune2": Color("#38bdf8"), "rune2_em": Color("#22d3ee"),
		"sky_low": Color(0.035, 0.045, 0.11), "sky_mid": Color(0.095, 0.085, 0.22), "sky_neb": Color(0.055, 0.03, 0.11),
		"amb": Color(0.36, 0.45, 0.68), "sun": Color(0.95, 0.96, 1.0), "fill": Color(0.95, 0.76, 0.50),
		"rough": 0.76, "met": 0.14, "segs": 6, "height": 4.6, "taper": 0.82,
	}

func _init_sanctuary_materials() -> void:
	var pal := _get_planet_palette()
	var tex_sz := 512
	var img := Image.create(tex_sz, tex_sz, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pal["seed"])
	var tile := 64
	var base_col: Color = pal["base"]

	for ty in range(tex_sz / tile):
		for tx in range(tex_sz / tile):
			var shade := rng.randf_range(-0.028, 0.032)
			var block_col := Color(
				clampf(base_col.r + shade, 0.05, 0.50),
				clampf(base_col.g + shade * 1.05, 0.05, 0.52),
				clampf(base_col.b + shade * 1.15, 0.06, 0.58),
			)
			var offset_x := (tile / 2) if (ty % 2 == 1 and _map_id != "meridian") else 0
			for py in range(tile):
				for px in range(tile):
					var gx := (tx * tile + px + offset_x) % tex_sz
					var gy := ty * tile + py
					var edge := px < 2 or py < 2 or px >= tile - 2 or py >= tile - 2
					var bevel_hi := (px == 2 or py == 2) and not edge
					var rivet := _map_id == "meridian" and ((px == 6 or px == tile - 7) and (py == 6 or py == tile - 7))
					var c := block_col
					if edge:
						c = block_col.darkened(0.45)
					elif rivet:
						c = block_col.lightened(0.26)
					elif bevel_hi:
						c = block_col.lightened(0.14)
					else:
						var grain := rng.randf_range(-0.012, 0.012)
						c = Color(c.r + grain, c.g + grain, c.b + grain)
					img.set_pixel(gx, gy, c)

	img.generate_mipmaps()
	var flagstone_tex := ImageTexture.create_from_image(img)

	var biome_idx := 0
	var vein_int := 0.72
	var pulse_spd := 1.4
	match _map_id:
		"malakor":
			biome_idx = 1; vein_int = 0.95; pulse_spd = 1.6
		"meridian":
			biome_idx = 2; vein_int = 0.65; pulse_spd = 2.1
		"helios":
			biome_idx = 3; vein_int = 0.62; pulse_spd = 1.1
		"glaciar":
			biome_idx = 4; vein_int = 0.92; pulse_spd = 1.3
		"null_threshold":
			biome_idx = 5; vein_int = 1.05; pulse_spd = 1.8
		"cindervault":
			biome_idx = 6; vein_int = 1.25; pulse_spd = 1.9
		"verdantia":
			biome_idx = 7; vein_int = 0.78; pulse_spd = 1.25

	if ResourceLoader.exists("res://scripts/visuals/arena_terrain.gdshader"):
		var sh := load("res://scripts/visuals/arena_terrain.gdshader") as Shader
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("biome_mode", biome_idx)
		sm.set_shader_parameter("base_color", pal["base"])
		sm.set_shader_parameter("dark_color", pal["dark"])
		sm.set_shader_parameter("vein_color", pal["rune1_em"])
		sm.set_shader_parameter("accent_color", pal["rune2_em"])
		sm.set_shader_parameter("roughness_base", float(pal["rough"]))
		sm.set_shader_parameter("metallic_base", float(pal["met"]))
		sm.set_shader_parameter("vein_intensity", vein_int)
		sm.set_shader_parameter("pulse_speed", pulse_spd)
		sm.set_shader_parameter("arena_radius", ArenaMap.ARENA_RADIUS)

		var g_alb_p := "res://assets/textures/terrain/%s_ground_albedo.png" % _map_id
		var g_nrm_p := "res://assets/textures/terrain/%s_ground_normal.png" % _map_id
		var g_rgh_p := "res://assets/textures/terrain/%s_ground_rough.png" % _map_id
		var r_alb_p := "res://assets/textures/terrain/%s_road_albedo.png" % _map_id
		var r_nrm_p := "res://assets/textures/terrain/%s_road_normal.png" % _map_id
		var r_rgh_p := "res://assets/textures/terrain/%s_road_rough.png" % _map_id
		if ResourceLoader.exists(g_alb_p) and ResourceLoader.exists(r_alb_p) and ResourceLoader.exists(g_nrm_p) and ResourceLoader.exists(r_nrm_p):
			sm.set_shader_parameter("use_pbr_textures", true)
			sm.set_shader_parameter("ground_albedo", load(g_alb_p))
			sm.set_shader_parameter("ground_normal", load(g_nrm_p))
			sm.set_shader_parameter("ground_rough", load(g_rgh_p))
			sm.set_shader_parameter("road_albedo", load(r_alb_p))
			sm.set_shader_parameter("road_normal", load(r_nrm_p))
			sm.set_shader_parameter("road_rough", load(r_rgh_p))
			sm.set_shader_parameter("pbr_uv_scale", 0.068)
			_has_pbr_terrain = true
		else:
			sm.set_shader_parameter("use_pbr_textures", false)
		_stone_floor_mat = sm
	else:
		var fb := StandardMaterial3D.new()
		fb.albedo_texture = flagstone_tex
		fb.uv1_scale = Vector3(0.08, 0.08, 0.08)
		fb.uv1_triplanar = true
		fb.roughness = float(pal["rough"])
		fb.metallic = float(pal["met"])
		_stone_floor_mat = fb

	_stone_dark_mat = StandardMaterial3D.new()
	_stone_dark_mat.albedo_texture = flagstone_tex
	_stone_dark_mat.albedo_color = (pal["dark"] as Color).lightened(0.24)
	_stone_dark_mat.uv1_scale = Vector3(0.09, 0.09, 0.09)
	_stone_dark_mat.uv1_triplanar = true
	_stone_dark_mat.roughness = clampf(float(pal["rough"]) - 0.04, 0.25, 0.85)
	_stone_dark_mat.metallic = clampf(float(pal["met"]) + 0.08, 0.1, 0.5)

	_bronze_mat = StandardMaterial3D.new()
	_bronze_mat.albedo_color = pal["trim"]
	_bronze_mat.metallic = float(pal["trim_met"])
	_bronze_mat.roughness = float(pal["trim_rough"])

	_gold_rune_mat = StandardMaterial3D.new()
	_gold_rune_mat.albedo_color = pal["rune1"]
	_gold_rune_mat.emission = pal["rune1_em"]
	_gold_rune_mat.emission_enabled = true
	_gold_rune_mat.emission_energy_multiplier = 2.4

	_cyan_rune_mat = StandardMaterial3D.new()
	_cyan_rune_mat.albedo_color = pal["rune2"]
	_cyan_rune_mat.emission = pal["rune2_em"]
	_cyan_rune_mat.emission_enabled = true
	_cyan_rune_mat.emission_energy_multiplier = 2.6

	if ResourceLoader.exists("res://scripts/visuals/lane_conduit.gdshader"):
		var csh := load("res://scripts/visuals/lane_conduit.gdshader") as Shader
		var cmat := ShaderMaterial.new()
		cmat.shader = csh
		cmat.set_shader_parameter("conduit_color", pal["rune1_em"])
		cmat.set_shader_parameter("core_glow_color", pal["rune2_em"])
		cmat.set_shader_parameter("flow_speed", pulse_spd * 2.6)
		cmat.set_shader_parameter("intensity", 1.45)
		_conduit_mat = cmat
	else:
		_conduit_mat = _gold_rune_mat

func _setup_lighting_and_sky() -> void:
	var pal := _get_planet_palette()
	var sky_mat := PanoramaSkyMaterial.new()
	var sky_path := "res://assets/textures/terrain/%s_sky.png" % _map_id
	if ResourceLoader.exists(sky_path):
		var sky_tex := load(sky_path) as Texture2D
		if sky_tex != null:
			sky_mat.panorama = sky_tex
	if sky_mat.panorama == null:
		var sky_w := 512
		var sky_h := 256
		var sky_img := Image.create(sky_w, sky_h, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(pal["sky_seed"])
		var c_low: Color = pal["sky_low"]
		var c_mid: Color = pal["sky_mid"]
		var c_neb: Color = pal["sky_neb"]

		for y in range(sky_h):
			var v := float(y) / float(sky_h)
			var bg := c_low.lerp(c_mid, sin(v * PI))
			for x in range(sky_w):
				var nebula := sin(float(x) * 0.045 + sin(float(y) * 0.06) * 2.0) * 0.5 + 0.5
				var col := bg + c_neb * (nebula * 0.55)
				sky_img.set_pixel(x, y, col)
		for _s in range(420):
			var sx := rng.randi() % sky_w
			var sy := rng.randi() % sky_h
			var br := rng.randf_range(0.55, 1.0)
			sky_img.set_pixel(sx, sy, Color(br * 0.9, br * 0.9, br))
		sky_mat.panorama = ImageTexture.create_from_image(sky_img)

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = pal["amb"]
	env.ambient_light_sky_contribution = 0.74
	env.ambient_light_energy = 0.68 if _map_id == "vaelora" else 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ssao_enabled = true
	env.ssao_radius = 2.0 if _map_id == "vaelora" else 1.65
	env.ssao_intensity = 2.15 if _map_id == "vaelora" else 1.85
	env.ssao_power = 1.50
	env.ssao_detail = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08 if _map_id == "vaelora" else 1.06
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_hdr_threshold = 1.24 if _map_id == "vaelora" else 1.15
	env.glow_intensity = 0.24 if _map_id == "vaelora" else 0.30
	env.glow_bloom = 0.06 if _map_id == "vaelora" else 0.08
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = (pal["sky_mid"] as Color).lerp(pal["rune1_em"] as Color, 0.14)
	env.fog_light_energy = 0.74
	env.fog_density = 0.0014 if _map_id == "vaelora" else 0.0018
	env.fog_aerial_perspective = 0.38

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.89) if _map_id == "vaelora" else (pal["sun"] as Color)
	sun.light_energy = 1.62 if _map_id == "vaelora" else (1.48 if _has_pbr_terrain else 1.56)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 1.35
	sun.shadow_blur = 1.25
	sun.directional_shadow_max_distance = 360.0
	sun.rotation_degrees = Vector3(-44.0, 34.0, 0.0) if _map_id == "vaelora" else Vector3(-42.0, 36.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.54, 0.72, 1.0) if _map_id == "vaelora" else (pal["fill"] as Color)
	fill.light_energy = 0.42 if _map_id == "vaelora" else 0.45
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-30.0, -142.0, 0.0)
	add_child(fill)

	_citadel_light = OmniLight3D.new()
	_citadel_light.position = Vector3(0.0, 18.0, 0.0)
	_citadel_light.light_color = pal["rune1_em"]
	_citadel_light.light_energy = 1.15
	_citadel_light.omni_range = 52.0
	_citadel_light.omni_attenuation = 1.1
	add_child(_citadel_light)

func _build_sculpted_terrain_mesh(outer_r: float) -> ArrayMesh:
	var segs := 192
	var radii: Array[float] = [
		0.0, 9.0, 17.0, 21.5, 24.5, 27.5, 31.0, 34.5,
		36.0, 37.5, 42.0, 46.0, 50.0, 52.8, 54.2, 56.0, 64.0,
		74.0, 86.0, 96.0, 105.0, 108.5, 118.0, 124.0, 134.0, 141.0, 146.5, 150.5, 154.0,
		168.0, 190.0, 222.0, 260.0, outer_r,
	]
	if _is_cosmic_world():
		radii = [
			0.0, 9.0, 17.0, 21.5, 24.5, 27.5, 31.0, 34.5,
			36.0, 37.5, 42.0, 46.0, 50.0, 52.8, 54.2, 56.0, 64.0,
			74.0, 86.0, 96.0, 105.0, 108.5, 118.0, 124.0, 134.0, 141.0, 146.5, 150.5, 154.0,
			162.0, outer_r,
		]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_verts: Array = []
	for r_val in radii:
		var ring: Array[Vector3] = []
		if r_val <= 0.001:
			for s in range(segs + 1):
				ring.append(Vector3.ZERO)
		else:
			for s in range(segs + 1):
				var a := float(s) / float(segs) * TAU
				var p2 := Vector2(cos(a) * r_val, sin(a) * r_val)
				var y := _terrain_height(p2)
				ring.append(Vector3(p2.x, y, p2.y))
		ring_verts.append(ring)

	for ri in range(radii.size() - 1):
		var r0: Array[Vector3] = ring_verts[ri]
		var r1: Array[Vector3] = ring_verts[ri + 1]
		for s in range(segs):
			var v00 := r0[s]
			var v01 := r0[s + 1]
			var v10 := r1[s]
			var v11 := r1[s + 1]

			if ri == 0:
				st.set_uv(Vector2(v00.x, v00.z) * 0.068)
				st.add_vertex(v00)
				st.set_uv(Vector2(v10.x, v10.z) * 0.068)
				st.add_vertex(v10)
				st.set_uv(Vector2(v11.x, v11.z) * 0.068)
				st.add_vertex(v11)
			else:
				st.set_uv(Vector2(v00.x, v00.z) * 0.068)
				st.add_vertex(v00)
				st.set_uv(Vector2(v10.x, v10.z) * 0.068)
				st.add_vertex(v10)
				st.set_uv(Vector2(v11.x, v11.z) * 0.068)
				st.add_vertex(v11)

				st.set_uv(Vector2(v00.x, v00.z) * 0.068)
				st.add_vertex(v00)
				st.set_uv(Vector2(v11.x, v11.z) * 0.068)
				st.add_vertex(v11)
				st.set_uv(Vector2(v01.x, v01.z) * 0.068)
				st.add_vertex(v01)

	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _build_island_and_parapet(_sim: GolemSim) -> void:
	var outer_r := 172.0 if _is_cosmic_world() else 320.0
	var ground_inst := MeshInstance3D.new()
	ground_inst.mesh = _build_sculpted_terrain_mesh(outer_r)
	ground_inst.material_override = _stone_floor_mat
	add_child(ground_inst)

	if _is_cosmic_world():
		# Tapered floating astral rock underside
		var under_mesh := CylinderMesh.new()
		under_mesh.top_radius = ArenaMap.ARENA_RADIUS * 0.94
		under_mesh.bottom_radius = ArenaMap.ARENA_RADIUS * 0.42
		under_mesh.height = 28.0
		under_mesh.radial_segments = 24
		var under := MeshInstance3D.new()
		under.mesh = under_mesh
		under.material_override = _stone_dark_mat
		under.position = Vector3(0.0, -20.0, 0.0)
		add_child(under)

		if _map_id != "vaelora":
			var rim_mesh := TorusMesh.new()
			rim_mesh.inner_radius = ArenaMap.ARENA_RADIUS - 2.0
			rim_mesh.outer_radius = ArenaMap.ARENA_RADIUS + 0.8
			rim_mesh.rings = 48
			rim_mesh.ring_segments = 10
			var rim := MeshInstance3D.new()
			rim.mesh = rim_mesh
			rim.material_override = _bronze_mat
			rim.scale = Vector3(1.0, 0.36, 1.0)
			rim.position = Vector3(0.0, 0.24, 0.0)
			add_child(rim)

			var buttress_mesh := BoxMesh.new()
			buttress_mesh.size = Vector3(3.6, 12.0, 2.8)
			var slit_mesh := BoxMesh.new()
			slit_mesh.size = Vector3(0.55, 7.2, 3.0)
			for i in range(24):
				var a := float(i) * (TAU / 24.0)
				var pos := Vector2(cos(a), sin(a)) * (ArenaMap.ARENA_RADIUS - 0.8)
				var bt := MeshInstance3D.new()
				bt.mesh = buttress_mesh
				bt.material_override = _bronze_mat
				bt.position = Vector3(pos.x, -4.6, pos.y)
				bt.rotation.y = atan2(pos.x, pos.y)
				add_child(bt)

				var sl := MeshInstance3D.new()
				sl.mesh = slit_mesh
				sl.material_override = _gold_rune_mat
				sl.position = Vector3(pos.x, -5.0, pos.y)
				sl.rotation.y = atan2(pos.x, pos.y)
				add_child(sl)

	# Surround rim with Tripo Pro sculpted cliff outcrops on non-Vaelora biomes (Vaelora uses its dedicated arch cliff ring)
	var cliff_path := "res://assets/models/env_%s_cliff.glb" % _map_id
	if _map_id != "vaelora" and ResourceLoader.exists(cliff_path):
		var cliff_scn := load(cliff_path) as PackedScene
		if cliff_scn != null:
			var crng := RandomNumberGenerator.new()
			crng.seed = int(_get_planet_palette()["seed"]) + 707
			var cnt := 24
			for i in range(cnt):
				var a := float(i) * (TAU / float(cnt)) + 0.14
				var rad := crng.randf_range(150.0, 158.0) if _is_cosmic_world() else crng.randf_range(149.0, 164.0)
				var p2 := Vector2(cos(a), sin(a)) * rad
				var cl := cliff_scn.instantiate() as Node3D
				if cl != null:
					var base_y := -8.0 if _is_cosmic_world() else (_terrain_height(p2) - 1.5)
					cl.position = Vector3(p2.x, base_y, p2.y)
					cl.rotation.y = atan2(-p2.x, -p2.y) + crng.randf_range(-0.45, 0.45)
					var sc := crng.randf_range(1.45, 2.05)
					cl.scale = Vector3(sc, sc * crng.randf_range(0.95, 1.25), sc)
					add_child(cl)

func _build_center_citadel() -> void:
	var cy := 2.10
	# Flush carved bronze compass inlay & rune seal resting directly on the +2.10m sculpted 2K PBR terrace
	# (exact height match to ArenaMap.get_terrain_height so unit feet & victory lair sit 100% flush with zero clipping!)
	var outer_inlay := TorusMesh.new()
	outer_inlay.inner_radius = 8.28
	outer_inlay.outer_radius = 8.68
	outer_inlay.rings = 44
	outer_inlay.ring_segments = 6
	var oi_mi := MeshInstance3D.new()
	oi_mi.mesh = outer_inlay
	oi_mi.material_override = _bronze_mat
	oi_mi.scale = Vector3(1.0, 0.07, 1.0)
	oi_mi.position = Vector3(0.0, cy + 0.035, 0.0)
	oi_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(oi_mi)

	var tick_m := BoxMesh.new()
	tick_m.size = Vector3(0.32, 0.035, 2.55)
	for i in range(8):
		var a := float(i) * (TAU / 8.0)
		var tk := MeshInstance3D.new()
		tk.mesh = tick_m
		tk.material_override = _bronze_mat
		tk.position = Vector3(cos(a) * 6.95, cy + 0.04, sin(a) * 6.95)
		tk.rotation.y = atan2(cos(a), sin(a))
		tk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tk)

	# Flush inner rune seal ring that shifts cleanly to the controlling commander's color
	var seal_m := TorusMesh.new()
	seal_m.inner_radius = 5.30
	seal_m.outer_radius = 5.62
	seal_m.rings = 40
	seal_m.ring_segments = 6
	_center_seal_mat = StandardMaterial3D.new()
	_center_seal_mat.albedo_color = Color("#9a7842")
	_center_seal_mat.metallic = 0.62
	_center_seal_mat.roughness = 0.36
	_center_seal_mat.emission_enabled = true
	_center_seal_mat.emission = Color("#facc15")
	_center_seal_mat.emission_energy_multiplier = 0.12
	_center_seal_ring = MeshInstance3D.new()
	_center_seal_ring.mesh = seal_m
	_center_seal_ring.material_override = _center_seal_mat
	_center_seal_ring.scale = Vector3(1.0, 0.08, 1.0)
	_center_seal_ring.position = Vector3(0.0, cy + 0.045, 0.0)
	_center_seal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_center_seal_ring)

	_center_crystal = null
	_center_crystal_mat = null
	_center_outer_halo = null

	# Dynamic Center Citadel Capture Ring (subtle brushed bronze curb while neutral; soft trim glow when captured)
	var cring_mesh := TorusMesh.new()
	cring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 1.82
	cring_mesh.outer_radius = ArenaMap.CENTER_RADIUS - 1.48
	cring_mesh.rings = 48
	cring_mesh.ring_segments = 10
	_center_ring_mat = StandardMaterial3D.new()
	_center_ring_mat.albedo_color = Color("#8f6f3b")
	_center_ring_mat.metallic = 0.68
	_center_ring_mat.roughness = 0.38
	_center_ring_mat.emission_enabled = true
	_center_ring_mat.emission = Color("#facc15")
	_center_ring_mat.emission_energy_multiplier = 0.0
	_center_ring = MeshInstance3D.new()
	_center_ring.mesh = cring_mesh
	_center_ring.material_override = _center_ring_mat
	_center_ring.scale = Vector3(1.0, 0.22, 1.0)
	_center_ring.position = Vector3(0.0, cy + 0.04, 0.0)
	add_child(_center_ring)

	# Capture progress inner pulse ring
	var pring_mesh := TorusMesh.new()
	pring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 2.0
	pring_mesh.outer_radius = ArenaMap.CENTER_RADIUS - 1.4
	pring_mesh.rings = 40
	pring_mesh.ring_segments = 8
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color.WHITE
	pmat.emission_enabled = true
	pmat.emission = Color(0.55, 0.92, 1.0)
	pmat.emission_energy_multiplier = 1.8
	_center_prog_ring = MeshInstance3D.new()
	_center_prog_ring.mesh = pring_mesh
	_center_prog_ring.material_override = pmat
	_center_prog_ring.position = Vector3(0.0, cy + 0.09, 0.0)
	_center_prog_ring.visible = false
	add_child(_center_prog_ring)

func _build_lanes_and_bases(sim: GolemSim) -> void:
	var lane_len := ArenaMap.BASE_RING_RADIUS - ArenaMap.CENTER_RADIUS - 14.0
	var lane_slab := BoxMesh.new()
	lane_slab.size = Vector3(11.0, 0.16, lane_len)
	var border_bar := BoxMesh.new()
	border_bar.size = Vector3(0.55, 0.24, lane_len)
	var rune_strip := BoxMesh.new()
	rune_strip.size = Vector3(0.55, 0.18, lane_len)

	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 15.8
	pad_mesh.bottom_radius = 16.8
	pad_mesh.height = 0.38
	pad_mesh.radial_segments = 8

	var pad_bronze := TorusMesh.new()
	pad_bronze.inner_radius = 15.2
	pad_bronze.outer_radius = 15.8
	pad_bronze.rings = 24
	pad_bronze.ring_segments = 8

	var brazier_path := "res://assets/models/env_%s_brazier.glb" % _map_id
	var brazier_scn: PackedScene = load(brazier_path) as PackedScene if ResourceLoader.exists(brazier_path) else null
	var pal := _get_planet_palette()

	for b in sim.map.bases:
		var dir: Vector2 = b["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var yaw := atan2(dir.x, dir.y)
		var mid := dir * (ArenaMap.CENTER_RADIUS + lane_len * 0.5)

		if not _has_pbr_terrain:
			var lane := MeshInstance3D.new()
			lane.mesh = lane_slab
			lane.material_override = _stone_dark_mat
			lane.position = Vector3(mid.x, 0.08, mid.y)
			lane.rotation.y = yaw
			add_child(lane)

			for side: float in [-1.0, 1.0]:
				var curb := MeshInstance3D.new()
				curb.mesh = border_bar
				curb.material_override = _bronze_mat
				var cpos: Vector2 = mid + perp * (5.6 * side)
				curb.position = Vector3(cpos.x, 0.12, cpos.y)
				curb.rotation.y = yaw
				add_child(curb)

			var rune := MeshInstance3D.new()
			rune.mesh = rune_strip
			rune.material_override = _conduit_mat
			rune.position = Vector3(mid.x, 0.11, mid.y)
			rune.rotation.y = yaw
			add_child(rune)

		var cp: Vector2 = b["core_pos"]
		var by := _terrain_height(cp)
		if not _has_pbr_terrain:
			var pad := MeshInstance3D.new()
			pad.mesh = pad_mesh
			pad.material_override = _stone_dark_mat
			pad.position = Vector3(cp.x, by + 0.19, cp.y)
			add_child(pad)

		# Subtle carved stone/bronze inlay rim (zero harsh neon base torus rings!)
		if _map_id != "vaelora":
			var pb := MeshInstance3D.new()
			pb.mesh = pad_bronze
			pb.material_override = _bronze_mat
			pb.scale = Vector3(1.0, 0.18, 1.0)
			pb.position = Vector3(cp.x, by + (0.04 if _has_pbr_terrain else 0.38), cp.y)
			add_child(pb)

		# Sculpted Base Entrance Braziers + warm gate point light grounded on ramp
		if brazier_scn != null:
			var gate_center := dir * 105.0
			for side: float in [-1.0, 1.0]:
				var bp := gate_center + perp * (8.2 * side)
				var brz := brazier_scn.instantiate() as Node3D
				if brz != null:
					brz.position = Vector3(bp.x, _terrain_height(bp), bp.y)
					brz.rotation.y = yaw
					brz.scale = Vector3(1.30, 1.30, 1.30)
					add_child(brz)
			var gate_light := OmniLight3D.new()
			gate_light.position = Vector3(gate_center.x, _terrain_height(gate_center) + 5.2, gate_center.y)
			gate_light.light_color = pal["rune1_em"]
			gate_light.light_energy = 1.35
			gate_light.omni_range = 24.0
			gate_light.omni_attenuation = 1.2
			add_child(gate_light)

		# Forward Outpost Relay carved stone curb ring (lets road mosaic show cleanly inside)
		var op: Vector2 = b["outpost_pos"]
		var oy := _terrain_height(op)
		var o_plinth := TorusMesh.new()
		o_plinth.inner_radius = 2.8
		o_plinth.outer_radius = 3.3
		o_plinth.rings = 16
		o_plinth.ring_segments = 6
		var omesh := MeshInstance3D.new()
		omesh.mesh = o_plinth
		omesh.material_override = _bronze_mat
		omesh.scale = Vector3(1.0, 0.22, 1.0)
		omesh.position = Vector3(op.x, oy + 0.04, op.y)
		add_child(omesh)

func _build_moat_liquid_ring() -> void:
	if not ResourceLoader.exists("res://scripts/visuals/moat_surface.gdshader"):
		return
	var pal := _get_planet_palette()
	var biome_idx := 0
	match _map_id:
		"malakor": biome_idx = 1
		"meridian": biome_idx = 2
		"helios": biome_idx = 3
		"glaciar": biome_idx = 4
		"null_threshold": biome_idx = 5
		"cindervault": biome_idx = 6
		"verdantia": biome_idx = 7

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 144
	var r_in := 34.8
	var r_out := 55.2
	for s in range(segs):
		var a0 := float(s) / float(segs) * TAU
		var a1 := float(s + 1) / float(segs) * TAU
		var p00 := Vector3(cos(a0) * r_in, -2.85, sin(a0) * r_in)
		var p01 := Vector3(cos(a1) * r_in, -2.85, sin(a1) * r_in)
		var p10 := Vector3(cos(a0) * r_out, -2.85, sin(a0) * r_out)
		var p11 := Vector3(cos(a1) * r_out, -2.85, sin(a1) * r_out)
		st.set_normal(Vector3.UP); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.add_vertex(p10)
		st.set_normal(Vector3.UP); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.add_vertex(p01)

	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/visuals/moat_surface.gdshader") as Shader
	sm.set_shader_parameter("biome_mode", biome_idx)
	sm.set_shader_parameter("deep_color", (pal["sky_low"] as Color).darkened(0.25))
	sm.set_shader_parameter("glow_color", pal["rune2_em"])
	sm.set_shader_parameter("accent_color", pal["rune1_em"])

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_moat_bridges_and_landmarks(sim: GolemSim) -> void:
	_build_moat_liquid_ring()
	var arch_path := "res://assets/models/landmark_%s_arch.glb" % _map_id
	var arch_scn: PackedScene = load(arch_path) as PackedScene if ResourceLoader.exists(arch_path) else null
	var arch_scale := 1.0
	var arch_yaw_off := 0.0
	if arch_scn != null:
		var probe := arch_scn.instantiate() as Node3D
		if probe != null:
			var min_v := Vector3(1e9, 1e9, 1e9)
			var max_v := Vector3(-1e9, -1e9, -1e9)
			for ch in probe.find_children("*", "MeshInstance3D", true, false):
				var mi := ch as MeshInstance3D
				if mi != null and mi.mesh != null:
					var ab := mi.mesh.get_aabb()
					min_v = min_v.min(ab.position)
					max_v = max_v.max(ab.position + ab.size)
			var sz := max_v - min_v
			var span_xz := maxf(sz.x, sz.z)
			if sz.z > sz.x * 1.05:
				arch_yaw_off = PI * 0.5
			if span_xz > 0.2:
				arch_scale = clampf(17.2 / span_xz, 2.2, 20.0)
			probe.free()

	var bridge_deck_m := BoxMesh.new()
	bridge_deck_m.size = Vector3(19.6, 0.72, 19.8)
	var bridge_pier_m := BoxMesh.new()
	bridge_pier_m.size = Vector3(2.4, 5.2, 3.0)
	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.95, 1.05, 18.6)
	var deck_trim := BoxMesh.new()
	deck_trim.size = Vector3(0.36, 1.16, 18.2)
	var curb_cap := CylinderMesh.new()
	curb_cap.top_radius = 0.95
	curb_cap.bottom_radius = 1.15
	curb_cap.height = 1.85
	curb_cap.radial_segments = 8

	for b in sim.map.bases:
		var dir: Vector2 = b["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var yaw := atan2(dir.x, dir.y)
		var b_center := dir * 45.0

		# Solid 3D stone bridge under-apron & structural piers (terrain road mosaic stays cleanly visible on top!)
		var deck := MeshInstance3D.new()
		deck.mesh = bridge_deck_m
		deck.material_override = _stone_dark_mat
		deck.position = Vector3(b_center.x, -0.32, b_center.y)
		deck.rotation.y = yaw
		add_child(deck)

		for p_off: float in [-6.5, 0.0, 6.5]:
			for s_pier: float in [-1.0, 1.0]:
				var pp2 := b_center + dir * p_off + perp * (8.2 * s_pier)
				var pier := MeshInstance3D.new()
				pier.mesh = bridge_pier_m
				pier.material_override = _stone_dark_mat
				pier.position = Vector3(pp2.x, -2.45, pp2.y)
				pier.rotation.y = yaw
				add_child(pier)

		# Raised bridge railings (Vaelora replaces BoxMesh rails with sculpted arch_vaelora_bridge_parapet.glb!)
		if _map_id != "vaelora":
			for side: float in [-1.0, 1.0]:
				var rp := b_center + perp * (9.6 * side)
				var rail := MeshInstance3D.new()
				rail.mesh = rail_m
				rail.material_override = _bronze_mat
				rail.position = Vector3(rp.x, 0.78, rp.y)
				rail.rotation.y = yaw
				add_child(rail)

				var gstrip := MeshInstance3D.new()
				gstrip.mesh = deck_trim
				gstrip.material_override = _gold_rune_mat
				gstrip.position = Vector3(rp.x, 0.84, rp.y)
				gstrip.rotation.y = yaw
				add_child(gstrip)

				for end_s: float in [-1.0, 1.0]:
					var post := MeshInstance3D.new()
					post.mesh = curb_cap
					post.material_override = _bronze_mat
					var ep := rp + dir * (9.0 * end_s)
					post.position = Vector3(ep.x, 1.18, ep.y)
					add_child(post)

		# Monumental Tripo Biome Gateway Arch framing every outer bridge entrance!
		var arch_p := dir * 56.5
		var arch_y := _terrain_height(arch_p)
		if arch_scn != null:
			var ainst := arch_scn.instantiate() as Node3D
			if ainst != null:
				ainst.position = Vector3(arch_p.x, arch_y, arch_p.y)
				ainst.rotation.y = yaw + arch_yaw_off
				var a_sc := clampf(arch_scale * 0.92, 1.8, 18.0)
				ainst.scale = Vector3(a_sc, a_sc, a_sc)
				add_child(ainst)
		else:
			var col_m := BoxMesh.new()
			col_m.size = Vector3(1.8, 9.6, 2.2)
			for side: float in [-1.0, 1.0]:
				var cp2 := arch_p + perp * (9.2 * side)
				var col := MeshInstance3D.new()
				col.mesh = col_m
				col.material_override = _bronze_mat
				col.position = Vector3(cp2.x, arch_y + 4.8, cp2.y)
				col.rotation.y = yaw
				add_child(col)
			var lintel_m := BoxMesh.new()
			lintel_m.size = Vector3(20.0, 1.6, 2.5)
			var lin := MeshInstance3D.new()
			lin.mesh = lintel_m
			lin.material_override = _gold_rune_mat
			lin.position = Vector3(arch_p.x, arch_y + 9.8, arch_p.y)
			lin.rotation.y = yaw
			add_child(lin)

	# Wilds Glade & Elite Alcove Perimeter Braziers + Warm Camp Lighting (zero flat neon glade torus rings!)
	var brazier_p := "res://assets/models/env_%s_brazier.glb" % _map_id
	var br_scn: PackedScene = load(brazier_p) as PackedScene if ResourceLoader.exists(brazier_p) else null
	var pal_gl := _get_planet_palette()

	for site in sim.map.creep_sites:
		var sp: Vector2 = site["pos"]
		var sy := _terrain_height(sp)
		var is_el := str(site["tier"]) == "elite"
		if br_scn != null:
			var ang: float = float(site["angle"])
			var perp := Vector2(-sin(ang), cos(ang))
			for side: float in [-1.0, 1.0]:
				var bp := sp + perp * 9.5 * side
				var bri := br_scn.instantiate() as Node3D
				if bri != null:
					bri.position = Vector3(bp.x, _terrain_height(bp), bp.y)
					bri.scale = Vector3(1.18, 1.18, 1.18)
					add_child(bri)
		var camp_l := OmniLight3D.new()
		camp_l.position = Vector3(sp.x, sy + 4.5, sp.y)
		camp_l.light_color = Color("#d8b4fe") if is_el else (pal_gl["rune1_em"] as Color)
		camp_l.light_energy = 1.15 if is_el else 0.85
		camp_l.omni_range = 18.0
		add_child(camp_l)

func _build_reactive_critters(sim: GolemSim) -> void:
	var cpath := "res://assets/models/critter_%s.glb" % _map_id
	if ResourceLoader.exists(cpath):
		_critter_scn = load(cpath) as PackedScene
	if _critter_scn != null:
		var probe := _critter_scn.instantiate() as Node3D
		if probe != null:
			var min_v := Vector3(1e9, 1e9, 1e9)
			var max_v := Vector3(-1e9, -1e9, -1e9)
			for ch in probe.find_children("*", "MeshInstance3D", true, false):
				var mi := ch as MeshInstance3D
				if mi != null and mi.mesh != null:
					var ab := mi.mesh.get_aabb()
					min_v = min_v.min(ab.position)
					max_v = max_v.max(ab.position + ab.size)
			var sz := max_v - min_v
			var dim := maxf(sz.x, maxf(sz.y, sz.z))
			if dim > 0.05:
				_critter_norm_sc = clampf(1.35 / dim, 0.25, 4.5)
			probe.free()

	var crng := RandomNumberGenerator.new()
	crng.seed = int(_get_planet_palette()["seed"]) + 313
	var pal := _get_planet_palette()
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = pal["rune2"]
	c_mat.emission_enabled = true
	c_mat.emission = pal["rune2_em"]
	c_mat.emission_energy_multiplier = 1.65

	for i in range(16):
		var home: Vector2
		if i < sim.map.bases.size():
			var ma := float(sim.map.bases[i]["angle"]) + PI * 0.125
			home = Vector2(cos(ma), sin(ma)) * crng.randf_range(92.0, 112.0)
		else:
			var ma := float(sim.map.bases[i % 8]["angle"]) + PI * 0.125 + crng.randf_range(-0.14, 0.14)
			home = Vector2(cos(ma), sin(ma)) * crng.randf_range(62.0, 82.0)

		var root := Node3D.new()
		var body := Node3D.new()
		root.add_child(body)
		root.position = Vector3(home.x, _terrain_height(home) + 0.10, home.y)

		if _critter_scn != null:
			var inst := _critter_scn.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3(_critter_norm_sc, _critter_norm_sc, _critter_norm_sc)
				for ch in inst.find_children("*", "MeshInstance3D", true, false):
					(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				body.add_child(inst)
		else:
			var sm := SphereMesh.new()
			sm.radius = 0.42
			sm.height = 0.65
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = c_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position.y = 0.35
			body.add_child(mi)

		add_child(root)
		_critters.append({
			"root": root,
			"body": body,
			"home": home,
			"pos": home,
			"target": home + Vector2(crng.randf_range(-6.0, 6.0), crng.randf_range(-6.0, 6.0)),
			"yaw": crng.randf_range(0.0, TAU),
			"phase": crng.randf_range(0.0, TAU),
			"flee": 0.0,
			"clicks": 0,
			"popped": false,
			"respawn": 0.0,
		})

func try_click_critter(world_pos: Vector2) -> Dictionary:
	for c in _critters:
		if bool(c["popped"]):
			continue
		if (c["pos"] as Vector2).distance_to(world_pos) <= 2.8:
			c["clicks"] = int(c["clicks"]) + 1
			c["flee"] = 1.6
			var away := (c["pos"] as Vector2) - world_pos
			var dir := away.normalized() if away.length_squared() > 0.01 else Vector2(1.0, 0.0)
			c["target"] = (c["pos"] as Vector2) + dir * 10.0
			if int(c["clicks"]) >= 5:
				c["popped"] = true
				c["clicks"] = 0
				c["respawn"] = 20.0
				(c["root"] as Node3D).visible = false
				return {"popped": true, "pos": c["pos"]}
			return {"popped": false, "pos": c["pos"]}
	return {}

func _build_obstacles(sim: GolemSim) -> void:
	var pal := _get_planet_palette()
	var segs := int(pal["segs"])
	var ph := float(pal["height"])
	var ptaper := float(pal["taper"])
	var base_m := CylinderMesh.new()
	base_m.top_radius = ArenaMap.PILLAR_RADIUS * 1.06
	base_m.bottom_radius = ArenaMap.PILLAR_RADIUS * 1.15
	base_m.height = 1.2 if _map_id == "meridian" else 1.1
	base_m.radial_segments = segs

	var shaft_m := CylinderMesh.new()
	shaft_m.top_radius = ArenaMap.PILLAR_RADIUS * ptaper
	shaft_m.bottom_radius = ArenaMap.PILLAR_RADIUS * 0.96
	shaft_m.height = ph
	shaft_m.radial_segments = segs

	var glow_collar := CylinderMesh.new()
	glow_collar.top_radius = ArenaMap.PILLAR_RADIUS * (0.65 if ptaper < 0.5 else 0.92)
	glow_collar.bottom_radius = ArenaMap.PILLAR_RADIUS * (0.65 if ptaper < 0.5 else 0.92)
	glow_collar.height = 0.45
	glow_collar.radial_segments = segs

	var crown_m := CylinderMesh.new()
	crown_m.top_radius = ArenaMap.PILLAR_RADIUS * (0.05 if ptaper < 0.5 else 0.82)
	crown_m.bottom_radius = ArenaMap.PILLAR_RADIUS * (0.45 if ptaper < 0.5 else 0.95)
	crown_m.height = 2.1 if ptaper < 0.5 else 0.85
	crown_m.radial_segments = segs

	var p_rng := RandomNumberGenerator.new()
	p_rng.seed = int(pal["seed"]) + 111
	var obs_cache: Dictionary = {}
	var prop_scales: Dictionary = {}

	for obs in sim.map.obstacles:
		var p: Vector2 = obs["pos"]
		var gy := _terrain_height(p)
		var rad: float = float(obs.get("radius", ArenaMap.PILLAR_RADIUS))
		var yaw: float = float(obs.get("yaw", p_rng.randf_range(0.0, TAU)))
		var okind: String = str(obs.get("kind", "pillar"))
		var def_key := "pillar_%s" % _map_id
		if okind == "choke_wall" or okind == "choke":
			def_key = "arch_vaelora_wall_seg" if _map_id == "vaelora" else "env_%s_choke" % _map_id
		elif okind == "jungle_ridge":
			if _map_id == "vaelora":
				def_key = "arch_vaelora_cliff_crag"
			else:
				def_key = "prop_%s_ruin_wall" % _map_id if ResourceLoader.exists("res://assets/models/prop_%s_ruin_wall.glb" % _map_id) else "env_%s_choke" % _map_id
		elif okind == "lane_buttress":
			if _map_id == "vaelora":
				def_key = "env_vaelora_choke"
			else:
				def_key = "prop_%s_colonnade" % _map_id if ResourceLoader.exists("res://assets/models/prop_%s_colonnade.glb" % _map_id) else "env_%s_cliff" % _map_id
		var mkey: String = str(obs.get("model_key", def_key))

		if not obs_cache.has(mkey):
			var mp := "res://assets/models/%s.glb" % mkey
			var loaded := load(mp) as PackedScene if ResourceLoader.exists(mp) else null
			obs_cache[mkey] = loaded
			if loaded != null:
				prop_scales[mkey] = _probe_prop_aabb(loaded)

		var scn: PackedScene = obs_cache.get(mkey, null)
		if scn != null:
			var oinst := scn.instantiate() as Node3D
			if oinst != null:
				var pinfo: Dictionary = prop_scales.get(mkey, {"size": Vector3(2.0, 2.0, 2.0), "min_y": 0.0})
				var raw_span: Vector3 = pinfo["size"]
				var raw_min_y: float = float(pinfo["min_y"])
				var yaw_fix := 0.0
				if okind == "jungle_ridge" or okind == "choke_wall" or okind == "choke":
					if raw_span.z > raw_span.x * 1.08:
						yaw_fix = PI * 0.5
				elif okind == "lane_buttress" and _map_id == "vaelora":
					# Align the 4-column sanctuary colonnade parallel to the radial avenue
					yaw_fix = (PI * 0.5) if raw_span.x > raw_span.z * 1.08 else 0.0
				oinst.rotation.y = yaw + yaw_fix
				var xz_span := maxf(0.4, maxf(raw_span.x, raw_span.z))
				var sy := 1.0
				if okind == "jungle_ridge":
					var jsc := clampf((rad * (1.65 if _map_id == "vaelora" else 2.15)) / xz_span, 1.2, 14.0)
					oinst.scale = Vector3(jsc, jsc, jsc)
					sy = jsc
				elif okind == "lane_buttress":
					var lsc := clampf((rad * (2.65 if _map_id == "vaelora" else 1.95)) / xz_span, 1.0, 12.0)
					oinst.scale = Vector3(lsc, lsc, lsc)
					sy = lsc
				elif okind == "choke_wall" or okind == "choke":
					if _map_id == "vaelora":
						var csc := clampf((rad * 2.4) / xz_span, 1.5, 14.0)
						oinst.scale = Vector3(csc, csc, csc)
						sy = csc
					else:
						oinst.scale = Vector3(1.45, 1.35, 1.25)
						sy = 1.35
				else:
					var s := rad / 3.4
					oinst.scale = Vector3(s, s, s)
					sy = s
				oinst.position = Vector3(p.x, gy - raw_min_y * sy - 0.14, p.y)
				if _map_id == "vaelora" and okind == "jungle_ridge":
					_tint_arch_instance(oinst, Color(0.92, 0.95, 1.0), 0.88, true)
					_place_ground_ao_decal(p, rad * 1.45, 0.54)
				add_child(oinst)
				continue

		# Fallback procedural obstacle when custom .glb is not yet authored
		if okind == "choke" or okind == "jungle_ridge":
			var cw := BoxMesh.new()
			cw.size = Vector3(rad * 1.85, 3.8, rad * 0.95)
			var cm := MeshInstance3D.new()
			cm.mesh = cw
			cm.material_override = _stone_dark_mat
			cm.position = Vector3(p.x, gy + 1.9, p.y)
			cm.rotation.y = yaw
			add_child(cm)

			var ctrim := BoxMesh.new()
			ctrim.size = Vector3(rad * 1.92, 0.35, rad * 1.02)
			var ctm := MeshInstance3D.new()
			ctm.mesh = ctrim
			ctm.material_override = _bronze_mat
			ctm.position = Vector3(p.x, gy + 3.85, p.y)
			ctm.rotation.y = yaw
			add_child(ctm)
			continue

		var bs := MeshInstance3D.new()
		bs.mesh = base_m
		bs.material_override = _bronze_mat
		bs.position = Vector3(p.x, gy + 0.55, p.y)
		add_child(bs)

		var sh := MeshInstance3D.new()
		sh.mesh = shaft_m
		sh.material_override = _stone_dark_mat
		sh.position = Vector3(p.x, gy + 1.0 + shaft_m.height * 0.5, p.y)
		add_child(sh)

		var gl := MeshInstance3D.new()
		gl.mesh = glow_collar
		gl.material_override = _cyan_rune_mat
		gl.position = Vector3(p.x, gy + 1.0 + shaft_m.height * 0.78, p.y)
		add_child(gl)

		var cr := MeshInstance3D.new()
		cr.mesh = crown_m
		cr.material_override = _bronze_mat
		cr.position = Vector3(p.x, gy + 1.0 + shaft_m.height + crown_m.height * 0.4, p.y)
		add_child(cr)

func _probe_prop_span(scn: PackedScene) -> Vector3:
	var probe := scn.instantiate() as Node3D
	if probe == null:
		return Vector3(2.0, 2.0, 2.0)
	var min_v := Vector3(1e9, 1e9, 1e9)
	var max_v := Vector3(-1e9, -1e9, -1e9)
	var found := false
	for ch in probe.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null:
			var ab := mi.mesh.get_aabb()
			min_v = min_v.min(ab.position)
			max_v = max_v.max(ab.position + ab.size)
			found = true
	probe.free()
	return (max_v - min_v) if found else Vector3(2.0, 2.0, 2.0)

func _spawn_prop_instance(scn: PackedScene, pos2: Vector2, yaw: float, sc: float, y_off: float = 0.0, cast_shadow: bool = true) -> void:
	if scn == null:
		return
	var inst := scn.instantiate() as Node3D
	if inst == null:
		return
	inst.position = Vector3(pos2.x, _terrain_height(pos2) + y_off, pos2.y)
	inst.rotation.y = yaw
	inst.scale = Vector3(sc, sc, sc)
	if not cast_shadow:
		for ch in inst.find_children("*", "MeshInstance3D", true, false):
			(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)

func _build_biome_set_dressing(sim: GolemSim) -> void:
	var pal := _get_planet_palette()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pal["seed"]) + 8181

	var lan_p := "res://assets/models/prop_%s_lantern.glb" % _map_id
	if not ResourceLoader.exists(lan_p):
		lan_p = "res://assets/models/env_%s_brazier.glb" % _map_id
	var lan_scn: PackedScene = load(lan_p) as PackedScene if ResourceLoader.exists(lan_p) else null
	var lan_span := _probe_prop_span(lan_scn) if lan_scn != null else Vector3(1.5, 3.0, 1.5)
	var lan_sc := clampf(4.6 / maxf(0.3, lan_span.y), 0.75, 10.0)

	var cry_p := "res://assets/models/prop_%s_crystal.glb" % _map_id
	if not ResourceLoader.exists(cry_p):
		cry_p = "res://assets/models/env_%s_cliff.glb" % _map_id
	var cry_scn: PackedScene = load(cry_p) as PackedScene if ResourceLoader.exists(cry_p) else null
	var cry_span := _probe_prop_span(cry_scn) if cry_scn != null else Vector3(2.0, 2.0, 2.0)
	var cry_base_sc := clampf(4.2 / maxf(0.3, maxf(cry_span.x, maxf(cry_span.y, cry_span.z))), 0.65, 10.0)

	# 1. Avenue Lantern Pillars framing every radial lane shoulder (clear of units!)
	if lan_scn != null:
		for b in sim.map.bases:
			var dir: Vector2 = b["dir"]
			var perp := Vector2(-dir.y, dir.x)
			var yaw := atan2(dir.x, dir.y)
			for lr: float in [62.0, 92.0, 114.0]:
				for side: float in [-1.0, 1.0]:
					var lpos := dir * lr + perp * (9.6 * side)
					_spawn_prop_instance(lan_scn, lpos, yaw, lan_sc, 0.0, true)

	# 2. Biome Crystal / Cliff Outcrops bordering Moat Chasm banks & Jungle Pocket ridges
	if cry_scn != null:
		for i in range(8):
			var base_a: float = float(sim.map.bases[i]["angle"])
			var mid_a := base_a + PI * 0.125
			for m_rad: float in [33.5, 56.5]:
				for bank_off: float in [-0.14, 0.14]:
					var mp := Vector2(cos(mid_a + bank_off), sin(mid_a + bank_off)) * m_rad
					_spawn_prop_instance(cry_scn, mp, rng.randf_range(0.0, TAU), cry_base_sc * rng.randf_range(0.85, 1.25), -0.15, false)
			# Cradle each Wilds Jungle Pocket entrance corners
			for j_side: float in [-1.0, 1.0]:
				var ja := mid_a + j_side * 0.165
				for jr: float in [86.0, 104.0]:
					var jp := Vector2(cos(ja), sin(ja)) * jr
					_spawn_prop_instance(cry_scn, jp, rng.randf_range(0.0, TAU), cry_base_sc * rng.randf_range(0.75, 1.15), -0.12, false)

func _probe_prop_aabb(scn: PackedScene) -> Dictionary:
	if scn == null:
		return {"size": Vector3(2.0, 2.0, 2.0), "min_y": 0.0, "max_y": 2.0}
	var probe := scn.instantiate() as Node3D
	if probe == null:
		return {"size": Vector3(2.0, 2.0, 2.0), "min_y": 0.0, "max_y": 2.0}
	var min_v := Vector3(1e9, 1e9, 1e9)
	var max_v := Vector3(-1e9, -1e9, -1e9)
	var found := false
	for ch in probe.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi != null and mi.mesh != null:
			var ab := mi.mesh.get_aabb()
			min_v = min_v.min(ab.position)
			max_v = max_v.max(ab.position + ab.size)
			found = true
	probe.free()
	if not found:
		return {"size": Vector3(2.0, 2.0, 2.0), "min_y": 0.0, "max_y": 2.0}
	return {"size": max_v - min_v, "min_y": min_v.y, "max_y": max_v.y}

func _place_arch_gl(scn: PackedScene, pos3: Vector3, yaw: float, sc: float, min_y: float, pitch_x: float = 0.0, cast_shadow: bool = true) -> Node3D:
	if scn == null:
		return null
	var inst := scn.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = Vector3(pos3.x, pos3.y - min_y * sc, pos3.z)
	inst.rotation = Vector3(pitch_x, yaw, 0.0)
	inst.scale = Vector3(sc, sc, sc)
	if not cast_shadow:
		for ch in inst.find_children("*", "MeshInstance3D", true, false):
			(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return inst

var _ground_ao_mesh: PlaneMesh
var _ground_ao_mat: ShaderMaterial

func _place_ground_ao_decal(pos2: Vector2, radius: float, opacity: float = 0.56) -> void:
	if _ground_ao_mesh == null:
		_ground_ao_mesh = PlaneMesh.new()
		_ground_ao_mesh.size = Vector2(2.0, 2.0)
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
uniform float alpha_mult = 0.56;
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float fall = 1.0 - smoothstep(0.18, 0.98, r);
	ALBEDO = vec3(0.015, 0.028, 0.042);
	ALPHA = fall * fall * alpha_mult;
}
"""
		_ground_ao_mat = ShaderMaterial.new()
		_ground_ao_mat.shader = sh
		_ground_ao_mat.set_shader_parameter("alpha_mult", opacity)
	var m := MeshInstance3D.new()
	m.mesh = _ground_ao_mesh
	m.material_override = _ground_ao_mat
	m.position = Vector3(pos2.x, _terrain_height(pos2) + 0.04, pos2.y)
	m.scale = Vector3(radius, 1.0, radius)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _tint_arch_instance(inst: Node3D, tint_col: Color, rough_min: float = 0.72, force_matte: bool = false) -> void:
	for ch in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_active_material(s)
			if mat is BaseMaterial3D:
				var d := mat.duplicate() as BaseMaterial3D
				d.albedo_color = d.albedo_color * tint_col
				if force_matte:
					# Strip glossy Tripo roughness/metallic maps on foliage & raw rock so zero wet-plastic sheen occurs!
					d.roughness_texture = null
					d.metallic_texture = null
					d.roughness = rough_min
					d.metallic = 0.0
				else:
					d.roughness = maxf(d.roughness, rough_min)
					d.metallic = minf(d.metallic, 0.35)
				if d.normal_enabled and d.normal_texture != null:
					d.normal_scale = 1.15
				mi.set_surface_override_material(s, d)

func _place_arch_gl_vec(scn: PackedScene, pos3: Vector3, yaw: float, sc: Vector3, min_y: float, cast_shadow: bool = true) -> Node3D:
	if scn == null:
		return null
	var inst := scn.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = Vector3(pos3.x, pos3.y - min_y * sc.y, pos3.z)
	inst.rotation = Vector3(0.0, yaw, 0.0)
	inst.scale = sc
	if not cast_shadow:
		for ch in inst.find_children("*", "MeshInstance3D", true, false):
			(ch as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(inst)
	return inst

var _stair_mat: StandardMaterial3D
var _stair_cap_mat: StandardMaterial3D

func _ensure_stair_mats() -> void:
	if _stair_mat != null:
		return
	_stair_mat = StandardMaterial3D.new()
	var alb := "res://assets/textures/terrain/%s_road_albedo.png" % _map_id_for_stairs()
	var nrm := "res://assets/textures/terrain/%s_road_normal.png" % _map_id_for_stairs()
	if ResourceLoader.exists(alb):
		_stair_mat.albedo_texture = load(alb)
	if ResourceLoader.exists(nrm):
		_stair_mat.normal_enabled = true
		_stair_mat.normal_texture = load(nrm)
	_stair_mat.albedo_color = Color(0.78, 0.80, 0.88)
	_stair_mat.uv1_triplanar = true
	_stair_mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	_stair_mat.roughness = 0.86
	_stair_mat.metallic = 0.0
	_stair_cap_mat = _stair_mat.duplicate() as StandardMaterial3D
	_stair_cap_mat.albedo_color = Color(0.56, 0.58, 0.68)

func _map_id_for_stairs() -> String:
	return "vaelora"

func _add_box(size: Vector3, xf: Transform3D, mat: Material, shadow: bool = true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# Builds a stone staircase from low point a to high point b (XZ plane), with
# side cheek walls and lantern posts. Step tops follow the sim heightfield.
func _build_proc_stairs(a: Vector2, b: Vector2, width: float, steps: int) -> void:
	_ensure_stair_mats()
	var climb := b - a
	var run := climb.length()
	if run < 0.1:
		return
	var cd := climb / run
	var basis := Basis.looking_at(Vector3(cd.x, 0.0, cd.y), Vector3.UP)
	var side := Vector2(-cd.y, cd.x)
	var depth := run / float(steps)
	var floor_y := -0.45
	var top_h := 0.0
	for i in range(steps):
		var t1 := float(i + 1) / float(steps)
		var tm := (float(i) + 0.5) / float(steps)
		top_h = _terrain_height(a + climb * t1)
		var pm := a + climb * tm
		var h := top_h - floor_y
		_add_box(Vector3(width, h, depth + 0.04), Transform3D(basis, Vector3(pm.x, floor_y + h * 0.5, pm.y)), _stair_mat)
		# Gilded bronze step nosing along the leading edge of each riser
		if _bronze_mat != null:
			var lip_p := pm - cd * (depth * 0.46)
			_add_box(Vector3(width + 0.04, 0.09, 0.14), Transform3D(basis, Vector3(lip_p.x, top_h - 0.02, lip_p.y)), _bronze_mat, false)
		# Cheek walls either side, stepping up with the stair + bronze top coping
		for s: float in [-1.0, 1.0]:
			var cp := pm + side * (width * 0.5 + 0.44) * s
			var ch := top_h + 0.64 - floor_y
			_add_box(Vector3(0.88, ch, depth + 0.04), Transform3D(basis, Vector3(cp.x, floor_y + ch * 0.5, cp.y)), _stair_cap_mat)
			if _bronze_mat != null:
				_add_box(Vector3(0.98, 0.12, depth + 0.06), Transform3D(basis, Vector3(cp.x, top_h + 0.68, cp.y)), _bronze_mat, false)
	# Sculpted lantern posts (Tripo prop) at the foot and head of each cheek wall.
	var lantern_scn: PackedScene = null
	if ResourceLoader.exists("res://assets/models/prop_vaelora_lantern.glb"):
		lantern_scn = load("res://assets/models/prop_vaelora_lantern.glb") as PackedScene
	if lantern_scn == null:
		return
	var lb := _probe_prop_aabb(lantern_scn)
	var lsz: Vector3 = lb["size"]
	var l_min_y: float = float(lb["min_y"])
	var l_sc := clampf(3.4 / maxf(0.2, lsz.y), 0.2, 20.0)
	for end_t: float in [0.0, 1.0]:
		var ep := a + climb * end_t
		var eh := _terrain_height(ep)
		for s: float in [-1.0, 1.0]:
			var pp := ep + side * (width * 0.5 + 0.42) * s
			_place_arch_gl(lantern_scn, Vector3(pp.x, eh + 0.15, pp.y), atan2(cd.x, cd.y), l_sc, l_min_y, 0.0, true)

func _build_vaelora_sanctuary_architecture(sim: GolemSim) -> void:
	var load_glb := func(key: String) -> PackedScene:
		var p := "res://assets/models/%s.glb" % key
		return load(p) as PackedScene if ResourceLoader.exists(p) else null

	var wall_scn: PackedScene = load_glb.call("arch_vaelora_wall_seg")
	var stair_scn: PackedScene = load_glb.call("arch_vaelora_stairs")
	var tree_a_scn: PackedScene = load_glb.call("arch_vaelora_tree_a")
	var tree_b_scn: PackedScene = load_glb.call("arch_vaelora_tree_b")
	var sage_scn: PackedScene = load_glb.call("arch_vaelora_sage_statue")
	var parapet_scn: PackedScene = load_glb.call("arch_vaelora_bridge_parapet")
	var cliff_scn: PackedScene = load_glb.call("arch_vaelora_cliff_crag")
	var shrine_scn: PackedScene = load_glb.call("arch_vaelora_base_shrine")

	var rng := RandomNumberGenerator.new()
	rng.seed = 17171

	# 1. Continuous Fortified Outer Perimeter Wall wrapping all 8 inter-base arcs (r = 143.5m)
	if wall_scn != null:
		var wb := _probe_prop_aabb(wall_scn)
		var wsz: Vector3 = wb["size"]
		var wmin_y: float = float(wb["min_y"])
		var w_len := maxf(0.4, maxf(wsz.x, wsz.z))
		var w_axis_off := (PI * 0.5) if wsz.z > wsz.x * 1.05 else 0.0
		var w_sc := clampf(14.5 / w_len, 1.5, 16.0)
		var outer_wall_r := 143.5
		for i in range(sim.map.bases.size()):
			var a0: float = float(sim.map.bases[i]["angle"]) + 0.145
			var a1: float = float(sim.map.bases[i]["angle"]) + TAU / 8.0 - 0.145
			for s in range(5):
				var t := (float(s) + 0.5) / 5.0
				var a := lerpf(a0, a1, t)
				var p2 := Vector2(cos(a), sin(a)) * outer_wall_r
				var yaw := atan2(p2.x, p2.y) + w_axis_off
				_place_arch_gl(wall_scn, Vector3(p2.x, _terrain_height(p2) - 0.15, p2.y), yaw, w_sc, wmin_y, 0.0, true)

	# 2. Floating Island Vertical Cliff Crags cleanly tucked UNDER rim & Cosmic Moat edges
	if cliff_scn != null:
		var cb := _probe_prop_aabb(cliff_scn)
		var csz: Vector3 = cb["size"]
		var cmin_y: float = float(cb["min_y"])
		var c_dim := maxf(0.5, maxf(csz.x, csz.z))
		var c_sc := clampf(13.0 / c_dim, 1.5, 16.0)
		var cliff_tint := Color(0.84, 0.88, 0.96)
		for i in range(28):
			var a := float(i) * (TAU / 28.0) + 0.06
			var p2 := Vector2(cos(a), sin(a)) * rng.randf_range(146.5, 150.5)
			var yaw := atan2(-p2.x, -p2.y) + rng.randf_range(-0.35, 0.35)
			var sc := c_sc * rng.randf_range(0.88, 1.18)
			var top_target := -0.35 + rng.randf_range(-0.5, 0.25)
			var base_y := top_target - csz.y * sc
			var inst := _place_arch_gl(cliff_scn, Vector3(p2.x, base_y, p2.y), yaw, sc, cmin_y, 0.0, false)
			if inst != null:
				_tint_arch_instance(inst, cliff_tint, 0.88, true)

		var moat_c_sc := clampf(5.8 / c_dim, 0.8, 8.0)
		for i in range(sim.map.bases.size()):
			var mid_a: float = float(sim.map.bases[i]["angle"]) + PI * 0.125
			for off_a: float in [-0.14, 0.0, 0.14]:
				var a := mid_a + off_a
				for mr: float in [35.2, 55.0]:
					var mp := Vector2(cos(a), sin(a)) * mr
					var myaw := atan2(-mp.x, -mp.y) if mr > 45.0 else atan2(mp.x, mp.y)
					var m_base_y := -0.35 - csz.y * moat_c_sc
					var minst := _place_arch_gl(cliff_scn, Vector3(mp.x, m_base_y, mp.y), myaw + rng.randf_range(-0.2, 0.2), moat_c_sc, cmin_y, 0.0, false)
					if minst != null:
						_tint_arch_instance(minst, cliff_tint, 0.88, true)

	# 3. 8 Walled Octagonal Elevated Base Terraces + Keystone Back Shrines + Grand Staircases
	var b_wall_sc := 1.0
	var b_wall_min_y := 0.0
	var b_wall_axis := 0.0
	if wall_scn != null:
		var wb := _probe_prop_aabb(wall_scn)
		var wsz: Vector3 = wb["size"]
		b_wall_min_y = float(wb["min_y"])
		b_wall_axis = (PI * 0.5) if wsz.z > wsz.x * 1.05 else 0.0
		b_wall_sc = clampf(11.6 / maxf(0.4, maxf(wsz.x, wsz.z)), 1.2, 14.0)

	var st_min_y := 0.0
	var st_scale_base := Vector3(5.8, 2.35, 10.6)
	var st_scale_cit := Vector3(5.4, 2.25, 9.4)
	if stair_scn != null:
		var sb := _probe_prop_aabb(stair_scn)
		var ssz: Vector3 = sb["size"]
		st_min_y = float(sb["min_y"])
		st_scale_base = Vector3(6.2 / maxf(0.2, ssz.x), 2.38 / maxf(0.2, ssz.y), 10.4 / maxf(0.2, ssz.z))
		st_scale_cit = Vector3(5.4 / maxf(0.2, ssz.x), 2.25 / maxf(0.2, ssz.y), 9.2 / maxf(0.2, ssz.z))

	var sh_sc := 1.0
	var sh_min_y := 0.0
	if shrine_scn != null:
		var shb := _probe_prop_aabb(shrine_scn)
		var shsz: Vector3 = shb["size"]
		sh_min_y = float(shb["min_y"])
		sh_sc = clampf(11.5 / maxf(0.4, maxf(shsz.x, shsz.z)), 1.2, 12.0)

	for b in sim.map.bases:
		var cp: Vector2 = b["core_pos"]
		var dir: Vector2 = b["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var base_yaw := atan2(-dir.x, -dir.y)
		var by := _terrain_height(cp)

		# 6 perimeter bastion walls enclosing the octagonal terrace (leaving front road entrance k=0 open for stairs)
		if wall_scn != null:
			for k in [-3, -2, -1, 1, 2, 3]:
				var local_a := float(k) * (TAU / 8.0)
				var w_dir := Vector2(-dir.x * cos(local_a) - (-dir.y) * sin(local_a), -dir.x * sin(local_a) + (-dir.y) * cos(local_a))
				var wp2 := cp + w_dir * 16.4
				var wyaw := atan2(w_dir.x, w_dir.y) + b_wall_axis
				_place_arch_gl(wall_scn, Vector3(wp2.x, _terrain_height(wp2) - 0.15, wp2.y), wyaw, b_wall_sc, b_wall_min_y, 0.0, true)

		# Keystone Back Shrine Monument at back apex of Base Bastion
		if shrine_scn != null:
			var sp2 := cp + dir * 16.2
			_place_arch_gl(shrine_scn, Vector3(sp2.x, by - 0.1, sp2.y), base_yaw, sh_sc, sh_min_y, 0.0, true)
			var sh_light := OmniLight3D.new()
			sh_light.position = Vector3(sp2.x, by + 5.4, sp2.y)
			sh_light.light_color = Color("#38bdf8")
			sh_light.light_energy = 1.25
			sh_light.omni_range = 18.0
			add_child(sh_light)

		# Grand stone staircase at the base entrance: built procedurally so every step
		# sits exactly on the terrace ramp (the Tripo stair mesh squashed into shards).
		_build_proc_stairs(dir * 101.8, dir * 108.4, 10.5, 9)
		# Matching staircase climbing onto the +2.10m Center Citadel.
		_build_proc_stairs(dir * 28.2, dir * 21.2, 9.5, 9)

		# Twin Sculpted Bridge Parapets framing every cosmic moat bridge (r=36..54)
		if parapet_scn != null:
			var pb := _probe_prop_aabb(parapet_scn)
			var psz: Vector3 = pb["size"]
			var pmin_y: float = float(pb["min_y"])
			var p_len := maxf(0.4, maxf(psz.x, psz.z))
			var p_axis := (PI * 0.5) if psz.z > psz.x * 1.05 else 0.0
			var p_sc := clampf(18.6 / p_len, 1.5, 18.0)
			var br_c := dir * 45.0
			for side: float in [-1.0, 1.0]:
				var rp := br_c + perp * (9.6 * side)
				var ryaw := atan2(perp.x * side, perp.y * side) + p_axis
				_place_arch_gl_vec(parapet_scn, Vector3(rp.x, 0.30, rp.y), ryaw, Vector3(p_sc, p_sc * 0.72, p_sc), pmin_y, true)

	# 4. Lush Twilight Ancient Trees, Arcane Glowing Shrubs, Standing Braziers & 4 Sage Statues
	var brazier_scn: PackedScene = load_glb.call("env_vaelora_brazier")
	if brazier_scn != null:
		var brb := _probe_prop_aabb(brazier_scn)
		var brsz: Vector3 = brb["size"]
		var br_min_y: float = float(brb["min_y"])
		var br_sc := clampf(3.3 / maxf(0.4, brsz.y), 0.6, 10.0)
		for b in sim.map.bases:
			var bdir: Vector2 = b["dir"]
			var bperp := Vector2(-bdir.y, bdir.x)
			# Twin crystal flame braziers crowning each Citadel terrace approach
			for s: float in [-1.0, 1.0]:
				var cbp := bdir * 21.8 + bperp * (6.8 * s)
				_place_arch_gl(brazier_scn, Vector3(cbp.x, _terrain_height(cbp) - 0.08, cbp.y), atan2(bdir.x, bdir.y), br_sc, br_min_y, 0.0, true)

	var tr_a_sc := 1.0
	var tr_a_min_y := 0.0
	if tree_a_scn != null:
		var tb := _probe_prop_aabb(tree_a_scn)
		var tsz: Vector3 = tb["size"]
		tr_a_min_y = float(tb["min_y"])
		tr_a_sc = clampf(10.8 / maxf(0.5, tsz.y), 1.0, 14.0)

	var tr_b_sc := 1.0
	var tr_b_min_y := 0.0
	if tree_b_scn != null:
		var bb := _probe_prop_aabb(tree_b_scn)
		var bsz: Vector3 = bb["size"]
		tr_b_min_y = float(bb["min_y"])
		tr_b_sc = clampf(3.0 / maxf(0.4, maxf(bsz.x, bsz.z)), 0.6, 8.0)

	var sg_sc := 1.0
	var sg_min_y := 0.0
	if sage_scn != null:
		var sb := _probe_prop_aabb(sage_scn)
		var ssz: Vector3 = sb["size"]
		sg_min_y = float(sb["min_y"])
		sg_sc = clampf(7.6 / maxf(0.5, ssz.y), 1.0, 12.0)

	var tree_tint := Color(0.95, 0.98, 1.0)
	var shrub_tint := Color(0.94, 0.98, 1.0)
	var sage_tint := Color(0.84, 0.88, 0.94)

	for i in range(sim.map.bases.size()):
		var base_a: float = float(sim.map.bases[i]["angle"])
		var mid_a := base_a + PI * 0.125

		if tree_a_scn != null:
			var tree_spots := [
				[mid_a - 0.145, 86.0],
				[mid_a + 0.145, 92.0],
				[mid_a - 0.085, 114.0],
				[mid_a - 0.115, 134.0],
				[mid_a + 0.115, 134.0],
			]
			for ts in tree_spots:
				var ta := float(ts[0]) + rng.randf_range(-0.02, 0.02)
				var tr_rad := float(ts[1]) + rng.randf_range(-2.0, 2.0)
				var tp := Vector2(cos(ta), sin(ta)) * tr_rad
				var tsc := tr_a_sc * rng.randf_range(0.88, 1.18)
				var tinst := _place_arch_gl(tree_a_scn, Vector3(tp.x, _terrain_height(tp) - 0.16, tp.y), rng.randf_range(0.0, TAU), tsc, tr_a_min_y, 0.0, true)
				if tinst != null:
					_tint_arch_instance(tinst, tree_tint, 0.90, true)
				_place_ground_ao_decal(tp, 5.8 * (tsc / maxf(0.1, tr_a_sc)), 0.56)

		if tree_b_scn != null:
			for s_idx in range(6):
				var ba := mid_a + rng.randf_range(-0.16, 0.16)
				var br := rng.randf_range(60.0, 136.0)
				if absf(br - 96.0) < 9.5 and absf(ba - mid_a) < 0.08:
					br += 12.0
				var bp := Vector2(cos(ba), sin(ba)) * br
				var bsc := tr_b_sc * rng.randf_range(0.85, 1.25)
				var binst := _place_arch_gl(tree_b_scn, Vector3(bp.x, _terrain_height(bp) - 0.08, bp.y), rng.randf_range(0.0, TAU), bsc, tr_b_min_y, 0.0, false)
				if binst != null:
					_tint_arch_instance(binst, shrub_tint, 0.88, true)
				_place_ground_ao_decal(bp, 2.9 * (bsc / maxf(0.1, tr_b_sc)), 0.44)

		if sage_scn != null and (i % 2 == 1):
			var sa := mid_a + 0.075
			var sp2 := Vector2(cos(sa), sin(sa)) * 104.5
			var syaw := atan2(sp2.x, sp2.y) + 0.35
			var sginst := _place_arch_gl(sage_scn, Vector3(sp2.x, _terrain_height(sp2) - 0.10, sp2.y), syaw, sg_sc, sg_min_y, 0.0, true)
			if sginst != null:
				_tint_arch_instance(sginst, sage_tint, 0.86, true)
			_place_ground_ao_decal(sp2, 4.2, 0.54)
			var s_l := OmniLight3D.new()
			s_l.position = Vector3(sp2.x, _terrain_height(sp2) + 5.8, sp2.y)
			s_l.light_color = Color("#7dd3fc")
			s_l.light_energy = 1.05
			s_l.omni_range = 16.0
			add_child(s_l)

func _build_floating_background_spires() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_get_planet_palette()["seed"]) + 404
	var cliff_path := "res://assets/models/env_%s_cliff.glb" % _map_id
	var cliff_scn: PackedScene = load(cliff_path) as PackedScene if ResourceLoader.exists(cliff_path) else null
	var custom_pil_path := "res://assets/models/pillar_%s.glb" % _map_id
	var pil_scn: PackedScene = load(custom_pil_path) as PackedScene if ResourceLoader.exists(custom_pil_path) else null

	if not _is_cosmic_world():
		# Grounded planetary vista: anchor monumental ridge crags along the outer caldera slopes!
		if cliff_scn != null:
			for i in range(16):
				var a := float(i) * (TAU / 16.0) + 0.08
				var dist := rng.randf_range(172.0, 224.0)
				var p2 := Vector2(cos(a) * dist, sin(a) * dist)
				var cl := cliff_scn.instantiate() as Node3D
				if cl != null:
					cl.position = Vector3(p2.x, _terrain_height(p2) - 2.5, p2.y)
					cl.rotation.y = atan2(-p2.x, -p2.y) + rng.randf_range(-0.5, 0.5)
					var sc := rng.randf_range(2.2, 3.3)
					cl.scale = Vector3(sc, sc * rng.randf_range(1.1, 1.5), sc)
					add_child(cl)
		return

	# Cosmic floating sanctuaries: drifting astral cliff fragments & ruined shrines
	var spire_top := CylinderMesh.new()
	spire_top.top_radius = 4.5
	spire_top.bottom_radius = 1.2
	spire_top.height = 14.0
	spire_top.radial_segments = 6

	var obelisk := BoxMesh.new()
	obelisk.size = Vector3(3.0, 9.5, 3.0)

	for i in range(12):
		var a := float(i) * (TAU / 12.0) + 0.18
		var dist := rng.randf_range(168.0, 212.0)
		var base_y := rng.randf_range(-16.0, 6.0)
		var root := Node3D.new()
		root.position = Vector3(cos(a) * dist, base_y, sin(a) * dist)
		var sc := rng.randf_range(1.4, 2.2)
		root.scale = Vector3(sc, sc, sc)

		if cliff_scn != null:
			var cl := cliff_scn.instantiate() as Node3D
			if cl != null:
				cl.rotation.y = rng.randf_range(0.0, TAU)
				root.add_child(cl)
		else:
			var rock := MeshInstance3D.new()
			rock.mesh = spire_top
			rock.material_override = _stone_dark_mat
			root.add_child(rock)

		if pil_scn != null and cliff_scn == null:
			var crown := pil_scn.instantiate() as Node3D
			if crown != null:
				crown.position.y = 6.8
				crown.scale = Vector3(1.4, 1.4, 1.4)
				root.add_child(crown)
		elif cliff_scn == null:
			var tower := MeshInstance3D.new()
			tower.mesh = obelisk
			tower.material_override = _bronze_mat
			tower.position.y = 9.5
			root.add_child(tower)

			var gem := MeshInstance3D.new()
			var gm := SphereMesh.new()
			gm.radius = 0.85
			gem.mesh = gm
			gem.material_override = _cyan_rune_mat
			gem.position.y = 15.0
			root.add_child(gem)

		add_child(root)
		_floating_spires.append({"node": root, "base_y": base_y, "phase": float(i) * 1.1})

func _build_biome_weather() -> void:
	var pal := _get_planet_palette()
	var wcol: Color = pal["rune1"]
	_weather_rise_speed = 2.6
	_weather_drift_amp = 1.4
	match _map_id:
		"glaciar":
			wcol = Color("#bae6fd"); _weather_rise_speed = -1.8; _weather_drift_amp = 2.4
		"cindervault":
			wcol = Color("#fb923c"); _weather_rise_speed = 4.2; _weather_drift_amp = 1.9
		"verdantia":
			wcol = Color("#34d399"); _weather_rise_speed = 1.4; _weather_drift_amp = 2.2
		"null_threshold":
			wcol = Color("#c084fc"); _weather_rise_speed = 1.9; _weather_drift_amp = 2.6
		"malakor":
			wcol = Color("#fb7185"); _weather_rise_speed = 2.2; _weather_drift_amp = 1.8
		"meridian":
			wcol = Color("#fbbf24"); _weather_rise_speed = -1.1; _weather_drift_amp = 0.9
		"helios":
			wcol = Color("#fef08a"); _weather_rise_speed = 1.6; _weather_drift_amp = 1.3

	var pm := PrismMesh.new()
	pm.size = Vector3(0.14, 0.22, 0.14)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = wcol.lightened(0.20)
	pmat.emission_enabled = true
	pmat.emission = wcol
	pmat.emission_energy_multiplier = 2.0
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color.a = 0.48

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pm
	mm.instance_count = 180

	var rng := RandomNumberGenerator.new()
	rng.seed = int(pal["seed"]) + 909
	_weather_pts.clear()
	for i in range(180):
		var rad := sqrt(rng.randf()) * (ArenaMap.ARENA_RADIUS + 14.0)
		var a := rng.randf() * TAU
		var pt := {
			"x": cos(a) * rad,
			"y": rng.randf_range(0.5, 22.0),
			"z": sin(a) * rad,
			"phase": rng.randf() * TAU,
			"spd": rng.randf_range(0.75, 1.35),
			"sc": rng.randf_range(0.65, 1.45),
		}
		_weather_pts.append(pt)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(pt["sc"])), Vector3(float(pt["x"]), float(pt["y"]), float(pt["z"]))))

	_weather_mm = MultiMeshInstance3D.new()
	_weather_mm.multimesh = mm
	_weather_mm.material_override = pmat
	_weather_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_weather_mm)

func _build_rally_beacon(sim: GolemSim) -> void:
	var human := sim.players[sim.human_slot]
	_rally_beacon = Node3D.new()
	_rally_mat = StandardMaterial3D.new()
	_rally_mat.albedo_color = human.color
	_rally_mat.emission_enabled = true
	_rally_mat.emission = human.color
	_rally_mat.emission_energy_multiplier = 2.0
	_rally_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rally_mat.albedo_color.a = 0.8

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.15
	tm.rings = 20
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = _rally_mat
	ring.scale = Vector3(1.0, 0.3, 1.0)
	ring.position.y = 0.2
	_rally_beacon.add_child(ring)

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.07
	pm.height = 2.6
	pole.mesh = pm
	pole.material_override = _rally_mat
	pole.position.y = 1.3
	_rally_beacon.add_child(pole)

	var flag := MeshInstance3D.new()
	var fm := PrismMesh.new()
	fm.size = Vector3(1.0, 0.65, 0.12)
	flag.mesh = fm
	flag.material_override = _rally_mat
	flag.position = Vector3(0.45, 2.25, 0.0)
	flag.rotation.z = -PI * 0.5
	_rally_beacon.add_child(flag)

	add_child(_rally_beacon)

func update_visuals(sim: GolemSim, dt: float) -> void:
	_clock += dt

	# Animate Center Citadel crystal, arcane halo, and ownership glow
	var ccol := Color("#facc15")
	if _victory_stage != null:
		ccol = _victory_col
		_center_ring_mat.albedo_color = ccol.darkened(0.12)
		_center_ring_mat.emission = ccol
		_center_ring_mat.emission_energy_multiplier = 0.85 + sin(_clock * 3.0) * 0.20
		if _center_seal_mat != null:
			_center_seal_mat.albedo_color = ccol.lightened(0.15)
			_center_seal_mat.emission = ccol
			_center_seal_mat.emission_energy_multiplier = 1.05 + sin(_clock * 2.8) * 0.24
	elif sim.center_owner_id >= 0:
		ccol = sim.players[sim.center_owner_id].color
		_center_ring_mat.albedo_color = ccol.darkened(0.18)
		_center_ring_mat.emission = ccol
		_center_ring_mat.emission_energy_multiplier = 0.68 + sin(_clock * 3.0) * 0.18
		if _center_seal_mat != null:
			_center_seal_mat.albedo_color = ccol.lightened(0.12)
			_center_seal_mat.emission = ccol
			_center_seal_mat.emission_energy_multiplier = 0.85 + sin(_clock * 2.8) * 0.22
	elif sim.center_capture_progress > 0.02:
		_center_ring_mat.albedo_color = ccol
		_center_ring_mat.emission = ccol
		_center_ring_mat.emission_energy_multiplier = 0.55 + sin(_clock * 3.5) * 0.20
		if _center_seal_mat != null:
			_center_seal_mat.albedo_color = ccol
			_center_seal_mat.emission = ccol
			_center_seal_mat.emission_energy_multiplier = 0.45 + sin(_clock * 3.5) * 0.20
	else:
		_center_ring_mat.albedo_color = Color("#8f6f3b")
		_center_ring_mat.emission_energy_multiplier = 0.0
		if _center_seal_mat != null:
			_center_seal_mat.albedo_color = Color("#9a7842")
			_center_seal_mat.emission = Color("#facc15")
			_center_seal_mat.emission_energy_multiplier = 0.12

	if _center_crystal != null:
		_center_crystal.rotation.y = _clock * 0.75
		_center_crystal.position.y = _crystal_base_y + sin(_clock * 2.2) * 0.38
		_center_crystal_mat.albedo_color = ccol.lightened(0.2)
		_center_crystal_mat.emission = ccol
	if _center_outer_halo != null:
		_center_outer_halo.rotation.y = -_clock * 0.55
		_center_outer_halo.position.y = _halo_base_y + sin(_clock * 2.2 + 0.8) * 0.25
	if _citadel_light != null:
		_citadel_light.light_color = ccol
		_citadel_light.light_energy = 0.95 + sin(_clock * 2.6) * 0.25

	if sim.center_capture_progress > 0.01 and sim.center_capture_progress < 0.99:
		_center_prog_ring.visible = true
		var s := maxf(0.08, sim.center_capture_progress)
		_center_prog_ring.scale = Vector3(s, 0.3, s)
	else:
		_center_prog_ring.visible = false

	# Gentle drift on background cosmic spires & batched biome weather particles
	for sp in _floating_spires:
		var n: Node3D = sp["node"]
		n.position.y = float(sp["base_y"]) + sin(_clock * 0.65 + float(sp["phase"])) * 1.1

	if _weather_mm != null and _weather_mm.multimesh != null:
		var mm := _weather_mm.multimesh
		for i in range(_weather_pts.size()):
			var pt := _weather_pts[i]
			var py: float = float(pt["y"]) + _weather_rise_speed * float(pt["spd"]) * dt
			if py > 23.0:
				py = 0.5
			elif py < 0.4:
				py = 22.5
			pt["y"] = py
			var ph: float = float(pt["phase"]) + _clock * 1.35 * float(pt["spd"])
			var px: float = float(pt["x"]) + sin(ph) * _weather_drift_amp
			var pz: float = float(pt["z"]) + cos(ph * 0.8) * _weather_drift_amp
			var b := Basis().rotated(Vector3.UP, ph).scaled(Vector3.ONE * float(pt["sc"]))
			mm.set_instance_transform(i, Transform3D(b, Vector3(px, py, pz)))

	# Animate roaming reactive biome critters (wander, flee armies, multi-click respawn)
	for c in _critters:
		if bool(c["popped"]):
			c["respawn"] = float(c["respawn"]) - dt
			if float(c["respawn"]) <= 0.0:
				c["popped"] = false
				(c["root"] as Node3D).visible = true
			continue
		var cpos: Vector2 = c["pos"]
		var flee_t := maxf(0.0, float(c["flee"]) - dt)
		var threat_dir := Vector2.ZERO
		if sim != null:
			sim.grid.query_radius(cpos, 11.0, sim._scratch_neighbors)
			var best_d2 := 121.0
			for u_raw in sim._scratch_neighbors:
				var u: GolemSim.UnitData = u_raw
				if u.alive and not u.is_structure and not u.is_neutral:
					var d2 := cpos.distance_squared_to(u.pos)
					if d2 < best_d2 and d2 > 0.001:
						best_d2 = d2
						threat_dir = (cpos - u.pos).normalized()
						flee_t = 1.25
		if threat_dir.length_squared() > 0.01:
			c["target"] = sim.map.push_out_of_obstacles(cpos + threat_dir * 12.0, 0.8, sim.barricades) if sim != null else (cpos + threat_dir * 12.0)
		c["flee"] = flee_t

		var ctgt: Vector2 = c["target"]
		var delta := ctgt - cpos
		var spd := 8.5 if flee_t > 0.0 else 2.2
		if delta.length() > 0.6:
			var step_v := delta.normalized() * spd * dt
			if step_v.length() > delta.length():
				step_v = delta
			cpos = sim.map.push_out_of_obstacles(cpos + step_v, 0.65, sim.barricades) if sim != null else (cpos + step_v)
			c["yaw"] = lerp_angle(float(c["yaw"]), atan2(delta.x, delta.y), clampf(dt * 8.0, 0.0, 1.0))
		else:
			var chome: Vector2 = c["home"]
			var a_rand := _clock * 1.7 + float(c["phase"]) * 3.1
			var new_t := chome + Vector2(cos(a_rand), sin(a_rand)) * (5.5 + 3.5 * sin(float(c["phase"]) + _clock))
			c["target"] = sim.map.push_out_of_obstacles(new_t, 0.65, sim.barricades) if sim != null else new_t
		c["pos"] = cpos
		var croot: Node3D = c["root"]
		var cbody: Node3D = c["body"]
		croot.position = Vector3(cpos.x, _terrain_height(cpos) + 0.08, cpos.y)
		cbody.rotation.y = float(c["yaw"])
		var hop_spd := 14.0 if flee_t > 0.0 else 6.0
		cbody.position.y = absf(sin(_clock * hop_spd + float(c["phase"]))) * (0.35 if flee_t > 0.0 else 0.12)

	# Human rally beacon
	var human := sim.players[sim.human_slot]
	_rally_beacon.visible = human.alive and _victory_stage == null
	_rally_beacon.position = Vector3(human.rally_pos.x, _terrain_height(human.rally_pos), human.rally_pos.y)
	_rally_beacon.rotation.y = _clock * 1.4

func clear_victory_cinematic() -> void:
	if _victory_stage != null and is_instance_valid(_victory_stage):
		_victory_stage.queue_free()
	_victory_stage = null
	_victory_lair = null
	_victory_lair_mats.clear()
	_victory_deity = null
	_victory_deity_anim = null
	_victory_rings.clear()
	_victory_beams.clear()
	_victory_shockwave = null
	_victory_shock_mat = null
	_victory_t = 0.0
	_victory_shock_done = false

func start_victory_cinematic(winner_race_id: String, winner_color: Color) -> void:
	clear_victory_cinematic()
	_victory_col = winner_color
	_victory_t = 0.0
	_victory_shock_done = false
	var cy := 2.12
	_victory_stage = Node3D.new()
	_victory_stage.position = Vector3(0.0, cy, 0.0)
	add_child(_victory_stage)

	# Immediately unify the center Rune Dais & perimeter glow with the winning faction's color
	if _center_seal_mat != null:
		_center_seal_mat.albedo_color = winner_color.lightened(0.15)
		_center_seal_mat.emission = winner_color
		_center_seal_mat.emission_energy_multiplier = 1.05
	if _center_ring_mat != null:
		_center_ring_mat.albedo_color = winner_color.darkened(0.12)
		_center_ring_mat.emission = winner_color
		_center_ring_mat.emission_energy_multiplier = 0.85

	var lair_pos_xz := Vector2(2.8, -2.2)

	# 1. Winning Race's Lair / Stronghold Core rising on the right-center dais in arcane warp beams
	var core_spec := RaceRegistry.get_structure_spec(winner_race_id, "core")
	var core_key := str(core_spec.get("model", "core"))
	var core_path := "res://assets/models/%s.glb" % core_key
	if not ResourceLoader.exists(core_path):
		core_path = "res://assets/models/core.glb"
	if ResourceLoader.exists(core_path):
		var cscn := load(core_path) as PackedScene
		if cscn != null:
			var ab := _probe_prop_aabb(cscn)
			var csz: Vector3 = ab["size"]
			var cmin_y: float = float(ab["min_y"])
			var span := maxf(0.5, maxf(csz.x, csz.z))
			var sc := clampf(12.6 / span, 0.8, 14.0)
			_victory_lair = cscn.instantiate() as Node3D
			if _victory_lair != null:
				_victory_lair.scale = Vector3(sc, sc, sc)
				_victory_lair_target_y = -cmin_y * sc - 0.10
				_victory_lair_start_y = _victory_lair_target_y - maxf(6.5, csz.y * sc * 0.92)
				_victory_lair.position = Vector3(lair_pos_xz.x, _victory_lair_start_y, lair_pos_xz.y)
				_victory_stage.add_child(_victory_lair)
				for ch in _victory_lair.find_children("*", "MeshInstance3D", true, false):
					var mi := ch as MeshInstance3D
					if mi == null or mi.mesh == null:
						continue
					for s in range(mi.mesh.get_surface_count()):
						var orig := mi.get_active_material(s)
						var dup: StandardMaterial3D = (orig.duplicate() as StandardMaterial3D) if (orig is StandardMaterial3D) else StandardMaterial3D.new()
						var base_em := dup.emission_energy_multiplier if dup.emission_enabled else 0.0
						var base_em_col := dup.emission if dup.emission_enabled else Color.BLACK
						var had_em := dup.emission_enabled
						dup.emission_enabled = true
						dup.emission = winner_color.lightened(0.25)
						dup.emission_energy_multiplier = 2.4
						mi.set_surface_override_material(s, dup)
						_victory_lair_mats.append({
							"mat": dup, "had_em": had_em, "base_em": base_em, "base_em_col": base_em_col
						})

	# 2. 3 Sleek Arcane Construction Rings & 6 Translucent Warp Pillars around the building Lair
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(winner_color.r, winner_color.g, winner_color.b, 0.62)
	ring_mat.emission_enabled = true
	ring_mat.emission = winner_color.lightened(0.25)
	ring_mat.emission_energy_multiplier = 1.9
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for r_idx in range(3):
		var rm := TorusMesh.new()
		rm.inner_radius = 6.95 - float(r_idx) * 0.72
		rm.outer_radius = 7.15 - float(r_idx) * 0.72
		rm.rings = 44
		rm.ring_segments = 6
		var rmi := MeshInstance3D.new()
		rmi.mesh = rm
		rmi.material_override = ring_mat
		rmi.scale = Vector3(1.0, 0.22, 1.0)
		rmi.position = Vector3(lair_pos_xz.x, 0.6 + float(r_idx) * 2.1, lair_pos_xz.y)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_victory_stage.add_child(rmi)
		_victory_rings.append(rmi)

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(winner_color.r, winner_color.g, winner_color.b, 0.24)
	beam_mat.emission_enabled = true
	beam_mat.emission = winner_color.lightened(0.28)
	beam_mat.emission_energy_multiplier = 1.65
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bm := CylinderMesh.new()
	bm.top_radius = 0.08
	bm.bottom_radius = 0.22
	bm.height = 15.0
	for b_idx in range(6):
		var ba := float(b_idx) * (TAU / 6.0) + 0.26
		var bmi := MeshInstance3D.new()
		bmi.mesh = bm
		bmi.material_override = beam_mat
		bmi.position = Vector3(lair_pos_xz.x + cos(ba) * 7.2, 7.5, lair_pos_xz.y + sin(ba) * 7.2)
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_victory_stage.add_child(bmi)
		_victory_beams.append(bmi)

	# Expanding Triumph Shockwave Ring
	var swm := TorusMesh.new()
	swm.inner_radius = 0.94
	swm.outer_radius = 1.0
	swm.rings = 44
	swm.ring_segments = 6
	_victory_shock_mat = StandardMaterial3D.new()
	_victory_shock_mat.albedo_color = Color(winner_color.r, winner_color.g, winner_color.b, 0.78)
	_victory_shock_mat.emission_enabled = true
	_victory_shock_mat.emission = winner_color.lightened(0.35)
	_victory_shock_mat.emission_energy_multiplier = 2.2
	_victory_shock_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_victory_shockwave = MeshInstance3D.new()
	_victory_shockwave.mesh = swm
	_victory_shockwave.material_override = _victory_shock_mat
	_victory_shockwave.position = Vector3(lair_pos_xz.x, 0.22, lair_pos_xz.y)
	_victory_shockwave.scale = Vector3(0.1, 0.15, 0.1)
	_victory_shockwave.visible = false
	_victory_shockwave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_victory_stage.add_child(_victory_shockwave)

	# 3. Winning Hero Golem Deity posed heroically in left-foreground facing the camera (-PI*0.5 aligns Tripo +X -> +Z!)
	var r_spec := RaceRegistry.get_race(winner_race_id)
	var dkey := str(r_spec.get("deity_model", "hero_golem"))
	var emote_path := "res://assets/models/emote_%s.glb" % dkey
	var hero_path := emote_path if ResourceLoader.exists(emote_path) else ("res://assets/models/%s.glb" % dkey)
	if not ResourceLoader.exists(hero_path):
		hero_path = "res://assets/models/hero_golem.glb"
	if ResourceLoader.exists(hero_path):
		var hscn := load(hero_path) as PackedScene
		if hscn != null:
			var hab := _probe_prop_aabb(hscn)
			var hsz: Vector3 = hab["size"]
			var hmin_y: float = float(hab["min_y"])
			var hsc := clampf(6.4 / maxf(0.5, hsz.y), 0.6, 12.0)
			_victory_deity = hscn.instantiate() as Node3D
			if _victory_deity != null:
				_victory_deity.scale = Vector3(hsc, hsc, hsc)
				_victory_deity.position = Vector3(-4.2, -hmin_y * hsc, 4.4)
				_victory_deity.rotation.y = -PI * 0.5 + 0.24
				_victory_stage.add_child(_victory_deity)
				for ch in _victory_deity.find_children("*", "AnimationPlayer", true, false):
					_victory_deity_anim = ch as AnimationPlayer
					break
				if _victory_deity_anim != null:
					var pick_clip := ""
					var anims := _victory_deity_anim.get_animation_list()
					for an in anims:
						var low := str(an).to_lower()
						if "victory" in low or "cheer" in low or "angry" in low or "cast" in low or "swagger" in low or "emote" in low:
							pick_clip = str(an)
							break
					if pick_clip == "":
						for an in anims:
							if "slash" in str(an).to_lower() or "attack" in str(an).to_lower():
								pick_clip = str(an)
								break
					if pick_clip == "" and not anims.is_empty():
						pick_clip = str(anims[0])
					if pick_clip != "":
						var a_res := _victory_deity_anim.get_animation(pick_clip)
						if a_res != null:
							a_res.loop_mode = Animation.LOOP_LINEAR
						_victory_deity_anim.play(pick_clip, 0.15, 0.95)

	# 4. Heroic Golden Key Light on the Deity & Faction Rim Light on the Rising Stronghold
	var spot_hero := OmniLight3D.new()
	spot_hero.position = Vector3(-5.8, 9.2, 11.5)
	spot_hero.light_color = Color("#fff3d1")
	spot_hero.light_energy = 3.6
	spot_hero.omni_range = 34.0
	_victory_stage.add_child(spot_hero)

	var spot_lair := OmniLight3D.new()
	spot_lair.position = Vector3(3.4, 11.5, -1.8)
	spot_lair.light_color = winner_color.lightened(0.28)
	spot_lair.light_energy = 3.8
	spot_lair.omni_range = 38.0
	_victory_stage.add_child(spot_lair)

func update_victory_cinematic(dt: float) -> void:
	if _victory_stage == null:
		return
	_victory_t += dt
	var build_p := clampf(_victory_t / 3.0, 0.0, 1.0)
	var ease_p := 1.0 - pow(1.0 - build_p, 3.0)

	if _victory_lair != null:
		_victory_lair.position.y = lerpf(_victory_lair_start_y, _victory_lair_target_y, ease_p)
		_victory_lair.rotation.y = (1.0 - ease_p) * 0.45
		var glow_fade := clampf((_victory_t - 2.2) / 1.4, 0.0, 1.0)
		for mrec in _victory_lair_mats:
			var m: StandardMaterial3D = mrec["mat"]
			if glow_fade >= 1.0 and not bool(mrec["had_em"]):
				m.emission_enabled = false
			else:
				m.emission = (_victory_col.lightened(0.25)).lerp(mrec["base_em_col"] as Color, glow_fade)
				m.emission_energy_multiplier = lerpf(2.4, float(mrec["base_em"]), glow_fade)

	for i in range(_victory_rings.size()):
		var rm: MeshInstance3D = _victory_rings[i]
		rm.rotation.y += dt * (1.8 if i % 2 == 0 else -1.5)
		var ring_y := 0.5 + fposmod(_victory_t * 2.4 + float(i) * 2.4, 9.2)
		rm.position.y = ring_y
		var fade := clampf(1.0 - maxf(0.0, _victory_t - 2.6) / 1.1, 0.0, 1.0)
		rm.visible = fade > 0.02
		var sc_xy := lerpf(1.05, 0.72, ring_y / 9.2)
		rm.scale = Vector3(sc_xy, 0.22 * fade, sc_xy)

	var beam_fade := clampf(1.0 - maxf(0.0, _victory_t - 2.8) / 1.0, 0.0, 1.0)
	for b_idx in range(_victory_beams.size()):
		var bm: MeshInstance3D = _victory_beams[b_idx]
		bm.visible = beam_fade > 0.02
		bm.scale = Vector3(beam_fade, 1.0, beam_fade)

	if _victory_shockwave != null:
		if _victory_t >= 2.75:
			var st := clampf((_victory_t - 2.75) / 1.35, 0.0, 1.0)
			_victory_shockwave.visible = st < 1.0
			var sr := lerpf(4.0, 26.0, 1.0 - pow(1.0 - st, 2.0))
			_victory_shockwave.scale = Vector3(sr, 0.16, sr)
			_victory_shock_mat.albedo_color.a = (1.0 - st) * 0.78

	if _victory_deity != null:
		_victory_deity.rotation.y = (-PI * 0.5 + 0.24) + sin(_victory_t * 0.65) * 0.12
