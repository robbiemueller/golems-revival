class_name RtsCameraController
extends Node3D

signal selection_changed
signal control_groups_changed
signal inspected_enemy_changed(unit_id: int)
signal minimap_ping_requested(world_pos: Vector2, color: Color, kind: String)
signal ground_ping(world_pos: Vector2, color: Color)
signal ui_click
signal command_click(is_attack: bool)
signal escape_menu_requested
signal critter_clicked(world_pos: Vector2)
signal sandbox_ground_clicked(world_pos: Vector2)
signal sandbox_toggle_requested

var camera: Camera3D
var focus_pos: Vector2 = Vector2(0.0, 62.0)
var zoom_height: float = 38.0
const MIN_ZOOM := 18.0
const MAX_ZOOM := 165.0
const PITCH_DEG := -54.0

var selected_ids: Dictionary = {} # uid -> true
var control_groups: Dictionary = {} # 1..9 -> Array[int]
var cursor_mode: String = "normal" # normal, attack_move, set_rally, patrol

var profile: PlayerProfile
var minimap_ref: Control = null
var inspected_enemy_id: int = -1
var camera_bookmarks: Dictionary = {} # 5..8 -> Vector2
var last_alert_pos: Vector2 = Vector2.ZERO
var last_alert_time_ms: int = -999999
var active_subgroup_kind: String = ""

var is_dragging_box: bool = false
var drag_start: Vector2 = Vector2.ZERO
var drag_end: Vector2 = Vector2.ZERO

var is_middle_panning: bool = false
var mouse_confined: bool = false
var modal_open: bool = true
var menu_orbit_active: bool = true
var victory_cinematic_active: bool = false
var _orbit_angle: float = 0.35
var _cin_time: float = 0.0
var _cin_start_pos: Vector3 = Vector3(0, 38, 30)
var _cin_start_look: Vector3 = Vector3.ZERO

var _last_click_uid: int = -1
var _last_click_time: int = 0
var _last_group_key: int = -1
var _last_group_time: int = 0
var _last_f1_time: int = 0
var _f1_hold_time: float = 0.0
var _sim: GolemSim
var _shake_time: float = 0.0
var _shake_dur: float = 0.0
var _shake_mag: float = 0.0
var _shake_phase: float = 0.0
var _target_zoom_height: float = 38.0
var hovered_unit_id: int = -1
var hovered_barricade_id: int = -1
var target_flash_unit_id: int = -1
var target_flash_barricade_id: int = -1
var target_flash_timer: float = 0.0
var order_markers: Array[Dictionary] = []

func add_shake(magnitude: float, duration: float = 0.35) -> void:
	if magnitude >= _shake_mag or _shake_time <= 0.0:
		_shake_mag = magnitude
	_shake_dur = maxf(0.05, duration)
	_shake_time = _shake_dur

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 34.0
	camera.near = 0.5
	camera.far = 780.0
	add_child(camera)
	_apply_camera_transform()

func bind_profile(p: PlayerProfile) -> void:
	profile = p

func bind_sim(sim: GolemSim) -> void:
	_sim = sim
	selected_ids.clear()
	control_groups.clear()
	camera_bookmarks.clear()
	inspected_enemy_id = -1
	hovered_unit_id = -1
	hovered_barricade_id = -1
	target_flash_unit_id = -1
	target_flash_barricade_id = -1
	target_flash_timer = 0.0
	order_markers.clear()
	active_subgroup_kind = ""
	last_alert_pos = Vector2.ZERO
	last_alert_time_ms = -999999
	cursor_mode = "normal"
	focus_own_base()
	control_groups_changed.emit()
	inspected_enemy_changed.emit(-1)

func set_modal_open(open: bool) -> void:
	modal_open = open
	if open:
		set_mouse_confined(false)
	else:
		set_mouse_confined(true)

func set_menu_orbit(active: bool) -> void:
	menu_orbit_active = active
	if active:
		victory_cinematic_active = false
	if not active:
		zoom_height = 38.0
		_target_zoom_height = 38.0
		focus_own_base()
		_apply_camera_transform()

func start_victory_cinematic() -> void:
	victory_cinematic_active = true
	menu_orbit_active = false
	modal_open = true
	set_mouse_confined(false)
	_cin_time = 0.0
	if camera != null:
		_cin_start_pos = camera.position
		_cin_start_look = Vector3(focus_pos.x, 2.5, focus_pos.y)

