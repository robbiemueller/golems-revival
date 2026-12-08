class_name UiTheme
extends RefCounted

# Approved AAA UI Architecture: "Astral Reliquary" (Hextech x Hades II x Protoss)

const BG_ABYSS := Color("#060912")
const BG_PANEL := Color(0.043, 0.067, 0.125, 0.94)
const BG_RECESSED := Color(0.027, 0.043, 0.082, 0.96)
const BG_ELEVATED := Color(0.078, 0.122, 0.215, 0.97)
const BG_CARD := Color(0.055, 0.086, 0.155, 0.95)
const BG_CARD_HOVER := Color(0.098, 0.152, 0.258, 0.98)
const BG_CARD_ACTIVE := Color(0.115, 0.220, 0.345, 0.98)
const BG_INPUT := Color(0.025, 0.040, 0.078, 0.96)

const GOLD := Color("#C6A15B")
const GOLD_BRIGHT := Color("#ECD49A")
const GOLD_DARK := Color("#6E5324")
const GOLD_DIM := Color(0.78, 0.63, 0.36, 0.48)

const CYAN := Color("#2ED3EA")
const CYAN_BRIGHT := Color("#7DD3FC")
const CYAN_DIM := Color(0.18, 0.72, 0.88, 0.42)

const EMERALD := Color("#34D399")
const CRIMSON := Color("#F43F5E")
const VIOLET := Color("#C084FC")
const AMBER := Color("#F2B642")

const TEXT_PRIMARY := Color("#F0EAE0")
const TEXT_SECONDARY := Color("#A3B1C6")
const TEXT_MUTED := Color("#64748B")
const BORDER_SUBTLE := Color(0.45, 0.38, 0.24, 0.55)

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
static var _ui_tex_cache: Dictionary = {}
static var _vignette_shader: Shader
static var _sheen_shader: Shader
static var _foil_shader: Shader
static var _portrait_mask_shader: Shader
static var _grain_shader: Shader

# Active Race UI Skin state (switchable at runtime from Opening Menu bottom bar or Auto-Match!)
static var active_theme_race: String = "aetherian"
static var active_chrome: String = "astral_gold"
static var BG_DEEP_DYN: Color = BG_ABYSS
static var BG_PANEL_DYN: Color = BG_PANEL
static var BG_RECESSED_DYN: Color = BG_RECESSED
static var GOLD_DYN: Color = GOLD
static var GOLD_BRIGHT_DYN: Color = GOLD_BRIGHT
static var ACCENT_DYN: Color = CYAN
static var ACCENT_BRIGHT_DYN: Color = CYAN_BRIGHT

static func apply_race_theme(race_id: String) -> void:
	var th := RaceRegistry.get_race_theme(race_id)
	active_theme_race = race_id if not th.is_empty() else "aetherian"
	active_chrome = str(th.get("chrome", "astral_gold"))
	BG_DEEP_DYN = th.get("bg_deep", BG_ABYSS) as Color
	BG_PANEL_DYN = th.get("bg_panel", BG_PANEL) as Color
	BG_RECESSED_DYN = th.get("bg_recessed", BG_RECESSED) as Color
	GOLD_DYN = th.get("gold", GOLD) as Color
	GOLD_BRIGHT_DYN = th.get("gold_bright", GOLD_BRIGHT) as Color
	ACCENT_DYN = th.get("accent", CYAN) as Color
	ACCENT_BRIGHT_DYN = th.get("accent_bright", CYAN_BRIGHT) as Color
	_global_theme = null

static func _load_font_res(path: String, fallback_names: PackedStringArray, weight: int) -> Font:
	if ResourceLoader.exists(path):
		var f := load(path)
		if f is Font:
			return f as Font
	var sf := SystemFont.new()
	sf.font_names = fallback_names
	sf.font_weight = weight
	sf.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sf.hinting = TextServer.HINTING_LIGHT
	return sf

