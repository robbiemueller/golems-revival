class_name MainMenuView
extends Control

signal start_match_requested(config: Dictionary)
signal preview_map_requested(map_id: String, race_id: String)
signal watch_replay_requested
signal mute_toggled

var profile: PlayerProfile
var net_session: NetSession
var steam_platform: SteamPlatform
var leaderboard: LeaderboardService
var sound: SoundManager

var active_tab: String = "play" # play, lobby, ladder, codex, armory
var show_splash: bool = true

var _codex_selected_race: String = "aetherian"
var _codex_filter: String = "all" # all, unlocked, locked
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
		var p := 0.80 + 0.20 * sin(_splash_pulse_t * 3.0)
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

	if show_splash:
		_build_splash_screen()
	else:
		_build_client_shell()

func _play_click() -> void:
	if sound != null:
		sound.play_ui_click()

func _build_splash_screen() -> void:
	UiTheme._ensure_fonts()
	_splash_root = Control.new()
	_splash_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_splash_root)

	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.material = UiTheme.make_menu_vignette_material(true)
	vig.mouse_filter = Control.MOUSE_FILTER_STOP
	vig.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed:
			dismiss_splash()
	)
	_splash_root.add_child(vig)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_root.add_child(center)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 14)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(stack)

	var emb_row := CenterContainer.new()
	emb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_row.add_child(UiTheme.MonolithEmblem.new(Vector2(118, 118), UiTheme.CYAN))
	stack.add_child(emb_row)

	var title := Label.new()
	title.text = "GOLEMS REVIVAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UiTheme.font_hero)
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	title.add_theme_constant_override("outline_size", 4)
	stack.add_child(title)

	var sub := Label.new()
	sub.text = "PRIMORDIAL ARENA  •  8-COMMANDER TACTICAL RTS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", UiTheme.font_display)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	stack.add_child(sub)

	var div_wrap := CenterContainer.new()
	div_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var div_bar := ColorRect.new()
	div_bar.color = Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.65)
	div_bar.custom_minimum_size = Vector2(360, 2)
	div_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_wrap.add_child(div_bar)
	stack.add_child(div_wrap)

	var btn_wrap := CenterContainer.new()
	btn_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_prompt = Button.new()
	_splash_prompt.text = "ENTER SANCTUARY"
	_splash_prompt.custom_minimum_size = Vector2(280, 50)
	_splash_prompt.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_button(_splash_prompt, "gold", UiTheme.GOLD)
	UiTheme.bind_hover_juice(_splash_prompt, sound, 1.04)
	_splash_prompt.pressed.connect(dismiss_splash)
	btn_wrap.add_child(_splash_prompt)
	stack.add_child(btn_wrap)

	var key_hint := Label.new()
	key_hint.text = "CLICK ANYWHERE OR PRESS ANY KEY TO CONTINUE"
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_hint.add_theme_font_override("font", UiTheme.font_mono)
	key_hint.add_theme_font_size_override("font_size", 11)
	key_hint.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	stack.add_child(key_hint)

	# Bottom bar
	var bot := HBoxContainer.new()
	bot.anchor_top = 1.0
	bot.anchor_bottom = 1.0
	bot.anchor_left = 0.0
	bot.anchor_right = 1.0
	bot.offset_left = 28
	bot.offset_right = -28
	bot.offset_top = -50
	bot.offset_bottom = -16
	var ver := Label.new()
	ver.text = "SEASON 1: AWAKENING  •  ROCK-PAPER-SCISSORS COUNTER WARFARE & HERO ASCENSION"
	ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	bot.add_child(ver)

	var quit_b := Button.new()
	quit_b.text = "QUIT TO DESKTOP"
	quit_b.custom_minimum_size = Vector2(140, 32)
	UiTheme.apply_button(quit_b, "ghost", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	bot.add_child(quit_b)
	_splash_root.add_child(bot)

func _build_client_shell() -> void:
	UiTheme._ensure_fonts()
	_shell_root = Control.new()
	_shell_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shell_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shell_root)

	# Directional obsidian vignette leaving center-right open for live 3D Sanctuary showcase
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.material = UiTheme.make_menu_vignette_material(false)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_shell_root.add_child(bg)

	var main_v := VBoxContainer.new()
	main_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_v.add_theme_constant_override("separation", 0)
	_shell_root.add_child(main_v)

	main_v.add_child(_build_top_nav_bar())

	var content_margin := MarginContainer.new()
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 24)
	content_margin.add_theme_constant_override("margin_right", 24)
	content_margin.add_theme_constant_override("margin_top", 14)
	content_margin.add_theme_constant_override("margin_bottom", 18)
	main_v.add_child(content_margin)

	match active_tab:
		"play":
			_build_play_tab(content_margin)
		"lobby":
			_build_lobby_tab(content_margin)
		"ladder":
			_build_ladder_tab(content_margin)
		"codex":
			_build_codex_tab(content_margin)
		_:
			_build_armory_tab(content_margin)