func stop_victory_cinematic() -> void:
	victory_cinematic_active = false

func focus_player(pid: int) -> void:
	if _sim == null or pid < 0 or pid >= _sim.players.size():
		return
	var p := _sim.players[pid]
	var hero := _sim.get_unit(p.hero_id)
	if hero != null and hero.alive:
		focus_world(hero.pos)
	elif pid < _sim.map.bases.size():
		focus_world(_sim.map.bases[pid]["core_pos"])

func set_mouse_confined(confined: bool) -> void:
	mouse_confined = confined
	if confined:
		Input.set_mouse_mode(Input.MOUSE_MODE_CONFINED)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func focus_world(pos: Vector2) -> void:
	focus_pos = pos.clamp(Vector2(-144.0, -144.0), Vector2(144.0, 144.0))
	_apply_camera_transform()

func focus_own_base() -> void:
	if _sim == null:
		return
	var base := _sim.map.bases[_sim.human_slot]
	focus_world(base["core_pos"])

func select_hero(center_camera: bool = false) -> void:
	if _sim == null:
		return
	var p := _sim.players[_sim.human_slot]
	var hero := _sim.get_unit(p.hero_id)
	if hero != null and hero.alive:
		var now := Time.get_ticks_msec()
		var double_tap := (now - _last_f1_time) < 350
		_last_f1_time = now
		_clear_enemy_inspect()
		selected_ids.clear()
		selected_ids[hero.id] = true
		active_subgroup_kind = ""
		if center_camera or double_tap:
			focus_world(hero.pos)
		selection_changed.emit()
		ui_click.emit()
	else:
		focus_own_base()

func select_all_army(exclude_hero: bool = false) -> void:
	if _sim == null:
		return
	_clear_enemy_inspect()
	selected_ids.clear()
	active_subgroup_kind = ""
	for u in _sim.units:
		if u.alive and u.owner == _sim.human_slot and not u.is_structure:
			if exclude_hero and u.is_hero:
				continue
			selected_ids[u.id] = true
	selection_changed.emit()
	ui_click.emit()

func record_alert(pos: Vector2) -> void:
	last_alert_pos = pos
	last_alert_time_ms = Time.get_ticks_msec()

func jump_to_alert_or_base() -> void:
	var now := Time.get_ticks_msec()
	if last_alert_time_ms > 0 and (now - last_alert_time_ms) < 8000:
		focus_world(last_alert_pos)
	else:
		focus_own_base()

func begin_rally_mode(shift: bool = false) -> void:
	if _is_quick_cast():
		_issue_rally_at(_resolve_cursor_world_pos())
		return
	var _ignored := shift
	cursor_mode = "set_rally"
	ui_click.emit()

func begin_attack_mode(shift: bool = false) -> void:
	if _get_selected_movable_ids().is_empty():
		return
	if _is_quick_cast():
		var w := _resolve_cursor_world_pos()
		_issue_target_order_at(w, "attack_move", shift)
		cursor_mode = "normal"
		return
	cursor_mode = "attack_move"

func begin_patrol_mode(shift: bool = false) -> void:
	if _get_selected_movable_ids().is_empty():
		return
	if _is_quick_cast():
		var w := _resolve_cursor_world_pos()
		_issue_target_order_at(w, "patrol", shift)
		cursor_mode = "normal"
		return
	cursor_mode = "patrol"
	ui_click.emit()

func _is_quick_cast() -> bool:
	return profile != null and profile.quick_cast

func _resolve_cursor_world_pos() -> Vector2:
	var mpos := get_viewport().get_mouse_position()
	if minimap_ref != null and minimap_ref.visible and minimap_ref.get_global_rect().has_point(mpos):
		if minimap_ref.has_method("mini_to_world_global"):
			return minimap_ref.call("mini_to_world_global", mpos) as Vector2
	return screen_to_ground(mpos)

func _clear_enemy_inspect() -> void:
	if inspected_enemy_id != -1:
		inspected_enemy_id = -1
		inspected_enemy_changed.emit(-1)

func _set_enemy_inspect(uid: int) -> void:
	if inspected_enemy_id != uid:
		inspected_enemy_id = uid
		inspected_enemy_changed.emit(uid)

