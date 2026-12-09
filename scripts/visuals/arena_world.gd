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

func _is_cosmic_world() -> bool:
	return _map_id == "vaelora" or _map_id == "null_threshold"

func _terrain_height(pos2: Vector2) -> float:
	var r := pos2.length()
	if r <= 96.5:
		return 0.0
	if _is_cosmic_world():
		if r <= 100.5:
			return lerpf(0.0, -1.8, (r - 96.5) / 4.0)
		return -1.8 - pow((r - 100.5) / 14.0, 1.3) * 16.0
	# Grounded planetary canyon / caldera wall topology: keeps r < 118m gentle for camera clearance,
	# rising into sculpted 18-32m caldera cliffs past r = 135m
	var ang := atan2(pos2.y, pos2.x)
	var ridge := sin(ang * 8.0 + 0.35) * 0.35 + sin(ang * 13.0 - 1.1) * 0.25 + cos(ang * 5.0 + 0.8) * 0.40
	var strata := sin(r * 0.09 + ang * 4.0) * 0.5 + 0.5
	var t := clampf((r - 96.5) / 138.0, 0.0, 1.0)
	var base_climb := pow(t, 1.55) * 31.0
	var local_crag := clampf((r - 100.0) / 36.0, 0.0, 1.0) * (ridge * 4.8 + strata * 3.6)
	var rim_lip := sin(clampf((r - 96.5) / 7.5, 0.0, 1.0) * PI) * 1.4
	return maxf(0.0, base_climb + local_crag + rim_lip)

func build_arena(sim: GolemSim) -> void:
	for c in get_children():
		c.queue_free()
	_floating_spires.clear()
	_weather_pts.clear()
	_weather_mm = null
	_citadel_light = null
	_has_pbr_terrain = false
	_map_id = sim.map.map_id

	_init_sanctuary_materials()
	_setup_lighting_and_sky()
	_build_island_and_parapet(sim)
	_build_center_citadel()
	_build_lanes_and_bases(sim)
	_build_obstacles(sim)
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
	sun.directional_shadow_max_distance = 340.0
	sun.rotation_degrees = Vector3(-42.0, 36.0, 0.0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = pal["fill"]
	fill.light_energy = 0.45
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-30.0, -142.0, 0.0)
	add_child(fill)

	_citadel_light = OmniLight3D.new()
	_citadel_light.position = Vector3(0.0, 14.0, 0.0)
	_citadel_light.light_color = pal["rune1_em"]
	_citadel_light.light_energy = 1.05
	_citadel_light.omni_range = 34.0
	_citadel_light.omni_attenuation = 1.1
	add_child(_citadel_light)

