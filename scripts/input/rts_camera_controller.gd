class_name RtsCameraController
extends Node3D

signal selection_changed
signal ground_ping(world_pos: Vector2, color: Color)
signal ui_click
signal command_click(is_attack: bool)
signal escape_menu_requested

var camera: Camera3D
var focus_pos: Vector2 = Vector2(0.0, 78.0)
var zoom_height: float = 48.0
const MIN_ZOOM := 18.0
const MAX_ZOOM := 145.0
const PITCH_DEG := -54.0

var selected_ids: Dictionary = {} # uid -> true
var control_groups: Dictionary = {} # 1..9 -> Array[int]
var cursor_mode: String = "normal" # normal, attack_move, set_rally

var is_dragging_box: bool = false
var drag_start: Vector2 = Vector2.ZERO
var drag_end: Vector2 = Vector2.ZERO

var is_middle_panning: bool = false
var mouse_confined: bool = false
var modal_open: bool = true
var menu_orbit_active: bool = true
var _orbit_angle: float = 0.35

var _last_click_uid: int = -1
var _last_click_time: int = 0
var _last_group_key: int = -1
var _last_group_time: int = 0
var _sim: GolemSim
var _shake_time: float = 0.0
var _shake_dur: float = 0.0
var _shake_mag: float = 0.0
var _shake_phase: float = 0.0

func add_shake(magnitude: float, duration: float = 0.35) -> void:
	if magnitude >= _shake_mag or _shake_time <= 0.0:
		_shake_mag = magnitude
	_shake_dur = maxf(0.05, duration)
	_shake_time = _shake_dur

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.near = 0.5
	camera.far = 520.0
	add_child(camera)
	_apply_camera_transform()

func bind_sim(sim: GolemSim) -> void:
	_sim = sim
	selected_ids.clear()
	control_groups.clear()
	cursor_mode = "normal"
	focus_own_base()

func set_modal_open(open: bool) -> void:
	modal_open = open
	if open:
		set_mouse_confined(false)
	else:
		set_mouse_confined(true)

func set_menu_orbit(active: bool) -> void:
	menu_orbit_active = active
	if not active:
		zoom_height = 48.0
		focus_own_base()

func set_mouse_confined(confined: bool) -> void:
	mouse_confined = confined
	if confined:
		Input.set_mouse_mode(Input.MOUSE_MODE_CONFINED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func focus_world(pos: Vector2) -> void:
	focus_pos = pos.clamp(Vector2(-94.0, -94.0), Vector2(94.0, 94.0))
	_apply_camera_transform()

func focus_own_base() -> void:
	if _sim == null:
		return
	var base := _sim.map.bases[_sim.human_slot]
	focus_world(base["core_pos"])

func select_hero(center_camera: bool = true) -> void:
	if _sim == null:
		return
	var p := _sim.players[_sim.human_slot]
	var hero := _sim.get_unit(p.hero_id)
	if hero != null and hero.alive:
		selected_ids.clear()
		selected_ids[hero.id] = true
		if center_camera:
			focus_world(hero.pos)
		selection_changed.emit()
		ui_click.emit()
	else:
		focus_own_base()

func select_all_army() -> void:
	if _sim == null:
		return
	selected_ids.clear()
	for u in _sim.units:
		if u.alive and u.owner == _sim.human_slot and not u.is_structure:
			selected_ids[u.id] = true
	selection_changed.emit()
	ui_click.emit()

func begin_rally_mode() -> void:
	cursor_mode = "set_rally"
	ui_click.emit()

func mass_attack(pos: Vector2) -> void:
	if _sim == null:
		return
	_sim.enqueue_command({"type": "mass_attack", "player_id": _sim.human_slot, "pos": pos})
	ground_ping.emit(pos, Color("#ff4d5e"))
	command_click.emit(true)

func _process(delta: float) -> void:
	if _sim != null and menu_orbit_active and modal_open:
		_orbit_angle += delta * 0.11
		zoom_height = 42.0
		focus_pos = Vector2(cos(_orbit_angle), sin(_orbit_angle)) * 34.0
		_apply_camera_transform()
		return
	if _sim == null or modal_open or _sim.draft_active:
		return

	# Prune dead units from selection
	var dead: Array = []
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u == null or not u.alive:
			dead.append(uid)
	for uid in dead:
		selected_ids.erase(uid)

	# Pan via Arrow Keys + TRUE Native OS Edge-Scrolling!
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_UP):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN):
		pan.y += 1.0

	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size
	var mpos := vp.get_mouse_position()
	var edge := 22.0
	if not is_dragging_box and not is_middle_panning and mouse_confined:
		if mpos.x <= edge:
			pan.x -= clampf(1.0 - mpos.x / edge, 0.4, 1.0)
		elif mpos.x >= vp_size.x - edge:
			pan.x += clampf(1.0 - (vp_size.x - mpos.x) / edge, 0.4, 1.0)
		if mpos.y <= edge:
			pan.y -= clampf(1.0 - mpos.y / edge, 0.4, 1.0)
		elif mpos.y >= vp_size.y - edge:
			pan.y += clampf(1.0 - (vp_size.y - mpos.y) / edge, 0.4, 1.0)

	if pan.length_squared() > 0.001:
		var spd := zoom_height * 1.18 * delta
		focus_pos += pan.normalized() * spd
		focus_pos = focus_pos.clamp(Vector2(-94.0, -94.0), Vector2(94.0, 94.0))
		_apply_camera_transform()
	elif _shake_time > 0.0:
		_apply_camera_transform()

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		_shake_phase += delta * 52.0
		if _shake_time <= 0.0:
			_apply_camera_transform()

