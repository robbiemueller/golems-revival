class_name WorldOverlay
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
var profile: PlayerProfile
var render_alpha: float = 1.0
var _callouts: Array[Dictionary] = []
var _callout_clock: float = 0.0
var _last_counter_at: float = -10.0
var _last_proc_at: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func clear_callouts() -> void:
	_callouts.clear()
	_last_proc_at.clear()
	_last_counter_at = -10.0

func ingest_events(events: Array[Dictionary]) -> void:
	for ev in events:
		match str(ev.get("type", "")):
			"counter_hit":
				if _callout_clock - _last_counter_at >= 0.45 and _callouts.size() < 18:
					_last_counter_at = _callout_clock
					_add_callout(ev.get("pos", Vector2.ZERO), "COUNTER +35%", Color("#38bdf8"), 0.85, 11)
			"deity_proc":
				var ptxt: String = str(ev.get("text", "DEITY PROC"))
				if _callout_clock - float(_last_proc_at.get(ptxt, -10.0)) >= 0.85:
					_last_proc_at[ptxt] = _callout_clock
					_add_callout(ev.get("pos", Vector2.ZERO), ptxt, (ev.get("color", Color("#34d399")) as Color).lightened(0.25), 1.05, 12)
			"hero_slain":
				if ev.has("pos"):
					_add_callout(ev["pos"], "DEITY SLAIN!", Color("#fb7185"), 1.25, 13)
			"hero_respawned":
				_add_callout(ev.get("pos", Vector2.ZERO), "DEITY REVIVED!", Color("#facc15"), 1.2, 13)
			"center_captured":
				_add_callout(Vector2.ZERO, "CITADEL CAPTURED!", Color("#facc15"), 1.35, 14)

func _add_callout(wpos: Vector2, txt: String, col: Color, dur: float, fsz: int) -> void:
	if _callouts.size() >= 18:
		_callouts.remove_at(0)
	_callouts.append({"pos": wpos, "text": txt, "color": col, "age": 0.0, "dur": dur, "fsz": fsz})

