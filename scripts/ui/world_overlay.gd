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
			"camp_cleared":
				var c_ess := int(ev.get("essence", 0))
				_add_callout(ev.get("pos", Vector2.ZERO), str(ev.get("text", "+%d ESSENCE • CAMP" % c_ess)), Color("#fbbf24"), 1.25, 12)
			"elite_spawned":
				_add_callout(ev.get("pos", Vector2.ZERO), "ELITE GUARDIAN AWAKENED!", Color("#e879f9"), 1.65, 14)
			"elite_slain":
				var e_ess := int(ev.get("essence", 260))
				_add_callout(ev.get("pos", Vector2.ZERO), "RELIC GUARDIAN SLAIN! +%d" % e_ess, Color("#facc15"), 1.65, 14)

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
	var human_team := sim.players[sim.human_slot].team
	var target_map := cam_ctrl.get_selected_target_ids()

	# 0. World-space Tactical Lines, Target Lock Reticles & Ground Chevrons
	_draw_tactical_world_guides(cam, vp)
	_draw_target_reticle_and_hover(cam, vp, target_map, human_team)

	# 1. Crisp Friend-vs-Foe 2D Health & Shield Bars
	for u in sim.units:
		if not u.alive:
			continue
		var damaged := u.hp < u.max_hp or u.shield < u.max_shield
		var sel := cam_ctrl.selected_ids.has(u.id) or cam_ctrl.inspected_enemy_id == u.id
		var is_targeted := target_map.has(u.id) or cam_ctrl.target_flash_unit_id == u.id
		var is_hovered := cam_ctrl.hovered_unit_id == u.id
		if not show_all_bars and not u.is_structure and not u.is_hero and not damaged and not sel and not is_targeted and not is_hovered:
			continue

		var is_neu := u.is_neutral or u.owner < 0 or u.owner >= sim.players.size()
		var p2 := u.prev_pos.lerp(u.pos, render_alpha)
		var hero_scale := (1.0 + sim.players[u.owner].hero_build.scale_bonus * 0.42) if (u.is_hero and not is_neu) else 1.0
		var height := 10.4 if u.kind == "core" else (6.2 if u.is_structure else (5.9 * hero_scale if u.is_hero else (6.2 if u.is_elite else 3.35)))
		var terrain_y := ArenaMap.get_terrain_height(p2, sim.map_id)
		var wpos := Vector3(p2.x, terrain_y + height, p2.y)
		if cam.is_position_behind(wpos):
			continue
		var sp := cam.unproject_position(wpos)
		if not vp.grow(40.0).has_point(sp):
			continue

		var bar_sc := clampf(44.0 / maxf(20.0, cam_ctrl.zoom_height), 0.72, 1.15)
		var bw := 72.0 if u.kind == "core" else (58.0 if (u.is_hero or u.is_elite) else (42.0 if u.is_structure else (26.0 * bar_sc)))
		var bh := 6.0 if (u.is_hero or u.is_elite) else (4.8 if u.is_structure else 3.4)
		var bx := sp.x - bw * 0.5
		var by := sp.y - 7.0
		var has_sh := u.max_shield > 0.0

		var total_h := bh + (5.0 if has_sh else 2.0)
		var owner_col: Color = Color("#e879f9") if u.is_elite else (Color("#f59e0b") if is_neu else sim.players[u.owner].color)
		draw_rect(Rect2(bx - 6.0, by - 2.0, bw + 8.0, total_h + 2.0), Color(0.015, 0.025, 0.055, 0.92))
		if is_targeted or is_hovered:
			draw_rect(Rect2(bx - 7.0, by - 3.0, bw + 10.0, total_h + 4.0), Color("#ff2d46"), false, 1.6)
		elif u.is_hero:
			draw_rect(Rect2(bx - 7.0, by - 3.0, bw + 10.0, total_h + 4.0), Color("#f5c451"), false, 1.6)
		elif u.is_elite:
			draw_rect(Rect2(bx - 7.0, by - 3.0, bw + 10.0, total_h + 4.0), Color("#e879f9"), false, 1.6)
		else:
			draw_rect(Rect2(bx - 6.0, by - 2.0, bw + 8.0, total_h + 2.0), Color(0.28, 0.40, 0.58, 0.45), false, 1.0)
		# Crisp player-color team pip on the left edge of every health bar
		draw_rect(Rect2(bx - 4.5, by, 3.8, total_h - 1.5), owner_col)
		var hp_ratio := clampf(u.hp / maxf(1.0, u.max_hp), 0.0, 1.0)
		var hp_col: Color
		if is_neu:
			hp_col = Color("#e879f9") if u.is_elite else Color("#f59e0b")
		elif u.owner == sim.human_slot:
			hp_col = Color("#fbbf24") if hp_ratio <= 0.35 else Color("#22c55e")
		elif u.team == human_team:
			hp_col = Color("#38bdf8")
		else:
			hp_col = Color("#fb7185") if hp_ratio <= 0.35 else Color("#ef4444")
		draw_rect(Rect2(bx, by, bw * hp_ratio, bh), hp_col)
		# Subtle health segment dividers on Cores, Hero Golems, and Elite Guardians
		if u.kind == "core" or u.is_hero or u.is_elite:
			var step_val := 2000.0 if u.kind == "core" else 400.0
			var segs := int(floor(u.max_hp / step_val))
			for si in range(1, mini(segs, 10)):
				var sx := bx + bw * (float(si) * step_val / maxf(1.0, u.max_hp))
				if sx < bx + bw - 2.0:
					draw_line(Vector2(sx, by), Vector2(sx, by + bh), Color(0.02, 0.03, 0.06, 0.65), 1.0)
		if has_sh:
			var sh_ratio := clampf(u.shield / maxf(1.0, u.max_shield), 0.0, 1.0)
			draw_rect(Rect2(bx, by + bh + 1.5, bw * sh_ratio, 2.5), Color("#38bdf8"))

		var is_exp_target := str(target_map.get(u.id, "")) == "explicit" or u.id == cam_ctrl.target_flash_unit_id
		var debuff_top_y := by - 14.0
		if is_exp_target:
			var tfont := ThemeDB.fallback_font
			var tw_b := 42.0
			var tx_b := sp.x - tw_b * 0.5
			var ty_b := by - 16.0
			draw_rect(Rect2(tx_b, ty_b, tw_b, 12.0), Color(0.55, 0.04, 0.10, 0.94))
			draw_rect(Rect2(tx_b, ty_b, tw_b, 12.0), Color("#ff4d5e"), false, 1.1)
			draw_string(tfont, Vector2(tx_b + 4.0, ty_b + 9.5), "TARGET", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fff1f2"))
			debuff_top_y = by - 28.0
		elif u.is_elite:
			var efont := ThemeDB.fallback_font
			var ew_b := 80.0
			var ex_b := sp.x - ew_b * 0.5
			var ey_b := by - 16.0
			draw_rect(Rect2(ex_b, ey_b, ew_b, 12.0), Color(0.18, 0.04, 0.28, 0.92))
			draw_rect(Rect2(ex_b, ey_b, ew_b, 12.0), Color("#e879f9"), false, 1.1)
			draw_string(efont, Vector2(ex_b + 5.0, ey_b + 9.5), "ELITE GUARDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#fae8ff"))
			debuff_top_y = by - 28.0

		# Status debuff pips above health bar (SHRED / SEAR / CHILL)
		var debuffs: Array = []
		if u.shred_timer > 0.0:
			debuffs.append(["SHRED", Color("#fb923c")])
		if u.sear_timer > 0.0:
			debuffs.append(["SEAR", Color("#facc15")])
		if u.slow_timer > 0.0:
			debuffs.append(["CHILL", Color("#38bdf8")])
		if not debuffs.is_empty():
			if not u.is_hero and not u.is_structure and not sel and not is_targeted and cam_ctrl.zoom_height > 56.0:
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
					draw_rect(Rect2(px_cur, debuff_top_y, pw, 11.0), Color(0.03, 0.05, 0.09, 0.90))
					draw_rect(Rect2(px_cur, debuff_top_y, pw, 11.0), dcol, false, 1.0)
					draw_string(dfont, Vector2(px_cur + 3.0, debuff_top_y + 8.5), dtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, dcol)
					px_cur += pw + 2.0

	# 1a. Destructible Flank Barricades (always show when damaged or Alt held)
	for b in sim.barricades:
		if not b.alive:
			continue
		if b.hp >= b.max_hp and not show_all_bars:
			continue
		var bw3 := Vector3(b.pos.x, ArenaMap.get_terrain_height(b.pos, sim.map_id) + 4.3, b.pos.y)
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
		var world3 := Vector3(cw.x, ArenaMap.get_terrain_height(cw, sim.map_id) + 3.6 + t * 2.4, cw.y)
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

	# 3. Tactical Cursor Reticle (Attack-Move, Focus-Hostile, Rally, Patrol)
	_draw_tactical_cursor(vp, human_team)