func mass_attack(pos: Vector2) -> void:
	if _sim == null:
		return
	_sim.enqueue_command({"type": "mass_attack", "player_id": _sim.human_slot, "pos": pos})
	ground_ping.emit(pos, Color("#ff4d5e"))
	command_click.emit(true)

func _process(delta: float) -> void:
	if victory_cinematic_active and camera != null:
		_cin_time += delta
		var swoop := clampf(_cin_time / 1.55, 0.0, 1.0)
		var ease_s := 1.0 - pow(1.0 - swoop, 3.0)
		var orbit_a := lerpf(-0.24, 0.22, clampf(_cin_time / 6.2, 0.0, 1.0))
		var dist := lerpf(28.5, 24.5, ease_s)
		var desired_pos := Vector3(sin(orbit_a) * dist, lerpf(11.6, 8.6, ease_s), 2.5 + cos(orbit_a) * dist)
		var desired_look := Vector3(-0.3, 4.9, 0.6)
		camera.position = _cin_start_pos.lerp(desired_pos, ease_s)
		camera.look_at(_cin_start_look.lerp(desired_look, ease_s), Vector3.UP)
		return
	if _sim != null and menu_orbit_active and modal_open:
		_orbit_angle += delta * 0.22
		var hp := _sim.players[_sim.human_slot]
		var hero := _sim.get_unit(hp.hero_id)
		var base_core: Vector2 = _sim.map.bases[_sim.human_slot]["core_pos"]
		var target_xz: Vector2 = hero.pos if (hero != null and hero.alive) else base_core
		var inward := (-base_core).normalized()
		if inward.length_squared() < 0.01:
			inward = Vector2(0.0, -1.0)
		var base_perp := Vector2(-inward.y, inward.x)
		var sway := sin(_orbit_angle) * 0.16
		var cam_dir := inward.rotated(0.22 + sway)
		var cam_xz := target_xz + cam_dir * 10.6
		camera.position = Vector3(cam_xz.x, 4.1 + cos(_orbit_angle * 0.7) * 0.16, cam_xz.y)
		var look_xz := target_xz + base_perp * 1.65 - inward * 0.55
		camera.look_at(Vector3(look_xz.x, 2.4, look_xz.y), Vector3.UP)
		return
	if _sim == null or modal_open or _sim.draft_active:
		hovered_unit_id = -1
		hovered_barricade_id = -1
		return

	# Prune dead units from selection & inspected enemy
	var dead: Array = []
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u == null or not u.alive:
			dead.append(uid)
	for uid in dead:
		selected_ids.erase(uid)
	if not dead.is_empty():
		selection_changed.emit()

	if inspected_enemy_id != -1:
		var eu := _sim.get_unit(inspected_enemy_id)
		if eu == null or not eu.alive:
			_clear_enemy_inspect()

	# Hold F1 smoothly centers/follows Hero Deity
	if Input.is_key_pressed(KEY_F1):
		_f1_hold_time += delta
		if _f1_hold_time >= 0.25:
			var hero := _sim.get_unit(_sim.players[_sim.human_slot].hero_id)
			if hero != null and hero.alive:
				focus_world(hero.pos)
	else:
		_f1_hold_time = 0.0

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
		var spd_mult := profile.edge_scroll_speed if profile != null else 1.0
		var spd := zoom_height * 1.18 * spd_mult * delta
		focus_pos += pan.normalized() * spd
		focus_pos = focus_pos.clamp(Vector2(-144.0, -144.0), Vector2(144.0, 144.0))
		_apply_camera_transform()
	elif _shake_time > 0.0:
		_apply_camera_transform()

	if absf(zoom_height - _target_zoom_height) > 0.05:
		zoom_height = lerpf(zoom_height, _target_zoom_height, clampf(delta * 12.0, 0.0, 1.0))
		_apply_camera_transform()
	elif zoom_height != _target_zoom_height:
		zoom_height = _target_zoom_height
		_apply_camera_transform()

	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		_shake_phase += delta * 52.0
		if _shake_time <= 0.0:
			_apply_camera_transform()

	if target_flash_timer > 0.0:
		target_flash_timer = maxf(0.0, target_flash_timer - delta)
		if target_flash_timer <= 0.0:
			target_flash_unit_id = -1
			target_flash_barricade_id = -1

	for i in range(order_markers.size() - 1, -1, -1):
		var om := order_markers[i]
		om["age"] = float(om["age"]) + delta
		if float(om["age"]) >= float(om["dur"]):
			order_markers.remove_at(i)

	var hov_ctrl := vp.gui_get_hovered_control()
	var over_ui := hov_ctrl != null and hov_ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE
	var over_minimap := minimap_ref != null and minimap_ref.visible and minimap_ref.get_global_rect().has_point(mpos)
	if not is_dragging_box and not is_middle_panning and not over_ui and not over_minimap:
		var he := _pick_unit_at(mpos, "enemy")
		if he != null:
			hovered_unit_id = he.id
			hovered_barricade_id = -1
		else:
			var ho := _pick_unit_at(mpos, "own")
			if ho != null:
				hovered_unit_id = ho.id
				hovered_barricade_id = -1
			else:
				hovered_unit_id = -1
				var hb := _pick_barricade_at(mpos)
				hovered_barricade_id = hb.id if (hb != null and hb.alive) else -1
	else:
		hovered_unit_id = -1
		hovered_barricade_id = -1

