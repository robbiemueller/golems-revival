class_name ArenaWorld
extends Node3D

var _center_ring: MeshInstance3D
var _center_ring_mat: StandardMaterial3D
var _center_prog_ring: MeshInstance3D
var _center_crystal: MeshInstance3D
var _center_crystal_mat: StandardMaterial3D
var _center_outer_halo: MeshInstance3D
var _citadel_light: OmniLight3D
var _crystal_base_y: float = 6.2
var _halo_base_y: float = 5.4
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
	var r := pos2.length()
	if r <= 193.0:
		return 0.0
	if _is_cosmic_world():
		if r <= 201.0:
			return lerpf(0.0, -3.2, (r - 193.0) / 8.0)
		return -3.2 - pow((r - 201.0) / 18.0, 1.3) * 20.0
	# Grounded planetary canyon / caldera wall topology past r = 193m:
	var ang := atan2(pos2.y, pos2.x)
	var ridge := sin(ang * 8.0 + 0.35) * 0.35 + sin(ang * 13.0 - 1.1) * 0.25 + cos(ang * 5.0 + 0.8) * 0.40
	var strata := sin(r * 0.06 + ang * 4.0) * 0.5 + 0.5
	var t := clampf((r - 193.0) / 170.0, 0.0, 1.0)
	var base_climb := pow(t, 1.55) * 38.0
	var local_crag := clampf((r - 198.0) / 48.0, 0.0, 1.0) * (ridge * 6.5 + strata * 4.5)
	var rim_lip := sin(clampf((r - 193.0) / 10.0, 0.0, 1.0) * PI) * 1.8
	return maxf(0.0, base_climb + local_crag + rim_lip)

