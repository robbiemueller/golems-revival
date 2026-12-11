class_name GameHud
extends CanvasLayer

signal start_match_requested(config: Dictionary)
signal preview_map_requested(map_id: String, race_id: String)
signal watch_replay_requested(use_current_match: bool)
signal replay_speed_changed(speed: float)
signal exit_replay_requested
signal pause_toggled
signal mute_toggled
signal return_to_menu_requested
signal pause_menu_changed(is_open: bool)
signal sandbox_map_switch_requested(map_id: String, race_id: String)
signal sandbox_speed_changed(mult: float)
signal victory_cinematic_started(summary: Dictionary)
signal victory_cinematic_finished
signal spectate_speed_changed(mult: float)

var sim: GolemSim
var cam_ctrl: RtsCameraController
var sound: SoundManager
var profile: PlayerProfile
var net_session: NetSession
var steam_platform: SteamPlatform
var leaderboard: LeaderboardService

var _root: Control
var _hud_root: Control
var _main_menu: MainMenuView
var _race_draft: RaceDraftView
var _first_launch_splash: bool = true

# Top-Left System & Telemetry
var _perf_lbl: Label
var _net_lbl: Label
var _lock_btn: Button
var _pause_btn: Button
var _dev_btn: Button
var _mute_btn: Button
var _sandbox_panel: SandboxPanel

# Top-Center Match Keystone & Feed
var _clock_lbl: Label
var _mode_map_lbl: Label
var _draft_lbl: Label
var _draft_next_bar: ProgressBar
var _citadel_lbl: Label
var _sd_lbl: Label
var _banner_panel: PanelContainer
var _banner_head: Label
var _banner_sub: Label
var _banner_timer: float = 0.0
var _feed_vbox: VBoxContainer
var _feed_items: Array[Dictionary] = []

# Prep Briefing Cards
var _prep_panel: PanelContainer
var _prep_title: Label
var _prep_timer_lbl: Label
var _prep_cards: Dictionary = {}

# Top-Right Scoreboard
var _lb_rows_box: VBoxContainer
var _lb_collapsed: bool = false
var _lb_toggle_btn: Button
var _last_lb_hash: String = ""

# Bottom-Left Astrolabe Radar
var _minimap: MinimapControl
var _minimap_hint_lbl: Label

# Floating Tactical Strip (Control Groups + Selection Filters) & Enemy Inspect Card
var _cg_panel: PanelContainer
var _cg_box: HBoxContainer
var _sel_panel: PanelContainer
var _sel_filter_box: HBoxContainer
var _last_tactical_sig: String = ""
var _enemy_panel: PanelContainer
var _enemy_portrait_tex: TextureRect
var _enemy_title_lbl: Label
var _enemy_sub_lbl: Label
var _enemy_hp_bar: ProgressBar
var _enemy_sh_bar: ProgressBar
var _enemy_stats_lbl: Label
var _enemy_cards_lbl: Label

# Bottom-Center Stepped Command Console
var _essence_lbl: Label
var _kills_lbl: Label
var _sel_lbl: Label
var _tier_lbl: Label
var _tier_bar: ProgressBar
var _hero_card_btn: Button
var _hero_portrait_tex: TextureRect
var _hero_title_lbl: Label
var _hero_hp_bar: ProgressBar
var _hero_sh_bar: ProgressBar
var _hero_stats_lbl: Label
var _spawn_cards: Dictionary = {}
var _spawn_interval_cache: Dictionary = {"blade": 5.4, "hound": 5.0, "ember": 5.6, "bolt": 5.3}

# Bottom-Right Monolith Forge
var _upg_cards: Dictionary = {}

# Tarot Ascension Draft Showcase
var _draft_layer: ColorRect
var _draft_title_lbl: Label
var _draft_timer_lbl: Label
var _draft_timer_bar: ProgressBar
var _draft_status_lbl: Label
var _draft_cards_box: HBoxContainer
var _draft_reroll_btn: Button
var _draft_rendered_sig: String = ""
var _draft_ui_open: bool = false

# Pause Menu, Settings Modal, Victory Screen, Replay Bar & Top-Layer Crosshair
var _pause_layer: ColorRect
var _pause_sim_btn: Button
var _pause_lock_btn: Button
var _pause_mute_btn: Button
var _settings_layer: ColorRect
var _settings_widgets: Array[Dictionary] = []
var _victory_layer: ColorRect
var _eliminated_layer: ColorRect
var _replay_bar: PanelContainer
var _replay_speed_btns: Dictionary = {}
var _spectate_bar: PanelContainer
var _spectate_speed_btns: Dictionary = {}
var _spectate_follow_lbl: Label
var _console_root: Control
var _forge_root: Control
var _crosshair_overlay: Control

var _victory_shown: bool = false
var _cinematic_active: bool = false
var _cinematic_timer: float = 0.0
var _cinematic_summary: Dictionary = {}
var _eliminated_modal_shown: bool = false
var _is_spectating: bool = false
var _spectate_follow_pid: int = -1
var _match_recorded: bool = false
var _recorded_reward: Dictionary = {}
var _net_bound: bool = false
var _is_muted: bool = false
var _built_hud_theme: String = "aetherian"

func _ready() -> void:
	_build_ui()

func bind(
	p_sim: GolemSim,
	p_cam: RtsCameraController,
	p_sound: SoundManager,
	p_profile: PlayerProfile = null,
	p_net: NetSession = null,
	p_steam: SteamPlatform = null,
	p_ladder: LeaderboardService = null
) -> void:
	sim = p_sim
	cam_ctrl = p_cam
	sound = p_sound
	if p_profile != null:
		profile = p_profile
	elif profile == null:
		profile = PlayerProfile.new()
	if p_net != null:
		net_session = p_net
	if p_steam != null:
		steam_platform = p_steam
	if p_ladder != null:
		leaderboard = p_ladder

	if _main_menu != null:
		_main_menu.setup(profile, net_session, steam_platform, leaderboard, sound)

	if net_session != null and not _net_bound:
		_net_bound = true
		net_session.lobby_updated.connect(func():
			if _main_menu != null and _main_menu.visible and _main_menu.active_tab == "lobby":
				_main_menu.refresh()
		)
		net_session.lobby_error.connect(func(msg: String):
			show_banner("LOBBY NOTICE", msg)
			if _main_menu != null and _main_menu.visible and _main_menu.active_tab == "lobby":
				_main_menu.refresh()
		)
		net_session.race_draft_updated.connect(func(st: Dictionary):
			if bool(st.get("active", false)) and _race_draft != null:
				if _main_menu != null:
					_main_menu.visible = false
				_race_draft.open_network_draft(net_session, profile, sound)
				_race_draft.apply_network_state(st)
		)
		net_session.race_draft_cancelled.connect(func():
			if _race_draft != null:
				_race_draft.visible = false
			if _main_menu != null:
				_main_menu.visible = true
				_main_menu.refresh()
		)

	_minimap.sim = sim
	_minimap.cam_ctrl = cam_ctrl
	if cam_ctrl != null:
		cam_ctrl.minimap_ref = _minimap
		if not cam_ctrl.minimap_ping_requested.is_connected(_on_minimap_ping_requested):
			cam_ctrl.minimap_ping_requested.connect(_on_minimap_ping_requested)
	if _crosshair_overlay != null:
		_crosshair_overlay.set("cam_ctrl", cam_ctrl)
	_sync_hud_theme_skin()
	_victory_shown = false
	_cinematic_active = false
	_cinematic_timer = 0.0
	_cinematic_summary.clear()
	_eliminated_modal_shown = false
	_is_spectating = false
	_spectate_follow_pid = -1
	_match_recorded = false
	_recorded_reward.clear()
	_draft_ui_open = false
	_draft_rendered_sig = ""
	if _draft_layer != null:
		_draft_layer.visible = false
	if _victory_layer != null:
		_victory_layer.visible = false
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	if _spectate_bar != null:
		_spectate_bar.visible = false
	if _console_root != null:
		_console_root.visible = true
	if _forge_root != null:
		_forge_root.visible = true
	if _pause_layer != null:
		_pause_layer.visible = false
	if _settings_layer != null:
		_settings_layer.visible = false
	if _pause_btn != null:
		_pause_btn.disabled = sim.is_networked
	if _dev_btn != null:
		_dev_btn.visible = (sim != null and not sim.is_networked and not sim.is_replay)
	if _sandbox_panel != null:
		_sandbox_panel.bind(sim, cam_ctrl, sound)
	_last_lb_hash = ""
	_last_tactical_sig = ""
	_feed_items.clear()
	_refresh_feed()
	_refresh_race_visuals()
	_sync_tactical_strip()
	_refresh_enemy_inspect()
	_sync_settings_labels()

func is_title_screen_visible() -> bool:
	return _main_menu != null and _main_menu.is_splash_visible()

func is_main_menu_visible() -> bool:
	return _main_menu != null and _main_menu.visible

func dismiss_title_screen() -> void:
	if _main_menu != null:
		_main_menu.dismiss_splash()

func show_launch_modal() -> void:
	_victory_shown = false
	_cinematic_active = false
	_eliminated_modal_shown = false
	_is_spectating = false
	_draft_ui_open = false
	if _race_draft != null:
		_race_draft.visible = false
	if _hud_root != null:
		_hud_root.visible = false
	if _pause_layer != null:
		_pause_layer.visible = false
	if _victory_layer != null:
		_victory_layer.visible = false
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	if _draft_layer != null:
		_draft_layer.visible = false
	if _main_menu != null:
		_main_menu.setup(profile, net_session, steam_platform, leaderboard, sound)
		_main_menu.open_menu(_first_launch_splash)
		_first_launch_splash = false
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)
		cam_ctrl.set_menu_orbit(true)

func hide_modal_for_network_start() -> void:
	on_match_started()

func on_match_started() -> void:
	_sync_hud_theme_skin()
	if _main_menu != null:
		_main_menu.visible = false
	if _race_draft != null:
		_race_draft.visible = false
	if _pause_layer != null:
		_pause_layer.visible = false
	if _victory_layer != null:
		_victory_layer.visible = false
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	if _spectate_bar != null:
		_spectate_bar.visible = false
	if _console_root != null:
		_console_root.visible = true
	if _forge_root != null:
		_forge_root.visible = true
	_cinematic_active = false
	_is_spectating = false
	_eliminated_modal_shown = false
	if _hud_root != null:
		_hud_root.visible = true
	if cam_ctrl != null:
		cam_ctrl.set_menu_orbit(false)
		cam_ctrl.set_modal_open(false)
	if _sandbox_panel != null and sim != null:
		_sandbox_panel.visible = sim.is_sandbox
		if sim.is_sandbox:
			_sandbox_panel.bind(sim, cam_ctrl, sound)
	if _dev_btn != null and sim != null:
		_dev_btn.visible = not sim.is_networked and not sim.is_replay
		UiTheme.apply_button(_dev_btn, "pill_active" if (_sandbox_panel != null and _sandbox_panel.visible) else "nav_frameless", UiTheme.EMERALD)

func toggle_sandbox_panel() -> void:
	if _sandbox_panel == null or sim == null or sim.is_networked or sim.is_replay:
		return
	if (_main_menu != null and _main_menu.visible) or (_victory_layer != null and _victory_layer.visible):
		return
	_sandbox_panel.visible = not _sandbox_panel.visible
	if _sandbox_panel.visible:
		_sandbox_panel.bind(sim, cam_ctrl, sound)
	elif cam_ctrl != null and cam_ctrl.cursor_mode == "sandbox_spawn":
		cam_ctrl.cursor_mode = "normal"
	if _dev_btn != null:
		UiTheme.apply_button(_dev_btn, "pill_active" if _sandbox_panel.visible else "nav_frameless", UiTheme.EMERALD)
	if sound != null:
		sound.play_ui_click()

func handle_sandbox_ground_click(world_pos: Vector2) -> void:
	if _sandbox_panel != null:
		_sandbox_panel.handle_ground_click(world_pos)

func _sync_hud_theme_skin() -> void:
	var target_race := profile.selected_ui_theme if profile != null else "aetherian"
	if sim != null and profile != null and profile.auto_match_hud_theme and sim.human_slot < sim.players.size():
		target_race = sim.players[sim.human_slot].race_id
	if profile != null and not profile.is_race_unlocked(target_race) and not (profile.auto_match_hud_theme):
		target_race = "aetherian"
	if target_race == _built_hud_theme and UiTheme.active_theme_race == target_race:
		return
	UiTheme.apply_race_theme(target_race)
	_built_hud_theme = target_race
	if _root != null:
		_root.theme = UiTheme.get_global_theme()
	if _hud_root != null:
		var was_sb_open := (_sandbox_panel != null and _sandbox_panel.visible)
		for ch in _hud_root.get_children():
			ch.queue_free()
		_spawn_cards.clear()
		_prep_cards.clear()
		_upg_cards.clear()
		_replay_speed_btns.clear()
		_spectate_speed_btns.clear()
		_build_hud_top_bars()
		_build_hud_prep_briefing()
		_build_hud_scoreboard()
		_build_hud_minimap_dock()
		_build_hud_command_console()
		_build_hud_tactical_strip()
		_build_hud_forge_dock()
		_build_hud_enemy_inspect()
		_build_replay_bar()
		_build_spectate_bar()
		_build_sandbox_panel()
		if _is_spectating:
			if _console_root != null:
				_console_root.visible = false
			if _forge_root != null:
				_forge_root.visible = false
			if _spectate_bar != null:
				_spectate_bar.visible = true
		if _sandbox_panel != null:
			_sandbox_panel.visible = was_sb_open
			_sandbox_panel.bind(sim, cam_ctrl, sound)
		if _dev_btn != null and sim != null:
			_dev_btn.visible = not sim.is_networked and not sim.is_replay
			UiTheme.apply_button(_dev_btn, "pill_active" if was_sb_open else "nav_frameless", UiTheme.EMERALD)
		if _minimap != null:
			_minimap.sim = sim
			_minimap.cam_ctrl = cam_ctrl
		if cam_ctrl != null:
			cam_ctrl.minimap_ref = _minimap
		_last_lb_hash = ""
		_last_tactical_sig = ""
		_refresh_race_visuals()
		_sync_tactical_strip()
		_refresh_enemy_inspect()

func _on_minimap_ping_requested(world_pos: Vector2, col: Color, kind: String) -> void:
	if _minimap != null:
		_minimap.add_ping(world_pos, col, kind)

func open_settings_modal() -> void:
	if _settings_layer == null:
		return
	_sync_settings_labels()
	_settings_layer.move_to_front()
	if _crosshair_overlay != null:
		_crosshair_overlay.move_to_front()
	_settings_layer.visible = true
	UiTheme.animate_fade_scale_in(_settings_layer.get_child(0).get_child(0) as Control, 0.14)
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)
	if sound != null:
		sound.play_ui_click()

func _close_settings_modal() -> void:
	if _settings_layer == null or not _settings_layer.visible:
		return
	_settings_layer.visible = false
	if cam_ctrl != null and _main_menu != null and not _main_menu.visible:
		cam_ctrl.set_modal_open(false)
	if sound != null:
		sound.play_ui_click()

func toggle_pause_menu() -> void:
	if (_main_menu != null and _main_menu.visible) or (_victory_layer != null and _victory_layer.visible):
		return
	var will_open := not _pause_layer.visible
	_pause_layer.visible = will_open
	if will_open:
		_sync_settings_labels()
		UiTheme.animate_fade_scale_in(_pause_layer.get_child(0).get_child(0) as Control, 0.14)
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(will_open)
	pause_menu_changed.emit(will_open)
	if sound != null:
		sound.play_ui_click()

