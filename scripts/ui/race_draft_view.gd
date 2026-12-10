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

	var frame := PanelContainer.new()
	frame.clip_contents = true
	UiTheme.apply_panel(frame, UiTheme.GOLD, 12, 18, 2, UiTheme.BG_PANEL)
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
	title_l.text = "PANTHEON RACE DRAFT  •  SEQUENTIAL UNIQUE LOCK-IN"
	title_l.add_theme_font_override("font", UiTheme.font_hero)
	title_l.add_theme_font_size_override("font_size", 22)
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

	_detail_panel = PanelContainer.new()
	_detail_panel.custom_minimum_size = Vector2(432, 0)
	_detail_panel.clip_contents = true
	UiTheme.apply_panel(_detail_panel, UiTheme.CYAN_DIM, 10, 14, 2, UiTheme.BG_RECESSED)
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
	if act == my_s:
		_status_lbl.text = "YOUR TURN TO PICK (#%d) — Select a Civilization & Lock In" % (_cursor + 1)
		_status_lbl.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	elif act >= 0 and act < _slot_meta.size():
		_status_lbl.text = "Pick #%d / %d — %s is choosing..." % [_cursor + 1, _pick_order.size(), str(_slot_meta[act]["name"])]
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
		UiTheme.apply_panel(card, rim_col, 8, 7, 2 if is_cur else 1, UiTheme.BG_ELEVATED if is_cur else UiTheme.BG_RECESSED)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 4)
		var bar := ColorRect.new()
		bar.color = pcol
		bar.custom_minimum_size = Vector2(4, 14)
		top.add_child(bar)
		var nl := Label.new()
		nl.text = "#%d %s" % [idx + 1, ("YOU" if is_me else str(meta["name"]).split(" ")[0])]
		nl.clip_text = true
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_override("font", UiTheme.font_semibold)
		nl.add_theme_font_size_override("font_size", 10)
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
		pick_l.add_theme_font_size_override("font_size", 10)
		cv.add_child(pick_l)
		card.add_child(cv)
		_order_row.add_child(card)

