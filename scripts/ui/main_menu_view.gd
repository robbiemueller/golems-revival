class_name MainMenuView
extends Control

signal start_match_requested(config: Dictionary)
signal preview_map_requested(map_id: String, race_id: String)
signal watch_replay_requested
signal mute_toggled
signal settings_requested

var profile: PlayerProfile
var net_session: NetSession
var steam_platform: SteamPlatform
var leaderboard: LeaderboardService
var sound: SoundManager

var active_tab: String = "play" # play, lobby, ladder, codex, armory
var show_splash: bool = true

var _codex_selected_race: String = "aetherian"
var _codex_filter: String = "all" # all, unlocked, locked
var _armory_sub: String = "avatars" # avatars, titles, vessels
var _armory_race_filter: String = "all"
var _lobby_queue: String = "casual" # casual, ranked, custom
var _lobby_private: bool = true
var _join_ip_txt: String = "127.0.0.1"
var _join_port_txt: String = "24777"

var _sel_mode_idx: int = 0
var _sel_diff_idx: int = 1
var _sel_pace_idx: int = 0
var _sel_sd_id: int = 1800
var _is_muted: bool = false
var _rules_drawer_open: bool = false

var _splash_root: Control
var _splash_prompt: Button
var _shell_root: Control
var _hub_backdrop_art: TextureRect
var _splash_pulse_t: float = 0.0
var _last_splash_tex: Texture2D
var _splash_slide_dir: int = 0
var _pending_preview_sync: bool = false
var _animate_next_tab: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.get_global_theme()

func setup(
	p_profile: PlayerProfile,
	p_net: NetSession,
	p_steam: SteamPlatform,
	p_ladder: LeaderboardService,
	p_sound: SoundManager
) -> void:
	profile = p_profile
	net_session = p_net
	steam_platform = p_steam
	leaderboard = p_ladder
	sound = p_sound

func set_mute_state(is_muted: bool) -> void:
	_is_muted = is_muted
	if visible and not show_splash:
		refresh()

func is_splash_visible() -> bool:
	return visible and show_splash

func open_menu(with_splash: bool = false) -> void:
	show_splash = with_splash
	visible = true
	refresh()

func dismiss_splash() -> void:
	if not show_splash:
		return
	show_splash = false
	_animate_next_tab = false
	_last_splash_tex = null
	if sound != null:
		sound.play_title_enter()
	_pending_preview_sync = false
	refresh()
	if _shell_root != null:
		UiTheme.animate_fade_scale_in(_shell_root, 0.24)

func return_to_splash() -> void:
	if show_splash:
		return
	_last_splash_tex = null
	show_splash = true
	_play_click()
	refresh()
	if _splash_root != null:
		UiTheme.animate_fade_scale_in(_splash_root, 0.24)

func _switch_theme_race(rid: String, dir: int = 1) -> void:
	if profile == null or rid == "":
		return
	_last_splash_tex = UiTheme.get_race_splash(profile.selected_ui_theme)
	_splash_slide_dir = dir
	profile.selected_ui_theme = rid
	if profile.is_race_unlocked(rid):
		profile.selected_race = rid
	var r_spec := RaceRegistry.get_race(rid)
	var rmap := str(r_spec.get("map_id", profile.selected_map))
	profile.selected_map = rmap
	profile.save_profile(steam_platform)
	_pending_preview_sync = false
	preview_map_requested.emit(rmap, rid)
	refresh()

func _process(delta: float) -> void:
	_splash_pulse_t += delta
	if visible and show_splash and _splash_prompt != null and is_instance_valid(_splash_prompt):
		var p := 0.92 + 0.08 * sin(_splash_pulse_t * 2.8)
		_splash_prompt.modulate = Color(1.0, 1.0, 1.0, p)
	elif visible and not show_splash and _hub_backdrop_art != null and is_instance_valid(_hub_backdrop_art):
		var breath := 1.028 + 0.012 * sin(_splash_pulse_t * 0.45)
		_hub_backdrop_art.pivot_offset = _hub_backdrop_art.size * 0.5
		_hub_backdrop_art.scale = Vector2(breath, breath)

func _input(event: InputEvent) -> void:
	if not visible or not show_splash:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		dismiss_splash()

func refresh() -> void:
	for ch in get_children():
		ch.queue_free()
	_splash_root = null
	_splash_prompt = null
	_shell_root = null
	_hub_backdrop_art = null
	if profile == null:
		profile = PlayerProfile.new()
	if not profile.is_race_unlocked(profile.selected_ui_theme):
		profile.selected_ui_theme = "aetherian"
	UiTheme.apply_race_theme(profile.selected_ui_theme)
	theme = UiTheme.get_global_theme()

	if show_splash:
		_build_splash_screen()
	else:
		_build_client_shell()

func _play_click() -> void:
	if sound != null:
		sound.play_ui_click()

func _build_crest_node(sz: Vector2, rid: String = "") -> Control:
	var target_r := rid if rid != "" else UiTheme.active_theme_race
	var crest_tex := UiTheme.get_race_crest(target_r)
	if crest_tex != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = crest_tex
		tr.custom_minimum_size = sz
		tr.material = UiTheme.make_sheen_material(UiTheme.ACCENT_BRIGHT_DYN, 0.42, 4.0)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	return UiTheme.MonolithEmblem.new(sz, UiTheme.ACCENT_DYN)

func _build_theme_switcher_bar(compact: bool = false) -> PanelContainer:
	var bar := PanelContainer.new()
	UiTheme.apply_panel(bar, UiTheme.GOLD_DIM, 8, 5 if compact else 8, 0, Color(UiTheme.BG_RECESSED_DYN.r, UiTheme.BG_RECESSED_DYN.g, UiTheme.BG_RECESSED_DYN.b, 0.90))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4 if compact else 5)
	bar.add_child(h)

	if not compact:
		var prev_b := Button.new()
		prev_b.text = "‹"
		prev_b.tooltip_text = "Previous Unlocked Race Skin"
		prev_b.custom_minimum_size = Vector2(26, 30)
		prev_b.add_theme_font_size_override("font_size", 15)
		UiTheme.apply_button(prev_b, "icon", UiTheme.GOLD_DYN)
		prev_b.pressed.connect(func(): _cycle_unlocked_theme(-1))
		h.add_child(prev_b)
	else:
		var lbl := Label.new()
		lbl.text = "SKIN"
		lbl.add_theme_font_override("font", UiTheme.font_display)
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN)
		h.add_child(lbl)

	var cur_idx := 0
	for ri in range(RaceRegistry.RACES.size()):
		if str(RaceRegistry.RACES[ri]["id"]) == profile.selected_ui_theme:
			cur_idx = ri
			break

	for ri in range(RaceRegistry.RACES.size()):
		var r_spec: Dictionary = RaceRegistry.RACES[ri]
		var rid := str(r_spec["id"])
		var unlocked := profile.is_race_unlocked(rid)
		var is_cur := profile.selected_ui_theme == rid
		var rac: Color = r_spec["accent_color"]
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(26 if compact else 32, 26 if compact else 32)
		chip.tooltip_text = ("%s UI Skin (%s)" % [str(r_spec["short"]), str(r_spec["deity_name"])]) if unlocked else ("Locked: Unlock %s (%d VP) in Codex" % [str(r_spec["short"]), int(r_spec["cost_vp"])])
		UiTheme.apply_button(chip, "card_active" if is_cur else ("card" if unlocked else "ghost"), rac if unlocked else UiTheme.TEXT_MUTED)
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		var cr := TextureRect.new()
		cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cr.custom_minimum_size = Vector2(15 if compact else 20, 15 if compact else 20)
		cr.texture = UiTheme.get_race_crest(rid) if unlocked else UiTheme.get_icon("ico_lock")
		cr.modulate = Color.WHITE if unlocked else Color(0.65, 0.70, 0.80, 0.78)
		ch.add_child(cr)
		UiTheme.attach_card_content(chip, ch, 2 if compact else 3, 2 if compact else 3)
		var slide_dir := -1 if ri < cur_idx else 1
		chip.pressed.connect(func():
			_play_click()
			if unlocked:
				if rid != profile.selected_ui_theme:
					_switch_theme_race(rid, slide_dir)
			else:
				show_splash = false
				active_tab = "codex"
				_animate_next_tab = true
				_codex_selected_race = rid
				refresh()
		)
		h.add_child(chip)

	if not compact:
		var next_b := Button.new()
		next_b.text = "›"
		next_b.tooltip_text = "Next Unlocked Race Skin"
		next_b.custom_minimum_size = Vector2(26, 30)
		next_b.add_theme_font_size_override("font_size", 15)
		UiTheme.apply_button(next_b, "icon", UiTheme.GOLD_DYN)
		next_b.pressed.connect(func(): _cycle_unlocked_theme(1))
		h.add_child(next_b)

	var auto_b := Button.new()
	auto_b.text = ("AUTO" if profile.auto_match_hud_theme else "FIXED") if compact else ("HUD: AUTO" if profile.auto_match_hud_theme else "HUD: FIXED")
	auto_b.tooltip_text = "Toggle whether in-game HUD automatically matches your drafted Race or keeps your chosen Opening UI Skin"
	auto_b.custom_minimum_size = Vector2(56 if compact else 90, 26 if compact else 30)
	auto_b.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button(auto_b, "pill_active" if profile.auto_match_hud_theme else "pill", UiTheme.ACCENT_DYN)
	auto_b.pressed.connect(func():
		profile.auto_match_hud_theme = not profile.auto_match_hud_theme
		profile.save_profile(steam_platform)
		_play_click()
		refresh()
	)
	h.add_child(auto_b)
	return bar

func _cycle_unlocked_theme(step: int) -> void:
	if profile == null or profile.unlocked_races.is_empty():
		return
	var unlocked: Array = []
	for r_spec in RaceRegistry.RACES:
		var rid := str(r_spec["id"])
		if profile.is_race_unlocked(rid):
			unlocked.append(rid)
	if unlocked.size() <= 1:
		return
	var cur := unlocked.find(profile.selected_ui_theme)
	if cur < 0:
		cur = 0
	var nxt := posmod(cur + step, unlocked.size())
	_play_click()
	_switch_theme_race(str(unlocked[nxt]), 1 if step >= 0 else -1)

