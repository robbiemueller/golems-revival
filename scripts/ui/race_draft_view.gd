class_name RaceDraftView
extends Control

signal draft_completed(final_cfg: Dictionary)
signal draft_cancelled

var profile: PlayerProfile
var net_session: NetSession
var sound: SoundManager

var _is_networked: bool = false
var _base_cfg: Dictionary = {}
var _pick_order: Array[int] = []
var _cursor: int = 0
var _picks: Dictionary = {} # slot_idx -> race_id
var _taken: Array[String] = []
var _slot_meta: Array[Dictionary] = []
var _turn_remaining: float = 20.0
var _hover_race: String = "aetherian"
var _rng := RandomNumberGenerator.new()
var _net_bound: bool = false

var _root_v: VBoxContainer
var _status_lbl: Label
var _timer_lbl: Label
var _timer_bar: ProgressBar
var _order_row: HBoxContainer
var _race_grid: GridContainer
var _detail_panel: PanelContainer
var _lock_btn: Button
var _cancel_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shell()

func _build_shell() -> void:
	for c in get_children():
		c.queue_free()

	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.022, 0.048, 0.88)
	add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var frame := UiTheme.make_ornate_panel("md", true, 34)
	margin.add_child(frame)

	_root_v = VBoxContainer.new()
	_root_v.add_theme_constant_override("separation", 12)
	frame.add_child(_root_v)

	# Header Row
	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 12)
	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	var title_l := Label.new()
	title_l.text = "8-PLAYER SNAKE SPECIES DRAFT"
	title_l.add_theme_font_override("font", UiTheme.font_hero)
	title_l.add_theme_font_size_override("font_size", 28)
	title_l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	_status_lbl = Label.new()
	_status_lbl.text = "Randomized 1→8 Pick Order • Watch opponents & counter-pick"
	_status_lbl.add_theme_font_override("font", UiTheme.font_semibold)
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)
	title_v.add_child(title_l)
	title_v.add_child(_status_lbl)
	top_h.add_child(title_v)

	_timer_lbl = Label.new()
	_timer_lbl.text = "20s"
	_timer_lbl.custom_minimum_size = Vector2(72, 0)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_timer_lbl.add_theme_font_override("font", UiTheme.font_mono)
	_timer_lbl.add_theme_font_size_override("font_size", 26)
	_timer_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	top_h.add_child(_timer_lbl)

	_cancel_btn = Button.new()
	_cancel_btn.text = "CANCEL"
	_cancel_btn.custom_minimum_size = Vector2(104, 36)
	UiTheme.apply_button(_cancel_btn, "danger", UiTheme.CRIMSON)
	_cancel_btn.pressed.connect(_on_cancel)
	top_h.add_child(_cancel_btn)
	_root_v.add_child(top_h)

	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 7)
	UiTheme.set_progress_fill(_timer_bar, UiTheme.GOLD)
	_root_v.add_child(_timer_bar)

	# 1 -> 8 Sequential Order Timeline
	_order_row = HBoxContainer.new()
	_order_row.add_theme_constant_override("separation", 6)
	_root_v.add_child(_order_row)

	# Split Content: Left 10-Race Grid | Right Hero Deity & Counter Inspector
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	_root_v.add_child(body)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left_scroll)

	_race_grid = GridContainer.new()
	_race_grid.columns = 2
	_race_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_grid.add_theme_constant_override("h_separation", 10)
	_race_grid.add_theme_constant_override("v_separation", 10)
	left_scroll.add_child(_race_grid)

	_detail_panel = UiTheme.make_ornate_panel("sm", false, 22)
	_detail_panel.custom_minimum_size = Vector2(440, 0)
	body.add_child(_detail_panel)