func _draw_tactical_world_guides(cam: Camera3D, vp: Rect2) -> void:
	var human := sim.players[sim.human_slot]
	# A) Visual Spawn Rally Line when Core selected or Set-Rally mode active
	if human.alive and (cam_ctrl.cursor_mode == "set_rally" or cam_ctrl.selected_ids.has(human.core_id)):
		var r3 := Vector3(human.rally_pos.x, ArenaMap.get_terrain_height(human.rally_pos, sim.map_id) + 0.28, human.rally_pos.y)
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
		var w3 := Vector3(p_cur.x, ArenaMap.get_terrain_height(p_cur, sim.map_id) + 0.35, p_cur.y)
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
		var f3 := Vector3(first_w.x, ArenaMap.get_terrain_height(first_w, sim.map_id) + 0.35, first_w.y)
		if not cam.is_position_behind(f3):
			var next_sp := cam.unproject_position(f3)
			if vp.grow(180.0).has_point(last_sp) or vp.grow(180.0).has_point(next_sp):
				if u.order == "attack_unit":
					draw_line(last_sp, next_sp, Color(1.0, 0.22, 0.30, 0.80), 2.1)
				else:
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
				if cam_ctrl.cursor_mode == "attack_move" or Input.is_key_pressed(KEY_ALT):
					var dp := str(RaceRegistry.get_race(human.race_id).get("deity_passive_id", ""))
					var aura_r := 11.0 if dp == "aegis_pulse" else (12.0 if dp == "bastion_protocol" else (14.0 if dp == "living_roots" else 0.0))
					if aura_r > 0.0:
						_draw_ground_circle(cam, p2, aura_r, Color(0.22, 0.82, 0.96, 0.34), 1.4)
			elif cam_ctrl.cursor_mode == "attack_move" and u.attack_range > 3.0 and not range_shown:
				range_shown = true
				_draw_ground_circle(cam, p2, u.attack_range + u.radius, Color(0.98, 0.35, 0.40, 0.48), 1.5)