func _refresh_race_visuals() -> void:
	if sim == null:
		return
	var human := sim.players[sim.human_slot]
	var r_spec := RaceRegistry.get_race(human.race_id)
	if _hero_portrait_tex != null:
		_hero_portrait_tex.texture = UiTheme.get_bust_texture(UiTheme.get_card_art(human.race_id, "deity"), 1.0)
	if _mode_map_lbl != null:
		var m_planet := str(RaceRegistry.get_map(sim.map.map_id)["planet"]).to_upper()
		if sim.map.map_id == "meridian":
			m_planet = "MERIDIAN-IV"
		_mode_map_lbl.text = "%s • %s" % [sim.match_queue.to_upper(), m_planet]

	for u_spec in r_spec["units"]:
		var slot: String = str(u_spec["slot"])
		var tex := UiTheme.get_unit_portrait(human.race_id, slot)
		if _spawn_cards.has(slot):
			var sc: Dictionary = _spawn_cards[slot]
			(sc["portrait"] as TextureRect).texture = UiTheme.get_card_art(human.race_id, slot)
			(sc["name"] as Label).text = str(u_spec["short"]).to_upper()
			(sc["role"] as Label).text = str(u_spec["role"]).capitalize()
			(sc["hint"] as Label).text = str(u_spec["hint"]).split("•")[-1].strip_edges()
		if _prep_cards.has(slot):
			var pc: Dictionary = _prep_cards[slot]
			(pc["portrait"] as TextureRect).texture = tex
			(pc["name"] as Label).text = str(u_spec["short"]).to_upper()
			(pc["hint"] as Label).text = str(u_spec["hint"])
		if FactionData.UNIT_ARCHETYPES.has(slot):
			_spawn_interval_cache[slot] = float(FactionData.UNIT_ARCHETYPES[slot]["interval"])

func show_banner(headline: String, subtext: String = "") -> void:
	if _banner_head == null:
		return
	_banner_head.text = headline
	_banner_sub.text = subtext
	_banner_sub.visible = subtext != ""
	_banner_panel.visible = true
	_banner_timer = 2.6
	UiTheme.animate_fade_scale_in(_banner_panel, 0.16)

func ingest_events(events: Array[Dictionary]) -> void:
	if sim == null:
		return
	var now := Time.get_ticks_msec()
	for ev in events:
		match ev.get("type", ""):
			"battle_started":
				show_banner("BATTLE BEGINS!", "Armies deploying across the Sanctuary")
			"draft_started":
				show_banner("ASCENSION DRAFT — ROUND %d" % int(ev["round"]), "Combat paused • Pick 1 of 4 Hero Evolutions")
			"draft_ended":
				show_banner("ASCENSION COMPLETE!", "Hero Golems evolved • Resume warfare!")
			"hero_slain":
				var hk := sim.players[int(ev["killer_id"])]
				var hv := sim.players[int(ev["victim_id"])]
				_push_feed("%s slew %s's Hero Golem! (%ds)" % [hk.name, hv.name, int(ceil(float(ev["respawn"])))], now + 7500)
				if int(ev.get("victim_id", -1)) == sim.human_slot and ev.has("pos"):
					var vpos: Vector2 = ev["pos"]
					if cam_ctrl != null:
						cam_ctrl.record_alert(vpos)
					if _minimap != null:
						_minimap.add_ping(vpos, Color("#fb7185"), "alert")
			"under_attack":
				if int(ev.get("player_id", -1)) == sim.human_slot and ev.has("pos"):
					var apos: Vector2 = ev["pos"]
					if cam_ctrl != null:
						cam_ctrl.record_alert(apos)
					if _minimap != null:
						_minimap.add_ping(apos, Color("#ff4d5e"), "alert")
			"hero_respawned":
				var hp := sim.players[int(ev["player_id"])]
				_push_feed("%s's Hero Golem re-awakened!" % hp.name, now + 5500)
			"core_destroyed":
				var k := sim.players[int(ev["killer_id"])]
				var v := sim.players[int(ev["victim_id"])]
				_push_feed("%s destroyed %s's Core!" % [k.name, v.name], now + 8000)
			"center_captured":
				var p := sim.players[int(ev["player_id"])]
				_push_feed("%s captured the Center Citadel!" % p.name, now + 6500)
			"camp_cleared":
				var cpid := int(ev.get("player_id", -1))
				if cpid == sim.human_slot:
					_push_feed("Wilds Camp cleared! +%d Essence" % int(ev.get("essence", 95)), now + 5000)
			"elite_spawned":
				show_banner("ELITE RELIC GUARDIAN!", "Defeat the Mid-Ring Boss for +260 Essence & a Bonus Relic Card")
				_push_feed("Elite Relic Guardian awakened in the Mid-Ring!", now + 8000)
				if _minimap != null and ev.has("pos"):
					_minimap.add_ping(ev["pos"] as Vector2, Color("#facc15"), "alert")
			"elite_slain":
				var epid := int(ev.get("player_id", -1))
				var ename := sim.players[epid].name if (epid >= 0 and epid < sim.players.size()) else "A faction"
				_push_feed("%s slew the Elite Relic Guardian! (+Relic)" % ename, now + 7500)
				if epid == sim.human_slot:
					show_banner("RELIC GUARDIAN SLAIN!", "+260 Essence & Instant Bonus Relic Applied")
			"sudden_death":
				_push_feed("SUDDEN DEATH ACTIVE — Core shields failing!", now + 10000)

func _push_feed(text: String, exp_ms: int) -> void:
	_feed_items.append({"text": text, "exp": exp_ms})
	if _feed_items.size() > 2:
		_feed_items.pop_front()
	_refresh_feed()

func _refresh_feed() -> void:
	if _feed_vbox == null:
		return
	for c in _feed_vbox.get_children():
		c.queue_free()
	for item in _feed_items:
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.02, 0.03, 0.06, 0.78)
		sb.border_color = Color(UiTheme.GOLD.r, UiTheme.GOLD.g, UiTheme.GOLD.b, 0.35)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", sb)
		var l := Label.new()
		l.text = str(item["text"])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", UiTheme.font_semibold)
		l.add_theme_font_size_override("font_size", 10)
		l.add_theme_color_override("font_color", Color("#E2E8F0"))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(l)
		_feed_vbox.add_child(pill)

func update_hud(fps: int, dt: float) -> void:
	if sim == null or _hud_root == null:
		return
	if _main_menu != null and _main_menu.visible:
		return
	var human := sim.players[sim.human_slot]

	if _banner_timer > 0.0:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	var now := Time.get_ticks_msec()
	var prev_len := _feed_items.size()
	_feed_items = _feed_items.filter(func(x): return int(x["exp"]) > now)
	if _feed_items.size() != prev_len:
		_refresh_feed()

	# Top-Center Match Keystone
	if not sim.battle_started:
		_clock_lbl.text = "PREP %02d" % int(ceil(sim.prep_remaining))
		_clock_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	else:
		var m := int(sim.elapsed_seconds) / 60
		var s := int(sim.elapsed_seconds) % 60
		_clock_lbl.text = "%02d:%02d" % [m, s]
		_clock_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)

	if sim.draft_active:
		_draft_lbl.text = "ACTIVE"
		_draft_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		_draft_next_bar.value = 100.0
	else:
		var nxt := sim.get_next_draft_seconds()
		if nxt > 0.0:
			var prev_t := sim.draft_schedule[sim.next_draft_index - 1] if sim.next_draft_index > 0 else 0.0
			var span := maxf(1.0, nxt - prev_t)
			var drem := maxf(0.0, nxt - sim.elapsed_seconds)
			_draft_lbl.text = "%02d:%02d" % [int(drem) / 60, int(drem) % 60]
			_draft_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if drem <= 15.0 else UiTheme.GOLD)
			_draft_next_bar.value = clampf((1.0 - drem / span) * 100.0, 0.0, 100.0)
		else:
			_draft_lbl.text = "COMPLETE"
			_draft_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
			_draft_next_bar.value = 100.0

	if sim.center_owner_id >= 0:
		var owner_p := sim.players[sim.center_owner_id]
		var short_own := "YOU" if owner_p.id == sim.human_slot else owner_p.name.split(" ")[0].to_upper()
		_citadel_lbl.text = "CITADEL: %s" % short_own
		_citadel_lbl.add_theme_color_override("font_color", owner_p.color.lightened(0.32))
	else:
		_citadel_lbl.text = "CITADEL: NEUTRAL"
		_citadel_lbl.add_theme_color_override("font_color", UiTheme.GOLD)

	if sim.sudden_death_active:
		_sd_lbl.text = "SUDDEN DEATH!"
		_sd_lbl.add_theme_color_override("font_color", UiTheme.CRIMSON)
	elif sim.sudden_death_seconds > 0.0:
		var rem := maxf(0.0, sim.sudden_death_seconds - sim.elapsed_seconds)
		_sd_lbl.text = "SD %02d:%02d" % [int(rem) / 60, int(rem) % 60]
		_sd_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	else:
		_sd_lbl.text = "SD OFF"
		_sd_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

	_perf_lbl.text = ("%d UNITS • %d FPS" % [sim.units.size(), fps]) if (fps >= 5 and fps < 45) else ("%d UNITS" % sim.units.size())
	if _net_lbl != null:
		_net_lbl.visible = sim.is_networked
		if sim.is_networked and net_session != null:
			if net_session.desync_detected:
				_net_lbl.text = "DESYNC T%d" % sim.lockstep_turn
				_net_lbl.add_theme_color_override("font_color", UiTheme.CRIMSON)
			else:
				var p_txt := ("%dms" % net_session.ping_ms) if not net_session.is_host else "HOST"
				_net_lbl.text = "● T%d • %s" % [sim.lockstep_turn, p_txt]
				_net_lbl.add_theme_color_override("font_color", UiTheme.EMERALD)
	if cam_ctrl != null:
		_lock_btn.text = "[L] LOCK" if cam_ctrl.mouse_confined else "[L] FREE"
		if _pause_lock_btn != null:
			_pause_lock_btn.text = "Edge-Lock [L]: %s" % ("ON" if cam_ctrl.mouse_confined else "FREE")

	if _replay_bar != null:
		_replay_bar.visible = sim.is_replay and not _victory_layer.visible

	_prep_panel.visible = not sim.battle_started and not sim.is_replay and not _victory_layer.visible
	if _prep_panel.visible:
		_prep_timer_lbl.text = "%ds" % int(ceil(sim.prep_remaining))
		var chosen_spec := RaceRegistry.get_unit_spec(human.race_id, human.active_line)
		_prep_title.text = ("STARTING UNIT: %s" % str(chosen_spec["name"]).to_upper()) if human.has_chosen_start else "SELECT YOUR STARTING PRODUCTION LINE"
		for lid_raw in _prep_cards.keys():
			var lid: String = str(lid_raw)
			var pc: Dictionary = _prep_cards[lid]
			var b: Button = pc["btn"]
			var picked: bool = human.has_chosen_start and human.active_line == lid
			UiTheme.apply_button(b, "card_active" if picked else "card", _line_accent(lid))

	var sorted := sim.players.duplicate()
	sorted.sort_custom(func(a, b):
		if a.alive != b.alive:
			return a.alive
		return a.kills > b.kills
	)
	var lb_hash := ""
	for p_raw in sorted:
		var p: GolemSim.PlayerData = p_raw
		lb_hash += "%d:%d:%d:%d|" % [p.id, 1 if p.alive else 0, p.tier, p.kills]
	if lb_hash != _last_lb_hash:
		_last_lb_hash = lb_hash
		_rebuild_leaderboard(sorted, human)

	# Bottom-Center Console Telemetry
	_essence_lbl.text = "%d" % int(floor(human.essence))
	_kills_lbl.text = "%d KILLS" % human.kills
	if cam_ctrl != null and not cam_ctrl.selected_ids.is_empty():
		_sel_lbl.text = "SELECTED: %d" % cam_ctrl.selected_ids.size()
	else:
		_sel_lbl.text = "ARMY %d/%d" % [human.unit_count, GolemSim.MAX_UNITS_PER_PLAYER]

	var cur_t: Dictionary = FactionData.TIER_LADDER[human.tier - 1]
	var next_t: Dictionary = FactionData.TIER_LADDER[human.tier] if human.tier < FactionData.TIER_LADDER.size() else {}
	if next_t.is_empty():
		_tier_lbl.text = "T%d: %s (MAX)" % [human.tier, str(cur_t["title"]).to_upper()]
		_tier_bar.value = 100.0
	else:
		_tier_lbl.text = "T%d: %s (%d/%d)" % [human.tier, str(cur_t["title"]).to_upper(), human.kills, int(next_t["kills"])]
		var t_span := float(int(next_t["kills"]) - int(cur_t["kills"]))
		_tier_bar.value = clampf((float(human.kills - int(cur_t["kills"])) / maxf(1.0, t_span)) * 100.0, 0.0, 100.0)

	# Hero Medallion
	var hero := sim.get_unit(human.hero_id)
	var asc_cnt := human.hero_build.drafted_cards.size()
	var deity_short := str(RaceRegistry.get_race(human.race_id).get("deity_name", "HERO")).split(",")[0].to_upper()
	if hero != null and hero.alive:
		_hero_title_lbl.text = "%s • ★%d" % [deity_short, asc_cnt]
		_hero_title_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		_hero_hp_bar.visible = true
		_hero_hp_bar.value = clampf((hero.hp / maxf(1.0, hero.max_hp)) * 100.0, 0.0, 100.0)
		_hero_sh_bar.visible = hero.max_shield > 0.0
		if _hero_sh_bar.visible:
			_hero_sh_bar.value = clampf((hero.shield / maxf(1.0, hero.max_shield)) * 100.0, 0.0, 100.0)
		_hero_stats_lbl.text = "%d/%d HP  •  DMG %d" % [int(hero.hp), int(hero.max_hp), int(hero.damage)]
	elif human.hero_respawn_timer > 0.0:
		_hero_title_lbl.text = "%s RESPAWN" % deity_short
		_hero_title_lbl.add_theme_color_override("font_color", UiTheme.CRIMSON)
		_hero_hp_bar.value = 0.0
		_hero_sh_bar.value = 0.0
		_hero_stats_lbl.text = "Re-awakens %ds" % int(ceil(human.hero_respawn_timer))
	else:
		_hero_title_lbl.text = "HERO OFFLINE"
		_hero_title_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_hero_hp_bar.value = 0.0
		_hero_sh_bar.value = 0.0
		_hero_stats_lbl.text = "No vessel"

	var cadence_mult := 1.0 / (1.0 + float(human.upgrades.get("cadence", 0)) * 0.10)
	for lid_raw in _spawn_cards.keys():
		var lid: String = str(lid_raw)
		var sc: Dictionary = _spawn_cards[lid]
		var btn: Button = sc["btn"]
		var active: bool = (human.has_chosen_start or sim.battle_started) and human.active_line == lid
		var was_active: bool = bool(sc["active"])
		var acol := _line_accent(lid)
		if active != was_active:
			sc["active"] = active
			if sc.has("glow"):
				(sc["glow"] as Control).visible = active
			else:
				UiTheme.apply_button(btn, "card_active" if active else "card", acol)
		var prog_bar: ProgressBar = sc["prog"]
		if active and sim.battle_started and human.alive:
			var interval := float(_spawn_interval_cache.get(lid, 5.2)) * cadence_mult
			prog_bar.value = clampf((1.0 - human.spawn_timer / maxf(0.1, interval)) * 100.0, 0.0, 100.0)
		else:
			prog_bar.value = 0.0

	_sync_draft_overlay(human)
	_sync_tactical_strip()
	_refresh_enemy_inspect()
	if _minimap_hint_lbl != null:
		if cam_ctrl != null and cam_ctrl.cursor_mode == "attack_move":
			_minimap_hint_lbl.text = "LMB: Attack-Move Target • RMB: Cancel"
			_minimap_hint_lbl.add_theme_color_override("font_color", UiTheme.CRIMSON)
		elif cam_ctrl != null and cam_ctrl.cursor_mode == "set_rally":
			_minimap_hint_lbl.text = "LMB: Set Spawn Rally • RMB: Cancel"
			_minimap_hint_lbl.add_theme_color_override("font_color", UiTheme.EMERALD)
		elif cam_ctrl != null and cam_ctrl.cursor_mode == "patrol":
			_minimap_hint_lbl.text = "LMB: Set Patrol Target • RMB: Cancel"
			_minimap_hint_lbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
		else:
			var rm := profile.minimap_right_click if profile != null else "move"
			var rm_lbl := "Atk-Move" if rm == "attack_move" else ("Off" if rm == "disabled" else "Move")
			_minimap_hint_lbl.text = "LMB: Pan • RMB: %s • A/R/P: Cmd" % rm_lbl
			_minimap_hint_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)

	for u_spec in FactionData.UPGRADES:
		var uid: String = u_spec["id"]
		var uc: Dictionary = _upg_cards[uid]
		var btn: Button = uc["btn"]
		var lvl: int = human.upgrades[uid]
		var max_l: int = u_spec["max_lvl"]
		var cost := FactionData.get_upgrade_cost(uid, lvl)
		var can_buy := human.alive and lvl < max_l and human.essence >= float(cost)
		btn.disabled = not can_buy
		if uc.has("icon"):
			(uc["icon"] as Control).modulate = Color.WHITE if (can_buy or lvl >= max_l) else Color(0.55, 0.58, 0.66)
		(uc["lvl_lbl"] as Label).text = "%d/%d" % [lvl, max_l]
		(uc["bar"] as ProgressBar).value = clampf((float(lvl) / maxf(1.0, float(max_l))) * 100.0, 0.0, 100.0)
		var clbl: Label = uc["cost_lbl"]
		var ess_ico: Control = uc.get("ess_ico", null)
		var llbl: Label = uc["lvl_lbl"]
		if lvl >= max_l:
			if ess_ico != null:
				ess_ico.visible = false
			llbl.text = ""
			clbl.text = "MAXED"
			clbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		else:
			if ess_ico != null:
				ess_ico.visible = true
			clbl.text = "%d" % cost
			clbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT if can_buy else UiTheme.TEXT_MUTED)

	if not human.alive and not sim.match_ended and not sim.is_replay and not sim.is_sandbox and not _eliminated_modal_shown:
		_eliminated_modal_shown = true
		_show_eliminated_modal()

	if _is_spectating and _spectate_follow_pid >= 0 and cam_ctrl != null and not sim.match_ended:
		var fp := sim.players[_spectate_follow_pid]
		if fp.alive:
			if _spectate_follow_lbl != null:
				_spectate_follow_lbl.text = "FOLLOWING: %s" % fp.name.to_upper()
		else:
			_spectate_follow_pid = -1
			if _spectate_follow_lbl != null:
				_spectate_follow_lbl.text = "FREE CAMERA • CLICK ANY COMMANDER TO VIEW"

	if sim.match_ended and not _victory_shown:
		_victory_shown = true
		start_victory_cinematic()