func _apply_camera_transform() -> void:
	var rad := deg_to_rad(absf(PITCH_DEG))
	var back_z := zoom_height / tan(rad)
	var shake_off := Vector3.ZERO
	if _shake_time > 0.0 and _shake_dur > 0.0:
		var env := _shake_time / _shake_dur
		var amp := _shake_mag * env * env
		shake_off = Vector3(sin(_shake_phase) * amp, cos(_shake_phase * 1.37) * (amp * 0.45), cos(_shake_phase * 0.83) * amp)
	camera.position = Vector3(focus_pos.x, zoom_height, focus_pos.y + back_z) + shake_off
	camera.rotation_degrees = Vector3(PITCH_DEG, 0.0, 0.0)

func screen_to_ground(screen_pos: Vector2) -> Vector2:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return focus_pos
	var t := -origin.y / dir.y
	var hit := origin + dir * t
	return Vector2(hit.x, hit.z)

func _unhandled_input(event: InputEvent) -> void:
	if _sim == null or modal_open or _sim.draft_active:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_height = maxf(MIN_ZOOM, zoom_height * 0.9)
			_apply_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_height = minf(MAX_ZOOM, zoom_height * 1.11)
			_apply_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			is_middle_panning = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_left_down(mb.position, mb.shift_pressed)
			else:
				if is_dragging_box:
					_finish_box_select(mb.shift_pressed)
					is_dragging_box = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_handle_right_click(mb.position)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if is_middle_panning:
			var scale := zoom_height * 0.0018
			focus_pos -= Vector2(mm.relative.x, mm.relative.y) * scale
			focus_pos = focus_pos.clamp(Vector2(-94.0, -94.0), Vector2(94.0, 94.0))
			_apply_camera_transform()
		if is_dragging_box:
			drag_end = mm.position

	elif event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event as InputEventKey)

func _handle_left_down(spos: Vector2, _shift: bool) -> void:
	var world := screen_to_ground(spos)
	if cursor_mode == "set_rally":
		_sim.enqueue_command({"type": "set_rally", "player_id": _sim.human_slot, "pos": world})
		ground_ping.emit(world, Color("#4ade80"))
		command_click.emit(false)
		cursor_mode = "normal"
		return

	if cursor_mode == "attack_move":
		var ids := _get_selected_movable_ids()
		if not ids.is_empty():
			var enemy := _pick_unit_at(spos, "enemy")
			if enemy != null:
				_sim.enqueue_command({
					"type": "attack_unit", "player_id": _sim.human_slot,
					"unit_ids": ids, "target_id": enemy.id,
				})
				ground_ping.emit(enemy.pos, Color("#ff4d5e"))
			else:
				_sim.enqueue_command({
					"type": "attack_move", "player_id": _sim.human_slot,
					"unit_ids": ids, "pos": world,
				})
				ground_ping.emit(world, Color("#ff4d5e"))
			command_click.emit(true)
		cursor_mode = "normal"
		return

	is_dragging_box = true
	drag_start = spos
	drag_end = spos

func _finish_box_select(shift: bool) -> void:
	var rect := Rect2(drag_start, drag_end - drag_start).abs()
	if rect.size.x < 8.0 and rect.size.y < 8.0:
		var picked := _pick_unit_at(drag_end, "own")
		var now := Time.get_ticks_msec()
		if not shift:
			selected_ids.clear()
		if picked != null:
			if picked.id == _last_click_uid and (now - _last_click_time) < 350 and not picked.is_structure:
				var vp_rect := get_viewport().get_visible_rect()
				for u in _sim.units:
					if u.alive and u.owner == _sim.human_slot and u.kind == picked.kind:
						var sp := camera.unproject_position(Vector3(u.pos.x, 0.7, u.pos.y))
						if vp_rect.has_point(sp):
							selected_ids[u.id] = true
			else:
				if shift and selected_ids.has(picked.id):
					selected_ids.erase(picked.id)
				else:
					selected_ids[picked.id] = true
			_last_click_uid = picked.id
			_last_click_time = now
		selection_changed.emit()
		return

	var found_units: Array[int] = []
	var found_structs: Array[int] = []
	for u in _sim.units:
		if not u.alive or u.owner != _sim.human_slot:
			continue
		var sp := camera.unproject_position(Vector3(u.pos.x, 0.7, u.pos.y))
		if rect.has_point(sp):
			if u.is_structure:
				found_structs.append(u.id)
			else:
				found_units.append(u.id)

	if not shift:
		selected_ids.clear()
	var list := found_units if not found_units.is_empty() else found_structs
	for uid in list:
		selected_ids[uid] = true
	selection_changed.emit()