func _process(delta: float) -> void:
	_callout_clock += delta
	for i in range(_callouts.size() - 1, -1, -1):
		var c := _callouts[i]
		c["age"] = float(c["age"]) + delta
		if float(c["age"]) >= float(c["dur"]):
			_callouts.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if sim == null or cam_ctrl == null or cam_ctrl.camera == null or cam_ctrl.menu_orbit_active:
		return

	var cam := cam_ctrl.camera
	var vp := get_viewport_rect()
	var show_all_bars := (profile != null and profile.health_bar_mode == "always") or Input.is_key_pressed(KEY_ALT)

	# 0. World-space Tactical Lines: Rally Point, Queued Waypoints & Attack/Aura Range Rings
	_draw_tactical_world_guides(cam, vp)

	# 1. Crisp 2D Health & Shield Bars projected over damaged, selected, Hero, or structure units
	for u in sim.units:
		if not u.alive:
			continue
		var damaged := u.hp < u.max_hp or u.shield < u.max_shield
		var sel := cam_ctrl.selected_ids.has(u.id) or cam_ctrl.inspected_enemy_id == u.id
		if not show_all_bars and not u.is_structure and not u.is_hero and not damaged and not sel:
			continue

		var p2 := u.prev_pos.lerp(u.pos, render_alpha)
		var hero_scale := (1.0 + sim.players[u.owner].hero_build.scale_bonus) if u.is_hero else 1.0
		var height := 6.8 if u.kind == "core" else (4.2 if u.is_structure else (4.8 * hero_scale if u.is_hero else 3.15))
		var wpos := Vector3(p2.x, height, p2.y)
		if cam.is_position_behind(wpos):
			continue
		var sp := cam.unproject_position(wpos)
		if not vp.grow(40.0).has_point(sp):
			continue

		var bar_sc := clampf(54.0 / maxf(24.0, cam_ctrl.zoom_height), 0.72, 1.08)
		var bw := 66.0 if u.kind == "core" else (50.0 if u.is_hero else (38.0 if u.is_structure else (22.0 * bar_sc)))
		var bh := 5.5 if u.is_hero else (4.5 if u.is_structure else 3.0)
		var bx := sp.x - bw * 0.5
		var by := sp.y - 7.0
		var has_sh := u.max_shield > 0.0

		var total_h := bh + (5.0 if has_sh else 2.0)
		var owner_col: Color = sim.players[u.owner].color
		draw_rect(Rect2(bx - 6.0, by - 2.0, bw + 8.0, total_h + 2.0), Color(0.015, 0.025, 0.055, 0.92))
		if u.is_hero:
			draw_rect(Rect2(bx - 7.0, by - 3.0, bw + 10.0, total_h + 4.0), Color("#f5c451"), false, 1.6)
		else:
			draw_rect(Rect2(bx - 6.0, by - 2.0, bw + 8.0, total_h + 2.0), Color(0.28, 0.40, 0.58, 0.45), false, 1.0)
		# Crisp player-color team pip on the left edge of every health bar
		draw_rect(Rect2(bx - 4.5, by, 3.8, total_h - 1.5), owner_col)
		var hp_ratio := clampf(u.hp / maxf(1.0, u.max_hp), 0.0, 1.0)
		var hp_col := Color("#34d399") if hp_ratio > 0.55 else (Color("#fbbf24") if hp_ratio > 0.25 else Color("#fb7185"))
		draw_rect(Rect2(bx, by, bw * hp_ratio, bh), hp_col)
		# Subtle health segment dividers on Cores and Hero Golems
		if u.kind == "core" or u.is_hero:
			var step_val := 2000.0 if u.kind == "core" else 400.0
			var segs := int(floor(u.max_hp / step_val))
			for si in range(1, mini(segs, 10)):
				var sx := bx + bw * (float(si) * step_val / maxf(1.0, u.max_hp))
				if sx < bx + bw - 2.0:
					draw_line(Vector2(sx, by), Vector2(sx, by + bh), Color(0.02, 0.03, 0.06, 0.65), 1.0)
		if has_sh:
			var sh_ratio := clampf(u.shield / maxf(1.0, u.max_shield), 0.0, 1.0)
			draw_rect(Rect2(bx, by + bh + 1.5, bw * sh_ratio, 2.5), Color("#38bdf8"))

		# Status debuff pips above health bar (SHRED / SEAR / CHILL)
		var debuffs: Array = []
		if u.shred_timer > 0.0:
			debuffs.append(["SHRED", Color("#fb923c")])
		if u.sear_timer > 0.0:
			debuffs.append(["SEAR", Color("#facc15")])
		if u.slow_timer > 0.0:
			debuffs.append(["CHILL", Color("#38bdf8")])
		if not debuffs.is_empty():
			if not u.is_hero and not u.is_structure and not sel and cam_ctrl.zoom_height > 56.0:
				var dx_cur := bx + bw + 3.0
				for d_item in debuffs:
					draw_rect(Rect2(dx_cur, by, 3.5, 3.5), d_item[1])
					dx_cur += 4.5
			else:
				var dfont := ThemeDB.fallback_font
				var px_cur := bx - 2.0
				for d_item in debuffs:
					var dtxt: String = str(d_item[0])
					var dcol: Color = d_item[1]
					var pw := float(dtxt.length()) * 5.6 + 6.0
					draw_rect(Rect2(px_cur, by - 14.0, pw, 11.0), Color(0.03, 0.05, 0.09, 0.90))
					draw_rect(Rect2(px_cur, by - 14.0, pw, 11.0), dcol, false, 1.0)
					draw_string(dfont, Vector2(px_cur + 3.0, by - 5.5), dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, dcol)
					px_cur += pw + 2.0

	# 1a. Destructible Flank Barricades (always show when damaged or Alt held)
	for b in sim.barricades:
		if not b.alive:
			continue
		if b.hp >= b.max_hp and not show_all_bars:
			continue
		var bw3 := Vector3(b.pos.x, 4.3, b.pos.y)
		if cam.is_position_behind(bw3):
			continue
		var bsp := cam.unproject_position(bw3)
		if not vp.grow(40.0).has_point(bsp):
			continue
		var bbw := 48.0
		var bbh := 5.0
		var bbx := bsp.x - bbw * 0.5
		var bby := bsp.y - 8.0
		draw_rect(Rect2(bbx - 2.0, bby - 2.0, bbw + 4.0, bbh + 4.0), Color(0.02, 0.03, 0.06, 0.90))
		draw_rect(Rect2(bbx - 2.0, bby - 2.0, bbw + 4.0, bbh + 4.0), Color("#fb923c"), false, 1.1)
		var bratio := clampf(b.hp / maxf(1.0, b.max_hp), 0.0, 1.0)
		draw_rect(Rect2(bbx, bby, bbw * bratio, bbh), Color("#f59e0b"))

	# 1b. Smart-throttled floating tactical & Deity proc callouts
	var cfont := ThemeDB.fallback_font
	for c in _callouts:
		var cw: Vector2 = c["pos"]
		var age := float(c["age"])
		var dur := float(c["dur"])
		var t := clampf(age / maxf(0.01, dur), 0.0, 1.0)
		var world3 := Vector3(cw.x, 3.6 + t * 2.4, cw.y)
		if cam.is_position_behind(world3):
			continue
		var csp := cam.unproject_position(world3)
		if not vp.grow(60.0).has_point(csp):
			continue
		var ctxt: String = str(c["text"])
		var ccol: Color = c["color"]
		var alpha := clampf(1.0 - t * t, 0.0, 1.0)
		var fsz: int = int(c["fsz"])
		var tw := float(ctxt.length()) * (float(fsz) * 0.58)
		var pos_2d := Vector2(csp.x - tw * 0.5, csp.y)
		draw_rect(Rect2(pos_2d.x - 5.0, pos_2d.y - float(fsz) - 1.0, tw + 10.0, float(fsz) + 6.0), Color(0.02, 0.03, 0.06, 0.72 * alpha))
		draw_string(cfont, pos_2d + Vector2(1, 1), ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, 0.85 * alpha))
		draw_string(cfont, pos_2d, ctxt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(ccol.r, ccol.g, ccol.b, alpha))

	# 2. Drag-Select Box with corner accents
	if cam_ctrl.is_dragging_box:
		var r := Rect2(cam_ctrl.drag_start, cam_ctrl.drag_end - cam_ctrl.drag_start).abs()
		draw_rect(r, Color(0.22, 0.74, 0.97, 0.12), true)
		draw_rect(r, Color(0.49, 0.83, 0.99, 0.92), false, 1.5)
		var c_len := minf(10.0, minf(r.size.x, r.size.y) * 0.35)
		if c_len > 2.0:
			var gcol := Color("#f5c451")
			draw_line(r.position, r.position + Vector2(c_len, 0), gcol, 2.2)
			draw_line(r.position, r.position + Vector2(0, c_len), gcol, 2.2)
			var br := r.position + r.size
			draw_line(br, br - Vector2(c_len, 0), gcol, 2.2)
			draw_line(br, br - Vector2(0, c_len), gcol, 2.2)