func _apply_compact_icon_btn(btn: Button, accent: Color) -> void:
	UiTheme.apply_button(btn, "ghost", accent)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var base_sb := btn.get_theme_stylebox(st)
		if base_sb is StyleBoxFlat:
			var sb := (base_sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			btn.add_theme_stylebox_override(st, sb)

func _line_accent(lid: String) -> Color:
	for sl in FactionData.SPAWN_LINES:
		if str(sl["id"]) == lid:
			return sl["color"] as Color
	return UiTheme.CYAN

func _rebuild_leaderboard(sorted: Array, human: GolemSim.PlayerData) -> void:
	for c in _lb_rows_box.get_children():
		c.queue_free()
	for p_raw in sorted:
		var p: GolemSim.PlayerData = p_raw
		var row_p := PanelContainer.new()
		var bg := Color(0.065, 0.115, 0.21, 0.94) if p.is_human else Color(0.022, 0.032, 0.062, 0.86)
		var bd: Color = p.color.lightened(0.20) if p.is_human else Color(0.22, 0.30, 0.44, 0.24)
		UiTheme.apply_panel(row_p, bd, 6, 4, 0, bg)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var swatch := ColorRect.new()
		swatch.color = p.color.lightened(0.25) if p.alive else UiTheme.TEXT_MUTED
		swatch.custom_minimum_size = Vector2(4, 18)
		row.add_child(swatch)

		var nm := Label.new()
		nm.text = p.name
		nm.clip_text = true
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_override("font", UiTheme.font_semibold if p.is_human else UiTheme.font_body)
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT if p.is_human else (UiTheme.TEXT_PRIMARY if p.alive else UiTheme.TEXT_MUTED))
		row.add_child(nm)

		var tl := Label.new()
		tl.text = "T%d" % p.tier
		tl.add_theme_font_override("font", UiTheme.font_mono)
		tl.add_theme_font_size_override("font_size", 10)
		tl.add_theme_color_override("font_color", UiTheme.GOLD)
		row.add_child(tl)

		var kl := Label.new()
		kl.text = "%d" % p.kills
		kl.custom_minimum_size = Vector2(28, 0)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kl.add_theme_font_override("font", UiTheme.font_mono)
		kl.add_theme_font_size_override("font_size", 11)
		row.add_child(kl)

		if _is_spectating and p.alive:
			var view_b := Button.new()
			view_b.text = "VIEW"
			view_b.tooltip_text = "Snap Camera to %s" % p.name
			view_b.custom_minimum_size = Vector2(44, 22)
			view_b.add_theme_font_size_override("font_size", 9)
			UiTheme.apply_button(view_b, "pill", p.color)
			var pid: int = p.id
			view_b.pressed.connect(func():
				_spectate_follow_pid = pid
				if cam_ctrl != null:
					cam_ctrl.focus_player(pid)
				if _spectate_follow_lbl != null:
					_spectate_follow_lbl.text = "VIEWING: %s" % p.name.to_upper()
				if sound != null:
					sound.play_ui_click()
			)
			row.add_child(view_b)
		elif p.team != human.team and p.alive and not _is_spectating:
			var atk := Button.new()
			atk.icon = UiTheme.get_icon("ico_attack")
			atk.expand_icon = true
			atk.tooltip_text = "Mass Attack %s" % p.name
			atk.custom_minimum_size = Vector2(26, 22)
			_apply_compact_icon_btn(atk, UiTheme.CRIMSON)
			var pid: int = p.id
			atk.pressed.connect(func():
				if cam_ctrl != null:
					cam_ctrl.mass_attack(sim.map.bases[pid]["core_pos"])
			)
			row.add_child(atk)
		else:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(24, 0)
			row.add_child(sp)

		row_p.add_child(row)
		_lb_rows_box.add_child(row_p)

func _record_match_once() -> Dictionary:
	if _match_recorded:
		return _recorded_reward
	var human := sim.players[sim.human_slot]
	var placement := sim.get_player_placement(sim.human_slot)
	var reward := {"vp_earned": 0, "mmr_delta": 0, "placement": placement}
	if profile != null and not sim.is_replay and not sim.is_sandbox:
		var active_cnt := 0
		for i in range(8):
			if sim.slot_configs.size() == 8:
				if bool(sim.slot_configs[i].get("active", true)):
					active_cnt += 1
			else:
				active_cnt += 1
		var avg_mmr := net_session.get_lobby_avg_mmr() if (sim.is_networked and net_session != null) else profile.mmr
		reward = profile.record_match_detailed(placement, active_cnt, avg_mmr, human.kills, sim.match_queue == "ranked", human.race_id, sim.map_id)
		profile.save_profile(steam_platform)
		if leaderboard != null and sim.match_queue == "ranked":
			leaderboard.sync_cloud_ladder(profile)
	_match_recorded = true
	_recorded_reward = reward
	return reward

func _show_eliminated_modal() -> void:
	if _eliminated_layer == null or sim == null:
		return
	for c in _eliminated_layer.get_children():
		c.queue_free()
	var reward := _record_match_once()
	var human := sim.players[sim.human_slot]
	var alive_cnt := 0
	for p in sim.players:
		if p.alive:
			alive_cnt += 1

	_eliminated_layer.visible = true
	_draft_layer.visible = false
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eliminated_layer.add_child(center)

	var card := UiTheme.make_ornate_panel("md", true, 32)
	card.custom_minimum_size = Vector2(560, 0)
	center.add_child(card)
	UiTheme.animate_fade_scale_in(card, 0.22)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var title := UiTheme.make_label("YOUR CORE HAS FALLEN", UiTheme.font_hero, 28, UiTheme.CRIMSON.lightened(0.18), 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub := UiTheme.make_label("ELIMINATED  •  PLACED #%d  •  %d COMMANDERS REMAINING" % [int(reward.get("placement", 8)), alive_cnt], UiTheme.font_display, 13, UiTheme.GOLD_BRIGHT, 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	v.add_child(UiTheme.make_divider())

	var stat_p := PanelContainer.new()
	UiTheme.apply_panel(stat_p, UiTheme.BORDER_SUBTLE, 8, 12, 0, UiTheme.BG_RECESSED)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	var s1 := UiTheme.make_label("Kills: %d  •  Tier %d  •  +%d Valor Points" % [human.kills, human.tier, int(reward.get("vp_earned", 0))], UiTheme.font_semibold, 13, UiTheme.TEXT_PRIMARY)
	s1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(s1)
	var s2 := UiTheme.make_label("Stay to spectate the remaining war and witness who claims %s, or leave anytime." % str(RaceRegistry.get_map(sim.map_id).get("planet", "the Homeworld")), UiTheme.font_body, 12, UiTheme.TEXT_SECONDARY)
	s2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sv.add_child(s2)
	stat_p.add_child(sv)
	v.add_child(stat_p)

	var spec_btn := Button.new()
	spec_btn.text = "SPECTATE REMAINING MATCH"
	spec_btn.custom_minimum_size = Vector2(0, 50)
	UiTheme.apply_button(spec_btn, "cyan", UiTheme.CYAN)
	spec_btn.add_theme_font_override("font", UiTheme.font_hero)
	spec_btn.add_theme_font_size_override("font_size", 16)
	spec_btn.pressed.connect(func():
		if sound != null:
			sound.play_ui_click()
		_enter_spectate_mode()
	)
	v.add_child(spec_btn)

	var bottom_h := HBoxContainer.new()
	bottom_h.add_theme_constant_override("separation", 10)
	var score_btn := Button.new()
	score_btn.text = "VIEW SCOREBOARD"
	score_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.apply_button(score_btn, "default", UiTheme.GOLD_DYN)
	score_btn.pressed.connect(func():
		_eliminated_layer.visible = false
		_victory_shown = true
		show_victory_modal()
	)
	bottom_h.add_child(score_btn)

	var leave_btn := Button.new()
	leave_btn.text = "LEAVE TO MENU"
	leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave_btn.custom_minimum_size = Vector2(0, 42)
	UiTheme.apply_button(leave_btn, "danger", UiTheme.CRIMSON)
	leave_btn.pressed.connect(func():
		_eliminated_layer.visible = false
		return_to_menu_requested.emit()
	)
	bottom_h.add_child(leave_btn)
	v.add_child(bottom_h)

func _enter_spectate_mode() -> void:
	_is_spectating = true
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	if _console_root != null:
		_console_root.visible = false
	if _forge_root != null:
		_forge_root.visible = false
	if _cg_panel != null:
		_cg_panel.visible = false
	if _sel_panel != null:
		_sel_panel.visible = false
	if _spectate_bar != null:
		_spectate_bar.visible = true
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(false)
	_last_lb_hash = ""
	if sim != null:
		var human := sim.players[sim.human_slot]
		var sorted := sim.players.duplicate()
		sorted.sort_custom(func(a, b):
			if a.alive != b.alive:
				return a.alive
			return a.kills > b.kills
		)
		_rebuild_leaderboard(sorted, human)

func start_victory_cinematic() -> void:
	if sim == null:
		show_victory_modal()
		return
	_victory_shown = true
	_cinematic_summary = sim.get_victory_summary()
	_cinematic_active = true
	_cinematic_timer = 0.0
	_pause_layer.visible = false
	_draft_layer.visible = false
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	if _hud_root != null:
		_hud_root.visible = false

	for c in _victory_layer.get_children():
		c.queue_free()
	_victory_layer.color = Color(0.0, 0.0, 0.0, 0.0)
	_victory_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_victory_layer.visible = true

	var w_col: Color = _cinematic_summary.get("winner_color", UiTheme.GOLD)
	var w_rid: String = str(_cinematic_summary.get("winner_race_id", "aetherian"))
	var w_rname: String = str(_cinematic_summary.get("winner_race_name", "The Aetherian Conclave")).to_upper()
	var w_deity: String = str(_cinematic_summary.get("winner_deity_name", "Primordial Deity")).to_upper()
	var planet: String = str(_cinematic_summary.get("home_planet", "Vaelora")).to_upper()
	var is_def: bool = bool(_cinematic_summary.get("is_defended", false))
	var verb_line := "HAS DEFENDED %s" % planet if is_def else "HAS TAKEN OVER %s" % planet

	# Top Letterbox Bar
	var top_bar := ColorRect.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 96
	top_bar.color = Color(0.012, 0.016, 0.032, 0.92)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_layer.add_child(top_bar)

	var top_gold := ColorRect.new()
	top_gold.anchor_left = 0.0
	top_gold.anchor_right = 1.0
	top_gold.anchor_top = 1.0
	top_gold.anchor_bottom = 1.0
	top_gold.offset_top = -2
	top_gold.color = UiTheme.GOLD_DYN
	top_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_gold)

	var top_c := CenterContainer.new()
	top_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(top_c)
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 14)
	top_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crest := TextureRect.new()
	crest.texture = UiTheme.get_race_crest(w_rid)
	crest.custom_minimum_size = Vector2(56, 56)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_h.add_child(crest)
	var top_v := VBoxContainer.new()
	top_v.alignment = BoxContainer.ALIGNMENT_CENTER
	top_v.add_theme_constant_override("separation", 1)
	top_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag_lbl := UiTheme.make_label("HOMEWORLD DEFENDED" if is_def else "PLANETARY CONQUEST", UiTheme.font_display, 12, w_col.lightened(0.35), 2)
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var race_lbl := UiTheme.make_label(w_rname, UiTheme.font_hero, 28, UiTheme.GOLD_BRIGHT_DYN, 4)
	race_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	race_lbl.material = UiTheme.make_gold_title_material()
	top_v.add_child(tag_lbl)
	top_v.add_child(race_lbl)
	top_h.add_child(top_v)
	top_c.add_child(top_h)

	# Bottom Letterbox Bar with Epic Conquest/Defense Proclamation + Skip Button
	var bot_bar := ColorRect.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -108
	bot_bar.color = Color(0.012, 0.016, 0.032, 0.92)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_layer.add_child(bot_bar)

	var bot_gold := ColorRect.new()
	bot_gold.anchor_left = 0.0
	bot_gold.anchor_right = 1.0
	bot_gold.offset_bottom = 2
	bot_gold.color = UiTheme.GOLD_DYN
	bot_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(bot_gold)

	var bot_c := CenterContainer.new()
	bot_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bot_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(bot_c)
	var bot_v := VBoxContainer.new()
	bot_v.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_v.add_theme_constant_override("separation", 3)
	bot_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var verb_lbl := UiTheme.make_label(verb_line, UiTheme.font_hero, 26, Color("#FFF4D8"), 4)
	verb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var deity_sub := UiTheme.make_label("%s  •  STRONGHOLD ESTABLISHED AT THE HEART OF %s" % [w_deity, planet], UiTheme.font_display, 12, w_col.lightened(0.32), 2)
	deity_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot_v.add_child(verb_lbl)
	bot_v.add_child(deity_sub)
	bot_c.add_child(bot_v)

	var skip_btn := Button.new()
	skip_btn.text = "SCOREBOARD  [SPACE]"
	skip_btn.anchor_left = 1.0
	skip_btn.anchor_right = 1.0
	skip_btn.anchor_top = 0.5
	skip_btn.anchor_bottom = 0.5
	skip_btn.offset_left = -210
	skip_btn.offset_right = -20
	skip_btn.offset_top = -18
	skip_btn.offset_bottom = 18
	UiTheme.apply_button(skip_btn, "pill", UiTheme.GOLD_DYN)
	skip_btn.pressed.connect(func(): _finish_victory_cinematic())
	bot_bar.add_child(skip_btn)

	UiTheme.animate_fade_scale_in(top_bar, 0.35)
	UiTheme.animate_fade_scale_in(bot_bar, 0.35)
	victory_cinematic_started.emit(_cinematic_summary)

func tick_cinematic(dt: float) -> void:
	if not _cinematic_active:
		return
	_cinematic_timer += dt
	if _cinematic_timer >= 6.2:
		_finish_victory_cinematic()

func _finish_victory_cinematic() -> void:
	if not _cinematic_active:
		return
	_cinematic_active = false
	victory_cinematic_finished.emit()
	show_victory_modal()