func _build_top_nav_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 62)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.040, 0.078, 0.94)
	sb.border_color = Color(0.24, 0.38, 0.62, 0.40)
	sb.border_width_bottom = 1
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	bar.add_theme_stylebox_override("panel", sb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)

	# Brand Crest + Title
	h.add_child(UiTheme.MonolithEmblem.new(Vector2(36, 36), UiTheme.CYAN))
	var brand_col := VBoxContainer.new()
	brand_col.add_theme_constant_override("separation", -2)
	brand_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := Label.new()
	title.text = "GOLEMS REVIVAL"
	title.add_theme_font_override("font", UiTheme.font_display)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	var sub := Label.new()
	sub.text = "SEASON %d • %s" % [profile.season_id, steam_platform.get_status_label() if steam_platform != null else "CLIENT READY"]
	sub.add_theme_font_size_override("font_size", 10)
	sub.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	brand_col.add_child(title)
	brand_col.add_child(sub)
	h.add_child(brand_col)

	var gap_l := Control.new()
	gap_l.custom_minimum_size = Vector2(18, 0)
	h.add_child(gap_l)

	# Primary Navigation Tabs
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
		tb.custom_minimum_size = Vector2(0, 42)
		tb.add_theme_font_size_override("font_size", 13)
		UiTheme.apply_button(tb, "tab_active" if is_cur else "tab", UiTheme.GOLD)
		tb.pressed.connect(func():
			active_tab = tid
			_play_click()
			refresh()
		)
		h.add_child(tb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)

	# Valor Points Pill
	var vp_pill := PanelContainer.new()
	UiTheme.apply_panel(vp_pill, UiTheme.GOLD_DIM, 16, 6, 0, Color(0.08, 0.06, 0.03, 0.90))
	var vp_lbl := Label.new()
	vp_lbl.text = "  ◈ %d VP  " % profile.valor_points
	vp_lbl.add_theme_font_override("font", UiTheme.font_mono)
	vp_lbl.add_theme_font_size_override("font_size", 12)
	vp_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	vp_pill.add_child(vp_lbl)
	h.add_child(vp_pill)

	# Commander Rank Pill
	var rank_name := profile.get_rank_title()
	var rank_col := profile.get_rank_color()
	var rank_pill := PanelContainer.new()
	UiTheme.apply_panel(rank_pill, Color(rank_col.r, rank_col.g, rank_col.b, 0.45), 16, 4, 0, Color(0.04, 0.06, 0.11, 0.92))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	rh.add_child(UiTheme.RankCrest.new(Vector2(24, 24), rank_name, rank_col))
	var rlbl := Label.new()
	rlbl.text = "%s • %d MMR  " % [profile.commander_name, profile.mmr]
	rlbl.add_theme_font_override("font", UiTheme.font_semibold)
	rlbl.add_theme_font_size_override("font_size", 12)
	rlbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	rh.add_child(rlbl)
	rank_pill.add_child(rh)
	h.add_child(rank_pill)

	if ReplayManager.has_last_replay():
		var rep_b := Button.new()
		rep_b.text = "▶ REPLAY"
		rep_b.custom_minimum_size = Vector2(0, 34)
		UiTheme.apply_button(rep_b, "pill", UiTheme.CYAN)
		rep_b.pressed.connect(func():
			_play_click()
			watch_replay_requested.emit()
		)
		h.add_child(rep_b)

	var mute_b := Button.new()
	mute_b.text = "MUTED" if _is_muted else "SFX ON"
	mute_b.custom_minimum_size = Vector2(68, 34)
	UiTheme.apply_button(mute_b, "ghost", UiTheme.CYAN)
	mute_b.pressed.connect(func():
		mute_toggled.emit()
	)
	h.add_child(mute_b)

	var fs_b := Button.new()
	fs_b.text = "⛶"
	fs_b.tooltip_text = "Toggle Fullscreen"
	fs_b.custom_minimum_size = Vector2(36, 34)
	UiTheme.apply_button(fs_b, "ghost", UiTheme.CYAN)
	fs_b.pressed.connect(func():
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	h.add_child(fs_b)

	var quit_b := Button.new()
	quit_b.text = "✕"
	quit_b.tooltip_text = "Quit Game"
	quit_b.custom_minimum_size = Vector2(36, 34)
	UiTheme.apply_button(quit_b, "danger", UiTheme.CRIMSON)
	quit_b.pressed.connect(func(): get_tree().quit())
	h.add_child(quit_b)

	return bar

func _build_play_tab(parent: Container) -> void:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 20)
	parent.add_child(split)

	# LEFT COLUMN: Modular Match Setup Dashboard (~770px)
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(790, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(left_panel, Color(0.26, 0.42, 0.68, 0.44), 12, 16, 2, Color(0.035, 0.055, 0.102, 0.94))
	split.add_child(left_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	left_panel.add_child(v)

	# 1. Queue Cards Row
	var q_hdr := _section_label("SELECT BATTLE QUEUE")
	v.add_child(q_hdr)
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	for q_spec in [
		{"id": "casual", "name": "CASUAL ARENA", "sub": "8P Auto-Fill • Zero MMR Risk", "col": UiTheme.CYAN},
		{"id": "ranked", "name": "RANKED LADDER", "sub": "%s • %d MMR" % [profile.get_rank_title(), profile.mmr], "col": UiTheme.GOLD},
		{"id": "custom", "name": "CUSTOM LOBBY", "sub": "Private Friends or AI Skirmish", "col": UiTheme.VIOLET},
	]:
		var qid: String = q_spec["id"]
		var qcol: Color = q_spec["col"]
		var active := _lobby_queue == qid
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 62)
		UiTheme.apply_button(qb, "card_active" if active else "card", qcol)

		var qv := VBoxContainer.new()
		qv.add_theme_constant_override("separation", 2)
		qv.alignment = BoxContainer.ALIGNMENT_CENTER
		var qt := Label.new()
		qt.text = q_spec["name"]
		qt.add_theme_font_override("font", UiTheme.font_display)
		qt.add_theme_font_size_override("font_size", 14)
		qt.add_theme_color_override("font_color", qcol.lightened(0.25) if active else UiTheme.TEXT_PRIMARY)
		var qs := Label.new()
		qs.text = q_spec["sub"]
		qs.add_theme_font_size_override("font_size", 11)
		qs.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		qv.add_child(qt)
		qv.add_child(qs)
		UiTheme.attach_card_content(qb, qv, 12, 8)
		UiTheme.bind_hover_juice(qb, sound, 1.02)
		qb.pressed.connect(func():
			_lobby_queue = qid
			_play_click()
			refresh()
		)
		q_row.add_child(qb)
	v.add_child(q_row)

	# 2. Homeworld Arena Portraits Row
	v.add_child(_section_label("HOMEWORLD ARENA MAP (LIVE 3D PREVIEW)"))
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 10)
	for m_spec in RaceRegistry.HOMEWORLD_MAPS:
		var mid: String = str(m_spec["id"])
		var active := profile.selected_map == mid
		var mbtn := Button.new()
		mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mbtn.custom_minimum_size = Vector2(0, 74)
		mbtn.tooltip_text = str(m_spec["theme"])
		UiTheme.apply_button(mbtn, "card_active" if active else "card", UiTheme.CYAN)

		var mh := HBoxContainer.new()
		mh.add_theme_constant_override("separation", 10)
		var mtex := UiTheme.get_map_portrait(mid)
		mh.add_child(UiTheme.make_portrait_frame(mtex, Vector2(54, 54), UiTheme.CYAN if active else UiTheme.BORDER_SUBTLE, 7))

		var mt_v := VBoxContainer.new()
		mt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mt_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mt_v.add_theme_constant_override("separation", 1)
		var mp_l := Label.new()
		mp_l.text = "MERIDIAN-IV" if mid == "meridian" else str(m_spec["planet"]).to_upper()
		mp_l.clip_text = true
		mp_l.add_theme_font_override("font", UiTheme.font_display)
		mp_l.add_theme_font_size_override("font_size", 13)
		mp_l.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT if active else UiTheme.TEXT_PRIMARY)
		var mn_l := Label.new()
		mn_l.text = str(m_spec["name"])
		mn_l.clip_text = true
		mn_l.add_theme_font_size_override("font_size", 11)
		mn_l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		mt_v.add_child(mp_l)
		mt_v.add_child(mn_l)
		mh.add_child(mt_v)
		UiTheme.attach_card_content(mbtn, mh, 10, 8)
		UiTheme.bind_hover_juice(mbtn, sound, 1.02)
		mbtn.pressed.connect(func():
			profile.selected_map = mid
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
		)
		map_row.add_child(mbtn)
	v.add_child(map_row)

	# 3. Faction & 4-Unit RPS Roster Showcase Card
	var cur_r := RaceRegistry.get_race(profile.selected_race)
	var r_acc: Color = cur_r["accent_color"]
	var race_card := PanelContainer.new()
	UiTheme.apply_panel(race_card, Color(r_acc.r, r_acc.g, r_acc.b, 0.42), 10, 12, 2, Color(0.045, 0.070, 0.132, 0.94))
	v.add_child(race_card)

	var rcv := VBoxContainer.new()
	rcv.add_theme_constant_override("separation", 8)
	race_card.add_child(rcv)

	var r_top := HBoxContainer.new()
	r_top.add_theme_constant_override("separation", 10)
	var r_hdr := VBoxContainer.new()
	r_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_hdr.add_theme_constant_override("separation", 2)
	var rl_lbl := Label.new()
	rl_lbl.text = "ACTIVE FACTION LOADOUT (%d UNLOCKED)" % profile.unlocked_races.size()
	rl_lbl.add_theme_font_override("font", UiTheme.font_display)
	rl_lbl.add_theme_font_size_override("font_size", 11)
	rl_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	r_hdr.add_child(rl_lbl)

	var race_opt := OptionButton.new()
	var sel_race_idx := 0
	for i in range(profile.unlocked_races.size()):
		var rid: String = profile.unlocked_races[i]
		var rs := RaceRegistry.get_race(rid)
		race_opt.add_item("%s — %s" % [str(rs["name"]), str(rs["archetype"])], i)
		if rid == profile.selected_race:
			sel_race_idx = i
	race_opt.selected = sel_race_idx
	race_opt.custom_minimum_size = Vector2(300, 34)
	race_opt.item_selected.connect(func(i: int):
		if i >= 0 and i < profile.unlocked_races.size():
			profile.selected_race = profile.unlocked_races[i]
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
	)
	r_hdr.add_child(race_opt)
	r_top.add_child(r_hdr)

	var trait_box := PanelContainer.new()
	trait_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(trait_box, Color(r_acc.r, r_acc.g, r_acc.b, 0.35), 8, 8, 0, Color(0.028, 0.044, 0.086, 0.90))
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 1)
	var tn := Label.new()
	tn.text = "TRAIT: %s" % str(cur_r["trait_name"]).to_upper()
	tn.add_theme_font_override("font", UiTheme.font_display)
	tn.add_theme_font_size_override("font_size", 11)
	tn.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	var td := Label.new()
	td.text = str(cur_r["trait_desc"])
	td.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	td.add_theme_font_size_override("font_size", 11)
	td.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	tv.add_child(tn)
	tv.add_child(td)
	trait_box.add_child(tv)
	r_top.add_child(trait_box)
	rcv.add_child(r_top)

	# 4-Unit Concept-Art Portrait Strip
	var ustrip := HBoxContainer.new()
	ustrip.add_theme_constant_override("separation", 8)
	for us in cur_r["units"]:
		var ucard := PanelContainer.new()
		ucard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(ucard, Color(r_acc.r, r_acc.g, r_acc.b, 0.30), 8, 6, 0, Color(0.032, 0.050, 0.098, 0.92))
		var uh := HBoxContainer.new()
		uh.add_theme_constant_override("separation", 8)
		var utex := UiTheme.get_unit_portrait(profile.selected_race, str(us["slot"]))
		uh.add_child(UiTheme.make_portrait_frame(utex, Vector2(46, 46), r_acc, 6))
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		uv.add_theme_constant_override("separation", 1)
		var ut_top := HBoxContainer.new()
		ut_top.add_theme_constant_override("separation", 4)
		ut_top.add_child(UiTheme.make_keycap(str(us["hotkey"]), r_acc))
		var un := Label.new()
		un.text = str(us["short"])
		un.add_theme_font_override("font", UiTheme.font_semibold)
		un.add_theme_font_size_override("font_size", 12)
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
	rcv.add_child(ustrip)

	# 4. Compact Match Rules Row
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
	var sd_opts := [[900, "15 Minutes"], [1200, "20 Minutes"], [1800, "30 Minutes"], [2700, "45 Minutes"], [0, "Off"]]
	var sd_sel := 2
	for si in range(sd_opts.size()):
		sd_opt.add_item(sd_opts[si][1], sd_opts[si][0])
		if int(sd_opts[si][0]) == _sel_sd_id:
			sd_sel = si
	sd_opt.selected = sd_sel
	sd_opt.item_selected.connect(func(i: int): _sel_sd_id = sd_opt.get_item_id(i))
	cfg_row.add_child(_labeled("Sudden Death", sd_opt))

	if _lobby_queue == "custom":
		var cust_row := HBoxContainer.new()
		cust_row.add_theme_constant_override("separation", 8)
		var priv_btn := Button.new()
		priv_btn.text = "Visibility: PRIVATE (Friends + AI)" if _lobby_private else "Visibility: PUBLIC (Auto-Fill)"
		priv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		priv_btn.custom_minimum_size = Vector2(0, 34)
		UiTheme.apply_button(priv_btn, "pill", UiTheme.VIOLET)
		priv_btn.pressed.connect(func():
			_lobby_private = not _lobby_private
			_play_click()
			refresh()
		)
		var open_lobby_btn := Button.new()
		open_lobby_btn.text = "OPEN 8-SLOT MULTIPLAYER LOBBY"
		open_lobby_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_lobby_btn.custom_minimum_size = Vector2(0, 34)
		UiTheme.apply_button(open_lobby_btn, "cyan", UiTheme.CYAN)
		open_lobby_btn.pressed.connect(func():
			active_tab = "lobby"
			if net_session != null and not net_session.in_lobby:
				net_session.host_lobby(int(_join_port_txt), _lobby_private, profile, "custom")
			_play_click()
			refresh()
		)
		cust_row.add_child(priv_btn)
		cust_row.add_child(open_lobby_btn)
		v.add_child(cust_row)

	var flex_sp := Control.new()
	flex_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(flex_sp)

	# 5. Primary Launch CTA
	var start_btn := Button.new()
	var q_txt := "PLAY RANKED MATCH" if _lobby_queue == "ranked" else ("LAUNCH CUSTOM SKIRMISH" if _lobby_queue == "custom" else "ENTER ARENA")
	var map_planet := str(RaceRegistry.get_map(profile.selected_map)["planet"]).to_upper()
	start_btn.text = "%s   •   %s ON %s" % [q_txt, str(cur_r["short"]).to_upper(), map_planet]
	start_btn.custom_minimum_size = Vector2(0, 54)
	start_btn.add_theme_font_size_override("font_size", 16)
	UiTheme.apply_button(start_btn, "gold", UiTheme.GOLD)
	UiTheme.bind_hover_juice(start_btn, sound, 1.015)
	start_btn.pressed.connect(func():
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
	)
	v.add_child(start_btn)

	# RIGHT COLUMN: Transparent 3D Showcase Window (only sleek floating badges at top/bottom!)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split.add_child(right_col)

	var map_spec := RaceRegistry.get_map(profile.selected_map)
	var top_badge := PanelContainer.new()
	UiTheme.apply_panel(top_badge, UiTheme.CYAN_DIM, 10, 10, 0, Color(0.03, 0.05, 0.095, 0.80))
	var tbv := VBoxContainer.new()
	tbv.add_theme_constant_override("separation", 2)
	var tb1 := Label.new()
	tb1.text = "● LIVE 3D HOMEWORLD  •  %s" % str(map_spec["planet"]).to_upper()
	tb1.add_theme_font_override("font", UiTheme.font_display)
	tb1.add_theme_font_size_override("font_size", 12)
	tb1.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	var tb2 := Label.new()
	tb2.text = "%s — %s" % [str(map_spec["name"]), str(map_spec["theme"])]
	tb2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tb2.add_theme_font_size_override("font_size", 11)
	tb2.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	tbv.add_child(tb1)
	tbv.add_child(tb2)
	top_badge.add_child(tbv)
	right_col.add_child(top_badge)

	var mid_open := Control.new()
	mid_open.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_open.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(mid_open)

	# Bottom-Right Equipped Hero & Hotkey Quick Reference Card
	var skin_spec := RaceRegistry.get_hero_skin(profile.selected_hero_skin)
	var hero_card := PanelContainer.new()
	UiTheme.apply_panel(hero_card, UiTheme.GOLD_DIM, 10, 10, 2, Color(0.032, 0.050, 0.095, 0.88))
	var hch := HBoxContainer.new()
	hch.add_theme_constant_override("separation", 10)
	var g_col: Color = skin_spec.get("glow_tint", UiTheme.CYAN)
	hch.add_child(UiTheme.make_portrait_frame(UiTheme.get_portrait("hero_golem"), Vector2(54, 54), g_col, 8))
	var hcv := VBoxContainer.new()
	hcv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hcv.add_theme_constant_override("separation", 2)
	var hct1 := Label.new()
	hct1.text = "HERO VESSEL: %s" % str(skin_spec["name"]).to_upper()
	hct1.add_theme_font_override("font", UiTheme.font_display)
	hct1.add_theme_font_size_override("font_size", 12)
	hct1.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	var hct2 := Label.new()
	hct2.text = "Controls: F1 Hero • F2 Army • F3 Citadel • Z/X/C/V Spawn • 1-4 Draft • ESC Menu"
	hct2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hct2.add_theme_font_size_override("font_size", 11)
	hct2.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	hcv.add_child(hct1)
	hcv.add_child(hct2)
	hch.add_child(hcv)
	hero_card.add_child(hch)
	right_col.add_child(hero_card)