func open_solo_draft(base_cfg: Dictionary, p_profile: PlayerProfile, p_sound: SoundManager) -> void:
	profile = p_profile
	sound = p_sound
	net_session = null
	_is_networked = false
	_base_cfg = base_cfg.duplicate(true)
	_rng.seed = int(_base_cfg.get("seed", 1337))

	_slot_meta.clear()
	_pick_order.clear()
	_picks.clear()
	_taken.clear()

	var h_slot: int = int(_base_cfg.get("human_slot", 0))
	for i in range(8):
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[i]
		var is_h := (i == h_slot)
		_slot_meta.append({
			"slot": i,
			"state": "human" if is_h else "ai",
			"name": (profile.commander_name if profile != null else "Commander") if is_h else ("%s AI" % str(col_spec["name"])),
			"hero_skin": str(_base_cfg.get("human_hero_skin", "monolith")) if is_h else "monolith",
			"color": col_spec["color"],
		})
		_pick_order.append(i)

	# Randomize 1 -> 8 pick order each game!
	for i in range(_pick_order.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var tmp := _pick_order[i]
		_pick_order[i] = _pick_order[j]
		_pick_order[j] = tmp

	_cursor = 0
	var pref: String = str(_base_cfg.get("human_race", profile.selected_race if profile != null else "aetherian"))
	if profile != null and not profile.is_race_unlocked(pref):
		pref = "aetherian"
	_hover_race = pref
	_turn_remaining = 20.0 if _is_my_turn() else 1.15
	visible = true
	_rebuild_all()

func open_network_draft(p_net: NetSession, p_profile: PlayerProfile, p_sound: SoundManager) -> void:
	net_session = p_net
	profile = p_profile
	sound = p_sound
	_is_networked = true
	_hover_race = profile.selected_race if profile != null else "aetherian"
	if not _net_bound and net_session != null:
		_net_bound = true
		net_session.race_draft_updated.connect(apply_network_state)
		net_session.race_draft_cancelled.connect(func():
			visible = false
			draft_cancelled.emit()
		)
	visible = true
	if net_session != null and bool(net_session.race_draft_state.get("active", false)):
		apply_network_state(net_session.race_draft_state)

func apply_network_state(state_dict: Dictionary) -> void:
	if not bool(state_dict.get("active", false)):
		visible = false
		return
	visible = true
	_pick_order.clear()
	for s_raw in state_dict.get("pick_order", []):
		_pick_order.append(int(s_raw))
	_cursor = int(state_dict.get("cursor", 0))
	_picks = (state_dict.get("picks", {}) as Dictionary).duplicate()
	_taken.clear()
	for t_raw in state_dict.get("taken", []):
		_taken.append(str(t_raw))
	_turn_remaining = float(state_dict.get("turn_remaining", 20.0))

	_slot_meta.clear()
	var net_slots: Array = state_dict.get("slots", [])
	for i in range(mini(8, net_slots.size())):
		var sd: Dictionary = net_slots[i]
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[i]
		_slot_meta.append({
			"slot": i,
			"state": str(sd.get("state", "ai")),
			"name": str(sd.get("name", col_spec["name"])),
			"hero_skin": str(sd.get("hero_skin", "monolith")),
			"color": col_spec["color"],
		})
	if _taken.has(_hover_race):
		for cand in RaceRegistry.get_all_race_ids():
			if not _taken.has(cand) and (profile == null or profile.is_race_unlocked(cand)):
				_hover_race = cand
				break
	_rebuild_all()

func _my_slot() -> int:
	if _is_networked and net_session != null:
		return net_session.local_slot
	return int(_base_cfg.get("human_slot", 0))

func _active_slot() -> int:
	if _cursor >= 0 and _cursor < _pick_order.size():
		return _pick_order[_cursor]
	return -1

func _is_my_turn() -> bool:
	return visible and _active_slot() == _my_slot()

func _process(delta: float) -> void:
	if not visible:
		return
	if _is_networked:
		if net_session != null:
			if net_session.is_host:
				net_session.pump_race_draft(delta)
			_turn_remaining = maxf(0.0, _turn_remaining - delta)
			_update_timer_ui()
		return

	if _cursor >= _pick_order.size():
		return
	_turn_remaining -= delta
	_update_timer_ui()
	if _turn_remaining <= 0.0:
		var act := _active_slot()
		if act == _my_slot():
			var auto_r := _hover_race
			if _taken.has(auto_r) or (profile != null and not profile.is_race_unlocked(auto_r)):
				auto_r = _pick_best_available(true)
			lock_in_race(auto_r)
		else:
			lock_in_race(_pick_best_available(false))

func _update_timer_ui() -> void:
	if _timer_lbl == null or _timer_bar == null:
		return
	_timer_lbl.text = "%ds" % int(ceil(maxf(0.0, _turn_remaining)))
	var max_t := 20.0 if _is_my_turn() else 1.15
	_timer_bar.value = clampf((_turn_remaining / max_t) * 100.0, 0.0, 100.0)

func _pick_best_available(require_unlocked: bool) -> String:
	var candidates: Array[String] = []
	for rid in RaceRegistry.get_all_race_ids():
		if _taken.has(rid):
			continue
		if require_unlocked and profile != null and not profile.is_race_unlocked(rid):
			continue
		if not require_unlocked and not bool(RaceRegistry.get_race(rid).get("starter", false)):
			continue
		candidates.append(rid)
	if candidates.is_empty():
		for rid in RaceRegistry.get_all_race_ids():
			if not _taken.has(rid):
				candidates.append(rid)
	if candidates.is_empty():
		return "aetherian"
	var best := candidates[0]
	var best_sc := -999.0
	for c in candidates:
		var sc := RaceRegistry.get_counter_score(c, _taken) + _rng.randf_range(0.0, 0.35)
		if sc > best_sc:
			best_sc = sc
			best = c
	return best

func lock_in_race(race_id: String) -> void:
	if _taken.has(race_id):
		return
	if _is_networked:
		if net_session != null and _is_my_turn():
			net_session.submit_draft_race_pick(race_id)
		return
	var act := _active_slot()
	if act < 0:
		return
	if act == _my_slot() and profile != null and not profile.is_race_unlocked(race_id):
		return
	_picks[act] = race_id
	_taken.append(race_id)
	if sound != null:
		sound.play_ui_click()
	_cursor += 1
	if _cursor >= _pick_order.size():
		_finish_solo_draft()
		return
	if _taken.has(_hover_race):
		_hover_race = _pick_best_available(true)
	_turn_remaining = 20.0 if _is_my_turn() else 1.15
	_rebuild_all()

func _finish_solo_draft() -> void:
	var final_cfg := _base_cfg.duplicate(true)
	var my_s := _my_slot()
	var slot_cfgs: Array[Dictionary] = []
	for i in range(8):
		var rid := str(_picks.get(i, "aetherian"))
		var meta: Dictionary = _slot_meta[i]
		var r_spec := RaceRegistry.get_race(rid)
		var is_h := (i == my_s)
		slot_cfgs.append({
			"active": true,
			"is_human": is_h,
			"name": ("You (%s)" % str(r_spec["short"])) if is_h else ("%s %s" % [str(FactionData.PLAYER_COLORS[i]["name"]), str(r_spec["short"])]),
			"race_id": rid,
			"hero_skin": str(meta.get("hero_skin", "monolith")),
		})
	var first_slot: int = _pick_order[0] if not _pick_order.is_empty() else 0
	var home_race := str(_picks.get(first_slot, "aetherian"))
	var home_map := str(RaceRegistry.get_race(home_race).get("map_id", "vaelora"))
	final_cfg["home_player_id"] = first_slot
	final_cfg["home_race_id"] = home_race
	if not bool(final_cfg.get("manual_map_override", false)):
		final_cfg["map_id"] = home_map
	var my_race := str(_picks.get(my_s, "aetherian"))
	final_cfg["human_race"] = my_race
	final_cfg["slot_configs"] = slot_cfgs
	if profile != null:
		profile.selected_race = my_race
		profile.save_profile()
	visible = false
	draft_completed.emit(final_cfg)

func _on_cancel() -> void:
	if _is_networked and net_session != null and net_session.is_host:
		net_session.cancel_race_draft()
	visible = false
	draft_cancelled.emit()

func _rebuild_all() -> void:
	if _order_row == null:
		return
	_rebuild_order_timeline()
	_rebuild_race_grid()
	_rebuild_detail_inspector()
	_update_timer_ui()

func _rebuild_order_timeline() -> void:
	for c in _order_row.get_children():
		c.queue_free()
	var act := _active_slot()
	var my_s := _my_slot()
	var home_slot := _pick_order[0] if not _pick_order.is_empty() else -1
	var home_picked := str(_picks.get(home_slot, "")) if home_slot >= 0 else ""
	var planet_suffix := ""
	if home_picked != "":
		var h_map := str(RaceRegistry.get_race(home_picked).get("map_id", "vaelora"))
		var h_planet := str(RaceRegistry.get_map(h_map).get("planet", "Vaelora")).to_upper()
		planet_suffix = "  •  HOMEWORLD ARENA: %s" % h_planet
	else:
		planet_suffix = "  •  PICK #1 SETS THE HOMEWORLD PLANET"

	if act == my_s:
		var role_hint := "YOU ARE HOME DEFENDER (#1) — Choose Your Species & Homeworld!" if _cursor == 0 else ("YOUR TURN TO PICK (#%d) — Select a Civilization & Lock In%s" % [_cursor + 1, planet_suffix])
		_status_lbl.text = role_hint
		_status_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	elif act >= 0 and act < _slot_meta.size():
		_status_lbl.text = "Pick #%d / %d — %s is choosing...%s" % [_cursor + 1, _pick_order.size(), str(_slot_meta[act]["name"]), planet_suffix]
		_status_lbl.add_theme_color_override("font_color", UiTheme.CYAN_BRIGHT)

	for idx in range(_pick_order.size()):
		var sidx := _pick_order[idx]
		var meta: Dictionary = _slot_meta[sidx] if sidx < _slot_meta.size() else {"name": "Slot %d" % (sidx + 1), "color": Color.WHITE}
		var pcol: Color = meta["color"]
		var is_cur := (idx == _cursor)
		var is_me := (sidx == my_s)
		var picked_r := str(_picks.get(sidx, ""))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rim_col := UiTheme.GOLD_BRIGHT if is_cur else (UiTheme.CYAN if is_me else (pcol if picked_r != "" else UiTheme.BORDER_SUBTLE))
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.08, 0.14, 0.24, 0.96) if is_cur else Color(0.025, 0.038, 0.075, 0.92)
		csb.border_color = rim_col
		csb.set_border_width_all(2 if (is_cur or is_me) else 1)
		csb.set_corner_radius_all(5)
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 6
		csb.content_margin_bottom = 6
		if is_cur:
			csb.shadow_color = Color(UiTheme.CYAN.r, UiTheme.CYAN.g, UiTheme.CYAN.b, 0.45)
			csb.shadow_size = 8
		card.add_theme_stylebox_override("panel", csb)

		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 6)
		if picked_r != "":
			var pcrest := TextureRect.new()
			pcrest.texture = UiTheme.get_race_crest(picked_r)
			pcrest.custom_minimum_size = Vector2(26, 26)
			pcrest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pcrest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pcrest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ch.add_child(pcrest)
		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 2)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 4)
		var bar := ColorRect.new()
		bar.color = pcol
		bar.custom_minimum_size = Vector2(4, 14)
		top.add_child(bar)
		var nl := Label.new()
		var home_tag := " ★HOME" if idx == 0 else ""
		nl.text = "#%d %s%s" % [idx + 1, ("YOU" if is_me else str(meta["name"]).split(" ")[0]), home_tag]
		nl.clip_text = true
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_override("font", UiTheme.font_semibold)
		nl.add_theme_font_size_override("font_size", 11)
		nl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT if is_me else UiTheme.TEXT_PRIMARY)
		top.add_child(nl)
		cv.add_child(top)

		var pick_l := Label.new()
		if picked_r != "":
			pick_l.text = str(RaceRegistry.get_race(picked_r)["short"]).to_upper()
			pick_l.add_theme_color_override("font_color", RaceRegistry.get_race(picked_r)["accent_color"])
		elif is_cur:
			pick_l.text = "PICKING..."
			pick_l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
		else:
			pick_l.text = "WAITING"
			pick_l.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		pick_l.add_theme_font_override("font", UiTheme.font_display)
		pick_l.add_theme_font_size_override("font_size", 11)
		cv.add_child(pick_l)
		ch.add_child(cv)
		card.add_child(ch)
		_order_row.add_child(card)