func show_victory_modal() -> void:
	_cinematic_active = false
	for c in _victory_layer.get_children():
		c.queue_free()
	_victory_layer.color = Color(0.015, 0.024, 0.052, 0.84)
	_pause_layer.visible = false
	_draft_layer.visible = false
	if _eliminated_layer != null:
		_eliminated_layer.visible = false
	_victory_layer.visible = true
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)

	var human := sim.players[sim.human_slot]
	var won := human.team == sim.winner_team
	var reward := _record_match_once()
	var vsummary := sim.get_victory_summary()

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_layer.add_child(center)

	var accent_col := UiTheme.CYAN if sim.is_replay else (UiTheme.GOLD if won else UiTheme.CRIMSON)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 0)
	UiTheme.apply_panel(card, accent_col, 14, 22, 3, UiTheme.BG_PANEL)
	center.add_child(card)
	UiTheme.animate_fade_scale_in(card, 0.22)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 14)
	if profile != null:
		top_h.add_child(UiTheme.RankCrest.new(Vector2(54, 54), profile.get_rank_title(), profile.get_rank_color()))
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "REPLAY COMPLETE" if sim.is_replay else ("VICTORY — #1 CHAMPION!" if won else "DEFEAT — PLACED #%d" % int(reward["placement"]))
	title.add_theme_font_override("font", UiTheme.font_hero)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", accent_col.lightened(0.15))
	title_v.add_child(title)

	var conq_lbl := UiTheme.make_label(str(vsummary.get("conquest_headline", "")), UiTheme.font_display, 14, (vsummary.get("winner_color", UiTheme.GOLD_BRIGHT) as Color).lightened(0.28), 2)
	title_v.add_child(conq_lbl)

	if not sim.is_replay and profile != null:
		var rew_lbl := Label.new()
		var mmr_str := ("  •  MMR: %+d (Now %d • %s)" % [int(reward["mmr_delta"]), profile.mmr, profile.get_rank_title()]) if sim.match_queue == "ranked" else ""
		rew_lbl.text = "Rewards: +%d Valor Points (Total %d VP)%s" % [int(reward["vp_earned"]), profile.valor_points, mmr_str]
		rew_lbl.add_theme_font_override("font", UiTheme.font_semibold)
		rew_lbl.add_theme_font_size_override("font_size", 13)
		rew_lbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
		title_v.add_child(rew_lbl)

		var rm := profile.get_race_mastery(human.race_id)
		var m_lvl := int(reward.get("new_level", rm.get("level", 0)))
		var old_lvl := int(reward.get("old_level", m_lvl))
		var m_xp := int(rm.get("xp", 0))
		var next_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[mini(10, m_lvl + 1)]
		var prev_xp: int = PlayerProfile.MASTERY_XP_THRESHOLDS[m_lvl]
		var r_short := str(RaceRegistry.get_race(human.race_id)["short"])
		var lvl_up_tag := ("  ★ LEVEL UP %d → %d!" % [old_lvl, m_lvl]) if m_lvl > old_lvl else ""

		var mast_box := PanelContainer.new()
		UiTheme.apply_panel(mast_box, UiTheme.BORDER_SUBTLE, 8, 10, 0, UiTheme.BG_RECESSED)
		var mast_v := VBoxContainer.new()
		mast_v.add_theme_constant_override("separation", 5)
		mast_box.add_child(mast_v)

		var m_lbl := Label.new()
		m_lbl.text = "%s Mastery Lv %d/10  •  +%d XP (%d/%d)%s" % [r_short, m_lvl, int(reward.get("xp_gained", 0)), m_xp, next_xp, lvl_up_tag]
		m_lbl.add_theme_font_size_override("font_size", 12)
		m_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		mast_v.add_child(m_lbl)

		var m_bar := ProgressBar.new()
		m_bar.show_percentage = false
		m_bar.custom_minimum_size = Vector2(0, 6)
		m_bar.value = 100.0 if m_lvl >= 10 else clampf(float(m_xp - prev_xp) / maxf(1.0, float(next_xp - prev_xp)) * 100.0, 0.0, 100.0)
		UiTheme.set_progress_fill(m_bar, RaceRegistry.get_race(human.race_id)["accent_color"] as Color)
		mast_v.add_child(m_bar)

		var new_un: Array = reward.get("new_unlocks", [])
		if not new_un.is_empty():
			var un_h := HBoxContainer.new()
			un_h.add_theme_constant_override("separation", 6)
			for u_txt in new_un:
				un_h.add_child(UiTheme.make_tag("UNLOCKED: %s" % str(u_txt), UiTheme.EMERALD, Color(0.02, 0.08, 0.05, 0.92)))
			mast_v.add_child(un_h)
		title_v.add_child(mast_box)
	top_h.add_child(title_v)
	v.add_child(top_h)

	v.add_child(UiTheme.make_divider())

	var tbl_box := VBoxContainer.new()
	tbl_box.add_theme_constant_override("separation", 4)
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	var hdr_sw := Control.new()
	hdr_sw.custom_minimum_size = Vector2(4, 14)
	hdr_row.add_child(hdr_sw)
	var col_specs := [
		{"txt": "COMMANDER", "w": 0, "align": HORIZONTAL_ALIGNMENT_LEFT},
		{"txt": "FACTION", "w": 92, "align": HORIZONTAL_ALIGNMENT_LEFT},
		{"txt": "TIER", "w": 46, "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"txt": "KILLS", "w": 54, "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"txt": "HERO", "w": 52, "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"txt": "DAMAGE", "w": 72, "align": HORIZONTAL_ALIGNMENT_RIGHT},
		{"txt": "ASC", "w": 58, "align": HORIZONTAL_ALIGNMENT_RIGHT},
	]
	for cs in col_specs:
		var hl := Label.new()
		hl.text = str(cs["txt"])
		hl.horizontal_alignment = int(cs["align"]) as HorizontalAlignment
		if int(cs["w"]) == 0:
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			hl.custom_minimum_size = Vector2(int(cs["w"]), 0)
		hl.add_theme_font_override("font", UiTheme.font_display)
		hl.add_theme_font_size_override("font_size", 10)
		hl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		hdr_row.add_child(hl)
	var hdr_wrap := PanelContainer.new()
	UiTheme.apply_panel(hdr_wrap, Color(0, 0, 0, 0), 4, 7, 0, Color(0, 0, 0, 0))
	hdr_wrap.add_child(hdr_row)
	tbl_box.add_child(hdr_wrap)

	var sorted := sim.players.duplicate()
	sorted.sort_custom(func(a: GolemSim.PlayerData, b: GolemSim.PlayerData) -> bool:
		var aw: bool = a.team == sim.winner_team
		var bw: bool = b.team == sim.winner_team
		if aw != bw:
			return aw
		if a.alive != b.alive:
			return a.alive
		return a.kills > b.kills
	)
	for ri in range(sorted.size()):
		var p: GolemSim.PlayerData = sorted[ri]
		var row_p := PanelContainer.new()
		var stripe_bg := Color(0.022, 0.032, 0.062, 0.90) if (ri % 2 == 0) else Color(0.015, 0.022, 0.044, 0.90)
		UiTheme.apply_panel(
			row_p,
			UiTheme.GOLD_DIM if p.is_human else UiTheme.BORDER_SUBTLE,
			6,
			7,
			0,
			UiTheme.BG_CARD_ACTIVE if p.is_human else stripe_bg
		)
		var r_h := HBoxContainer.new()
		r_h.add_theme_constant_override("separation", 10)
		var sw := ColorRect.new()
		sw.color = p.color.lightened(0.25)
		sw.custom_minimum_size = Vector2(4, 18)
		r_h.add_child(sw)

		var r_short := str(RaceRegistry.get_race(p.race_id)["short"])
		var vals := [
			p.name, r_short, "T%d" % p.tier, "%d" % p.kills, "%d" % p.hero_kills,
			"%dk" % int(roundf(p.damage_dealt / 1000.0)), "%d ★" % p.hero_build.drafted_cards.size()
		]
		for ci in range(vals.size()):
			var cs: Dictionary = col_specs[ci]
			var cl := Label.new()
			cl.text = vals[ci]
			cl.horizontal_alignment = int(cs["align"]) as HorizontalAlignment
			if int(cs["w"]) == 0:
				cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cl.clip_text = true
			else:
				cl.custom_minimum_size = Vector2(int(cs["w"]), 0)
			cl.add_theme_font_override("font", UiTheme.font_mono if ci >= 2 else (UiTheme.font_semibold if p.is_human else UiTheme.font_body))
			cl.add_theme_font_size_override("font_size", 12)
			cl.add_theme_color_override("font_color", p.color.lightened(0.32) if ci == 0 else (UiTheme.GOLD_BRIGHT if p.is_human else UiTheme.TEXT_PRIMARY))
			r_h.add_child(cl)
		row_p.add_child(r_h)
		tbl_box.add_child(row_p)
	v.add_child(tbl_box)

	v.add_child(UiTheme.make_divider())

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	if sim.match_ended:
		var cin_btn := Button.new()
		cin_btn.text = "★ CINEMATIC"
		cin_btn.custom_minimum_size = Vector2(148, 48)
		UiTheme.apply_button(cin_btn, "pill", UiTheme.GOLD_DYN)
		cin_btn.pressed.connect(func(): start_victory_cinematic())
		btn_row.add_child(cin_btn)
	if not sim.is_replay:
		var watch_btn := Button.new()
		watch_btn.text = "▶ WATCH REPLAY"
		watch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		watch_btn.custom_minimum_size = Vector2(0, 48)
		UiTheme.apply_button(watch_btn, "cyan", UiTheme.CYAN)
		watch_btn.pressed.connect(func():
			_victory_layer.visible = false
			if cam_ctrl != null:
				cam_ctrl.set_modal_open(false)
			watch_replay_requested.emit(true)
		)
		btn_row.add_child(watch_btn)

		if not sim.is_networked:
			var again_btn := Button.new()
			again_btn.text = "PLAY AGAIN"
			again_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			again_btn.custom_minimum_size = Vector2(0, 48)
			UiTheme.apply_button(again_btn, "gold", UiTheme.GOLD)
			again_btn.pressed.connect(func():
				var cfg := sim.initial_config.duplicate(true)
				cfg["seed"] = int(Time.get_unix_time_from_system()) ^ randi()
				_victory_layer.visible = false
				start_match_requested.emit(cfg)
			)
			btn_row.add_child(again_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.apply_button(menu_btn, "default", UiTheme.CYAN)
	menu_btn.pressed.connect(func(): return_to_menu_requested.emit())
	btn_row.add_child(menu_btn)
	v.add_child(btn_row)

func _build_ui() -> void:
	UiTheme._ensure_fonts()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.get_global_theme()
	add_child(_root)

	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_root)

	_build_hud_top_bars()
	_build_hud_prep_briefing()
	_build_hud_scoreboard()
	_build_hud_minimap_dock()
	_build_hud_command_console()
	_build_hud_tactical_strip()
	_build_hud_forge_dock()
	_build_hud_enemy_inspect()
	_build_replay_bar()
	_build_spectate_bar()
	_build_sandbox_panel()
	_build_draft_showcase()
	_build_pause_menu()

	_eliminated_layer = ColorRect.new()
	_eliminated_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_eliminated_layer.color = Color(0.015, 0.018, 0.036, 0.78)
	_eliminated_layer.visible = false
	_root.add_child(_eliminated_layer)

	_victory_layer = ColorRect.new()
	_victory_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_layer.color = Color(0.015, 0.024, 0.052, 0.84)
	_victory_layer.visible = false
	_root.add_child(_victory_layer)

	_main_menu = MainMenuView.new()
	_main_menu.visible = false
	_main_menu.start_match_requested.connect(func(cfg: Dictionary):
		if bool(cfg.get("skip_race_draft", false)):
			on_match_started()
			start_match_requested.emit(cfg)
		else:
			_main_menu.visible = false
			_race_draft.open_solo_draft(cfg, profile, sound)
	)
	_main_menu.preview_map_requested.connect(func(mid: String, rid: String):
		preview_map_requested.emit(mid, rid)
	)
	_main_menu.watch_replay_requested.connect(func():
		on_match_started()
		watch_replay_requested.emit(false)
	)
	_main_menu.mute_toggled.connect(func(): mute_toggled.emit())
	_main_menu.settings_requested.connect(func(): open_settings_modal())
	_root.add_child(_main_menu)

	_race_draft = RaceDraftView.new()
	_race_draft.visible = false
	_race_draft.draft_completed.connect(func(final_cfg: Dictionary):
		on_match_started()
		start_match_requested.emit(final_cfg)
	)
	_race_draft.draft_cancelled.connect(func():
		_race_draft.visible = false
		_main_menu.visible = true
		_main_menu.refresh()
	)
	_root.add_child(_race_draft)

	_build_settings_modal()

	_crosshair_overlay = _CrosshairOverlay.new()
	_root.add_child(_crosshair_overlay)

func _build_hud_top_bars() -> void:
	# 1. Top-Left Ornate Bronze System Strip
	var tl := PanelContainer.new()
	tl.position = Vector2(10, 10)
	var tl_sb := StyleBoxFlat.new()
	tl_sb.bg_color = Color(0.025, 0.038, 0.072, 0.93)
	tl_sb.border_color = Color("#B59154")
	tl_sb.set_border_width_all(2)
	tl_sb.border_width_top = 2
	tl_sb.set_corner_radius_all(4)
	tl_sb.content_margin_left = 8
	tl_sb.content_margin_right = 10
	tl_sb.content_margin_top = 3
	tl_sb.content_margin_bottom = 3
	tl_sb.shadow_color = Color(0, 0, 0, 0.65)
	tl_sb.shadow_size = 8
	tl_sb.shadow_offset = Vector2(0, 2)
	tl.add_theme_stylebox_override("panel", tl_sb)
	var tl_h := HBoxContainer.new()
	tl_h.add_theme_constant_override("separation", 4)
	tl.add_child(tl_h)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(64, 28)
	menu_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.apply_button(menu_btn, "nav_frameless", UiTheme.GOLD_DYN)
	menu_btn.pressed.connect(func(): toggle_pause_menu())
	tl_h.add_child(menu_btn)

	_lock_btn = Button.new()
	_lock_btn.text = "[L] LOCK"
	_lock_btn.tooltip_text = "Toggle Mouse Edge-Confinement [L]"
	_lock_btn.custom_minimum_size = Vector2(74, 28)
	_lock_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(_lock_btn, "nav_frameless", UiTheme.CYAN)
	_lock_btn.pressed.connect(func():
		if cam_ctrl != null:
			cam_ctrl.set_mouse_confined(not cam_ctrl.mouse_confined)
	)
	tl_h.add_child(_lock_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "PAUSE"
	_pause_btn.custom_minimum_size = Vector2(62, 28)
	_pause_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(_pause_btn, "nav_frameless", UiTheme.CYAN)
	_pause_btn.pressed.connect(func(): pause_toggled.emit())
	tl_h.add_child(_pause_btn)

	_dev_btn = Button.new()
	_dev_btn.text = "[F9] DEV"
	_dev_btn.tooltip_text = "Toggle Dev Testing Sandbox Panel [F9]"
	_dev_btn.custom_minimum_size = Vector2(72, 28)
	_dev_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button(_dev_btn, "nav_frameless", UiTheme.EMERALD)
	_dev_btn.pressed.connect(func(): toggle_sandbox_panel())
	tl_h.add_child(_dev_btn)

	_mute_btn = Button.new()
	_mute_btn.icon = UiTheme.get_icon("ico_sound_on")
	_mute_btn.expand_icon = true
	_mute_btn.tooltip_text = "Toggle Audio"
	_mute_btn.custom_minimum_size = Vector2(28, 28)
	_apply_compact_icon_btn(_mute_btn, UiTheme.CYAN)
	_mute_btn.pressed.connect(func(): mute_toggled.emit())
	tl_h.add_child(_mute_btn)

	_net_lbl = Label.new()
	_net_lbl.text = "ONLINE"
	_net_lbl.visible = false
	_net_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_net_lbl.add_theme_font_size_override("font_size", 11)
	_net_lbl.add_theme_color_override("font_color", UiTheme.EMERALD)
	tl_h.add_child(_net_lbl)

	_perf_lbl = Label.new()
	_perf_lbl.text = "0 UNITS"
	_perf_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_perf_lbl.add_theme_font_size_override("font_size", 10)
	_perf_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	tl_h.add_child(_perf_lbl)
	_hud_root.add_child(tl)

	# 2. Top-Center Sculpted Bronze Clock Crest, Glowing Ascension Bar & Citadel Plaque (mockup-faithful!)
	var tc := VBoxContainer.new()
	tc.anchor_left = 0.5
	tc.anchor_right = 0.5
	tc.offset_left = -188
	tc.offset_right = 188
	tc.offset_top = 6
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_theme_constant_override("separation", 4)

	# Crown Clock Crest
	var clock_p := PanelContainer.new()
	clock_p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clock_p.custom_minimum_size = Vector2(236, 46)
	clock_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clk_sb := StyleBoxFlat.new()
	clk_sb.bg_color = Color(0.024, 0.036, 0.070, 0.95)
	clk_sb.border_color = Color("#C9A25B")
	clk_sb.set_border_width_all(2)
	clk_sb.border_width_bottom = 2
	clk_sb.set_corner_radius_all(5)
	clk_sb.content_margin_left = 18
	clk_sb.content_margin_right = 18
	clk_sb.content_margin_top = 3
	clk_sb.content_margin_bottom = 4
	clk_sb.shadow_color = Color(0, 0, 0, 0.72)
	clk_sb.shadow_size = 10
	clk_sb.shadow_offset = Vector2(0, 3)
	clock_p.add_theme_stylebox_override("panel", clk_sb)

	var c_col := VBoxContainer.new()
	c_col.alignment = BoxContainer.ALIGNMENT_CENTER
	c_col.add_theme_constant_override("separation", -3)
	c_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_lbl = UiTheme.make_label("PREP 10", UiTheme.font_hero, 22, Color("#FFF4D6"), 3)
	_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_map_lbl = UiTheme.make_label("CASUAL • VAELORA", UiTheme.font_display, 10, UiTheme.CYAN_BRIGHT, 2)
	_mode_map_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_col.add_child(_clock_lbl)
	c_col.add_child(_mode_map_lbl)
	clock_p.add_child(c_col)
	tc.add_child(clock_p)

	# Glowing Golden Ascension Progress Ribbon
	var asc_wrap := PanelContainer.new()
	asc_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	asc_wrap.custom_minimum_size = Vector2(318, 0)
	asc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var asc_sb := StyleBoxFlat.new()
	asc_sb.bg_color = Color(0.020, 0.030, 0.058, 0.88)
	asc_sb.border_color = Color(0.75, 0.59, 0.32, 0.72)
	asc_sb.set_border_width_all(1)
	asc_sb.set_corner_radius_all(4)
	asc_sb.content_margin_left = 10
	asc_sb.content_margin_right = 10
	asc_sb.content_margin_top = 3
	asc_sb.content_margin_bottom = 4
	asc_wrap.add_theme_stylebox_override("panel", asc_sb)
	var d_col := VBoxContainer.new()
	d_col.add_theme_constant_override("separation", 2)
	d_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d_top := HBoxContainer.new()
	d_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dl_hdr := UiTheme.make_label("ASCENSION", UiTheme.font_display, 10, Color("#F3D792"), 2)
	dl_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_lbl = UiTheme.make_label("02:30", UiTheme.font_mono, 11, UiTheme.GOLD_BRIGHT, 2)
	d_top.add_child(dl_hdr)
	d_top.add_child(_draft_lbl)
	d_col.add_child(d_top)
	_draft_next_bar = ProgressBar.new()
	_draft_next_bar.show_percentage = false
	_draft_next_bar.custom_minimum_size = Vector2(0, 7)
	_draft_next_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.set_progress_fill(_draft_next_bar, Color("#F5B942"), Color(0.03, 0.04, 0.08, 0.96), 3)
	d_col.add_child(_draft_next_bar)
	asc_wrap.add_child(d_col)
	tc.add_child(asc_wrap)

	# Citadel Ownership & Sudden Death Nameplate Plaque
	var cit_p := PanelContainer.new()
	cit_p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cit_p.custom_minimum_size = Vector2(268, 26)
	cit_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cit_sb := StyleBoxFlat.new()
	cit_sb.bg_color = Color(0.020, 0.030, 0.060, 0.92)
	cit_sb.border_color = Color("#A88448")
	cit_sb.set_border_width_all(1)
	cit_sb.border_width_bottom = 2
	cit_sb.set_corner_radius_all(4)
	cit_sb.content_margin_left = 12
	cit_sb.content_margin_right = 12
	cit_sb.content_margin_top = 2
	cit_sb.content_margin_bottom = 3
	cit_p.add_theme_stylebox_override("panel", cit_sb)
	var cit_h := HBoxContainer.new()
	cit_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cit_h.add_theme_constant_override("separation", 10)
	cit_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_citadel_lbl = UiTheme.make_label("CITADEL: NEUTRAL", UiTheme.font_display, 11, UiTheme.GOLD_BRIGHT, 2)
	_sd_lbl = UiTheme.make_label("SD 30:00", UiTheme.font_mono, 10, UiTheme.TEXT_SECONDARY, 2)
	cit_h.add_child(_citadel_lbl)
	cit_h.add_child(_sd_lbl)
	cit_p.add_child(cit_h)
	tc.add_child(cit_p)

	# Announcer Banner (sleek compact ribbon so it never blocks central combat)
	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_panel(_banner_panel, UiTheme.GOLD, 8, 8, 1, Color(0.02, 0.035, 0.07, 0.88))
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 1)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_head = Label.new()
	_banner_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_head.add_theme_font_override("font", UiTheme.font_hero)
	_banner_head.add_theme_font_size_override("font_size", 16)
	_banner_head.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 11)
	_banner_sub.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	bv.add_child(_banner_head)
	bv.add_child(_banner_sub)
	_banner_panel.add_child(bv)
	tc.add_child(_banner_panel)

	_feed_vbox = VBoxContainer.new()
	_feed_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed_vbox.add_theme_constant_override("separation", 3)
	tc.add_child(_feed_vbox)
	_hud_root.add_child(tc)