func _apply_camera_transform() -> void:
	var zoom_t := clampf((zoom_height - MIN_ZOOM) / (MAX_ZOOM - MIN_ZOOM), 0.0, 1.0)
	var eff_pitch := lerpf(-43.0, -54.0, zoom_t)
	var rad := deg_to_rad(absf(eff_pitch))
	var back_z := zoom_height / tan(rad)
	var shake_off := Vector3.ZERO
	if _shake_time > 0.0 and _shake_dur > 0.0:
		var env := _shake_time / _shake_dur
		var amp := _shake_mag * env * env
		shake_off = Vector3(sin(_shake_phase) * amp, cos(_shake_phase * 1.37) * (amp * 0.45), cos(_shake_phase * 0.83) * amp)
	camera.position = Vector3(focus_pos.x, zoom_height, focus_pos.y + back_z) + shake_off
	camera.rotation_degrees = Vector3(eff_pitch, 0.0, 0.0)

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
			_target_zoom_height = maxf(MIN_ZOOM, _target_zoom_height * 0.88)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_target_zoom_height = minf(MAX_ZOOM, _target_zoom_height * 1.13)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			is_middle_panning = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_handle_left_down(mb.position, mb.shift_pressed)
			else:
				if is_dragging_box:
					_finish_box_select(mb.shift_pressed, mb.ctrl_pressed)
					is_dragging_box = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_handle_right_click(mb.position, mb.shift_pressed)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if is_middle_panning:
			var scale := zoom_height * 0.0018
			focus_pos -= Vector2(mm.relative.x, mm.relative.y) * scale
			focus_pos = focus_pos.clamp(Vector2(-144.0, -144.0), Vector2(144.0, 144.0))
			_apply_camera_transform()
		if is_dragging_box:
			drag_end = mm.position

	elif event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event as InputEventKey)

func _is_core_only_selected() -> bool:
	if selected_ids.size() != 1:
		return false
	var only_id: int = selected_ids.keys()[0]
	var only_u := _sim.get_unit(only_id)
	return only_u != null and only_u.kind == "core" and only_u.owner == _sim.human_slot

func _issue_rally_at(world: Vector2) -> void:
	if _sim == null:
		return
	var cpos := _sim.map.clamp_to_arena(world)
	_sim.enqueue_command({"type": "set_rally", "player_id": _sim.human_slot, "pos": cpos})
	ground_ping.emit(cpos, Color("#4ade80"))
	minimap_ping_requested.emit(cpos, Color("#4ade80"), "rally")
	command_click.emit(false)