func _build_sculpted_terrain_mesh(outer_r: float) -> ArrayMesh:
	var segs := 96
	var radii: Array[float] = [
		0.0, 8.0, 16.0, 28.0, 42.0, 56.0, 70.0, 82.0, 91.0, 96.5,
		98.5, 102.0, 108.0, 118.0, 134.0, 156.0, 184.0, 212.0, outer_r,
	]
	if _is_cosmic_world():
		radii = [0.0, 10.0, 24.0, 40.0, 56.0, 72.0, 84.0, 92.0, 96.5, 99.0, 102.5, outer_r]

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
	var outer_r := 112.0 if _is_cosmic_world() else 238.0
	var ground_inst := MeshInstance3D.new()
	ground_inst.mesh = _build_sculpted_terrain_mesh(outer_r)
	ground_inst.material_override = _stone_floor_mat
	add_child(ground_inst)

	if _is_cosmic_world():
		# Tapered floating astral rock underside
		var under_mesh := CylinderMesh.new()
		under_mesh.top_radius = ArenaMap.ARENA_RADIUS * 0.93
		under_mesh.bottom_radius = ArenaMap.ARENA_RADIUS * 0.46
		under_mesh.height = 18.0
		under_mesh.radial_segments = 16
		var under := MeshInstance3D.new()
		under.mesh = under_mesh
		under.material_override = _stone_dark_mat
		under.position = Vector3(0.0, -14.0, 0.0)
		add_child(under)

		# Brushed bronze fortress parapet rim ring + buttresses
		var rim_mesh := TorusMesh.new()
		rim_mesh.inner_radius = ArenaMap.ARENA_RADIUS - 1.5
		rim_mesh.outer_radius = ArenaMap.ARENA_RADIUS + 0.5
		rim_mesh.rings = 32
		rim_mesh.ring_segments = 10
		var rim := MeshInstance3D.new()
		rim.mesh = rim_mesh
		rim.material_override = _bronze_mat
		rim.scale = Vector3(1.0, 0.36, 1.0)
		rim.position = Vector3(0.0, 0.24, 0.0)
		add_child(rim)

		var buttress_mesh := BoxMesh.new()
		buttress_mesh.size = Vector3(2.8, 9.0, 2.2)
		var slit_mesh := BoxMesh.new()
		slit_mesh.size = Vector3(0.45, 5.4, 2.35)
		for i in range(16):
			var a := float(i) * (TAU / 16.0)
			var pos := Vector2(cos(a), sin(a)) * (ArenaMap.ARENA_RADIUS - 0.6)
			var bt := MeshInstance3D.new()
			bt.mesh = buttress_mesh
			bt.material_override = _bronze_mat
			bt.position = Vector3(pos.x, -3.4, pos.y)
			bt.rotation.y = atan2(pos.x, pos.y)
			add_child(bt)

			var sl := MeshInstance3D.new()
			sl.mesh = slit_mesh
			sl.material_override = _gold_rune_mat
			sl.position = Vector3(pos.x, -3.8, pos.y)
			sl.rotation.y = atan2(pos.x, pos.y)
			add_child(sl)

	# Surround rim with Tripo Pro sculpted cliff outcrops when available
	var cliff_path := "res://assets/models/env_%s_cliff.glb" % _map_id
	if ResourceLoader.exists(cliff_path):
		var cliff_scn := load(cliff_path) as PackedScene
		if cliff_scn != null:
			var crng := RandomNumberGenerator.new()
			crng.seed = int(_get_planet_palette()["seed"]) + 707
			var cnt := 16
			for i in range(cnt):
				var a := float(i) * (TAU / float(cnt)) + 0.19
				var rad := crng.randf_range(99.5, 104.5) if _is_cosmic_world() else crng.randf_range(99.0, 108.0)
				var p2 := Vector2(cos(a), sin(a)) * rad
				var cl := cliff_scn.instantiate() as Node3D
				if cl != null:
					var base_y := -5.8 if _is_cosmic_world() else (_terrain_height(p2) - 1.2)
					cl.position = Vector3(p2.x, base_y, p2.y)
					cl.rotation.y = atan2(-p2.x, -p2.y) + crng.randf_range(-0.45, 0.45)
					var sc := crng.randf_range(0.95, 1.38)
					cl.scale = Vector3(sc, sc * crng.randf_range(0.88, 1.18), sc)
					add_child(cl)