func _build_hud_prep_briefing() -> void:
	_prep_panel = PanelContainer.new()
	_prep_panel.custom_minimum_size = Vector2(720, 0)
	_prep_panel.clip_contents = true
	_prep_panel.anchor_left = 0.5
	_prep_panel.anchor_right = 0.5
	_prep_panel.offset_left = -360
	_prep_panel.offset_right = 360
	_prep_panel.offset_top = 98
	_prep_panel.visible = false
	UiTheme.apply_panel(_prep_panel, UiTheme.GOLD, 12, 16, 2, UiTheme.BG_PANEL)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	_prep_panel.add_child(pv)

	var ptop := HBoxContainer.new()
	ptop.add_theme_constant_override("separation", 8)
	_prep_title = Label.new()
	_prep_title.text = "SELECT YOUR STARTING PRODUCTION LINE"
	_prep_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prep_title.add_theme_font_override("font", UiTheme.font_display)
	_prep_title.add_theme_font_size_override("font_size", 15)
	_prep_title.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	_prep_timer_lbl = Label.new()
	_prep_timer_lbl.text = "10s"
	_prep_timer_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_prep_timer_lbl.add_theme_font_size_override("font_size", 20)
	_prep_timer_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	ptop.add_child(_prep_title)
	ptop.add_child(_prep_timer_lbl)
	pv.add_child(ptop)

	var pcards := HBoxContainer.new()
	pcards.add_theme_constant_override("separation", 8)
	for sl in FactionData.SPAWN_LINES:
		var lid: String = sl["id"]
		var col: Color = sl["color"]
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 98)
		UiTheme.apply_button(b, "card", col)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		var ctop := HBoxContainer.new()
		ctop.add_theme_constant_override("separation", 7)
		var pframe := PanelContainer.new()
		UiTheme.apply_panel(pframe, col, 6, 2, 0, Color(0.02, 0.03, 0.06, 0.95))
		var ptex := TextureRect.new()
		ptex.texture = UiTheme.get_portrait(lid)
		ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ptex.custom_minimum_size = Vector2(44, 44)
		pframe.add_child(ptex)
		ctop.add_child(pframe)
		var cname_v := VBoxContainer.new()
		cname_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cname_v.add_theme_constant_override("separation", 2)
		var key_row := HBoxContainer.new()
		key_row.add_child(UiTheme.make_keycap(sl["hotkey"], col))
		cname_v.add_child(key_row)
		var nm := Label.new()
		nm.text = str(sl["label"]).to_upper()
		nm.clip_text = true
		nm.add_theme_font_override("font", UiTheme.font_display)
		nm.add_theme_font_size_override("font_size", 12)
		cname_v.add_child(nm)
		ctop.add_child(cname_v)
		cv.add_child(ctop)

		var hl := Label.new()
		hl.text = sl["hint"]
		hl.clip_text = true
		hl.add_theme_font_size_override("font_size", 10)
		hl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		cv.add_child(hl)
		UiTheme.attach_card_content(b, cv, 10, 8)
		UiTheme.bind_hover_juice(b, sound, 1.025)
		b.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "set_spawn_line", "player_id": sim.human_slot, "line": lid})
				if sound != null:
					sound.play_ui_click()
		)
		pcards.add_child(b)
		_prep_cards[lid] = {"btn": b, "portrait": ptex, "name": nm, "hint": hl}
	pv.add_child(pcards)

	var phint := Label.new()
	phint.text = "Armies deploy at 0s • Rock-Paper-Scissors counters grant +35% damage"
	phint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phint.add_theme_font_size_override("font_size", 11)
	phint.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	pv.add_child(phint)
	_hud_root.add_child(_prep_panel)

func _build_hud_scoreboard() -> void:
	var lb := PanelContainer.new()
	lb.custom_minimum_size = Vector2(300, 0)
	lb.anchor_left = 1.0
	lb.anchor_right = 1.0
	lb.offset_left = -312
	lb.offset_right = -8
	lb.offset_top = 8
	lb.add_theme_stylebox_override("panel", UiTheme.make_ornate_style("sm", 18))

	var lbv := VBoxContainer.new()
	lbv.add_theme_constant_override("separation", 5)
	lb.add_child(lbv)

	var lbh := HBoxContainer.new()
	lbh.add_theme_constant_override("separation", 6)
	var lbt := Label.new()
	lbt.text = "COMMANDERS"
	lbt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbt.add_theme_font_override("font", UiTheme.font_display)
	lbt.add_theme_font_size_override("font_size", 14)
	lbt.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	lbh.add_child(lbt)

	var mass_c := Button.new()
	mass_c.text = "Citadel [F3]"
	mass_c.icon = UiTheme.get_icon("ico_attack")
	mass_c.expand_icon = true
	mass_c.custom_minimum_size = Vector2(98, 24)
	mass_c.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button(mass_c, "pill", UiTheme.GOLD_DYN)
	mass_c.pressed.connect(func():
		if cam_ctrl != null:
			cam_ctrl.mass_attack(Vector2.ZERO)
	)
	lbh.add_child(mass_c)

	_lb_toggle_btn = Button.new()
	_lb_toggle_btn.text = "▾"
	_lb_toggle_btn.custom_minimum_size = Vector2(24, 24)
	UiTheme.apply_button(_lb_toggle_btn, "ghost", UiTheme.CYAN)
	_lb_toggle_btn.pressed.connect(func():
		_lb_collapsed = not _lb_collapsed
		_lb_rows_box.visible = not _lb_collapsed
		_lb_toggle_btn.text = "▸" if _lb_collapsed else "▾"
	)
	lbh.add_child(_lb_toggle_btn)
	lbv.add_child(lbh)

	_lb_rows_box = VBoxContainer.new()
	_lb_rows_box.add_theme_constant_override("separation", 3)
	lbv.add_child(_lb_rows_box)
	_hud_root.add_child(lb)

func _build_hud_minimap_dock() -> void:
	# Circular Astrolabe Radar nested cleanly beneath hud_minimap_bezel.png!
	var dock := Control.new()
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = 10
	dock.offset_right = 264
	dock.offset_top = -274
	dock.offset_bottom = -8
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_minimap = MinimapControl.new()
	_minimap.position = Vector2(29, 22)
	_minimap.size = Vector2(194, 194)
	dock.add_child(_minimap)

	var bez_tex := UiTheme.get_ui_tex("hud_minimap_bezel.png")
	if bez_tex != null:
		var bezel := TextureRect.new()
		bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bezel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bezel.texture = bez_tex
		bezel.position = Vector2(5, -2)
		bezel.size = Vector2(242, 242)
		bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dock.add_child(bezel)

	var mhint_p := PanelContainer.new()
	mhint_p.position = Vector2(20, 242)
	mhint_p.custom_minimum_size = Vector2(214, 22)
	mhint_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_panel(mhint_p, UiTheme.GOLD_DIM, 6, 3, 0, Color(0.025, 0.038, 0.075, 0.92))
	_minimap_hint_lbl = Label.new()
	_minimap_hint_lbl.text = "LMB: Pan • RMB: Move • A/R/P: Cmd"
	_minimap_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_hint_lbl.add_theme_font_size_override("font_size", 10)
	_minimap_hint_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	_minimap_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mhint_p.add_child(_minimap_hint_lbl)
	dock.add_child(mhint_p)
	_hud_root.add_child(dock)

func _flat_art_button(btn: Button) -> void:
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())

