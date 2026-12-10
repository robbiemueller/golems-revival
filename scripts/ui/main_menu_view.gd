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

var _splash_root: Control
var _splash_prompt: Button
var _shell_root: Control
var _splash_pulse_t: float = 0.0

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
	if sound != null:
		sound.play_title_enter()
	refresh()
	if _shell_root != null:
		UiTheme.animate_fade_scale_in(_shell_root, 0.24)

func _process(delta: float) -> void:
	if visible and show_splash and _splash_prompt != null and is_instance_valid(_splash_prompt):
		_splash_pulse_t += delta
		var p := 0.88 + 0.12 * sin(_splash_pulse_t * 2.8)
		_splash_prompt.modulate = Color(1.0, 1.0, 1.0, p)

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
	UiTheme.apply_panel(bar, UiTheme.GOLD_DIM, 8, 5 if compact else 7, 0, Color(UiTheme.BG_RECESSED_DYN.r, UiTheme.BG_RECESSED_DYN.g, UiTheme.BG_RECESSED_DYN.b, 0.92))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4 if compact else 6)
	bar.add_child(h)

	var lbl := Label.new()
	lbl.text = "THEME" if compact else "UI THEME"
	lbl.add_theme_font_override("font", UiTheme.font_display)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN)
	h.add_child(lbl)

	for r_spec in RaceRegistry.RACES:
		var rid := str(r_spec["id"])
		var unlocked := profile.is_race_unlocked(rid)
		var is_cur := profile.selected_ui_theme == rid
		var rac: Color = r_spec["accent_color"]
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(28 if compact else 36, 26 if compact else 30)
		chip.tooltip_text = ("%s UI Theme (%s)" % [str(r_spec["short"]), str(r_spec["deity_name"])]) if unlocked else ("Locked: Unlock %s (%d VP) in Codex" % [str(r_spec["short"]), int(r_spec["cost_vp"])])
		UiTheme.apply_button(chip, "card_active" if is_cur else ("card" if unlocked else "ghost"), rac if unlocked else UiTheme.TEXT_MUTED)
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		var cr := TextureRect.new()
		cr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cr.custom_minimum_size = Vector2(16 if compact else 20, 16 if compact else 20)
		cr.texture = UiTheme.get_race_crest(rid) if unlocked else UiTheme.get_icon("ico_lock")
		cr.modulate = Color.WHITE if unlocked else Color(0.65, 0.70, 0.80, 0.8)
		ch.add_child(cr)
		UiTheme.attach_card_content(chip, ch, 2 if compact else 4, 2 if compact else 3)
		chip.pressed.connect(func():
			_play_click()
			if unlocked:
				profile.selected_ui_theme = rid
				profile.save_profile(steam_platform)
				var rmap := str(r_spec["map_id"])
				preview_map_requested.emit(rmap, rid)
				refresh()
			else:
				show_splash = false
				active_tab = "codex"
				_codex_selected_race = rid
				refresh()
		)
		h.add_child(chip)

	var auto_b := Button.new()
	auto_b.text = ("HUD: AUTO" if profile.auto_match_hud_theme else "HUD: FIXED") if compact else ("HUD: AUTO-MATCH" if profile.auto_match_hud_theme else "HUD: FIXED THEME")
	auto_b.tooltip_text = "Toggle whether in-game HUD automatically matches your drafted Race or keeps your chosen Opening UI Theme"
	auto_b.custom_minimum_size = Vector2(82 if compact else 142, 26 if compact else 28)
	auto_b.add_theme_font_size_override("font_size", 10 if compact else 11)
	UiTheme.apply_button(auto_b, "pill_active" if profile.auto_match_hud_theme else "pill", UiTheme.ACCENT_DYN)
	auto_b.pressed.connect(func():
		profile.auto_match_hud_theme = not profile.auto_match_hud_theme
		profile.save_profile(steam_platform)
		_play_click()
		refresh()
	)
	h.add_child(auto_b)
	return bar

