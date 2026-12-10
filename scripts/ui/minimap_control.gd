class_name MinimapControl
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
var _dragging := false
var _pings: Array[Dictionary] = []

func _ready() -> void:
	custom_minimum_size = Vector2(194, 194)
	mouse_filter = Control.MOUSE_FILTER_STOP

func add_ping(world_pos: Vector2, col: Color, kind: String = "cmd") -> void:
	if _pings.size() >= 18:
		_pings.remove_at(0)
	_pings.append({
		"pos": world_pos, "col": col, "kind": kind,
		"age": 0.0, "dur": 2.4 if kind == "alert" else 1.15,
	})

func mini_to_world_global(global_pos: Vector2) -> Vector2:
	return _mini_to_world(global_pos - global_position)

func _process(delta: float) -> void:
	for i in range(_pings.size() - 1, -1, -1):
		var pg := _pings[i]
		pg["age"] = float(pg["age"]) + delta
		if float(pg["age"]) >= float(pg["dur"]):
			_pings.remove_at(i)
	queue_redraw()

func _world_to_mini(pos: Vector2) -> Vector2:
	var half := size * 0.5
	var scale := (minf(size.x, size.y) * 0.45) / ArenaMap.ARENA_RADIUS
	return half + pos * scale

func _mini_to_world(mp: Vector2) -> Vector2:
	var half := size * 0.5
	var scale := (minf(size.x, size.y) * 0.45) / ArenaMap.ARENA_RADIUS
	return (mp - half) / scale

func _gui_input(event: InputEvent) -> void:
	if sim == null or cam_ctrl == null or sim.draft_active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var w := _mini_to_world(mb.position)
				if cam_ctrl.handle_minimap_left_click(w, mb.shift_pressed):
					_dragging = false
				else:
					_dragging = true
					cam_ctrl.focus_world(w)
			else:
				_dragging = false
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			cam_ctrl.handle_minimap_right_click(_mini_to_world(mb.position), mb.shift_pressed)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		cam_ctrl.focus_world(_mini_to_world((event as InputEventMouseMotion).position))
		accept_event()