func _handle_right_click(spos: Vector2) -> void:
	if cursor_mode != "normal":
		cursor_mode = "normal"
		return
	var world := screen_to_ground(spos)

	# If only Core selected, right-click sets Spawn Rally Point!
	if selected_ids.size() == 1:
		var only_id: int = selected_ids.keys()[0]
		var only_u := _sim.get_unit(only_id)
		if only_u and only_u.kind == "core" and only_u.owner == _sim.human_slot:
			_sim.enqueue_command({"type": "set_rally", "player_id": _sim.human_slot, "pos": world})
			ground_ping.emit(world, Color("#4ade80"))
			command_click.emit(false)
			return

	var ids := _get_selected_movable_ids()
	if ids.is_empty():
		return
	var enemy := _pick_unit_at(spos, "enemy")
	if enemy != null:
		_sim.enqueue_command({
			"type": "attack_unit", "player_id": _sim.human_slot,
			"unit_ids": ids, "target_id": enemy.id,
		})
		ground_ping.emit(enemy.pos, Color("#ff4d5e"))
		command_click.emit(true)
	else:
		_sim.enqueue_command({
			"type": "move", "player_id": _sim.human_slot,
			"unit_ids": ids, "pos": world,
		})
		ground_ping.emit(world, Color("#4ade80"))
		command_click.emit(false)

func _handle_key(ev: InputEventKey) -> void:
	# Control groups 1..9 (StarCraft II standard)
	if ev.keycode >= KEY_1 and ev.keycode <= KEY_9:
		var num := ev.keycode - KEY_0
		if ev.ctrl_pressed:
			var arr: Array[int] = []
			for uid in selected_ids.keys():
				arr.append(uid)
			control_groups[num] = arr
			ui_click.emit()
		elif control_groups.has(num):
			selected_ids.clear()
			var avg := Vector2.ZERO
			var cnt := 0
			for uid in control_groups[num]:
				var u := _sim.get_unit(uid)
				if u and u.alive and u.owner == _sim.human_slot:
					selected_ids[uid] = true
					avg += u.pos
					cnt += 1
			var now := Time.get_ticks_msec()
			if cnt > 0 and _last_group_key == num and (now - _last_group_time) < 350:
				focus_world(avg / float(cnt))
			_last_group_key = num
			_last_group_time = now
			selection_changed.emit()
		return

	match ev.keycode:
		KEY_ESCAPE:
			if cursor_mode != "normal":
				cursor_mode = "normal"
			else:
				escape_menu_requested.emit()
		KEY_A:
			if not _get_selected_movable_ids().is_empty():
				cursor_mode = "attack_move"
		KEY_S:
			var ids := _get_selected_movable_ids()
			if not ids.is_empty():
				_sim.enqueue_command({"type": "stop", "player_id": _sim.human_slot, "unit_ids": ids})
				command_click.emit(false)
		KEY_H:
			var ids := _get_selected_movable_ids()
			if not ids.is_empty():
				_sim.enqueue_command({"type": "hold", "player_id": _sim.human_slot, "unit_ids": ids})
				command_click.emit(false)
		KEY_SPACE:
			focus_own_base()
		KEY_R:
			begin_rally_mode()
		KEY_L:
			set_mouse_confined(not mouse_confined)
		KEY_F1:
			select_hero(true)
		KEY_F2:
			select_all_army()
		KEY_F3:
			mass_attack(Vector2.ZERO)
		KEY_Z:
			_sim.enqueue_command({"type": "set_spawn_line", "player_id": _sim.human_slot, "line": "blade"})
			ui_click.emit()
		KEY_X:
			_sim.enqueue_command({"type": "set_spawn_line", "player_id": _sim.human_slot, "line": "hound"})
			ui_click.emit()
		KEY_C:
			_sim.enqueue_command({"type": "set_spawn_line", "player_id": _sim.human_slot, "line": "ember"})
			ui_click.emit()
		KEY_V:
			_sim.enqueue_command({"type": "set_spawn_line", "player_id": _sim.human_slot, "line": "bolt"})
			ui_click.emit()

func _get_selected_movable_ids() -> Array[int]:
	var out: Array[int] = []
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u and u.alive and u.owner == _sim.human_slot and not u.is_structure:
			out.append(uid)
	return out

func _pick_unit_at(spos: Vector2, filter: String) -> GolemSim.UnitData:
	var my_team := _sim.players[_sim.human_slot].team
	var best: GolemSim.UnitData = null
	var best_d := 34.0
	for u in _sim.units:
		if not u.alive:
			continue
		if filter == "own" and u.owner != _sim.human_slot:
			continue
		if filter == "enemy" and u.team == my_team:
			continue
		var sp := camera.unproject_position(Vector3(u.pos.x, 0.9, u.pos.y))
		var d := sp.distance_to(spos)
		var max_r := maxf(24.0, u.radius * 26.0 * (34.0 / zoom_height))
		if d < max_r and d < best_d:
			best_d = d
			best = u
	return best