func _draw_target_reticle_and_hover(cam: Camera3D, vp: Rect2, target_map: Dictionary, human_team: int) -> void:
	# 1. Animated Ground Order Chevrons (Move / Attack-Move / Patrol)
	for om in cam_ctrl.order_markers:
		var wp: Vector2 = om["pos"]
		var otype: String = str(om["kind"])
		var age := float(om["age"])
		var dur := maxf(0.01, float(om["dur"]))
		var t := clampf(age / dur, 0.0, 1.0)
		var ocol := Color("#ff4d5e") if otype == "attack_move" else (Color("#38bdf8") if otype == "patrol" else Color("#4ade80"))
		var a := 1.0 - t * t
		var r_cur := lerpf(1.75, 0.45, t)
		_draw_ground_circle(cam, wp, r_cur, Color(ocol.r, ocol.g, ocol.b, 0.85 * a), 2.2)
		var c3 := Vector3(wp.x, 0.28, wp.y)
		if not cam.is_position_behind(c3):
			var csp := cam.unproject_position(c3)
			var arm := lerpf(18.0, 5.0, t)
			var acol := Color(ocol.r, ocol.g, ocol.b, 0.95 * a)
			draw_line(csp + Vector2(-arm - 5.0, 0), csp + Vector2(-arm * 0.4, 0), acol, 2.0)
			draw_line(csp + Vector2(arm + 5.0, 0), csp + Vector2(arm * 0.4, 0), acol, 2.0)
			draw_line(csp + Vector2(0, -arm - 5.0), csp + Vector2(0, -arm * 0.4), acol, 2.0)
			draw_line(csp + Vector2(0, arm + 5.0), csp + Vector2(0, arm * 0.4), acol, 2.0)

	# 2. Persistent Focus-Fire Target-Lock Brackets & Ground Reticles
	for uid_raw in target_map.keys():
		var tuid := int(uid_raw)
		var tu := sim.get_unit(tuid)
		if tu == null or not tu.alive:
			continue
		var mode := str(target_map[uid_raw])
		var tp2 := tu.prev_pos.lerp(tu.pos, render_alpha)
		var th := 8.8 if tu.kind == "core" else (5.2 if tu.is_structure else (5.4 if tu.is_hero else 2.75))
		var pulse := 0.5 + 0.5 * sin(_callout_clock * 12.0)
		var g_col := Color(1.0, 0.20, 0.28, 0.72 + pulse * 0.25) if mode == "explicit" else Color(1.0, 0.35, 0.40, 0.42)
		_draw_ground_circle(cam, tp2, tu.radius * (1.42 + pulse * 0.08), g_col, 2.3 if mode == "explicit" else 1.4)
		var w_feet := Vector3(tp2.x, 0.2, tp2.y)
		var w_head := Vector3(tp2.x, th, tp2.y)
		if not cam.is_position_behind(w_feet) and not cam.is_position_behind(w_head):
			var sp_f := cam.unproject_position(w_feet)
			var sp_h := cam.unproject_position(w_head)
			var half_h := maxf(16.0, absf(sp_f.y - sp_h.y) * 0.58)
			var half_w := maxf(16.0, half_h * 0.72)
			var mid := (sp_f + sp_h) * 0.5
			if vp.grow(80.0).has_point(mid):
				var bcol := Color(1.0, 0.24, 0.32, 0.96) if mode == "explicit" else Color(1.0, 0.38, 0.42, 0.65)
				_draw_corner_brackets(Rect2(mid.x - half_w, mid.y - half_h, half_w * 2.0, half_h * 2.0), bcol, 2.4 if mode == "explicit" else 1.5, 9.0 if mode == "explicit" else 6.0)

	# 3. Target-Lock Confirmation Flash (3-pulse StarCraft II converging crosshair on right-clicked enemy)
	if cam_ctrl.target_flash_unit_id > 0 and cam_ctrl.target_flash_timer > 0.0:
		var fu := sim.get_unit(cam_ctrl.target_flash_unit_id)
		if fu != null and fu.alive:
			var ft := clampf(cam_ctrl.target_flash_timer / 0.85, 0.0, 1.0)
			var fp2 := fu.prev_pos.lerp(fu.pos, render_alpha)
			var fw3 := Vector3(fp2.x, 2.2 if fu.is_hero else 1.3, fp2.y)
			if not cam.is_position_behind(fw3):
				var fsp := cam.unproject_position(fw3)
				var fpad := lerpf(16.0, 38.0, ft)
				var fcol := Color(1.0, 0.18, 0.28, clampf(ft * 1.4, 0.0, 1.0))
				_draw_corner_brackets(Rect2(fsp.x - fpad, fsp.y - fpad, fpad * 2.0, fpad * 2.0), fcol, 2.8, 11.0)
				_draw_ground_circle(cam, fp2, fu.radius * (1.25 + (1.0 - ft) * 0.9), fcol, 2.5)

	# 4. Hover Highlight + Compact Role Pill
	if cam_ctrl.hovered_unit_id > 0:
		var hu := sim.get_unit(cam_ctrl.hovered_unit_id)
		if hu != null and hu.alive:
			var hp2 := hu.prev_pos.lerp(hu.pos, render_alpha)
			var is_enemy := hu.team != human_team
			var hcol := Color("#ff4d5e") if is_enemy else (Color("#f5c451") if hu.is_hero else Color("#4ade80"))
			_draw_ground_circle(cam, hp2, hu.radius * 1.36, Color(hcol.r, hcol.g, hcol.b, 0.72), 1.8)
			var hw3 := Vector3(hp2.x, 3.2 if hu.is_hero else 1.7, hp2.y)
			if not cam.is_position_behind(hw3):
				var hsp := cam.unproject_position(hw3)
				_draw_corner_brackets(Rect2(hsp.x - 18.0, hsp.y - 18.0, 36.0, 36.0), hcol, 1.8, 7.0)
				var short_name := str((FactionData.UNIT_ARCHETYPES.get(hu.kind, {}) as Dictionary).get("short", hu.kind)).to_upper()
				var role_tag := "ENEMY DEITY" if (is_enemy and hu.is_hero) else ("HOSTILE • " + hu.rps_role.to_upper() if is_enemy else short_name)
				var hfont := ThemeDB.fallback_font
				var tw := float(role_tag.length()) * 5.6 + 10.0
				draw_rect(Rect2(hsp.x - tw * 0.5, hsp.y + 21.0, tw, 13.0), Color(0.02, 0.03, 0.07, 0.90))
				draw_rect(Rect2(hsp.x - tw * 0.5, hsp.y + 21.0, tw, 13.0), hcol, false, 1.0)
				draw_string(hfont, Vector2(hsp.x - tw * 0.5 + 5.0, hsp.y + 30.5), role_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, hcol)

	if cam_ctrl.hovered_barricade_id > 0 or (cam_ctrl.target_flash_barricade_id > 0 and cam_ctrl.target_flash_timer > 0.0):
		var bid := cam_ctrl.hovered_barricade_id if cam_ctrl.hovered_barricade_id > 0 else cam_ctrl.target_flash_barricade_id
		var hb := sim.get_barricade(bid)
		if hb != null and hb.alive:
			var bcol := Color("#fb923c")
			_draw_ground_circle(cam, hb.pos, hb.radius * 1.15, Color(bcol.r, bcol.g, bcol.b, 0.80), 2.2)
			var bw3 := Vector3(hb.pos.x, 1.8, hb.pos.y)
			if not cam.is_position_behind(bw3):
				var bsp := cam.unproject_position(bw3)
				_draw_corner_brackets(Rect2(bsp.x - 24.0, bsp.y - 24.0, 48.0, 48.0), bcol, 2.0, 9.0)

