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
		"sudden_death_seconds": 1800.0, "prep_seconds": 10.0,
	})
	_paused = true
	hud.show_launch_modal()

func _preview_map(map_id: String, race_id: String) -> void:
	_init_sim({
		"seed": 1337, "mode": "ffa", "difficulty": "standard",
		"map_id": map_id, "human_race": race_id,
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

func _start_match(cfg: Dictionary) -> void:
	_init_sim(cfg)
	_paused = false
	hud.set_pause_label(false)

func _process(delta: float) -> void:
	if sim == null:
		return

	var clamped_dt := minf(delta, 0.1)
	if not _paused and not sim.match_ended:
		if sim.draft_active:
			sim.step_draft(clamped_dt)
		else:
			_accumulator += clamped_dt
			var steps := 0
			while _accumulator >= GolemSim.SIM_DT and steps < 4:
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

	var alpha := 1.0 if (_paused or sim.draft_active) else clampf(_accumulator / GolemSim.SIM_DT, 0.0, 1.0)
	world_overlay.render_alpha = alpha
	arena_world.update_visuals(sim, clamped_dt)
	unit_visuals.sync_visuals(sim, alpha, clamped_dt, cam_ctrl.selected_ids)

	_hud_timer += clamped_dt
	if _hud_timer >= 0.08:
		_hud_timer = 0.0
		hud.update_hud(int(Engine.get_frames_per_second()), 0.08)
