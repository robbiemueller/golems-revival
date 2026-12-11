extends Node3D

var sim: GolemSim
var profile: PlayerProfile
var steam_platform: SteamPlatform
var net_session: NetSession
var leaderboard: LeaderboardService
var arena_world: ArenaWorld
var unit_visuals: UnitVisualManager
var cam_ctrl: RtsCameraController
var sound: SoundManager
var overlay_layer: CanvasLayer
var world_overlay: WorldOverlay
var hud: GameHud

var _paused: bool = true
var _accumulator: float = 0.0
var _hud_timer: float = 0.0
var _replay_cmds: Array[Dictionary] = []
var _replay_cursor: int = 0
var _replay_speed: float = 1.0
var _sandbox_speed: float = 1.0
var _spectate_speed: float = 1.0
var _replay_saved: bool = false
var _presence_timer: float = 0.0

func _ready() -> void:
	steam_platform = SteamPlatform.new()
	add_child(steam_platform)

	leaderboard = LeaderboardService.new()
	add_child(leaderboard)

	net_session = NetSession.new()
	add_child(net_session)

	profile = PlayerProfile.new()
	if steam_platform.is_available():
		profile.load_profile(steam_platform)
		if profile.commander_name == "Commander":
			profile.commander_name = steam_platform.get_persona_name()
			profile.save_profile(steam_platform)

	arena_world = ArenaWorld.new()
	add_child(arena_world)

	unit_visuals = UnitVisualManager.new()
	add_child(unit_visuals)

	cam_ctrl = RtsCameraController.new()
	add_child(cam_ctrl)

	sound = SoundManager.new()
	add_child(sound)

	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 5
	world_overlay = WorldOverlay.new()
	overlay_layer.add_child(world_overlay)
	add_child(overlay_layer)

	hud = GameHud.new()
	hud.layer = 10
	add_child(hud)

	# Wire clean signals
	cam_ctrl.ground_ping.connect(func(pos: Vector2, col: Color):
		unit_visuals.add_ground_ping(pos, col)
	)
	cam_ctrl.ui_click.connect(func(): sound.play_ui_click())
	cam_ctrl.command_click.connect(func(is_atk: bool): sound.play_command_click(is_atk))
	cam_ctrl.escape_menu_requested.connect(func(): hud.toggle_pause_menu())
	cam_ctrl.sandbox_toggle_requested.connect(func(): hud.toggle_sandbox_panel())
	cam_ctrl.sandbox_ground_clicked.connect(func(wpos: Vector2):
		if _paused or sim == null:
			return
		hud.handle_sandbox_ground_click(wpos)
		unit_visuals.add_ground_ping(wpos, Color("#34d399"))
	)
	hud.sandbox_speed_changed.connect(func(mult: float): _sandbox_speed = mult)
	hud.spectate_speed_changed.connect(func(mult: float): _spectate_speed = mult)
	hud.victory_cinematic_started.connect(func(summary: Dictionary):
		if world_overlay != null:
			world_overlay.visible = false
		if unit_visuals != null:
			unit_visuals.visible = false
		arena_world.start_victory_cinematic(str(summary.get("winner_race_id", "aetherian")), summary.get("winner_color", Color("#38bdf8")) as Color)
		cam_ctrl.start_victory_cinematic()
	)
	hud.victory_cinematic_finished.connect(func():
		if world_overlay != null:
			world_overlay.visible = true
	)
	hud.sandbox_map_switch_requested.connect(func(mid: String, rid: String):
		_start_match({
			"seed": int(Time.get_unix_time_from_system()) ^ randi(),
			"mode": "ffa",
			"match_queue": "sandbox",
			"map_id": mid,
			"human_race": rid,
			"human_hero_skin": profile.selected_hero_skin,
			"difficulty": "standard",
			"sudden_death_seconds": 0.0,
			"prep_seconds": 0.0,
			"draft_schedule": [],
			"skip_race_draft": true,
			"is_sandbox": true,
		})
	)
	cam_ctrl.critter_clicked.connect(func(wpos: Vector2):
		if _paused or sim == null:
			return
		var res: Dictionary = arena_world.try_click_critter(wpos)
		if bool(res.get("popped", false)):
			var cpos: Vector2 = res.get("pos", wpos)
			unit_visuals.add_ground_ping(cpos, Color("#fde047"))
			world_overlay.ingest_events([{"type": "camp_cleared", "pos": cpos, "text": "CRITTER POP!"}])
			sound.play_ui_click()
	)
	sound.banner_requested.connect(func(h: String, s: String): hud.show_banner(h, s))

	hud.start_match_requested.connect(_start_match)
	hud.preview_map_requested.connect(_preview_map)
	hud.watch_replay_requested.connect(_on_watch_replay)
	hud.return_to_menu_requested.connect(func():
		if net_session.in_lobby or net_session.in_match:
			net_session.leave_session()
		_replay_cmds.clear()
		_replay_cursor = 0
		_replay_speed = 1.0
		_spectate_speed = 1.0
		_paused = true
		cam_ctrl.stop_victory_cinematic()
		arena_world.clear_victory_cinematic()
		if world_overlay != null:
			world_overlay.visible = true
		if unit_visuals != null:
			unit_visuals.visible = true
		_preview_map(profile.selected_map, profile.selected_race)
		hud.show_launch_modal()
	)
	hud.pause_menu_changed.connect(func(is_open: bool):
		if not sim.is_networked:
			_paused = is_open
			hud.set_pause_label(_paused)
	)
	net_session.match_starting.connect(_start_network_match)
	net_session.connection_closed.connect(func(reason: String):
		hud.show_banner("NETWORK DISCONNECTED", reason)
	)
	hud.replay_speed_changed.connect(func(spd: float): _replay_speed = spd)
	hud.exit_replay_requested.connect(func():
		_replay_cmds.clear()
		_replay_cursor = 0
		_replay_speed = 1.0
		_spectate_speed = 1.0
		_paused = true
		cam_ctrl.stop_victory_cinematic()
		arena_world.clear_victory_cinematic()
		if world_overlay != null:
			world_overlay.visible = true
		if unit_visuals != null:
			unit_visuals.visible = true
		_preview_map(profile.selected_map, profile.selected_race)
		hud.show_launch_modal()
	)
	hud.pause_toggled.connect(func():
		_paused = not _paused
		hud.set_pause_label(_paused)
	)
	hud.mute_toggled.connect(func():
		sound.muted = not sound.muted
		hud.set_mute_label(sound.muted)
	)

	# Initialize background preview arena behind Main Menu & prewarm UI theme textures
	UiTheme.prewarm_starter_themes()
	_init_sim({
		"seed": 1337, "mode": "ffa", "difficulty": "standard",
		"map_id": profile.selected_map, "human_race": profile.selected_race,
		"human_hero_skin": profile.selected_hero_skin,
		"sudden_death_seconds": 1800.0, "prep_seconds": 10.0,
	})
	_paused = true
	hud.show_launch_modal()