func _issue_target_order_at(world: Vector2, order_type: String, shift: bool, enemy_pick: GolemSim.UnitData = null, bar_pick: GolemSim.BarricadeData = null) -> bool:
	if _sim == null:
		return false
	var ids := _get_selected_movable_ids()
	if ids.is_empty():
		return false
	var cpos := _sim.map.clamp_to_arena(world)
	if enemy_pick != null:
		_sim.enqueue_command({
			"type": "attack_unit", "player_id": _sim.human_slot,
			"unit_ids": ids, "target_id": enemy_pick.id, "queue": shift,
		})
		target_flash_unit_id = enemy_pick.id
		target_flash_barricade_id = -1
		target_flash_timer = 0.85
		ground_ping.emit(enemy_pick.pos, Color("#ff4d5e"))
		minimap_ping_requested.emit(enemy_pick.pos, Color("#ff4d5e"), "attack")
		command_click.emit(true)
	elif bar_pick != null and bar_pick.alive:
		_sim.enqueue_command({
			"type": "attack_barricade", "player_id": _sim.human_slot,
			"unit_ids": ids, "barricade_id": bar_pick.id, "queue": shift,
		})
		target_flash_barricade_id = bar_pick.id
		target_flash_unit_id = -1
		target_flash_timer = 0.85
		ground_ping.emit(bar_pick.pos, Color("#fb923c"))
		minimap_ping_requested.emit(bar_pick.pos, Color("#fb923c"), "attack")
		command_click.emit(true)
	else:
		_sim.enqueue_command({
			"type": order_type, "player_id": _sim.human_slot,
			"unit_ids": ids, "pos": cpos, "queue": shift,
		})
		if order_markers.size() >= 12:
			order_markers.remove_at(0)
		order_markers.append({"pos": cpos, "kind": order_type, "age": 0.0, "dur": 0.55})
		var pcol := Color("#ff4d5e") if order_type == "attack_move" else (Color("#38bdf8") if order_type == "patrol" else Color("#4ade80"))
		ground_ping.emit(cpos, pcol)
		minimap_ping_requested.emit(cpos, pcol, order_type)
		command_click.emit(order_type == "attack_move")
	return true

func handle_minimap_left_click(world_pos: Vector2, shift: bool) -> bool:
	if _sim == null:
		return false
	if cursor_mode == "set_rally":
		_issue_rally_at(world_pos)
		cursor_mode = "normal"
		return true
	if cursor_mode == "attack_move":
		_issue_target_order_at(world_pos, "attack_move", shift)
		cursor_mode = "normal"
		return true
	if cursor_mode == "patrol":
		_issue_target_order_at(world_pos, "patrol", shift)
		cursor_mode = "normal"
		return true
	return false

func handle_minimap_right_click(world_pos: Vector2, shift: bool) -> void:
	if _sim == null:
		return
	if cursor_mode != "normal":
		cursor_mode = "normal"
		return
	var rmode := profile.minimap_right_click if profile != null else "move"
	if rmode == "disabled":
		return
	if _is_core_only_selected():
		_issue_rally_at(world_pos)
		return
	var order_type := "attack_move" if rmode == "attack_move" else "move"
	_issue_target_order_at(world_pos, order_type, shift)

func _handle_left_down(spos: Vector2, shift: bool) -> void:
	var world := screen_to_ground(spos)
	if cursor_mode == "set_rally":
		_issue_rally_at(world)
		cursor_mode = "normal"
		return

	if cursor_mode == "attack_move":
		var enemy := _pick_unit_at(spos, "enemy")
		var bar: GolemSim.BarricadeData = null if enemy != null else _pick_barricade_at(spos)
		_issue_target_order_at(world, "attack_move", shift, enemy, bar)
		cursor_mode = "normal"
		return

	if cursor_mode == "patrol":
		_issue_target_order_at(world, "patrol", shift)
		cursor_mode = "normal"
		return

	if cursor_mode == "sandbox_spawn":
		sandbox_ground_clicked.emit(world)
		return

	is_dragging_box = true
	drag_start = spos
	drag_end = spos

func _finish_box_select(shift: bool, ctrl: bool = false) -> void:
	var rect := Rect2(drag_start, drag_end - drag_start).abs()
	if rect.size.x < 8.0 and rect.size.y < 8.0:
		var picked := _pick_unit_at(drag_end, "own")
		if picked == null and not shift and not ctrl:
			var enemy_p := _pick_unit_at(drag_end, "enemy")
			if enemy_p != null:
				selected_ids.clear()
				active_subgroup_kind = ""
				_set_enemy_inspect(enemy_p.id)
				selection_changed.emit()
				ui_click.emit()
				return
		_clear_enemy_inspect()
		var now := Time.get_ticks_msec()
		if not shift:
			selected_ids.clear()
		if picked != null:
			var select_all_type := (ctrl or (picked.id == _last_click_uid and (now - _last_click_time) < 350)) and not picked.is_structure
			if select_all_type:
				var vp_rect := get_viewport().get_visible_rect()
				for u in _sim.units:
					if u.alive and u.owner == _sim.human_slot and u.kind == picked.kind:
						var sp := camera.unproject_position(Vector3(u.pos.x, 2.4 if u.is_hero else 1.4, u.pos.y))
						if vp_rect.has_point(sp):
							selected_ids[u.id] = true
			else:
				if shift and selected_ids.has(picked.id):
					selected_ids.erase(picked.id)
				else:
					selected_ids[picked.id] = true
			_last_click_uid = picked.id
			_last_click_time = now
		active_subgroup_kind = ""
		selection_changed.emit()
		if picked == null and not shift and not ctrl:
			critter_clicked.emit(screen_to_ground(drag_end))
		return

	var found_units: Array[int] = []
	var found_structs: Array[int] = []
	for u in _sim.units:
		if not u.alive or u.owner != _sim.human_slot:
			continue
		var sp := camera.unproject_position(Vector3(u.pos.x, 2.4 if u.is_hero else 1.4, u.pos.y))
		if rect.has_point(sp):
			if u.is_structure:
				found_structs.append(u.id)
			else:
				found_units.append(u.id)

	_clear_enemy_inspect()
	if not shift:
		selected_ids.clear()
	var list := found_units if not found_units.is_empty() else found_structs
	for uid in list:
		selected_ids[uid] = true
	active_subgroup_kind = ""
	selection_changed.emit()