func _draw_tactical_world_guides(cam: Camera3D, vp: Rect2) -> void:
	var human := sim.players[sim.human_slot]
	# A) Visual Spawn Rally Line when Core selected or Set-Rally mode active
	if human.alive and (cam_ctrl.cursor_mode == "set_rally" or cam_ctrl.selected_ids.has(human.core_id)):
		var r3 := Vector3(human.rally_pos.x, 0.28, human.rally_pos.y)
		if not cam.is_position_behind(r3):
			var rsp := cam.unproject_position(r3)
			_draw_ground_circle(cam, human.rally_pos, 1.35, Color(0.29, 0.87, 0.50, 0.85), 2.0)
			for u in sim.units:
				if u.alive and u.owner == sim.human_slot and (u.kind == "core" or u.kind == "outpost"):
					var s3 := Vector3(u.pos.x, 0.9, u.pos.y)
					if not cam.is_position_behind(s3):
						draw_dashed_line(cam.unproject_position(s3), rsp, Color(0.29, 0.87, 0.50, 0.72), 2.0, 9.0)

	# B) Queued Waypoint & Active Order Lines for Selected Units (capped to keep clutter low)
	var drawn_ways := 0
	for uid in cam_ctrl.selected_ids.keys():
		if drawn_ways >= 16:
			break
		var u := sim.get_unit(uid)
		if u == null or not u.alive or u.is_structure or u.owner != sim.human_slot:
			continue
		if u.order == "idle" or u.order == "hold":
			continue
		drawn_ways += 1
		var p_cur := u.prev_pos.lerp(u.pos, render_alpha)
		var w3 := Vector3(p_cur.x, 0.35, p_cur.y)
		if cam.is_position_behind(w3):
			continue
		var last_sp := cam.unproject_position(w3)
		var first_col := _order_line_color(u.order)
		var first_w := u.target_pos
		if u.order == "attack_unit" and u.target_id > 0:
			var tu := sim.get_unit(u.target_id)
			if tu != null and tu.alive:
				first_w = tu.pos
		elif u.order == "attack_barricade" and u.target_barricade_id > 0:
			var tb := sim.get_barricade(u.target_barricade_id)
			if tb != null and tb.alive:
				first_w = tb.pos
		var f3 := Vector3(first_w.x, 0.35, first_w.y)
		if not cam.is_position_behind(f3):
			var next_sp := cam.unproject_position(f3)
			if vp.grow(180.0).has_point(last_sp) or vp.grow(180.0).has_point(next_sp):
				draw_dashed_line(last_sp, next_sp, first_col, 1.8, 7.0)
				_draw_waypoint_pip(next_sp, first_col)
				if u.order == "patrol":
					var o3 := Vector3(u.patrol_origin.x, 0.35, u.patrol_origin.y)
					if not cam.is_position_behind(o3):
						var osp := cam.unproject_position(o3)
						draw_dashed_line(next_sp, osp, Color(0.22, 0.74, 0.97, 0.42), 1.3, 6.0)
						_draw_waypoint_pip(osp, Color(0.22, 0.74, 0.97, 0.7))
			last_sp = next_sp
		for q_raw in u.order_queue:
			var qd: Dictionary = q_raw
			var qp: Vector2 = qd.get("pos", first_w)
			var qcol := _order_line_color(str(qd.get("order", "move")))
			var q3 := Vector3(qp.x, 0.35, qp.y)
			if cam.is_position_behind(q3):
				continue
			var qsp := cam.unproject_position(q3)
			draw_dashed_line(last_sp, qsp, qcol, 1.6, 7.0)
			_draw_waypoint_pip(qsp, qcol)
			last_sp = qsp

	# C) Attack Range & Hero Deity Aura Preview Rings
	if profile == null or profile.show_range_rings:
		var range_shown := false
		for uid in cam_ctrl.selected_ids.keys():
			var u := sim.get_unit(uid)
			if u == null or not u.alive or u.is_structure or u.owner != sim.human_slot:
				continue
			var p2 := u.prev_pos.lerp(u.pos, render_alpha)
			if u.is_hero:
				var atk_col := Color(0.98, 0.35, 0.40, 0.58) if cam_ctrl.cursor_mode == "attack_move" else Color(0.96, 0.77, 0.32, 0.45)
				_draw_ground_circle(cam, p2, u.attack_range + u.radius, atk_col, 1.8)
				var dp := str(RaceRegistry.get_race(human.race_id).get("deity_passive_id", ""))
				var aura_r := 11.0 if dp == "aegis_pulse" else (12.0 if dp == "bastion_protocol" else (14.0 if dp == "living_roots" else 0.0))
				if aura_r > 0.0:
					_draw_ground_circle(cam, p2, aura_r, Color(0.22, 0.82, 0.96, 0.34), 1.4)
			elif cam_ctrl.cursor_mode == "attack_move" and u.attack_range > 2.4 and not range_shown:
				range_shown = true
				_draw_ground_circle(cam, p2, u.attack_range + u.radius, Color(0.98, 0.35, 0.40, 0.48), 1.5)

func _order_line_color(order_name: String) -> Color:
	if order_name == "attack_barricade":
		return Color(0.98, 0.57, 0.24, 0.85)
	if order_name == "attack_move" or order_name == "attack_unit":
		return Color(0.98, 0.32, 0.38, 0.80)
	if order_name == "patrol":
		return Color(0.22, 0.74, 0.97, 0.80)
	return Color(0.29, 0.87, 0.50, 0.78)

func _draw_waypoint_pip(sp: Vector2, col: Color) -> void:
	var r := 4.2
	draw_colored_polygon(PackedVector2Array([
		sp + Vector2(0, -r), sp + Vector2(r, 0), sp + Vector2(0, r), sp + Vector2(-r, 0)
	]), col)

func _draw_ground_circle(cam: Camera3D, center_w: Vector2, radius_m: float, col: Color, width: float) -> void:
	var segs := 28
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var ang := (float(i) / float(segs)) * TAU
		var w3 := Vector3(center_w.x + cos(ang) * radius_m, 0.24, center_w.y + sin(ang) * radius_m)
		if cam.is_position_behind(w3):
			return
		pts.append(cam.unproject_position(w3))
	draw_polyline(pts, col, width)