func _preview_map(map_id: String, race_id: String) -> void:
	if hud != null and hud.is_main_menu_visible():
		return
	if sim != null and sim.map_id == map_id and sim.players.size() > sim.human_slot and sim.players[sim.human_slot].race_id == race_id:
		return
	_init_sim({
		"seed": 1337, "mode": "ffa", "difficulty": "standard",
		"map_id": map_id, "human_race": race_id,
		"human_hero_skin": profile.selected_hero_skin,
		"sudden_death_seconds": 1800.0, "prep_seconds": 10.0,
	})
	_paused = true

func _init_sim(cfg: Dictionary) -> void:
	sim = GolemSim.new(cfg)
	arena_world.build_arena(sim)
	unit_visuals.clear_all()
	cam_ctrl.bind_profile(profile)
	cam_ctrl.bind_sim(sim)
	world_overlay.sim = sim
	world_overlay.cam_ctrl = cam_ctrl
	world_overlay.profile = profile
	world_overlay.clear_callouts()
	hud.bind(sim, cam_ctrl, sound, profile, net_session, steam_platform, leaderboard)
	_accumulator = 0.0
	_sandbox_speed = 1.0
	_spectate_speed = 1.0
	_replay_saved = false
	cam_ctrl.stop_victory_cinematic()
	if world_overlay != null:
		world_overlay.visible = true
	if unit_visuals != null:
		unit_visuals.visible = true

func _start_match(cfg: Dictionary) -> void:
	if net_session.in_lobby or net_session.in_match:
		net_session.leave_session()
	_replay_cmds.clear()
	_replay_cursor = 0
	_replay_speed = 1.0
	_init_sim(cfg)
	_paused = false
	hud.set_pause_label(false)
	hud.on_match_started()

func _start_network_match(shared_cfg: Dictionary, _local_slot: int) -> void:
	_replay_cmds.clear()
	_replay_cursor = 0
	_replay_speed = 1.0
	_init_sim(shared_cfg)
	sim.command_sink = func(c: Dictionary): net_session.submit_local_command(c)
	_paused = false
	hud.set_pause_label(false)
	hud.hide_modal_for_network_start()

func _on_watch_replay(use_current_match: bool) -> void:
	var payload: Dictionary = {}
	if use_current_match and sim != null and not sim.is_replay:
		payload = ReplayManager.build_replay_payload(sim)
	else:
		payload = ReplayManager.load_replay()
	if payload.is_empty():
		return
	start_replay(payload)

