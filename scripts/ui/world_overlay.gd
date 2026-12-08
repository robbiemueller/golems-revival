class_name WorldOverlay
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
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
	if sim == null or cam_ctrl == null or cam_ctrl.camera == null:
		return

	var cam := cam_ctrl.camera
	var vp := get_viewport_rect()

	# 1. Crisp 2D Health & Shield Bars projected over damaged, selected, Hero, or structure units
	for u in sim.units:
		if not u.alive:
			continue
		var damaged := u.hp < u.max_hp or u.shield < u.max_shield
		var sel := cam_ctrl.selected_ids.has(u.id)
		if not u.is_structure and not u.is_hero and not damaged and not sel:
			continue

		var p2 := u.prev_pos.lerp(u.pos, render_alpha)
		var hero_scale := (1.0 + sim.players[u.owner].hero_build.scale_bonus) if u.is_hero else 1.0
		var height := 5.6 if u.kind == "core" else (3.4 if u.is_structure else (3.35 * hero_scale if u.is_hero else 2.2))
		var wpos := Vector3(p2.x, height, p2.y)
		if cam.is_position_behind(wpos):
			continue
		var sp := cam.unproject_position(wpos)
		if not vp.grow(40.0).has_point(sp):
			continue

		var bw := 66.0 if u.kind == "core" else (52.0 if u.is_hero else (40.0 if u.is_structure else 25.0))
		var bh := 6.0 if u.is_hero else (5.0 if u.is_structure else 3.4)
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

	# 3. Crisp tactical crosshair ring when in Attack-Move or Set-Rally mode
	if cam_ctrl.cursor_mode != "normal" and not cam_ctrl.modal_open:
		var mp := get_viewport().get_mouse_position()
		var col := Color("#ff4d5e") if cam_ctrl.cursor_mode == "attack_move" else Color("#4ade80")
		draw_arc(mp, 12.0, 0.0, TAU, 24, col, 2.0)
		draw_line(mp + Vector2(-16, 0), mp + Vector2(-6, 0), col, 2.0)
		draw_line(mp + Vector2(6, 0), mp + Vector2(16, 0), col, 2.0)
		draw_line(mp + Vector2(0, -16), mp + Vector2(0, -6), col, 2.0)
		draw_line(mp + Vector2(0, 6), mp + Vector2(0, 16), col, 2.0)