func _build_lobby_tab(parent: Container) -> void:
	var panel := PanelContainer.new()
	UiTheme.apply_panel(panel, Color(0.28, 0.44, 0.72, 0.44), 12, 18, 2, Color(0.035, 0.055, 0.102, 0.95))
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
	var steam_str := steam_platform.get_status_label() if steam_platform != null else "ENet Direct / LAN Ready"
	hdr.add_child(UiTheme.make_tag(steam_str, UiTheme.CYAN_BRIGHT, Color(0.06, 0.16, 0.28, 0.90)))
	v.add_child(hdr)

	# Connection / Host / Join Bar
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
	ip_ed.custom_minimum_size = Vector2(160, 34)
	ip_ed.text_changed.connect(func(t: String): _join_ip_txt = t)
	conn_row.add_child(_labeled("Host IP Address", ip_ed))

	var port_ed := LineEdit.new()
	port_ed.text = _join_port_txt
	port_ed.custom_minimum_size = Vector2(90, 34)
	port_ed.text_changed.connect(func(t: String): _join_port_txt = t)
	conn_row.add_child(_labeled("UDP Port", port_ed))

	if net_session == null or not net_session.in_lobby:
		var h_priv := Button.new()
		h_priv.text = "HOST PRIVATE"
		h_priv.custom_minimum_size = Vector2(130, 38)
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
		h_pub.custom_minimum_size = Vector2(130, 38)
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
		j_btn.custom_minimum_size = Vector2(120, 38)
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
		inv_btn.custom_minimum_size = Vector2(140, 38)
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
		leave_btn.custom_minimum_size = Vector2(130, 38)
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
			UiTheme.apply_panel(slot_panel, pcol if st == "human" else UiTheme.BORDER_SUBTLE, 9, 8, 0, Color(0.045, 0.068, 0.125, 0.94))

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
			var race_short := str(RaceRegistry.get_race(r_id)["short"])
			mlbl.text = "%s  •  %d MMR" % [race_short, int(sl["mmr"])]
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
		act_btn.custom_minimum_size = Vector2(0, 50)
		act_btn.add_theme_font_size_override("font_size", 15)
		UiTheme.apply_button(act_btn, "gold", UiTheme.GOLD)
		if net_session.is_host:
			act_btn.text = "LAUNCH MULTIPLAYER MATCH (AUTO-FILL OPEN SLOTS WITH AI)"
			act_btn.pressed.connect(func(): net_session.host_launch_match())
		else:
			var is_r := bool(net_session.slots[net_session.local_slot].get("ready", false)) if net_session.local_slot < net_session.slots.size() else false
			act_btn.text = "UNREADY" if is_r else "READY UP FOR MATCH"
			act_btn.pressed.connect(func():
				net_session.update_my_slot(profile.selected_race, profile.selected_hero_skin, not is_r)
			)
		v.add_child(act_btn)
	else:
		var info_card := PanelContainer.new()
		info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(info_card, UiTheme.CYAN_DIM, 10, 18, 0, Color(0.03, 0.048, 0.092, 0.88))
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 8)
		info_card.add_child(iv)
		iv.add_child(_section_label("HOW ENET LOCKSTEP & STEAM LOBBIES WORK"))
		var guide := Label.new()
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.text = (
			"1. Click HOST PRIVATE or HOST PUBLIC above to open an 8-slot lockstep lobby on UDP Port %d.\n"
			+ "2. Share your IP address (or invite Steam Friends once GodotSteam is dropped into addons/godotsteam/).\n"
			+ "3. Friends enter Host IP & click JOIN IP to claim any open slot, pick their unlocked Faction, and Ready Up.\n"
			+ "4. Host configures the Arena Map, Team Format (FFA / 2v2v2v2 / 4v4), and Draft Pace, then launches!"
		) % NetSession.DEFAULT_PORT
		guide.add_theme_font_size_override("font_size", 13)
		guide.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
		iv.add_child(guide)
		v.add_child(info_card)