func _build_splash_screen() -> void:
	UiTheme._ensure_fonts()
	_splash_root = Control.new()
	_splash_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_splash_root)

	# Full-bleed Painted Race Deity Splash Backdrop with zero-lag slide + crossfade transition
	var theme_r := RaceRegistry.get_race(UiTheme.active_theme_race)
	var splash_tex := UiTheme.get_race_splash(UiTheme.active_theme_race)
	var outgoing_tex := _last_splash_tex
	var slide_dir := _splash_slide_dir if _splash_slide_dir != 0 else 1
	_last_splash_tex = null
	_splash_slide_dir = 0

	if outgoing_tex != null and outgoing_tex != splash_tex:
		var prev_art := TextureRect.new()
		prev_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		prev_art.texture = outgoing_tex
		prev_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		prev_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_splash_root.add_child(prev_art)

		if splash_tex != null:
			var key_art := TextureRect.new()
			key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			key_art.texture = splash_tex
			key_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_art.modulate.a = 0.0
			key_art.position.x = 46.0 * float(slide_dir)
			_splash_root.add_child(key_art)

			var tw := _splash_root.create_tween().set_parallel(true)
			tw.tween_property(prev_art, "position:x", -46.0 * float(slide_dir), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(prev_art, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(key_art, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(key_art, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.chain().tween_callback(func():
				if is_instance_valid(prev_art):
					prev_art.queue_free()
			)
	elif splash_tex != null:
		var key_art := TextureRect.new()
		key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		key_art.texture = splash_tex
		key_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_splash_root.add_child(key_art)

	# Atmospheric gradient scrim (frameless on left, crystal-clear Hero Deity art on right)
	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.material = UiTheme.make_menu_vignette_material(true)
	vig.mouse_filter = Control.MOUSE_FILTER_STOP
	vig.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			dismiss_splash()
	)
	_splash_root.add_child(vig)

	# Concept B: Floating Astral Hextech Sovereign Stack (no heavy box!)
	var hero_anchor := MarginContainer.new()
	hero_anchor.anchor_left = 0.04
	hero_anchor.anchor_right = 0.44
	hero_anchor.anchor_top = 0.12
	hero_anchor.anchor_bottom = 0.84
	hero_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(hero_anchor)

	var center_v := VBoxContainer.new()
	center_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center_v.alignment = BoxContainer.ALIGNMENT_CENTER
	center_v.add_theme_constant_override("separation", 12)
	center_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_anchor.add_child(center_v)

	# Winged Hextech Crest Emblem
	var wing_wrap := CenterContainer.new()
	wing_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wing_tex := UiTheme.get_ui_tex("title_winged_crest.png")
	if wing_tex != null:
		var wt := TextureRect.new()
		wt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wt.texture = wing_tex
		wt.custom_minimum_size = Vector2(360, 128)
		wt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wing_wrap.add_child(wt)
	else:
		wing_wrap.add_child(_build_crest_node(Vector2(128, 128)))
	center_v.add_child(wing_wrap)

	# Sculpted Embossed Antique-Gold Hero Typography
	var title := Label.new()
	title.text = "GOLEMS\nREVIVAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.font_hero)
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_constant_override("line_spacing", -4)
	title.add_theme_color_override("font_color", Color(0.99, 0.90, 0.62, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	title.add_theme_constant_override("outline_size", 5)
	title.material = UiTheme.make_gold_title_material()
	center_v.add_child(title)

	# Dynamic Race Crest + Deity Subtitle
	var sub_center := CenterContainer.new()
	sub_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 8)
	var crest_mini := _build_crest_node(Vector2(20, 20))
	sub_row.add_child(crest_mini)
	var sub := Label.new()
	sub.text = "%s  •  %s" % [str(theme_r["name"]).to_upper(), str(theme_r["deity_name"]).to_upper()]
	sub.add_theme_font_override("font", UiTheme.font_display)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UiTheme.ACCENT_BRIGHT_DYN)
	sub_row.add_child(sub)
	sub_center.add_child(sub_row)
	center_v.add_child(sub_center)

	# Ornamental Hairline Divider with Cyan Center Diamond
	var div_center := CenterContainer.new()
	div_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var div_row := HBoxContainer.new()
	div_row.alignment = BoxContainer.ALIGNMENT_CENTER
	div_row.add_theme_constant_override("separation", 8)
	var dl := ColorRect.new()
	dl.color = Color(UiTheme.GOLD_BRIGHT_DYN.r, UiTheme.GOLD_BRIGHT_DYN.g, UiTheme.GOLD_BRIGHT_DYN.b, 0.48)
	dl.custom_minimum_size = Vector2(124, 1)
	dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var d_pip := _make_diamond_pip(Color(0.28, 0.88, 1.0, 0.95), 8.0)
	d_pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dr := ColorRect.new()
	dr.color = dl.color
	dr.custom_minimum_size = Vector2(124, 1)
	dr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div_row.add_child(dl)
	div_row.add_child(d_pip)
	div_row.add_child(dr)
	div_center.add_child(div_row)
	center_v.add_child(div_center)

	# Brushed-Gold Sculpted Primary CTA flanked by Cyan Pips (Zero overlap with text!)
	var btn_wrap := CenterContainer.new()
	btn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	btn_row.add_child(_make_diamond_pip(Color(0.28, 0.88, 1.0, 0.95), 9.0))
	_splash_prompt = Button.new()
	_splash_prompt.text = "ENTER SANCTUARY"
	_splash_prompt.custom_minimum_size = Vector2(288, 52)
	_splash_prompt.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_button(_splash_prompt, "gold", UiTheme.GOLD)
	UiTheme.bind_hover_juice(_splash_prompt, sound, 1.04)
	_splash_prompt.pressed.connect(dismiss_splash)
	btn_row.add_child(_splash_prompt)
	btn_row.add_child(_make_diamond_pip(Color(0.28, 0.88, 1.0, 0.95), 9.0))
	btn_wrap.add_child(btn_row)
	center_v.add_child(btn_wrap)

	var key_hint := Label.new()
	key_hint.text = "CLICK ANYWHERE OR PRESS ANY KEY TO CONTINUE"
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_hint.add_theme_font_override("font", UiTheme.font_mono)
	key_hint.add_theme_font_size_override("font_size", 10)
	key_hint.add_theme_color_override("font_color", Color(0.74, 0.80, 0.90, 0.72))
	center_v.add_child(key_hint)

	# Bottom Footer: Concept B Dedicated Race Skin Carousel Plaque (Bottom-Left) + QUIT (Bottom-Right)
	var bot := HBoxContainer.new()
	bot.anchor_top = 1.0
	bot.anchor_bottom = 1.0
	bot.anchor_left = 0.0
	bot.anchor_right = 1.0
	bot.offset_left = 24
	bot.offset_right = -24
	bot.offset_top = -88
	bot.offset_bottom = -16
	bot.add_theme_constant_override("separation", 12)

	var skin_col := VBoxContainer.new()
	skin_col.add_theme_constant_override("separation", 4)
	var badge_row := HBoxContainer.new()
	var skin_badge := UiTheme.make_tag("%s SKIN" % str(theme_r["short"]).to_upper(), UiTheme.GOLD_BRIGHT_DYN, Color(0.02, 0.03, 0.06, 0.92))
	badge_row.add_child(skin_badge)
	skin_col.add_child(badge_row)
	skin_col.add_child(_build_theme_switcher_bar(false))
	bot.add_child(skin_col)

	var sp_bot := Control.new()
	sp_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp_bot)

	var quit_b := Button.new()
	quit_b.text = "QUIT"
	quit_b.custom_minimum_size = Vector2(106, 36)
	quit_b.size_flags_vertical = Control.SIZE_SHRINK_END
	UiTheme.apply_button(quit_b, "danger", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	bot.add_child(quit_b)
	_splash_root.add_child(bot)

func _make_diamond_pip(col: Color, sz: float = 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz + 4.0, sz + 4.0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var poly := Polygon2D.new()
	var h := sz * 0.5
	var cx := (sz + 4.0) * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(cx, cx - h),
		Vector2(cx + h, cx),
		Vector2(cx, cx + h),
		Vector2(cx - h, cx),
	])
	poly.color = col
	c.add_child(poly)
	return c

func _build_client_shell() -> void:
	UiTheme._ensure_fonts()
	_shell_root = Control.new()
	_shell_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shell_root)

	# 1. Zero-Lag Living Sanctuary Backdrop with 280ms Slide + Crossfade on Race Skin Switch
	var splash_tex := UiTheme.get_race_splash(UiTheme.active_theme_race)
	var outgoing_tex := _last_splash_tex
	var slide_dir := _splash_slide_dir if _splash_slide_dir != 0 else 1
	_last_splash_tex = null
	_splash_slide_dir = 0

	var bg_stage := Control.new()
	bg_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_stage.clip_contents = true
	bg_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_shell_root.add_child(bg_stage)

	if outgoing_tex != null and outgoing_tex != splash_tex:
		var prev_art := TextureRect.new()
		prev_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		prev_art.texture = outgoing_tex
		prev_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		prev_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prev_art.scale = Vector2(1.028, 1.028)
		bg_stage.add_child(prev_art)

		if splash_tex != null:
			var key_art := TextureRect.new()
			key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			key_art.texture = splash_tex
			key_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_art.modulate.a = 0.0
			key_art.position.x = 46.0 * float(slide_dir)
			bg_stage.add_child(key_art)
			_hub_backdrop_art = key_art

			var tw := _shell_root.create_tween().set_parallel(true)
			tw.tween_property(prev_art, "position:x", -46.0 * float(slide_dir), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(prev_art, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(key_art, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(key_art, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.chain().tween_callback(func():
				if is_instance_valid(prev_art):
					prev_art.queue_free()
			)
	elif splash_tex != null:
		var key_art := TextureRect.new()
		key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		key_art.texture = splash_tex
		key_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_stage.add_child(key_art)
		_hub_backdrop_art = key_art

	# Soft atmospheric left scrim keeping Right/Center-Right Race Deity radiant & sharp
	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.material = UiTheme.make_menu_vignette_material(true)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_stage.add_child(vig)

	if active_tab != "play":
		var sub_scrim := ColorRect.new()
		sub_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sub_scrim.color = Color(0.012, 0.018, 0.036, 0.56)
		sub_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_stage.add_child(sub_scrim)

	# Living Sanctuary GPU Dust Motes & Volumetric God-Ray Shimmer
	var fx_rect := ColorRect.new()
	fx_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_rect.material = UiTheme.make_living_sanctuary_fx_material(UiTheme.ACCENT_BRIGHT_DYN)
	fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_stage.add_child(fx_rect)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("separation", 0)
	root_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shell_root.add_child(root_v)

	# Concept 2 De-Boxed AAA Top Navigation Bar
	root_v.add_child(_build_top_nav_bar())

	# Main Content Stage
	var stage_margin := MarginContainer.new()
	stage_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_margin.add_theme_constant_override("margin_left", 28)
	stage_margin.add_theme_constant_override("margin_right", 28)
	stage_margin.add_theme_constant_override("margin_top", 18)
	stage_margin.add_theme_constant_override("margin_bottom", 22)
	stage_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_v.add_child(stage_margin)

	var tab_host := Control.new()
	tab_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_margin.add_child(tab_host)

	var tab_vbox := VBoxContainer.new()
	tab_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tab_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_host.add_child(tab_vbox)

	match active_tab:
		"play":
			_build_play_tab(tab_vbox)
		"lobby":
			_build_lobby_tab(tab_vbox)
		"ladder":
			_build_ladder_tab(tab_vbox)
		"codex":
			_build_codex_tab(tab_vbox)
		_:
			_build_armory_tab(tab_vbox)

	if _animate_next_tab:
		_animate_next_tab = false
		tab_vbox.modulate.a = 0.0
		tab_vbox.position.y = 14.0
		var tw := tab_vbox.create_tween().set_parallel(true)
		tw.tween_property(tab_vbox, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(tab_vbox, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _build_top_nav_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 72)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.012, 0.018, 0.038, 0.90)
	sb.border_color = Color(UiTheme.GOLD_DIM.r, UiTheme.GOLD_DIM.g, UiTheme.GOLD_DIM.b, 0.72)
	sb.border_width_bottom = 1
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 6
	sb.shadow_size = 8
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	sb.shadow_offset = Vector2(0, 2)
	bar.add_theme_stylebox_override("panel", sb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)

	# Back to Start Screen + Interactive Brand Crest Lockup
	var back_title_b := Button.new()
	back_title_b.text = "‹ TITLE"
	back_title_b.tooltip_text = "Return to Start Screen"
	back_title_b.custom_minimum_size = Vector2(104, 40)
	back_title_b.add_theme_font_size_override("font_size", 14)
	back_title_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_button(back_title_b, "nav_frameless", UiTheme.GOLD_DYN)
	UiTheme.bind_hover_juice(back_title_b, sound, 1.03)
	back_title_b.pressed.connect(return_to_splash)
	h.add_child(back_title_b)

	var crest_btn := TextureButton.new()
	crest_btn.custom_minimum_size = Vector2(36, 36)
	crest_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest_btn.ignore_texture_size = true
	crest_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	crest_btn.texture_normal = UiTheme.get_race_crest(UiTheme.active_theme_race)
	crest_btn.tooltip_text = "Return to Start Screen"
	crest_btn.pressed.connect(return_to_splash)
	h.add_child(crest_btn)

	var vsep := ColorRect.new()
	vsep.color = Color(UiTheme.GOLD_DIM.r, UiTheme.GOLD_DIM.g, UiTheme.GOLD_DIM.b, 0.45)
	vsep.custom_minimum_size = Vector2(1, 28)
	vsep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(vsep)

	# 4 De-Boxed AAA Frameless Cinzel Tabs with Glowing Gold Active Underline
	var lobby_active_dot := " ●" if (net_session != null and net_session.in_lobby) else ""
	for tab_spec in [
		{"id": "play", "label": "PLAY" + lobby_active_dot},
		{"id": "codex", "label": "CODEX"},
		{"id": "armory", "label": "ARMORY"},
		{"id": "ladder", "label": "LADDER"},
	]:
		var tid: String = tab_spec["id"]
		var is_cur := (active_tab == tid) or (tid == "play" and active_tab == "lobby")
		var tab_col := VBoxContainer.new()
		tab_col.add_theme_constant_override("separation", 2)
		tab_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var tb := Button.new()
		tb.text = tab_spec["label"]
		tb.custom_minimum_size = Vector2(104, 44)
		tb.add_theme_font_size_override("font_size", 17)
		UiTheme.apply_button(tb, "nav_frameless_active" if is_cur else "nav_frameless", UiTheme.GOLD_DYN)
		UiTheme.bind_hover_juice(tb, sound, 1.03)
		tb.pressed.connect(func():
			if active_tab != tid:
				_animate_next_tab = true
			active_tab = tid
			_play_click()
			refresh()
		)
		var ubar := ColorRect.new()
		ubar.custom_minimum_size = Vector2(0, 3)
		ubar.color = UiTheme.GOLD_BRIGHT_DYN if is_cur else Color(0, 0, 0, 0)
		tab_col.add_child(tb)
		tab_col.add_child(ubar)
		h.add_child(tab_col)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)

	# Compact Zero-Lag Race UI Skin Switcher
	h.add_child(_build_theme_switcher_bar(true))

	# Unboxed Valor Points Readout
	var vph := HBoxContainer.new()
	vph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vph.add_theme_constant_override("separation", 5)
	vph.add_child(UiTheme.make_icon_rect("ico_vp", Vector2(18, 18)))
	var vp_lbl := Label.new()
	vp_lbl.text = "%d VP" % profile.valor_points
	vp_lbl.add_theme_font_override("font", UiTheme.font_mono)
	vp_lbl.add_theme_font_size_override("font_size", 16)
	vp_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	vph.add_child(vp_lbl)
	h.add_child(vph)

	var vsep2 := ColorRect.new()
	vsep2.color = Color(UiTheme.GOLD_DIM.r, UiTheme.GOLD_DIM.g, UiTheme.GOLD_DIM.b, 0.35)
	vsep2.custom_minimum_size = Vector2(1, 26)
	vsep2.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(vsep2)

	# Unboxed Commander Rank Lockup
	var rank_col := profile.get_rank_color()
	var rh := HBoxContainer.new()
	rh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rh.add_theme_constant_override("separation", 7)
	rh.add_child(UiTheme.make_avatar_badge(profile.equipped_avatar, profile.equipped_border, Vector2(30, 30), rank_col))
	var rv_txt := VBoxContainer.new()
	rv_txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rv_txt.add_theme_constant_override("separation", -1)
	var rlbl := Label.new()
	rlbl.text = profile.commander_name
	rlbl.add_theme_font_override("font", UiTheme.font_semibold)
	rlbl.add_theme_font_size_override("font_size", 14)
	rlbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	var rsub := Label.new()
	rsub.text = "%s • %d MMR" % [profile.get_rank_title(), profile.mmr]
	rsub.add_theme_font_size_override("font_size", 12)
	rsub.add_theme_color_override("font_color", rank_col.lightened(0.2))
	rv_txt.add_child(rlbl)
	rv_txt.add_child(rsub)
	rh.add_child(rv_txt)
	h.add_child(rh)

	var vsep3 := ColorRect.new()
	vsep3.color = Color(UiTheme.GOLD_DIM.r, UiTheme.GOLD_DIM.g, UiTheme.GOLD_DIM.b, 0.35)
	vsep3.custom_minimum_size = Vector2(1, 26)
	vsep3.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(vsep3)

	# Compact Utility Cluster
	var cfg_b := Button.new()
	cfg_b.text = "SETTINGS"
	cfg_b.tooltip_text = "Controls & Display Settings"
	cfg_b.custom_minimum_size = Vector2(100, 36)
	cfg_b.add_theme_font_size_override("font_size", 13)
	cfg_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_button(cfg_b, "nav_frameless", UiTheme.GOLD_DYN)
	cfg_b.pressed.connect(func():
		_play_click()
		settings_requested.emit()
	)
	h.add_child(cfg_b)

	var mute_b := Button.new()
	mute_b.tooltip_text = "Toggle Sound"
	mute_b.icon = UiTheme.get_icon("ico_sound_off" if _is_muted else "ico_sound_on")
	mute_b.expand_icon = true
	mute_b.custom_minimum_size = Vector2(32, 32)
	mute_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_button(mute_b, "icon", UiTheme.CYAN)
	mute_b.pressed.connect(func(): mute_toggled.emit())
	h.add_child(mute_b)

	var fs_b := Button.new()
	fs_b.tooltip_text = "Toggle Fullscreen"
	fs_b.icon = UiTheme.get_icon("ico_fullscreen")
	fs_b.expand_icon = true
	fs_b.custom_minimum_size = Vector2(32, 32)
	fs_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_button(fs_b, "icon", UiTheme.CYAN)
	fs_b.pressed.connect(func():
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	h.add_child(fs_b)

	var quit_b := Button.new()
	quit_b.text = "QUIT"
	quit_b.custom_minimum_size = Vector2(64, 34)
	quit_b.add_theme_font_size_override("font_size", 13)
	quit_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_button(quit_b, "danger", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	h.add_child(quit_b)

	return bar

func _launch_current_config() -> void:
	var modes := ["ffa", "2v2v2v2", "4v4"]
	var diffs := ["relaxed", "standard", "brutal"]
	var sched: Array = [35.0, 90.0, 165.0, 260.0, 380.0, 520.0] if _sel_pace_idx == 1 else AscensionCards.DRAFT_TIMES
	var cfg := {
		"seed": int(Time.get_unix_time_from_system()) ^ randi(),
		"mode": modes[_sel_mode_idx],
		"match_queue": _lobby_queue,
		"map_id": profile.selected_map,
		"human_race": profile.selected_race,
		"human_hero_skin": profile.selected_hero_skin,
		"difficulty": diffs[_sel_diff_idx],
		"sudden_death_seconds": float(_sel_sd_id),
		"prep_seconds": 10.0,
		"draft_schedule": sched,
		"manual_map_override": false,
	}
	_play_click()
	start_match_requested.emit(cfg)

func _launch_sandbox() -> void:
	var cfg := {
		"seed": int(Time.get_unix_time_from_system()) ^ randi(),
		"mode": "ffa",
		"match_queue": "sandbox",
		"map_id": profile.selected_map,
		"human_race": profile.selected_race,
		"human_hero_skin": profile.selected_hero_skin,
		"difficulty": "standard",
		"sudden_death_seconds": 0.0,
		"prep_seconds": 0.0,
		"draft_schedule": [],
		"skip_race_draft": true,
		"is_sandbox": true,
	}
	_play_click()
	start_match_requested.emit(cfg)

func _build_play_tab(parent: Container) -> void:
	var cur_r := RaceRegistry.get_race(profile.selected_race)
	var r_acc: Color = cur_r["accent_color"]
	var map_spec := RaceRegistry.get_map(profile.selected_map)

	var stage_h := HBoxContainer.new()
	stage_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_h.add_theme_constant_override("separation", 16)
	stage_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(stage_h)

	# 1. ORNATE CONCEPT 2 LEFT FLOATING OBSIDIAN & BRASS PLAY COLUMN
	var col_wrap := VBoxContainer.new()
	col_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_h.add_child(col_wrap)

	var play_col := PanelContainer.new()
	play_col.custom_minimum_size = Vector2(452, 640)
	var col_tex := UiTheme.get_ui_tex("hub_column_frame_9s.png")
	if col_tex != null:
		var col_sb := StyleBoxTexture.new()
		col_sb.texture = col_tex
		col_sb.content_margin_left = 30
		col_sb.content_margin_right = 30
		col_sb.content_margin_top = 58
		col_sb.content_margin_bottom = 50
		play_col.add_theme_stylebox_override("panel", col_sb)
	else:
		UiTheme.apply_panel(play_col, UiTheme.GOLD_DIM, 12, 18, 2, Color(0.014, 0.020, 0.042, 0.91))
	col_wrap.add_child(play_col)

	var pc_v := VBoxContainer.new()
	pc_v.add_theme_constant_override("separation", 11)
	play_col.add_child(pc_v)

	# Sanctuary Deity Medallion Header
	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 14)
	hdr_h.add_child(UiTheme.make_portrait_frame(UiTheme.get_bust_texture(UiTheme.get_card_art(profile.selected_race, "deity"), 1.0), Vector2(64, 64), r_acc, 8, true))
	var hdr_tv := VBoxContainer.new()
	hdr_tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_tv.add_theme_constant_override("separation", 1)
	var hdr_sub := Label.new()
	hdr_sub.text = "%s  •  SANCTUARY LV %d" % [str(cur_r["deity_name"]).split(",")[0].to_upper(), profile.get_race_level(profile.selected_race)]
	hdr_sub.add_theme_font_override("font", UiTheme.font_display)
	hdr_sub.add_theme_font_size_override("font_size", 13)
	hdr_sub.add_theme_color_override("font_color", Color("#C9B27C"))
	var hdr_name := Label.new()
	hdr_name.text = str(map_spec["planet"]).to_upper()
	hdr_name.clip_text = true
	hdr_name.add_theme_font_override("font", UiTheme.font_hero)
	hdr_name.add_theme_font_size_override("font_size", 28)
	hdr_name.add_theme_color_override("font_color", Color("#FFF3D0"))
	hdr_tv.add_child(hdr_sub)
	hdr_tv.add_child(hdr_name)
	hdr_h.add_child(hdr_tv)
	pc_v.add_child(hdr_h)

	pc_v.add_child(UiTheme.make_divider())

	# 3 Sculpted Vertical Mode Cards with Painted Medallion Icons
	for q_spec in [
		{"id": "casual", "name": "QUICK PLAY", "sub": "8P Solo / Auto-Fill • Sequential Draft", "col": UiTheme.CYAN, "ico": "icons/ico_mode_quickplay.png"},
		{"id": "ranked", "name": "RANKED LADDER", "sub": "%d MMR • %s • Season %d" % [profile.mmr, profile.get_rank_title(), profile.season_id], "col": UiTheme.GOLD, "ico": "icons/ico_mode_ranked.png"},
		{"id": "custom", "name": "MULTIPLAYER LOBBY", "sub": "Host or Join Friends • ENet / Steam", "col": UiTheme.VIOLET, "ico": "icons/ico_mode_lobby.png"},
	]:
		var qid: String = q_spec["id"]
		var qcol: Color = q_spec["col"]
		var active := _lobby_queue == qid
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 82)
		UiTheme.apply_button(qb, "card_active" if active else "card", qcol)
		var qrow := HBoxContainer.new()
		qrow.add_theme_constant_override("separation", 12)
		var qico := TextureRect.new()
		qico.texture = UiTheme.get_ui_tex(str(q_spec["ico"]))
		qico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		qico.custom_minimum_size = Vector2(46, 46)
		qico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qico.modulate = Color.WHITE if active else Color(0.82, 0.85, 0.92, 0.85)
		qrow.add_child(qico)
		var qv := VBoxContainer.new()
		qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qv.alignment = BoxContainer.ALIGNMENT_CENTER
		qv.add_theme_constant_override("separation", 2)
		var qt := Label.new()
		qt.text = q_spec["name"]
		qt.add_theme_font_override("font", UiTheme.font_display)
		qt.add_theme_font_size_override("font_size", 21)
		qt.add_theme_color_override("font_color", Color("#FFF6D8") if active else Color("#E4DCC6"))
		var qs := Label.new()
		qs.text = q_spec["sub"]
		qs.add_theme_font_override("font", UiTheme.font_semibold)
		qs.add_theme_font_size_override("font_size", 13)
		qs.add_theme_color_override("font_color", Color("#B6C4D8") if active else UiTheme.TEXT_SECONDARY)
		qv.add_child(qt)
		qv.add_child(qs)
		qrow.add_child(qv)
		var wm := TextureRect.new()
		wm.texture = UiTheme.get_race_crest(profile.selected_race)
		wm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		wm.custom_minimum_size = Vector2(26, 26)
		wm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		wm.modulate = Color(qcol.r, qcol.g, qcol.b, 0.42 if active else 0.14)
		qrow.add_child(wm)
		UiTheme.attach_card_content(qb, qrow, 12, 8)
		UiTheme.bind_hover_juice(qb, sound, 1.02)
		qb.pressed.connect(func():
			_lobby_queue = qid
			_play_click()
			refresh()
		)
		pc_v.add_child(qb)

	# Collapsible Match Rules & Map Drawer Toggle + Direct Dev Sandbox Entry
	var modes_short := ["8P FFA", "2v2v2v2", "4v4 War"]
	var diffs_short := ["Relaxed", "Standard", "Brutal"]
	var rules_row := HBoxContainer.new()
	rules_row.add_theme_constant_override("separation", 8)

	var rules_b := Button.new()
	rules_b.text = "RULES & MAP   %s" % ("‹" if _rules_drawer_open else "›")
	rules_b.tooltip_text = "%s • %s • %s AI" % [str(map_spec["planet"]), modes_short[_sel_mode_idx], diffs_short[_sel_diff_idx]]
	rules_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_b.custom_minimum_size = Vector2(0, 42)
	rules_b.add_theme_font_override("font", UiTheme.font_display)
	rules_b.add_theme_font_size_override("font_size", 14)
	UiTheme.apply_button(rules_b, "pill_active" if _rules_drawer_open else "default", UiTheme.ACCENT_DYN)
	rules_b.pressed.connect(func():
		_rules_drawer_open = not _rules_drawer_open
		_play_click()
		refresh()
	)
	rules_row.add_child(rules_b)

	var sandbox_b := Button.new()
	sandbox_b.text = "DEV SANDBOX"
	sandbox_b.tooltip_text = "Jump straight into %s to spawn units, bosses & test builds" % str(map_spec["planet"])
	sandbox_b.custom_minimum_size = Vector2(150, 42)
	sandbox_b.add_theme_font_override("font", UiTheme.font_display)
	sandbox_b.add_theme_font_size_override("font_size", 14)
	UiTheme.apply_button(sandbox_b, "pill", UiTheme.EMERALD)
	UiTheme.bind_hover_juice(sandbox_b, sound, 1.02)
	sandbox_b.pressed.connect(func(): _launch_sandbox())
	rules_row.add_child(sandbox_b)
	pc_v.add_child(rules_row)

	# Heroic Engraved Satin-Gold Primary Action Plaque
	var launch_b := Button.new()
	launch_b.text = "OPEN 8P LOBBY" if _lobby_queue == "custom" else "PLAY NOW"
	launch_b.custom_minimum_size = Vector2(0, 64)
	launch_b.add_theme_font_override("font", UiTheme.font_hero)
	launch_b.add_theme_font_size_override("font_size", 26)
	UiTheme.apply_button(launch_b, "gold", UiTheme.GOLD_DYN)
	UiTheme.bind_hover_juice(launch_b, sound, 1.03)
	launch_b.pressed.connect(func():
		if _lobby_queue == "custom":
			active_tab = "lobby"
			_animate_next_tab = true
			if net_session != null and not net_session.in_lobby:
				net_session.host_lobby(int(_join_port_txt), _lobby_private, profile, "custom")
			_play_click()
			refresh()
		else:
			_launch_current_config()
	)
	pc_v.add_child(launch_b)

	if ReplayManager.has_last_replay():
		var rep_b := Button.new()
		rep_b.text = "▶ WATCH LAST REPLAY"
		rep_b.custom_minimum_size = Vector2(0, 32)
		rep_b.add_theme_font_size_override("font_size", 11)
		UiTheme.apply_button(rep_b, "pill", UiTheme.CYAN)
		rep_b.pressed.connect(func():
			_play_click()
			watch_replay_requested.emit()
		)
		pc_v.add_child(rep_b)

	# 2. COLLAPSIBLE MATCH RULES & HOMEWORLD ARENA DRAWER
	if _rules_drawer_open:
		var dr_wrap := VBoxContainer.new()
		dr_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stage_h.add_child(dr_wrap)

		var drawer := PanelContainer.new()
		drawer.custom_minimum_size = Vector2(452, 0)
		UiTheme.apply_panel(drawer, UiTheme.CYAN_DIM, 12, 16, 2, Color(0.016, 0.024, 0.048, 0.94))
		dr_wrap.add_child(drawer)

		var dv := VBoxContainer.new()
		dv.add_theme_constant_override("separation", 10)
		drawer.add_child(dv)

		var dhdr := HBoxContainer.new()
		dhdr.add_child(_section_label("HOMEWORLD ARENA (8 WORLDS • 3D PREVIEW)"))
		var dsp := Control.new()
		dsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dhdr.add_child(dsp)
		var dclose := Button.new()
		dclose.text = "✕"
		dclose.custom_minimum_size = Vector2(26, 24)
		UiTheme.apply_button(dclose, "icon", UiTheme.TEXT_SECONDARY)
		dclose.pressed.connect(func():
			_rules_drawer_open = false
			_play_click()
			refresh()
		)
		dhdr.add_child(dclose)
		dv.add_child(dhdr)

		var map_row := GridContainer.new()
		map_row.columns = 2
		map_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_row.add_theme_constant_override("h_separation", 8)
		map_row.add_theme_constant_override("v_separation", 6)
		var short_worlds := {
			"aetherian": "VAELORA",
			"nocthral": "MALAKOR",
			"meridian": "MERIDIAN-IV",
			"helios": "HELIOS",
			"glaciar": "GLACIAR-IX",
			"null_threshold": "NULL RIFT",
			"cindervault": "CINDERVAULT",
			"verdantia": "VERDANTIA",
		}
		for m_spec in RaceRegistry.HOMEWORLD_MAPS:
			var mid: String = str(m_spec["id"])
			var active := profile.selected_map == mid
			var mbtn := Button.new()
			mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mbtn.custom_minimum_size = Vector2(0, 48)
			mbtn.tooltip_text = "%s — %s (%s)" % [str(m_spec["planet"]), str(m_spec["name"]), str(m_spec["theme"])]
			UiTheme.apply_button(mbtn, "card_active" if active else "card", UiTheme.ACCENT_DYN)
			var mh := HBoxContainer.new()
			mh.add_theme_constant_override("separation", 8)
			mh.add_child(UiTheme.make_portrait_frame(UiTheme.get_map_portrait(mid), Vector2(32, 32), UiTheme.GOLD_DYN if active else UiTheme.BORDER_SUBTLE, 5))
			var mt_v := VBoxContainer.new()
			mt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mt_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var mp_l := Label.new()
			mp_l.text = str(short_worlds.get(mid, str(m_spec["planet"]).to_upper()))
			mp_l.clip_text = true
			mp_l.add_theme_font_override("font", UiTheme.font_display)
			mp_l.add_theme_font_size_override("font_size", 11)
			mp_l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN if active else UiTheme.TEXT_PRIMARY)
			var mn_l := Label.new()
			mn_l.text = str(m_spec["name"])
			mn_l.clip_text = true
			mn_l.add_theme_font_size_override("font_size", 9)
			mn_l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
			mt_v.add_child(mp_l)
			mt_v.add_child(mn_l)
			mh.add_child(mt_v)
			UiTheme.attach_card_content(mbtn, mh, 6, 4)
			UiTheme.bind_hover_juice(mbtn, sound, 1.02)
			mbtn.pressed.connect(func():
				profile.selected_map = mid
				profile.save_profile(steam_platform)
				_play_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				refresh()
			)
			map_row.add_child(mbtn)
		dv.add_child(map_row)

		dv.add_child(UiTheme.make_divider())
		dv.add_child(_section_label("MATCH RULES"))

		var rules_grid := GridContainer.new()
		rules_grid.columns = 2
		rules_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rules_grid.add_theme_constant_override("h_separation", 10)
		rules_grid.add_theme_constant_override("v_separation", 8)

		var mode_opt := OptionButton.new()
		mode_opt.add_item("8-Player FFA", 0)
		mode_opt.add_item("2v2v2v2 Teams", 1)
		mode_opt.add_item("4v4 War", 2)
		mode_opt.selected = _sel_mode_idx
		mode_opt.item_selected.connect(func(i: int): _sel_mode_idx = i)
		rules_grid.add_child(_labeled("Match Format", mode_opt))

		var diff_opt := OptionButton.new()
		diff_opt.add_item("Relaxed AI", 0)
		diff_opt.add_item("Standard AI", 1)
		diff_opt.add_item("Brutal AI", 2)
		diff_opt.selected = _sel_diff_idx
		diff_opt.item_selected.connect(func(i: int): _sel_diff_idx = i)
		rules_grid.add_child(_labeled("AI Difficulty", diff_opt))

		var pace_opt := OptionButton.new()
		pace_opt.add_item("Standard (2:30)", 0)
		pace_opt.add_item("Fast Test (0:35)", 1)
		pace_opt.selected = _sel_pace_idx
		pace_opt.item_selected.connect(func(i: int): _sel_pace_idx = i)
		rules_grid.add_child(_labeled("Draft Pace", pace_opt))

		var sd_opt := OptionButton.new()
		var sd_opts := [[900, "15 Min"], [1200, "20 Min"], [1800, "30 Min"], [2700, "45 Min"], [0, "Off"]]
		var sd_sel := 2
		for si in range(sd_opts.size()):
			sd_opt.add_item(sd_opts[si][1], sd_opts[si][0])
			if int(sd_opts[si][0]) == _sel_sd_id:
				sd_sel = si
		sd_opt.selected = sd_sel
		sd_opt.item_selected.connect(func(i: int): _sel_sd_id = sd_opt.get_item_id(i))
		rules_grid.add_child(_labeled("Sudden Death", sd_opt))
		dv.add_child(rules_grid)

		var draft_note := Label.new()
		draft_note.text = "Unique races are drafted sequentially (1→8) in Pantheon Race Draft on match start."
		draft_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		draft_note.add_theme_font_size_override("font_size", 10)
		draft_note.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		dv.add_child(draft_note)

	# 3. OPEN CENTER-RIGHT STAGE FOR 3D HERO GOLEM DAIS
	var open_sky := Control.new()
	open_sky.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_h.add_child(open_sky)

func _build_lobby_tab(parent: Container) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(panel, UiTheme.GOLD_DIM, 12, 18, 2, UiTheme.BG_PANEL)
	parent.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	var back_play := Button.new()
	back_play.text = "‹ BACK TO PLAY"
	back_play.custom_minimum_size = Vector2(126, 30)
	back_play.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(back_play, "pill", UiTheme.GOLD_DYN)
	back_play.pressed.connect(func():
		active_tab = "play"
		_animate_next_tab = true
		_play_click()
		refresh()
	)
	hdr.add_child(back_play)
	hdr.add_child(_section_label("ONLINE LOCKSTEP MULTIPLAYER (8 COMMANDER SLOTS)"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var steam_str := steam_platform.get_status_label() if steam_platform != null else "ENet Direct / LAN"
	hdr.add_child(UiTheme.make_tag(steam_str, UiTheme.CYAN_BRIGHT, Color(0.06, 0.16, 0.28, 0.90)))
	v.add_child(hdr)
	v.add_child(UiTheme.make_divider())

	var conn_row := HBoxContainer.new()
	conn_row.add_theme_constant_override("separation", 10)
	var name_ed := LineEdit.new()
	name_ed.text = profile.commander_name
	name_ed.placeholder_text = "Commander Name"
	name_ed.custom_minimum_size = Vector2(180, 34)
	name_ed.text_changed.connect(func(nt: String):
		if nt.strip_edges() != "":
			profile.commander_name = nt.strip_edges()
	)
	conn_row.add_child(_labeled("Commander", name_ed))

	var ip_ed := LineEdit.new()
	ip_ed.text = _join_ip_txt
	ip_ed.custom_minimum_size = Vector2(150, 34)
	ip_ed.text_changed.connect(func(t: String): _join_ip_txt = t)
	conn_row.add_child(_labeled("Host IP", ip_ed))

	var port_ed := LineEdit.new()
	port_ed.text = _join_port_txt
	port_ed.custom_minimum_size = Vector2(84, 34)
	port_ed.text_changed.connect(func(t: String): _join_port_txt = t)
	conn_row.add_child(_labeled("UDP Port", port_ed))

	if net_session == null or not net_session.in_lobby:
		var h_priv := Button.new()
		h_priv.text = "HOST PRIVATE"
		h_priv.custom_minimum_size = Vector2(142, 36)
		h_priv.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(h_priv, "cyan", UiTheme.CYAN)
		h_priv.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.host_lobby(int(_join_port_txt), true, profile, "custom")
			if steam_platform != null and steam_platform.is_available():
				steam_platform.create_steam_lobby(true, 8)
			_play_click()
			refresh()
		)
		var h_pub := Button.new()
		h_pub.text = "HOST PUBLIC"
		h_pub.custom_minimum_size = Vector2(134, 36)
		h_pub.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(h_pub, "default", UiTheme.CYAN)
		h_pub.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.host_lobby(int(_join_port_txt), false, profile, "custom")
			if steam_platform != null and steam_platform.is_available():
				steam_platform.create_steam_lobby(false, 8)
			_play_click()
			refresh()
		)
		var j_btn := Button.new()
		j_btn.text = "JOIN IP"
		j_btn.custom_minimum_size = Vector2(134, 36)
		j_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(j_btn, "gold", UiTheme.GOLD)
		j_btn.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.join_lobby(_join_ip_txt.strip_edges(), int(_join_port_txt), profile)
			_play_click()
			refresh()
		)
		conn_row.add_child(h_priv)
		conn_row.add_child(h_pub)
		conn_row.add_child(j_btn)
	else:
		var inv_btn := Button.new()
		inv_btn.text = "INVITE FRIENDS"
		inv_btn.custom_minimum_size = Vector2(140, 36)
		inv_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(inv_btn, "cyan", UiTheme.CYAN)
		inv_btn.pressed.connect(func():
			if steam_platform != null and steam_platform.open_friend_invite_overlay():
				_play_click()
			else:
				DisplayServer.clipboard_set("%s:%s" % [_join_ip_txt, _join_port_txt])
				_play_click()
		)
		var leave_btn := Button.new()
		leave_btn.text = "LEAVE LOBBY"
		leave_btn.custom_minimum_size = Vector2(130, 36)
		leave_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(leave_btn, "danger", UiTheme.CRIMSON)
		leave_btn.pressed.connect(func():
			net_session.leave_session()
			_play_click()
			refresh()
		)
		conn_row.add_child(inv_btn)
		conn_row.add_child(leave_btn)
	v.add_child(conn_row)

	if net_session != null and net_session.in_lobby:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 10)
		var lset := net_session.lobby_settings
		var map_opt := OptionButton.new()
		var sel_m := 0
		for mi in range(RaceRegistry.HOMEWORLD_MAPS.size()):
			var ms: Dictionary = RaceRegistry.HOMEWORLD_MAPS[mi]
			map_opt.add_item("%s — %s" % [str(ms["planet"]), str(ms["name"])], mi)
			if str(ms["id"]) == str(lset.get("map_id", "vaelora")):
				sel_m = mi
		map_opt.selected = sel_m
		map_opt.disabled = not net_session.is_host
		map_opt.item_selected.connect(func(idx: int):
			var mid := str(RaceRegistry.HOMEWORLD_MAPS[idx]["id"])
			net_session.host_update_settings({"map_id": mid})
			preview_map_requested.emit(mid, profile.selected_race)
		)
		srow.add_child(_labeled("Arena Map", map_opt))

		var mode_opt := OptionButton.new()
		var m_ids := ["ffa", "2v2v2v2", "4v4"]
		for ki in range(3):
			mode_opt.add_item(["8P FFA", "2v2v2v2 Teams", "4v4 War"][ki], ki)
		mode_opt.selected = maxi(0, m_ids.find(str(lset.get("mode", "ffa"))))
		mode_opt.disabled = not net_session.is_host
		mode_opt.item_selected.connect(func(idx: int): net_session.host_update_settings({"mode": m_ids[idx]}))
		srow.add_child(_labeled("Format", mode_opt))

		var my_race_opt := OptionButton.new()
		var sr_i := 0
		for ri in range(profile.unlocked_races.size()):
			var rid := profile.unlocked_races[ri]
			my_race_opt.add_item(str(RaceRegistry.get_race(rid)["name"]), ri)
			if rid == profile.selected_race:
				sr_i = ri
		my_race_opt.selected = sr_i
		my_race_opt.item_selected.connect(func(idx: int):
			var chosen := profile.unlocked_races[idx]
			profile.selected_race = chosen
			profile.save_profile(steam_platform)
			var cur_ready := bool(net_session.slots[net_session.local_slot].get("ready", false))
			net_session.update_my_slot(chosen, profile.selected_hero_skin, cur_ready)
		)
		srow.add_child(_labeled("Your Faction", my_race_opt))

		var pace_opt := OptionButton.new()
		pace_opt.add_item("Standard Draft (2:30)", 0)
		pace_opt.add_item("Fast Draft (0:35)", 1)
		pace_opt.selected = int(lset.get("draft_pace", 0))
		pace_opt.disabled = not net_session.is_host
		pace_opt.item_selected.connect(func(idx: int): net_session.host_update_settings({"draft_pace": idx}))
		srow.add_child(_labeled("Draft Pace", pace_opt))
		v.add_child(srow)

		var roster := GridContainer.new()
		roster.columns = 2
		roster.size_flags_vertical = Control.SIZE_EXPAND_FILL
		roster.add_theme_constant_override("h_separation", 10)
		roster.add_theme_constant_override("v_separation", 8)
		for si in range(net_session.slots.size()):
			var sl: Dictionary = net_session.slots[si]
			var st := str(sl["state"])
			var pcol: Color = FactionData.PLAYER_COLORS[si]["color"]
			var slot_panel := PanelContainer.new()
			slot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiTheme.apply_panel(slot_panel, pcol if st == "human" else UiTheme.BORDER_SUBTLE, 9, 8, 0, UiTheme.BG_RECESSED)

			var sh := HBoxContainer.new()
			sh.add_theme_constant_override("separation", 8)
			var col_bar := ColorRect.new()
			col_bar.color = pcol
			col_bar.custom_minimum_size = Vector2(5, 36)
			sh.add_child(col_bar)
			var r_id := str(sl["race_id"])
			sh.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(r_id, "core"), Vector2(36, 36), pcol, 6))
			var sv := VBoxContainer.new()
			sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv.add_theme_constant_override("separation", 1)
			var nlbl := Label.new()
			nlbl.text = "#%d  %s" % [si + 1, str(sl["name"])]
			nlbl.add_theme_font_override("font", UiTheme.font_semibold)
			nlbl.add_theme_font_size_override("font_size", 13)
			var mlbl := Label.new()
			mlbl.text = "%s  •  %d MMR" % [str(RaceRegistry.get_race(r_id)["short"]), int(sl["mmr"])]
			mlbl.add_theme_font_size_override("font_size", 11)
			mlbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
			sv.add_child(nlbl)
			sv.add_child(mlbl)
			sh.add_child(sv)

			var status_txt := "HOST" if si == 0 else ("READY" if bool(sl["ready"]) else st.to_upper())
			var st_col := UiTheme.EMERALD if (si == 0 or bool(sl["ready"])) else (UiTheme.CYAN if st == "ai" else UiTheme.TEXT_SECONDARY)
			sh.add_child(UiTheme.make_tag(status_txt, st_col, Color(0.03, 0.05, 0.09, 0.90)))

			if net_session.is_host and si > 0 and st != "human":
				var cyc := Button.new()
				cyc.text = "Set AI/Closed"
				cyc.custom_minimum_size = Vector2(104, 30)
				var target_idx := si
				var cur_st := st
				cyc.pressed.connect(func():
					var nxt_st := "ai" if cur_st == "open" else ("closed" if cur_st == "ai" else "open")
					net_session.host_set_slot_mode(target_idx, nxt_st)
				)
				sh.add_child(cyc)
			slot_panel.add_child(sh)
			roster.add_child(slot_panel)
		v.add_child(roster)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(0, 52)
		act_btn.add_theme_font_size_override("font_size", 15)
		UiTheme.apply_button(act_btn, "gold", UiTheme.GOLD)
		act_btn.material = UiTheme.make_sheen_material(UiTheme.GOLD_BRIGHT, 0.6, 3.0)
		if net_session.is_host:
			act_btn.text = "ENTER PANTHEON RACE DRAFT & LAUNCH MATCH"
			act_btn.pressed.connect(func(): net_session.host_start_race_draft())
		else:
			var is_r := bool(net_session.slots[net_session.local_slot].get("ready", false)) if net_session.local_slot < net_session.slots.size() else false
			act_btn.text = "UNREADY" if is_r else "READY UP FOR MATCH"
			act_btn.pressed.connect(func():
				net_session.update_my_slot(profile.selected_race, profile.selected_hero_skin, not is_r)
			)
		v.add_child(act_btn)
	else:
		# 2-Column Command Deck Preview (8-Slot Commander Preview Roster + Lockstep Protocol Guide)
		var split := HBoxContainer.new()
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split.add_theme_constant_override("separation", 14)
		v.add_child(split)

		var preview_panel := PanelContainer.new()
		preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(preview_panel, UiTheme.BORDER_SUBTLE, 10, 14, 0, UiTheme.BG_RECESSED)
		split.add_child(preview_panel)

		var pv := VBoxContainer.new()
		pv.add_theme_constant_override("separation", 8)
		preview_panel.add_child(pv)
		pv.add_child(_section_label("COMMANDER LOBBY PREVIEW (8 SLOTS READY WHEN HOSTED)"))

		var p_grid := GridContainer.new()
		p_grid.columns = 2
		p_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p_grid.add_theme_constant_override("h_separation", 8)
		p_grid.add_theme_constant_override("v_separation", 8)
		for si in range(8):
			var pcol: Color = FactionData.PLAYER_COLORS[si]["color"]
			var is_local := (si == 0)
			var r_id: String = profile.selected_race if is_local else str(RaceRegistry.RACES[si % RaceRegistry.RACES.size()]["id"])
			var sp_box := PanelContainer.new()
			sp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiTheme.apply_panel(sp_box, pcol if is_local else UiTheme.BORDER_SUBTLE, 8, 8, 0, UiTheme.BG_CARD if is_local else Color(0.015, 0.022, 0.042, 0.85))
			var sh := HBoxContainer.new()
			sh.add_theme_constant_override("separation", 8)
			var bar := ColorRect.new()
			bar.color = pcol
			bar.custom_minimum_size = Vector2(4, 34)
			sh.add_child(bar)
			sh.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(r_id, "core"), Vector2(34, 34), pcol, 5))
			var sv := VBoxContainer.new()
			sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var nl := Label.new()
			nl.text = "#%d  %s" % [si + 1, profile.commander_name if is_local else ("Open Slot / AI #%d" % si)]
			nl.clip_text = true
			nl.add_theme_font_override("font", UiTheme.font_semibold)
			nl.add_theme_font_size_override("font_size", 12)
			nl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if is_local else UiTheme.TEXT_PRIMARY)
			var sl := Label.new()
			sl.text = ("%s  •  %d MMR" % [str(RaceRegistry.get_race(r_id)["short"]), profile.mmr]) if is_local else ("Auto-Fill %s / Join via IP" % str(RaceRegistry.get_race(r_id)["short"]))
			sl.clip_text = true
			sl.add_theme_font_size_override("font_size", 10)
			sl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
			sv.add_child(nl)
			sv.add_child(sl)
			sh.add_child(sv)
			sh.add_child(UiTheme.make_tag("HOST" if is_local else "OPEN / AI", UiTheme.EMERALD if is_local else UiTheme.TEXT_MUTED, Color(0.02, 0.04, 0.08, 0.90)))
			sp_box.add_child(sh)
			p_grid.add_child(sp_box)
		pv.add_child(p_grid)

		var info_card := PanelContainer.new()
		info_card.custom_minimum_size = Vector2(380, 0)
		UiTheme.apply_panel(info_card, UiTheme.CYAN_DIM, 10, 16, 2, UiTheme.BG_RECESSED)
		split.add_child(info_card)

		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 10)
		info_card.add_child(iv)
		iv.add_child(_section_label("ENET LOCKSTEP & STEAM PROTOCOL"))
		var guide := Label.new()
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.text = (
			"1. Click HOST PRIVATE or HOST PUBLIC above to open an 8-slot lockstep lobby on UDP Port %d.\n\n"
			+ "2. Share your Host IP (or invite Steam Friends when GodotSteam is active in addons/godotsteam/).\n\n"
			+ "3. Joining commanders enter your IP, pick any unlocked Faction, and toggle READY UP.\n\n"
			+ "4. Host sets Arena Map, Format (FFA / 2v2v2v2 / 4v4), and launches Pantheon Race Draft."
		) % NetSession.DEFAULT_PORT
		guide.add_theme_font_size_override("font_size", 12)
		guide.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
		iv.add_child(guide)

		var sp_i := Control.new()
		sp_i.size_flags_vertical = Control.SIZE_EXPAND_FILL
		iv.add_child(sp_i)

		var quick_host := Button.new()
		quick_host.text = "OPEN 8-PLAYER LOBBY NOW"
		quick_host.custom_minimum_size = Vector2(0, 46)
		UiTheme.apply_button(quick_host, "gold", UiTheme.GOLD_DYN)
		quick_host.pressed.connect(func():
			if net_session != null:
				profile.save_profile(steam_platform)
				net_session.host_lobby(int(_join_port_txt), true, profile, "custom")
			_play_click()
			refresh()
		)
		iv.add_child(quick_host)