func _build_hud_command_console() -> void:
	# Ornate bronze command deck (mockup: hero medallion + painted orders + art unit cards)
	var console := Control.new()
	console.anchor_left = 0.5
	console.anchor_right = 0.5
	console.anchor_top = 1.0
	console.anchor_bottom = 1.0
	console.offset_left = -478
	console.offset_right = 478
	console.offset_top = -196
	console.offset_bottom = -4
	console.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_panel := Panel.new()
	bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_panel.offset_left = 58
	bg_panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_style("sm", 0))
	bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.attach_gems(bg_panel, "sm", false)
	console.add_child(bg_panel)

	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 166)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 16)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	console.add_child(pad)

	var main_h := HBoxContainer.new()
	main_h.add_theme_constant_override("separation", 16)
	pad.add_child(main_h)

	# ---- Hero info column ----
	var hero_v := VBoxContainer.new()
	hero_v.custom_minimum_size = Vector2(238, 0)
	hero_v.add_theme_constant_override("separation", 5)
	main_h.add_child(hero_v)

	_hero_title_lbl = UiTheme.make_label("HERO • ★0", UiTheme.font_display, 17, UiTheme.GOLD_BRIGHT, 2)
	hero_v.add_child(_hero_title_lbl)

	_hero_hp_bar = ProgressBar.new()
	_hero_hp_bar.show_percentage = false
	_hero_hp_bar.custom_minimum_size = Vector2(0, 11)
	UiTheme.set_progress_fill(_hero_hp_bar, Color("#3BD16F"), Color(0.02, 0.04, 0.04, 0.95), 3)
	hero_v.add_child(_hero_hp_bar)
	_hero_sh_bar = ProgressBar.new()
	_hero_sh_bar.show_percentage = false
	_hero_sh_bar.custom_minimum_size = Vector2(0, 7)
	UiTheme.set_progress_fill(_hero_sh_bar, Color("#38BDF8"), Color(0.02, 0.03, 0.06, 0.95), 3)
	hero_v.add_child(_hero_sh_bar)

	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 10)
	_hero_stats_lbl = UiTheme.make_label("720/720 HP", UiTheme.font_semibold, 12, Color("#C9D3E2"))
	_hero_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(_hero_stats_lbl)
	stat_row.add_child(UiTheme.make_icon_rect("ico_essence", Vector2(15, 15)))
	_essence_lbl = UiTheme.make_label("0", UiTheme.font_semibold, 15, UiTheme.CYAN_BRIGHT, 2)
	stat_row.add_child(_essence_lbl)
	hero_v.add_child(stat_row)

	var ord_h := HBoxContainer.new()
	ord_h.add_theme_constant_override("separation", 4)
	for o_spec in [
		{"txt": "F1", "icon": "ab_deity_strike", "tip": "Select Hero [F1 / 2x Snap / Hold Follow]", "fn": func(): if cam_ctrl: cam_ctrl.select_hero(true)},
		{"txt": "F2", "icon": "ab_deity_aegis", "tip": "Select All Army [F2 / Alt+F2 No Hero]", "fn": func(): if cam_ctrl: cam_ctrl.select_all_army(false)},
		{"txt": "Atk", "icon": "cmd_attack", "tip": "Attack-Move on Ground/Minimap [A]", "fn": func(): if cam_ctrl: cam_ctrl.begin_attack_mode(false)},
		{"txt": "Pat", "icon": "cmd_patrol", "tip": "Patrol on Ground/Minimap [P]", "fn": func(): if cam_ctrl: cam_ctrl.begin_patrol_mode(false)},
		{"txt": "Rly", "icon": "cmd_rally", "tip": "Set Spawn Rally on Ground/Minimap [R]", "fn": func(): if cam_ctrl: cam_ctrl.begin_rally_mode(false)},
		{"txt": "Alert", "icon": "cmd_alert", "tip": "Jump Alert / Base [Space / Backspace]", "fn": func(): if cam_ctrl: cam_ctrl.jump_to_alert_or_base()},
	]:
		var ob := Button.new()
		ob.tooltip_text = o_spec["tip"]
		ob.custom_minimum_size = Vector2(38, 56)
		_flat_art_button(ob)
		var obv := VBoxContainer.new()
		obv.add_theme_constant_override("separation", 1)
		var ic := UiTheme.make_art_frame(UiTheme.get_painted_icon(str(o_spec["icon"])), Vector2(38, 38), false, UiTheme.CYAN, "xs")
		obv.add_child(ic)
		var ol := UiTheme.make_label(str(o_spec["txt"]), UiTheme.font_semibold, 11, Color("#D8DEE9"))
		ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		obv.add_child(ol)
		UiTheme.attach_card_content(ob, obv, 0, 0)
		UiTheme.bind_hover_juice(ob, sound, 1.08)
		ob.pressed.connect(o_spec["fn"])
		ord_h.add_child(ob)
	hero_v.add_child(ord_h)

	# Hidden-but-kept stat labels (still updated each frame; shown in the ribbon)
	var ribbon := HBoxContainer.new()
	ribbon.add_theme_constant_override("separation", 8)
	_kills_lbl = UiTheme.make_label("0 KILLS", UiTheme.font_semibold, 11, Color("#C9D3E2"))
	_sel_lbl = UiTheme.make_label("ARMY 0/110", UiTheme.font_semibold, 11, UiTheme.TEXT_SECONDARY)
	ribbon.add_child(_kills_lbl)
	ribbon.add_child(_sel_lbl)

	# ---- 4 painted unit cards ----
	var cards_v := VBoxContainer.new()
	cards_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_v.add_theme_constant_override("separation", 5)
	main_h.add_child(cards_v)

	var tier_row := HBoxContainer.new()
	tier_row.add_theme_constant_override("separation", 8)
	tier_row.add_child(ribbon)
	_tier_lbl = UiTheme.make_label("T1: SHARD (0/40)", UiTheme.font_display, 12, UiTheme.GOLD_BRIGHT)
	_tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tier_row.add_child(_tier_lbl)
	cards_v.add_child(tier_row)
	_tier_bar = ProgressBar.new()
	_tier_bar.show_percentage = false
	_tier_bar.custom_minimum_size = Vector2(0, 4)
	UiTheme.set_progress_fill(_tier_bar, UiTheme.GOLD)
	cards_v.add_child(_tier_bar)

	var sp_h := HBoxContainer.new()
	sp_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp_h.add_theme_constant_override("separation", 8)
	cards_v.add_child(sp_h)
	for sl in FactionData.SPAWN_LINES:
		var lid: String = sl["id"]
		var acol: Color = sl["color"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(86, 112)
		btn.tooltip_text = "%s (%s) — %s" % [sl["label"], sl["rps"], sl["hint"]]
		_flat_art_button(btn)

		var holder := UiTheme.make_art_frame(UiTheme.get_portrait(lid), Vector2(86, 112), false, acol, "xs")
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ptex := holder.get_node("Art") as TextureRect
		holder.add_child(UiTheme.make_caption_shade(0.46))
		var glow := UiTheme.make_select_glow(UiTheme.CYAN_BRIGHT)
		glow.visible = false
		holder.add_child(glow)

		var key := UiTheme.make_keycap(sl["hotkey"], acol)
		key.position = Vector2(6, 6)
		holder.add_child(key)
		var role_l := UiTheme.make_label(str(sl["rps"]), UiTheme.font_semibold, 10, acol.lightened(0.35), 3)
		role_l.anchor_left = 1.0
		role_l.anchor_right = 1.0
		role_l.offset_left = -80
		role_l.offset_right = -7
		role_l.offset_top = 6
		role_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		holder.add_child(role_l)

		var cap := VBoxContainer.new()
		cap.anchor_left = 0.0
		cap.anchor_right = 1.0
		cap.anchor_top = 1.0
		cap.anchor_bottom = 1.0
		cap.offset_left = 4
		cap.offset_right = -4
		cap.offset_top = -46
		cap.offset_bottom = -7
		cap.add_theme_constant_override("separation", 1)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nm_l := UiTheme.make_label(str(sl["label"]).to_upper(), UiTheme.font_display, 13, Color("#FFF4DA"), 3)
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.clip_text = true
		nm_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cap.add_child(nm_l)
		var h_l := UiTheme.make_label(str(sl["hint"]).split("•")[-1].strip_edges(), UiTheme.font_semibold, 9, Color("#C3CCDA"), 2)
		h_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h_l.clip_text = true
		h_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cap.add_child(h_l)
		var wave_bar := ProgressBar.new()
		wave_bar.show_percentage = false
		wave_bar.custom_minimum_size = Vector2(0, 4)
		UiTheme.set_progress_fill(wave_bar, acol.lightened(0.15))
		cap.add_child(wave_bar)
		holder.add_child(cap)

		btn.add_child(holder)
		UiTheme.ignore_mouse_recursive(btn, true)
		UiTheme.bind_hover_juice(btn, sound, 1.04)
		btn.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "set_spawn_line", "player_id": sim.human_slot, "line": lid})
				if sound != null:
					sound.play_ui_click()
		)
		sp_h.add_child(btn)
		_spawn_cards[lid] = {
			"btn": btn, "portrait": ptex, "name": nm_l, "role": role_l,
			"hint": h_l, "prog": wave_bar, "active": false, "glow": glow,
		}

	# ---- Hero medallion (overlaps the deck's left edge, like the mockup) ----
	_hero_card_btn = Button.new()
	_hero_card_btn.position = Vector2(0, 22)
	_hero_card_btn.size = Vector2(150, 150)
	_hero_card_btn.tooltip_text = "Select Hero [F1]"
	_flat_art_button(_hero_card_btn)
	var med_holder := Control.new()
	med_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	med_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner_pad := 22
	_hero_portrait_tex = TextureRect.new()
	_hero_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_portrait_tex.texture = UiTheme.get_portrait("hero_golem")
	_hero_portrait_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_portrait_tex.offset_left = inner_pad
	_hero_portrait_tex.offset_right = -inner_pad
	_hero_portrait_tex.offset_top = inner_pad
	_hero_portrait_tex.offset_bottom = -inner_pad
	_hero_portrait_tex.material = UiTheme.make_portrait_mask_material(true)
	_hero_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	med_holder.add_child(_hero_portrait_tex)
	var med_tex := UiTheme.get_ui_tex("portrait_medallion_frame.png")
	if med_tex != null:
		var med_bezel := TextureRect.new()
		med_bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		med_bezel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		med_bezel.texture = med_tex
		med_bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		med_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		med_holder.add_child(med_bezel)
	_hero_card_btn.add_child(med_holder)
	UiTheme.bind_hover_juice(_hero_card_btn, sound, 1.04)
	_hero_card_btn.pressed.connect(func():
		if cam_ctrl != null:
			cam_ctrl.select_hero(true)
	)
	console.add_child(_hero_card_btn)
	_console_root = console
	_hud_root.add_child(console)

func _build_hud_forge_dock() -> void:
	var forge := Control.new()
	forge.anchor_left = 1.0
	forge.anchor_right = 1.0
	forge.anchor_top = 1.0
	forge.anchor_bottom = 1.0
	forge.offset_left = -318
	forge.offset_right = -8
	forge.offset_top = -214
	forge.offset_bottom = -4
	forge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_style("sm", 16))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	forge.add_child(panel)

	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 6)
	panel.add_child(uv)
	var utitle := UiTheme.make_label("MONOLITH FORGE", UiTheme.font_display, 16, Color("#FFE9A8"), 2)
	utitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	uv.add_child(utitle)

	var ico_map := {"weapons": "forge_weapon", "plating": "forge_monolith", "cadence": "forge_warp", "outpost": "forge_outpost"}
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ugrid.add_theme_constant_override("h_separation", 8)
	ugrid.add_theme_constant_override("v_separation", 6)
	for u_spec in FactionData.UPGRADES:
		var uid: String = u_spec["id"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 70)
		btn.tooltip_text = "%s — %s" % [str(u_spec["name"]), str(u_spec["desc"])]
		UiTheme.apply_button(btn, "card", UiTheme.GOLD)
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override("separation", 8)
		var ic := UiTheme.make_art_frame(UiTheme.get_painted_icon(str(ico_map.get(uid, "forge_weapon"))), Vector2(46, 46), false, UiTheme.GOLD, "xs")
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bh.add_child(ic)
		var bv := VBoxContainer.new()
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bv.add_theme_constant_override("separation", 1)
		var nml := UiTheme.make_label(str(u_spec["name"]).split(" ")[0], UiTheme.font_semibold, 14, Color("#F3EBD6"))
		nml.clip_text = true
		bv.add_child(nml)
		var cost_r := HBoxContainer.new()
		cost_r.add_theme_constant_override("separation", 3)
		var ess_ico := UiTheme.make_icon_rect("ico_essence", Vector2(12, 12))
		cost_r.add_child(ess_ico)
		var cstl := UiTheme.make_label("%d" % int(u_spec["base_cost"]), UiTheme.font_semibold, 13, UiTheme.CYAN_BRIGHT)
		cost_r.add_child(cstl)
		var lvll := UiTheme.make_label("0/%d" % int(u_spec["max_lvl"]), UiTheme.font_semibold, 11, UiTheme.TEXT_SECONDARY)
		lvll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvll.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_r.add_child(lvll)
		bv.add_child(cost_r)
		var pbar := ProgressBar.new()
		pbar.show_percentage = false
		pbar.custom_minimum_size = Vector2(0, 4)
		UiTheme.set_progress_fill(pbar, UiTheme.CYAN)
		bv.add_child(pbar)
		bh.add_child(bv)
		UiTheme.attach_card_content(btn, bh, 7, 6)
		btn.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "buy_upgrade", "player_id": sim.human_slot, "upgrade": uid})
				if sound != null:
					sound.play_ui_click()
		)
		ugrid.add_child(btn)
		_upg_cards[uid] = {"btn": btn, "lvl_lbl": lvll, "cost_lbl": cstl, "bar": pbar, "icon": ic, "ess_ico": ess_ico}
	uv.add_child(ugrid)
	_forge_root = forge
	_hud_root.add_child(forge)

func _build_spectate_bar() -> void:
	_spectate_bar = UiTheme.make_ornate_panel("sm", false, 20)
	_spectate_bar.anchor_left = 0.5
	_spectate_bar.anchor_right = 0.5
	_spectate_bar.anchor_top = 1.0
	_spectate_bar.anchor_bottom = 1.0
	_spectate_bar.offset_left = -385
	_spectate_bar.offset_right = 385
	_spectate_bar.offset_top = -78
	_spectate_bar.offset_bottom = -12
	_spectate_bar.visible = false

	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 12)
	var badge := UiTheme.make_label("SPECTATING", UiTheme.font_hero, 14, UiTheme.CYAN_BRIGHT, 2)
	sh.add_child(badge)

	_spectate_follow_lbl = UiTheme.make_label("CLICK COMMANDER TO VIEW", UiTheme.font_semibold, 11, UiTheme.TEXT_SECONDARY)
	_spectate_follow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spectate_follow_lbl.clip_text = true
	sh.add_child(_spectate_follow_lbl)

	if sim == null or not sim.is_networked:
		for spd in [1.0, 2.0, 4.0]:
			var sb := Button.new()
			sb.text = "%dx" % int(spd)
			sb.custom_minimum_size = Vector2(40, 30)
			UiTheme.apply_button(sb, "pill_active" if spd == 1.0 else "pill", UiTheme.CYAN)
			var spd_v: float = spd
			sb.pressed.connect(func():
				for k in _spectate_speed_btns.keys():
					UiTheme.apply_button(_spectate_speed_btns[k] as Button, "pill_active" if absf(float(k) - spd_v) < 0.01 else "pill", UiTheme.CYAN)
				spectate_speed_changed.emit(spd_v)
				if sound != null:
					sound.play_ui_click()
			)
			sh.add_child(sb)
			_spectate_speed_btns[spd_v] = sb

	var leave_b := Button.new()
	leave_b.text = "LEAVE MATCH"
	leave_b.custom_minimum_size = Vector2(118, 32)
	UiTheme.apply_button(leave_b, "danger", UiTheme.CRIMSON)
	leave_b.pressed.connect(func(): return_to_menu_requested.emit())
	sh.add_child(leave_b)

	_spectate_bar.add_child(sh)
	_hud_root.add_child(_spectate_bar)

func _build_replay_bar() -> void:
	_replay_bar = PanelContainer.new()
	_replay_bar.anchor_left = 0.5
	_replay_bar.anchor_right = 0.5
	_replay_bar.offset_left = -180
	_replay_bar.offset_right = 180
	_replay_bar.offset_top = 96
	_replay_bar.visible = false
	UiTheme.apply_panel(_replay_bar, UiTheme.CYAN, 10, 8, 0, UiTheme.BG_PANEL)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	var rl := Label.new()
	rl.text = "● REPLAY"
	rl.add_theme_font_override("font", UiTheme.font_display)
	rl.add_theme_font_size_override("font_size", 11)
	rl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	rh.add_child(rl)
	for spd_raw in [1.0, 2.0, 4.0]:
		var spd: float = float(spd_raw)
		var sbtn := Button.new()
		sbtn.text = "%dx" % int(spd)
		sbtn.custom_minimum_size = Vector2(36, 26)
		UiTheme.apply_button(sbtn, "pill_active" if spd == 1.0 else "pill", UiTheme.CYAN)
		var target_spd: float = spd
		sbtn.pressed.connect(func():
			replay_speed_changed.emit(target_spd)
			for k_raw in _replay_speed_btns.keys():
				var k := float(k_raw)
				UiTheme.apply_button(_replay_speed_btns[k_raw] as Button, "pill_active" if is_equal_approx(k, target_spd) else "pill", UiTheme.CYAN)
		)
		rh.add_child(sbtn)
		_replay_speed_btns[spd] = sbtn
	var ex_btn := Button.new()
	ex_btn.text = "EXIT REPLAY"
	ex_btn.custom_minimum_size = Vector2(0, 26)
	UiTheme.apply_button(ex_btn, "danger", UiTheme.CRIMSON)
	ex_btn.pressed.connect(func(): exit_replay_requested.emit())
	rh.add_child(ex_btn)
	_replay_bar.add_child(rh)
	_hud_root.add_child(_replay_bar)

func _build_draft_showcase() -> void:
	_draft_layer = ColorRect.new()
	_draft_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draft_layer.color = Color(0.012, 0.018, 0.045, 0.88)
	_draft_layer.visible = false
	var d_center := CenterContainer.new()
	d_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var d_panel := PanelContainer.new()
	d_panel.custom_minimum_size = Vector2(1030, 0)
	UiTheme.apply_panel(d_panel, UiTheme.GOLD, 14, 22, 3, UiTheme.BG_PANEL)

	var d_v := VBoxContainer.new()
	d_v.add_theme_constant_override("separation", 12)
	d_panel.add_child(d_v)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 12)
	_draft_title_lbl = Label.new()
	_draft_title_lbl.text = "ASCENSION DRAFT — ROUND 1"
	_draft_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_title_lbl.add_theme_font_override("font", UiTheme.font_hero)
	_draft_title_lbl.add_theme_font_size_override("font_size", 24)
	_draft_title_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	_draft_timer_lbl = Label.new()
	_draft_timer_lbl.text = "15s"
	_draft_timer_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_draft_timer_lbl.add_theme_font_size_override("font_size", 24)
	_draft_timer_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	d_top.add_child(_draft_title_lbl)
	d_top.add_child(_draft_timer_lbl)
	d_v.add_child(d_top)

	_draft_timer_bar = ProgressBar.new()
	_draft_timer_bar.show_percentage = false
	_draft_timer_bar.custom_minimum_size = Vector2(0, 7)
	UiTheme.set_progress_fill(_draft_timer_bar, UiTheme.GOLD)
	d_v.add_child(_draft_timer_bar)

	_draft_cards_box = HBoxContainer.new()
	_draft_cards_box.add_theme_constant_override("separation", 16)
	d_v.add_child(_draft_cards_box)

	var d_bot := HBoxContainer.new()
	d_bot.add_theme_constant_override("separation", 12)
	_draft_status_lbl = Label.new()
	_draft_status_lbl.text = "Select 1 of 4 Hero Golem Evolutions ([1-4] or Click)"
	_draft_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_status_lbl.add_theme_font_size_override("font_size", 13)
	_draft_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	_draft_reroll_btn = Button.new()
	_draft_reroll_btn.text = "REROLL (1) [R]"
	_draft_reroll_btn.custom_minimum_size = Vector2(228, 44)
	UiTheme.apply_button(_draft_reroll_btn, "gold", UiTheme.GOLD)
	_draft_reroll_btn.pressed.connect(func():
		if sim != null and sim.draft_active:
			sim.enqueue_command({"type": "draft_reroll", "player_id": sim.human_slot})
			if sound != null:
				sound.play_ui_click()
	)
	d_bot.add_child(_draft_status_lbl)
	d_bot.add_child(_draft_reroll_btn)
	d_v.add_child(d_bot)

	d_center.add_child(d_panel)
	_draft_layer.add_child(d_center)
	_root.add_child(_draft_layer)