func _build_center_citadel() -> void:
	# Multi-tiered circular temple dais matching arena_hero.png
	var tier1 := CylinderMesh.new()
	tier1.top_radius = ArenaMap.CENTER_RADIUS
	tier1.bottom_radius = ArenaMap.CENTER_RADIUS + 1.4
	tier1.height = 0.55
	tier1.radial_segments = 24
	var d1 := MeshInstance3D.new()
	d1.mesh = tier1
	d1.material_override = _stone_floor_mat
	d1.position = Vector3(0.0, 0.275, 0.0)
	add_child(d1)

	var tier2 := CylinderMesh.new()
	tier2.top_radius = 6.2
	tier2.bottom_radius = 7.2
	tier2.height = 0.75
	tier2.radial_segments = 20
	var d2 := MeshInstance3D.new()
	d2.mesh = tier2
	d2.material_override = _stone_dark_mat
	d2.position = Vector3(0.0, 0.92, 0.0)
	add_child(d2)

	# Bronze trim crown around inner altar
	var altar_trim := TorusMesh.new()
	altar_trim.inner_radius = 5.9
	altar_trim.outer_radius = 6.45
	altar_trim.rings = 28
	altar_trim.ring_segments = 8
	var at := MeshInstance3D.new()
	at.mesh = altar_trim
	at.material_override = _bronze_mat
	at.scale = Vector3(1.0, 0.35, 1.0)
	at.position = Vector3(0.0, 1.32, 0.0)
	add_child(at)

	# Probe custom Tripo 3D Homeworld Citadel monument first; otherwise sculpted 8-arch temple
	var custom_cit_path := "res://assets/models/citadel_%s.glb" % _map_id
	var has_custom_citadel := ResourceLoader.exists(custom_cit_path)
	if has_custom_citadel:
		var cscn := load(custom_cit_path)
		if cscn is PackedScene:
			var cinst := (cscn as PackedScene).instantiate() as Node3D
			if cinst != null:
				cinst.position = Vector3(0.0, 1.25, 0.0)
				add_child(cinst)
				_crystal_base_y = 12.6
				_halo_base_y = 11.4
	if not has_custom_citadel:
		var prong_mesh := BoxMesh.new()
		prong_mesh.size = Vector3(0.95, 5.8, 1.15)
		var rib_cap := BoxMesh.new()
		rib_cap.size = Vector3(0.55, 1.4, 2.2)
		for i in range(8):
			var a := float(i) * (TAU / 8.0) + PI * 0.125
			var pnode := MeshInstance3D.new()
			pnode.mesh = prong_mesh
			pnode.material_override = _bronze_mat
			pnode.position = Vector3(cos(a) * 4.8, 3.6, sin(a) * 4.8)
			pnode.rotation.y = -a + PI * 0.5
			pnode.rotation.x = 0.30
			add_child(pnode)
			if i % 2 == 0:
				var rcap := MeshInstance3D.new()
				rcap.mesh = rib_cap
				rcap.material_override = _gold_rune_mat
				rcap.position = Vector3(cos(a) * 3.8, 5.9, sin(a) * 3.8)
				rcap.rotation.y = -a + PI * 0.5
				add_child(rcap)
		_crystal_base_y = 6.2
		_halo_base_y = 5.4

	# Giant Levitating Golden Arcane Crystal at the heart of the arena!
	var cm := PrismMesh.new()
	cm.size = Vector3(2.4, 4.4, 2.4)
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
	halo_m.inner_radius = 5.4
	halo_m.outer_radius = 5.85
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
	cring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 0.65
	cring_mesh.outer_radius = ArenaMap.CENTER_RADIUS + 0.15
	cring_mesh.rings = 40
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
	_center_ring.position = Vector3(0.0, 0.58, 0.0)
	add_child(_center_ring)

	# Capture progress inner pulse ring
	var pring_mesh := TorusMesh.new()
	pring_mesh.inner_radius = ArenaMap.CENTER_RADIUS - 0.45
	pring_mesh.outer_radius = ArenaMap.CENTER_RADIUS
	pring_mesh.rings = 32
	pring_mesh.ring_segments = 8
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color.WHITE
	pmat.emission_enabled = true
	pmat.emission = Color(0.55, 0.92, 1.0)
	pmat.emission_energy_multiplier = 2.2
	_center_prog_ring = MeshInstance3D.new()
	_center_prog_ring.mesh = pring_mesh
	_center_prog_ring.material_override = pmat
	_center_prog_ring.position = Vector3(0.0, 0.62, 0.0)
	_center_prog_ring.visible = false
	add_child(_center_prog_ring)

