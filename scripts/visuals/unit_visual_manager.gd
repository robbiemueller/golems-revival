class_name UnitVisualManager
extends Node3D

# Automatically loads any Tripo/Blender .glb dropped into res://assets/models/<kind>.glb!
var _custom_scenes: Dictionary = {}
var _unit_nodes: Dictionary = {} # id -> {root, body, sel_ring, core_crystal, owner_mat}
var _proj_nodes: Dictionary = {} # id -> MeshInstance3D
var _vfx_rings: Array[Dictionary] = []
var _vfx_beams: Array[Dictionary] = []
var _vfx_shards: Array[Dictionary] = []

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
var _evo_mats: Dictionary = {} # tag -> StandardMaterial3D
var _proj_mesh: SphereMesh
var _proj_bolt_mesh: BoxMesh
var _proj_lance_mesh: BoxMesh
var _proj_orb_mesh: PrismMesh
var _shard_mesh: BoxMesh
var _beam_mesh: BoxMesh
var _ring_mesh: TorusMesh
var _base_ring_mesh: TorusMesh
var _gold_ring_mat: StandardMaterial3D
var _debuff_mats: Dictionary = {}
var _clock: float = 0.0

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
	_sel_ring_mat.albedo_color = Color("#ffffff")
	_sel_ring_mat.emission_enabled = true
	_sel_ring_mat.emission = Color("#ffffff")
	_sel_ring_mat.emission_energy_multiplier = 2.6

	_gold_ring_mat = StandardMaterial3D.new()
	_gold_ring_mat.albedo_color = Color("#facc15")
	_gold_ring_mat.emission_enabled = true
	_gold_ring_mat.emission = Color("#facc15")
	_gold_ring_mat.emission_energy_multiplier = 1.85
	_gold_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gold_ring_mat.albedo_color.a = 0.88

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

		# Crisp grounded player-color base ring (visible even zoomed far out!)
		var ring_m := StandardMaterial3D.new()
		ring_m.albedo_color = col
		ring_m.emission_enabled = true
		ring_m.emission = col
		ring_m.emission_energy_multiplier = 1.15
		ring_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_m.albedo_color.a = 0.72
		_team_ring_mats.append(ring_m)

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
	_ring_mesh.inner_radius = 0.82
	_ring_mesh.outer_radius = 1.0
	_ring_mesh.rings = 20
	_ring_mesh.ring_segments = 8

	_base_ring_mesh = TorusMesh.new()
	_base_ring_mesh.inner_radius = 0.62
	_base_ring_mesh.outer_radius = 0.92
	_base_ring_mesh.rings = 18
	_base_ring_mesh.ring_segments = 6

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
	for key_raw in probe_keys.keys():
		var mkey: String = str(key_raw)
		var path := "res://assets/models/%s.glb" % mkey
		if ResourceLoader.exists(path):
			var scn := load(path)
			if scn is PackedScene:
				_custom_scenes[mkey] = scn

func clear_all() -> void:
	for rec in _unit_nodes.values():
		(rec["root"] as Node3D).queue_free()
	_unit_nodes.clear()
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

func add_ground_ping(world_pos: Vector2, color: Color) -> void:
	_spawn_ring(world_pos, color, 1.45, 0.14, 0.40)
	_spawn_ring(world_pos, color.lightened(0.35), 0.22, 1.25, 0.34)
	_spawn_shards(world_pos, color.lightened(0.2), 3, 0.55)

