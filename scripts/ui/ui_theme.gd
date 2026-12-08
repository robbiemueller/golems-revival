class_name UiTheme
extends RefCounted

# Centralized Modern PC RTS Design System ("Obsidian Astral & Brushed Gold")

const BG_ABYSS := Color(0.020, 0.031, 0.067, 1.0)
const BG_PANEL := Color(0.039, 0.061, 0.110, 0.93)
const BG_ELEVATED := Color(0.067, 0.102, 0.176, 0.96)
const BG_CARD := Color(0.055, 0.084, 0.149, 0.95)
const BG_CARD_HOVER := Color(0.094, 0.145, 0.245, 0.98)
const BG_CARD_ACTIVE := Color(0.105, 0.215, 0.345, 0.97)
const BG_INPUT := Color(0.028, 0.044, 0.082, 0.96)

const GOLD := Color("#f5c451")
const GOLD_BRIGHT := Color("#fde047")
const GOLD_DIM := Color(0.68, 0.52, 0.20, 0.55)
const CYAN := Color("#38bdf8")
const CYAN_BRIGHT := Color("#7dd3fc")
const CYAN_DIM := Color(0.22, 0.56, 0.82, 0.42)
const EMERALD := Color("#34d399")
const CRIMSON := Color("#f43f5e")
const VIOLET := Color("#c084fc")
const AMBER := Color("#fb923c")

const TEXT_PRIMARY := Color("#f1f5f9")
const TEXT_SECONDARY := Color("#94a3b8")
const TEXT_MUTED := Color("#64748b")
const BORDER_SUBTLE := Color(0.30, 0.42, 0.62, 0.36)

const PORTRAIT_FILES := {
	"hero_golem": "hero_golem.png",
	"blade": "blade_golem.png",
	"hound": "hound_golem.png",
	"ember": "ember_golem.png",
	"bolt": "bolt_golem.png",
	"core": "golem_core.png",
	"pylon": "defense_pylon.png",
	"mini_factory": "aetherian_outpost.png",
	"aetherian_outpost": "aetherian_outpost.png",
	"meridian_trooper": "meridian_trooper.png",
	"meridian_striker": "meridian_striker.png",
	"meridian_pyromech": "meridian_pyromech.png",
	"meridian_strider": "meridian_strider.png",
	"meridian_core": "meridian_core.png",
	"meridian_pylon": "meridian_pylon.png",
	"meridian_outpost": "meridian_outpost.png",
	"nocthral_ravager": "nocthral_ravager.png",
	"nocthral_skitter": "nocthral_skitter.png",
	"nocthral_blightmaw": "nocthral_blightmaw.png",
	"nocthral_spinefiend": "nocthral_spinefiend.png",
	"nocthral_core": "nocthral_core.png",
	"nocthral_pylon": "nocthral_pylon.png",
	"nocthral_outpost": "nocthral_outpost.png",
	"map_vaelora": "arena_hero.png",
	"map_malakor": "nocthral_core.png",
	"map_meridian": "meridian_core.png",
}

static var _fonts_ready: bool = false
static var font_hero: Font
static var font_display: Font
static var font_semibold: Font
static var font_body: Font
static var font_mono: Font
static var _global_theme: Theme
static var _portrait_cache: Dictionary = {}
static var _vignette_shader: Shader

static func _ensure_fonts() -> void:
	if _fonts_ready:
		return
	_fonts_ready = true

	var base_sys := SystemFont.new()
	base_sys.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Trebuchet MS", "Verdana", "DejaVu Sans"])
	base_sys.font_weight = 400
	base_sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	base_sys.hinting = TextServer.HINTING_LIGHT
	font_body = base_sys

	var semi_sys := SystemFont.new()
	semi_sys.font_names = PackedStringArray(["Bahnschrift", "Segoe UI Semibold", "Segoe UI", "Trebuchet MS", "DejaVu Sans"])
	semi_sys.font_weight = 600
	semi_sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	font_semibold = semi_sys

	var disp_sys := SystemFont.new()
	disp_sys.font_names = PackedStringArray(["Bahnschrift", "Segoe UI Bold", "Trebuchet MS", "Impact", "DejaVu Sans"])
	disp_sys.font_weight = 700
	disp_sys.antialiasing = TextServer.FONT_ANTIALIASING_GRAY

	var disp_var := FontVariation.new()
	disp_var.base_font = disp_sys
	disp_var.spacing_glyph = 1
	font_display = disp_var

	var hero_var := FontVariation.new()
	hero_var.base_font = disp_sys
	hero_var.spacing_glyph = 4
	font_hero = hero_var

	var mono_sys := SystemFont.new()
	mono_sys.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "DejaVu Sans Mono"])
	mono_sys.font_weight = 600
	font_mono = mono_sys