func _build_lanes_and_bases(sim: GolemSim) -> void:
	var lane_len := ArenaMap.BASE_RING_RADIUS - ArenaMap.CENTER_RADIUS - 7.5
	var lane_slab := BoxMesh.new()
	lane_slab.size = Vector3(8.2, 0.16, lane_len)
	var border_bar := BoxMesh.new()
	border_bar.size = Vector3(0.45, 0.24, lane_len)
	var rune_strip := BoxMesh.new()
	rune_strip.size = Vector3(0.42, 0.18, lane_len)

	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = 11.4
	pad_mesh.bottom_radius = 12.2
	pad_mesh.height = 0.34
	pad_mesh.radial_segments = 8

	var pad_bronze := TorusMesh.new()
	pad_bronze.inner_radius = 11.1
	pad_bronze.outer_radius = 11.65
	pad_bronze.rings = 16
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
			# Procedural fallback causeways for unbaked 9B maps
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
				var cpos: Vector2 = mid + perp * (4.1 * side)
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
			pad.position = Vector3(cp.x, 0.17, cp.y)
			add_child(pad)

		var pb := MeshInstance3D.new()
		pb.mesh = pad_bronze
		pb.material_override = _bronze_mat
		pb.scale = Vector3(1.0, 0.24, 1.0)
		pb.position = Vector3(cp.x, 0.12 if _has_pbr_terrain else 0.36, cp.y)
		add_child(pb)

		var pcol: Color = FactionData.PLAYER_COLORS[int(b["player_id"])]["color"]
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = pcol
		rmat.emission_enabled = true
		rmat.emission = pcol
		rmat.emission_energy_multiplier = 1.5

		var tring := TorusMesh.new()
		tring.inner_radius = 9.4
		tring.outer_radius = 9.85
		tring.rings = 24
		tring.ring_segments = 8
		var tmesh := MeshInstance3D.new()
		tmesh.mesh = tring
		tmesh.material_override = rmat
		tmesh.scale = Vector3(1.0, 0.22, 1.0)
		tmesh.position = Vector3(cp.x, 0.10 if _has_pbr_terrain else 0.36, cp.y)
		add_child(tmesh)

		# Sculpted Base Entrance Braziers + warm gate point light
		if brazier_scn != null:
			var gate_center := dir * 70.5
			for side: float in [-1.0, 1.0]:
				var bp := gate_center + perp * (5.6 * side)
				var brz := brazier_scn.instantiate() as Node3D
				if brz != null:
					brz.position = Vector3(bp.x, 0.0, bp.y)
					brz.rotation.y = yaw
					add_child(brz)
			var gate_light := OmniLight3D.new()
			gate_light.position = Vector3(gate_center.x, 4.2, gate_center.y)
			gate_light.light_color = pal["rune1_em"]
			gate_light.light_energy = 1.15
			gate_light.omni_range = 19.0
			gate_light.omni_attenuation = 1.2
			add_child(gate_light)

		# Forward Outpost Relay pad marker
		var op: Vector2 = b["outpost_pos"]
		var oring := TorusMesh.new()
		oring.inner_radius = 2.5
		oring.outer_radius = 2.9
		oring.rings = 18
		oring.ring_segments = 8
		var omesh := MeshInstance3D.new()
		omesh.mesh = oring
		omesh.material_override = rmat
		omesh.scale = Vector3(1.0, 0.22, 1.0)
		omesh.position = Vector3(op.x, 0.08 if _has_pbr_terrain else 0.18, op.y)
		add_child(omesh)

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
		var mkey: String = str(obs.get("model_key", "pillar_%s" % _map_id))

		if not obs_cache.has(mkey):
			var mp := "res://assets/models/%s.glb" % mkey
			obs_cache[mkey] = load(mp) as PackedScene if ResourceLoader.exists(mp) else null
		var scn: PackedScene = obs_cache.get(mkey, null)

		if scn != null:
			var oinst := scn.instantiate() as Node3D
			if oinst != null:
				oinst.position = Vector3(p.x, 0.0, p.y)
				oinst.rotation.y = yaw
				if okind == "choke":
					oinst.scale = Vector3(1.55, 1.08, 1.15)
				else:
					var s := rad / ArenaMap.PILLAR_RADIUS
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
			for i in range(12):
				var a := float(i) * (TAU / 12.0) + 0.08
				var dist := rng.randf_range(120.0, 160.0)
				var p2 := Vector2(cos(a) * dist, sin(a) * dist)
				var cl := cliff_scn.instantiate() as Node3D
				if cl != null:
					cl.position = Vector3(p2.x, _terrain_height(p2) - 2.0, p2.y)
					cl.rotation.y = atan2(-p2.x, -p2.y) + rng.randf_range(-0.5, 0.5)
					var sc := rng.randf_range(1.65, 2.55)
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

	for i in range(10):
		var a := float(i) * (TAU / 10.0) + 0.18
		var dist := rng.randf_range(124.0, 152.0)
		var base_y := rng.randf_range(-14.0, 4.0)
		var root := Node3D.new()
		root.position = Vector3(cos(a) * dist, base_y, sin(a) * dist)
		var sc := rng.randf_range(0.95, 1.55)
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

	# Human rally beacon
	var human := sim.players[sim.human_slot]
	_rally_beacon.visible = human.alive
	_rally_beacon.position = Vector3(human.rally_pos.x, 0.0, human.rally_pos.y)
	_rally_beacon.rotation.y = _clock * 1.4
