class_name SandboxPanel
extends PanelContainer

signal map_switch_requested(map_id: String, race_id: String)
signal speed_changed(mult: float)
signal closed_requested

var sim: GolemSim
var cam_ctrl: RtsCameraController
var sound: SoundManager

var _selected_race_id: String = "aetherian"
var _spawn_side: String = "ally" # ally, enemy, neutral
var _spawn_count: int = 1
var _click_mode: bool = false
var _armed_kind: String = "blade"
var _sim_speed: float = 1.0

var _map_opt: OptionButton
var _race_opt: OptionButton
var _side_btns: Dictionary = {}
var _count_btns: Dictionary = {}
var _mode_btn: Button
var _unit_btns: Dictionary = {}
var _ai_btn: Button
var _waves_btn: Button
var _god_btn: Button
var _spd_btns: Dictionary = {}
var _tier_btn: Button
var _status_lbl: Label
var _map_ids: Array[String] = []
var _race_ids: Array[String] = []
var _suppress_signals: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	UiTheme.apply_panel(self, UiTheme.GOLD_DIM, 8, 10, 2, Color(0.014, 0.022, 0.044, 0.94))
	_build_ui()

func _build_ui() -> void:
	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "DEV SANDBOX [F9]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", UiTheme.font_display)
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	hdr.add_child(title)

	var close_b := Button.new()
	close_b.text = "×"
	close_b.custom_minimum_size = Vector2(26, 24)
	UiTheme.apply_button(close_b, "default", UiTheme.CRIMSON)
	close_b.pressed.connect(func(): closed_requested.emit())
	hdr.add_child(close_b)
	root_v.add_child(hdr)

	root_v.add_child(UiTheme.make_divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 7)
	scroll.add_child(body)

	# 1. Arena Map & Unit Race Selectors
	body.add_child(_section_lbl("ARENA & FACTION OVERRIDE"))
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 6)
	var ml := Label.new()
	ml.text = "Map"
	ml.custom_minimum_size = Vector2(36, 0)
	ml.add_theme_font_size_override("font_size", 11)
	ml.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	map_row.add_child(ml)

	_map_opt = OptionButton.new()
	_map_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_opt.custom_minimum_size = Vector2(0, 28)
	_map_ids.clear()
	for idx in range(RaceRegistry.HOMEWORLD_MAPS.size()):
		var hm: Dictionary = RaceRegistry.HOMEWORLD_MAPS[idx]
		var mid := str(hm["id"])
		_map_ids.append(mid)
		_map_opt.add_item(str(hm["planet"]), idx)
	_map_opt.item_selected.connect(func(idx: int):
		if _suppress_signals or idx < 0 or idx >= _map_ids.size():
			return
		_play_click()
		map_switch_requested.emit(_map_ids[idx], _selected_race_id)
	)
	map_row.add_child(_map_opt)
	body.add_child(map_row)

	var race_row := HBoxContainer.new()
	race_row.add_theme_constant_override("separation", 6)
	var rl := Label.new()
	rl.text = "Race"
	rl.custom_minimum_size = Vector2(36, 0)
	rl.add_theme_font_size_override("font_size", 11)
	rl.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	race_row.add_child(rl)

	_race_opt = OptionButton.new()
	_race_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_opt.custom_minimum_size = Vector2(0, 28)
	_race_ids.clear()
	var s_races := RaceRegistry.get_starter_race_ids()
	for idx in range(s_races.size()):
		var rid := str(s_races[idx])
		_race_ids.append(rid)
		var rspec := RaceRegistry.get_race(rid)
		_race_opt.add_item(str(rspec.get("short", rid)), idx)
	_race_opt.item_selected.connect(func(idx: int):
		if _suppress_signals or idx < 0 or idx >= _race_ids.size():
			return
		_selected_race_id = _race_ids[idx]
		_play_click()
		refresh()
	)
	race_row.add_child(_race_opt)
	body.add_child(race_row)

	# 2. Team / Side + Batch + Click Mode
	body.add_child(_section_lbl("SPAWN SIDE & BRUSH"))
	var side_h := HBoxContainer.new()
	side_h.add_theme_constant_override("separation", 4)
	for s_spec in [
		{"id": "ally", "txt": "ALLY", "col": UiTheme.EMERALD},
		{"id": "enemy", "txt": "ENEMY", "col": UiTheme.CRIMSON},
		{"id": "neutral", "txt": "NEUTRAL", "col": UiTheme.GOLD},
	]:
		var sid := str(s_spec["id"])
		var b := Button.new()
		b.text = str(s_spec["txt"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func():
			_spawn_side = sid
			_play_click()
			refresh()
		)
		side_h.add_child(b)
		_side_btns[sid] = {"btn": b, "col": s_spec["col"]}
	body.add_child(side_h)

	var place_h := HBoxContainer.new()
	place_h.add_theme_constant_override("separation", 4)
	_mode_btn = Button.new()
	_mode_btn.text = "AT CAMERA"
	_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_btn.custom_minimum_size = Vector2(0, 26)
	_mode_btn.add_theme_font_size_override("font_size", 11)
	_mode_btn.pressed.connect(func():
		_click_mode = not _click_mode
		if cam_ctrl != null:
			cam_ctrl.cursor_mode = "sandbox_spawn" if _click_mode else "normal"
		_play_click()
		refresh()
	)
	place_h.add_child(_mode_btn)

	for cnt in [1, 5, 10]:
		var cb := Button.new()
		cb.text = "x%d" % cnt
		cb.custom_minimum_size = Vector2(36, 26)
		cb.add_theme_font_size_override("font_size", 11)
		cb.pressed.connect(func():
			_spawn_count = cnt
			_play_click()
			refresh()
		)
		place_h.add_child(cb)
		_count_btns[cnt] = cb
	body.add_child(place_h)

	# 3. Unit & Boss Spawner Grid
	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 4)
	ugrid.add_theme_constant_override("v_separation", 4)
	for kind_id in ["blade", "hound", "ember", "bolt", "hero_golem", "creep_small", "creep_elite"]:
		var ub := Button.new()
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.custom_minimum_size = Vector2(0, 28)
		ub.add_theme_font_size_override("font_size", 10)
		ub.clip_text = true
		ub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ub.pressed.connect(func(): _on_unit_btn_pressed(kind_id))
		ugrid.add_child(ub)
		_unit_btns[kind_id] = ub

	var camps_b := Button.new()
	camps_b.text = "SPAWN CAMPS"
	camps_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	camps_b.custom_minimum_size = Vector2(0, 28)
	camps_b.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button(camps_b, "default", UiTheme.GOLD)
	camps_b.pressed.connect(func():
		if sim != null:
			sim.sandbox_respawn_all_camps()
			_play_click()
			_set_status("Respawned all empty Wilds & Elite camps")
	)
	ugrid.add_child(camps_b)
	body.add_child(ugrid)

	# 4. Sim Toggles & Speed
	body.add_child(_section_lbl("SIMULATION & SPEED"))
	var sim_h := HBoxContainer.new()
	sim_h.add_theme_constant_override("separation", 4)
	_ai_btn = Button.new()
	_ai_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ai_btn.custom_minimum_size = Vector2(0, 26)
	_ai_btn.add_theme_font_size_override("font_size", 10)
	_ai_btn.pressed.connect(func():
		if sim != null:
			sim.sandbox_freeze_ai = not sim.sandbox_freeze_ai
			_play_click()
			refresh()
	)
	sim_h.add_child(_ai_btn)

	_waves_btn = Button.new()
	_waves_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_waves_btn.custom_minimum_size = Vector2(0, 26)
	_waves_btn.add_theme_font_size_override("font_size", 10)
	_waves_btn.pressed.connect(func():
		if sim != null:
			sim.sandbox_auto_spawn = not sim.sandbox_auto_spawn
			_play_click()
			refresh()
	)
	sim_h.add_child(_waves_btn)

	_god_btn = Button.new()
	_god_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_god_btn.custom_minimum_size = Vector2(0, 26)
	_god_btn.add_theme_font_size_override("font_size", 10)
	_god_btn.pressed.connect(func():
		if sim != null:
			sim.sandbox_god_mode = not sim.sandbox_god_mode
			_play_click()
			refresh()
	)
	sim_h.add_child(_god_btn)
	body.add_child(sim_h)

	var spd_h := HBoxContainer.new()
	spd_h.add_theme_constant_override("separation", 4)
	for mult in [0.5, 1.0, 2.0, 4.0]:
		var sb := Button.new()
		sb.text = str(mult) + "x"
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 24)
		sb.add_theme_font_size_override("font_size", 10)
		sb.pressed.connect(func():
			_sim_speed = mult
			speed_changed.emit(mult)
			_play_click()
			refresh()
		)
		spd_h.add_child(sb)
		_spd_btns[str(mult)] = sb
	body.add_child(spd_h)

	# 5. Instant Utilities
	body.add_child(_section_lbl("UTILITIES"))
	var util_g := GridContainer.new()
	util_g.columns = 2
	util_g.add_theme_constant_override("h_separation", 4)
	util_g.add_theme_constant_override("v_separation", 4)

	_add_util_btn(util_g, "+1000 ESS", UiTheme.CYAN, func():
		if sim != null:
			sim.sandbox_add_essence(sim.human_slot, 1000.0)
			_play_click()
			_set_status("+1000 Essence granted")
	)
	_tier_btn = _add_util_btn(util_g, "TIER +1", UiTheme.GOLD, func():
		if sim != null:
			var cur_t: int = sim.players[sim.human_slot].tier
			var next_t: int = 1 if cur_t >= FactionData.TIER_LADDER.size() else (cur_t + 1)
			sim.sandbox_set_tier(sim.human_slot, next_t)
			_play_click()
			refresh()
			_set_status("Tier set to T%d" % next_t)
	)
	_add_util_btn(util_g, "OPEN DRAFT", UiTheme.VIOLET, func():
		if sim != null:
			sim.sandbox_trigger_draft()
			_play_click()
	)
	_add_util_btn(util_g, "HEAL ALL", UiTheme.EMERALD, func():
		if sim != null:
			sim.sandbox_heal_all()
			_play_click()
			_set_status("Healed all units & revived Hero")
	)
	_add_util_btn(util_g, "CLEAR ENEMIES", UiTheme.CRIMSON, func():
		if sim != null:
			sim.sandbox_clear_units("enemies")
			_play_click()
			_set_status("Cleared enemy army units")
	)
	_add_util_btn(util_g, "CLEAR ALL", UiTheme.CRIMSON, func():
		if sim != null:
			sim.sandbox_clear_units("all")
			_play_click()
			_set_status("Cleared non-hero combat units")
	)
	_add_util_btn(util_g, "BREAK WALLS", UiTheme.GOLD, func():
		if sim != null:
			sim.sandbox_clear_barricades()
			_play_click()
			_set_status("Shattered all barricades")
	)
	_add_util_btn(util_g, "CENTER CAM", UiTheme.CYAN, func():
		if cam_ctrl != null:
			cam_ctrl.focus_world(Vector2.ZERO)
			_play_click()
	)
	body.add_child(util_g)

	_status_lbl = Label.new()
	_status_lbl.text = "Ready — pick unit or toggle CLICK MAP"
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 10)
	_status_lbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	root_v.add_child(_status_lbl)