static func get_global_theme() -> Theme:
	_ensure_fonts()
	if _global_theme != null:
		return _global_theme

	var th := Theme.new()
	th.default_font = font_body
	th.default_font_size = 13

	# Labels
	th.set_color("font_color", "Label", TEXT_PRIMARY)
	th.set_color("font_outline_color", "Label", Color(0.0, 0.0, 0.0, 0.72))
	th.set_constant("outline_size", "Label", 1)

	# Standard Buttons
	var sb_norm := _make_btn_box(Color(0.067, 0.100, 0.172, 0.94), BORDER_SUBTLE, 1, 7, 10, 6)
	var sb_hov := _make_btn_box(Color(0.105, 0.160, 0.275, 0.98), CYAN, 1, 7, 10, 6)
	var sb_prs := _make_btn_box(Color(0.045, 0.072, 0.130, 0.98), CYAN_BRIGHT, 2, 7, 10, 6)
	var sb_dis := _make_btn_box(Color(0.035, 0.048, 0.082, 0.55), Color(0.22, 0.30, 0.44, 0.22), 1, 7, 10, 6)
	var sb_empty := StyleBoxEmpty.new()

	for cls in ["Button", "OptionButton"]:
		th.set_stylebox("normal", cls, sb_norm)
		th.set_stylebox("hover", cls, sb_hov)
		th.set_stylebox("pressed", cls, sb_prs)
		th.set_stylebox("disabled", cls, sb_dis)
		th.set_stylebox("focus", cls, sb_empty)
		th.set_font("font", cls, font_semibold)
		th.set_font_size("font_size", cls, 12)
		th.set_color("font_color", cls, TEXT_PRIMARY)
		th.set_color("font_hover_color", cls, Color("#ffffff"))
		th.set_color("font_pressed_color", cls, CYAN_BRIGHT)
		th.set_color("font_disabled_color", cls, TEXT_MUTED)

	# PopupMenu for OptionButton dropdowns
	var pop_bg := make_panel_style(CYAN_DIM, 8, 6, 0, Color(0.035, 0.055, 0.105, 0.98))
	var pop_hov := _make_btn_box(Color(0.11, 0.22, 0.36, 0.96), CYAN, 1, 5, 8, 5)
	th.set_stylebox("panel", "PopupMenu", pop_bg)
	th.set_stylebox("hover", "PopupMenu", pop_hov)
	th.set_font("font", "PopupMenu", font_body)
	th.set_font_size("font_size", "PopupMenu", 12)
	th.set_color("font_color", "PopupMenu", TEXT_PRIMARY)
	th.set_color("font_hover_color", "PopupMenu", Color("#ffffff"))

	# LineEdit
	var le_norm := _make_btn_box(BG_INPUT, BORDER_SUBTLE, 1, 7, 10, 6)
	var le_foc := _make_btn_box(Color(0.038, 0.064, 0.120, 0.98), CYAN, 2, 7, 10, 6)
	th.set_stylebox("normal", "LineEdit", le_norm)
	th.set_stylebox("focus", "LineEdit", le_foc)
	th.set_color("font_color", "LineEdit", TEXT_PRIMARY)
	th.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)
	th.set_color("caret_color", "LineEdit", CYAN_BRIGHT)

	# ProgressBar
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.02, 0.032, 0.062, 0.92)
	pb_bg.border_color = Color(0.28, 0.38, 0.56, 0.42)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(4)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = GOLD
	pb_fill.set_corner_radius_all(3)
	th.set_stylebox("background", "ProgressBar", pb_bg)
	th.set_stylebox("fill", "ProgressBar", pb_fill)

	# HSeparator
	var hsep := StyleBoxLine.new()
	hsep.color = Color(0.32, 0.46, 0.70, 0.28)
	hsep.thickness = 1
	th.set_stylebox("separator", "HSeparator", hsep)

	# Tooltips
	var tt_bg := make_panel_style(GOLD_DIM, 8, 8, 0, Color(0.032, 0.048, 0.095, 0.98))
	th.set_stylebox("panel", "TooltipPanel", tt_bg)
	th.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)
	th.set_font_size("font_size", "TooltipLabel", 12)

	_global_theme = th
	return _global_theme