static func _ensure_fonts() -> void:
	if _fonts_ready:
		return
	_fonts_ready = true

	var cinzel_base := _load_font_res("res://assets/fonts/Cinzel.ttf", PackedStringArray(["Georgia", "Cinzel", "Times New Roman"]), 700)
	var inter_base := _load_font_res("res://assets/fonts/Inter.ttf", PackedStringArray(["Segoe UI", "Inter", "Trebuchet MS"]), 400)
	var mono_base := _load_font_res("res://assets/fonts/JetBrainsMono.ttf", PackedStringArray(["Consolas", "Cascadia Mono", "Courier New"]), 600)

	var body_var := FontVariation.new()
	body_var.base_font = inter_base
	body_var.variation_opentype = {"wght": 450}
	body_var.opentype_features = {"tnum": 1}
	font_body = body_var

	var semi_var := FontVariation.new()
	semi_var.base_font = inter_base
	semi_var.variation_opentype = {"wght": 650}
	semi_var.opentype_features = {"tnum": 1}
	font_semibold = semi_var

	var disp_var := FontVariation.new()
	disp_var.base_font = cinzel_base
	disp_var.variation_opentype = {"wght": 700}
	disp_var.spacing_glyph = 2
	font_display = disp_var

	var hero_var := FontVariation.new()
	hero_var.base_font = cinzel_base
	hero_var.variation_opentype = {"wght": 800}
	hero_var.spacing_glyph = 4
	font_hero = hero_var

	var mono_var := FontVariation.new()
	mono_var.base_font = mono_base
	mono_var.variation_opentype = {"wght": 650}
	mono_var.opentype_features = {"tnum": 1}
	font_mono = mono_var

static func get_ui_tex(rel_name: String) -> Texture2D:
	var cache_k := "%s:%s" % [active_chrome, rel_name]
	if _ui_tex_cache.has(cache_k):
		return _ui_tex_cache[cache_k] as Texture2D
	if active_chrome != "" and active_chrome != "astral_gold":
		var arch_path := "res://assets/ui/archetypes/%s/%s" % [active_chrome, rel_name]
		if ResourceLoader.exists(arch_path):
			var at := load(arch_path)
			if at is Texture2D:
				_ui_tex_cache[cache_k] = at
				return at as Texture2D
	var path := "res://assets/ui/%s" % rel_name
	if not ResourceLoader.exists(path):
		return null
	var t := load(path)
	if t is Texture2D:
		_ui_tex_cache[cache_k] = t
		return t as Texture2D
	return null

static func get_race_splash(race_id: String) -> Texture2D:
	var sp := str(RaceRegistry.get_race_theme(race_id).get("splash_path", "res://assets/ui/title_hero_splash.png"))
	if ResourceLoader.exists(sp):
		var t := load(sp)
		if t is Texture2D:
			return t as Texture2D
	return get_ui_tex("title_hero_splash.png")

static func get_race_crest(race_id: String) -> Texture2D:
	var cp := str(RaceRegistry.get_race_theme(race_id).get("crest_path", "res://assets/ui/title_crest_emblem.png"))
	if ResourceLoader.exists(cp):
		var t := load(cp)
		if t is Texture2D:
			return t as Texture2D
	return get_ui_tex("title_crest_emblem.png")

static func get_avatar_texture(avatar_id: String) -> Texture2D:
	var parts := avatar_id.split(":")
	if parts.size() == 2:
		var rid := parts[0]
		var slot := parts[1]
		if slot == "deity" or slot == "awakened":
			return get_unit_portrait(rid, "deity")
		return get_unit_portrait(rid, slot)
	return get_portrait("hero_golem")