func _build_splash_screen() -> void:
	UiTheme._ensure_fonts()
	_splash_root = Control.new()
	_splash_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_splash_root)

	# Full-bleed Painted Race Deity Splash Backdrop
	var theme_r := RaceRegistry.get_race(UiTheme.active_theme_race)
	var splash_tex := UiTheme.get_race_splash(UiTheme.active_theme_race)
	if splash_tex != null:
		var key_art := TextureRect.new()
		key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		key_art.texture = splash_tex
		key_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		key_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_splash_root.add_child(key_art)

	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.material = UiTheme.make_menu_vignette_material(true)
	vig.mouse_filter = Control.MOUSE_FILTER_STOP
	vig.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			dismiss_splash()
	)
	_splash_root.add_child(vig)

	# Left-Biased Monumental Obsidian Title Showcase (leaves Hero Golem framed cleanly on the right!)
	var hero_anchor := MarginContainer.new()
	hero_anchor.anchor_left = 0.05
	hero_anchor.anchor_right = 0.43
	hero_anchor.anchor_top = 0.14
	hero_anchor.anchor_bottom = 0.84
	hero_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(hero_anchor)

	var monolith_plaque := PanelContainer.new()
	monolith_plaque.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.apply_panel(monolith_plaque, UiTheme.GOLD_DIM, 14, 28, 3, Color(0.015, 0.022, 0.044, 0.80))
	hero_anchor.add_child(monolith_plaque)

	var center_v := VBoxContainer.new()
	center_v.alignment = BoxContainer.ALIGNMENT_CENTER
	center_v.add_theme_constant_override("separation", 14)
	center_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	monolith_plaque.add_child(center_v)

	var emb_row := CenterContainer.new()
	emb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_row.add_child(_build_crest_node(Vector2(134, 134)))
	center_v.add_child(emb_row)

	var title := Label.new()
	title.text = "GOLEMS\nREVIVAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.font_hero)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	title.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.96))
	title.add_theme_constant_override("outline_size", 5)
	center_v.add_child(title)

	var sub := Label.new()
	sub.text = "%s  •  %s" % [str(theme_r["name"]).to_upper(), str(theme_r["deity_name"]).to_upper()]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", UiTheme.font_display)
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UiTheme.ACCENT_BRIGHT_DYN)
	center_v.add_child(sub)

	center_v.add_child(UiTheme.make_divider())

	var btn_wrap := CenterContainer.new()
	btn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_prompt = Button.new()
	_splash_prompt.text = "ENTER SANCTUARY"
	_splash_prompt.custom_minimum_size = Vector2(300, 54)
	_splash_prompt.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_button(_splash_prompt, "gold", UiTheme.GOLD)
	_splash_prompt.material = UiTheme.make_sheen_material(UiTheme.GOLD_BRIGHT, 0.62, 2.8)
	UiTheme.bind_hover_juice(_splash_prompt, sound, 1.04)
	_splash_prompt.pressed.connect(dismiss_splash)
	btn_wrap.add_child(_splash_prompt)
	center_v.add_child(btn_wrap)

	var key_hint := Label.new()
	key_hint.text = "CLICK ANYWHERE OR PRESS ANY KEY TO CONTINUE"
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_hint.add_theme_font_override("font", UiTheme.font_mono)
	key_hint.add_theme_font_size_override("font_size", 11)
	key_hint.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	center_v.add_child(key_hint)

	# Bottom Footer Strip with Live Race UI Theme Switcher!
	var bot := HBoxContainer.new()
	bot.anchor_top = 1.0
	bot.anchor_bottom = 1.0
	bot.anchor_left = 0.0
	bot.anchor_right = 1.0
	bot.offset_left = 24
	bot.offset_right = -24
	bot.offset_top = -58
	bot.offset_bottom = -12
	bot.add_theme_constant_override("separation", 12)
	bot.add_child(_build_theme_switcher_bar(true))

	var sp_bot := Control.new()
	sp_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp_bot)

	var quit_b := Button.new()
	quit_b.text = "QUIT"
	quit_b.custom_minimum_size = Vector2(106, 36)
	UiTheme.apply_button(quit_b, "danger", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	bot.add_child(quit_b)
	_splash_root.add_child(bot)

func _build_client_shell() -> void:
	UiTheme._ensure_fonts()
	_shell_root = Control.new()
	_shell_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shell_root)

	# Directional Astral obsidian vignette leaving center-right clear for orbiting 3D Sanctuary
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.material = UiTheme.make_menu_vignette_material(false)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_shell_root.add_child(bg)

	var root_split := HBoxContainer.new()
	root_split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_split.add_theme_constant_override("separation", 0)
	_shell_root.add_child(root_split)

	# 1. LEFT MONUMENTAL HEXTECH NAVIGATION RAIL (matching ui_concept_1_astral_menu)
	root_split.add_child(_build_left_nav_rail())

	# 2. RIGHT MAIN CONTENT STAGE
	var stage_margin := MarginContainer.new()
	stage_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_margin.add_theme_constant_override("margin_left", 22)
	stage_margin.add_theme_constant_override("margin_right", 26)
	stage_margin.add_theme_constant_override("margin_top", 18)
	stage_margin.add_theme_constant_override("margin_bottom", 20)
	stage_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_split.add_child(stage_margin)

	var stage_v := VBoxContainer.new()
	stage_v.add_theme_constant_override("separation", 14)
	stage_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_margin.add_child(stage_v)

	# Top-Right Account & Valor Cluster
	stage_v.add_child(_build_account_cluster())

	var tab_host := Control.new()
	tab_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_v.add_child(tab_host)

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