func ingest_events(events: Array[Dictionary]) -> void:
	for ev in events:
		match ev.get("type", ""):
			"hit":
				var r := maxf(0.75, float(ev["radius"]))
				_spawn_ring(ev["pos"], ev["color"], 0.2, r, 0.28 if ev["style"] == "blast" else 0.18)
				_spawn_shards(ev["pos"], ev["color"], 4 if ev["style"] == "blast" else 2, 0.85 if ev["style"] == "blast" else 0.6)
			"unit_died":
				var is_big: bool = bool(ev.get("is_hero", false)) or bool(ev.get("is_structure", false))
				var r := 4.5 if ev["is_structure"] else maxf(1.0, float(ev["radius"]) * (3.0 if ev.get("is_hero", false) else 2.1))
				_spawn_ring(ev["pos"], ev["color"], 0.3, r, 0.58 if is_big else 0.34)
				_spawn_shards(ev["pos"], Color("#facc15") if bool(ev.get("is_hero", false)) else ev["color"], 12 if is_big else 5, 1.45 if is_big else 0.9)
			"core_destroyed":
				_spawn_ring(ev["pos"], Color("#ff4d5e"), 0.5, 9.5, 0.85)
				_spawn_shards(ev["pos"], Color("#ff4d5e"), 16, 1.8)
			"hero_respawned":
				_spawn_ring(ev["pos"], Color("#facc15"), 0.4, 5.2, 0.65)
				_spawn_shards(ev["pos"], Color("#facc15"), 10, 1.2)
			"deity_proc":
				_spawn_ring(ev["pos"], ev.get("color", Color("#34d399")), 0.4, 4.6, 0.48)
			"chain_arc":
				_spawn_beam(ev["from"], ev["to"], ev.get("color", Color("#38bdf8")))

func _spawn_shards(pos: Vector2, col: Color, count: int, speed_scale: float) -> void:
	if _vfx_shards.size() >= 160:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col.lightened(0.25)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.6
	for _k in range(mini(count, 165 - _vfx_shards.size())):
		var m := MeshInstance3D.new()
		m.mesh = _shard_mesh
		m.material_override = mat
		var a := randf_range(0.0, TAU)
		var spd := randf_range(3.2, 8.8) * speed_scale
		var vy := randf_range(4.5, 10.5) * speed_scale
		var sc := randf_range(0.6, 1.35) * (0.75 + speed_scale * 0.35)
		m.position = Vector3(pos.x, 0.9, pos.y)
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
	var mid := (from_p + to_p) * 0.5
	m.position = Vector3(mid.x, 1.35, mid.y)
	m.rotation.y = atan2(delta.x, delta.y)
	m.scale = Vector3(1.0, 1.0, dist)
	add_child(m)
	_vfx_beams.append({"node": m, "mat": mat, "age": 0.0, "dur": 0.22})

func _spawn_ring(pos: Vector2, col: Color, start_r: float, end_r: float, dur: float) -> void:
	if _vfx_rings.size() > 48:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, 0.65)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.45
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var m := MeshInstance3D.new()
	m.mesh = _ring_mesh
	m.material_override = mat
	m.position = Vector3(pos.x, 0.22, pos.y)
	m.scale = Vector3(start_r, 0.25, start_r)
	add_child(m)

	_vfx_rings.append({
		"node": m, "mat": mat, "start": start_r, "end": end_r, "age": 0.0, "dur": dur,
	})