func _rebuild_race_grid() -> void:
	for c in _race_grid.get_children():
		c.queue_free()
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
		btn.custom_minimum_size = Vector2(0, 74)
		btn.disabled = is_taken
		var variant := "card_active" if (selected and not is_taken) else "card"
		UiTheme.apply_button(btn, variant, rac if unlocked else UiTheme.TEXT_MUTED)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var dtex := UiTheme.get_unit_portrait(rid, "deity")
		row.add_child(UiTheme.make_portrait_frame(dtex, Vector2(54, 54), rac if (unlocked and not is_taken) else UiTheme.TEXT_MUTED, 7))

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 2)

		var nm := Label.new()
		nm.text = str(r_spec["name"]).to_upper()
		nm.clip_text = true
		nm.add_theme_font_override("font", UiTheme.font_display)
		nm.add_theme_font_size_override("font_size", 11)
		nm.add_theme_color_override("font_color", UiTheme.TEXT_MUTED if is_taken else (rac.lightened(0.28) if selected else UiTheme.TEXT_PRIMARY))
		info.add_child(nm)

		var sub := Label.new()
		sub.text = "%s  •  Deity: %s" % [str(r_spec["archetype"]), str(r_spec["deity_name"]).split(",")[0]]
		sub.clip_text = true
		sub.add_theme_font_size_override("font_size", 10)
		sub.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		info.add_child(sub)

		var badge_row := HBoxContainer.new()
		badge_row.add_theme_constant_override("separation", 4)
		if is_taken:
			badge_row.add_child(UiTheme.make_tag("PICKED • %s" % taken_by.left(12).to_upper(), UiTheme.CRIMSON, Color(0.10, 0.02, 0.04, 0.94)))
		elif not unlocked:
			badge_row.add_child(UiTheme.make_tag("LOCKED IN CODEX • %d VP" % int(r_spec["cost_vp"]), UiTheme.AMBER, Color(0.05, 0.04, 0.02, 0.9)))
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
			if strong_hits > 0:
				badge_row.add_child(UiTheme.make_tag("▲ COUNTERS %d" % strong_hits, UiTheme.EMERALD, Color(0.02, 0.08, 0.05, 0.92)))
			if weak_hits > 0:
				badge_row.add_child(UiTheme.make_tag("▼ RISK VS %d" % weak_hits, UiTheme.CRIMSON, Color(0.10, 0.02, 0.04, 0.92)))
			if strong_hits == 0 and weak_hits == 0:
				badge_row.add_child(UiTheme.make_tag("READY TO LOCK" if my_turn else "AVAILABLE", rac, Color(0.03, 0.05, 0.09, 0.9)))
		info.add_child(badge_row)
		row.add_child(info)
		UiTheme.attach_card_content(btn, row, 8, 6)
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
	v.add_theme_constant_override("separation", 8)
	_detail_panel.add_child(v)

	var hero_h := HBoxContainer.new()
	hero_h.add_theme_constant_override("separation", 10)
	hero_h.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(_hover_race, "deity"), Vector2(76, 76), rac, 10, true))
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rn := Label.new()
	rn.text = str(r["name"]).to_upper()
	rn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rn.add_theme_font_override("font", UiTheme.font_display)
	rn.add_theme_font_size_override("font_size", 15)
	rn.add_theme_color_override("font_color", rac.lightened(0.25))
	var dn := Label.new()
	dn.text = "Deity: %s\nWorld: %s" % [str(r["deity_name"]), str(r["homeworld"])]
	dn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dn.add_theme_font_size_override("font_size", 11)
	dn.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	hv.add_child(rn)
	hv.add_child(dn)
	hero_h.add_child(hv)
	v.add_child(hero_h)

	var dp_box := PanelContainer.new()
	UiTheme.apply_panel(dp_box, UiTheme.GOLD_DIM, 8, 8, 0, UiTheme.BG_PANEL)
	var dp_l := Label.new()
	dp_l.text = "DEITY PASSIVE — %s\n%s" % [str(r["deity_passive_name"]).to_upper(), str(r["deity_passive_desc"])]
	dp_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dp_l.add_theme_font_size_override("font_size", 11)
	dp_l.add_theme_color_override("font_color", UiTheme.GOLD_BRIGHT)
	dp_box.add_child(dp_l)
	v.add_child(dp_box)

	var tr_box := PanelContainer.new()
	UiTheme.apply_panel(tr_box, rac, 8, 8, 0, UiTheme.BG_PANEL)
	var tr_l := Label.new()
	tr_l.text = "ARMY TRAIT — %s\n%s" % [str(r["trait_name"]).to_upper(), str(r["trait_desc"])]
	tr_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_l.add_theme_font_size_override("font_size", 11)
	tr_l.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	tr_box.add_child(tr_l)
	v.add_child(tr_box)

	var c_lbl := Label.new()
	c_lbl.text = "MATCHUP INTEL: %s" % str(r["counter_summary"])
	c_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_lbl.add_theme_font_size_override("font_size", 11)
	c_lbl.add_theme_color_override("font_color", UiTheme.EMERALD)
	v.add_child(c_lbl)

	var u_hdr := Label.new()
	u_hdr.text = "RACIAL UNIT LINEUP  •  HOTKEYS [Z] [X] [C] [V]"
	u_hdr.add_theme_font_override("font", UiTheme.font_semibold)
	u_hdr.add_theme_font_size_override("font_size", 11)
	u_hdr.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
	v.add_child(u_hdr)

	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 6)
	ugrid.add_theme_constant_override("v_separation", 6)
	for us in r["units"]:
		var ucard := PanelContainer.new()
		ucard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.apply_panel(ucard, UiTheme.BORDER_SUBTLE, 6, 6, 0, UiTheme.BG_PANEL)
		var uh := HBoxContainer.new()
		uh.add_theme_constant_override("separation", 7)
		uh.add_child(UiTheme.make_portrait_frame(UiTheme.get_unit_portrait(_hover_race, str(us["slot"])), Vector2(36, 36), rac, 5))
		var uv := VBoxContainer.new()
		uv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ul := Label.new()
		ul.text = "[%s] %s" % [str(us["hotkey"]), str(us["short"])]
		ul.clip_text = true
		ul.add_theme_font_override("font", UiTheme.font_semibold)
		ul.add_theme_font_size_override("font_size", 11)
		var ur := Label.new()
		ur.text = str(us["role"]).capitalize()
		ur.add_theme_font_size_override("font_size", 9)
		ur.add_theme_color_override("font_color", UiTheme.TEXT_SECONDARY)
		uv.add_child(ul)
		uv.add_child(ur)
		uh.add_child(uv)
		ucard.add_child(uh)
		ugrid.add_child(ucard)
	v.add_child(ugrid)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)

	_lock_btn = Button.new()
	_lock_btn.custom_minimum_size = Vector2(0, 50)
	_lock_btn.disabled = not can_lock
	if is_taken:
		_lock_btn.text = "ALREADY TAKEN"
	elif not unlocked:
		_lock_btn.text = "LOCKED IN CODEX (%d VP)" % int(r["cost_vp"])
	elif _is_my_turn():
		_lock_btn.text = "LOCK IN %s" % str(r["short"]).to_upper()
	else:
		_lock_btn.text = "WAIT FOR YOUR TURN..."
	UiTheme.apply_button(_lock_btn, "gold" if can_lock else "pill", UiTheme.GOLD if can_lock else UiTheme.CYAN_DIM)
	_lock_btn.pressed.connect(func(): lock_in_race(_hover_race))
	v.add_child(_lock_btn)