func _build_left_nav_rail() -> PanelContainer:
	var rail := PanelContainer.new()
	rail.custom_minimum_size = Vector2(252, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.018, 0.025, 0.048, 0.94)
	sb.border_color = UiTheme.GOLD_DIM
	sb.border_width_right = 1
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 18
	sb.content_margin_bottom = 16
	rail.add_theme_stylebox_override("panel", sb)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rail.add_child(rv)

	# Brand Header inside Rail
	var brand_h := HBoxContainer.new()
	brand_h.add_theme_constant_override("separation", 10)
	brand_h.add_child(_build_crest_node(Vector2(50, 50)))
	var bt_v := VBoxContainer.new()
	bt_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bt_v.add_theme_constant_override("separation", 0)
	var t1 := Label.new()
	t1.text = "GOLEMS\nREVIVAL"
	t1.add_theme_font_override("font", UiTheme.font_hero)
	t1.add_theme_font_size_override("font_size", 19)
	t1.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	var t2 := Label.new()
	t2.text = "S%d • %s" % [profile.season_id, "STEAM" if (steam_platform != null and steam_platform.is_available()) else "ENET LAN"]
	t2.add_theme_font_size_override("font_size", 10)
	t2.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	bt_v.add_child(t1)
	bt_v.add_child(t2)
	brand_h.add_child(bt_v)
	rv.add_child(brand_h)

	rv.add_child(UiTheme.make_divider())

	# 5 Architectural Nav Buttons
	var lobby_lbl := "MULTIPLAYER ●" if (net_session != null and net_session.in_lobby) else "MULTIPLAYER"
	for tab_spec in [
		{"id": "play", "label": "PLAY"},
		{"id": "lobby", "label": lobby_lbl},
		{"id": "ladder", "label": "RANKED"},
		{"id": "codex", "label": "CODEX (%d/100)" % profile.unlocked_races.size()},
		{"id": "armory", "label": "ARMORY"},
	]:
		var tid: String = tab_spec["id"]
		var is_cur := active_tab == tid
		var tb := Button.new()
		tb.text = tab_spec["label"]
		tb.custom_minimum_size = Vector2(0, 44)
		tb.add_theme_font_size_override("font_size", 13)
		UiTheme.apply_button(tb, "nav_active" if is_cur else "nav", UiTheme.GOLD_DYN)
		UiTheme.bind_hover_juice(tb, sound, 1.02)
		tb.pressed.connect(func():
			active_tab = tid
			_play_click()
			refresh()
		)
		rv.add_child(tb)

	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(mid_sp)

	rv.add_child(UiTheme.make_divider())

	if ReplayManager.has_last_replay():
		var rep_b := Button.new()
		rep_b.text = "▶ WATCH REPLAY"
		rep_b.custom_minimum_size = Vector2(0, 34)
		UiTheme.apply_button(rep_b, "pill", UiTheme.CYAN)
		rep_b.pressed.connect(func():
			_play_click()
			watch_replay_requested.emit()
		)
		rv.add_child(rep_b)

	var util_h := HBoxContainer.new()
	util_h.add_theme_constant_override("separation", 6)

	var cfg_b := Button.new()
	cfg_b.text = "SETTINGS"
	cfg_b.tooltip_text = "Controls & Display Settings"
	cfg_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_b.custom_minimum_size = Vector2(0, 34)
	cfg_b.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(cfg_b, "default", UiTheme.GOLD_DYN)
	cfg_b.pressed.connect(func():
		_play_click()
		settings_requested.emit()
	)
	util_h.add_child(cfg_b)

	var mute_b := Button.new()
	mute_b.tooltip_text = "Toggle Sound"
	mute_b.icon = UiTheme.get_icon("ico_sound_off" if _is_muted else "ico_sound_on")
	mute_b.expand_icon = true
	mute_b.custom_minimum_size = Vector2(36, 34)
	UiTheme.apply_button(mute_b, "ghost", UiTheme.CYAN)
	mute_b.pressed.connect(func(): mute_toggled.emit())
	util_h.add_child(mute_b)

	var fs_b := Button.new()
	fs_b.tooltip_text = "Toggle Fullscreen"
	fs_b.icon = UiTheme.get_icon("ico_fullscreen")
	fs_b.expand_icon = true
	fs_b.custom_minimum_size = Vector2(36, 34)
	UiTheme.apply_button(fs_b, "ghost", UiTheme.CYAN)
	fs_b.pressed.connect(func():
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	util_h.add_child(fs_b)
	rv.add_child(util_h)

	var quit_b := Button.new()
	quit_b.text = "QUIT TO DESKTOP"
	quit_b.custom_minimum_size = Vector2(0, 34)
	quit_b.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(quit_b, "danger", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	rv.add_child(quit_b)

	return rail

func _build_account_cluster() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var map_spec := RaceRegistry.get_map(profile.selected_map)
	var map_badge := PanelContainer.new()
	UiTheme.apply_panel(map_badge, UiTheme.CYAN_DIM, 8, 7, 0, Color(0.025, 0.04, 0.075, 0.88))
	var mb_l := Label.new()
	mb_l.text = "● SANCTUARY: %s" % str(map_spec["planet"]).to_upper()
	mb_l.add_theme_font_override("font", UiTheme.font_display)
	mb_l.add_theme_font_size_override("font_size", 10)
	mb_l.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	map_badge.add_child(mb_l)
	h.add_child(map_badge)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp)

	h.add_child(_build_theme_switcher_bar(true))

	# Valor Points Plaque
	var vp_pill := PanelContainer.new()
	UiTheme.apply_panel(vp_pill, UiTheme.GOLD_DIM, 10, 7, 0, UiTheme.BG_PANEL)
	var vph := HBoxContainer.new()
	vph.add_theme_constant_override("separation", 6)
	vph.add_child(UiTheme.make_icon_rect("ico_vp", Vector2(18, 18)))
	var vp_lbl := Label.new()
	vp_lbl.text = "%d VP" % profile.valor_points
	vp_lbl.add_theme_font_override("font", UiTheme.font_mono)
	vp_lbl.add_theme_font_size_override("font_size", 13)
	vp_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	vph.add_child(vp_lbl)
	vp_pill.add_child(vph)
	h.add_child(vp_pill)

	# Commander Avatar + Title + Rank Plaque
	var rank_name := profile.get_rank_title()
	var rank_col := profile.get_rank_color()
	var rank_pill := PanelContainer.new()
	UiTheme.apply_panel(rank_pill, rank_col, 10, 6, 0, UiTheme.BG_PANEL)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 8)
	rh.add_child(UiTheme.make_avatar_badge(profile.equipped_avatar, profile.equipped_border, Vector2(28, 28), rank_col))
	var rlbl := Label.new()
	rlbl.text = "%s (%s) • %d MMR" % [profile.commander_name, profile.get_display_title(), profile.mmr]
	rlbl.add_theme_font_override("font", UiTheme.font_semibold)
	rlbl.add_theme_font_size_override("font_size", 12)
	rlbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	rh.add_child(rlbl)
	rank_pill.add_child(rh)
	h.add_child(rank_pill)
	return h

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
	}
	_play_click()
	start_match_requested.emit(cfg)