static func make_avatar_badge(avatar_id: String, border_id: String = "default", sz: Vector2 = Vector2(44, 44), accent_col: Color = GOLD_DYN) -> Control:
	var is_mythic := (border_id == "mythic_anim")
	var is_awakened := avatar_id.ends_with(":awakened")
	var bcol := GOLD_BRIGHT_DYN if is_mythic else accent_col
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG_RECESSED_DYN
	sb.border_color = bcol
	sb.set_border_width_all(3 if is_mythic else 2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(2)
	if is_mythic:
		sb.shadow_size = 6
		sb.shadow_color = Color(bcol.r, bcol.g, bcol.b, 0.55)
	p.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture = get_avatar_texture(avatar_id)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_awakened:
		tr.material = make_card_foil_material(GOLD_BRIGHT_DYN, 0.42)
	elif is_mythic:
		tr.material = make_sheen_material(GOLD_BRIGHT_DYN, 0.55, 2.8)
	p.add_child(tr)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func get_icon(icon_name: String) -> Texture2D:
	return get_ui_tex("icons/%s.png" % icon_name)

static func make_icon_rect(icon_name: String, sz: Vector2 = Vector2(18, 18), tint: Color = Color.WHITE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = get_icon(icon_name)
	tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

static func get_global_theme() -> Theme:
	_ensure_fonts()
	if _global_theme != null:
		return _global_theme

	var th := Theme.new()
	th.default_font = font_body
	th.default_font_size = 13

	th.set_color("font_color", "Label", TEXT_PRIMARY)
	th.set_color("font_outline_color", "Label", Color(0.0, 0.0, 0.0, 0.85))
	th.set_constant("outline_size", "Label", 1)

	var sb_n := _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, ACCENT_DYN.lerp(Color(0.55, 0.62, 0.76), 0.76), BG_CARD, BORDER_SUBTLE)
	var sb_h := _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, ACCENT_BRIGHT_DYN, BG_CARD_HOVER, ACCENT_DYN)
	var sb_p := _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, ACCENT_DYN, BG_ELEVATED, ACCENT_BRIGHT_DYN)
	var sb_d := _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, Color(0.32, 0.36, 0.44, 0.55), Color(0.032, 0.045, 0.075, 0.55), Color(0.22, 0.30, 0.44, 0.22))
	var sb_empty := StyleBoxEmpty.new()

	for cls in ["Button", "OptionButton"]:
		th.set_stylebox("normal", cls, sb_n)
		th.set_stylebox("hover", cls, sb_h)
		th.set_stylebox("pressed", cls, sb_p)
		th.set_stylebox("disabled", cls, sb_d)
		th.set_stylebox("focus", cls, sb_empty)
		th.set_font("font", cls, font_semibold)
		th.set_font_size("font_size", cls, 12)
		th.set_color("font_color", cls, TEXT_PRIMARY)
		th.set_color("font_hover_color", cls, GOLD_BRIGHT)
		th.set_color("font_pressed_color", cls, CYAN_BRIGHT)
		th.set_color("font_disabled_color", cls, TEXT_MUTED)

	var pop_bg := make_panel_style(GOLD_DIM, 8, 8, 0, Color(0.035, 0.055, 0.105, 0.98))
	var pop_hov := _make_textured_or_flat_btn("btn_secondary_9s.png", 18.0, 12.0, 8, 5, Color(0.45, 0.72, 0.94, 0.96), Color(0.11, 0.22, 0.36, 0.96), CYAN)
	th.set_stylebox("panel", "PopupMenu", pop_bg)
	th.set_stylebox("hover", "PopupMenu", pop_hov)
	th.set_font("font", "PopupMenu", font_body)
	th.set_font_size("font_size", "PopupMenu", 12)
	th.set_color("font_color", "PopupMenu", TEXT_PRIMARY)
	th.set_color("font_hover_color", "PopupMenu", Color("#ffffff"))

	var le_n := _make_textured_or_flat_btn("panel_inset_9s.png", 16.0, 16.0, 10, 6, Color.WHITE, BG_INPUT, BORDER_SUBTLE)
	var le_f := _make_textured_or_flat_btn("panel_inset_9s.png", 16.0, 16.0, 10, 6, Color(0.75, 0.95, 1.0, 1.0), Color(0.038, 0.064, 0.120, 0.98), CYAN)
	th.set_stylebox("normal", "LineEdit", le_n)
	th.set_stylebox("focus", "LineEdit", le_f)
	th.set_color("font_color", "LineEdit", TEXT_PRIMARY)
	th.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)
	th.set_color("caret_color", "LineEdit", CYAN_BRIGHT)

	var pb_bg := _make_bar_box("bar_frame_9s.png", Color.WHITE, Color(0.02, 0.032, 0.062, 0.92), 3)
	var pb_fill := _make_bar_box("bar_fill_9s.png", GOLD_DYN, GOLD_DYN, 2)
	th.set_stylebox("background", "ProgressBar", pb_bg)
	th.set_stylebox("fill", "ProgressBar", pb_fill)

	var hsep := StyleBoxLine.new()
	hsep.color = Color(0.78, 0.63, 0.36, 0.32)
	hsep.thickness = 1
	th.set_stylebox("separator", "HSeparator", hsep)

	var tt_bg := make_panel_style(GOLD_DIM, 8, 8, 0, Color(0.032, 0.048, 0.095, 0.98))
	th.set_stylebox("panel", "TooltipPanel", tt_bg)
	th.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)
	th.set_font_size("font_size", "TooltipLabel", 12)

	_global_theme = th
	return _global_theme