func _build_ladder_tab(parent: Container) -> void:
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)

	var rank_name := profile.get_rank_title()
	var rank_col := profile.get_rank_color()
	var hero_banner := UiTheme.make_ornate_panel("sm", false, 22)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 16)
	bh.add_child(UiTheme.RankCrest.new(Vector2(62, 62), rank_name, rank_col))

	var b_left := VBoxContainer.new()
	b_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left.add_theme_constant_override("separation", 3)
	var bt1 := Label.new()
	bt1.text = "SEASON %d  •  %s  —  %s DIVISION" % [profile.season_id, profile.commander_name.to_upper(), rank_name.to_upper()]
	bt1.add_theme_font_override("font", UiTheme.font_display)
	bt1.add_theme_font_size_override("font_size", 18)
	bt1.add_theme_color_override("font_color", rank_col.lightened(0.2))
	var bt2 := Label.new()
	bt2.text = "Current MMR: %d  •  Peak MMR: %d  •  Record: %dW - %dL  •  Ranked Matches: %d" % [
		profile.mmr, profile.peak_mmr, profile.wins, profile.losses, profile.ranked_games_played
	]
	bt2.add_theme_font_override("font", UiTheme.font_mono)
	bt2.add_theme_font_size_override("font_size", 12)
	bt2.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	b_left.add_child(bt1)
	b_left.add_child(bt2)
	bh.add_child(b_left)
	hero_banner.add_child(bh)
	v.add_child(hero_banner)

	var div_row := HBoxContainer.new()
	div_row.add_theme_constant_override("separation", 6)
	for i in range(PlayerProfile.RANK_DIVISIONS.size() - 1, -1, -1):
		var d: Dictionary = PlayerProfile.RANK_DIVISIONS[i]
		var dcol: Color = d["color"]
		var is_cur := str(d["name"]) == rank_name
		var dp := PanelContainer.new()
		dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color(0.06, 0.10, 0.18, 0.96) if is_cur else Color(0.025, 0.038, 0.075, 0.90)
		dsb.border_color = dcol if is_cur else UiTheme.BORDER_SUBTLE
		dsb.set_border_width_all(2 if is_cur else 1)
		dsb.set_corner_radius_all(5)
		dsb.set_content_margin_all(7)
		dp.add_theme_stylebox_override("panel", dsb)
		var dh := HBoxContainer.new()
		dh.add_theme_constant_override("separation", 5)
		dh.add_child(UiTheme.RankCrest.new(Vector2(20, 20), str(d["name"]), dcol))
		var dl := Label.new()
		dl.text = "%s\n%d+" % [str(d["name"]), int(d["min_mmr"])]
		dl.add_theme_font_size_override("font_size", 10)
		dl.add_theme_color_override("font_color", dcol if is_cur else UiTheme.TEXT_SECONDARY)
		dh.add_child(dl)
		dp.add_child(dh)
		div_row.add_child(dp)
	v.add_child(div_row)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)

	var lad_panel := UiTheme.make_ornate_panel("sm", false, 24)
	lad_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	var cstatus := leaderboard.cloud_status if leaderboard != null else "Local Ladder"
	lv.add_child(_section_label("SEASON 1 TOP COMMANDERS (%s)" % cstatus.to_upper()))

	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var l_rows := VBoxContainer.new()
	l_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_rows.add_theme_constant_override("separation", 4)
	l_scroll.add_child(l_rows)
	lv.add_child(l_scroll)

	var entries := leaderboard.get_ladder_entries(profile) if leaderboard != null else []
	for i in range(entries.size()):
		var e: Dictionary = entries[i]
		var is_me := bool(e.get("is_self", false))
		var m_val := int(e["mmr"])
		var r_title := profile.get_rank_title(m_val)
		var r_col := profile.get_rank_color(m_val)
		var rp := PanelContainer.new()
		UiTheme.apply_panel(rp, UiTheme.GOLD if is_me else UiTheme.BORDER_SUBTLE, 6, 6, 0, UiTheme.BG_CARD_ACTIVE if is_me else UiTheme.BG_RECESSED)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		var rnk := Label.new()
		rnk.text = "#%02d" % int(e["rank"])
		rnk.custom_minimum_size = Vector2(36, 0)
		rnk.add_theme_font_override("font", UiTheme.font_mono)
		rnk.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if is_me else UiTheme.TEXT_SECONDARY)
		rh.add_child(rnk)
		rh.add_child(UiTheme.RankCrest.new(Vector2(22, 22), r_title, r_col))
		var nm := Label.new()
		nm.text = str(e["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_override("font", UiTheme.font_semibold)
		nm.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if is_me else UiTheme.TEXT_PRIMARY)
		rh.add_child(nm)
		var rshort := str(RaceRegistry.get_race(str(e["race_id"]))["short"])
		rh.add_child(UiTheme.make_tag(rshort, UiTheme.CYAN_BRIGHT, Color(0.05, 0.12, 0.22, 0.90)))
		var wl := Label.new()
		wl.text = "%dW  •  %d MMR" % [int(e["wins"]), m_val]
		wl.add_theme_font_override("font", UiTheme.font_mono)
		wl.add_theme_font_size_override("font_size", 12)
		wl.add_theme_color_override("font_color", r_col)
		rh.add_child(wl)
		rp.add_child(rh)
		l_rows.add_child(rp)
	var lad_pad := Control.new()
	lad_pad.custom_minimum_size = Vector2(0, 8)
	l_rows.add_child(lad_pad)
	lad_panel.add_child(lv)
	cols.add_child(lad_panel)

	var hist_panel := UiTheme.make_ornate_panel("sm", false, 24)
	hist_panel.custom_minimum_size = Vector2(400, 0)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	hv.add_child(_section_label("RECENT MATCH HISTORY"))
	var h_scroll := ScrollContainer.new()
	h_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h_rows := VBoxContainer.new()
	h_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_rows.add_theme_constant_override("separation", 6)
	h_scroll.add_child(h_rows)
	hv.add_child(h_scroll)

	if profile.match_history.is_empty():
		var empty_box := PanelContainer.new()
		UiTheme.apply_panel(empty_box, UiTheme.BORDER_SUBTLE, 8, 12, 0, UiTheme.BG_RECESSED)
		var ev := VBoxContainer.new()
		ev.add_theme_constant_override("separation", 8)
		var empty_h := Label.new()
		empty_h.text = "SEASON %d PLACEMENT READY" % profile.season_id
		empty_h.add_theme_font_override("font", UiTheme.font_display)
		empty_h.add_theme_font_size_override("font_size", 12)
		empty_h.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		var empty_l := Label.new()
		empty_l.text = "No ranked or casual matches recorded yet.\nTop 4 finishes earn +MMR & Valor Points (VP) toward unlocking all 100 cosmic factions!"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		ev.add_child(empty_h)
		ev.add_child(empty_l)
		empty_box.add_child(ev)
		h_rows.add_child(empty_box)

		var q_btn := Button.new()
		q_btn.text = "ENTER RANKED QUEUE"
		q_btn.custom_minimum_size = Vector2(0, 44)
		UiTheme.apply_button(q_btn, "gold", UiTheme.GOLD_DYN)
		q_btn.pressed.connect(func():
			_lobby_queue = "ranked"
			active_tab = "play"
			_play_click()
			refresh()
		)
		hv.add_child(q_btn)
	else:
		for mh in profile.match_history:
			var pl := int(mh.get("placement", 1))
			var tot := int(mh.get("total_players", 8))
			var q := str(mh.get("queue", "casual")).to_upper()
			var md := int(mh.get("mmr_delta", 0))
			var mp := PanelContainer.new()
			UiTheme.apply_panel(mp, UiTheme.EMERALD if pl == 1 else UiTheme.BORDER_SUBTLE, 7, 7, 0, UiTheme.BG_RECESSED)
			var mrh := HBoxContainer.new()
			mrh.add_theme_constant_override("separation", 8)
			var rid := str(mh.get("race_id", "aetherian"))
			mrh.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(rid, "core"), Vector2(30, 30), UiTheme.EMERALD if pl == 1 else UiTheme.BORDER_SUBTLE, 5))
			var ml := Label.new()
			var md_txt := (" • %+d MMR" % md) if q == "RANKED" else ""
			ml.text = "#%d/%d %s • %s • %d Kills%s" % [pl, tot, q, str(RaceRegistry.get_race(rid)["short"]), int(mh.get("kills", 0)), md_txt]
			ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ml.add_theme_font_size_override("font_size", 11)
			ml.add_theme_color_override("font_color", UiTheme.EMERALD if pl == 1 else UiTheme.TEXT_PRIMARY)
			mrh.add_child(ml)
			mp.add_child(mrh)
			h_rows.add_child(mp)
	hist_panel.add_child(hv)
	cols.add_child(hist_panel)