func _section_lbl(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", UiTheme.font_display)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", UiTheme.GOLD)
	return l

func _add_util_btn(parent: Container, txt: String, col: Color, fn: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button(b, "default", col)
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _set_status(txt: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = txt

func _play_click() -> void:
	if sound != null:
		sound.play_ui_click()

func bind(p_sim: GolemSim, p_cam: RtsCameraController, p_sound: SoundManager) -> void:
	sim = p_sim
	cam_ctrl = p_cam
	sound = p_sound
	if sim != null and sim.human_slot < sim.players.size():
		_selected_race_id = sim.players[sim.human_slot].race_id
	_click_mode = (cam_ctrl != null and cam_ctrl.cursor_mode == "sandbox_spawn")
	refresh()

func _on_unit_btn_pressed(kind_id: String) -> void:
	_armed_kind = kind_id
	if _click_mode:
		if cam_ctrl != null:
			cam_ctrl.cursor_mode = "sandbox_spawn"
		_set_status("Click ground to spawn x%d %s" % [_spawn_count, kind_id.to_upper()])
		_play_click()
		refresh()
		return
	var pos := cam_ctrl.focus_pos if cam_ctrl != null else Vector2.ZERO
	spawn_at(pos, kind_id)

func handle_ground_click(world_pos: Vector2) -> void:
	spawn_at(world_pos, _armed_kind)

func spawn_at(world_pos: Vector2, kind_id: String) -> void:
	if sim == null:
		return
	var owner_id := sim.human_slot
	if _spawn_side == "enemy":
		owner_id = 1 if sim.human_slot != 1 else 0
	var use_race := _selected_race_id
	if _spawn_side == "neutral" and kind_id not in ["creep_small", "creep_elite"]:
		owner_id = 1 if sim.human_slot != 1 else 0
	var res := sim.sandbox_spawn_batch(owner_id, kind_id, world_pos, _spawn_count, use_race)
	_play_click()
	_set_status("Spawned x%d %s (%s)" % [res.size(), kind_id.to_upper(), _spawn_side.to_upper()])

func refresh() -> void:
	_suppress_signals = true
	if _map_opt != null and sim != null:
		var mi := _map_ids.find(sim.map_id)
		if mi >= 0:
			_map_opt.selected = mi
	if _race_opt != null:
		var ri := _race_ids.find(_selected_race_id)
		if ri >= 0:
			_race_opt.selected = ri
	_suppress_signals = false

	_click_mode = (cam_ctrl != null and cam_ctrl.cursor_mode == "sandbox_spawn")
	for sid in _side_btns.keys():
		var rec: Dictionary = _side_btns[sid]
		UiTheme.apply_button(rec["btn"] as Button, "pill_active" if _spawn_side == sid else "pill", rec["col"] as Color)
	for cnt in _count_btns.keys():
		var cb: Button = _count_btns[cnt]
		UiTheme.apply_button(cb, "pill_active" if _spawn_count == int(cnt) else "pill", UiTheme.CYAN)
	if _mode_btn != null:
		_mode_btn.text = "CLICK MAP: ON" if _click_mode else "SPAWN AT CAM"
		UiTheme.apply_button(_mode_btn, "pill_active" if _click_mode else "pill", UiTheme.EMERALD if _click_mode else UiTheme.CYAN)

	var rspec := RaceRegistry.get_race(_selected_race_id)
	for u_spec in rspec.get("units", []):
		var slot := str(u_spec["slot"])
		if _unit_btns.has(slot):
			var ub: Button = _unit_btns[slot]
			ub.text = "%s [%s]" % [str(u_spec["short"]), str(u_spec["hotkey"])]
			UiTheme.apply_button(ub, "pill_active" if (_click_mode and _armed_kind == slot) else "default", UiTheme.CYAN)

	for extra_k in [
		["hero_golem", "HERO DEITY", UiTheme.GOLD],
		["creep_small", "WILDS CREEP", UiTheme.GOLD],
		["creep_elite", "ELITE BOSS", UiTheme.VIOLET],
	]:
		var ek := str(extra_k[0])
		if _unit_btns.has(ek):
			var eb: Button = _unit_btns[ek]
			eb.text = str(extra_k[1])
			UiTheme.apply_button(eb, "pill_active" if (_click_mode and _armed_kind == ek) else "default", extra_k[2] as Color)

	if sim != null:
		if _ai_btn != null:
			_ai_btn.text = "AI: FROZEN" if sim.sandbox_freeze_ai else "AI: LIVE"
			UiTheme.apply_button(_ai_btn, "pill_active" if not sim.sandbox_freeze_ai else "pill", UiTheme.EMERALD if not sim.sandbox_freeze_ai else UiTheme.CYAN)
		if _waves_btn != null:
			_waves_btn.text = "WAVES: ON" if sim.sandbox_auto_spawn else "WAVES: OFF"
			UiTheme.apply_button(_waves_btn, "pill_active" if sim.sandbox_auto_spawn else "pill", UiTheme.EMERALD if sim.sandbox_auto_spawn else UiTheme.CYAN)
		if _god_btn != null:
			_god_btn.text = "GOD: ON" if sim.sandbox_god_mode else "GOD: OFF"
			UiTheme.apply_button(_god_btn, "pill_active" if sim.sandbox_god_mode else "pill", UiTheme.GOLD if sim.sandbox_god_mode else UiTheme.CYAN)
		if _tier_btn != null and sim.human_slot < sim.players.size():
			_tier_btn.text = "TIER +1 (T%d)" % sim.players[sim.human_slot].tier

	for sk in _spd_btns.keys():
		var sb: Button = _spd_btns[sk]
		var active := is_equal_approx(_sim_speed, float(sk))
		UiTheme.apply_button(sb, "pill_active" if active else "pill", UiTheme.GOLD if active else UiTheme.CYAN)