func _handle_right_click(spos: Vector2, shift: bool = false) -> void:
	if cursor_mode != "normal":
		cursor_mode = "normal"
		return
	var world := screen_to_ground(spos)
	if _is_core_only_selected():
		_issue_rally_at(world)
		return
	var enemy := _pick_unit_at(spos, "enemy")
	var bar: GolemSim.BarricadeData = null if enemy != null else _pick_barricade_at(spos)
	_issue_target_order_at(world, "move", shift, enemy, bar)

func assign_control_group(num: int, add_mode: bool, steal_mode: bool) -> void:
	if _sim == null:
		return
	if steal_mode:
		for gk_raw in control_groups.keys():
			var gk: int = int(gk_raw)
			if gk == num and not add_mode:
				continue
			var filtered: Array[int] = []
			for uid in control_groups[gk]:
				if not selected_ids.has(uid):
					filtered.append(uid)
			control_groups[gk] = filtered
	var next_arr: Array[int] = []
	if add_mode and control_groups.has(num):
		for uid in control_groups[num]:
			var u := _sim.get_unit(uid)
			if u != null and u.alive and u.owner == _sim.human_slot and not next_arr.has(uid):
				next_arr.append(uid)
	for uid in selected_ids.keys():
		if not next_arr.has(uid):
			next_arr.append(uid)
	control_groups[num] = next_arr
	control_groups_changed.emit()
	ui_click.emit()

func recall_control_group(num: int, force_center: bool = false) -> void:
	if _sim == null or not control_groups.has(num):
		return
	_clear_enemy_inspect()
	selected_ids.clear()
	active_subgroup_kind = ""
	var avg := Vector2.ZERO
	var cnt := 0
	var live_ids: Array[int] = []
	for uid in control_groups[num]:
		var u := _sim.get_unit(uid)
		if u != null and u.alive and u.owner == _sim.human_slot:
			selected_ids[uid] = true
			live_ids.append(uid)
			avg += u.pos
			cnt += 1
	control_groups[num] = live_ids
	var now := Time.get_ticks_msec()
	if cnt > 0 and (force_center or (_last_group_key == num and (now - _last_group_time) < 350)):
		focus_world(avg / float(cnt))
	_last_group_key = num
	_last_group_time = now
	control_groups_changed.emit()
	selection_changed.emit()

func filter_selection_by_kind(kind: String, remove: bool) -> void:
	if _sim == null:
		return
	var next_ids: Array[int] = []
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u == null or not u.alive:
			continue
		if remove:
			if u.kind != kind:
				next_ids.append(uid)
		else:
			if u.kind == kind:
				next_ids.append(uid)
	selected_ids.clear()
	for uid in next_ids:
		selected_ids[uid] = true
	active_subgroup_kind = "" if remove else kind
	selection_changed.emit()
	ui_click.emit()

func cycle_subgroup() -> void:
	if _sim == null or selected_ids.is_empty():
		return
	var kinds: Array[String] = []
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u != null and u.alive and not kinds.has(u.kind):
			kinds.append(u.kind)
	if kinds.size() <= 1:
		return
	var idx := kinds.find(active_subgroup_kind)
	active_subgroup_kind = kinds[(idx + 1) % kinds.size()]
	selection_changed.emit()
	ui_click.emit()