func _build_codex_tab(parent: Container) -> void:
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(body)

	# ---------------- Left: faction roster list ----------------
	var left := UiTheme.make_ornate_panel("md", false, 26)
	left.custom_minimum_size = Vector2(430, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)

	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 6)
	for flt in [
		["all", "ALL (%d)" % RaceRegistry.RACES.size()],
		["unlocked", "OWNED (%d)" % profile.unlocked_races.size()],
		["locked", "LOCKED"],
	]:
		var fid: String = flt[0]
		var fb := Button.new()
		fb.text = flt[1]
		fb.custom_minimum_size = Vector2(0, 34)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.add_theme_font_override("font", UiTheme.font_display)
		fb.add_theme_font_size_override("font_size", 13)
		UiTheme.apply_button(fb, "tab_active" if _codex_filter == fid else "tab", UiTheme.CYAN)
		fb.pressed.connect(func():
			_codex_filter = fid
			_play_click()
			refresh()
		)
		f_row.add_child(fb)
	lv.add_child(f_row)

	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	list_scroll.add_child(list)

	for r_spec in RaceRegistry.RACES:
		var rid: String = str(r_spec["id"])
		var unlocked := profile.is_race_unlocked(rid)
		if _codex_filter == "unlocked" and not unlocked:
			continue
		if _codex_filter == "locked" and unlocked:
			continue
		var rcol: Color = r_spec["accent_color"]
		var active := _codex_selected_race == rid
		var rb := Button.new()
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.custom_minimum_size = Vector2(0, 62)
		UiTheme.apply_button(rb, "card_active" if active else "card", UiTheme.ACCENT_BRIGHT_DYN if active else rcol)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 12)
		var crest := TextureRect.new()
		crest.texture = UiTheme.get_race_crest(rid)
		crest.custom_minimum_size = Vector2(44, 44)
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not unlocked:
			crest.modulate = Color(0.55, 0.55, 0.6, 0.85)
		rh.add_child(crest)
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rv.add_theme_constant_override("separation", 5)
		var nm_row := HBoxContainer.new()
		var rnm := UiTheme.make_label(str(r_spec["name"]).replace("The ", ""), UiTheme.font_display, 16, Color("#FFF6DE") if active else (Color("#E8DFC8") if unlocked else UiTheme.TEXT_MUTED), 0)
		rnm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rnm.clip_text = true
		rnm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm_row.add_child(rnm)
		var lvl_txt := "LV %d" % profile.get_race_level(rid) if unlocked else "%d VP" % int(r_spec["cost_vp"])
		var lvl := UiTheme.make_label(lvl_txt, UiTheme.font_semibold, 12, rcol.lightened(0.3) if unlocked else UiTheme.GOLD_BRIGHT)
		nm_row.add_child(lvl)
		rv.add_child(nm_row)
		var pb := ProgressBar.new()
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 6)
		var rmd := profile.get_race_mastery(rid)
		pb.value = clampf(float(int(rmd.get("level", 0))) * 10.0 + 4.0, 4.0, 100.0) if unlocked else 0.0
		UiTheme.set_progress_fill(pb, rcol.lightened(0.1), Color(0.02, 0.03, 0.06, 0.95), 3)
		rv.add_child(pb)
		rh.add_child(rv)
		UiTheme.attach_card_content(rb, rh, 12, 8)
		UiTheme.bind_hover_juice(rb, sound, 1.015)
		rb.pressed.connect(func():
			_codex_selected_race = rid
			_play_click()
			refresh()
		)
		list.add_child(rb)

	# ---------------- Right: faction detail ----------------
	var sel_r := RaceRegistry.get_race(_codex_selected_race)
	var sel_col: Color = sel_r["accent_color"]
	var is_un := profile.is_race_unlocked(_codex_selected_race)
	var det := UiTheme.make_ornate_panel("md", true, 34)
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(det)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 16)
	det.add_child(dv)

	# Header: deity art + title block
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	dv.add_child(head)
	var deity_art := UiTheme.make_art_frame(UiTheme.get_card_art(_codex_selected_race, "deity"), Vector2(196, 250), false, sel_col, "sm")
	deity_art.add_child(UiTheme.make_caption_shade(0.32))
	var d_name := UiTheme.make_label(str(sel_r["deity_name"]).split(",")[0], UiTheme.font_hero, 20, Color("#FFF1CC"), 4)
	d_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_name.anchor_left = 0.0
	d_name.anchor_right = 1.0
	d_name.anchor_top = 1.0
	d_name.anchor_bottom = 1.0
	d_name.offset_top = -44
	d_name.offset_bottom = -14
	deity_art.add_child(d_name)
	head.add_child(deity_art)

	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 8)
	head.add_child(hv)
	var title := UiTheme.make_label(str(sel_r["name"]).to_upper(), UiTheme.font_hero, 30, UiTheme.GOLD_BRIGHT_DYN, 3)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.material = UiTheme.make_gold_title_material()
	hv.add_child(title)
	hv.add_child(UiTheme.make_label("— World: %s" % str(sel_r["homeworld"]).split(" —")[0], UiTheme.font_display, 17, Color("#D9CFB8")))

	var rm_d := profile.get_race_mastery(_codex_selected_race)
	var m_lvl := int(rm_d.get("level", 0))
	var m_xp := int(rm_d.get("xp", 0))
	var next_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[mini(10, m_lvl + 1)]
	var prev_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[m_lvl]
	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 10)
	m_row.add_child(UiTheme.make_label("MASTERY %d/10" % m_lvl, UiTheme.font_display, 13, sel_col.lightened(0.35)))
	var m_bar := ProgressBar.new()
	m_bar.show_percentage = false
	m_bar.custom_minimum_size = Vector2(0, 8)
	m_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m_bar.value = 100.0 if m_lvl >= 10 else clampf(float(m_xp - prev_xp) / maxf(1.0, float(next_xp - prev_xp)) * 100.0, 0.0, 100.0)
	UiTheme.set_progress_fill(m_bar, sel_col, Color(0.02, 0.03, 0.06, 0.95), 4)
	m_row.add_child(m_bar)
	m_row.add_child(UiTheme.make_label("%d / %d XP" % [m_xp, next_xp], UiTheme.font_semibold, 12, UiTheme.TEXT_SECONDARY))
	hv.add_child(m_row)

	var tp_row := HBoxContainer.new()
	tp_row.add_theme_constant_override("separation", 14)
	for tp_spec in [
		{"hdr": "DEITY PASSIVE", "name": str(sel_r["deity_passive_name"]), "desc": str(sel_r["deity_passive_desc"]), "icon": "ab_deity_aegis"},
		{"hdr": "ARMY TRAIT", "name": str(sel_r["trait_name"]), "desc": str(sel_r["trait_desc"]), "icon": "ab_deity_strike"},
	]:
		var tr_p := UiTheme.make_ornate_panel("xs", false, 14)
		tr_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tph := HBoxContainer.new()
		tph.add_theme_constant_override("separation", 12)
		var ic := UiTheme.make_art_frame(UiTheme.get_painted_icon(str(tp_spec["icon"])), Vector2(58, 58), false, sel_col, "xs")
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tph.add_child(ic)
		var tpv := VBoxContainer.new()
		tpv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tpv.add_theme_constant_override("separation", 3)
		tpv.add_child(UiTheme.make_label(str(tp_spec["hdr"]), UiTheme.font_display, 12, sel_col.lightened(0.35)))
		var tnm := UiTheme.make_label(str(tp_spec["name"]), UiTheme.font_display, 16, Color("#FFF1CC"))
		tnm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tpv.add_child(tnm)
		var tds := UiTheme.make_label(str(tp_spec["desc"]), UiTheme.font_body, 13, Color("#B8C2D4"))
		tds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tpv.add_child(tds)
		tph.add_child(tpv)
		tr_p.add_child(tph)
		tp_row.add_child(tr_p)
	hv.add_child(tp_row)
	var c_lbl := UiTheme.make_label("Counters:  %s" % str(sel_r["counter_summary"]), UiTheme.font_semibold, 13, UiTheme.EMERALD.lightened(0.15))
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(c_lbl)

	# Unit roster: 4 painted art cards
	var ugrid := HBoxContainer.new()
	ugrid.add_theme_constant_override("separation", 16)
	ugrid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(ugrid)
	for us in sel_r["units"]:
		var slot := str(us["slot"])
		var card := UiTheme.make_art_frame(UiTheme.get_card_art(_codex_selected_race, slot), Vector2(150, 200), false, sel_col, "sm")
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if not is_un:
			(card.get_node("Art") as TextureRect).modulate = Color(0.45, 0.45, 0.5)
		card.add_child(UiTheme.make_caption_shade(0.34))
		var cap := VBoxContainer.new()
		cap.anchor_left = 0.0
		cap.anchor_right = 1.0
		cap.anchor_top = 1.0
		cap.anchor_bottom = 1.0
		cap.offset_top = -64
		cap.offset_bottom = -16
		cap.add_theme_constant_override("separation", 0)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cn := UiTheme.make_label("[%s]  %s" % [str(us["hotkey"]), str(us["name"])], UiTheme.font_display, 15, Color("#FFF4D8"), 4)
		cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cn.clip_text = true
		cn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cap.add_child(cn)
		var cr := UiTheme.make_label(str(us["role"]).capitalize() + "  •  " + str(us["hint"]).split("•")[-1].strip_edges(), UiTheme.font_semibold, 12, sel_col.lightened(0.4), 3)
		cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cr.clip_text = true
		cap.add_child(cr)
		card.add_child(cap)
		ugrid.add_child(card)

	# Footer: citadel structures + actions
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	dv.add_child(foot)
	for kind in ["core", "pylon", "mini_factory"]:
		var sp_spec := RaceRegistry.get_structure_spec(_codex_selected_race, kind)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 2)
		var med := CenterContainer.new()
		med.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(_codex_selected_race, kind), Vector2(60, 60), sel_col, 8, true))
		sv.add_child(med)
		var sl := UiTheme.make_label(str(sp_spec["name"]), UiTheme.font_semibold, 12, Color("#D7DEEA"))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.custom_minimum_size = Vector2(96, 0)
		sv.add_child(sl)
		foot.add_child(sv)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)

	var act_v := HBoxContainer.new()
	act_v.add_theme_constant_override("separation", 12)
	act_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(act_v)
	if is_un:
		var is_cur := profile.selected_race == _codex_selected_race
		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(220, 52)
		act_btn.text = "✓  EQUIPPED FACTION" if is_cur else "EQUIP FACTION"
		UiTheme.apply_button(act_btn, "cyan", UiTheme.CYAN)
		act_btn.add_theme_font_size_override("font_size", 15)
		act_btn.pressed.connect(func():
			if profile.selected_race == _codex_selected_race:
				return
			profile.selected_race = _codex_selected_race
			profile.selected_map = str(sel_r["map_id"])
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
		)
		act_v.add_child(act_btn)
		var is_thm := profile.selected_ui_theme == _codex_selected_race
		var thm_btn := Button.new()
		thm_btn.custom_minimum_size = Vector2(220, 52)
		thm_btn.text = "✓  ACTIVE UI SKIN" if is_thm else "EQUIP UI SKIN"
		UiTheme.apply_button(thm_btn, "gold", UiTheme.GOLD_DYN)
		thm_btn.add_theme_font_size_override("font_size", 15)
		thm_btn.pressed.connect(func():
			if profile.selected_ui_theme == _codex_selected_race:
				return
			profile.selected_ui_theme = _codex_selected_race
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(str(sel_r["map_id"]), _codex_selected_race)
			refresh()
		)
		act_v.add_child(thm_btn)
	else:
		var cost := int(sel_r["cost_vp"])
		var un_btn := Button.new()
		un_btn.custom_minimum_size = Vector2(320, 52)
		un_btn.text = "UNLOCK FACTION  ◈ %d VP" % cost
		un_btn.disabled = profile.valor_points < cost
		UiTheme.apply_button(un_btn, "gold", UiTheme.GOLD_DYN)
		un_btn.add_theme_font_size_override("font_size", 15)
		un_btn.pressed.connect(func():
			if profile.unlock_race(_codex_selected_race):
				_play_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				refresh()
		)
		act_v.add_child(un_btn)