func _build_play_tab(parent: Container) -> void:
	var cur_r := RaceRegistry.get_race(profile.selected_race)
	var r_acc: Color = cur_r["accent_color"]

	# Upper Stage Showcase: floating left Active Faction Card leaving center-right open for 3D Sanctuary!
	var upper_stage := HBoxContainer.new()
	upper_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upper_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(upper_stage)

	var showcase := PanelContainer.new()
	showcase.custom_minimum_size = Vector2(412, 0)
	showcase.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	UiTheme.apply_panel(showcase, Color(r_acc.r, r_acc.g, r_acc.b, 0.78), 10, 14, 2, Color(0.016, 0.024, 0.046, 0.86))
	upper_stage.add_child(showcase)

	var sc_v := VBoxContainer.new()
	sc_v.add_theme_constant_override("separation", 8)
	showcase.add_child(sc_v)

	var sc_top := HBoxContainer.new()
	sc_top.add_theme_constant_override("separation", 12)
	sc_top.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(profile.selected_race, "deity"), Vector2(72, 72), r_acc, 8, true))
	var sc_hdr := VBoxContainer.new()
	sc_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_hdr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sc_hdr.add_theme_constant_override("separation", 2)
	var sc_tag := UiTheme.make_tag("ACTIVE FACTION • LV %d" % profile.get_race_level(profile.selected_race), UiTheme.GOLD_BRIGHT_DYN, Color(0.03, 0.05, 0.09, 0.92))
	var sc_name := Label.new()
	sc_name.text = str(cur_r["name"]).to_upper()
	sc_name.clip_text = true
	sc_name.add_theme_font_override("font", UiTheme.font_display)
	sc_name.add_theme_font_size_override("font_size", 16)
	sc_name.add_theme_color_override("font_color", r_acc.lightened(0.28))
	var sc_deity := Label.new()
	sc_deity.text = "%s • %s" % [str(cur_r["deity_name"]), str(cur_r["archetype"])]
	sc_deity.clip_text = true
	sc_deity.add_theme_font_size_override("font_size", 11)
	sc_deity.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	sc_hdr.add_child(sc_tag)
	sc_hdr.add_child(sc_name)
	sc_hdr.add_child(sc_deity)
	sc_top.add_child(sc_hdr)
	sc_v.add_child(sc_top)

	sc_v.add_child(UiTheme.make_divider(Color(r_acc.r, r_acc.g, r_acc.b, 0.25)))

	var sc_passive := Label.new()
	sc_passive.text = "DEITY PASSIVE — %s: %s" % [str(cur_r["deity_passive_name"]).to_upper(), str(cur_r["deity_passive_desc"])]
	sc_passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sc_passive.add_theme_font_size_override("font_size", 11)
	sc_passive.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	sc_v.add_child(sc_passive)

	var sc_trait := Label.new()
	sc_trait.text = "ARMY TRAIT — %s: %s" % [str(cur_r["trait_name"]).to_upper(), str(cur_r["trait_desc"])]
	sc_trait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sc_trait.add_theme_font_size_override("font_size", 11)
	sc_trait.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	sc_v.add_child(sc_trait)

	var sc_foot := HBoxContainer.new()
	sc_foot.add_theme_constant_override("separation", 8)
	var sc_matchup := Label.new()
	sc_matchup.text = str(cur_r["counter_summary"])
	sc_matchup.clip_text = true
	sc_matchup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_matchup.add_theme_font_size_override("font_size", 10)
	sc_matchup.add_theme_color_override("font_color", UiTheme.EMERALD)
	var codex_link := Button.new()
	codex_link.text = "CODEX DETAILS"
	codex_link.custom_minimum_size = Vector2(114, 26)
	codex_link.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button(codex_link, "pill", r_acc)
	codex_link.pressed.connect(func():
		active_tab = "codex"
		_codex_selected_race = profile.selected_race
		_play_click()
		refresh()
	)
	sc_foot.add_child(sc_matchup)
	sc_foot.add_child(codex_link)
	sc_v.add_child(sc_foot)

	var open_sky := Control.new()
	open_sky.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	upper_stage.add_child(open_sky)

	# Floating Bottom-Anchored Architectural Arena Loadout Dock
	var dock := PanelContainer.new()
	UiTheme.apply_panel(dock, UiTheme.GOLD_DIM, 10, 14, 2, Color(UiTheme.BG_PANEL_DYN.r, UiTheme.BG_PANEL_DYN.g, UiTheme.BG_PANEL_DYN.b, 0.90))
	parent.add_child(dock)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dock.add_child(v)

	# 1. Queue Cards + Homeworld Arena Row side by side
	var top_grid := HBoxContainer.new()
	top_grid.add_theme_constant_override("separation", 14)
	v.add_child(top_grid)

	var q_col_box := VBoxContainer.new()
	q_col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_col_box.add_theme_constant_override("separation", 6)
	q_col_box.add_child(_section_label("BATTLE QUEUE"))
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)
	for q_spec in [
		{"id": "casual", "name": "CASUAL ARENA", "sub": "8P Auto-Fill", "col": UiTheme.CYAN},
		{"id": "ranked", "name": "RANKED LADDER", "sub": "%d MMR • %s" % [profile.mmr, profile.get_rank_title()], "col": UiTheme.GOLD},
		{"id": "custom", "name": "CUSTOM LOBBY", "sub": "Friends & AI", "col": UiTheme.VIOLET},
	]:
		var qid: String = q_spec["id"]
		var qcol: Color = q_spec["col"]
		var active := _lobby_queue == qid
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 58)
		UiTheme.apply_button(qb, "card_active" if active else "card", qcol)
		var qv := VBoxContainer.new()
		qv.alignment = BoxContainer.ALIGNMENT_CENTER
		qv.add_theme_constant_override("separation", 1)
		var qt := Label.new()
		qt.text = q_spec["name"]
		qt.add_theme_font_override("font", UiTheme.font_display)
		qt.add_theme_font_size_override("font_size", 12)
		qt.add_theme_color_override("font_color", qcol.lightened(0.25) if active else UiTheme.TEXT_PRIMARY)
		var qs := Label.new()
		qs.text = q_spec["sub"]
		qs.add_theme_font_size_override("font_size", 10)
		qs.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		qv.add_child(qt)
		qv.add_child(qs)
		UiTheme.attach_card_content(qb, qv, 10, 6)
		UiTheme.bind_hover_juice(qb, sound, 1.02)
		qb.pressed.connect(func():
			_lobby_queue = qid
			_play_click()
			refresh()
		)
		q_row.add_child(qb)
	q_col_box.add_child(q_row)
	top_grid.add_child(q_col_box)

	var map_col_box := VBoxContainer.new()
	map_col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_col_box.add_theme_constant_override("separation", 6)
	map_col_box.add_child(_section_label("HOMEWORLD ARENA (8 WORLDS • 3D PREVIEW)"))
	var map_row := GridContainer.new()
	map_row.columns = 4
	map_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_row.add_theme_constant_override("h_separation", 6)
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
		mbtn.custom_minimum_size = Vector2(0, 44)
		mbtn.tooltip_text = "%s — %s (%s)" % [str(m_spec["planet"]), str(m_spec["name"]), str(m_spec["theme"])]
		UiTheme.apply_button(mbtn, "card_active" if active else "card", UiTheme.ACCENT_DYN)
		var mh := HBoxContainer.new()
		mh.add_theme_constant_override("separation", 4)
		mh.add_child(UiTheme.make_portrait_frame(UiTheme.get_map_portrait(mid), Vector2(30, 30), UiTheme.GOLD_DYN if active else UiTheme.BORDER_SUBTLE, 5))
		var mt_v := VBoxContainer.new()
		mt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mt_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mp_l := Label.new()
		mp_l.text = str(short_worlds.get(mid, str(m_spec["planet"]).to_upper()))
		mp_l.clip_text = true
		mp_l.add_theme_font_override("font", UiTheme.font_display)
		mp_l.add_theme_font_size_override("font_size", 10)
		mp_l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN if active else UiTheme.TEXT_PRIMARY)
		var mn_l := Label.new()
		mn_l.text = str(m_spec["name"])
		mn_l.clip_text = true
		mn_l.add_theme_font_size_override("font_size", 9)
		mn_l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		mt_v.add_child(mp_l)
		mt_v.add_child(mn_l)
		mh.add_child(mt_v)
		UiTheme.attach_card_content(mbtn, mh, 5, 4)
		UiTheme.bind_hover_juice(mbtn, sound, 1.02)
		mbtn.pressed.connect(func():
			profile.selected_map = mid
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
		)
		map_row.add_child(mbtn)
	map_col_box.add_child(map_row)
	top_grid.add_child(map_col_box)

	# 2. Active Faction Switcher + 4-Unit Portraits Strip
	var cur_r_dock := RaceRegistry.get_race(profile.selected_race)
	var r_acc_dock: Color = cur_r_dock["accent_color"]
	var race_inset := PanelContainer.new()
	UiTheme.apply_panel(race_inset, Color(r_acc_dock.r, r_acc_dock.g, r_acc_dock.b, 0.35), 8, 9, 0, UiTheme.BG_RECESSED)
	v.add_child(race_inset)

	var r_h := HBoxContainer.new()
	r_h.add_theme_constant_override("separation", 12)
	race_inset.add_child(r_h)

	var r_left := VBoxContainer.new()
	r_left.custom_minimum_size = Vector2(290, 0)
	r_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_left.add_theme_constant_override("separation", 4)
	r_left.add_child(_section_label("STARTING FACTION (%d UNLOCKED)" % profile.unlocked_races.size()))
	var race_opt := OptionButton.new()
	var sel_race_idx := 0
	for i in range(profile.unlocked_races.size()):
		var rid: String = profile.unlocked_races[i]
		var rs := RaceRegistry.get_race(rid)
		race_opt.add_item("%s — %s" % [str(rs["name"]), str(rs["archetype"])], i)
		if rid == profile.selected_race:
			sel_race_idx = i
	race_opt.selected = sel_race_idx
	race_opt.custom_minimum_size = Vector2(0, 32)
	race_opt.item_selected.connect(func(i: int):
		if i >= 0 and i < profile.unlocked_races.size():
			profile.selected_race = profile.unlocked_races[i]
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
	)
	r_left.add_child(race_opt)
	r_h.add_child(r_left)

	var ustrip := HBoxContainer.new()
	ustrip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ustrip.add_theme_constant_override("separation", 8)
	for us in cur_r_dock["units"]:
		var ucard := PanelContainer.new()
		ucard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(ucard, UiTheme.BORDER_SUBTLE, 7, 6, 0, UiTheme.BG_CARD)
		var uh := HBoxContainer.new()
		uh.add_theme_constant_override("separation", 8)
		uh.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(profile.selected_race, str(us["slot"])), Vector2(42, 42), r_acc_dock, 6))
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ut_top := HBoxContainer.new()
		ut_top.add_theme_constant_override("separation", 4)
		ut_top.add_child(UiTheme.make_keycap(str(us["hotkey"]), r_acc_dock))
		var un := Label.new()
		un.text = str(us["short"])
		un.clip_text = true
		un.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		un.add_theme_font_override("font", UiTheme.font_semibold)
		un.add_theme_font_size_override("font_size", 11)
		ut_top.add_child(un)
		uv.add_child(ut_top)
		var ur := Label.new()
		ur.text = str(us["role"]).capitalize()
		ur.add_theme_font_size_override("font_size", 10)
		ur.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		uv.add_child(ur)
		uh.add_child(uv)
		ucard.add_child(uh)
		ustrip.add_child(ucard)
	r_h.add_child(ustrip)

	# 3. Match Configuration Strip + Right-Anchored ENTER ARENA Primary CTA
	var cfg_row := HBoxContainer.new()
	cfg_row.add_theme_constant_override("separation", 10)
	v.add_child(cfg_row)

	var mode_opt := OptionButton.new()
	mode_opt.add_item("8-Player FFA", 0)
	mode_opt.add_item("2v2v2v2 Teams", 1)
	mode_opt.add_item("4v4 War", 2)
	mode_opt.selected = _sel_mode_idx
	mode_opt.item_selected.connect(func(i: int): _sel_mode_idx = i)
	cfg_row.add_child(_labeled("Match Format", mode_opt))

	var diff_opt := OptionButton.new()
	diff_opt.add_item("Relaxed AI", 0)
	diff_opt.add_item("Standard AI", 1)
	diff_opt.add_item("Brutal AI", 2)
	diff_opt.selected = _sel_diff_idx
	diff_opt.item_selected.connect(func(i: int): _sel_diff_idx = i)
	cfg_row.add_child(_labeled("AI Difficulty", diff_opt))

	var pace_opt := OptionButton.new()
	pace_opt.add_item("Standard (2:30)", 0)
	pace_opt.add_item("Fast Test (0:35)", 1)
	pace_opt.selected = _sel_pace_idx
	pace_opt.item_selected.connect(func(i: int): _sel_pace_idx = i)
	cfg_row.add_child(_labeled("Draft Pace", pace_opt))

	var sd_opt := OptionButton.new()
	var sd_opts := [[900, "15 Min"], [1200, "20 Min"], [1800, "30 Min"], [2700, "45 Min"], [0, "Off"]]
	var sd_sel := 2
	for si in range(sd_opts.size()):
		sd_opt.add_item(sd_opts[si][1], sd_opts[si][0])
		if int(sd_opts[si][0]) == _sel_sd_id:
			sd_sel = si
	sd_opt.selected = sd_sel
	sd_opt.item_selected.connect(func(i: int): _sel_sd_id = sd_opt.get_item_id(i))
	cfg_row.add_child(_labeled("Sudden Death", sd_opt))

	if _lobby_queue == "custom":
		var open_lobby_btn := Button.new()
		open_lobby_btn.text = "OPEN 8P LOBBY"
		open_lobby_btn.custom_minimum_size = Vector2(146, 36)
		open_lobby_btn.size_flags_vertical = Control.SIZE_SHRINK_END
		UiTheme.apply_button(open_lobby_btn, "cyan", UiTheme.CYAN)
		open_lobby_btn.pressed.connect(func():
			active_tab = "lobby"
			if net_session != null and not net_session.in_lobby:
				net_session.host_lobby(int(_join_port_txt), _lobby_private, profile, "custom")
			_play_click()
			refresh()
		)
		cfg_row.add_child(open_lobby_btn)

	var launch_b := Button.new()
	launch_b.text = "ENTER ARENA"
	launch_b.custom_minimum_size = Vector2(228, 48)
	launch_b.size_flags_vertical = Control.SIZE_SHRINK_END
	launch_b.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_button(launch_b, "gold", UiTheme.GOLD_DYN)
	launch_b.material = UiTheme.make_sheen_material(UiTheme.GOLD_BRIGHT_DYN, 0.58, 3.0)
	UiTheme.bind_hover_juice(launch_b, sound, 1.03)
	launch_b.pressed.connect(func(): _launch_current_config())
	cfg_row.add_child(launch_b)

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
	var hero_banner := PanelContainer.new()
	UiTheme.apply_panel(hero_banner, rank_col, 12, 16, 2, UiTheme.BG_PANEL)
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
		UiTheme.apply_panel(dp, dcol if is_cur else UiTheme.BORDER_SUBTLE, 8, 6, 2 if is_cur else 0, UiTheme.BG_PANEL if is_cur else UiTheme.BG_RECESSED)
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

	var lad_panel := PanelContainer.new()
	lad_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(lad_panel, UiTheme.GOLD_DIM, 10, 14, 2, UiTheme.BG_PANEL)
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

	var hist_panel := PanelContainer.new()
	hist_panel.custom_minimum_size = Vector2(400, 0)
	UiTheme.apply_panel(hist_panel, UiTheme.GOLD_DIM, 10, 14, 2, UiTheme.BG_PANEL)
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
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(body)

	var left_scrim := PanelContainer.new()
	left_scrim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scrim.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(left_scrim, UiTheme.GOLD_DIM, 12, 14, 2, Color(0.014, 0.020, 0.040, 0.88))
	body.add_child(left_scrim)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left_scrim.add_child(lv)

	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 8)
	for flt in [
		["all", "ALL RACES (%d)" % RaceRegistry.RACES.size()],
		["unlocked", "UNLOCKED (%d)" % profile.unlocked_races.size()],
		["locked", "LOCKED"],
	]:
		var fid: String = flt[0]
		var fb := Button.new()
		fb.text = flt[1]
		fb.custom_minimum_size = Vector2(0, 32)
		UiTheme.apply_button(fb, "pill_active" if _codex_filter == fid else "pill", UiTheme.CYAN)
		fb.pressed.connect(func():
			_codex_filter = fid
			_play_click()
			refresh()
		)
		f_row.add_child(fb)

	var note := Label.new()
	note.text = "Spend Valor Points (VP) to unlock Factions & Homeworlds."
	note.clip_text = true
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	f_row.add_child(note)
	lv.add_child(f_row)

	var grid_scroll := ScrollContainer.new()
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.add_child(grid_scroll)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid_scroll.add_child(grid)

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
		rb.custom_minimum_size = Vector2(210, 82)
		UiTheme.apply_button(rb, "card_active" if active else "card", rcol)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		rh.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(rid, "core"), Vector2(56, 56), rcol, 7))
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rv.add_theme_constant_override("separation", 2)
		var rnm := Label.new()
		rnm.text = str(r_spec["name"])
		rnm.clip_text = true
		rnm.add_theme_font_override("font", UiTheme.font_display)
		rnm.add_theme_font_size_override("font_size", 12)
		rnm.add_theme_color_override("font_color", rcol.lightened(0.25))
		var rar := Label.new()
		rar.text = str(r_spec["archetype"])
		rar.add_theme_font_size_override("font_size", 10)
		rar.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		var tag_txt := "LV %d/10" % profile.get_race_level(rid) if unlocked else "LOCKED • %d VP" % int(r_spec["cost_vp"])
		var rtg := UiTheme.make_tag(tag_txt, UiTheme.EMERALD if unlocked else UiTheme.GOLD_BRIGHT, Color(0.03, 0.05, 0.09, 0.9))
		rv.add_child(rnm)
		rv.add_child(rar)
		rv.add_child(rtg)
		rh.add_child(rv)
		UiTheme.attach_card_content(rb, rh, 10, 8)
		UiTheme.bind_hover_juice(rb, sound, 1.02)
		rb.pressed.connect(func():
			_codex_selected_race = rid
			_play_click()
			refresh()
		)
		grid.add_child(rb)

	var sel_r := RaceRegistry.get_race(_codex_selected_race)
	var sel_col: Color = sel_r["accent_color"]
	var is_un := profile.is_race_unlocked(_codex_selected_race)
	var det := PanelContainer.new()
	det.custom_minimum_size = Vector2(540, 0)
	UiTheme.apply_panel(det, UiTheme.GOLD_DIM, 12, 16, 2, UiTheme.BG_PANEL)
	body.add_child(det)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	det.add_child(dv)

	var rt_h := HBoxContainer.new()
	rt_h.add_theme_constant_override("separation", 10)
	rt_h.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(_codex_selected_race, "deity"), Vector2(56, 56), sel_col, 8, true))
	var rt_v := VBoxContainer.new()
	rt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rt := Label.new()
	rt.text = str(sel_r["name"]).to_upper()
	rt.add_theme_font_override("font", UiTheme.font_display)
	rt.add_theme_font_size_override("font_size", 18)
	rt.add_theme_color_override("font_color", sel_col.lightened(0.2))
	var hw := Label.new()
	hw.text = "Deity: %s  •  World: %s" % [str(sel_r["deity_name"]), str(sel_r["homeworld"])]
	hw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hw.add_theme_font_size_override("font_size", 11)
	hw.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	rt_v.add_child(rt)
	rt_v.add_child(hw)
	rt_h.add_child(rt_v)
	dv.add_child(rt_h)

	# 10-Level Race Mastery Progress Bar
	var rm_d := profile.get_race_mastery(_codex_selected_race)
	var m_lvl := int(rm_d.get("level", 0))
	var m_xp := int(rm_d.get("xp", 0))
	var next_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[mini(10, m_lvl + 1)]
	var prev_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[m_lvl]
	var m_lbl := Label.new()
	m_lbl.text = "RACE MASTERY LV %d/10  •  %d/%d XP  •  Next: %s" % [m_lvl, m_xp, next_xp, ("MAX AWAKENED" if m_lvl >= 10 else PlayerProfile.get_level_reward_label(m_lvl + 1, _codex_selected_race))]
	m_lbl.add_theme_font_size_override("font_size", 10)
	m_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT_DYN)
	dv.add_child(m_lbl)
	var m_bar := ProgressBar.new()
	m_bar.show_percentage = false
	m_bar.custom_minimum_size = Vector2(0, 6)
	m_bar.value = 100.0 if m_lvl >= 10 else clampf(float(m_xp - prev_xp) / maxf(1.0, float(next_xp - prev_xp)) * 100.0, 0.0, 100.0)
	UiTheme.set_progress_fill(m_bar, sel_col)
	dv.add_child(m_bar)

	var tr_p := PanelContainer.new()
	UiTheme.apply_panel(tr_p, UiTheme.GOLD_DIM, 8, 8, 0, UiTheme.BG_RECESSED)
	var tr := Label.new()
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr.text = "ARMY TRAIT — %s: %s\nDEITY PASSIVE — %s: %s\nCOUNTERS: %s" % [
		str(sel_r["trait_name"]).to_upper(), str(sel_r["trait_desc"]),
		str(sel_r["deity_passive_name"]).to_upper(), str(sel_r["deity_passive_desc"]),
		str(sel_r["counter_summary"]),
	]
	tr.add_theme_font_size_override("font_size", 11)
	tr.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	tr_p.add_child(tr)
	dv.add_child(tr_p)

	dv.add_child(_section_label("4-UNIT ROCK-PAPER-SCISSORS ROSTER"))
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 8)
	ugrid.add_theme_constant_override("v_separation", 6)
	for us in sel_r["units"]:
		var up := PanelContainer.new()
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(up, UiTheme.BORDER_SUBTLE, 7, 6, 0, UiTheme.BG_RECESSED)
		var uh := HBoxContainer.new()
		uh.add_theme_constant_override("separation", 8)
		uh.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(_codex_selected_race, str(us["slot"])), Vector2(40, 40), sel_col, 6))
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.add_theme_constant_override("separation", 1)
		var ul1 := Label.new()
		ul1.text = "[%s] %s" % [str(us["hotkey"]), str(us["name"])]
		ul1.add_theme_font_override("font", UiTheme.font_semibold)
		ul1.add_theme_font_size_override("font_size", 11)
		var ul2 := Label.new()
		ul2.text = "%s • %s" % [str(us["role"]).capitalize(), str(us["hint"])]
		ul2.add_theme_font_size_override("font_size", 10)
		ul2.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		uv.add_child(ul1)
		uv.add_child(ul2)
		uh.add_child(uv)
		up.add_child(uh)
		ugrid.add_child(up)
	dv.add_child(ugrid)

	dv.add_child(_section_label("FACTION CITADEL ARCHITECTURE"))
	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 8)
	for kind in ["core", "pylon", "mini_factory"]:
		var sp_spec := RaceRegistry.get_structure_spec(_codex_selected_race, kind)
		var sc := PanelContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(sc, UiTheme.BORDER_SUBTLE, 7, 6, 0, UiTheme.BG_RECESSED)
		var sch := HBoxContainer.new()
		sch.add_theme_constant_override("separation", 6)
		sch.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(_codex_selected_race, kind), Vector2(34, 34), sel_col, 5))
		var slb := Label.new()
		slb.text = str(sp_spec["name"])
		slb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slb.add_theme_font_size_override("font_size", 11)
		sch.add_child(slb)
		sc.add_child(sch)
		s_row.add_child(sc)
	dv.add_child(s_row)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	if is_un:
		var act_btn := Button.new()
		act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_btn.custom_minimum_size = Vector2(0, 42)
		var is_cur := profile.selected_race == _codex_selected_race
		act_btn.text = "✓ EQUIPPED FACTION" if is_cur else "EQUIP FOR ARENA"
		act_btn.disabled = is_cur
		UiTheme.apply_button(act_btn, "pill_active" if is_cur else "cyan", UiTheme.EMERALD if is_cur else UiTheme.CYAN)
		act_btn.pressed.connect(func():
			profile.selected_race = _codex_selected_race
			profile.selected_map = str(sel_r["map_id"])
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
		)
		act_row.add_child(act_btn)

		var thm_btn := Button.new()
		thm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		thm_btn.custom_minimum_size = Vector2(0, 42)
		var is_thm := profile.selected_ui_theme == _codex_selected_race
		thm_btn.text = "✓ ACTIVE UI SKIN" if is_thm else "EQUIP UI THEME"
		thm_btn.disabled = is_thm
		UiTheme.apply_button(thm_btn, "pill_active" if is_thm else "gold", UiTheme.GOLD_DYN)
		thm_btn.pressed.connect(func():
			profile.selected_ui_theme = _codex_selected_race
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(str(sel_r["map_id"]), _codex_selected_race)
			refresh()
		)
		act_row.add_child(thm_btn)
	else:
		var act_btn := Button.new()
		act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		act_btn.custom_minimum_size = Vector2(0, 42)
		var cost := int(sel_r["cost_vp"])
		act_btn.text = "UNLOCK FACTION & UI THEME (◈ %d VP)" % cost
		act_btn.disabled = profile.valor_points < cost
		UiTheme.apply_button(act_btn, "gold", UiTheme.GOLD_DYN)
		act_btn.pressed.connect(func():
			if profile.unlock_race(_codex_selected_race):
				_play_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				refresh()
		)
		act_row.add_child(act_btn)
	dv.add_child(act_row)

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

	var body_p := PanelContainer.new()
	body_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(body_p, UiTheme.BORDER_SUBTLE, 12, 12, 0, Color(UiTheme.BG_PANEL_DYN.r, UiTheme.BG_PANEL_DYN.g, UiTheme.BG_PANEL_DYN.b, 0.90))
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