static func make_panel_style(
	accent: Color = BORDER_SUBTLE,
	radius: int = 10,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent
	sb.set_border_width_all(1)
	if top_accent > 0:
		sb.border_width_top = top_accent
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_size = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func apply_panel(
	panel: PanelContainer,
	accent: Color = BORDER_SUBTLE,
	radius: int = 10,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(accent, radius, pad, top_accent, bg))

static func _make_btn_box(
	bg: Color,
	border: Color,
	bw: int,
	radius: int,
	pad_x: int,
	pad_y: int,
	top_w: int = -1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if top_w >= 0:
		sb.border_width_top = top_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func apply_button(btn: Button, variant: String = "default", accent: Color = CYAN) -> void:
	_ensure_fonts()
	var sb_n: StyleBoxFlat
	var sb_h: StyleBoxFlat
	var sb_p: StyleBoxFlat
	var sb_d := _make_btn_box(Color(0.032, 0.045, 0.075, 0.55), Color(0.24, 0.32, 0.45, 0.22), 1, 7, 10, 6)

	match variant:
		"gold":
			sb_n = _make_btn_box(Color(0.32, 0.22, 0.06, 0.96), GOLD, 2, 8, 16, 10)
			sb_h = _make_btn_box(Color(0.42, 0.29, 0.08, 0.99), GOLD_BRIGHT, 2, 8, 16, 10)
			sb_p = _make_btn_box(Color(0.24, 0.16, 0.04, 0.99), GOLD_BRIGHT, 2, 8, 16, 10)
			btn.add_theme_color_override("font_color", Color("#fef9c3"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
			btn.add_theme_font_override("font", font_display)
		"cyan":
			sb_n = _make_btn_box(Color(0.08, 0.24, 0.38, 0.96), CYAN, 2, 8, 14, 8)
			sb_h = _make_btn_box(Color(0.12, 0.34, 0.52, 0.99), CYAN_BRIGHT, 2, 8, 14, 8)
			sb_p = _make_btn_box(Color(0.06, 0.18, 0.30, 0.99), CYAN_BRIGHT, 2, 8, 14, 8)
			btn.add_theme_color_override("font_color", Color("#e0f2fe"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
			btn.add_theme_font_override("font", font_display)
		"danger":
			sb_n = _make_btn_box(Color(0.24, 0.06, 0.10, 0.92), CRIMSON, 1, 8, 14, 8)
			sb_h = _make_btn_box(Color(0.36, 0.09, 0.14, 0.98), Color("#fb7185"), 2, 8, 14, 8)
			sb_p = _make_btn_box(Color(0.18, 0.04, 0.08, 0.98), CRIMSON, 2, 8, 14, 8)
			btn.add_theme_color_override("font_color", Color("#ffe4e6"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
		"card":
			sb_n = _make_btn_box(BG_CARD, BORDER_SUBTLE, 1, 9, 10, 8)
			sb_h = _make_btn_box(BG_CARD_HOVER, accent, 2, 9, 10, 8)
			sb_p = _make_btn_box(BG_ELEVATED, accent.lightened(0.25), 2, 9, 10, 8)
		"card_active":
			sb_n = _make_btn_box(BG_CARD_ACTIVE, accent, 2, 9, 10, 8, 3)
			sb_h = _make_btn_box(BG_CARD_ACTIVE.lightened(0.08), accent.lightened(0.2), 2, 9, 10, 8, 3)
			sb_p = _make_btn_box(BG_ELEVATED, accent.lightened(0.3), 2, 9, 10, 8, 3)
		"tab":
			sb_n = _make_btn_box(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 6, 12, 6)
			sb_h = _make_btn_box(Color(0.08, 0.13, 0.22, 0.72), BORDER_SUBTLE, 0, 6, 12, 6)
			sb_p = _make_btn_box(Color(0.10, 0.18, 0.30, 0.85), CYAN_DIM, 0, 6, 12, 6)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
			btn.add_theme_font_override("font", font_display)
		"tab_active":
			sb_n = _make_btn_box(Color(0.09, 0.16, 0.28, 0.88), GOLD, 0, 6, 12, 6)
			sb_n.border_width_bottom = 3
			sb_h = sb_n.duplicate()
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", GOLD_BRIGHT)
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
			btn.add_theme_font_override("font", font_display)
		"pill":
			sb_n = _make_btn_box(Color(0.055, 0.086, 0.148, 0.90), BORDER_SUBTLE, 1, 14, 10, 4)
			sb_h = _make_btn_box(Color(0.095, 0.148, 0.250, 0.96), accent, 1, 14, 10, 4)
			sb_p = _make_btn_box(Color(0.045, 0.070, 0.125, 0.98), accent, 2, 14, 10, 4)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
		"pill_active":
			sb_n = _make_btn_box(Color(0.10, 0.24, 0.38, 0.96), accent, 2, 14, 10, 4)
			sb_h = _make_btn_box(Color(0.13, 0.30, 0.46, 0.98), accent.lightened(0.2), 2, 14, 10, 4)
			sb_p = _make_btn_box(Color(0.08, 0.20, 0.32, 0.98), accent, 2, 14, 10, 4)
			btn.add_theme_color_override("font_color", Color("#ffffff"))
			btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
		"ghost":
			sb_n = _make_btn_box(Color(0.03, 0.05, 0.09, 0.40), BORDER_SUBTLE, 1, 6, 8, 4)
			sb_h = _make_btn_box(Color(0.09, 0.14, 0.23, 0.85), accent, 1, 6, 8, 4)
			sb_p = _make_btn_box(Color(0.05, 0.08, 0.14, 0.92), accent, 1, 6, 8, 4)
		_:
			sb_n = _make_btn_box(Color(0.067, 0.100, 0.172, 0.94), BORDER_SUBTLE, 1, 7, 10, 6)
			sb_h = _make_btn_box(Color(0.105, 0.160, 0.275, 0.98), accent, 1, 7, 10, 6)
			sb_p = _make_btn_box(Color(0.045, 0.072, 0.130, 0.98), accent, 2, 7, 10, 6)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func set_progress_fill(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.02, 0.032, 0.062, 0.92), radius: int = 3) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.set_corner_radius_all(radius)
	var fl := StyleBoxFlat.new()
	fl.bg_color = fill_col
	fl.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fl)

static func get_portrait(key: String) -> Texture2D:
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var fname: String = str(PORTRAIT_FILES.get(key, ""))
	if fname == "":
		return null
	var path := "res://assets/concept-art/%s" % fname
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path)
	if tex is Texture2D:
		_portrait_cache[key] = tex
		return tex as Texture2D
	return null

static func get_unit_portrait(race_id: String, slot_or_kind: String) -> Texture2D:
	if slot_or_kind == "hero_golem":
		return get_portrait("hero_golem")
	var u_spec := RaceRegistry.get_unit_spec(race_id, slot_or_kind)
	var mkey := str(u_spec.get("model", slot_or_kind))
	var tex := get_portrait(mkey)
	if tex != null:
		return tex
	return get_portrait(slot_or_kind)

static func get_structure_portrait(race_id: String, kind: String) -> Texture2D:
	var s_spec := RaceRegistry.get_structure_spec(race_id, kind)
	var mkey := str(s_spec.get("model", kind))
	var tex := get_portrait(mkey)
	if tex != null:
		return tex
	return get_portrait(kind)

static func get_map_portrait(map_id: String) -> Texture2D:
	return get_portrait("map_%s" % map_id)

static func make_portrait_frame(tex: Texture2D, sz: Vector2, border_col: Color = CYAN_DIM, radius: int = 8) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.040, 0.075, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(2)
	p.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func make_keycap(key_txt: String, accent: Color = CYAN) -> PanelContainer:
	_ensure_fonts()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.035, 0.068, 0.95)
	sb.border_color = accent
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)

	var l := Label.new()
	l.text = key_txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font_mono)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", accent.lightened(0.25))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

static func make_tag(txt: String, fg: Color, bg: Color) -> PanelContainer:
	_ensure_fonts()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)

	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_semibold)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", fg)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p