func _draw() -> void:
	var center := size * 0.5
	var r_arena := minf(size.x, size.y) * 0.45
	# Clean circular obsidian radar plate sized to nest inside hud_minimap_bezel.png
	draw_circle(center, r_arena + 6.0, Color(0.022, 0.034, 0.068, 0.98))
	if sim == null:
		return

	draw_circle(center, r_arena, Color(0.058, 0.088, 0.155))
	draw_arc(center, r_arena * (162.0 / 200.0), 0.0, TAU, 32, Color(0.22, 0.34, 0.50, 0.32), 1.0)
	draw_arc(center, r_arena * (124.0 / 200.0), 0.0, TAU, 32, Color(0.28, 0.42, 0.56, 0.42), 1.0)
	draw_arc(center, r_arena * (58.0 / 200.0), 0.0, TAU, 28, Color(0.18, 0.62, 0.85, 0.48), 2.4)
	draw_arc(center, r_arena, 0.0, TAU, 40, Color(0.78, 0.63, 0.36, 0.65), 1.4)

	# Radial lanes
	for b in sim.map.bases:
		draw_line(center, _world_to_mini(b["core_pos"]), Color(0.14, 0.21, 0.34, 0.85), 2.4)

	# Center Citadel ring & capture arc
	var r_center := r_arena * (ArenaMap.CENTER_RADIUS / ArenaMap.ARENA_RADIUS)
	var ccol := Color("#facc15") if sim.center_owner_id < 0 else sim.players[sim.center_owner_id].color
	draw_circle(center, r_center, Color(0.13, 0.18, 0.28))
	draw_arc(center, r_center, 0.0, TAU, 24, ccol, 1.8)
	if sim.center_capture_progress > 0.01:
		draw_arc(center, r_center + 3.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(sim.center_capture_progress, 0.0, 1.0), 24, Color("#fde047"), 2.0)

	# Own player Spawn Rally Marker & dashed rally line when Core selected or setting rally
	var human := sim.players[sim.human_slot]
	if human.alive:
		var rpt := _world_to_mini(human.rally_pos)
		if cam_ctrl != null and (cam_ctrl.cursor_mode == "set_rally" or cam_ctrl.selected_ids.has(human.core_id)):
			var core_u := sim.get_unit(human.core_id)
			if core_u != null and core_u.alive:
				draw_dashed_line(_world_to_mini(core_u.pos), rpt, Color(0.29, 0.87, 0.50, 0.72), 1.4, 4.0)
		if rpt.distance_to(center) <= r_arena:
			draw_arc(rpt, 4.2, 0.0, TAU, 14, Color("#34d399"), 1.3)
			draw_line(rpt + Vector2(-5, 0), rpt + Vector2(5, 0), Color("#34d399"), 1.1)
			draw_line(rpt + Vector2(0, -5), rpt + Vector2(0, 5), Color("#34d399"), 1.1)

	# Expanding minimap command & combat alert pings
	for pg in _pings:
		var ppt := _world_to_mini(pg["pos"] as Vector2)
		var d_pg := ppt - center
		if d_pg.length() > r_arena:
			ppt = center + d_pg.limit_length(r_arena)
		var frac := clampf(float(pg["age"]) / maxf(0.05, float(pg["dur"])), 0.0, 1.0)
		var col: Color = pg["col"]
		var is_alert := str(pg.get("kind", "")) == "alert"
		var rad := lerpf(3.0, 19.0 if is_alert else 12.0, fmod(frac * (2.0 if is_alert else 1.0), 1.0))
		var alpha := (1.0 - frac) * (0.95 if is_alert else 0.85)
		draw_arc(ppt, rad, 0.0, TAU, 22, Color(col.r, col.g, col.b, alpha), 2.2 if is_alert else 1.6)
		if is_alert:
			draw_circle(ppt, 3.0, Color(col.r, col.g, col.b, alpha))

	# Destructible Flank Barricades (amber diamonds bridging neighbor sectors until shattered)
	for b in sim.barricades:
		if not b.alive:
			continue
		var bpt := _world_to_mini(b.pos)
		if bpt.distance_to(center) > r_arena + 2.0:
			continue
		var dr := 3.6
		draw_colored_polygon(PackedVector2Array([
			bpt + Vector2(0, -dr - 1.0), bpt + Vector2(dr + 1.0, 0),
			bpt + Vector2(0, dr + 1.0), bpt + Vector2(-dr - 1.0, 0),
		]), Color(0.02, 0.03, 0.06, 0.92))
		draw_colored_polygon(PackedVector2Array([
			bpt + Vector2(0, -dr), bpt + Vector2(dr, 0),
			bpt + Vector2(0, dr), bpt + Vector2(-dr, 0),
		]), Color("#fb923c"))

	# Neutral Wilds Creep Camps & Mid-Ring Elite Relic Alcoves
	var pulse_t := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	for camp in sim.creep_camps:
		var cpt := _world_to_mini(camp.pos)
		if cpt.distance_to(center) > r_arena + 2.0:
			continue
		if not camp.active:
			draw_arc(cpt, 2.3, 0.0, TAU, 10, Color(0.32, 0.42, 0.58, 0.36), 1.0)
			continue
		if camp.tier == "elite":
			var er := 4.4 + pulse_t * 1.1
			draw_arc(cpt, er + 2.2, 0.0, TAU, 16, Color(0.98, 0.80, 0.08, 0.55 + pulse_t * 0.35), 1.4)
			draw_colored_polygon(PackedVector2Array([
				cpt + Vector2(0, -er - 1.0), cpt + Vector2(er + 1.0, 0),
				cpt + Vector2(0, er + 1.0), cpt + Vector2(-er - 1.0, 0),
			]), Color("#facc15"))
			draw_colored_polygon(PackedVector2Array([
				cpt + Vector2(0, -er * 0.72), cpt + Vector2(er * 0.72, 0),
				cpt + Vector2(0, er * 0.72), cpt + Vector2(-er * 0.72, 0),
			]), Color("#e879f9"))
		else:
			var cr := 3.4 if camp.tier == "medium" else 2.7
			draw_circle(cpt, cr + 1.0, Color(0.02, 0.03, 0.06, 0.88))
			draw_circle(cpt, cr, Color("#f59e0b"))
			if camp.tier == "medium":
				draw_circle(cpt, 1.3, Color("#fde68a"))

	# Units & Structures (clamp inside circular radar)
	var heroes: Array[GolemSim.UnitData] = []
	for u in sim.units:
		if not u.alive:
			continue
		if u.is_neutral or u.owner < 0 or u.owner >= sim.players.size():
			if u.is_elite:
				var ept := _world_to_mini(u.pos)
				if ept.distance_to(center) <= r_arena + 2.0:
					draw_circle(ept, 2.8, Color("#facc15"))
					draw_circle(ept, 1.7, Color("#e879f9"))
			continue
		if u.is_hero:
			heroes.append(u)
			continue
		var pt := _world_to_mini(u.pos)
		if pt.distance_to(center) > r_arena + 2.0:
			continue
		var col := sim.players[u.owner].color
		var sz := 5.8 if u.kind == "core" else (3.6 if u.is_structure else 2.2)
		if u.is_structure:
			draw_rect(Rect2(pt - Vector2(sz, sz) * 0.5 - Vector2(1, 1), Vector2(sz + 2, sz + 2)), Color(0.01, 0.02, 0.04, 0.85))
		draw_rect(Rect2(pt - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)
	for h in heroes:
		var pt := _world_to_mini(h.pos)
		if pt.distance_to(center) > r_arena + 2.0:
			continue
		draw_circle(pt, 5.4, Color(0.02, 0.03, 0.06, 0.9))
		draw_circle(pt, 4.2, Color("#facc15"))
		draw_circle(pt, 2.5, sim.players[h.owner].color)

	# Live Camera Viewport Trapezoid clamped inside radar circle
	if cam_ctrl != null and cam_ctrl.camera != null:
		var vp := get_viewport_rect().size
		var clamp_pt := func(p: Vector2) -> Vector2:
			var d := p - center
			return center + d.limit_length(r_arena - 2.0)
		var p1: Vector2 = clamp_pt.call(_world_to_mini(cam_ctrl.screen_to_ground(Vector2(0, 0))))
		var p2: Vector2 = clamp_pt.call(_world_to_mini(cam_ctrl.screen_to_ground(Vector2(vp.x, 0))))
		var p3: Vector2 = clamp_pt.call(_world_to_mini(cam_ctrl.screen_to_ground(Vector2(vp.x, vp.y))))
		var p4: Vector2 = clamp_pt.call(_world_to_mini(cam_ctrl.screen_to_ground(Vector2(0, vp.y))))
		draw_colored_polygon(PackedVector2Array([p1, p2, p3, p4]), Color(1.0, 1.0, 1.0, 0.06))
		draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(0.92, 0.96, 1.0, 0.88), 1.3)