func start_replay(payload: Dictionary) -> void:
	var cfg: Dictionary = (payload.get("config", {}) as Dictionary).duplicate(true)
	cfg["is_replay"] = true
	_replay_cmds.clear()
	for entry_raw in payload.get("commands", []):
		if entry_raw is Dictionary:
			_replay_cmds.append(entry_raw as Dictionary)
	_replay_cursor = 0
	_replay_speed = 1.0
	_init_sim(cfg)
	_paused = false
	hud.set_pause_label(false)
	hud.on_match_started()
	hud.show_banner("MATCH REPLAY", "Playback Speed 1x • Camera Pan & Zoom Unlocked")

func _feed_replay_commands(next_tick: int, is_draft: bool) -> void:
	while _replay_cursor < _replay_cmds.size():
		var entry: Dictionary = _replay_cmds[_replay_cursor]
		var e_tick: int = int(entry.get("tick", 0))
		var e_draft: bool = bool(entry.get("draft", false))
		if e_tick < next_tick or (e_tick == next_tick and e_draft == is_draft):
			sim.enqueue_replay_command((entry.get("cmd", {}) as Dictionary).duplicate(true))
			_replay_cursor += 1
		else:
			break

func _process(delta: float) -> void:
	if sim == null:
		return

	var clamped_dt := minf(delta, 0.1)
	if not _paused and not sim.match_ended:
		if sim.is_networked:
			net_session.pump_lockstep(sim, clamped_dt)
		else:
			var sim_dt_scale := _replay_speed if sim.is_replay else (_sandbox_speed if sim.is_sandbox else _spectate_speed)
			if sim.draft_active:
				if sim.is_replay:
					_feed_replay_commands(sim.tick, true)
				sim.step_draft(clamped_dt * sim_dt_scale)
			else:
				_accumulator += clamped_dt * sim_dt_scale
				var max_steps := maxi(4, int(ceil(4.0 * sim_dt_scale)))
				var steps := 0
				while _accumulator >= GolemSim.SIM_DT and steps < max_steps:
					if sim.is_replay:
						_feed_replay_commands(sim.tick + 1, false)
					sim.step()
					_accumulator -= GolemSim.SIM_DT
					steps += 1
					if sim.draft_active:
						_accumulator = 0.0
						break
		var events := sim.consume_events()
		if not events.is_empty():
			unit_visuals.ingest_events(events)
			world_overlay.ingest_events(events)
			hud.ingest_events(events)
			sound.ingest_events(events)
			for ev in events:
				var et := str(ev.get("type", ""))
				if et == "hero_slam":
					if int(ev.get("player_id", -1)) == sim.human_slot:
						cam_ctrl.add_shake(0.28, 0.22)
				elif et == "hero_slain":
					cam_ctrl.add_shake(0.55, 0.32)
				elif et == "core_destroyed":
					cam_ctrl.add_shake(1.15, 0.55)
		else:
			sound.pump_announcer()

	_presence_timer += clamped_dt
	if _presence_timer >= 3.0:
		_presence_timer = 0.0
		if _paused and not sim.is_networked:
			steam_platform.set_rich_presence("In Main Menu • %d MMR (%s)" % [profile.mmr, profile.get_rank_title()])
		else:
			var h := sim.players[sim.human_slot]
			var q := "Online %s" % sim.match_queue.capitalize() if sim.is_networked else sim.match_queue.capitalize()
			steam_platform.set_rich_presence("%s • %s • Tier %d (%d Kills)" % [q, RaceRegistry.get_race(h.race_id)["short"], h.tier, h.kills])

	if sim.match_ended and not sim.is_replay and not _replay_saved:
		_replay_saved = true
		ReplayManager.save_replay(sim)

	var alpha := 1.0 if (_paused or sim.draft_active or sim.is_networked) else clampf(_accumulator / GolemSim.SIM_DT, 0.0, 1.0)
	world_overlay.render_alpha = alpha
	arena_world.update_visuals(sim, clamped_dt)
	arena_world.update_victory_cinematic(clamped_dt)
	hud.tick_cinematic(clamped_dt)
	var target_uids := cam_ctrl.get_selected_target_ids()
	unit_visuals.sync_visuals(sim, alpha, clamped_dt, cam_ctrl.selected_ids, cam_ctrl.camera, cam_ctrl.hovered_unit_id, target_uids, cam_ctrl.target_flash_unit_id, cam_ctrl.target_flash_timer)

	_hud_timer += clamped_dt
	if _hud_timer >= 0.08:
		_hud_timer = 0.0
		hud.update_hud(int(Engine.get_frames_per_second()), 0.08)