static func make_panel_style(
	accent: Color = GOLD_DIM,
	radius: int = 10,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> StyleBox:
	var eff_bg := bg
	if bg == BG_PANEL:
		eff_bg = BG_PANEL_DYN
	elif bg == BG_RECESSED:
		eff_bg = BG_RECESSED_DYN
	var use_inset := eff_bg.a < 0.85 or (accent.a < 0.42 and top_accent == 0) or pad <= 10
	var tex_name := "panel_inset_9s.png" if use_inset else "panel_primary_9s.png"
	var tex := get_ui_tex(tex_name)
	if tex != null:
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		var tm := 12.0 if use_inset else 32.0
		sbt.texture_margin_left = tm
		sbt.texture_margin_right = tm
		sbt.texture_margin_top = tm
		sbt.texture_margin_bottom = tm
		sbt.content_margin_left = maxi(pad, 16)
		sbt.content_margin_right = maxi(pad, 16)
		sbt.content_margin_top = maxi(pad, 6)
		sbt.content_margin_bottom = maxi(pad, 6)
		var ov := 0.0 if use_inset else 5.0
		sbt.expand_margin_left = ov
		sbt.expand_margin_right = ov
		sbt.expand_margin_top = ov
		sbt.expand_margin_bottom = ov
		if bg.a < 0.99:
			sbt.modulate_color = Color(1.0, 1.0, 1.0, clampf(bg.a + 0.06, 0.68, 1.0))
		return sbt

	var sb := StyleBoxFlat.new()
	sb.bg_color = eff_bg
	sb.border_color = accent
	sb.set_border_width_all(1)
	if top_accent > 0:
		sb.border_width_top = top_accent
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_size = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func apply_panel(
	panel: PanelContainer,
	accent: Color = GOLD_DIM,
	radius: int = 10,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(accent, radius, pad, top_accent, bg))

static func _make_textured_or_flat_btn(
	tex_name: String,
	mx: float,
	my: float,
	pad_x: int,
	pad_y: int,
	mod_col: Color,
	fallback_bg: Color,
	fallback_border: Color
) -> StyleBox:
	var tex := get_ui_tex(tex_name)
	if tex != null:
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.texture_margin_left = mx
		sbt.texture_margin_right = mx
		sbt.texture_margin_top = my
		sbt.texture_margin_bottom = my
		sbt.content_margin_left = pad_x
		sbt.content_margin_right = pad_x
		sbt.content_margin_top = pad_y
		sbt.content_margin_bottom = pad_y
		sbt.modulate_color = mod_col
		return sbt
	var sb := StyleBoxFlat.new()
	sb.bg_color = fallback_bg
	sb.border_color = fallback_border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func apply_button(btn: Button, variant: String = "default", accent: Color = CYAN) -> void:
	_ensure_fonts()
	var sb_n: StyleBox
	var sb_h: StyleBox
	var sb_p: StyleBox
	var sb_d := _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, Color(0.32, 0.36, 0.44, 0.55), Color(0.03, 0.04, 0.07, 0.55), Color(0.24, 0.32, 0.45, 0.22))

	match variant:
		"gold":
			sb_n = _make_textured_or_flat_btn("btn_primary_9s.png", 68.0, 12.0, 34, 6, Color(0.98, 0.96, 0.92, 1.0), Color(0.32, 0.22, 0.06, 0.96), GOLD)
			sb_h = _make_textured_or_flat_btn("btn_primary_9s.png", 68.0, 12.0, 34, 6, Color(1.12, 1.08, 1.02, 1.0), Color(0.42, 0.29, 0.08, 0.99), GOLD_BRIGHT)
			sb_p = _make_textured_or_flat_btn("btn_primary_9s.png", 68.0, 12.0, 34, 6, Color(0.86, 0.82, 0.76, 1.0), Color(0.24, 0.16, 0.04, 0.99), GOLD_BRIGHT)
			btn.add_theme_color_override("font_color", Color("#FFFBEB"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.01, 0.95))
			btn.add_theme_constant_override("outline_size", 3)
			btn.add_theme_font_override("font", font_display)
		"cyan":
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(0.45, 0.85, 1.0, 0.98), Color(0.08, 0.24, 0.38, 0.96), CYAN)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(0.68, 0.95, 1.0, 1.0), Color(0.12, 0.34, 0.52, 0.99), CYAN_BRIGHT)
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(0.35, 0.72, 0.90, 1.0), Color(0.06, 0.18, 0.30, 0.99), CYAN_BRIGHT)
			btn.add_theme_color_override("font_color", Color("#E0F2FE"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"nav":
			sb_n = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 20, 8, GOLD_DYN.lerp(Color(0.20, 0.24, 0.34), 0.82), BG_RECESSED_DYN, BORDER_SUBTLE)
			sb_h = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 20, 8, GOLD_DYN.lerp(Color(0.32, 0.32, 0.36), 0.35), BG_PANEL_DYN, GOLD_DYN)
			sb_p = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 20, 8, ACCENT_DYN.lerp(Color.WHITE, 0.15), BG_ELEVATED, ACCENT_DYN)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT_DYN)
			btn.add_theme_font_override("font", font_display)
		"nav_active":
			sb_n = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 20, 8, GOLD_DYN.lerp(Color(0.95, 0.85, 0.65), 0.35), BG_PANEL_DYN, GOLD_DYN)
			sb_h = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 20, 8, GOLD_BRIGHT_DYN, BG_ELEVATED, GOLD_BRIGHT_DYN)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", Color("#FFFBEB"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"danger":
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(0.95, 0.42, 0.48, 0.96), Color(0.24, 0.06, 0.10, 0.92), CRIMSON)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(1.08, 0.52, 0.58, 1.0), Color(0.36, 0.09, 0.14, 0.98), Color("#FB7185"))
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 14, 8, Color(0.76, 0.32, 0.38, 1.0), Color(0.18, 0.04, 0.08, 0.98), CRIMSON)
			btn.add_theme_color_override("font_color", Color("#FFE4E6"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"card":
			var tint_n := accent.lerp(Color(0.55, 0.62, 0.76), 0.72)
			var tint_h := accent.lerp(Color.WHITE, 0.25)
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, Color(tint_n.r, tint_n.g, tint_n.b, 0.94), BG_CARD, BORDER_SUBTLE)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, Color(tint_h.r, tint_h.g, tint_h.b, 0.98), BG_CARD_HOVER, accent)
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, Color(accent.r, accent.g, accent.b, 0.98), BG_ELEVATED, accent.lightened(0.2))
		"card_active":
			var act_t := accent.lerp(Color.WHITE, 0.18)
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, Color(act_t.r, act_t.g, act_t.b, 1.0), BG_CARD_ACTIVE, accent)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, Color(act_t.r, act_t.g, act_t.b, 1.0).lightened(0.14), BG_CARD_ACTIVE.lightened(0.08), accent.lightened(0.2))
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 8, accent, BG_ELEVATED, accent.lightened(0.3))
		"tab":
			sb_n = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 12, 6, Color(0.18, 0.22, 0.30, 0.65), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
			sb_h = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 12, 6, Color(0.45, 0.40, 0.28, 0.85), Color(0.08, 0.13, 0.22, 0.72), BORDER_SUBTLE)
			sb_p = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 12, 6, Color(0.55, 0.70, 0.85, 0.90), Color(0.10, 0.18, 0.30, 0.85), CYAN_DIM)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
			btn.add_theme_font_override("font", font_display)
		"tab_active":
			sb_n = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 12, 6, Color(0.84, 0.68, 0.40, 1.0), Color(0.12, 0.18, 0.28, 0.9), GOLD)
			sb_h = _make_textured_or_flat_btn("btn_nav_9s.png", 34.0, 16.0, 12, 6, Color(0.96, 0.80, 0.50, 1.0), Color(0.15, 0.22, 0.34, 0.95), GOLD_BRIGHT)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", GOLD_BRIGHT)
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"pill":
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 4, Color(0.52, 0.60, 0.74, 0.94), Color(0.055, 0.086, 0.148, 0.90), BORDER_SUBTLE)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 4, accent.lerp(Color.WHITE, 0.28), Color(0.095, 0.148, 0.250, 0.96), accent)
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 4, accent, Color(0.045, 0.070, 0.125, 0.98), accent)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"pill_active":
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 4, accent.lerp(Color.WHITE, 0.18), Color(0.10, 0.24, 0.38, 0.96), accent)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 4, accent.lerp(Color.WHITE, 0.34), Color(0.13, 0.30, 0.46, 0.98), accent.lightened(0.2))
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", Color("#FFFFFF"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"ghost":
			sb_n = _make_textured_or_flat_btn("panel_inset_9s.png", 16.0, 16.0, 10, 4, Color(0.85, 0.88, 0.95, 0.85), Color(0.03, 0.05, 0.09, 0.45), BORDER_SUBTLE)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 10, 4, accent.lerp(Color.WHITE, 0.25), Color(0.09, 0.14, 0.23, 0.85), accent)
			sb_p = _make_textured_or_flat_btn("panel_inset_9s.png", 16.0, 16.0, 10, 4, accent, Color(0.05, 0.08, 0.14, 0.92), accent)
		_:
			var acc_n := accent.lerp(Color(0.55, 0.62, 0.76), 0.72)
			sb_n = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, Color(acc_n.r, acc_n.g, acc_n.b, 0.96), Color(0.067, 0.100, 0.172, 0.94), BORDER_SUBTLE)
			sb_h = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, accent.lerp(Color.WHITE, 0.25), Color(0.105, 0.160, 0.275, 0.98), accent)
			sb_p = _make_textured_or_flat_btn("btn_secondary_9s.png", 20.0, 14.0, 12, 6, accent, Color(0.045, 0.072, 0.130, 0.98), accent)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func _make_bar_box(tex_name: String, mod_col: Color, fallback_col: Color, radius: int) -> StyleBox:
	var tex := get_ui_tex(tex_name)
	if tex != null:
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.texture_margin_left = 10.0
		sbt.texture_margin_right = 10.0
		sbt.texture_margin_top = 6.0
		sbt.texture_margin_bottom = 6.0
		sbt.modulate_color = mod_col
		return sbt
	var sb := StyleBoxFlat.new()
	sb.bg_color = fallback_col
	sb.set_corner_radius_all(radius)
	return sb