func sync_visuals(sim: GolemSim, alpha: float, dt: float, selected_ids: Dictionary) -> void:
	_clock += dt
	var alive_ids := {}

	for u in sim.units:
		if not u.alive:
			continue
		alive_ids[u.id] = true
		var rec: Dictionary
		if _unit_nodes.has(u.id):
			rec = _unit_nodes[u.id]
		else:
			var skin_id := sim.players[u.owner].hero_skin if u.is_hero else "monolith"
			rec = _create_unit_node(u, skin_id)
			_unit_nodes[u.id] = rec

		var root: Node3D = rec["root"]
		var body: Node3D = rec["body"]
		var sel_ring: MeshInstance3D = rec["sel_ring"]

		var p2 := u.prev_pos.lerp(u.pos, alpha)
		root.position = Vector3(p2.x, 0.12, p2.y)
		if not u.is_structure:
			body.rotation.y = u.facing
			var walking := u.vel.length_squared() > 0.65
			var walk_phase := _clock * 12.0 + float(u.id) * 0.7
			var bob := absf(sin(walk_phase)) * 0.16 if walking else sin(_clock * 2.4 + float(u.id)) * 0.028
			var lunge := sin((u.attack_anim / 0.22) * PI) * 0.26 if u.attack_anim > 0.0 else 0.0
			body.position = Vector3(0.0, bob, lunge)
			body.rotation.z = sin(walk_phase) * 0.08 if walking else 0.0
			body.rotation.x = 0.09 if walking else (-0.12 * sin((u.attack_anim / 0.22) * PI) if u.attack_anim > 0.0 else 0.0)
			var recoil := 1.0 + (u.flash_timer * 0.55 if u.flash_timer > 0.0 else 0.0) + (sin((u.attack_anim / 0.22) * PI) * 0.08 if u.attack_anim > 0.0 else 0.0)
			if u.is_hero:
				var hb := sim.players[u.owner].hero_build
				var hsc := (1.0 + hb.scale_bonus) * recoil
				body.scale = Vector3(hsc, hsc, hsc)
				_sync_hero_evolutions(rec, u.owner, hb)
			else:
				var sc := minf(1.32, 0.88 + float(u.tier - 1) * 0.07) * recoil
				body.scale = Vector3(sc, sc, sc)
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
			var anim_p: AnimationPlayer = rec.get("anim_player", null)
			if anim_p != null:
				_update_anim_state(anim_p, walking, u.attack_anim > 0.0)
		else:
			var crystal: Node3D = rec["crystal"]
			if crystal != null:
				if u.model_key.begins_with("meridian_"):
					# Mechanical: slow radar/turret sweep, no floating bob
					crystal.rotation.y = sin(_clock * 0.6 + float(u.id)) * 1.1
				else:
					crystal.rotation.y = _clock * 1.6
					crystal.position.y = float(rec["crystal_y"]) + sin(_clock * 2.8 + float(u.id)) * 0.22

		# Selection ring visibility
		sel_ring.visible = selected_ids.has(u.id)

		# Subtle hit flash tint on primary mesh if damaged
		var primary: MeshInstance3D = rec["primary"]
		if primary != null:
			primary.material_override = _flash_mat if u.flash_timer > 0.0 else rec["base_mat"]

	# Cleanup dead unit visuals
	var to_remove: Array = []
	for uid in _unit_nodes.keys():
		if not alive_ids.has(uid):
			to_remove.append(uid)
	for uid in to_remove:
		(_unit_nodes[uid]["root"] as Node3D).queue_free()
		_unit_nodes.erase(uid)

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
			pnode.material_override = _team_mats[pr.owner]
			if pr.style == "ember":
				pnode.scale = Vector3(1.75, 1.75, 1.75)
			elif pr.style == "plasma":
				pnode.scale = Vector3(1.35, 1.35, 1.35)
			add_child(pnode)
			_proj_nodes[pr.id] = pnode
		var pp := pr.prev_pos.lerp(pr.pos, alpha)
		pnode.position = Vector3(pp.x, 1.15, pp.y)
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