static func make_divider(col: Color = BORDER_SUBTLE) -> HSeparator:
	var sep := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = col
	line.thickness = 1
	sep.add_theme_stylebox_override("separator", line)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

static func ignore_mouse_recursive(root_node: Node, skip_root: bool = true) -> void:
	if root_node is Control and not skip_root:
		(root_node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in root_node.get_children():
		ignore_mouse_recursive(ch, false)

static func attach_card_content(btn: Button, content: Control, pad_x: int = 10, pad_y: int = 8) -> void:
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", pad_x)
	mc.add_theme_constant_override("margin_right", pad_x)
	mc.add_theme_constant_override("margin_top", pad_y)
	mc.add_theme_constant_override("margin_bottom", pad_y)
	mc.add_child(content)
	btn.add_child(mc)
	ignore_mouse_recursive(btn, true)

static func bind_hover_juice(ctrl: Control, sound: SoundManager = null, hover_scale: float = 1.025) -> void:
	ctrl.resized.connect(func():
		if is_instance_valid(ctrl):
			ctrl.pivot_offset = ctrl.size * 0.5
	)
	ctrl.mouse_entered.connect(func():
		if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
			return
		if ctrl is BaseButton and (ctrl as BaseButton).disabled:
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		if sound != null:
			sound.play_ui_hover()
		var tw := ctrl.create_tween().set_parallel(true)
		tw.tween_property(ctrl, "scale", Vector2(hover_scale, hover_scale), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ctrl, "self_modulate", Color(1.06, 1.06, 1.08, 1.0), 0.11)
	)
	ctrl.mouse_exited.connect(func():
		if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
			return
		ctrl.pivot_offset = ctrl.size * 0.5
		var tw := ctrl.create_tween().set_parallel(true)
		tw.tween_property(ctrl, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(ctrl, "self_modulate", Color.WHITE, 0.11)
	)

static func animate_fade_scale_in(ctrl: Control, dur: float = 0.20) -> void:
	if not is_instance_valid(ctrl) or not ctrl.is_inside_tree():
		return
	ctrl.pivot_offset = ctrl.size * 0.5
	ctrl.modulate.a = 0.0
	ctrl.scale = Vector2(0.96, 0.96)
	var tw := ctrl.create_tween().set_parallel(true)
	tw.tween_property(ctrl, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func make_menu_vignette_material(is_splash: bool) -> ShaderMaterial:
	if _vignette_shader == null:
		_vignette_shader = Shader.new()
		_vignette_shader.code = """
shader_type canvas_item;
uniform float mode_splash = 1.0;

void fragment() {
	vec2 uv = UV;
	float rad = length((uv - vec2(0.5, 0.48)) * vec2(1.15, 1.0));
	float splash_alpha = smoothstep(0.18, 0.88, rad) * 0.62 + 0.30;

	// Main menu clears center-right so the live orbiting 3D Sanctuary shines through
	float left_panel = (1.0 - smoothstep(0.18, 0.72, uv.x)) * 0.72;
	float top_band = (1.0 - smoothstep(0.0, 0.16, uv.y)) * 0.78;
	float bot_band = smoothstep(0.76, 1.0, uv.y) * 0.68;
	float edge_vig = smoothstep(0.45, 1.0, rad) * 0.32;
	float menu_alpha = clamp(0.14 + left_panel + top_band + bot_band + edge_vig, 0.14, 0.90);

	float a = mix(menu_alpha, splash_alpha, mode_splash);
	float pulse = sin(TIME * 0.65 + uv.x * 3.0 - uv.y * 2.0) * 0.015;
	vec3 base_col = vec3(0.020, 0.032, 0.070) + vec3(0.015, 0.028, 0.055) * (1.0 - rad) + vec3(pulse);
	COLOR = vec4(base_col, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _vignette_shader
	mat.set_shader_parameter("mode_splash", 1.0 if is_splash else 0.0)
	return mat

class MonolithEmblem:
	extends Control

	var accent: Color = UiTheme.CYAN
	var _t: float = 0.0

	func _init(sz := Vector2(88, 88), p_accent := UiTheme.CYAN) -> void:
		custom_minimum_size = sz
		accent = p_accent
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var pulse := 0.82 + 0.18 * sin(_t * 2.2)

		# Outer celestial halo
		draw_arc(c, r, 0.0, TAU, 36, Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.42), 1.5)
		draw_arc(c, r * 0.80, -PI * 0.2, PI * 1.2, 24, Color(accent.r, accent.g, accent.b, 0.55), 1.5)

		# Geometric Monolith diamond spire
		var outer := PackedVector2Array([
			c + Vector2(0, -r * 0.86),
			c + Vector2(r * 0.48, -r * 0.08),
			c + Vector2(0, r * 0.86),
			c + Vector2(-r * 0.48, -r * 0.08),
		])
		draw_colored_polygon(outer, Color(0.06, 0.10, 0.18, 0.95))
		var ring_pts := outer.duplicate()
		ring_pts.append(outer[0])
		draw_polyline(ring_pts, UiTheme.GOLD, 2.0)

		# Flanking chevrons
		draw_polyline(PackedVector2Array([
			c + Vector2(-r * 0.72, -r * 0.28),
			c + Vector2(-r * 0.92, 0),
			c + Vector2(-r * 0.72, r * 0.28),
		]), Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.8), 2.0)
		draw_polyline(PackedVector2Array([
			c + Vector2(r * 0.72, -r * 0.28),
			c + Vector2(r * 0.92, 0),
			c + Vector2(r * 0.72, r * 0.28),
		]), Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.8), 2.0)

		# Pulsing Core Crystal
		var core := PackedVector2Array([
			c + Vector2(0, -r * 0.38 * pulse),
			c + Vector2(r * 0.22 * pulse, 0),
			c + Vector2(0, r * 0.38 * pulse),
			c + Vector2(-r * 0.22 * pulse, 0),
		])
		draw_colored_polygon(core, accent.lightened(0.2))

class RankCrest:
	extends Control

	var rank_name: String = "Silver"
	var crest_color: Color = Color("#cbd5e1")

	func _init(sz := Vector2(36, 36), p_rank := "Silver", p_col := Color("#cbd5e1")) -> void:
		custom_minimum_size = sz
		rank_name = p_rank
		crest_color = p_col
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _tier_index() -> int:
		for i in range(PlayerProfile.RANK_DIVISIONS.size()):
			if str(PlayerProfile.RANK_DIVISIONS[i]["name"]) == rank_name:
				return PlayerProfile.RANK_DIVISIONS.size() - i
		return 1

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.44
		var hex := PackedVector2Array()
		for i in range(6):
			var a := -PI * 0.5 + float(i) * (TAU / 6.0)
			hex.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(hex, Color(crest_color.r * 0.18, crest_color.g * 0.18, crest_color.b * 0.22, 0.96))
		var outline := hex.duplicate()
		outline.append(hex[0])
		draw_polyline(outline, crest_color, 2.0)

		var inner := PackedVector2Array([
			c + Vector2(0, -r * 0.56),
			c + Vector2(r * 0.44, 0),
			c + Vector2(0, r * 0.56),
			c + Vector2(-r * 0.44, 0),
		])
		draw_colored_polygon(inner, Color(crest_color.r, crest_color.g, crest_color.b, 0.38))

		# Division chevron pips (1..3 visible bars/diamonds)
		var tier := _tier_index()
		var pips := mini(3, maxi(1, (tier + 1) / 3))
		for p in range(pips):
			var dy := (float(p) - float(pips - 1) * 0.5) * (r * 0.34)
			draw_line(c + Vector2(-r * 0.26, dy), c + Vector2(0, dy - r * 0.12), crest_color.lightened(0.35), 2.0)
			draw_line(c + Vector2(0, dy - r * 0.12), c + Vector2(r * 0.26, dy), crest_color.lightened(0.35), 2.0)

class ArcaneGlyph:
	extends Control

	var cat: String = "Offense"
	var visual_tag: String = ""
	var accent: Color = UiTheme.CYAN

	func _init(sz := Vector2(56, 56), p_cat := "Offense", p_vis := "", p_acc := UiTheme.CYAN) -> void:
		custom_minimum_size = sz
		cat = p_cat
		visual_tag = p_vis
		accent = p_acc
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(accent.r * 0.14, accent.g * 0.14, accent.b * 0.18, 0.92))
		draw_arc(c, r, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.72), 1.8)
		draw_arc(c, r * 0.74, 0.0, TAU, 24, Color(accent.r, accent.g, accent.b, 0.28), 1.0)

		var fg := accent.lightened(0.35)
		if visual_tag == "blades" or "Offense" in cat or "Shape" in cat:
			draw_line(c + Vector2(-r * 0.45, r * 0.45), c + Vector2(r * 0.48, -r * 0.48), fg, 2.6)
			draw_line(c + Vector2(-r * 0.45, -r * 0.45), c + Vector2(r * 0.48, r * 0.48), fg, 2.6)
			draw_circle(c, r * 0.14, UiTheme.GOLD_BRIGHT)
		elif visual_tag == "pauldrons" or visual_tag == "aura_bulwark" or "Defense" in cat:
			var sh := PackedVector2Array([
				c + Vector2(-r * 0.42, -r * 0.36),
				c + Vector2(r * 0.42, -r * 0.36),
				c + Vector2(r * 0.38, r * 0.14),
				c + Vector2(0, r * 0.52),
				c + Vector2(-r * 0.38, r * 0.14),
			])
			draw_colored_polygon(sh, Color(accent.r, accent.g, accent.b, 0.32))
			var sp := sh.duplicate()
			sp.append(sh[0])
			draw_polyline(sp, fg, 2.2)
		elif visual_tag == "crown" or "Aura" in cat:
			var cr := PackedVector2Array([
				c + Vector2(-r * 0.46, r * 0.30),
				c + Vector2(-r * 0.46, -r * 0.20),
				c + Vector2(-r * 0.18, r * 0.04),
				c + Vector2(0, -r * 0.42),
				c + Vector2(r * 0.18, r * 0.04),
				c + Vector2(r * 0.46, -r * 0.20),
				c + Vector2(r * 0.46, r * 0.30),
			])
			draw_colored_polygon(cr, Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.35))
			var cp := cr.duplicate()
			cp.append(cr[0])
			draw_polyline(cp, UiTheme.GOLD_BRIGHT, 2.2)
		elif visual_tag == "aura_storm" or "Proc" in cat:
			draw_polyline(PackedVector2Array([
				c + Vector2(r * 0.12, -r * 0.52),
				c + Vector2(-r * 0.22, -r * 0.02),
				c + Vector2(r * 0.08, -r * 0.02),
				c + Vector2(-r * 0.14, r * 0.52),
			]), fg, 2.8)
		else:
			var gem := PackedVector2Array([
				c + Vector2(0, -r * 0.52),
				c + Vector2(r * 0.42, 0),
				c + Vector2(0, r * 0.52),
				c + Vector2(-r * 0.42, 0),
			])
			draw_colored_polygon(gem, Color(accent.r, accent.g, accent.b, 0.42))
			var gp := gem.duplicate()
			gp.append(gem[0])
			draw_polyline(gp, fg, 2.2)