static func set_progress_fill(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.02, 0.032, 0.062, 0.92), radius: int = 3) -> void:
	bar.add_theme_stylebox_override("background", _make_bar_box("bar_frame_9s.png", Color.WHITE, bg_col, radius))
	bar.add_theme_stylebox_override("fill", _make_bar_box("bar_fill_9s.png", fill_col, fill_col, radius))

static func get_portrait(key: String) -> Texture2D:
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var fname: String = str(PORTRAIT_FILES.get(key, ""))
	var candidates: Array[String] = []
	if fname != "":
		candidates.append("res://assets/concept-art/%s" % fname)
	candidates.append("res://assets/concept-art/%s.png" % key)
	for path in candidates:
		if ResourceLoader.exists(path):
			var tex := load(path)
			if tex is Texture2D:
				_portrait_cache[key] = tex
				return tex as Texture2D
	return null

static func get_unit_portrait(race_id: String, slot_or_kind: String) -> Texture2D:
	if slot_or_kind == "hero_golem" or slot_or_kind == "deity":
		var dkey := str(RaceRegistry.get_race(race_id).get("deity_model", "hero_golem"))
		var dtex := get_portrait(dkey)
		if dtex != null:
			return dtex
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
	var tex := get_portrait("map_%s" % map_id)
	if tex != null:
		return tex
	var m := RaceRegistry.get_map(map_id)
	var rid := str(m.get("race_id", "aetherian"))
	var ctex := get_structure_portrait(rid, "core")
	if ctex != null:
		return ctex
	return get_portrait("arena_hero")