func _handle_key(ev: InputEventKey) -> void:
	# Control groups 1..9 (Ctrl=overwrite, Shift=add, Alt=steal, Alt+Shift=steal+add)
	if ev.keycode >= KEY_1 and ev.keycode <= KEY_9:
		var num := ev.keycode - KEY_0
		if ev.ctrl_pressed or ev.shift_pressed or ev.alt_pressed:
			var add_m := ev.shift_pressed and not ev.ctrl_pressed
			assign_control_group(num, add_m, ev.alt_pressed)
		elif control_groups.has(num):
			recall_control_group(num, false)
		return

	# Camera Location Bookmarks Ctrl+F5..F8 save / F5..F8 recall
	if ev.keycode >= KEY_F5 and ev.keycode <= KEY_F8:
		var slot := ev.keycode - KEY_F5
		if ev.ctrl_pressed:
			camera_bookmarks[slot] = focus_pos
			ui_click.emit()
		elif camera_bookmarks.has(slot):
			focus_world(camera_bookmarks[slot] as Vector2)
		return

	match ev.keycode:
		KEY_ESCAPE:
			if cursor_mode != "normal":
				cursor_mode = "normal"
			elif inspected_enemy_id != -1:
				_clear_enemy_inspect()
			else:
				escape_menu_requested.emit()
		KEY_A:
			begin_attack_mode(ev.shift_pressed)
		KEY_P:
			begin_patrol_mode(ev.shift_pressed)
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
		KEY_TAB:
			cycle_subgroup()
			get_viewport().set_input_as_handled()
		KEY_SPACE:
			jump_to_alert_or_base()
		KEY_BACKSPACE:
			focus_own_base()
		KEY_R:
			begin_rally_mode(ev.shift_pressed)
		KEY_L:
			set_mouse_confined(not mouse_confined)
		KEY_F9:
			sandbox_toggle_requested.emit()
		KEY_F1:
			select_hero(false)
		KEY_F2:
			select_all_army(ev.alt_pressed)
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

func get_selected_target_ids() -> Dictionary:
	var out := {}
	if _sim == null:
		return out
	for uid in selected_ids.keys():
		var u := _sim.get_unit(uid)
		if u == null or not u.alive or u.owner != _sim.human_slot:
			continue
		if u.target_id > 0:
			var tu := _sim.get_unit(u.target_id)
			if tu != null and tu.alive:
				if u.order == "attack_unit":
					out[u.target_id] = "explicit"
				elif not out.has(u.target_id):
					out[u.target_id] = "auto"
	return out

func _pick_unit_at(spos: Vector2, filter: String) -> GolemSim.UnitData:
	var my_team := _sim.players[_sim.human_slot].team
	var best: GolemSim.UnitData = null
	var best_d := 48.0
	for u in _sim.units:
		if not u.alive:
			continue
		if filter == "own" and u.owner != _sim.human_slot:
			continue
		if filter == "enemy" and u.team == my_team:
			continue
		var unit_h := 9.0 if u.kind == "core" else (5.5 if u.is_structure else (5.4 if u.is_hero else 2.8))
		var feet_w := Vector3(u.pos.x, 0.3, u.pos.y)
		var head_w := Vector3(u.pos.x, unit_h, u.pos.y)
		if camera.is_position_behind(feet_w) and camera.is_position_behind(head_w):
			continue
		var feet_sp := camera.unproject_position(feet_w)
		var head_sp := camera.unproject_position(head_w)
		var closest := Geometry2D.get_closest_point_to_segment(spos, feet_sp, head_sp)
		var d := closest.distance_to(spos)
		var max_r := maxf(20.0, u.radius * 32.0 * (38.0 / zoom_height))
		if d < max_r and d < best_d:
			best_d = d
			best = u
	return best

func _pick_barricade_at(spos: Vector2) -> GolemSim.BarricadeData:
	if _sim == null:
		return null
	var best: GolemSim.BarricadeData = null
	var best_d := 64.0
	for b in _sim.barricades:
		if not b.alive:
			continue
		var sp := camera.unproject_position(Vector3(b.pos.x, 1.3, b.pos.y))
		var d := sp.distance_to(spos)
		var max_r := maxf(32.0, b.radius * 18.0 * (34.0 / zoom_height))
		if d < max_r and d < best_d:
			best_d = d
			best = b
	return best
