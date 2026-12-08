class_name MinimapControl
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
var _dragging := false

func _ready() -> void:
	custom_minimum_size = Vector2(194, 194)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(_delta: float) -> void:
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
			_dragging = mb.pressed
			if mb.pressed:
				cam_ctrl.focus_world(_mini_to_world(mb.position))
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var w := _mini_to_world(mb.position)
			var ids: Array[int] = []
			for uid in cam_ctrl.selected_ids.keys():
				ids.append(uid)
			if not ids.is_empty():
				sim.enqueue_command({
					"type": "attack_move", "player_id": sim.human_slot,
					"unit_ids": ids, "pos": w,
				})
				cam_ctrl.ground_ping.emit(w, Color("#ff4d5e"))
				cam_ctrl.command_click.emit(true)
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
	draw_arc(center, r_arena * 0.66, 0.0, TAU, 32, Color(0.22, 0.34, 0.50, 0.42), 1.0)
	draw_arc(center, r_arena * 0.35, 0.0, TAU, 28, Color(0.22, 0.34, 0.50, 0.42), 1.0)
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

	# Own player Spawn Rally Marker
	var human := sim.players[sim.human_slot]
	if human.alive:
		var rpt := _world_to_mini(human.rally_pos)
		if rpt.distance_to(center) <= r_arena:
			draw_arc(rpt, 4.2, 0.0, TAU, 14, Color("#34d399"), 1.3)
			draw_line(rpt + Vector2(-5, 0), rpt + Vector2(5, 0), Color("#34d399"), 1.1)
			draw_line(rpt + Vector2(0, -5), rpt + Vector2(0, 5), Color("#34d399"), 1.1)

	# Units & Structures (clamp inside circular radar)
	var heroes: Array[GolemSim.UnitData] = []
	for u in sim.units:
		if not u.alive:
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