static func make_portrait_frame(tex: Texture2D, sz: Vector2, border_col: Color = GOLD_DIM, radius: int = 8, use_medallion: bool = false) -> Control:
	if use_medallion:
		var holder := Control.new()
		holder.custom_minimum_size = sz
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var inner_pad := int(roundf(minf(sz.x, sz.y) * 0.16))
		var tr := TextureRect.new()
		tr.texture = tex
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = inner_pad
		tr.offset_right = -inner_pad
		tr.offset_top = inner_pad
		tr.offset_bottom = -inner_pad
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.material = make_portrait_mask_material(false)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(tr)
		var med_tex := get_ui_tex("portrait_medallion_frame.png")
		if med_tex != null:
			var bezel := TextureRect.new()
			bezel.texture = med_tex
			bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bezel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(bezel)
		return holder

	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG_RECESSED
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
	sb.bg_color = BG_RECESSED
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
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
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

static func make_divider(col: Color = GOLD_DIM) -> Control:
	var tex := get_ui_tex("divider_ornament.png")
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(0, 14)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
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

# --- 5 GL-Compatibility UI Shaders (zero instance uniform, zero hint_screen_texture) ---

static func make_menu_vignette_material(is_splash: bool) -> ShaderMaterial:
	if _vignette_shader == null:
		_vignette_shader = Shader.new()
		_vignette_shader.code = """
shader_type canvas_item;
uniform float mode_splash = 1.0;
uniform vec4 tint_base : source_color = vec4(0.018, 0.028, 0.062, 1.0);

void fragment() {
	vec2 uv = UV;
	float rad = length((uv - vec2(0.54, 0.48)) * vec2(1.05, 1.0));
	float splash_alpha = smoothstep(0.22, 0.92, rad) * 0.52 + 0.14;
	float left_rail = (1.0 - smoothstep(0.16, 0.42, uv.x)) * 0.78;
	float edge_vig = smoothstep(0.42, 1.0, rad) * 0.28;
	float menu_alpha = clamp(0.08 + left_rail + edge_vig, 0.08, 0.92);
	float a = mix(menu_alpha, splash_alpha, mode_splash);
	float pulse = sin(TIME * 0.65 + uv.x * 3.0 - uv.y * 2.0) * 0.012;
	vec3 base_col = tint_base.rgb + tint_base.rgb * 0.75 * (1.0 - rad) + vec3(pulse);
	COLOR = vec4(base_col, a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _vignette_shader
	mat.set_shader_parameter("mode_splash", 1.0 if is_splash else 0.0)
	var tb := Color(BG_DEEP_DYN.r * 0.9, BG_DEEP_DYN.g * 0.9, BG_DEEP_DYN.b * 0.95, 1.0)
	mat.set_shader_parameter("tint_base", tb)
	return mat

static func make_sheen_material(sheen_col: Color = GOLD_BRIGHT, speed: float = 0.55, interval: float = 3.2) -> ShaderMaterial:
	if _sheen_shader == null:
		_sheen_shader = Shader.new()
		_sheen_shader.code = """