func _build_ladder_tab(parent: Container) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)

	var rank_name := profile.get_rank_title()
	var rank_col := profile.get_rank_color()
	var hero_banner := PanelContainer.new()
	UiTheme.apply_panel(hero_banner, rank_col, 12, 16, 2, Color(0.040, 0.062, 0.118, 0.95))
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

	# 8-Division Strip
	var div_row := HBoxContainer.new()
	div_row.add_theme_constant_override("separation", 6)
	for i in range(PlayerProfile.RANK_DIVISIONS.size() - 1, -1, -1):
		var d: Dictionary = PlayerProfile.RANK_DIVISIONS[i]
		var dcol: Color = d["color"]
		var is_cur := str(d["name"]) == rank_name
		var dp := PanelContainer.new()
		dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(dp, dcol if is_cur else UiTheme.BORDER_SUBTLE, 8, 6, 2 if is_cur else 0, Color(0.055, 0.085, 0.145, 0.94) if is_cur else Color(0.032, 0.048, 0.088, 0.85))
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

	# Left: Global Season 1 Top Commanders
	var lad_panel := PanelContainer.new()
	lad_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.apply_panel(lad_panel, UiTheme.CYAN_DIM, 10, 14, 2, Color(0.035, 0.055, 0.102, 0.94))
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
		UiTheme.apply_panel(rp, UiTheme.GOLD if is_me else Color(0.22, 0.30, 0.45, 0.25), 6, 6, 0, Color(0.11, 0.18, 0.28, 0.92) if is_me else Color(0.04, 0.062, 0.112, 0.85))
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
	lad_panel.add_child(lv)
	cols.add_child(lad_panel)

	# Right: Recent Match History
	var hist_panel := PanelContainer.new()
	hist_panel.custom_minimum_size = Vector2(430, 0)
	UiTheme.apply_panel(hist_panel, UiTheme.BORDER_SUBTLE, 10, 14, 2, Color(0.035, 0.055, 0.102, 0.94))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hv.add_child(_section_label("RECENT MATCH HISTORY"))
	var h_scroll := ScrollContainer.new()
	h_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var h_rows := VBoxContainer.new()
	h_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_rows.add_theme_constant_override("separation", 5)
	h_scroll.add_child(h_rows)
	hv.add_child(h_scroll)

	if profile.match_history.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No matches recorded yet.\nPlay Casual Arena or Ranked Ladder to log placements & MMR!"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		h_rows.add_child(empty_l)
	else:
		for mh in profile.match_history:
			var pl := int(mh.get("placement", 1))
			var tot := int(mh.get("total_players", 8))
			var q := str(mh.get("queue", "casual")).to_upper()
			var md := int(mh.get("mmr_delta", 0))
			var mp := PanelContainer.new()
			UiTheme.apply_panel(mp, UiTheme.EMERALD if pl == 1 else UiTheme.BORDER_SUBTLE, 7, 7, 0, Color(0.045, 0.068, 0.125, 0.90))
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
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	parent.add_child(v)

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
	note.text = "Earn Valor Points (VP) from every match to unlock new Races, Structures & Homeworlds."
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	f_row.add_child(note)
	v.add_child(f_row)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	# Left: Scrollable 2-Column Faction Grid
	var grid_scroll := ScrollContainer.new()
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(grid_scroll)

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
		rb.custom_minimum_size = Vector2(220, 82)
		UiTheme.apply_button(rb, "card_active" if active else "card", rcol)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		rh.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(rid, "core"), Vector2(58, 58), rcol, 7))
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rv.add_theme_constant_override("separation", 2)
		var rnm := Label.new()
		rnm.text = str(r_spec["name"])
		rnm.add_theme_font_override("font", UiTheme.font_display)
		rnm.add_theme_font_size_override("font_size", 13)
		rnm.add_theme_color_override("font_color", rcol.lightened(0.25))
		var rar := Label.new()
		rar.text = str(r_spec["archetype"])
		rar.add_theme_font_size_override("font_size", 11)
		rar.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		var tag_txt := "UNLOCKED" if unlocked else "LOCKED • %d VP" % int(r_spec["cost_vp"])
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

	# Right: Faction Dossier with Units & Structures
	var sel_r := RaceRegistry.get_race(_codex_selected_race)
	var sel_col: Color = sel_r["accent_color"]
	var is_un := profile.is_race_unlocked(_codex_selected_race)
	var det := PanelContainer.new()
	det.custom_minimum_size = Vector2(560, 0)
	UiTheme.apply_panel(det, Color(sel_col.r, sel_col.g, sel_col.b, 0.50), 12, 16, 3, Color(0.035, 0.055, 0.105, 0.95))
	body.add_child(det)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	det.add_child(dv)

	var rt := Label.new()
	rt.text = str(sel_r["name"]).to_upper()
	rt.add_theme_font_override("font", UiTheme.font_display)
	rt.add_theme_font_size_override("font_size", 20)
	rt.add_theme_color_override("font_color", sel_col.lightened(0.2))
	dv.add_child(rt)

	var hw := Label.new()
	hw.text = "%s  •  Homeworld: %s" % [str(sel_r["archetype"]), str(sel_r["homeworld"])]
	hw.add_theme_font_size_override("font_size", 12)
	hw.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	dv.add_child(hw)

	var lore := Label.new()
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.text = str(sel_r["lore"])
	lore.add_theme_font_size_override("font_size", 12)
	lore.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	dv.add_child(lore)

	var tr_p := PanelContainer.new()
	UiTheme.apply_panel(tr_p, UiTheme.GOLD_DIM, 8, 8, 0, Color(0.04, 0.06, 0.11, 0.9))
	var tr := Label.new()
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr.text = "RACIAL TRAIT — %s: %s" % [str(sel_r["trait_name"]).to_upper(), str(sel_r["trait_desc"])]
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
		UiTheme.apply_panel(up, Color(sel_col.r, sel_col.g, sel_col.b, 0.28), 7, 6, 0, Color(0.045, 0.068, 0.125, 0.92))
		var uh := HBoxContainer.new()
		uh.add_theme_constant_override("separation", 8)
		uh.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(_codex_selected_race, str(us["slot"])), Vector2(42, 42), sel_col, 6))
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.add_theme_constant_override("separation", 1)
		var ul1 := Label.new()
		ul1.text = "[%s] %s" % [str(us["hotkey"]), str(us["name"])]
		ul1.add_theme_font_override("font", UiTheme.font_semibold)
		ul1.add_theme_font_size_override("font_size", 12)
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
		UiTheme.apply_panel(sc, UiTheme.BORDER_SUBTLE, 7, 6, 0, Color(0.04, 0.06, 0.115, 0.9))
		var sch := HBoxContainer.new()
		sch.add_theme_constant_override("separation", 6)
		sch.add_child(UiTheme.make_portrait_frame(UiTheme.get_structure_portrait(_codex_selected_race, kind), Vector2(36, 36), sel_col, 5))
		var slb := Label.new()
		slb.text = str(sp_spec["name"])
		slb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slb.add_theme_font_size_override("font_size", 11)
		sch.add_child(slb)
		sc.add_child(sch)
		s_row.add_child(sc)
	dv.add_child(s_row)

	var act_btn := Button.new()
	act_btn.custom_minimum_size = Vector2(0, 44)
	act_btn.add_theme_font_size_override("font_size", 14)
	if is_un:
		var is_cur := profile.selected_race == _codex_selected_race
		act_btn.text = "CURRENTLY SELECTED FACTION" if is_cur else "EQUIP FACTION FOR ARENA"
		act_btn.disabled = is_cur
		UiTheme.apply_button(act_btn, "cyan", UiTheme.CYAN)
		act_btn.pressed.connect(func():
			profile.selected_race = _codex_selected_race
			profile.selected_map = str(sel_r["map_id"])
			profile.save_profile(steam_platform)
			_play_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			refresh()
		)
	else:
		var cost := int(sel_r["cost_vp"])
		act_btn.text = "UNLOCK FACTION (◈ %d VP)" % cost
		act_btn.disabled = profile.valor_points < cost
		UiTheme.apply_button(act_btn, "gold", UiTheme.GOLD)
		act_btn.pressed.connect(func():
			if profile.unlock_race(_codex_selected_race):
				_play_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				refresh()
		)
	dv.add_child(act_btn)