func _build_armory_tab(parent: Container) -> void:
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	parent.add_child(v)

	# Sub-tab bar: Avatars & Borders | Titles & Banners | Deity Vessel Skins
	var sub_h := HBoxContainer.new()
	sub_h.add_theme_constant_override("separation", 8)
	for st_spec in [
		["avatars", "COMMANDER AVATARS & BORDERS"],
		["titles", "TITLES & HERALDIC BANNERS"],
		["vessels", "HERO DEITY VESSEL SKINS"],
	]:
		var sid: String = st_spec[0]
		var sb := Button.new()
		sb.text = st_spec[1]
		sb.custom_minimum_size = Vector2(0, 34)
		UiTheme.apply_button(sb, "pill_active" if _armory_sub == sid else "pill", UiTheme.GOLD_DYN)
		sb.pressed.connect(func():
			_armory_sub = sid
			_play_click()
			refresh()
		)
		sub_h.add_child(sb)
	v.add_child(sub_h)

	var body_p := UiTheme.make_ornate_panel("md", false, 28)
	body_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body_p)
	var body_v := VBoxContainer.new()
	body_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_v.add_theme_constant_override("separation", 10)
	body_p.add_child(body_v)

	if _armory_sub == "avatars":
		var hdr_row := HBoxContainer.new()
		hdr_row.add_theme_constant_override("separation", 8)
		hdr_row.add_child(_section_label("UNLOCKABLE UNIT & DEITY AVATARS (EARN RACE MASTERY XP BY PLAYING):"))
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_row.add_child(sp)
		for b_spec in PlayerProfile.BORDER_STYLES:
			var bid := str(b_spec["id"])
			var b_un := profile.is_border_unlocked(bid)
			var b_eq := profile.equipped_border == bid
			var bb := Button.new()
			bb.text = ("✓ %s" % str(b_spec["name"])) if b_eq else (str(b_spec["name"]) if b_un else "%s (Lv%d Mastery)" % [str(b_spec["name"]), int(b_spec["req_level"])])
			bb.disabled = not b_un or b_eq
			bb.custom_minimum_size = Vector2(0, 28)
			UiTheme.apply_button(bb, "pill_active" if b_eq else "pill", b_spec["color"] as Color)
			bb.pressed.connect(func():
				profile.equipped_border = bid
				profile.save_profile(steam_platform)
				_play_click()
				refresh()
			)
			hdr_row.add_child(bb)
		body_v.add_child(hdr_row)

		var av_scroll := ScrollContainer.new()
		av_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_v.add_child(av_scroll)

		var av_grid := GridContainer.new()
		av_grid.columns = 4
		av_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		av_grid.add_theme_constant_override("h_separation", 8)
		av_grid.add_theme_constant_override("v_separation", 8)
		av_scroll.add_child(av_grid)

		for r_spec in RaceRegistry.RACES:
			var rid := str(r_spec["id"])
			var rac: Color = r_spec["accent_color"]
			var cur_lvl := profile.get_race_level(rid)
			for av in RaceRegistry.get_race_avatars(rid):
				var aid := str(av["id"])
				var a_un := profile.is_avatar_unlocked(aid)
				var a_eq := profile.equipped_avatar == aid
				var ab := Button.new()
				ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ab.custom_minimum_size = Vector2(0, 68)
				ab.disabled = not a_un or a_eq
				UiTheme.apply_button(ab, "card_active" if a_eq else ("card" if a_un else "ghost"), rac if a_un else UiTheme.TEXT_MUTED)
				var ah := HBoxContainer.new()
				ah.add_theme_constant_override("separation", 8)
				ah.add_child(UiTheme.make_avatar_badge(aid, "mythic_anim" if bool(av["is_awakened"]) else "default", Vector2(48, 48), rac))
				var av_v := VBoxContainer.new()
				av_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				av_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				var al1 := Label.new()
				al1.text = str(av["name"])
				al1.clip_text = true
				al1.add_theme_font_override("font", UiTheme.font_semibold)
				al1.add_theme_font_size_override("font_size", 11)
				al1.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN if a_eq else (UiTheme.TEXT_PRIMARY if a_un else UiTheme.TEXT_SECONDARY))
				var al2 := Label.new()
				al2.text = "EQUIPPED" if a_eq else ("%s • UNLOCKED" % str(r_spec["short"]) if a_un else "%s Lv %d/%d" % [str(r_spec["short"]), cur_lvl, int(av["req_level"])])
				al2.clip_text = true
				al2.add_theme_font_size_override("font_size", 10)
				al2.add_theme_color_override("font_color", UiTheme.EMERALD if a_eq else (rac if a_un else UiTheme.AMBER))
				av_v.add_child(al1)
				av_v.add_child(al2)
				ah.add_child(av_v)
				UiTheme.attach_card_content(ab, ah, 8, 6)
				ab.pressed.connect(func():
					profile.equipped_avatar = aid
					profile.save_profile(steam_platform)
					_play_click()
					refresh()
				)
				av_grid.add_child(ab)
	elif _armory_sub == "titles":
		body_v.add_child(_section_label("RACE MASTERY COMMANDER TITLES (UNLOCK AT LV 6 MASTERY)"))
		var t_grid := GridContainer.new()
		t_grid.columns = 3
		t_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		t_grid.add_theme_constant_override("h_separation", 10)
		t_grid.add_theme_constant_override("v_separation", 10)
		body_v.add_child(t_grid)

		var def_b := Button.new()
		def_b.custom_minimum_size = Vector2(0, 62)
		def_b.text = "DEFAULT RANK TITLE (%s)" % profile.get_rank_title().to_upper()
		def_b.disabled = profile.equipped_title == ""
		UiTheme.apply_button(def_b, "card_active" if profile.equipped_title == "" else "card", UiTheme.CYAN)
		def_b.pressed.connect(func():
			profile.equipped_title = ""
			profile.save_profile(steam_platform)
			_play_click()
			refresh()
		)
		t_grid.add_child(def_b)

		for r_spec in RaceRegistry.RACES:
			var rid := str(r_spec["id"])
			var ttl := str(r_spec["mastery_title"])
			var t_un := profile.is_title_unlocked(ttl)
			var t_eq := profile.equipped_title == ttl
			var tb := Button.new()
			tb.custom_minimum_size = Vector2(0, 62)
			tb.disabled = not t_un or t_eq
			tb.text = "%s\n(%s)" % [ttl.to_upper(), "EQUIPPED" if t_eq else ("UNLOCKED" if t_un else "%s Lv %d/6" % [str(r_spec["short"]), profile.get_race_level(rid)])]
			UiTheme.apply_button(tb, "card_active" if t_eq else ("card" if t_un else "ghost"), r_spec["accent_color"] as Color)
			tb.pressed.connect(func():
				profile.equipped_title = ttl
				profile.save_profile(steam_platform)
				_play_click()
				refresh()
			)
			t_grid.add_child(tb)
	else:
		body_v.add_child(_section_label("PRIMORDIAL HERO GOLEM VESSELS (ZERO PAY-TO-WIN COSMETICS)"))

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		body_v.add_child(grid)

		for sk in RaceRegistry.HERO_SKINS:
			var sid: String = str(sk["id"])
			var unlocked := profile.is_skin_unlocked(sid)
			var equipped := profile.selected_hero_skin == sid
			var cost := int(sk["cost_vp"])
			var mast_only := bool(sk.get("mastery_only", false))
			var glow_col: Color = sk.get("glow_tint", UiTheme.CYAN)
			var arm_col: Color = sk.get("armor_tint", UiTheme.CYAN)

			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 102)
			btn.disabled = (not unlocked and (mast_only or profile.valor_points < cost)) or equipped
			UiTheme.apply_button(btn, "card_active" if equipped else "card", glow_col)

			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 14)
			h.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(profile.selected_race, "deity"), Vector2(78, 78), glow_col, 10, true))

			var bv := VBoxContainer.new()
			bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bv.add_theme_constant_override("separation", 4)
			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 8)
			var nm := Label.new()
			nm.text = str(sk["name"]).to_upper()
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.add_theme_font_override("font", UiTheme.font_display)
			nm.add_theme_font_size_override("font_size", 14)
			nm.add_theme_color_override("font_color", glow_col.lightened(0.25))
			top_r.add_child(nm)
			var status_txt := "EQUIPPED" if equipped else ("EQUIP" if unlocked else ("LV 8 MASTERY" if mast_only else "UNLOCK • %d VP" % cost))
			var st_col := UiTheme.EMERALD if equipped else (UiTheme.CYAN_BRIGHT if unlocked else UiTheme.GOLD_BRIGHT)
			top_r.add_child(UiTheme.make_tag(status_txt, st_col, Color(0.03, 0.05, 0.09, 0.92)))
			bv.add_child(top_r)

			var ds := Label.new()
			ds.text = str(sk["desc"])
			ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ds.add_theme_font_size_override("font_size", 11)
			ds.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
			bv.add_child(ds)

			var sw_r := HBoxContainer.new()
			sw_r.add_theme_constant_override("separation", 6)
			for col_swatch in [arm_col, glow_col]:
				var cr := ColorRect.new()
				cr.color = col_swatch
				cr.custom_minimum_size = Vector2(22, 8)
				sw_r.add_child(cr)
			bv.add_child(sw_r)
			h.add_child(bv)
			UiTheme.attach_card_content(btn, h, 12, 10)
			UiTheme.bind_hover_juice(btn, sound, 1.015)
			btn.pressed.connect(func():
				if profile.unlock_skin(sid):
					_play_click()
					preview_map_requested.emit(profile.selected_map, profile.selected_race)
					refresh()
			)
			grid.add_child(btn)

	var tools := PanelContainer.new()
	UiTheme.apply_panel(tools, UiTheme.GOLD_DIM, 10, 12, 0, UiTheme.BG_PANEL)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	tools.add_child(th)

	var clip_cnt := sound.get_loaded_clip_count() if sound != null else 0
	var test_ann := Button.new()
	test_ann.text = "TEST ANNOUNCER VOICE (%d/21 CLIPS)" % clip_cnt
	test_ann.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_ann.custom_minimum_size = Vector2(0, 38)
	UiTheme.apply_button(test_ann, "cyan", UiTheme.CYAN)
	test_ann.pressed.connect(func():
		if sound != null:
			sound.play_test_announcer()
	)
	th.add_child(test_ann)

	var rep_btn := Button.new()
	var has_rep := ReplayManager.has_last_replay()
	rep_btn.text = "WATCH LAST MATCH REPLAY" if has_rep else "NO SAVED REPLAY YET"
	rep_btn.disabled = not has_rep
	rep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_btn.custom_minimum_size = Vector2(0, 38)
	UiTheme.apply_button(rep_btn, "default", UiTheme.CYAN)
	rep_btn.pressed.connect(func():
		_play_click()
		watch_replay_requested.emit()
	)
	th.add_child(rep_btn)

	var back := Button.new()
	back.text = "BACK TO PLAY"
	back.custom_minimum_size = Vector2(180, 38)
	UiTheme.apply_button(back, "gold", UiTheme.GOLD_DYN)
	back.pressed.connect(func():
		active_tab = "play"
		_play_click()
		refresh()
	)
	th.add_child(back)
	v.add_child(tools)

func _section_label(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", UiTheme.font_display)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	return l

func _labeled(txt: String, ctrl: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	box.add_child(l)
	box.add_child(ctrl)
	return box