shader_type canvas_item;
uniform vec4 sheen_color : source_color = vec4(0.95, 0.85, 0.55, 1.0);
uniform float sheen_speed = 0.55;
uniform float sheen_interval = 3.2;
uniform float sheen_width = 0.18;
uniform float sheen_strength = 0.42;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float diag = UV.x * 0.85 + UV.y * 0.35;
	float phase = mod(TIME * sheen_speed, sheen_interval) - 0.35;
	float band = smoothstep(sheen_width, 0.0, abs(diag - phase));
	float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.32, 0.75, luma);
	COLOR = vec4(tex.rgb + sheen_color.rgb * band * mask * sheen_strength, tex.a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _sheen_shader
	mat.set_shader_parameter("sheen_color", sheen_col)
	mat.set_shader_parameter("sheen_speed", speed)
	mat.set_shader_parameter("sheen_interval", interval)
	return mat

static func make_card_foil_material(rarity_col: Color = GOLD_BRIGHT, strength: float = 0.38) -> ShaderMaterial:
	if _foil_shader == null:
		_foil_shader = Shader.new()
		_foil_shader.code = """
shader_type canvas_item;
uniform sampler2D foil_mask : filter_linear, repeat_enable;
uniform vec4 rarity_tint : source_color = vec4(0.98, 0.82, 0.32, 1.0);
uniform float foil_strength = 0.38;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	vec3 m = texture(foil_mask, UV * 1.4).rgb;
	float angle = UV.x * 2.1 + UV.y * 1.5 + TIME * 0.42;
	vec3 prism = 0.5 + 0.5 * cos(6.28318 * (angle + vec3(0.0, 0.33, 0.67)));
	vec3 foil = mix(prism, rarity_tint.rgb, 0.55);
	float luma = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.26, 0.72, luma) * (0.45 + 0.55 * m.g);
	float sweep = smoothstep(0.20, 0.0, abs(fract(angle * 0.25) - 0.5));
	COLOR = vec4(base.rgb + foil * mask * foil_strength * (0.5 + 0.8 * sweep), base.a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _foil_shader
	mat.set_shader_parameter("foil_mask", get_ui_tex("ui_rune_foil_mask.png"))
	mat.set_shader_parameter("rarity_tint", rarity_col)
	mat.set_shader_parameter("foil_strength", strength)
	return mat

static func make_portrait_mask_material(is_circle: bool = false) -> ShaderMaterial:
	if _portrait_mask_shader == null:
		_portrait_mask_shader = Shader.new()
		_portrait_mask_shader.code = """
shader_type canvas_item;
uniform float oct_blend = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	vec2 p = abs(UV * 2.0 - 1.0);
	float d_circ = length(p);
	float d_oct = max(max(p.x, p.y), (p.x + p.y) * 0.7071);
	float d = mix(d_circ, d_oct, oct_blend);
	float mask = 1.0 - smoothstep(0.94, 0.995, d);
	float inner_ao = smoothstep(0.66, 0.98, d) * 0.28;
	COLOR = vec4(tex.rgb * (1.0 - inner_ao), tex.a * mask);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _portrait_mask_shader
	mat.set_shader_parameter("oct_blend", 0.0 if is_circle else 1.0)
	return mat

static func make_panel_grain_material() -> ShaderMaterial:
	if _grain_shader == null:
		_grain_shader = Shader.new()
		_grain_shader.code = """
shader_type canvas_item;
uniform float grain_strength = 0.025;

float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 col = texture(TEXTURE, UV) * COLOR;
	float g = (h12(floor(UV * 512.0)) - 0.5) * grain_strength;
	col.rgb += vec3(g);
	COLOR = col;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _grain_shader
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
		var pulse := 0.85 + 0.15 * sin(_t * 2.2)
		draw_arc(c, r, 0.0, TAU, 36, Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.45), 1.6)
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

	func _init(sz := Vector2(64, 64), p_cat := "Offense", p_vis := "", p_acc := UiTheme.CYAN) -> void:
		custom_minimum_size = sz
		cat = p_cat
		visual_tag = p_vis
		accent = p_acc
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(accent.r * 0.14, accent.g * 0.14, accent.b * 0.18, 0.85))
		draw_arc(c, r, 0.0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.72), 1.8)
		draw_arc(c, r * 0.72, 0.0, TAU, 24, Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.36), 1.0)

		var fg := accent.lightened(0.35)
		if visual_tag == "blades" or "Offense" in cat or "Shape" in cat:
			draw_line(c + Vector2(-r * 0.46, r * 0.46), c + Vector2(r * 0.48, -r * 0.48), fg, 2.8)
			draw_line(c + Vector2(-r * 0.46, -r * 0.46), c + Vector2(r * 0.48, r * 0.48), fg, 2.8)
			draw_circle(c, r * 0.15, UiTheme.GOLD_BRIGHT)
		elif visual_tag == "pauldrons" or visual_tag == "aura_bulwark" or "Defense" in cat:
			var sh := PackedVector2Array([
				c + Vector2(-r * 0.42, -r * 0.36),
				c + Vector2(r * 0.42, -r * 0.36),
				c + Vector2(r * 0.38, r * 0.14),
				c + Vector2(0, r * 0.52),
				c + Vector2(-r * 0.38, r * 0.14),
			])
			draw_colored_polygon(sh, Color(accent.r, accent.g, accent.b, 0.35))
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
			draw_colored_polygon(cr, Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.38))
			var cp := cr.duplicate()
			cp.append(cr[0])
			draw_polyline(cp, UiTheme.GOLD_BRIGHT, 2.2)
		elif visual_tag == "aura_storm" or "Proc" in cat:
			draw_polyline(PackedVector2Array([
				c + Vector2(r * 0.12, -r * 0.52),
				c + Vector2(-r * 0.22, -r * 0.02),
				c + Vector2(r * 0.08, -r * 0.02),
				c + Vector2(-r * 0.14, r * 0.52),
			]), fg, 3.0)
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