func _draw_corner_brackets(r: Rect2, col: Color, width: float, corner: float) -> void:
	var c := minf(corner, minf(r.size.x, r.size.y) * 0.4)
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var bl := Vector2(r.position.x, r.end.y)
	var br := r.end
	draw_line(tl, tl + Vector2(c, 0), col, width)
	draw_line(tl, tl + Vector2(0, c), col, width)
	draw_line(tr, tr + Vector2(-c, 0), col, width)
	draw_line(tr, tr + Vector2(0, c), col, width)
	draw_line(bl, bl + Vector2(c, 0), col, width)
	draw_line(bl, bl + Vector2(0, -c), col, width)
	draw_line(br, br + Vector2(-c, 0), col, width)
	draw_line(br, br + Vector2(0, -c), col, width)

func _draw_tactical_cursor(vp: Rect2, human_team: int) -> void:
	if cam_ctrl.is_dragging_box or cam_ctrl.is_middle_panning or cam_ctrl.modal_open or sim.draft_active:
		return
	var mpos := get_viewport().get_mouse_position()
	if not vp.has_point(mpos):
		return
	var hov_ctrl := get_viewport().gui_get_hovered_control()
	if hov_ctrl != null and hov_ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		return
	if cam_ctrl.minimap_ref != null and cam_ctrl.minimap_ref.visible and cam_ctrl.minimap_ref.get_global_rect().has_point(mpos):
		return

	var cm := cam_ctrl.cursor_mode
	var hovered_enemy := false
	if cam_ctrl.hovered_unit_id > 0:
		var hu := sim.get_unit(cam_ctrl.hovered_unit_id)
		if hu != null and hu.alive and hu.team != human_team:
			hovered_enemy = not cam_ctrl.selected_ids.is_empty()

	var col := Color.TRANSPARENT
	var badge := ""
	if cm == "attack_move" or (cm == "normal" and hovered_enemy):
		col = Color("#ff2d46")
		badge = "ATK" if cm == "attack_move" else "HIT"
	elif cm == "set_rally":
		col = Color("#4ade80")
		badge = "RLY"
	elif cm == "patrol":
		col = Color("#38bdf8")
		badge = "PTL"
	else:
		return

	var r_in := 5.0
	var r_out := 13.0
	draw_arc(mpos, 8.5, 0.0, TAU, 16, Color(col.r, col.g, col.b, 0.72), 1.4)
	draw_line(mpos + Vector2(-r_out, 0), mpos + Vector2(-r_in, 0), col, 2.0)
	draw_line(mpos + Vector2(r_in, 0), mpos + Vector2(r_out, 0), col, 2.0)
	draw_line(mpos + Vector2(0, -r_out), mpos + Vector2(0, -r_in), col, 2.0)
	draw_line(mpos + Vector2(0, r_in), mpos + Vector2(0, r_out), col, 2.0)
	if badge != "":
		var cfont := ThemeDB.fallback_font
		draw_rect(Rect2(mpos.x + 14.0, mpos.y - 7.0, 26.0, 12.0), Color(0.02, 0.03, 0.07, 0.90))
		draw_rect(Rect2(mpos.x + 14.0, mpos.y - 7.0, 26.0, 12.0), col, false, 1.0)
		draw_string(cfont, Vector2(mpos.x + 17.0, mpos.y + 2.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)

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
		var pt2 := Vector2(center_w.x + cos(ang) * radius_m, center_w.y + sin(ang) * radius_m)
		var w3 := Vector3(pt2.x, ArenaMap.get_terrain_height(pt2, sim.map_id) + 0.22, pt2.y)
		if cam.is_position_behind(w3):
			return
		pts.append(cam.unproject_position(w3))
	draw_polyline(pts, col, width)
