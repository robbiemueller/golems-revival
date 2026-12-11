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
static var _gold_title_shader: Shader
static var _gold_btn_tex_cache: Dictionary = {}
static var _obsidian_panel_tex_cache: Dictionary = {}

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

# OpenType variation/feature dictionaries need integer tags: string keys such as
# "wght" are silently ignored, which left every font at its thinnest weight.
static func _tag(name: String) -> int:
	return TextServerManager.get_primary_interface().name_to_tag(name)

static func _ensure_fonts() -> void:
	if _fonts_ready:
		return
	_fonts_ready = true

	var cinzel_base := _load_font_res("res://assets/fonts/Cinzel.ttf", PackedStringArray(["Georgia", "Cinzel", "Times New Roman"]), 700)
	var inter_base := _load_font_res("res://assets/fonts/Inter.ttf", PackedStringArray(["Segoe UI", "Inter", "Trebuchet MS"]), 400)
	var mono_base := _load_font_res("res://assets/fonts/JetBrainsMono.ttf", PackedStringArray(["Consolas", "Cascadia Mono", "Courier New"]), 600)

	var body_var := FontVariation.new()
	body_var.base_font = inter_base
	body_var.variation_opentype = {_tag("wght"): 480}
	body_var.opentype_features = {_tag("tnum"): 1}
	font_body = body_var

	var semi_var := FontVariation.new()
	semi_var.base_font = inter_base
	semi_var.variation_opentype = {_tag("wght"): 620}
	semi_var.opentype_features = {_tag("tnum"): 1}
	font_semibold = semi_var

	var disp_var := FontVariation.new()
	disp_var.base_font = cinzel_base
	disp_var.variation_opentype = {_tag("wght"): 700}
	disp_var.spacing_glyph = 1
	font_display = disp_var

	var hero_var := FontVariation.new()
	hero_var.base_font = cinzel_base
	hero_var.variation_opentype = {_tag("wght"): 900}
	hero_var.spacing_glyph = 3
	font_hero = hero_var

	var mono_var := FontVariation.new()
	mono_var.base_font = mono_base
	mono_var.variation_opentype = {_tag("wght"): 600}
	mono_var.opentype_features = {_tag("tnum"): 1}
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
	var ck := "splash:%s" % race_id
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var sp := str(RaceRegistry.get_race_theme(race_id).get("splash_path", "res://assets/ui/title_hero_splash.png"))
	if ResourceLoader.exists(sp):
		var t := load(sp)
		if t is Texture2D:
			_ui_tex_cache[ck] = t
			return t as Texture2D
	var fb := get_ui_tex("title_hero_splash.png")
	if fb != null:
		_ui_tex_cache[ck] = fb
	return fb

static func get_race_crest(race_id: String) -> Texture2D:
	var ck := "crest:%s" % race_id
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var cp := str(RaceRegistry.get_race_theme(race_id).get("crest_path", "res://assets/ui/title_crest_emblem.png"))
	if ResourceLoader.exists(cp):
		var t := load(cp)
		if t is Texture2D:
			_ui_tex_cache[ck] = t
			return t as Texture2D
	var fb := get_ui_tex("title_crest_emblem.png")
	if fb != null:
		_ui_tex_cache[ck] = fb
	return fb

static func prewarm_starter_themes() -> void:
	for r_spec in RaceRegistry.RACES:
		var rid := str(r_spec["id"])
		get_race_crest(rid)
		if bool(r_spec.get("starter", false)):
			get_race_splash(rid)
	get_ui_tex("title_winged_crest.png")
	_get_gold_btn_tex("normal", GOLD_DYN)
	_get_gold_btn_tex("hover", GOLD_DYN)
	_get_gold_btn_tex("pressed", GOLD_DYN)

# Upper-center heroic bust crop (AtlasTexture) so medallions, avatars & wide banners
# frame heads/shoulders instead of cropping to knees or showing tiny full-body silhouettes.
static func get_bust_texture(tex: Texture2D, aspect: float = 1.0) -> Texture2D:
	if tex == null:
		return null
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	if w < 64.0 or h < 64.0 or h <= w * 1.05:
		return tex
	var ck := "bust:%d:%.2f" % [tex.get_instance_id(), aspect]
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var crop_w := w * (0.96 if aspect >= 1.4 else 0.78)
	var crop_h := minf(h * 0.72, crop_w / maxf(0.5, aspect))
	var x0 := (w - crop_w) * 0.5
	var y0 := h * (0.04 if aspect >= 1.4 else 0.03)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(x0, y0, crop_w, crop_h)
	_ui_tex_cache[ck] = at
	return at

static func get_avatar_texture(avatar_id: String) -> Texture2D:
	var parts := avatar_id.split(":")
	if parts.size() == 2:
		var rid := parts[0]
		var slot := parts[1]
		if slot == "deity" or slot == "awakened":
			return get_bust_texture(get_card_art(rid, "deity"), 1.0)
		return get_bust_texture(get_card_art(rid, slot), 1.0)
	return get_bust_texture(get_card_art("aetherian", "deity"), 1.0)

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

