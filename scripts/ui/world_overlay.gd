class_name WorldOverlay
extends Control

var sim: GolemSim
var cam_ctrl: RtsCameraController
var render_alpha: float = 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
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

		var bw := 58.0 if u.kind == "core" else (46.0 if u.is_hero else (38.0 if u.is_structure else 24.0))
		var bh := 5.5 if u.is_hero else (4.5 if u.is_structure else 3.2)
		var bx := sp.x - bw * 0.5
		var by := sp.y - 6.0
		var has_sh := u.max_shield > 0.0

		var total_h := bh + (4.5 if has_sh else 2.0)
		var owner_col: Color = sim.players[u.owner].color
		draw_rect(Rect2(bx - 5.0, by - 1.0, bw + 6.0, total_h), Color(0.02, 0.03, 0.06, 0.88))
		if u.is_hero:
			draw_rect(Rect2(bx - 6.0, by - 2.0, bw + 8.0, total_h + 2.0), Color("#facc15"), false, 1.5)
		# Crisp player-color team pip on the left edge of every health bar
		draw_rect(Rect2(bx - 4.0, by, 3.5, total_h - 2.0), owner_col)
		var hp_ratio := clampf(u.hp / maxf(1.0, u.max_hp), 0.0, 1.0)
		var hp_col := Color("#4ade80") if hp_ratio > 0.55 else (Color("#facc15") if hp_ratio > 0.25 else Color("#f87171"))
		draw_rect(Rect2(bx, by, bw * hp_ratio, bh), hp_col)
		if has_sh:
			var sh_ratio := clampf(u.shield / maxf(1.0, u.max_shield), 0.0, 1.0)
			draw_rect(Rect2(bx, by + bh + 1.0, bw * sh_ratio, 2.0), Color("#38bdf8"))

	# 2. Drag-Select Box
	if cam_ctrl.is_dragging_box:
		var r := Rect2(cam_ctrl.drag_start, cam_ctrl.drag_end - cam_ctrl.drag_start).abs()
		draw_rect(r, Color(0.22, 0.74, 0.97, 0.14), true)
		draw_rect(r, Color(0.49, 0.83, 0.99, 0.92), false, 1.5)

	# 3. Crisp tactical crosshair ring when in Attack-Move or Set-Rally mode
	if cam_ctrl.cursor_mode != "normal" and not cam_ctrl.modal_open:
		var mp := get_viewport().get_mouse_position()
		var col := Color("#ff4d5e") if cam_ctrl.cursor_mode == "attack_move" else Color("#4ade80")
		draw_arc(mp, 12.0, 0.0, TAU, 24, col, 2.0)
		draw_line(mp + Vector2(-16, 0), mp + Vector2(-6, 0), col, 2.0)
		draw_line(mp + Vector2(6, 0), mp + Vector2(16, 0), col, 2.0)
		draw_line(mp + Vector2(0, -16), mp + Vector2(0, -6), col, 2.0)
		draw_line(mp + Vector2(0, 6), mp + Vector2(0, 16), col, 2.0)