func _build_pause_menu() -> void:
	_pause_layer = ColorRect.new()
	_pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.color = Color(0.012, 0.020, 0.048, 0.80)
	_pause_layer.visible = false
	_pause_layer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
			toggle_pause_menu()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 0)
	UiTheme.apply_panel(card, UiTheme.GOLD, 14, 20, 3, UiTheme.BG_PANEL)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var crest_c := CenterContainer.new()
	var c_tex := UiTheme.get_ui_tex("title_crest_emblem.png")
	if c_tex != null:
		var ctr := TextureRect.new()
		ctr.texture = c_tex
		ctr.custom_minimum_size = Vector2(52, 52)
		ctr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ctr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_c.add_child(ctr)
	v.add_child(crest_c)

	var hdr := Label.new()
	hdr.text = "TACTICAL SYSTEM MENU"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", UiTheme.font_hero)
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	v.add_child(hdr)

	v.add_child(UiTheme.make_divider())

	var res_b := Button.new()
	res_b.text = "RESUME MATCH [ESC]"
	res_b.custom_minimum_size = Vector2(0, 46)
	UiTheme.apply_button(res_b, "gold", UiTheme.GOLD)
	res_b.pressed.connect(func(): toggle_pause_menu())
	v.add_child(res_b)

	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)

	_pause_lock_btn = Button.new()
	_pause_lock_btn.text = "Edge-Lock [L]: ON"
	_pause_lock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_lock_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(_pause_lock_btn, "pill", UiTheme.CYAN)
	_pause_lock_btn.pressed.connect(func():
		if cam_ctrl != null:
			cam_ctrl.set_mouse_confined(not cam_ctrl.mouse_confined)
	)
	q_row.add_child(_pause_lock_btn)

	_pause_mute_btn = Button.new()
	_pause_mute_btn.text = "Audio: ON"
	_pause_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_mute_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(_pause_mute_btn, "pill", UiTheme.CYAN)
	_pause_mute_btn.pressed.connect(func(): mute_toggled.emit())
	q_row.add_child(_pause_mute_btn)

	var fs_b := Button.new()
	fs_b.text = "Fullscreen"
	fs_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_b.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(fs_b, "pill", UiTheme.CYAN)
	fs_b.pressed.connect(func():
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	q_row.add_child(fs_b)
	v.add_child(q_row)

	v.add_child(_build_settings_controls_box())

	var rps_p := PanelContainer.new()
	UiTheme.apply_panel(rps_p, UiTheme.BORDER_SUBTLE, 8, 9, 0, UiTheme.BG_RECESSED)
	var rps_h := HBoxContainer.new()
	rps_h.add_theme_constant_override("separation", 12)
	var rps_left := Label.new()
	rps_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rps_left.text = "COUNTERS (+35% DMG)\n[Z] Vanguard > Swarm  •  [X] Swarm > Marksman\n[C] Disruptor > Swarm  •  [V] Marksman > Van/Dis"
	rps_left.add_theme_font_size_override("font_size", 10)
	rps_left.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	var rps_right := Label.new()
	rps_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rps_right.text = "COMMAND HOTKEYS\n[A] Atk-Move  •  [P] Patrol  •  [R] Rally\n[Ctrl/Alt+1-9] Groups  •  [Space] Alert  •  [Tab] Sub"
	rps_right.add_theme_font_size_override("font_size", 10)
	rps_right.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	rps_h.add_child(rps_left)
	rps_h.add_child(rps_right)
	rps_p.add_child(rps_h)
	v.add_child(rps_p)

	_pause_sim_btn = Button.new()
	_pause_sim_btn.text = "RETURN TO MAIN MENU"
	_pause_sim_btn.custom_minimum_size = Vector2(0, 40)
	UiTheme.apply_button(_pause_sim_btn, "danger", UiTheme.CRIMSON)
	_pause_sim_btn.pressed.connect(func():
		_pause_layer.visible = false
		pause_menu_changed.emit(false)
		return_to_menu_requested.emit()
	)
	v.add_child(_pause_sim_btn)

	_root.add_child(_pause_layer)

func _unhandled_input(event: InputEvent) -> void:
	if _cinematic_active:
		if event is InputEventKey and event.pressed and not event.echo:
			var ckev := event as InputEventKey
			if ckev.keycode == KEY_SPACE or ckev.keycode == KEY_ENTER or ckev.keycode == KEY_ESCAPE:
				_finish_victory_cinematic()
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseButton and event.pressed:
			_finish_victory_cinematic()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_ESCAPE and _settings_layer != null and _settings_layer.visible:
			_close_settings_modal()
			get_viewport().set_input_as_handled()
			return
		if kev.keycode == KEY_ESCAPE and _pause_layer != null and _pause_layer.visible:
			toggle_pause_menu()
			get_viewport().set_input_as_handled()
			return
	if sim == null or not sim.draft_active or (_main_menu != null and _main_menu.visible):
		return
	var human := sim.players[sim.human_slot]
	if human.draft_picked:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode >= KEY_1 and kev.keycode <= KEY_4:
			var idx := kev.keycode - KEY_1
			if idx < human.draft_choices.size():
				sim.enqueue_command({"type": "draft_pick", "player_id": sim.human_slot, "card_index": idx})
				if sound != null:
					sound.play_ui_click()
		elif kev.keycode == KEY_R and human.draft_rerolls_left > 0:
			sim.enqueue_command({"type": "draft_reroll", "player_id": sim.human_slot})
			if sound != null:
				sound.play_ui_click()

func _sync_draft_overlay(human: GolemSim.PlayerData) -> void:
	var menu_open := _main_menu != null and _main_menu.visible
	var should_open := sim.draft_active and not menu_open and not _victory_layer.visible and human.alive
	if should_open != _draft_ui_open:
		_draft_ui_open = should_open
		_draft_layer.visible = should_open
		_draft_rendered_sig = ""
		if cam_ctrl != null and not menu_open:
			cam_ctrl.set_modal_open(should_open)

	if not should_open:
		return

	_draft_title_lbl.text = "ASCENSION DRAFT — ROUND %d" % sim.draft_round
	_draft_timer_lbl.text = "%ds" % int(ceil(sim.draft_time_remaining))
	_draft_timer_bar.value = clampf((sim.draft_time_remaining / AscensionCards.DRAFT_PICK_SECONDS) * 100.0, 0.0, 100.0)

	var locked := 0
	var total_alive := 0
	for p in sim.players:
		if p.alive:
			total_alive += 1
			if p.draft_picked:
				locked += 1

	if human.draft_picked:
		_draft_status_lbl.text = "EVOLUTION LOCKED IN! Waiting for arena (%d / %d ready)..." % [locked, total_alive]
	else:
		_draft_status_lbl.text = "Select 1 of 4 Hero Golem Evolutions ([1-4] or Click)  •  %d / %d Ready" % [locked, total_alive]

	_draft_reroll_btn.disabled = human.draft_picked or human.draft_rerolls_left <= 0
	_draft_reroll_btn.text = "REROLL (%d left) [R]" % human.draft_rerolls_left

	var sig := "%d|%d|" % [sim.draft_round, 1 if human.draft_picked else 0]
	for c in human.draft_choices:
		sig += str(c["id"]) + ","
	if sig != _draft_rendered_sig:
		_draft_rendered_sig = sig
		_rebuild_draft_cards(human)

func _rebuild_draft_cards(human: GolemSim.PlayerData) -> void:
	for ch in _draft_cards_box.get_children():
		ch.queue_free()
	for i in range(human.draft_choices.size()):
		var card: Dictionary = human.draft_choices[i]
		var rarity: String = str(card["rarity"])
		var rcol: Color = AscensionCards.RARITY_COLORS.get(rarity, UiTheme.TEXT_SECONDARY)
		var cat_str := str(card["cat"])
		var vis_tag := str(card.get("visual", ""))
		var is_high := (rarity == "mythic" or rarity == "epic")

		# Architectural Obsidian & Brass Ascension Relic Card
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(236, 356)
		btn.disabled = human.draft_picked
		UiTheme.apply_button(btn, "card_active" if is_high else "card", rcol)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)

		var top_bar := HBoxContainer.new()
		top_bar.add_theme_constant_override("separation", 6)
		top_bar.add_child(UiTheme.make_keycap("%d" % (i + 1), rcol))
		var top_sp := Control.new()
		top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_bar.add_child(top_sp)
		top_bar.add_child(UiTheme.make_tag(rarity.to_upper(), rcol.lightened(0.25), Color(0.025, 0.04, 0.08, 0.94)))
		cv.add_child(top_bar)

		# Center Relic Showcase: 116x116 painted Ascension Relic inside obsidian frame
		var relic_tex := UiTheme.get_relic_icon(vis_tag, cat_str)
		var gly_c := CenterContainer.new()
		if relic_tex != null:
			gly_c.add_child(UiTheme.make_portrait_frame(relic_tex, Vector2(116, 116), rcol, 10, is_high))
		else:
			var fb_frame := PanelContainer.new()
			UiTheme.apply_panel(fb_frame, rcol, 10, 12, 0, Color(0.018, 0.026, 0.052, 0.94))
			fb_frame.add_child(UiTheme.ArcaneGlyph.new(Vector2(92, 92), cat_str, vis_tag, rcol))
			gly_c.add_child(fb_frame)
		cv.add_child(gly_c)

		if vis_tag != "":
			var vis_c := CenterContainer.new()
			vis_c.add_child(UiTheme.make_tag("✦ %s" % vis_tag.replace("_", " ").to_upper(), UiTheme.GOLD_BRIGHT, Color(0.04, 0.03, 0.015, 0.92)))
			cv.add_child(vis_c)

		cv.add_child(UiTheme.make_divider(Color(rcol.r, rcol.g, rcol.b, 0.40)))

		var nm := Label.new()
		nm.text = str(card["name"]).to_upper()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.add_theme_font_override("font", UiTheme.font_display)
		nm.add_theme_font_size_override("font_size", 13)
		nm.add_theme_color_override("font_color", Color("#FFFBEB") if is_high else UiTheme.TEXT_PRIMARY)
		cv.add_child(nm)

		var cat_l := Label.new()
		cat_l.text = cat_str.to_upper()
		cat_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cat_l.add_theme_font_override("font", UiTheme.font_semibold)
		cat_l.add_theme_font_size_override("font_size", 10)
		cat_l.add_theme_color_override("font_color", rcol.lightened(0.25))
		cv.add_child(cat_l)

		var desc := Label.new()
		desc.text = str(card["desc"])
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
		cv.add_child(desc)

		UiTheme.attach_card_content(btn, cv, 12, 12)
		UiTheme.ignore_mouse_recursive(btn, true)
		UiTheme.bind_hover_juice(btn, sound, 1.03)
		UiTheme.animate_fade_scale_in(btn, 0.16 + float(i) * 0.04)

		var idx := i
		btn.pressed.connect(func():
			if sim != null and sim.draft_active and not human.draft_picked:
				sim.enqueue_command({"type": "draft_pick", "player_id": sim.human_slot, "card_index": idx})
				if sound != null:
					sound.play_ui_click()
		)
		_draft_cards_box.add_child(btn)

func set_pause_label(paused: bool) -> void:
	if _pause_btn != null:
		_pause_btn.text = "Resume" if paused else "Pause"

func set_mute_label(is_muted: bool) -> void:
	_is_muted = is_muted
	if _mute_btn != null:
		_mute_btn.icon = UiTheme.get_icon("ico_sound_off" if is_muted else "ico_sound_on")
	if _pause_mute_btn != null:
		_pause_mute_btn.text = "Audio: MUTED" if is_muted else "Audio: ON"
	if _main_menu != null:
		_main_menu.set_mute_state(is_muted)

func _build_hud_tactical_strip() -> void:
	var h := HBoxContainer.new()
	h.anchor_left = 0.5
	h.anchor_right = 0.5
	h.anchor_top = 1.0
	h.anchor_bottom = 1.0
	h.offset_left = -444
	h.offset_right = 384
	h.offset_top = -218
	h.offset_bottom = -184
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_cg_panel = PanelContainer.new()
	_cg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_panel(_cg_panel, UiTheme.GOLD_DIM, 7, 5, 0, Color(0.018, 0.026, 0.052, 0.88))
	_cg_box = HBoxContainer.new()
	_cg_box.add_theme_constant_override("separation", 4)
	_cg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_panel.add_child(_cg_box)
	h.add_child(_cg_panel)

	var mid_sp := Control.new()
	mid_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(mid_sp)

	_sel_panel = PanelContainer.new()
	_sel_panel.visible = false
	_sel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_panel(_sel_panel, UiTheme.CYAN_DIM, 7, 5, 0, Color(0.018, 0.026, 0.052, 0.88))
	_sel_filter_box = HBoxContainer.new()
	_sel_filter_box.add_theme_constant_override("separation", 4)
	_sel_filter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sel_panel.add_child(_sel_filter_box)
	h.add_child(_sel_panel)

	_hud_root.add_child(h)

func _sync_tactical_strip() -> void:
	if _cg_box == null or _sel_filter_box == null or sim == null or cam_ctrl == null:
		return
	var cg_parts: Array[String] = []
	var cg_counts := {}
	for num in range(1, 10):
		if cam_ctrl.control_groups.has(num):
			var alive_cnt := 0
			for uid in cam_ctrl.control_groups[num]:
				var u := sim.get_unit(uid)
				if u != null and u.alive and u.owner == sim.human_slot:
					alive_cnt += 1
			if alive_cnt > 0:
				cg_counts[num] = alive_cnt
				cg_parts.append("%d:%d" % [num, alive_cnt])

	var kind_counts := {}
	var kind_order: Array[String] = []
	for uid in cam_ctrl.selected_ids.keys():
		var u := sim.get_unit(uid)
		if u != null and u.alive:
			if not kind_counts.has(u.kind):
				kind_counts[u.kind] = 0
				kind_order.append(u.kind)
			kind_counts[u.kind] = int(kind_counts[u.kind]) + 1
	kind_order.sort()

	var sel_parts: Array[String] = []
	for k in kind_order:
		sel_parts.append("%s:%d" % [k, int(kind_counts[k])])
	var sig := "%s|%s|%s" % [",".join(cg_parts), ",".join(sel_parts), cam_ctrl.active_subgroup_kind]
	if sig == _last_tactical_sig:
		return
	_last_tactical_sig = sig

	if _cg_panel != null:
		_cg_panel.visible = not cg_counts.is_empty()
	if _sel_panel != null:
		_sel_panel.visible = kind_order.size() > 1

	for ch in _cg_box.get_children():
		ch.queue_free()
	if not cg_counts.is_empty():
		for num_raw in cg_counts.keys():
			var num: int = int(num_raw)
			var cnt: int = int(cg_counts[num])
			var gb := Button.new()
			gb.text = "[%d] %d" % [num, cnt]
			gb.tooltip_text = "Control Group %d (%d units) — Click select / 2x center" % [num, cnt]
			gb.custom_minimum_size = Vector2(46, 24)
			gb.add_theme_font_override("font", UiTheme.font_mono)
			gb.add_theme_font_size_override("font_size", 10)
			UiTheme.apply_button(gb, "pill", UiTheme.GOLD)
			var n_cap := num
			gb.pressed.connect(func():
				if cam_ctrl != null:
					cam_ctrl.recall_control_group(n_cap, false)
			)
			_cg_box.add_child(gb)

	for ch in _sel_filter_box.get_children():
		ch.queue_free()
	var human_race := sim.players[sim.human_slot].race_id
	for k in kind_order:
		var kcnt := int(kind_counts[k])
		var kname := "Hero" if k == "hero_golem" else ("Core" if k == "core" else ("Outpost" if k == "outpost" else str(RaceRegistry.get_unit_spec(human_race, k).get("short", k.capitalize()))))
		var is_sub := cam_ctrl.active_subgroup_kind == k
		var sb := Button.new()
		sb.text = "%s ×%d" % [kname, kcnt]
		sb.tooltip_text = "Click: Isolate %s  •  Shift+Click: Remove  •  [Tab] Cycle" % kname
		sb.custom_minimum_size = Vector2(0, 24)
		sb.add_theme_font_size_override("font_size", 10)
		UiTheme.apply_button(sb, "card_active" if is_sub else "pill", UiTheme.CYAN_BRIGHT if is_sub else UiTheme.CYAN)
		var k_cap := k
		sb.pressed.connect(func():
			if cam_ctrl != null:
				cam_ctrl.filter_selection_by_kind(k_cap, Input.is_key_pressed(KEY_SHIFT))
		)
		_sel_filter_box.add_child(sb)