func build_arena(sim: GolemSim) -> void:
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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = pal["amb"]
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.36
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = (pal["sky_mid"] as Color).lerp(pal["rune1_em"] as Color, 0.18)
	env.fog_light_energy = 0.85
	env.fog_density = 0.0024
	env.fog_aerial_perspective = 0.45

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = pal["sun"]
	sun.light_energy = 1.38 if _has_pbr_terrain else 1.50
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.directional_shadow_max_distance = 480.0
	sun.rotation_degrees = Vector3(-42.0, 36.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = pal["fill"]
	fill.light_energy = 0.45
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
	var segs := 96
	var radii: Array[float] = [
		0.0, 12.0, 26.0, 46.0, 70.0, 98.0, 128.0, 158.0, 180.0, 193.0,
		197.0, 204.0, 216.0, 236.0, 265.0, 295.0, 328.0, outer_r,
	]
	if _is_cosmic_world():
		radii = [0.0, 14.0, 30.0, 50.0, 76.0, 108.0, 138.0, 166.0, 185.0, 193.0, 198.0, 205.0, outer_r]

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
	var outer_r := 225.0 if _is_cosmic_world() else 360.0
	var ground_inst := MeshInstance3D.new()
	ground_inst.mesh = _build_sculpted_terrain_mesh(outer_r)
	ground_inst.material_override = _stone_floor_mat
	add_child(ground_inst)

	if _is_cosmic_world():
		# Tapered floating astral rock underside
		var under_mesh := CylinderMesh.new()
		under_mesh.top_radius = ArenaMap.ARENA_RADIUS * 0.94
		under_mesh.bottom_radius = ArenaMap.ARENA_RADIUS * 0.45
		under_mesh.height = 28.0
		under_mesh.radial_segments = 24
		var under := MeshInstance3D.new()
		under.mesh = under_mesh
		under.material_override = _stone_dark_mat
		under.position = Vector3(0.0, -19.0, 0.0)
		add_child(under)

		# Brushed bronze fortress parapet rim ring + buttresses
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

	# Surround rim with Tripo Pro sculpted cliff outcrops when available
	var cliff_path := "res://assets/models/env_%s_cliff.glb" % _map_id
	if ResourceLoader.exists(cliff_path):
		var cliff_scn := load(cliff_path) as PackedScene
		if cliff_scn != null:
			var crng := RandomNumberGenerator.new()
			crng.seed = int(_get_planet_palette()["seed"]) + 707
			var cnt := 24
			for i in range(cnt):
				var a := float(i) * (TAU / float(cnt)) + 0.14
				var rad := crng.randf_range(199.0, 208.0) if _is_cosmic_world() else crng.randf_range(198.0, 214.0)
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
	# Multi-tiered monumental Citadel dais
	var tier1 := CylinderMesh.new()
	tier1.top_radius = ArenaMap.CENTER_RADIUS
	tier1.bottom_radius = ArenaMap.CENTER_RADIUS + 2.0
	tier1.height = 0.65
	tier1.radial_segments = 32
	var d1 := MeshInstance3D.new()
	d1.mesh = tier1
	d1.material_override = _stone_floor_mat
	d1.position = Vector3(0.0, 0.325, 0.0)
	add_child(d1)

	var tier2 := CylinderMesh.new()
	tier2.top_radius = 9.5
	tier2.bottom_radius = 11.2
	tier2.height = 1.05
	tier2.radial_segments = 24
	var d2 := MeshInstance3D.new()
	d2.mesh = tier2
	d2.material_override = _stone_dark_mat
	d2.position = Vector3(0.0, 1.18, 0.0)
	add_child(d2)

	# Bronze trim crown around inner altar
	var altar_trim := TorusMesh.new()
	altar_trim.inner_radius = 9.1
	altar_trim.outer_radius = 9.8
	altar_trim.rings = 32
	altar_trim.ring_segments = 8
	var at := MeshInstance3D.new()
	at.mesh = altar_trim
	at.material_override = _bronze_mat
	at.scale = Vector3(1.0, 0.35, 1.0)
	at.position = Vector3(0.0, 1.72, 0.0)
	add_child(at)

	var custom_cit_path := "res://assets/models/citadel_%s.glb" % _map_id
	var has_custom_citadel := ResourceLoader.exists(custom_cit_path)
	if has_custom_citadel:
		var cscn := load(custom_cit_path)
		if cscn is PackedScene:
			var cinst := (cscn as PackedScene).instantiate() as Node3D
			if cinst != null:
				cinst.position = Vector3(0.0, 1.65, 0.0)
				cinst.scale = Vector3(1.65, 1.65, 1.65)
				add_child(cinst)
				_crystal_base_y = 18.8
				_halo_base_y = 17.0
	if not has_custom_citadel:
		var prong_mesh := BoxMesh.new()
		prong_mesh.size = Vector3(1.4, 8.2, 1.6)
		var rib_cap := BoxMesh.new()
		rib_cap.size = Vector3(0.8, 2.0, 3.2)
		for i in range(8):
			var a := float(i) * (TAU / 8.0) + PI * 0.125
			var pnode := MeshInstance3D.new()
			pnode.mesh = prong_mesh
			pnode.material_override = _bronze_mat
			pnode.position = Vector3(cos(a) * 7.2, 5.2, sin(a) * 7.2)
			pnode.rotation.y = -a + PI * 0.5
			pnode.rotation.x = 0.30
			add_child(pnode)
			if i % 2 == 0:
				var rcap := MeshInstance3D.new()
				rcap.mesh = rib_cap
				rcap.material_override = _gold_rune_mat
				rcap.position = Vector3(cos(a) * 5.8, 8.5, sin(a) * 5.8)
				rcap.rotation.y = -a + PI * 0.5
				add_child(rcap)
		_crystal_base_y = 9.2
		_halo_base_y = 8.0

	# Giant Levitating Golden Arcane Crystal at the heart of the arena!
	var cm := PrismMesh.new()
	cm.size = Vector3(3.2, 5.8, 3.2)
	_center_crystal_mat = StandardMaterial3D.new()
	_center_crystal_mat.albedo_color = Color("#fde047")
	_center_crystal_mat.emission_enabled = true
	_center_crystal_mat.emission = Color("#f59e0b")
	_center_crystal_mat.emission_energy_multiplier = 1.85
	_center_crystal_mat.roughness = 0.15
	_center_crystal_mat.metallic = 0.2
	_center_crystal = MeshInstance3D.new()
	_center_crystal.mesh = cm
	_center_crystal.material_override = _center_crystal_mat
	_center_crystal.position = Vector3(0.0, _crystal_base_y, 0.0)
	add_child(_center_crystal)

	# Floating cyan arcane rune halo orbiting the crystal
	var halo_m := TorusMesh.new()
	halo_m.inner_radius = 8.4
	halo_m.outer_radius = 9.1
	halo_m.rings = 36
	halo_m.ring_segments = 8
	_center_outer_halo = MeshInstance3D.new()
	_center_outer_halo.mesh = halo_m
	_center_outer_halo.material_override = _cyan_rune_mat
	_center_outer_halo.scale = Vector3(1.0, 0.22, 1.0)
	_center_outer_halo.position = Vector3(0.0, _halo_base_y, 0.0)
	add_child(_center_outer_halo)

	# Dynamic Center Citadel Capture Ring (outer border of dais)
	var cring_mesh := TorusMesh.new()
	cring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 0.85
	cring_mesh.outer_radius = ArenaMap.CENTER_RADIUS + 0.25
	cring_mesh.rings = 48
	cring_mesh.ring_segments = 10
	_center_ring_mat = StandardMaterial3D.new()
	_center_ring_mat.albedo_color = Color("#facc15")
	_center_ring_mat.emission_enabled = true
	_center_ring_mat.emission = Color("#facc15")
	_center_ring_mat.emission_energy_multiplier = 1.8
	_center_ring = MeshInstance3D.new()
	_center_ring.mesh = cring_mesh
	_center_ring.material_override = _center_ring_mat
	_center_ring.scale = Vector3(1.0, 0.3, 1.0)
	_center_ring.position = Vector3(0.0, 0.68, 0.0)
	add_child(_center_ring)

	# Capture progress inner pulse ring
	var pring_mesh := TorusMesh.new()
	pring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 0.55
	pring_mesh.outer_radius = ArenaMap.CENTER_RADIUS
	pring_mesh.rings = 40
	pring_mesh.ring_segments = 8
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color.WHITE
	pmat.emission_enabled = true
	pmat.emission = Color(0.55, 0.92, 1.0)
	pmat.emission_energy_multiplier = 2.2
	_center_prog_ring = MeshInstance3D.new()
	_center_prog_ring.mesh = pring_mesh
	_center_prog_ring.material_override = pmat
	_center_prog_ring.position = Vector3(0.0, 0.72, 0.0)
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
	pad_mesh.top_radius = 17.5
	pad_mesh.bottom_radius = 18.8
	pad_mesh.height = 0.38
	pad_mesh.radial_segments = 8

	var pad_bronze := TorusMesh.new()
	pad_bronze.inner_radius = 17.2
	pad_bronze.outer_radius = 18.0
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
		if not _has_pbr_terrain:
			var pad := MeshInstance3D.new()
			pad.mesh = pad_mesh
			pad.material_override = _stone_dark_mat
			pad.position = Vector3(cp.x, 0.19, cp.y)
			add_child(pad)

		var pb := MeshInstance3D.new()
		pb.mesh = pad_bronze
		pb.material_override = _bronze_mat
		pb.scale = Vector3(1.0, 0.24, 1.0)
		pb.position = Vector3(cp.x, 0.12 if _has_pbr_terrain else 0.40, cp.y)
		add_child(pb)

		var pcol: Color = FactionData.PLAYER_COLORS[int(b["player_id"])]["color"]
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = pcol
		rmat.emission_enabled = true
		rmat.emission = pcol
		rmat.emission_energy_multiplier = 1.5

		var tring := TorusMesh.new()
		tring.inner_radius = 15.2
		tring.outer_radius = 15.9
		tring.rings = 28
		tring.ring_segments = 8
		var tmesh := MeshInstance3D.new()
		tmesh.mesh = tring
		tmesh.material_override = rmat
		tmesh.scale = Vector3(1.0, 0.22, 1.0)
		tmesh.position = Vector3(cp.x, 0.10 if _has_pbr_terrain else 0.40, cp.y)
		add_child(tmesh)

		# Sculpted Base Entrance Braziers + warm gate point light
		if brazier_scn != null:
			var gate_center := dir * 144.0
			for side: float in [-1.0, 1.0]:
				var bp := gate_center + perp * (7.2 * side)
				var brz := brazier_scn.instantiate() as Node3D
				if brz != null:
					brz.position = Vector3(bp.x, 0.0, bp.y)
					brz.rotation.y = yaw
					brz.scale = Vector3(1.25, 1.25, 1.25)
					add_child(brz)
			var gate_light := OmniLight3D.new()
			gate_light.position = Vector3(gate_center.x, 5.2, gate_center.y)
			gate_light.light_color = pal["rune1_em"]
			gate_light.light_energy = 1.25
			gate_light.omni_range = 24.0
			gate_light.omni_attenuation = 1.2
			add_child(gate_light)

		# Forward Outpost Relay pad marker
		var op: Vector2 = b["outpost_pos"]
		var oring := TorusMesh.new()
		oring.inner_radius = 3.4
		oring.outer_radius = 3.9
		oring.rings = 20
		oring.ring_segments = 8
		var omesh := MeshInstance3D.new()
		omesh.mesh = oring
		omesh.material_override = rmat
		omesh.scale = Vector3(1.0, 0.22, 1.0)
		omesh.position = Vector3(op.x, 0.08 if _has_pbr_terrain else 0.18, op.y)
		add_child(omesh)

func _build_moat_bridges_and_landmarks(sim: GolemSim) -> void:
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

	var rail_m := BoxMesh.new()
	rail_m.size = Vector3(0.90, 1.0, 20.2)
	var deck_trim := BoxMesh.new()
	deck_trim.size = Vector3(0.36, 1.12, 19.8)
	var curb_cap := CylinderMesh.new()
	curb_cap.top_radius = 0.95
	curb_cap.bottom_radius = 1.15
	curb_cap.height = 1.8
	curb_cap.radial_segments = 8

	for b in sim.map.bases:
		var dir: Vector2 = b["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var yaw := atan2(dir.x, dir.y)
		var b_center := dir * 58.0

		# Raised sculpted stone & rune bridge railings spanning the planet moat (r=48..68)
		for side: float in [-1.0, 1.0]:
			var rp := b_center + perp * (10.5 * side)
			var rail := MeshInstance3D.new()
			rail.mesh = rail_m
			rail.material_override = _bronze_mat
			rail.position = Vector3(rp.x, 0.50, rp.y)
			rail.rotation.y = yaw
			add_child(rail)

			var gstrip := MeshInstance3D.new()
			gstrip.mesh = deck_trim
			gstrip.material_override = _gold_rune_mat
			gstrip.position = Vector3(rp.x, 0.56, rp.y)
			gstrip.rotation.y = yaw
			add_child(gstrip)

			for end_s: float in [-1.0, 1.0]:
				var post := MeshInstance3D.new()
				post.mesh = curb_cap
				post.material_override = _bronze_mat
				var ep := rp + dir * (10.0 * end_s)
				post.position = Vector3(ep.x, 0.90, ep.y)
				add_child(post)

		# Monumental Tripo Biome Gateway Arch framing every outer bridge entrance!
		var arch_p := dir * 71.2
		if arch_scn != null:
			var ainst := arch_scn.instantiate() as Node3D
			if ainst != null:
				ainst.position = Vector3(arch_p.x, 0.0, arch_p.y)
				ainst.rotation.y = yaw + arch_yaw_off
				ainst.scale = Vector3(arch_scale, arch_scale, arch_scale)
				add_child(ainst)
		else:
			var col_m := BoxMesh.new()
			col_m.size = Vector3(1.8, 9.6, 2.2)
			for side: float in [-1.0, 1.0]:
				var cp2 := arch_p + perp * (9.8 * side)
				var col := MeshInstance3D.new()
				col.mesh = col_m
				col.material_override = _bronze_mat
				col.position = Vector3(cp2.x, 4.8, cp2.y)
				col.rotation.y = yaw
				add_child(col)
			var lintel_m := BoxMesh.new()
			lintel_m.size = Vector3(21.6, 1.6, 2.5)
			var lin := MeshInstance3D.new()
			lin.mesh = lintel_m
			lin.material_override = _gold_rune_mat
			lin.position = Vector3(arch_p.x, 9.8, arch_p.y)
			lin.rotation.y = yaw
			add_child(lin)

	# Wilds Glade & Elite Alcove Runic Sanctuary Rings + Perimeter Braziers
	var glade_ring_m := TorusMesh.new()
	glade_ring_m.inner_radius = 10.42
	glade_ring_m.outer_radius = 10.65
	glade_ring_m.rings = 36
	glade_ring_m.ring_segments = 6

	var pal_gl := _get_planet_palette()
	var wilds_glade_mat := StandardMaterial3D.new()
	var wg_col: Color = (pal_gl["rune2"] as Color).lerp(Color("#f59e0b"), 0.55)
	wilds_glade_mat.albedo_color = Color(wg_col.r, wg_col.g, wg_col.b, 0.30)
	wilds_glade_mat.emission_enabled = true
	wilds_glade_mat.emission = wg_col
	wilds_glade_mat.emission_energy_multiplier = 0.55
	wilds_glade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var elite_glade_mat := StandardMaterial3D.new()
	elite_glade_mat.albedo_color = Color(0.88, 0.45, 0.98, 0.38)
	elite_glade_mat.emission_enabled = true
	elite_glade_mat.emission = Color("#e879f9")
	elite_glade_mat.emission_energy_multiplier = 0.78
	elite_glade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var brazier_p := "res://assets/models/env_%s_brazier.glb" % _map_id
	var br_scn: PackedScene = load(brazier_p) as PackedScene if ResourceLoader.exists(brazier_p) else null

	for site in sim.map.creep_sites:
		var sp: Vector2 = site["pos"]
		var is_el := str(site["tier"]) == "elite"
		var gm := MeshInstance3D.new()
		gm.mesh = glade_ring_m
		gm.material_override = elite_glade_mat if is_el else wilds_glade_mat
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gm.scale = Vector3(1.0, 0.08, 1.0)
		gm.position = Vector3(sp.x, 0.04, sp.y)
		add_child(gm)
		if br_scn != null:
			var ang: float = float(site["angle"])
			var perp := Vector2(-sin(ang), cos(ang))
			for side: float in [-1.0, 1.0]:
				var bp := sp + perp * 11.4 * side
				var bri := br_scn.instantiate() as Node3D
				if bri != null:
					bri.position = Vector3(bp.x, 0.0, bp.y)
					bri.scale = Vector3(1.15, 1.15, 1.15)
					add_child(bri)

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
			home = Vector2(cos(ma), sin(ma)) * crng.randf_range(128.0, 146.0)
		else:
			var ma := float(sim.map.bases[i % 8]["angle"]) + PI * 0.125 + crng.randf_range(-0.14, 0.14)
			home = Vector2(cos(ma), sin(ma)) * crng.randf_range(82.0, 102.0)

		var root := Node3D.new()
		var body := Node3D.new()
		root.add_child(body)
		root.position = Vector3(home.x, 0.12, home.y)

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

	for obs in sim.map.obstacles:
		var p: Vector2 = obs["pos"]
		var rad: float = float(obs.get("radius", ArenaMap.PILLAR_RADIUS))
		var yaw: float = float(obs.get("yaw", p_rng.randf_range(0.0, TAU)))
		var okind: String = str(obs.get("kind", "pillar"))
		var def_key := "env_%s_choke" % _map_id if (okind == "choke_wall" or okind == "choke") else "pillar_%s" % _map_id
		var mkey: String = str(obs.get("model_key", def_key))

		if not obs_cache.has(mkey):
			var mp := "res://assets/models/%s.glb" % mkey
			obs_cache[mkey] = load(mp) as PackedScene if ResourceLoader.exists(mp) else null
		var scn: PackedScene = obs_cache.get(mkey, null)

		if scn != null:
			var oinst := scn.instantiate() as Node3D
			if oinst != null:
				oinst.position = Vector3(p.x, 0.0, p.y)
				oinst.rotation.y = yaw
				if okind == "choke_wall" or okind == "choke":
					oinst.scale = Vector3(1.45, 1.35, 1.25)
				else:
					var s := rad / 3.4
					oinst.scale = Vector3(s, s, s)
				add_child(oinst)
				continue

		# Fallback procedural obstacle when custom .glb is not yet authored (9B maps)
		if okind == "choke":
			var cw := BoxMesh.new()
			cw.size = Vector3(rad * 1.75, 3.6, rad * 0.95)
			var cm := MeshInstance3D.new()
			cm.mesh = cw
			cm.material_override = _stone_dark_mat
			cm.position = Vector3(p.x, 1.8, p.y)
			cm.rotation.y = yaw
			add_child(cm)

			var ctrim := BoxMesh.new()
			ctrim.size = Vector3(rad * 1.82, 0.35, rad * 1.0)
			var ctm := MeshInstance3D.new()
			ctm.mesh = ctrim
			ctm.material_override = _bronze_mat
			ctm.position = Vector3(p.x, 3.65, p.y)
			ctm.rotation.y = yaw
			add_child(ctm)
			continue

		var bs := MeshInstance3D.new()
		bs.mesh = base_m
		bs.material_override = _bronze_mat
		bs.position = Vector3(p.x, 0.55, p.y)
		add_child(bs)

		var sh := MeshInstance3D.new()
		sh.mesh = shaft_m
		sh.material_override = _stone_dark_mat
		sh.position = Vector3(p.x, 1.0 + shaft_m.height * 0.5, p.y)
		add_child(sh)

		var gl := MeshInstance3D.new()
		gl.mesh = glow_collar
		gl.material_override = _cyan_rune_mat
		gl.position = Vector3(p.x, 1.0 + shaft_m.height * 0.78, p.y)
		add_child(gl)

		var cr := MeshInstance3D.new()
		cr.mesh = crown_m
		cr.material_override = _bronze_mat
		cr.position = Vector3(p.x, 1.0 + shaft_m.height + crown_m.height * 0.4, p.y)
		add_child(cr)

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
				var dist := rng.randf_range(228.0, 290.0)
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
		var dist := rng.randf_range(225.0, 275.0)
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
	if sim.center_owner_id >= 0:
		ccol = sim.players[sim.center_owner_id].color
	_center_ring_mat.albedo_color = ccol
	_center_ring_mat.emission = ccol
	_center_ring_mat.emission_energy_multiplier = 1.5 + sin(_clock * 3.0) * 0.45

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
		croot.position = Vector3(cpos.x, 0.10, cpos.y)
		cbody.rotation.y = float(c["yaw"])
		var hop_spd := 14.0 if flee_t > 0.0 else 6.0
		cbody.position.y = absf(sin(_clock * hop_spd + float(c["phase"]))) * (0.35 if flee_t > 0.0 else 0.12)

	# Human rally beacon
	var human := sim.players[sim.human_slot]
	_rally_beacon.visible = human.alive
	_rally_beacon.position = Vector3(human.rally_pos.x, 0.0, human.rally_pos.y)
	_rally_beacon.rotation.y = _clock * 1.4