func _rebuild_race_grid() -> void:
	for c in _race_grid.get_children():
		c.queue_free()
	_race_grid.columns = 5
	var my_turn := _is_my_turn()
	for r_spec in RaceRegistry.RACES:
		var rid := str(r_spec["id"])
		var rac: Color = r_spec["accent_color"]
		var unlocked := (profile == null) or profile.is_race_unlocked(rid)
		var taken_by := ""
		for sidx_raw in _picks.keys():
			if str(_picks[sidx_raw]) == rid:
				var sidx := int(sidx_raw)
				taken_by = str(_slot_meta[sidx]["name"]) if sidx < _slot_meta.size() else "Taken"
				break
		var is_taken := taken_by != ""
		var selected := (_hover_race == rid)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(150, 272)
		btn.tooltip_text = "%s — %s" % [str(r_spec["name"]), str(r_spec["archetype"])]
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var card := UiTheme.make_art_frame(UiTheme.get_card_art(rid, "deity"), Vector2(150, 272), selected and not is_taken, UiTheme.CYAN_BRIGHT, "sm")
		card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if is_taken or not unlocked:
			(card.get_node("Art") as TextureRect).modulate = Color(0.38, 0.38, 0.44)
		card.add_child(UiTheme.make_caption_shade(0.36))

		var crest := TextureRect.new()
		crest.texture = UiTheme.get_race_crest(rid)
		crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.anchor_left = 0.5
		crest.anchor_right = 0.5
		crest.anchor_top = 1.0
		crest.anchor_bottom = 1.0
		crest.offset_left = -22
		crest.offset_right = 22
		crest.offset_top = -88
		crest.offset_bottom = -44
		crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(crest)

		var nm := UiTheme.make_label(str(r_spec["short"]).to_upper(), UiTheme.font_hero, 16, UiTheme.TEXT_MUTED if is_taken else Color("#FFF1CC"), 3)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.anchor_left = 0.0
		nm.anchor_right = 1.0
		nm.anchor_top = 1.0
		nm.anchor_bottom = 1.0
		nm.offset_top = -42
		nm.offset_bottom = -16
		card.add_child(nm)

		var badge: Control = null
		if is_taken:
			# Bold centered crimson PICKED stamp across darkened card + player chip
			var stamp := PanelContainer.new()
			stamp.anchor_left = 0.08
			stamp.anchor_right = 0.92
			stamp.anchor_top = 0.36
			stamp.anchor_bottom = 0.50
			stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ssb := StyleBoxFlat.new()
			ssb.bg_color = Color(0.45, 0.05, 0.10, 0.94)
			ssb.border_color = Color("#FB7185")
			ssb.set_border_width_all(2)
			ssb.set_corner_radius_all(4)
			stamp.add_theme_stylebox_override("panel", ssb)
			var sl := UiTheme.make_label("PICKED", UiTheme.font_hero, 15, Color("#FFE4E6"), 2)
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			stamp.add_child(sl)
			card.add_child(stamp)
			badge = UiTheme.make_tag(taken_by.split(" ")[0].to_upper(), Color("#FFE4E6"), Color(0.42, 0.06, 0.12, 0.92))
		elif not unlocked:
			badge = UiTheme.make_tag("LOCKED • %d VP" % int(r_spec["cost_vp"]), UiTheme.AMBER, Color(0.06, 0.04, 0.02, 0.92))
		else:
			var strong_hits := 0
			var weak_hits := 0
			var s_arr: Array = r_spec.get("strong_vs", [])
			var w_arr: Array = r_spec.get("weak_vs", [])
			for tk in _taken:
				if s_arr.has(tk):
					strong_hits += 1
				if w_arr.has(tk):
					weak_hits += 1
			if strong_hits > 0 and strong_hits >= weak_hits:
				badge = UiTheme.make_tag("▲ COUNTERS %d" % strong_hits, UiTheme.EMERALD, Color(0.02, 0.08, 0.05, 0.92))
			elif weak_hits > 0:
				badge = UiTheme.make_tag("▼ RISK %d" % weak_hits, Color("#FDA4AF"), Color(0.12, 0.02, 0.05, 0.92))
		if badge != null:
			badge.position = Vector2(12, 12)
			card.add_child(badge)

		btn.add_child(card)
		UiTheme.ignore_mouse_recursive(btn, true)
		UiTheme.bind_hover_juice(btn, sound, 1.03)
		btn.pressed.connect(func():
			_hover_race = rid
			if sound != null:
				sound.play_ui_click()
			_rebuild_race_grid()
			_rebuild_detail_inspector()
		)
		_race_grid.add_child(btn)