func _build_hud_enemy_inspect() -> void:
	_enemy_panel = PanelContainer.new()
	_enemy_panel.anchor_left = 1.0
	_enemy_panel.anchor_right = 1.0
	_enemy_panel.anchor_top = 1.0
	_enemy_panel.anchor_bottom = 1.0
	_enemy_panel.offset_left = -356
	_enemy_panel.offset_right = -10
	_enemy_panel.offset_top = -362
	_enemy_panel.offset_bottom = -188
	_enemy_panel.custom_minimum_size = Vector2(346, 0)
	_enemy_panel.clip_contents = true
	_enemy_panel.visible = false
	UiTheme.apply_panel(_enemy_panel, UiTheme.CRIMSON, 10, 10, 2, UiTheme.BG_PANEL)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	_enemy_panel.add_child(v)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	var p_frame := PanelContainer.new()
	UiTheme.apply_panel(p_frame, UiTheme.CRIMSON, 6, 2, 0, Color(0.02, 0.03, 0.06, 0.96))
	_enemy_portrait_tex = TextureRect.new()
	_enemy_portrait_tex.custom_minimum_size = Vector2(44, 44)
	_enemy_portrait_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enemy_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p_frame.add_child(_enemy_portrait_tex)
	hdr_h.add_child(p_frame)

	var hdr_v := VBoxContainer.new()
	hdr_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_v.add_theme_constant_override("separation", 2)
	_enemy_title_lbl = Label.new()
	_enemy_title_lbl.clip_text = true
	_enemy_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_enemy_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_title_lbl.add_theme_font_override("font", UiTheme.font_display)
	_enemy_title_lbl.add_theme_font_size_override("font_size", 12)
	_enemy_title_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	hdr_v.add_child(_enemy_title_lbl)

	_enemy_sub_lbl = Label.new()
	_enemy_sub_lbl.clip_text = true
	_enemy_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_enemy_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_sub_lbl.add_theme_font_override("font", UiTheme.font_semibold)
	_enemy_sub_lbl.add_theme_font_size_override("font_size", 10)
	_enemy_sub_lbl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	hdr_v.add_child(_enemy_sub_lbl)
	hdr_h.add_child(hdr_v)
	v.add_child(hdr_h)

	_enemy_hp_bar = ProgressBar.new()
	_enemy_hp_bar.show_percentage = false
	_enemy_hp_bar.custom_minimum_size = Vector2(0, 7)
	UiTheme.set_progress_fill(_enemy_hp_bar, UiTheme.CRIMSON)
	v.add_child(_enemy_hp_bar)

	_enemy_sh_bar = ProgressBar.new()
	_enemy_sh_bar.show_percentage = false
	_enemy_sh_bar.custom_minimum_size = Vector2(0, 5)
	UiTheme.set_progress_fill(_enemy_sh_bar, UiTheme.CYAN)
	v.add_child(_enemy_sh_bar)

	_enemy_stats_lbl = Label.new()
	_enemy_stats_lbl.clip_text = true
	_enemy_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_stats_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_enemy_stats_lbl.add_theme_font_size_override("font_size", 10)
	v.add_child(_enemy_stats_lbl)

	_enemy_cards_lbl = Label.new()
	_enemy_cards_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_enemy_cards_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enemy_cards_lbl.add_theme_font_size_override("font_size", 10)
	_enemy_cards_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	v.add_child(_enemy_cards_lbl)

	_hud_root.add_child(_enemy_panel)

func _refresh_enemy_inspect() -> void:
	if _enemy_panel == null or sim == null or cam_ctrl == null:
		return
	var eid := cam_ctrl.inspected_enemy_id
	if eid == -1:
		_enemy_panel.visible = false
		return
	var u := sim.get_unit(eid)
	if u == null or not u.alive:
		_enemy_panel.visible = false
		return
	if u.is_neutral or u.owner < 0 or u.owner >= sim.players.size():
		if _enemy_portrait_tex != null:
			_enemy_portrait_tex.texture = null
		_enemy_title_lbl.text = "ELITE RELIC GUARDIAN" if u.is_elite else "WILDS GUARDIAN"
		_enemy_title_lbl.add_theme_color_override("font_color", Color("#e879f9") if u.is_elite else Color("#fbbf24"))
		_enemy_sub_lbl.text = "Neutral Boss • Drops Relic +260 Ess" if u.is_elite else "Neutral Creep • Leashes to Glade"
		_enemy_sub_lbl.add_theme_color_override("font_color", Color("#facc15") if u.is_elite else Color("#fcd34d"))
		_enemy_hp_bar.value = clampf((u.hp / maxf(1.0, u.max_hp)) * 100.0, 0.0, 100.0)
		_enemy_sh_bar.visible = u.max_shield > 0.0
		if _enemy_sh_bar.visible:
			_enemy_sh_bar.value = clampf((u.shield / maxf(1.0, u.max_shield)) * 100.0, 0.0, 100.0)
		_enemy_stats_lbl.text = "HP %d/%d  DMG %d  ARM %d" % [int(u.hp), int(u.max_hp), int(u.damage), int(u.armor)]
		_enemy_cards_lbl.visible = false
		_enemy_panel.visible = true
		return
	var op := sim.players[u.owner]
	var rspec := RaceRegistry.get_race(op.race_id)
	var uname := str(rspec.get("deity_name", "Hero Deity")) if u.is_hero else str(RaceRegistry.get_unit_spec(op.race_id, u.kind).get("name", u.kind.capitalize()))
	if _enemy_portrait_tex != null:
		_enemy_portrait_tex.texture = UiTheme.get_unit_portrait(op.race_id, "deity" if u.is_hero else u.kind)
	_enemy_title_lbl.text = uname.to_upper()
	_enemy_title_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if u.is_hero else UiTheme.TEXT_PRIMARY)
	_enemy_sub_lbl.text = "%s • %s • T%d %s" % [op.name, str(rspec.get("short", op.race_id)), u.tier, u.rps_role.capitalize() if u.rps_role != "" else ("Deity" if u.is_hero else "Structure")]
	_enemy_sub_lbl.add_theme_color_override("font_color", op.color.lightened(0.35))
	_enemy_hp_bar.value = clampf((u.hp / maxf(1.0, u.max_hp)) * 100.0, 0.0, 100.0)
	_enemy_sh_bar.visible = u.max_shield > 0.0
	if _enemy_sh_bar.visible:
		_enemy_sh_bar.value = clampf((u.shield / maxf(1.0, u.max_shield)) * 100.0, 0.0, 100.0)
	_enemy_stats_lbl.text = "HP %d/%d  SH %d  DMG %d  ARM %d" % [int(u.hp), int(u.max_hp), int(u.shield), int(u.damage), int(u.armor)]
	if u.is_hero:
		var cnames: Array[String] = []
		for cid in op.hero_build.drafted_cards:
			var c_spec := AscensionCards.get_card(cid)
			cnames.append(str(c_spec.get("name", cid)))
		_enemy_cards_lbl.text = "Ascensions: %s" % (", ".join(cnames) if not cnames.is_empty() else "None yet")
		_enemy_cards_lbl.visible = true
	else:
		_enemy_cards_lbl.visible = false
	_enemy_panel.visible = true

func _build_settings_modal() -> void:
	_settings_layer = ColorRect.new()
	_settings_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_layer.color = Color(0.012, 0.020, 0.048, 0.82)
	_settings_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_layer.visible = false
	_settings_layer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_close_settings_modal()
		elif ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
			_close_settings_modal()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_layer.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 0)
	UiTheme.apply_panel(card, UiTheme.GOLD, 14, 22, 3, UiTheme.BG_PANEL)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var hdr := Label.new()
	hdr.text = "CONTROLS & TACTICAL SETTINGS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", UiTheme.font_hero)
	hdr.add_theme_font_size_override("font_size", 19)
	hdr.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	v.add_child(hdr)

	v.add_child(UiTheme.make_divider())

	v.add_child(_build_settings_controls_box())

	var key_foot := Label.new()
	key_foot.text = "Shift+Click: Queue Orders  •  P: Patrol  •  Ctrl/Shift/Alt + 1–9: Control Groups (Steal)\nCtrl + F5–F8: Camera Bookmarks  •  Space: Jump Alert  •  Alt: Peek Health Bars"
	key_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	key_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_foot.add_theme_font_size_override("font_size", 10)
	key_foot.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	v.add_child(key_foot)

	var close_b := Button.new()
	close_b.text = "SAVE & CLOSE"
	close_b.custom_minimum_size = Vector2(0, 44)
	UiTheme.apply_button(close_b, "gold", UiTheme.GOLD)
	close_b.pressed.connect(_close_settings_modal)
	v.add_child(close_b)
	_root.add_child(_settings_layer)

func _build_settings_controls_box() -> PanelContainer:
	var box := PanelContainer.new()
	UiTheme.apply_panel(box, UiTheme.BORDER_SUBTLE, 8, 12, 0, UiTheme.BG_RECESSED)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	box.add_child(v)

	var hdr := Label.new()
	hdr.text = "RTS CONTROLS & DISPLAY PREFERENCES"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", UiTheme.font_display)
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", UiTheme.GOLD)
	v.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)

	var hb_btn := Button.new()
	hb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(hb_btn, "pill", UiTheme.CYAN)
	hb_btn.pressed.connect(func():
		if profile != null:
			profile.health_bar_mode = "always" if profile.health_bar_mode == "damaged" else "damaged"
			profile.save_profile(steam_platform)
			_sync_settings_labels()
	)
	grid.add_child(hb_btn)

	var qc_btn := Button.new()
	qc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qc_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(qc_btn, "pill", UiTheme.CYAN)
	qc_btn.pressed.connect(func():
		if profile != null:
			profile.quick_cast = not profile.quick_cast
			profile.save_profile(steam_platform)
			_sync_settings_labels()
	)
	grid.add_child(qc_btn)

	var mr_btn := Button.new()
	mr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mr_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(mr_btn, "pill", UiTheme.CYAN)
	mr_btn.pressed.connect(func():
		if profile != null:
			var order: Array[String] = ["move", "attack_move", "disabled"]
			var nxt: String = order[(order.find(profile.minimap_right_click) + 1) % order.size()]
			profile.minimap_right_click = nxt
			profile.save_profile(steam_platform)
			_sync_settings_labels()
	)
	grid.add_child(mr_btn)

	var rr_btn := Button.new()
	rr_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rr_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.apply_button(rr_btn, "pill", UiTheme.CYAN)
	rr_btn.pressed.connect(func():
		if profile != null:
			profile.show_range_rings = not profile.show_range_rings
			profile.save_profile(steam_platform)
			_sync_settings_labels()
	)
	grid.add_child(rr_btn)

	var spd_h := HBoxContainer.new()
	spd_h.add_theme_constant_override("separation", 10)
	var spd_title := Label.new()
	spd_title.text = "Edge Scroll Speed"
	spd_title.custom_minimum_size = Vector2(130, 0)
	spd_title.add_theme_font_size_override("font_size", 11)
	spd_title.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	var spd_sl := HSlider.new()
	spd_sl.min_value = 0.5
	spd_sl.max_value = 2.0
	spd_sl.step = 0.1
	spd_sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spd_sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spd_sl.value_changed.connect(func(val: float):
		if profile != null:
			profile.edge_scroll_speed = val
			profile.save_profile(steam_platform)
			_sync_settings_labels()
	)
	var spd_lbl := Label.new()
	spd_lbl.custom_minimum_size = Vector2(44, 0)
	spd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	spd_lbl.add_theme_font_override("font", UiTheme.font_mono)
	spd_lbl.add_theme_font_size_override("font_size", 12)
	spd_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	spd_h.add_child(spd_title)
	spd_h.add_child(spd_sl)
	spd_h.add_child(spd_lbl)
	v.add_child(spd_h)

	_settings_widgets.append({
		"hb": hb_btn, "qc": qc_btn, "mr": mr_btn, "rr": rr_btn,
		"spd_lbl": spd_lbl, "spd_sl": spd_sl,
	})
	return box

func _sync_settings_labels() -> void:
	var hbm := profile.health_bar_mode if profile != null else "damaged"
	var qc := profile.quick_cast if profile != null else false
	var mrc := profile.minimap_right_click if profile != null else "move"
	var rr := profile.show_range_rings if profile != null else true
	var spd := profile.edge_scroll_speed if profile != null else 1.0
	var mrc_txt := "Move (SC2)" if mrc == "move" else ("Atk-Move" if mrc == "attack_move" else "Off")
	for w in _settings_widgets:
		(w["hb"] as Button).text = "HP Bars: %s" % ("Always" if hbm == "always" else "Damaged+Alt")
		(w["qc"] as Button).text = "Quick-Cast [A/R/P]: %s" % ("ON" if qc else "OFF")
		(w["mr"] as Button).text = "Minimap RMB: %s" % mrc_txt
		(w["rr"] as Button).text = "Range Rings: %s" % ("ON" if rr else "OFF")
		(w["spd_lbl"] as Label).text = "%.1fx" % spd
		var sl: HSlider = w["spd_sl"]
		if not is_equal_approx(sl.value, spd):
			sl.set_value_no_signal(spd)

class _CrosshairOverlay extends Control:
	var cam_ctrl: RtsCameraController

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(_delta: float) -> void:
		if cam_ctrl != null and cam_ctrl.cursor_mode != "normal" and not cam_ctrl.modal_open:
			queue_redraw()
		elif cam_ctrl == null or cam_ctrl.cursor_mode == "normal":
			queue_redraw()

	func _draw() -> void:
		if cam_ctrl == null or cam_ctrl.cursor_mode == "normal" or cam_ctrl.modal_open:
			return
		var mp := get_viewport().get_mouse_position()
		var col := Color("#34d399") if cam_ctrl.cursor_mode == "sandbox_spawn" else (Color("#ff4d5e") if cam_ctrl.cursor_mode == "attack_move" else (Color("#4ade80") if cam_ctrl.cursor_mode == "set_rally" else Color("#38bdf8")))
		draw_arc(mp, 12.0, 0.0, TAU, 24, col, 2.0)
		draw_line(mp + Vector2(-16, 0), mp + Vector2(-6, 0), col, 2.0)
		draw_line(mp + Vector2(6, 0), mp + Vector2(16, 0), col, 2.0)
		draw_line(mp + Vector2(0, -16), mp + Vector2(0, -6), col, 2.0)
		draw_line(mp + Vector2(0, 6), mp + Vector2(0, 16), col, 2.0)

func _build_sandbox_panel() -> void:
	_sandbox_panel = SandboxPanel.new()
	_sandbox_panel.anchor_top = 0.0
	_sandbox_panel.anchor_bottom = 1.0
	_sandbox_panel.offset_left = 12
	_sandbox_panel.offset_top = 50
	_sandbox_panel.offset_right = 342
	_sandbox_panel.offset_bottom = -282
	_sandbox_panel.visible = false
	_sandbox_panel.map_switch_requested.connect(func(mid: String, rid: String):
		sandbox_map_switch_requested.emit(mid, rid)
	)
	_sandbox_panel.speed_changed.connect(func(mult: float):
		sandbox_speed_changed.emit(mult)
	)
	_sandbox_panel.closed_requested.connect(func():
		if _sandbox_panel != null and _sandbox_panel.visible:
			toggle_sandbox_panel()
	)
	_hud_root.add_child(_sandbox_panel)