func _create_unit_node(u: GolemSim.UnitData, skin_id: String = "monolith") -> Dictionary:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)

	var team_mat := _team_mats[u.owner]
	var armor_mat := _team_armor_mats[u.owner]
	var primary: MeshInstance3D = null
	var base_mat: Material = armor_mat
	var crystal: Node3D = null
	var crystal_y := 0.0
	var anim_player: AnimationPlayer = null

	# Always-on team-color base ring under every combat unit (Gold halo ring for Hero Golems!)
	if not u.is_structure:
		var team_ring := MeshInstance3D.new()
		team_ring.mesh = _base_ring_mesh
		team_ring.material_override = _team_ring_mats[u.owner]
		var tr := maxf(0.68, u.radius * 1.15)
		team_ring.scale = Vector3(tr, 0.2, tr)
		team_ring.position.y = 0.05
		root.add_child(team_ring)
		if u.is_hero:
			var gold_ring := MeshInstance3D.new()
			gold_ring.mesh = _ring_mesh
			gold_ring.material_override = _gold_ring_mat
			var gr := maxf(1.15, u.radius * 1.38)
			gold_ring.scale = Vector3(gr, 0.25, gr)
			gold_ring.position.y = 0.07
			root.add_child(gold_ring)

	# Crisp bright white selection ring sitting cleanly outside the team ring when selected
	var sel_ring := MeshInstance3D.new()
	sel_ring.mesh = _ring_mesh
	sel_ring.material_override = _sel_ring_mat
	var sr := maxf(0.95, u.radius * 1.52)
	sel_ring.scale = Vector3(sr, 0.24, sr)
	sel_ring.position.y = 0.09
	sel_ring.visible = false
	root.add_child(sel_ring)

	var debuff_ring: MeshInstance3D = null
	if not u.is_structure:
		debuff_ring = MeshInstance3D.new()
		debuff_ring.mesh = _ring_mesh
		debuff_ring.material_override = _debuff_mats["shred"]
		var dr_sc := maxf(0.76, u.radius * 1.28)
		debuff_ring.scale = Vector3(dr_sc, 0.22, dr_sc)
		debuff_ring.position.y = 0.11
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
		_apply_team_materials_recursive(inst, raw_key, u.owner, armor_mat, team_mat, FactionData.PLAYER_COLORS[u.owner]["color"], skin_id)
		anim_player = _start_embedded_anim(inst)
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
		"debuff_ring": debuff_ring,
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

func _start_embedded_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		var ap := node as AnimationPlayer
		var list := ap.get_animation_list()
		if list.size() > 1:
			ap.play(list[0])
		return ap
	for child in node.get_children():
		var found := _start_embedded_anim(child)
		if found != null:
			return found
	return null

func _update_anim_state(ap: AnimationPlayer, walking: bool, attacking: bool) -> void:
	var list := ap.get_animation_list()
	if list.is_empty():
		return
	if list.size() == 1:
		var anim_name := str(list[0])
		if walking:
			var a := ap.get_animation(anim_name)
			if a != null:
				a.loop_mode = Animation.LOOP_LINEAR
			if ap.current_animation != anim_name or not ap.is_playing():
				ap.play(anim_name)
		elif ap.is_playing():
			ap.pause()
		return
	var target_name := ""
	for a_raw in list:
		var an := str(a_raw)
		var low := an.to_lower()
		if attacking and ("attack" in low or "slash" in low or "punch" in low):
			target_name = an
			break
		if walking and ("walk" in low or "run" in low):
			target_name = an
			break
		if not walking and not attacking and "idle" in low:
			target_name = an
			break
	if target_name != "" and ap.current_animation != target_name:
		ap.play(target_name)

func _apply_team_materials_recursive(node: Node, kind: String, owner_id: int, armor_mat: Material, glow_mat: Material, team_col: Color, skin_id: String = "monolith") -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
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
				elif _recolor_shader != null and mat is BaseMaterial3D:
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
						sm.set_shader_parameter("metallic_val", bmat.metallic)
						sm.set_shader_parameter("roughness_val", bmat.roughness)
						sm.set_shader_parameter("stone_tint", Vector3(stone_tint.r, stone_tint.g, stone_tint.b))
						sm.set_shader_parameter("team_armor_color", armor_col)
						sm.set_shader_parameter("team_glow_color", glow_col)
						_recolor_mat_cache[cache_key] = sm
					mi.set_surface_override_material(s, sm)
	for child in node.get_children():
		_apply_team_materials_recursive(child, kind, owner_id, armor_mat, glow_mat, team_col, skin_id)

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
