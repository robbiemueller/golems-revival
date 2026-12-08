extends Node3D

var sim: GolemSim
var profile: PlayerProfile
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
var _replay_saved: bool = false

func _ready() -> void:
	profile = PlayerProfile.new()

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
	sound.banner_requested.connect(func(h: String, s: String): hud.show_banner(h, s))

	hud.start_match_requested.connect(_start_match)
	hud.preview_map_requested.connect(_preview_map)
	hud.watch_replay_requested.connect(_on_watch_replay)
	hud.replay_speed_changed.connect(func(spd: float): _replay_speed = spd)
	hud.exit_replay_requested.connect(func():
		_replay_cmds.clear()
		_replay_cursor = 0
		_replay_speed = 1.0
		_paused = true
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

	# Initialize background preview arena behind Main Menu
	_init_sim({
		"seed": 1337, "mode": "ffa", "difficulty": "standard",
		"map_id": profile.selected_map, "human_race": profile.selected_race,
		"human_hero_skin": profile.selected_hero_skin,
		"sudden_death_seconds": 1800.0, "prep_seconds": 10.0,
	})
	_paused = true
	hud.show_launch_modal()

func _preview_map(map_id: String, race_id: String) -> void:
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
	cam_ctrl.bind_sim(sim)
	world_overlay.sim = sim
	world_overlay.cam_ctrl = cam_ctrl
	hud.bind(sim, cam_ctrl, sound, profile)
	_accumulator = 0.0
	_replay_saved = false

func _start_match(cfg: Dictionary) -> void:
	_replay_cmds.clear()
	_replay_cursor = 0
	_replay_speed = 1.0
	_init_sim(cfg)
	_paused = false
	hud.set_pause_label(false)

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
		var sim_dt_scale := _replay_speed if sim.is_replay else 1.0
		if sim.draft_active:
			if sim.is_replay:
				_feed_replay_commands(sim.tick, true)
			sim.step_draft(clamped_dt * sim_dt_scale)
		else:
			_accumulator += clamped_dt * sim_dt_scale
			var max_steps := int(4.0 * sim_dt_scale)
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
			hud.ingest_events(events)
			sound.ingest_events(events)
		else:
			sound.pump_announcer()

	if sim.match_ended and not sim.is_replay and not _replay_saved:
		_replay_saved = true
		ReplayManager.save_replay(sim)

	var alpha := 1.0 if (_paused or sim.draft_active) else clampf(_accumulator / GolemSim.SIM_DT, 0.0, 1.0)
	world_overlay.render_alpha = alpha
	arena_world.update_visuals(sim, clamped_dt)
	unit_visuals.sync_visuals(sim, alpha, clamped_dt, cam_ctrl.selected_ids)

	_hud_timer += clamped_dt
	if _hud_timer >= 0.08:
		_hud_timer = 0.0
		hud.update_hud(int(Engine.get_frames_per_second()), 0.08)