static func get_relic_icon(visual_tag: String, category: String = "") -> Texture2D:
	var key := "relic_utility"
	match visual_tag:
		"blades", "pauldrons", "crown", "titan", "aura_fire", "aura_storm", "aura_bulwark":
			key = "relic_%s" % visual_tag
		_:
			if "Offense" in category or "Shape" in category:
				key = "relic_blades"
			elif "Defense" in category:
				key = "relic_pauldrons"
			elif "Proc" in category:
				key = "relic_aura_storm"
			elif "Aura" in category:
				key = "relic_crown"
			elif "Titan" in category or "Deity" in category:
				key = "relic_titan"
	var p := "res://assets/ui/relics/%s.png" % key
	if ResourceLoader.exists(p):
		var tex := load(p)
		if tex is Texture2D:
			return tex as Texture2D
	return null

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

	var sb_n := _flat_btn(BG_CARD, BORDER_SUBTLE, 14, 7, 1, 5)
	var sb_h := _flat_btn(BG_CARD_HOVER, ACCENT_DYN, 14, 7, 1, 5)
	var sb_p := _flat_btn(BG_ELEVATED, ACCENT_BRIGHT_DYN, 14, 7, 1, 5)
	var sb_d := _flat_btn(Color(0.032, 0.044, 0.075, 0.72), Color(0.30, 0.36, 0.48, 0.45), 14, 7, 1, 5)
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
		th.set_color("font_disabled_color", cls, Color(0.66, 0.73, 0.84, 0.88))

	var pop_bg := make_panel_style(GOLD_DYN, 6, 8, 1, Color(0.030, 0.046, 0.088, 0.98))
	var pop_hov := _flat_btn(Color(0.11, 0.20, 0.34, 0.96), ACCENT_DYN, 10, 5, 1, 4)
	th.set_stylebox("panel", "PopupMenu", pop_bg)
	th.set_stylebox("hover", "PopupMenu", pop_hov)
	th.set_font("font", "PopupMenu", font_body)
	th.set_font_size("font_size", "PopupMenu", 12)
	th.set_color("font_color", "PopupMenu", TEXT_PRIMARY)
	th.set_color("font_hover_color", "PopupMenu", Color("#ffffff"))

	var le_n := _flat_btn(BG_INPUT, BORDER_SUBTLE, 12, 7, 1, 5)
	var le_f := _flat_btn(Color(0.038, 0.062, 0.115, 0.98), ACCENT_DYN, 12, 7, 1, 5)
	th.set_stylebox("normal", "LineEdit", le_n)
	th.set_stylebox("focus", "LineEdit", le_f)
	th.set_color("font_color", "LineEdit", TEXT_PRIMARY)
	th.set_color("font_placeholder_color", "LineEdit", TEXT_MUTED)
	th.set_color("caret_color", "LineEdit", CYAN_BRIGHT)

	# Sleek architectural HSlider
	var sl_track := _flat_btn(Color(0.024, 0.036, 0.068, 0.95), Color(0.32, 0.38, 0.48, 0.55), 0, 3, 1, 3)
	var sl_fill := _flat_btn(GOLD_DYN, GOLD_BRIGHT_DYN, 0, 3, 1, 3)
	th.set_stylebox("slider", "HSlider", sl_track)
	th.set_stylebox("grabber_area", "HSlider", sl_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", _flat_btn(GOLD_BRIGHT_DYN, GOLD_BRIGHT_DYN, 0, 3, 1, 3))

	# Thin dark obsidian/brass scrollbars
	var sb_track := _flat_btn(Color(0.018, 0.028, 0.052, 0.72), Color(0, 0, 0, 0), 3, 3, 0, 3)
	var sb_grab := _flat_btn(Color(0.35, 0.30, 0.20, 0.85), Color(0.75, 0.62, 0.36, 0.45), 3, 3, 1, 3)
	var sb_grab_h := _flat_btn(GOLD_DYN, GOLD_BRIGHT_DYN, 3, 3, 1, 3)
	for scls in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", scls, sb_track)
		th.set_stylebox("grabber", scls, sb_grab)
		th.set_stylebox("grabber_highlight", scls, sb_grab_h)
		th.set_stylebox("grabber_pressed", scls, sb_grab_h)

	var pb_bg := _make_bar_box("bar_frame_9s.png", Color.WHITE, Color(0.02, 0.032, 0.062, 0.92), 3)
	var pb_fill := _make_bar_box("bar_fill_9s.png", GOLD_DYN, GOLD_DYN, 2)
	th.set_stylebox("background", "ProgressBar", pb_bg)
	th.set_stylebox("fill", "ProgressBar", pb_fill)

	var hsep := StyleBoxLine.new()
	hsep.color = Color(0.78, 0.63, 0.36, 0.32)
	hsep.thickness = 1
	th.set_stylebox("separator", "HSeparator", hsep)

	var tt_bg := make_panel_style(GOLD_DYN, 6, 10, 1, Color(0.028, 0.044, 0.088, 0.98))
	th.set_stylebox("panel", "TooltipPanel", tt_bg)
	th.set_color("font_color", "TooltipLabel", TEXT_PRIMARY)
	th.set_font_size("font_size", "TooltipLabel", 12)

	_global_theme = th
	return _global_theme

static func _flat_btn(
	bg: Color,
	border: Color,
	pad_x: int = 14,
	pad_y: int = 7,
	bw: int = 1,
	radius: int = 5,
	top_bw: int = 0,
	left_bw: int = -1,
	shadow_col: Color = Color(0, 0, 0, 0)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	if top_bw > bw:
		sb.border_width_top = top_bw
	if left_bw >= 0:
		sb.border_width_left = left_bw
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow_col.a > 0.01:
		sb.shadow_size = 7
		sb.shadow_color = shadow_col
		sb.shadow_offset = Vector2(0, 2)
	return sb

static func _get_obsidian_panel_tex(accent_col: Color, top_accent: int) -> ImageTexture:
	var ck := "%s:%d" % [accent_col.to_html(false), top_accent]
	if _obsidian_panel_tex_cache.has(ck):
		return _obsidian_panel_tex_cache[ck] as ImageTexture
	var w := 96
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_top := Color(0.048, 0.072, 0.132, 0.96)
	var bg_bot := Color(0.020, 0.030, 0.062, 0.98)
	var outer_bezel := Color(0.010, 0.014, 0.028, 0.99)
	var gold_edge := Color(clampf(GOLD_DYN.r * 0.92, 0.15, 1.0), clampf(GOLD_DYN.g * 0.88, 0.15, 1.0), clampf(GOLD_DYN.b * 0.82, 0.10, 1.0), 0.92)
	var hi_edge := gold_edge.lerp(accent_col, 0.25 if top_accent >= 2 else 0.40)
	var inner_shadow := Color(0.014, 0.020, 0.044, 0.95)
	for y in range(h):
		var ty := float(y) / float(h - 1)
		var base_c := bg_top.lerp(bg_bot, ty)
		for x in range(w):
			var c := base_c
			var edge_d := mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var corner_d := maxi(absi(x - (0 if x < w / 2 else w - 1)), absi(y - (0 if y < h / 2 else h - 1)))
			if edge_d == 0:
				c = outer_bezel
			elif edge_d == 1:
				c = hi_edge if y < 3 else gold_edge.darkened(0.28)
			elif edge_d == 2:
				c = inner_shadow
			elif edge_d == 4 and top_accent >= 2:
				c = Color(gold_edge.r, gold_edge.g, gold_edge.b, 0.36)
			if corner_d <= 6 and edge_d <= 4:
				c = hi_edge.lightened(0.22) if (corner_d == 3 or corner_d == 4) else outer_bezel
			img.set_pixel(x, y, c)
	var itex := ImageTexture.create_from_image(img)
	_obsidian_panel_tex_cache[ck] = itex
	return itex

static func make_panel_style(
	accent: Color = GOLD_DIM,
	radius: int = 6,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> StyleBox:
	var eff_bg := bg
	if bg == BG_PANEL:
		eff_bg = BG_PANEL_DYN
	elif bg == BG_RECESSED:
		eff_bg = BG_RECESSED_DYN
	if top_accent >= 2 and pad >= 14 and _kit_tex("frame_ornate_sm_9s.png") != null:
		return make_ornate_style("md" if pad >= 22 else "sm", maxi(pad, 20))
	if top_accent >= 2 and pad >= 12:
		var tex9 := get_ui_tex("panel_primary_9s.png")
		if tex9 != null:
			var eff_pad := maxi(pad, 20)
			var sbt := StyleBoxTexture.new()
			sbt.texture = tex9
			sbt.texture_margin_left = 24
			sbt.texture_margin_right = 24
			sbt.texture_margin_top = 24
			sbt.texture_margin_bottom = 24
			sbt.content_margin_left = eff_pad
			sbt.content_margin_right = eff_pad
			sbt.content_margin_top = eff_pad
			sbt.content_margin_bottom = eff_pad
			sbt.modulate_color = Color(0.95, 0.96, 1.0, clampf(eff_bg.a + 0.04, 0.88, 0.98))
			return sbt
	if (top_accent >= 1 or radius >= 8) and accent.a > 0.05:
		var otex := _get_obsidian_panel_tex(accent, maxi(1, top_accent))
		var osb := StyleBoxTexture.new()
		osb.texture = otex
		osb.texture_margin_left = 10
		osb.texture_margin_right = 10
		osb.texture_margin_top = 10
		osb.texture_margin_bottom = 10
		osb.content_margin_left = pad
		osb.content_margin_right = pad
		osb.content_margin_top = pad
		osb.content_margin_bottom = pad
		osb.modulate_color = Color(1.0, 1.0, 1.0, clampf(eff_bg.a + 0.04, 0.88, 0.99))
		return osb
	var sb := StyleBoxFlat.new()
	sb.bg_color = eff_bg
	sb.border_color = accent
	sb.set_border_width_all(1)
	if top_accent > 0:
		sb.border_width_top = top_accent
	sb.set_corner_radius_all(clampi(radius, 3, 5))
	sb.set_content_margin_all(pad)
	sb.shadow_size = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.56)
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func apply_panel(
	panel: PanelContainer,
	accent: Color = GOLD_DIM,
	radius: int = 6,
	pad: int = 12,
	top_accent: int = 0,
	bg: Color = BG_PANEL
) -> void:
	panel.add_theme_stylebox_override("panel", make_panel_style(accent, radius, pad, top_accent, bg))

static func _get_gold_btn_tex(state: String, base_gold: Color) -> ImageTexture:
	var ck := "%s:%s" % [state, base_gold.to_html(false)]
	if _gold_btn_tex_cache.has(ck):
		return _gold_btn_tex_cache[ck] as ImageTexture
	var w := 256
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var mult := 1.18 if state == "hover" else (0.80 if state == "pressed" else 1.0)
	var g_top := Color(clampf(base_gold.r * 0.86 * mult, 0.0, 1.0), clampf(base_gold.g * 0.72 * mult, 0.0, 1.0), clampf(base_gold.b * 0.44 * mult, 0.0, 1.0), 1.0)
	var g_mid := Color(clampf(base_gold.r * 0.62 * mult, 0.0, 1.0), clampf(base_gold.g * 0.48 * mult, 0.0, 1.0), clampf(base_gold.b * 0.24 * mult, 0.0, 1.0), 1.0)
	var g_bot := Color(clampf(base_gold.r * 0.36 * mult, 0.0, 1.0), clampf(base_gold.g * 0.27 * mult, 0.0, 1.0), clampf(base_gold.b * 0.14 * mult, 0.0, 1.0), 1.0)
	var rim_top := Color(0.98, 0.86, 0.52, 1.0) if state != "pressed" else g_top
	var rim_bot := Color(0.10, 0.06, 0.02, 1.0)
	var inner_groove := Color(0.16, 0.10, 0.03, 0.90)

	for y in range(h):
		var ty := float(y) / float(h - 1)
		var base_c := g_top.lerp(g_mid, ty * 1.45) if ty < 0.55 else g_mid.lerp(g_bot, (ty - 0.55) / 0.45)
		var brush := sin(float(y) * 1.9) * 0.018 + sin(float(y) * 4.3) * 0.010
		for x in range(w):
			var tx := float(x) / float(w - 1)
			var center_glow := (1.0 - absf(tx - 0.5) * 1.65)
			var col := Color(
				clampf(base_c.r + brush + maxf(0.0, center_glow) * 0.08, 0.0, 1.0),
				clampf(base_c.g + brush + maxf(0.0, center_glow) * 0.06, 0.0, 1.0),
				clampf(base_c.b + brush + maxf(0.0, center_glow) * 0.02, 0.0, 1.0),
				0.98
			)
			# Crisp outer frame + inner brushed brass hairline groove
			if y == 0 or y == h - 1 or x == 0 or x == w - 1:
				col = rim_bot
			elif y == 1 or x == 1 or x == w - 2:
				col = rim_top if y <= 2 else g_top.darkened(0.18)
			elif y == h - 2:
				col = g_bot.darkened(0.32)
			elif (y == 4 or y == h - 5 or x == 4 or x == w - 5) and x >= 4 and x <= w - 5 and y >= 4 and y <= h - 5:
				col = inner_groove
			elif y == 5 and x >= 5 and x <= w - 6:
				col = rim_top.darkened(0.15)
			img.set_pixel(x, y, col)
	var itex := ImageTexture.create_from_image(img)
	_gold_btn_tex_cache[ck] = itex
	return itex

static func _make_gold_btn_style(state: String, base_gold: Color) -> StyleBoxTexture:
	var sbt := StyleBoxTexture.new()
	sbt.texture = _get_gold_btn_tex(state, base_gold)
	sbt.texture_margin_left = 12
	sbt.texture_margin_right = 12
	sbt.texture_margin_top = 10
	sbt.texture_margin_bottom = 10
	sbt.content_margin_left = 22
	sbt.content_margin_right = 22
	sbt.content_margin_top = 10
	sbt.content_margin_bottom = 10
	return sbt

static func apply_button(btn: Button, variant: String = "default", accent: Color = CYAN) -> void:
	_ensure_fonts()
	var sb_n: StyleBox
	var sb_h: StyleBox
	var sb_p: StyleBox
	var sb_d := _flat_btn(Color(0.032, 0.044, 0.075, 0.72), Color(0.32, 0.38, 0.50, 0.45), 14, 7, 1, 5)
	btn.add_theme_color_override("font_disabled_color", Color(0.68, 0.75, 0.86, 0.88))

	match variant:
		"gold":
			var plaque_tex := get_ui_tex("btn_gold_plaque_9s.png")
			if plaque_tex != null:
				var make_plaque := func(mod_col: Color) -> StyleBoxTexture:
					var st := StyleBoxTexture.new()
					st.texture = plaque_tex
					st.texture_margin_left = 24
					st.texture_margin_right = 24
					st.texture_margin_top = 16
					st.texture_margin_bottom = 16
					st.content_margin_left = 22
					st.content_margin_right = 22
					st.content_margin_top = 10
					st.content_margin_bottom = 10
					st.modulate_color = mod_col
					return st
				sb_n = make_plaque.call(Color(1.0, 0.98, 0.94, 1.0))
				sb_h = make_plaque.call(Color(1.12, 1.08, 1.00, 1.0))
				sb_p = make_plaque.call(Color(0.84, 0.78, 0.70, 1.0))
			else:
				sb_n = _make_gold_btn_style("normal", GOLD_DYN)
				sb_h = _make_gold_btn_style("hover", GOLD_DYN)
				sb_p = _make_gold_btn_style("pressed", GOLD_DYN)
			sb_d = _flat_btn(Color(0.06, 0.065, 0.085, 0.82), Color(0.45, 0.38, 0.24, 0.50), 20, 9, 1, 4)
			btn.add_theme_color_override("font_color", Color("#140B02"))
			btn.add_theme_color_override("font_hover_color", Color("#080400"))
			btn.add_theme_color_override("font_pressed_color", Color("#2C1A05"))
			btn.add_theme_constant_override("outline_size", 0)
			btn.add_theme_font_override("font", font_display)
		"nav_frameless":
			sb_n = _flat_btn(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 14, 7, 0, 3)
			sb_h = _flat_btn(Color(0.82, 0.65, 0.24, 0.14), Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.35), 14, 7, 1, 3)
			sb_p = _flat_btn(Color(0.85, 0.68, 0.28, 0.22), GOLD_BRIGHT_DYN, 14, 7, 1, 3)
			btn.add_theme_color_override("font_color", Color("#D8CCB2"))
			btn.add_theme_color_override("font_hover_color", Color("#FFF3C8"))
			btn.add_theme_font_override("font", font_display)
		"nav_frameless_active":
			sb_n = _flat_btn(Color(0.75, 0.56, 0.20, 0.18), Color(0, 0, 0, 0), 14, 7, 0, 3, 0, -1, Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.20))
			sb_h = _flat_btn(Color(0.86, 0.66, 0.25, 0.24), Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.45), 14, 7, 1, 3)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", Color("#FFEFA8"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"icon":
			sb_n = _flat_btn(Color(0.028, 0.044, 0.082, 0.76), BORDER_SUBTLE, 5, 4, 1, 5)
			sb_h = _flat_btn(Color(0.075, 0.120, 0.205, 0.94), accent, 5, 4, 1, 5)
			sb_p = _flat_btn(Color(0.045, 0.075, 0.135, 0.98), accent, 5, 4, 1, 5)
			btn.add_theme_color_override("font_color", TEXT_PRIMARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
		"cyan":
			sb_n = _flat_btn(Color(0.055, 0.145, 0.240, 0.96), ACCENT_DYN, 16, 8, 1, 5, 2)
			sb_h = _flat_btn(Color(0.085, 0.215, 0.345, 0.98), ACCENT_BRIGHT_DYN, 16, 8, 1, 5, 2, -1, Color(ACCENT_DYN.r, ACCENT_DYN.g, ACCENT_DYN.b, 0.24))
			sb_p = _flat_btn(Color(0.040, 0.110, 0.185, 0.99), ACCENT_BRIGHT_DYN, 16, 8, 1, 5)
			btn.add_theme_color_override("font_color", Color("#E0F2FE"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"nav":
			sb_n = _flat_btn(Color(0.032, 0.048, 0.088, 0.72), Color(0.32, 0.36, 0.46, 0.30), 18, 10, 1, 4, 0, 2)
			sb_h = _flat_btn(Color(0.070, 0.105, 0.185, 0.92), Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.65), 18, 10, 1, 4, 0, 3)
			sb_p = _flat_btn(Color(0.095, 0.145, 0.245, 0.98), GOLD_BRIGHT_DYN, 18, 10, 1, 4, 0, 3)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT_DYN)
			btn.add_theme_font_override("font", font_display)
		"nav_active":
			sb_n = _flat_btn(Color(0.095, 0.135, 0.220, 0.96), GOLD_DYN, 18, 10, 1, 4, 0, 4, Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.18))
			sb_h = _flat_btn(Color(0.125, 0.175, 0.280, 0.99), GOLD_BRIGHT_DYN, 18, 10, 1, 4, 0, 4)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", Color("#FFFBEB"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"danger":
			sb_n = _flat_btn(Color(0.18, 0.045, 0.075, 0.94), Color(CRIMSON.r, CRIMSON.g, CRIMSON.b, 0.72), 14, 7, 1, 5)
			sb_h = _flat_btn(Color(0.28, 0.070, 0.115, 0.98), Color("#FB7185"), 14, 7, 1, 5)
			sb_p = _flat_btn(Color(0.14, 0.035, 0.060, 0.99), CRIMSON, 14, 7, 1, 5)
			btn.add_theme_color_override("font_color", Color("#FFE4E6"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"card":
			sb_n = _flat_btn(Color(0.032, 0.050, 0.095, 0.92), Color(GOLD_DYN.r, GOLD_DYN.g, GOLD_DYN.b, 0.45), 10, 8, 1, 5, 2, -1, Color(0.0, 0.0, 0.0, 0.45))
			sb_h = _flat_btn(Color(0.058, 0.092, 0.168, 0.96), accent.lightened(0.15), 10, 8, 1, 5, 2, -1, Color(accent.r, accent.g, accent.b, 0.25))
			sb_p = _flat_btn(BG_ELEVATED, accent.lightened(0.25), 10, 8, 2, 5)
		"card_active":
			sb_n = _flat_btn(Color(0.055, 0.110, 0.195, 0.96), accent.lightened(0.15), 10, 8, 2, 5, 3, -1, Color(accent.r, accent.g, accent.b, 0.42))
			sb_h = _flat_btn(Color(0.072, 0.135, 0.232, 0.98), accent.lightened(0.28), 10, 8, 2, 5, 3, -1, Color(accent.r, accent.g, accent.b, 0.52))
			sb_p = _flat_btn(BG_ELEVATED, accent.lightened(0.32), 10, 8, 2, 5)
		"tab":
			sb_n = _flat_btn(Color(0.03, 0.045, 0.085, 0.55), Color(0, 0, 0, 0), 14, 7, 0, 4)
			sb_h = _flat_btn(Color(0.07, 0.11, 0.19, 0.85), BORDER_SUBTLE, 14, 7, 1, 4)
			sb_p = _flat_btn(Color(0.09, 0.15, 0.25, 0.95), accent, 14, 7, 1, 4)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
			btn.add_theme_font_override("font", font_display)
		"tab_active":
			sb_n = _flat_btn(Color(0.11, 0.16, 0.26, 0.96), GOLD_DYN, 14, 7, 1, 4, 2)
			sb_h = _flat_btn(Color(0.14, 0.20, 0.32, 0.98), GOLD_BRIGHT_DYN, 14, 7, 1, 4, 2)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", GOLD_BRIGHT)
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			btn.add_theme_font_override("font", font_display)
		"pill":
			sb_n = _flat_btn(Color(0.042, 0.065, 0.118, 0.90), BORDER_SUBTLE, 12, 5, 1, 5)
			sb_h = _flat_btn(Color(0.078, 0.125, 0.215, 0.96), accent, 12, 5, 1, 5)
			sb_p = _flat_btn(Color(0.038, 0.060, 0.105, 0.98), accent, 12, 5, 1, 5)
			btn.add_theme_color_override("font_color", TEXT_SECONDARY)
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"pill_active":
			sb_n = _flat_btn(Color(0.09, 0.20, 0.32, 0.96), accent, 12, 5, 1, 5, 2)
			sb_h = _flat_btn(Color(0.12, 0.25, 0.39, 0.98), accent.lightened(0.2), 12, 5, 1, 5, 2)
			sb_p = sb_n.duplicate()
			btn.add_theme_color_override("font_color", Color("#FFFFFF"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
		"ghost":
			sb_n = _flat_btn(Color(0.028, 0.044, 0.082, 0.72), BORDER_SUBTLE, 10, 5, 1, 4)
			sb_h = _flat_btn(Color(0.075, 0.120, 0.205, 0.90), accent, 10, 5, 1, 4)
			sb_p = _flat_btn(Color(0.045, 0.075, 0.135, 0.96), accent, 10, 5, 1, 4)
			btn.add_theme_color_override("font_color", TEXT_PRIMARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)
		_:
			sb_n = _flat_btn(Color(0.055, 0.086, 0.155, 0.94), BORDER_SUBTLE, 14, 7, 1, 5)
			sb_h = _flat_btn(Color(0.095, 0.148, 0.255, 0.98), accent, 14, 7, 1, 5)
			sb_p = _flat_btn(Color(0.042, 0.068, 0.125, 0.98), accent, 14, 7, 1, 5)
			btn.add_theme_color_override("font_color", TEXT_PRIMARY)
			btn.add_theme_color_override("font_hover_color", GOLD_BRIGHT)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func _make_bar_box(_tex_name: String, _mod_col: Color, fallback_col: Color, radius: int) -> StyleBox:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fallback_col
	sb.set_corner_radius_all(radius)
	return sb

static func set_progress_fill(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.02, 0.032, 0.062, 0.92), radius: int = 3) -> void:
	bar.add_theme_stylebox_override("background", _make_bar_box("", Color.WHITE, bg_col, radius))
	bar.add_theme_stylebox_override("fill", _make_bar_box("", fill_col, fill_col, radius))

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

# ---------------------------------------------------------------------------
# Ornate frame kit (sculpted bronze frame + sapphire gems, cut from the
# approved concept frame). Sizes: "lg" (1.0), "md" (0.6), "sm" (0.4), "xs" (0.26).
# ---------------------------------------------------------------------------
const ORNATE_SCALE := {"lg": 1.0, "md": 0.6, "sm": 0.4, "xs": 0.26}

static func _kit_tex(name: String) -> Texture2D:
	var ck := "kit:%s" % name
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var p := "res://assets/ui/kit/%s" % name
	if not ResourceLoader.exists(p):
		return null
	var t := load(p) as Texture2D
	_ui_tex_cache[ck] = t
	return t

static func make_ornate_style(size_key: String = "md", pad: int = -1, tint: Color = Color.WHITE) -> StyleBox:
	var s: float = float(ORNATE_SCALE.get(size_key, 0.6))
	var fname := "frame_ornate_9s.png" if size_key == "lg" else "frame_ornate_%s_9s.png" % size_key
	var tex := _kit_tex(fname)
	if tex == null:
		return _flat_btn(BG_PANEL, GOLD_DIM, maxi(pad, 12), maxi(pad, 12), 1, 6)
	var sbt := StyleBoxTexture.new()
	sbt.texture = tex
	var m := roundf(92.0 * s)
	sbt.texture_margin_left = m
	sbt.texture_margin_right = m
	sbt.texture_margin_top = m
	sbt.texture_margin_bottom = m
	var cm := float(pad) if pad >= 0 else roundf(40.0 * s) + 4.0
	sbt.content_margin_left = cm
	sbt.content_margin_right = cm
	sbt.content_margin_top = cm
	sbt.content_margin_bottom = cm
	sbt.modulate_color = tint
	return sbt

# Draws the sapphire keystone gems centred on the top (and bottom) edge of ctrl.
static func attach_gems(ctrl: Control, size_key: String = "md", bottom: bool = true) -> void:
	var suffix := "" if size_key == "lg" else "_%s" % size_key
	var gt := _kit_tex("gem_top%s.png" % suffix)
	var gb := _kit_tex("gem_bottom%s.png" % suffix) if bottom else null
	if gt == null:
		return
	ctrl.draw.connect(func():
		var sz := ctrl.size
		ctrl.draw_texture(gt, Vector2(roundf((sz.x - gt.get_width()) * 0.5), 0.0))
		if gb != null:
			ctrl.draw_texture(gb, Vector2(roundf((sz.x - gb.get_width()) * 0.5), sz.y - gb.get_height()))
	)

static func make_ornate_panel(size_key: String = "md", gems: bool = true, pad: int = -1) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", make_ornate_style(size_key, pad))
	if gems:
		attach_gems(p, size_key)
	return p

static func get_card_art(race_id: String, slot_or_kind: String) -> Texture2D:
	var mkey := ""
	if slot_or_kind == "hero_golem" or slot_or_kind == "deity":
		mkey = str(RaceRegistry.get_race(race_id).get("deity_model", "hero_golem"))
	else:
		mkey = str(RaceRegistry.get_unit_spec(race_id, slot_or_kind).get("model", slot_or_kind))
	var ck := "card:%s" % mkey
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var file_key := str(PORTRAIT_FILES.get(mkey, mkey + ".png")).get_basename()
	var p := "res://assets/ui/cards/card_%s.jpg" % file_key
	var t: Texture2D = null
	if ResourceLoader.exists(p):
		t = load(p) as Texture2D
	if t == null:
		t = get_unit_portrait(race_id, slot_or_kind)
	_ui_tex_cache[ck] = t
	return t

static func get_painted_icon(name: String) -> Texture2D:
	var ck := "picon:%s" % name
	if _ui_tex_cache.has(ck):
		return _ui_tex_cache[ck] as Texture2D
	var p := "res://assets/ui/icons/painted/%s.png" % name
	var t: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_ui_tex_cache[ck] = t
	return t

# Framed painted illustration (card art / icon). Returns a Control whose min
# size is sz; all children ignore the mouse.
static func make_art_frame(tex: Texture2D, sz: Vector2, selected: bool = false, accent: Color = CYAN, size_key: String = "xs") -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s: float = float(ORNATE_SCALE.get(size_key, 0.26))
	var inset := roundf(8.0 * s / 0.26)
	var art := TextureRect.new()
	art.texture = tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.offset_left = inset
	art.offset_top = inset
	art.offset_right = -inset
	art.offset_bottom = -inset
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.name = "Art"
	holder.add_child(art)
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs: StyleBox
	if minf(sz.x, sz.y) < 96.0:
		# Small icons: a crisp bevelled bronze rim (ornate corners would bury the art).
		art.offset_left = 3
		art.offset_top = 3
		art.offset_right = -3
		art.offset_bottom = -3
		var rim := StyleBoxFlat.new()
		rim.draw_center = false
		rim.border_color = Color("#B8935A")
		rim.set_border_width_all(2)
		rim.set_corner_radius_all(3)
		rim.shadow_color = Color(0, 0, 0, 0.6)
		rim.shadow_size = 4
		fs = rim
	else:
		var rim_name := "frame_ornate_rim_9s.png" if size_key == "lg" else "frame_ornate_%s_rim_9s.png" % size_key
		var rim_tex := _kit_tex(rim_name)
		if rim_tex != null:
			var rs := StyleBoxTexture.new()
			rs.texture = rim_tex
			var rm := roundf(92.0 * s)
			rs.texture_margin_left = rm
			rs.texture_margin_right = rm
			rs.texture_margin_top = rm
			rs.texture_margin_bottom = rm
			rs.draw_center = false
			fs = rs
			var band := roundf(20.0 * s)
			art.offset_left = band
			art.offset_top = band
			art.offset_right = -band
			art.offset_bottom = -band
		else:
			fs = make_ornate_style(size_key, 0)
			if fs is StyleBoxTexture:
				(fs as StyleBoxTexture).draw_center = false
	frame.add_theme_stylebox_override("panel", fs)
	frame.name = "Frame"
	holder.add_child(frame)
	if selected:
		holder.add_child(make_select_glow(accent))
	return holder

static func make_select_glow(accent: Color) -> Panel:
	var glow := Panel.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gsb := StyleBoxFlat.new()
	gsb.draw_center = false
	gsb.border_color = accent.lightened(0.28)
	gsb.set_border_width_all(2)
	gsb.set_corner_radius_all(4)
	gsb.shadow_color = Color(accent.r, accent.g, accent.b, 0.55)
	gsb.shadow_size = 10
	glow.add_theme_stylebox_override("panel", gsb)
	glow.name = "SelectGlow"
	return glow

# Bottom-of-art caption gradient so overlaid text stays legible.
static func make_caption_shade(height_frac: float = 0.42) -> TextureRect:
	var tr := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.0, 0.0))
	g.set_color(1, Color(0.01, 0.015, 0.03, 0.94))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 8
	gt.height = 64
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.anchor_left = 0.0
	tr.anchor_right = 1.0
	tr.anchor_top = 1.0 - height_frac
	tr.anchor_bottom = 1.0
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr

static func make_label(txt: String, font: Font, size: int, col: Color, outline: int = 0) -> Label:
	_ensure_fonts()
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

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

static func make_gold_title_material() -> ShaderMaterial:
	if _gold_title_shader == null:
		_gold_title_shader = Shader.new()
		_gold_title_shader.code = """
shader_type canvas_item;
uniform vec4 top_col : source_color = vec4(0.99, 0.94, 0.74, 1.0);
uniform vec4 mid_col : source_color = vec4(0.84, 0.68, 0.35, 1.0);
uniform vec4 bot_col : source_color = vec4(0.55, 0.38, 0.14, 1.0);

void fragment() {
	vec4 px = texture(TEXTURE, UV) * COLOR;
	float lum = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	float g_mask = smoothstep(0.28, 0.65, lum);
	float y_t = clamp(fract(SCREEN_UV.y * 5.2), 0.0, 1.0);
	vec3 grad = mix(top_col.rgb, mid_col.rgb, smoothstep(0.0, 0.52, y_t));
	grad = mix(grad, bot_col.rgb, smoothstep(0.48, 1.0, y_t));
	vec3 final_rgb = mix(COLOR.rgb, grad, g_mask);
	COLOR = vec4(final_rgb, px.a);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _gold_title_shader
	return mat

static func make_living_sanctuary_fx_material(accent_col: Color = CYAN_BRIGHT) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 tint_col : source_color = vec4(0.32, 0.84, 1.0, 1.0);
uniform vec4 gold_col : source_color = vec4(0.95, 0.78, 0.36, 1.0);
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void fragment() {
	vec2 uv = UV;
	// Subtle diagonal sanctuary sunbeams shimmering across upper-right character zone
	float beam1 = sin((uv.x * 3.8 + uv.y * 2.1) + TIME * 0.22) * 0.5 + 0.5;
	float beam2 = sin((uv.x * 6.5 + uv.y * 3.2) - TIME * 0.16) * 0.5 + 0.5;
	float beam_mask = smoothstep(0.32, 0.88, uv.x) * (1.0 - smoothstep(0.45, 0.98, uv.y));
	float ray = pow(beam1 * 0.6 + beam2 * 0.4, 2.2) * beam_mask * 0.085;
	// Gently drifting runic embers & astral motes
	float mote = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i + 1);
		vec2 grid_uv = uv * (6.0 + fi * 4.5) + vec2(TIME * (0.04 * fi), -TIME * (0.07 * fi));
		vec2 gid = floor(grid_uv);
		vec2 guv = fract(grid_uv) - 0.5;
		float rnd = hash21(gid + fi * 17.3);
		vec2 off = vec2(sin(TIME * 0.8 + rnd * 6.28), cos(TIME * 0.6 + rnd * 6.28)) * 0.24;
		float d = length(guv - off);
		float glow = smoothstep(0.16, 0.01, d) * step(0.68, rnd);
		mote += glow * (0.28 + 0.20 * sin(TIME * 2.2 + rnd * 12.0));
	}
	vec3 col = mix(gold_col.rgb, tint_col.rgb, 0.45) * (ray + mote * 0.55);
	float alpha = clamp(ray + mote * 0.42, 0.0, 0.45);
	COLOR = vec4(col, alpha);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint_col", accent_col)
	mat.set_shader_parameter("gold_col", GOLD_BRIGHT_DYN)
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
