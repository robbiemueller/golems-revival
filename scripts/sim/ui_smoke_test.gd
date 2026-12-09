extends SceneTree

# Headless UI & End-to-End Flow Verification for the Modernized PC RTS Interface:
# 1. Boot into Title Screen + 3D Orbiting Homeworld (in-game HUD hidden)
# 2. Verify all 3 Starter Faction concept-art portraits & map portraits load cleanly
# 3. Dismiss Title Screen -> cycle all 5 Main Menu Client tabs (Play, Multiplayer, Ranked, Codex, Armory)
# 4. Launch Match -> verify HUD visible, Orbit disabled, Prep cards rendered
# 5. Toggle ESC Tactical Pause Menu open/closed
# 6. Trigger Ascension Draft Round 1 -> verify 4 Relic Cards built
# 7. Trigger Victory Summary -> Return to Main Menu cleanly

var _main: Node3D
var _phase: int = 0
var _frames: int = 0

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 240:
		push_error("TIMEOUT in ui_smoke_test at phase=%d" % _phase)
		quit(2)
		return true

	if _phase == 0:
		var scn := load("res://scenes/main.tscn") as PackedScene
		assert(scn != null)
		_main = scn.instantiate()
		root.add_child(_main)
		_phase = 1
		return false

	if _phase == 1:
		assert(_main.hud.is_title_screen_visible())
		assert(not _main.hud._hud_root.visible)
		assert(_main.cam_ctrl.menu_orbit_active)
		assert(UiTheme.get_portrait("hero_golem") != null)
		assert(UiTheme.get_unit_portrait("aetherian", "blade") != null)
		assert(UiTheme.get_unit_portrait("nocthral", "blade") != null)
		assert(UiTheme.get_unit_portrait("meridian", "blade") != null)
		assert(UiTheme.get_map_portrait("vaelora") != null)
		assert(UiTheme.get_map_portrait("malakor") != null)
		assert(UiTheme.get_map_portrait("meridian") != null)

		# Verify 5B Race Themes, Splashes, Crests & HUD Auto-Match
		for rid in RaceRegistry.get_starter_race_ids():
			assert(UiTheme.get_race_splash(rid) != null)
			assert(UiTheme.get_race_crest(rid) != null)
		UiTheme.apply_race_theme("nocthral")
		assert(UiTheme.active_theme_race == "nocthral")
		UiTheme.apply_race_theme("sylvanora")
		assert(UiTheme.active_theme_race == "sylvanora")
		_main.profile.auto_match_hud_theme = false
		assert(not _main.profile.auto_match_hud_theme)
		_main.profile.auto_match_hud_theme = true
		assert(_main.profile.auto_match_hud_theme)

		# Dismiss Title Screen and exercise every Main Menu tab
		_main.hud.dismiss_title_screen()
		assert(not _main.hud.is_title_screen_visible())
		assert(_main.hud._main_menu.visible)
		for tid in ["play", "lobby", "ladder", "codex", "armory", "play"]:
			_main.hud._main_menu.active_tab = tid
			_main.hud._main_menu.refresh()

		# Exercise Sequential 1->8 Race Draft -> 8 unique picks -> Auto-launch
		_main.hud._race_draft.open_solo_draft({
			"seed": 77, "mode": "ffa", "difficulty": "standard", "map_id": "helios",
			"human_race": "solari", "human_hero_skin": "monolith", "prep_seconds": 0.4,
		}, _main.profile, _main.sound)
		for _step in range(10):
			if _main.hud._race_draft._picks.size() >= 8:
				break
			var act_slot: int = _main.hud._race_draft._active_slot()
			if act_slot == 0:
				_main.hud._race_draft.lock_in_race("solari")
			else:
				var ai_cand: String = _main.hud._race_draft._pick_best_available(false)
				_main.hud._race_draft.lock_in_race(ai_cand)
		var unique_picks := {}
		for p_rid in _main.hud._race_draft._picks.values():
			unique_picks[str(p_rid)] = true
		assert(unique_picks.size() == 8)

		# Launch explicit match config for deterministic Prep/Draft verification
		_main._start_match({
			"seed": 123, "mode": "ffa", "difficulty": "standard",
			"map_id": "vaelora", "human_race": "aetherian", "human_hero_skin": "monolith",
			"sudden_death_seconds": 1800.0, "prep_seconds": 0.4, "draft_schedule": [0.8, 60.0],
		})
		assert(not _main.hud._main_menu.visible)
		assert(_main.hud._hud_root.visible)
		assert(not _main.cam_ctrl.menu_orbit_active)
		_main.hud.update_hud(60, 0.08)
		assert(_main.hud._prep_panel.visible)

		# Toggle ESC Tactical Menu open & closed
		_main.hud.toggle_pause_menu()
		assert(_main.hud._pause_layer.visible)
		_main.hud.toggle_pause_menu()
		assert(not _main.hud._pause_layer.visible)

		# Verify Milestone 8 RTS Controls, Minimap Commands, Stealing, Inspect & Settings
		var cc: RtsCameraController = _main.get("cam_ctrl")
		var hsim: GolemSim = _main.get("sim")
		var hhud: GameHud = _main.get("hud")
		cc.select_hero(false)
		assert(cc.selected_ids.size() == 1)
		var hero_uid: int = hsim.players[0].hero_id
		cc.begin_rally_mode(false)
		assert(cc.cursor_mode == "set_rally")
		assert(cc.handle_minimap_left_click(Vector2(12.0, -18.0), false))
		assert(cc.cursor_mode == "normal")
		hsim.step()
		assert(hsim.players[0].rally_pos.distance_to(Vector2(12.0, -18.0)) < 0.05)

		cc.begin_attack_mode(false)
		assert(cc.cursor_mode == "attack_move")
		assert(cc.handle_minimap_left_click(Vector2(-8.0, 4.0), false))
		assert(cc.cursor_mode == "normal")

		cc.begin_patrol_mode(false)
		assert(cc.cursor_mode == "patrol")
		assert(cc.handle_minimap_left_click(Vector2(4.0, 14.0), false))
		assert(cc.cursor_mode == "normal")

		# Control groups & Alt+Steal
		cc.assign_control_group(1, false, false)
		assert(cc.control_groups[1].has(hero_uid))
		cc.assign_control_group(2, false, true)
		assert(cc.control_groups[2].has(hero_uid))
		assert(not cc.control_groups[1].has(hero_uid))

		# Enemy Hero Inspect card
		var enemy_hero_id: int = hsim.players[1].hero_id
		cc.call("_set_enemy_inspect", enemy_hero_id)
		hhud.update_hud(60, 0.08)
		assert(hhud._enemy_panel.visible)
		cc.call("_clear_enemy_inspect")
		hhud.update_hud(60, 0.08)
		assert(not hhud._enemy_panel.visible)

		# Settings modal toggles
		hhud.open_settings_modal()
		assert(hhud._settings_layer.visible)
		hhud._settings_layer.visible = false
		cc.set_modal_open(false)

		# Advance sim past Prep -> Battle -> Draft Round 1
		for _i in range(60):
			if _main.sim.draft_active:
				break
			_main.sim.step()
			_main.sim.consume_events()
		assert(_main.sim.draft_active)
		_main.hud.update_hud(60, 0.08)
		assert(_main.hud._draft_layer.visible)
		assert(_main.hud._draft_cards_box.get_child_count() == 4)

		# Trigger Victory Summary & Return to Menu
		_main.sim.draft_active = false
		_main.sim.match_ended = true
		_main.sim.winner_team = 0
		_main.hud.update_hud(60, 0.08)
		assert(_main.hud._victory_layer.visible)

		_main.hud.return_to_menu_requested.emit()
		assert(_main.hud._main_menu.visible)
		assert(not _main.hud._hud_root.visible)
		assert(not _main.hud.is_title_screen_visible())

		print("GODOT_UI_SMOKE_OK tabs=5 portraits=OK draft_cards=4 pause=OK victory=OK")
		quit(0)
		return true

	return false
