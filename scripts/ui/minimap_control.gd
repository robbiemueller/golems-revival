class_name MinimapControl
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
var _dragging := false

func _ready() -> void:
	custom_minimum_size = Vector2(196, 196)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(_delta: float) -> void:
	queue_redraw()

func _world_to_mini(pos: Vector2) -> Vector2:
	var half := size * 0.5
	var scale := (minf(size.x, size.y) * 0.46) / ArenaMap.ARENA_RADIUS
	return half + pos * scale

func _mini_to_world(mp: Vector2) -> Vector2:
	var half := size * 0.5
	var scale := (minf(size.x, size.y) * 0.46) / ArenaMap.ARENA_RADIUS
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.045, 0.085, 0.96))
	if sim == null:
		return

	var center := size * 0.5
	var r_arena := minf(size.x, size.y) * 0.46
	draw_circle(center, r_arena, Color(0.11, 0.145, 0.22))
	draw_arc(center, r_arena, 0.0, TAU, 32, Color(0.28, 0.36, 0.50), 1.5)

	# Radial lanes
	for b in sim.map.bases:
		draw_line(center, _world_to_mini(b["core_pos"]), Color(0.18, 0.24, 0.36), 3.0)

	# Center Citadel ring
	var r_center := r_arena * (ArenaMap.CENTER_RADIUS / ArenaMap.ARENA_RADIUS)
	var ccol := Color("#facc15") if sim.center_owner_id < 0 else sim.players[sim.center_owner_id].color
	draw_circle(center, r_center, Color(0.20, 0.25, 0.36))
	draw_arc(center, r_center, 0.0, TAU, 24, ccol, 1.8)

	# Units & Structures (draw Hero Golems on top with crisp gold halo!)
	var heroes: Array[GolemSim.UnitData] = []
	for u in sim.units:
		if not u.alive:
			continue
		if u.is_hero:
			heroes.append(u)
			continue
		var pt := _world_to_mini(u.pos)
		var col := sim.players[u.owner].color
		var sz := 5.5 if u.kind == "core" else (3.5 if u.is_structure else 2.2)
		draw_rect(Rect2(pt - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), col)
	for h in heroes:
		var pt := _world_to_mini(h.pos)
		draw_circle(pt, 4.4, Color("#facc15"))
		draw_circle(pt, 2.7, sim.players[h.owner].color)

	# Live Camera Viewport Trapezoid
	if cam_ctrl != null and cam_ctrl.camera != null:
		var vp := get_viewport_rect().size
		var p1 := _world_to_mini(cam_ctrl.screen_to_ground(Vector2(0, 0)))
		var p2 := _world_to_mini(cam_ctrl.screen_to_ground(Vector2(vp.x, 0)))
		var p3 := _world_to_mini(cam_ctrl.screen_to_ground(Vector2(vp.x, vp.y)))
		var p4 := _world_to_mini(cam_ctrl.screen_to_ground(Vector2(0, vp.y)))
		draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(1, 1, 1, 0.85), 1.3)