func _rebuild_detail_inspector() -> void:
	for c in _detail_panel.get_children():
		c.queue_free()
	var r := RaceRegistry.get_race(_hover_race)
	var rac: Color = r["accent_color"]
	var unlocked := (profile == null) or profile.is_race_unlocked(_hover_race)
	var is_taken := _taken.has(_hover_race)
	var can_lock := _is_my_turn() and unlocked and not is_taken

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_detail_panel.add_child(v)

	var rn := UiTheme.make_label(str(r["deity_name"]).split(",")[0].to_upper(), UiTheme.font_hero, 30, UiTheme.GOLD_BRIGHT_DYN, 3)
	rn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rn.material = UiTheme.make_gold_title_material()
	v.add_child(rn)
	var sub := UiTheme.make_label(str(r["name"]).to_upper(), UiTheme.font_display, 14, rac.lightened(0.35))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	var banner_tex: Texture2D = UiTheme.get_race_splash(_hover_race) if bool(r.get("starter", false)) else UiTheme.get_bust_texture(UiTheme.get_card_art(_hover_race, "deity"), 1.9)
	var banner := UiTheme.make_art_frame(banner_tex, Vector2(0, 200), false, rac, "sm")
	(banner.get_node("Art") as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(banner)

	for tp in [
		["DEITY PASSIVE", str(r["deity_passive_name"]), str(r["deity_passive_desc"]), "ab_deity_aegis"],
		["ARMY TRAIT", str(r["trait_name"]), str(r["trait_desc"]), "ab_deity_strike"],
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ic := UiTheme.make_art_frame(UiTheme.get_painted_icon(str(tp[3])), Vector2(44, 44), false, rac, "xs")
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 1)
		tv.add_child(UiTheme.make_label("%s — %s" % [str(tp[0]), str(tp[1]).to_upper()], UiTheme.font_display, 12, Color("#FFE9B0")))
		var d := UiTheme.make_label(str(tp[2]), UiTheme.font_body, 12, Color("#B8C2D4"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tv.add_child(d)
		row.add_child(tv)
		v.add_child(row)

	var c_lbl := UiTheme.make_label("Matchup: %s" % str(r["counter_summary"]), UiTheme.font_semibold, 12, UiTheme.EMERALD.lightened(0.15))
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(c_lbl)

	var u_hdr := UiTheme.make_label("UNIT ROSTER", UiTheme.font_display, 13, UiTheme.GOLD_BRIGHT)
	u_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(u_hdr)
	var urow := HBoxContainer.new()
	urow.add_theme_constant_override("separation", 8)
	for us in r["units"]:
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.add_theme_constant_override("separation", 2)
		var art := UiTheme.make_art_frame(UiTheme.get_card_art(_hover_race, str(us["slot"])), Vector2(0, 92), false, rac, "xs")
		uv.add_child(art)
		var ul := UiTheme.make_label("[%s] %s" % [str(us["hotkey"]), str(us["short"])], UiTheme.font_semibold, 12, Color("#E8EDF5"))
		ul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ul.clip_text = true
		uv.add_child(ul)
		urow.add_child(uv)
	v.add_child(urow)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	_lock_btn = Button.new()
	_lock_btn.custom_minimum_size = Vector2(0, 56)
	_lock_btn.disabled = not can_lock
	if is_taken:
		_lock_btn.text = "ALREADY TAKEN"
	elif not unlocked:
		_lock_btn.text = "LOCKED IN CODEX (%d VP)" % int(r["cost_vp"])
	elif _is_my_turn():
		_lock_btn.text = "LOCK IN %s" % str(r["short"]).to_upper()
	else:
		_lock_btn.text = "WAIT FOR YOUR TURN..."
	UiTheme.apply_button(_lock_btn, "cyan" if can_lock else "pill", UiTheme.CYAN if can_lock else UiTheme.CYAN_DIM)
	_lock_btn.add_theme_font_override("font", UiTheme.font_hero)
	_lock_btn.add_theme_font_size_override("font_size", 18)
	_lock_btn.pressed.connect(func(): lock_in_race(_hover_race))
	v.add_child(_lock_btn)