func _build_armory_tab(parent: Container) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	parent.add_child(v)

	v.add_child(_section_label("PRIMORDIAL HERO GOLEM VESSELS (ZERO PAY-TO-WIN COSMETICS)"))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)

	for sk in RaceRegistry.HERO_SKINS:
		var sid: String = str(sk["id"])
		var unlocked := profile.is_skin_unlocked(sid)
		var equipped := profile.selected_hero_skin == sid
		var cost := int(sk["cost_vp"])
		var glow_col: Color = sk.get("glow_tint", UiTheme.CYAN)
		var arm_col: Color = sk.get("armor_tint", UiTheme.CYAN)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 120)
		btn.disabled = (not unlocked and profile.valor_points < cost) or equipped
		UiTheme.apply_button(btn, "card_active" if equipped else "card", glow_col)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.add_child(UiTheme.make_portrait_frame(UiTheme.get_portrait("hero_golem"), Vector2(88, 88), glow_col, 10))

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
		nm.add_theme_font_size_override("font_size", 15)
		nm.add_theme_color_override("font_color", glow_col.lightened(0.25))
		top_r.add_child(nm)
		var status_txt := "EQUIPPED" if equipped else ("EQUIP" if unlocked else "UNLOCK • %d VP" % cost)
		var st_col := UiTheme.EMERALD if equipped else (UiTheme.CYAN_BRIGHT if unlocked else UiTheme.GOLD_BRIGHT)
		top_r.add_child(UiTheme.make_tag(status_txt, st_col, Color(0.03, 0.05, 0.09, 0.92)))
		bv.add_child(top_r)

		var ds := Label.new()
		ds.text = str(sk["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 12)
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
		UiTheme.attach_card_content(btn, h, 14, 12)
		UiTheme.bind_hover_juice(btn, sound, 1.015)
		btn.pressed.connect(func():
			if profile.unlock_skin(sid):
				_play_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				refresh()
		)
		grid.add_child(btn)

	# Bottom Audio & Replay Theater Strip
	var tools := PanelContainer.new()
	UiTheme.apply_panel(tools, UiTheme.BORDER_SUBTLE, 10, 12, 0, Color(0.035, 0.055, 0.102, 0.94))
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	tools.add_child(th)

	var clip_cnt := sound.get_loaded_clip_count() if sound != null else 0
	var test_ann := Button.new()
	test_ann.text = "TEST ANNOUNCER VOICE (%d/21 CLIPS)" % clip_cnt
	test_ann.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_ann.custom_minimum_size = Vector2(0, 40)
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
	rep_btn.custom_minimum_size = Vector2(0, 40)
	UiTheme.apply_button(rep_btn, "default", UiTheme.CYAN)
	rep_btn.pressed.connect(func():
		_play_click()
		watch_replay_requested.emit()
	)
	th.add_child(rep_btn)

	var back := Button.new()
	back.text = "BACK TO PLAY"
	back.custom_minimum_size = Vector2(180, 40)
	UiTheme.apply_button(back, "gold", UiTheme.GOLD)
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
	l.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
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
