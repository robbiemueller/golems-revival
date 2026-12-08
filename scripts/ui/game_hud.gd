class_name GameHud
extends CanvasLayer

signal start_match_requested(config: Dictionary)
signal preview_map_requested(map_id: String, race_id: String)
signal watch_replay_requested(use_current_match: bool)
signal replay_speed_changed(speed: float)
signal exit_replay_requested
signal pause_toggled
signal mute_toggled

var sim: GolemSim
var cam_ctrl: RtsCameraController
var sound: SoundManager
var profile: PlayerProfile
var net_session: NetSession
var steam_platform: SteamPlatform
var leaderboard: LeaderboardService

var _clock_lbl: Label
var _draft_lbl: Label
var _net_lbl: Label
var _sd_lbl: Label
var _perf_lbl: Label
var _lock_btn: Button
var _fs_btn: Button
var _pause_btn: Button
var _mute_btn: Button

var _banner_panel: PanelContainer
var _banner_head: Label
var _banner_sub: Label
var _banner_timer: float = 0.0
var _feed_vbox: VBoxContainer
var _feed_items: Array[Dictionary] = []

var _prep_panel: PanelContainer
var _prep_title: Label
var _prep_timer_lbl: Label
var _prep_btns: Dictionary = {}

var _lb_rows_box: VBoxContainer
var _lb_collapsed: bool = false
var _lb_toggle_btn: Button
var _last_lb_hash: String = ""

var _minimap: MinimapControl
var _essence_lbl: Label
var _kills_lbl: Label
var _tier_lbl: Label
var _tier_bar: ProgressBar
var _hero_lbl: Label
var _spawn_btns: Dictionary = {}
var _sel_lbl: Label
var _upg_btns: Dictionary = {}

var _draft_layer: ColorRect
var _draft_title_lbl: Label
var _draft_timer_lbl: Label
var _draft_timer_bar: ProgressBar
var _draft_status_lbl: Label
var _draft_cards_box: HBoxContainer
var _draft_reroll_btn: Button
var _draft_rendered_sig: String = ""
var _draft_ui_open: bool = false
var _replay_bar: PanelContainer
var _replay_speed_btns: Dictionary = {}

var _modal_layer: ColorRect
var _victory_shown: bool = false
var _menu_tab: String = "play" # play, codex, armory
var _codex_selected_race: String = "aetherian"
var _codex_filter: String = "all" # all, unlocked, locked
var _lobby_queue: String = "casual" # casual, ranked, custom
var _lobby_private: bool = true
var _join_ip_txt: String = "127.0.0.1"
var _join_port_txt: String = "24777"
var _net_bound: bool = false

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

	if net_session != null and not _net_bound:
		_net_bound = true
		net_session.lobby_updated.connect(func():
			if _modal_layer != null and _modal_layer.visible and _menu_tab == "lobby":
				show_launch_modal()
		)
		net_session.lobby_error.connect(func(msg: String):
			show_banner("LOBBY NOTICE", msg)
			if _modal_layer != null and _modal_layer.visible and _menu_tab == "lobby":
				show_launch_modal()
		)

	_minimap.sim = sim
	_minimap.cam_ctrl = cam_ctrl
	_victory_shown = false
	_draft_ui_open = false
	_draft_rendered_sig = ""
	if _draft_layer != null:
		_draft_layer.visible = false
	if _pause_btn != null:
		_pause_btn.disabled = sim.is_networked
	_last_lb_hash = ""
	_feed_items.clear()
	_refresh_feed()
	_refresh_race_unit_buttons()

func hide_modal_for_network_start() -> void:
	if _modal_layer != null:
		_modal_layer.visible = false
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(false)

func _refresh_race_unit_buttons() -> void:
	if sim == null:
		return
	var human := sim.players[sim.human_slot]
	var r_spec := RaceRegistry.get_race(human.race_id)
	for u_spec in r_spec["units"]:
		var slot: String = str(u_spec["slot"])
		var label_txt := "%s [%s]\n%s" % [str(u_spec["short"]), str(u_spec["hotkey"]), str(u_spec["hint"])]
		if _spawn_btns.has(slot):
			(_spawn_btns[slot] as Button).text = label_txt
		if _prep_btns.has(slot):
			(_prep_btns[slot] as Button).text = label_txt

func show_banner(headline: String, subtext: String = "") -> void:
	_banner_head.text = headline
	_banner_sub.text = subtext
	_banner_sub.visible = subtext != ""
	_banner_panel.visible = true
	_banner_timer = 2.5

func ingest_events(events: Array[Dictionary]) -> void:
	if sim == null:
		return
	var now := Time.get_ticks_msec()
	for ev in events:
		match ev.get("type", ""):
			"battle_started":
				show_banner("BATTLE BEGINS!", "Base Golems & your Hero Golem are ready for war")
			"draft_started":
				show_banner("ASCENSION DRAFT — ROUND %d" % int(ev["round"]), "All combat paused • Pick 1 of 4 Upgrades for your Hero Golem!")
			"draft_ended":
				show_banner("ASCENSION COMPLETE!", "Your Hero Golem has evolved — Resume the war!")
			"hero_slain":
				var hk := sim.players[int(ev["killer_id"])]
				var hv := sim.players[int(ev["victim_id"])]
				_push_feed("%s slew %s's Hero Golem! (Respawns in %ds)" % [hk.name, hv.name, int(ceil(float(ev["respawn"])))], now + 7500)
			"hero_respawned":
				var hp := sim.players[int(ev["player_id"])]
				_push_feed("%s's Hero Golem has re-awakened!" % hp.name, now + 5500)
			"core_destroyed":
				var k := sim.players[int(ev["killer_id"])]
				var v := sim.players[int(ev["victim_id"])]
				_push_feed("%s destroyed %s's Core!" % [k.name, v.name], now + 8000)
			"center_captured":
				var p := sim.players[int(ev["player_id"])]
				_push_feed("%s captured the Center Citadel!" % p.name, now + 6500)
			"sudden_death":
				_push_feed("SUDDEN DEATH ACTIVE — Core shields failing!", now + 10000)

func _push_feed(text: String, exp_ms: int) -> void:
	_feed_items.append({"text": text, "exp": exp_ms})
	if _feed_items.size() > 4:
		_feed_items.pop_front()
	_refresh_feed()

func _refresh_feed() -> void:
	for c in _feed_vbox.get_children():
		c.queue_free()
	for item in _feed_items:
		var l := Label.new()
		l.text = item["text"]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color("#e2e8f0"))
		_feed_vbox.add_child(l)

func update_hud(fps: int, dt: float) -> void:
	if sim == null:
		return
	var human := sim.players[sim.human_slot]

	# Banner fade timer
	if _banner_timer > 0.0:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	# Expire feed items
	var now := Time.get_ticks_msec()
	var prev_len := _feed_items.size()
	_feed_items = _feed_items.filter(func(x): return int(x["exp"]) > now)
	if _feed_items.size() != prev_len:
		_refresh_feed()

	# Top-left bar
	if not sim.battle_started:
		_clock_lbl.text = "PREP %ds" % int(ceil(sim.prep_remaining))
	else:
		var m := int(sim.elapsed_seconds) / 60
		var s := int(sim.elapsed_seconds) % 60
		_clock_lbl.text = "%02d:%02d" % [m, s]

	if sim.draft_active:
		_draft_lbl.text = "DRAFT ACTIVE!"
		_draft_lbl.add_theme_color_override("font_color", Color("#facc15"))
	else:
		var nxt := sim.get_next_draft_seconds()
		if nxt > 0.0:
			var drem := maxf(0.0, nxt - sim.elapsed_seconds)
			_draft_lbl.text = "DRAFT %02d:%02d" % [int(drem) / 60, int(drem) % 60]
			_draft_lbl.add_theme_color_override("font_color", Color("#fde047") if drem <= 15.0 else Color("#facc15"))
		else:
			_draft_lbl.text = "DRAFTS DONE"
			_draft_lbl.add_theme_color_override("font_color", Color("#94a3b8"))

	if sim.sudden_death_active:
		_sd_lbl.text = "SUDDEN DEATH"
		_sd_lbl.add_theme_color_override("font_color", Color("#ff4d5e"))
	elif sim.sudden_death_seconds > 0.0:
		var rem := maxf(0.0, sim.sudden_death_seconds - sim.elapsed_seconds)
		_sd_lbl.text = "SD %02d:%02d" % [int(rem) / 60, int(rem) % 60]
		_sd_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	else:
		_sd_lbl.text = "SD OFF"

	_perf_lbl.text = "%d FPS • %d Units" % [fps, sim.units.size()]
	if _net_lbl != null:
		_net_lbl.visible = sim.is_networked
		if sim.is_networked and net_session != null:
			if net_session.desync_detected:
				_net_lbl.text = "DESYNC! T%d" % sim.lockstep_turn
				_net_lbl.add_theme_color_override("font_color", Color("#ff4d5e"))
			else:
				var p_txt := ("%dms" % net_session.ping_ms) if not net_session.is_host else "HOST"
				_net_lbl.text = "ONLINE • T%d • %s • Sync OK" % [sim.lockstep_turn, p_txt]
				_net_lbl.add_theme_color_override("font_color", Color("#4ade80"))
	if cam_ctrl != null:
		_lock_btn.text = "Mouse Confined [L]" if cam_ctrl.mouse_confined else "Free Mouse [L]"

	if _replay_bar != null:
		_replay_bar.visible = sim.is_replay and not _modal_layer.visible

	# 10-Second Starting-Unit Picker (hidden during replay)
	_prep_panel.visible = not sim.battle_started and not _modal_layer.visible and not sim.is_replay
	if _prep_panel.visible:
		_prep_timer_lbl.text = "%ds" % int(ceil(sim.prep_remaining))
		var chosen_spec := RaceRegistry.get_unit_spec(human.race_id, human.active_line)
		_prep_title.text = ("STARTING UNIT: %s" % str(chosen_spec["name"]).to_upper()) if human.has_chosen_start else "CHOOSE YOUR STARTING UNIT"
		for lid_raw in _prep_btns.keys():
			var lid: String = str(lid_raw)
			var b: Button = _prep_btns[lid]
			var picked: bool = human.has_chosen_start and human.active_line == lid
			b.add_theme_stylebox_override("normal", _make_btn_style(picked))

	# Leaderboard (hash-gated so buttons never flicker!)
	var sorted := sim.players.duplicate()
	sorted.sort_custom(func(a, b):
		if a.alive != b.alive:
			return a.alive
		return a.kills > b.kills
	)
	var lb_hash := ""
	for p in sorted:
		lb_hash += "%d:%d:%d:%d|" % [p.id, 1 if p.alive else 0, p.tier, p.kills]
	if lb_hash != _last_lb_hash:
		_last_lb_hash = lb_hash
		_rebuild_leaderboard(sorted, human)

	# Resources & Tier bar
	_essence_lbl.text = "◈ %d ESSENCE" % int(floor(human.essence))
	_kills_lbl.text = "☠ %d KILLS" % human.kills
	var cur_t: Dictionary = FactionData.TIER_LADDER[human.tier - 1]
	var next_t: Dictionary = FactionData.TIER_LADDER[human.tier] if human.tier < FactionData.TIER_LADDER.size() else {}
	if next_t.is_empty():
		_tier_lbl.text = "Tier %d: %s (MAX)" % [human.tier, cur_t["title"]]
		_tier_bar.value = 100.0
	else:
		_tier_lbl.text = "Tier %d: %s (%d/%d)" % [human.tier, cur_t["title"], human.kills, int(next_t["kills"])]
		var span := float(int(next_t["kills"]) - int(cur_t["kills"]))
		_tier_bar.value = clampf((float(human.kills - int(cur_t["kills"])) / maxf(1.0, span)) * 100.0, 0.0, 100.0)

	# Spawn line buttons
	for lid_raw in _spawn_btns.keys():
		var lid: String = str(lid_raw)
		var b: Button = _spawn_btns[lid]
		var active: bool = (human.has_chosen_start or sim.battle_started) and human.active_line == lid
		b.add_theme_stylebox_override("normal", _make_btn_style(active))

	# Selection & Hero Golem status
	var hero := sim.get_unit(human.hero_id)
	var asc_cnt := human.hero_build.drafted_cards.size()
	if hero != null and hero.alive:
		_hero_lbl.text = "★ HERO GOLEM  •  %d/%d HP  •  %d Ascensions" % [int(hero.hp), int(hero.max_hp), asc_cnt]
		_hero_lbl.add_theme_color_override("font_color", Color("#facc15"))
	elif human.hero_respawn_timer > 0.0:
		_hero_lbl.text = "★ HERO RESPAWNING: %ds  •  %d Ascensions Kept" % [int(ceil(human.hero_respawn_timer)), asc_cnt]
		_hero_lbl.add_theme_color_override("font_color", Color("#f87171"))
	else:
		_hero_lbl.text = "★ HERO GOLEM OFFLINE"
		_hero_lbl.add_theme_color_override("font_color", Color("#94a3b8"))

	if cam_ctrl.selected_ids.is_empty():
		_sel_lbl.text = "Army: %d / %d" % [human.unit_count, GolemSim.MAX_UNITS_PER_PLAYER]
	else:
		_sel_lbl.text = "Selected: %d units" % cam_ctrl.selected_ids.size()

	# Synchronized 4-Card Roguelike Ascension Draft Overlay
	_sync_draft_overlay(human)

	# Base Upgrade buttons (disabled cleanly when Essence < cost — everyone starts at 0!)
	for u_spec in FactionData.UPGRADES:
		var uid: String = u_spec["id"]
		var btn: Button = _upg_btns[uid]
		var lvl: int = human.upgrades[uid]
		var max_l: int = u_spec["max_lvl"]
		var cost := FactionData.get_upgrade_cost(uid, lvl)
		var can_buy := human.alive and lvl < max_l and human.essence >= float(cost)
		btn.disabled = not can_buy
		var cost_txt := "MAX" if lvl >= max_l else "◈ %d" % cost
		btn.text = "%s\nLv %d/%d  •  %s" % [u_spec["name"], lvl, max_l, cost_txt]

	if sim.match_ended and not _victory_shown:
		_victory_shown = true
		show_victory_modal()

func _rebuild_leaderboard(sorted: Array, human: GolemSim.PlayerData) -> void:
	for c in _lb_rows_box.get_children():
		c.queue_free()
	for p in sorted:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var swatch := ColorRect.new()
		swatch.color = p.color
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)

		var nm := Label.new()
		nm.text = p.name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 12)
		nm.add_theme_color_override("font_color", Color("#7dd3fc") if p.is_human else (Color("#e2e8f0") if p.alive else Color("#64748b")))
		row.add_child(nm)

		var tl := Label.new()
		tl.text = "T%d" % p.tier
		tl.add_theme_font_size_override("font_size", 11)
		tl.add_theme_color_override("font_color", Color("#facc15"))
		row.add_child(tl)

		var kl := Label.new()
		kl.text = "%d" % p.kills
		kl.custom_minimum_size = Vector2(30, 0)
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		kl.add_theme_font_size_override("font_size", 12)
		row.add_child(kl)

		if p.team != human.team and p.alive:
			var atk := Button.new()
			atk.text = "⚔"
			atk.tooltip_text = "Mass Attack %s" % p.name
			atk.custom_minimum_size = Vector2(26, 20)
			var pid: int = p.id
			atk.pressed.connect(func():
				cam_ctrl.mass_attack(sim.map.bases[pid]["core_pos"])
			)
			row.add_child(atk)
		else:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(26, 0)
			row.add_child(sp)

		_lb_rows_box.add_child(row)

func show_launch_modal() -> void:
	_victory_shown = false
	_clear_modal()
	_modal_layer.visible = true
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)
	if profile == null:
		profile = PlayerProfile.new()

	var card := _make_panel(Vector2(940, 600))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	# Header bar with Title + Nav Tabs + Wallet/MMR badge
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "GOLEMS REVIVAL"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#7dd3fc"))
	head.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)

	for tab_spec in [
		{"id": "play", "label": "PLAY ARENA"},
		{"id": "lobby", "label": "MULTIPLAYER LOBBY"},
		{"id": "ladder", "label": "RANKED LADDER"},
		{"id": "codex", "label": "CODEX (%d/100)" % profile.unlocked_races.size()},
		{"id": "armory", "label": "ARMORY"},
	]:
		var tid: String = tab_spec["id"]
		var tb := Button.new()
		tb.text = tab_spec["label"]
		tb.custom_minimum_size = Vector2(0, 34)
		tb.add_theme_font_size_override("font_size", 12)
		tb.add_theme_stylebox_override("normal", _make_btn_style(_menu_tab == tid))
		tb.pressed.connect(func():
			_menu_tab = tid
			if sound != null:
				sound.play_ui_click()
			show_launch_modal()
		)
		head.add_child(tb)

	var wallet := Label.new()
	wallet.text = "◈ %d VP • %d MMR" % [profile.valor_points, profile.mmr]
	wallet.add_theme_font_size_override("font_size", 12)
	wallet.add_theme_color_override("font_color", Color("#facc15"))
	head.add_child(wallet)
	v.add_child(head)

	var sep := HSeparator.new()
	v.add_child(sep)

	if _menu_tab == "play":
		_build_menu_play_tab(v)
	elif _menu_tab == "lobby":
		_build_menu_lobby_tab(v)
	elif _menu_tab == "ladder":
		_build_menu_ladder_tab(v)
	elif _menu_tab == "codex":
		_build_menu_codex_tab(v)
	else:
		_build_menu_armory_tab(v)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(card)
	_modal_layer.add_child(center)

func _build_menu_play_tab(v: VBoxContainer) -> void:
	# 1. Queue Type Row (Casual / Competitive Ranked / Custom Lobby)
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)
	for q_spec in [
		{"id": "casual", "name": "CASUAL MATCH", "sub": "Relaxed 8P auto-fill arena"},
		{"id": "ranked", "name": "COMPETITIVE RANKED", "sub": "MMR Ladder • %d MMR (%s)" % [profile.mmr, profile.get_rank_title()]},
		{"id": "custom", "name": "CUSTOM LOBBY", "sub": "Private Friends/AI or Public Fill"},
	]:
		var qid: String = q_spec["id"]
		var qb := Button.new()
		qb.text = "%s\n%s" % [q_spec["name"], q_spec["sub"]]
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 52)
		qb.add_theme_stylebox_override("normal", _make_btn_style(_lobby_queue == qid))
		qb.pressed.connect(func():
			_lobby_queue = qid
			if sound != null:
				sound.play_ui_click()
			show_launch_modal()
		)
		q_row.add_child(qb)
	v.add_child(q_row)

	# 2. Live 3D Homeworld Map Picker + Unlocked Race Picker
	var pick_row := HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 12)
	v.add_child(pick_row)

	var map_box := VBoxContainer.new()
	map_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_box.add_theme_constant_override("separation", 6)
	var ml := Label.new()
	ml.text = "HOMEWORLD ARENA MAP (Live 3D Preview)"
	ml.add_theme_font_size_override("font_size", 11)
	ml.add_theme_color_override("font_color", Color("#94a3b8"))
	map_box.add_child(ml)
	for m_spec in RaceRegistry.HOMEWORLD_MAPS:
		var mid: String = str(m_spec["id"])
		var mb := Button.new()
		mb.text = "%s — %s" % [str(m_spec["planet"]), str(m_spec["name"])]
		mb.tooltip_text = str(m_spec["theme"])
		mb.custom_minimum_size = Vector2(0, 36)
		mb.add_theme_stylebox_override("normal", _make_btn_style(profile.selected_map == mid))
		mb.pressed.connect(func():
			profile.selected_map = mid
			profile.save_profile()
			if sound != null:
				sound.play_ui_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			show_launch_modal()
		)
		map_box.add_child(mb)
	pick_row.add_child(map_box)

	var race_box := VBoxContainer.new()
	race_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	race_box.add_theme_constant_override("separation", 6)
	var rl := Label.new()
	rl.text = "YOUR CHOSEN RACE (Unlocked: %d)" % profile.unlocked_races.size()
	rl.add_theme_font_size_override("font_size", 11)
	rl.add_theme_color_override("font_color", Color("#94a3b8"))
	race_box.add_child(rl)

	var race_opt := OptionButton.new()
	var sel_race_idx := 0
	var idx_i := 0
	for rid in profile.unlocked_races:
		var rs := RaceRegistry.get_race(rid)
		race_opt.add_item("%s — %s" % [str(rs["name"]), str(rs["archetype"])], idx_i)
		if rid == profile.selected_race:
			sel_race_idx = idx_i
		idx_i += 1
	race_opt.selected = sel_race_idx
	race_opt.custom_minimum_size = Vector2(0, 36)
	race_opt.item_selected.connect(func(i: int):
		if i >= 0 and i < profile.unlocked_races.size():
			profile.selected_race = profile.unlocked_races[i]
			profile.save_profile()
			if sound != null:
				sound.play_ui_click()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			show_launch_modal()
	)
	race_box.add_child(race_opt)

	var cur_r := RaceRegistry.get_race(profile.selected_race)
	var trait_lbl := Label.new()
	trait_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trait_lbl.text = "Trait — %s: %s" % [str(cur_r["trait_name"]), str(cur_r["trait_desc"])]
	trait_lbl.add_theme_font_size_override("font_size", 12)
	trait_lbl.add_theme_color_override("font_color", Color("#fde047"))
	race_box.add_child(trait_lbl)

	var roster_txt := ""
	for u_s in cur_r["units"]:
		roster_txt += "[%s] %s  •  " % [str(u_s["hotkey"]), str(u_s["name"])]
	var roster_lbl := Label.new()
	roster_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roster_lbl.text = roster_txt.trim_suffix("  •  ")
	roster_lbl.add_theme_font_size_override("font_size", 11)
	roster_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	race_box.add_child(roster_lbl)
	pick_row.add_child(race_box)

	# 3. Match Configuration Row
	var cfg_row := HBoxContainer.new()
	cfg_row.add_theme_constant_override("separation", 10)
	v.add_child(cfg_row)

	var mode_opt := OptionButton.new()
	mode_opt.add_item("8-Player FFA", 0)
	mode_opt.add_item("2v2v2v2 Teams", 1)
	mode_opt.add_item("4v4 War", 2)
	mode_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_labeled("Match Format", mode_opt))

	var diff_opt := OptionButton.new()
	diff_opt.add_item("Relaxed", 0)
	diff_opt.add_item("Standard", 1)
	diff_opt.add_item("Brutal", 2)
	diff_opt.selected = 1
	diff_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_labeled("AI Difficulty", diff_opt))

	var pace_opt := OptionButton.new()
	pace_opt.add_item("Standard (2:30)", 0)
	pace_opt.add_item("Fast Test (0:35)", 1)
	pace_opt.selected = 0
	pace_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_labeled("Draft Pace", pace_opt))

	var sd_opt := OptionButton.new()
	sd_opt.add_item("15 Minutes", 900)
	sd_opt.add_item("20 Minutes", 1200)
	sd_opt.add_item("30 Minutes (Default)", 1800)
	sd_opt.add_item("45 Minutes", 2700)
	sd_opt.add_item("Off", 0)
	sd_opt.selected = 2
	sd_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_labeled("Sudden Death", sd_opt))

	if _lobby_queue == "custom":
		var cust_row := HBoxContainer.new()
		cust_row.add_theme_constant_override("separation", 8)
		var priv_btn := Button.new()
		priv_btn.text = "Lobby: PRIVATE (Friends + AI)" if _lobby_private else "Lobby: PUBLIC (Open + AI Fill)"
		priv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		priv_btn.pressed.connect(func():
			_lobby_private = not _lobby_private
			show_launch_modal()
		)
		var open_lobby_btn := Button.new()
		open_lobby_btn.text = "OPEN 8-SLOT MULTIPLAYER LOBBY"
		open_lobby_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_lobby_btn.add_theme_stylebox_override("normal", _make_btn_style(true))
		open_lobby_btn.pressed.connect(func():
			_menu_tab = "lobby"
			if net_session != null and not net_session.in_lobby:
				net_session.host_lobby(int(_join_port_txt), _lobby_private, profile, "custom")
			show_launch_modal()
		)
		cust_row.add_child(priv_btn)
		cust_row.add_child(open_lobby_btn)
		v.add_child(cust_row)

	var help := Label.new()
	help.text = (
		"Controls: Edge-Scroll / Arrows / Mid-Drag: Pan  •  L-Drag: Select  •  R-Click: Move/Attack  •  A: Attack-Move\n"
		+ "F1: Hero Golem  •  F2/F3: Army/Center  •  Z/X/C/V: 4 RPS Unit Lines  •  1-4 / R: Synchronized Hero Draft!"
	)
	help.add_theme_font_size_override("font_size", 11)
	help.add_theme_color_override("font_color", Color("#94a3b8"))
	v.add_child(help)

	var start_btn := Button.new()
	var q_txt := "PLAY RANKED MATCH" if _lobby_queue == "ranked" else ("LAUNCH CUSTOM LOBBY" if _lobby_queue == "custom" else "ENTER ARENA (10s PREP)")
	start_btn.text = "%s  •  %s ON %s" % [q_txt, str(cur_r["short"]).to_upper(), str(RaceRegistry.get_map(profile.selected_map)["planet"]).to_upper()]
	start_btn.custom_minimum_size = Vector2(0, 44)
	start_btn.add_theme_font_size_override("font_size", 15)
	start_btn.add_theme_stylebox_override("normal", _make_btn_style(true))
	start_btn.pressed.connect(func():
		var modes := ["ffa", "2v2v2v2", "4v4"]
		var diffs := ["relaxed", "standard", "brutal"]
		var sched: Array = [35.0, 90.0, 165.0, 260.0, 380.0, 520.0] if pace_opt.selected == 1 else AscensionCards.DRAFT_TIMES
		var cfg := {
			"seed": int(Time.get_unix_time_from_system()) ^ randi(),
			"mode": modes[mode_opt.selected],
			"match_queue": _lobby_queue,
			"map_id": profile.selected_map,
			"human_race": profile.selected_race,
			"human_hero_skin": profile.selected_hero_skin,
			"difficulty": diffs[diff_opt.selected],
			"sudden_death_seconds": float(sd_opt.get_selected_id()),
			"prep_seconds": 10.0,
			"draft_schedule": sched,
		}
		_modal_layer.visible = false
		if cam_ctrl != null:
			cam_ctrl.set_modal_open(false)
		start_match_requested.emit(cfg)
	)
	v.add_child(start_btn)

func _build_menu_codex_tab(v: VBoxContainer) -> void:
	# Filter bar built to scale cleanly to 100 Races!
	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 8)
	for flt in [["all", "All Races (%d)" % RaceRegistry.RACES.size()], ["unlocked", "Unlocked (%d)" % profile.unlocked_races.size()], ["locked", "Locked"]]:
		var fid: String = flt[0]
		var fb := Button.new()
		fb.text = flt[1]
		fb.add_theme_stylebox_override("normal", _make_btn_style(_codex_filter == fid))
		fb.pressed.connect(func():
			_codex_filter = fid
			show_launch_modal()
		)
		f_row.add_child(fb)
	var note := Label.new()
	note.text = "Earn Valor Points (VP) in matches to unlock new Races, Lore & Homeworlds!"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color("#94a3b8"))
	f_row.add_child(note)
	v.add_child(f_row)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)

	# Left Race Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	for r_spec in RaceRegistry.RACES:
		var rid: String = str(r_spec["id"])
		var unlocked := profile.is_race_unlocked(rid)
		if _codex_filter == "unlocked" and not unlocked:
			continue
		if _codex_filter == "locked" and unlocked:
			continue
		var rb := Button.new()
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.custom_minimum_size = Vector2(180, 68)
		var tag := "UNLOCKED" if unlocked else "LOCKED • %d VP" % int(r_spec["cost_vp"])
		rb.text = "%s\n%s  •  %s" % [str(r_spec["name"]), str(r_spec["archetype"]), tag]
		rb.add_theme_font_size_override("font_size", 11)
		rb.add_theme_stylebox_override("normal", _make_btn_style(_codex_selected_race == rid))
		rb.pressed.connect(func():
			_codex_selected_race = rid
			if sound != null:
				sound.play_ui_click()
			show_launch_modal()
		)
		grid.add_child(rb)
	body.add_child(grid)

	# Right Lore & Dossier Panel
	var det_panel := _make_panel(Vector2(410, 0))
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	det_panel.add_child(dv)

	var sel_r := RaceRegistry.get_race(_codex_selected_race)
	var is_un := profile.is_race_unlocked(_codex_selected_race)

	var rt := Label.new()
	rt.text = str(sel_r["name"]).to_upper()
	rt.add_theme_font_size_override("font_size", 18)
	rt.add_theme_color_override("font_color", sel_r["accent_color"])
	dv.add_child(rt)

	var hw := Label.new()
	hw.text = "Homeworld: %s  •  %s" % [str(sel_r["homeworld"]), str(sel_r["archetype"])]
	hw.add_theme_font_size_override("font_size", 12)
	hw.add_theme_color_override("font_color", Color("#94a3b8"))
	dv.add_child(hw)

	var lore := Label.new()
	lore.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore.text = str(sel_r["lore"])
	lore.add_theme_font_size_override("font_size", 12)
	lore.add_theme_color_override("font_color", Color("#e2e8f0"))
	dv.add_child(lore)

	var tr := Label.new()
	tr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr.text = "Racial Trait — %s:\n%s" % [str(sel_r["trait_name"]), str(sel_r["trait_desc"])]
	tr.add_theme_font_size_override("font_size", 12)
	tr.add_theme_color_override("font_color", Color("#facc15"))
	dv.add_child(tr)

	var ul := Label.new()
	var utxt := "4-Unit Rock-Paper-Scissors Roster:\n"
	for us in sel_r["units"]:
		utxt += "• [%s] %s (%s) — %s\n" % [str(us["hotkey"]), str(us["name"]), str(us["role"]).capitalize(), str(us["hint"])]
	ul.text = utxt.strip_edges()
	ul.add_theme_font_size_override("font_size", 11)
	ul.add_theme_color_override("font_color", Color("#cbd5e1"))
	dv.add_child(ul)

	var act_btn := Button.new()
	act_btn.custom_minimum_size = Vector2(0, 38)
	if is_un:
		var is_cur := profile.selected_race == _codex_selected_race
		act_btn.text = "ACTIVE RACE" if is_cur else "SELECT AS ACTIVE RACE"
		act_btn.disabled = is_cur
		act_btn.add_theme_stylebox_override("normal", _make_btn_style(not is_cur))
		act_btn.pressed.connect(func():
			profile.selected_race = _codex_selected_race
			profile.selected_map = str(sel_r["map_id"])
			profile.save_profile()
			preview_map_requested.emit(profile.selected_map, profile.selected_race)
			show_launch_modal()
		)
	else:
		var cost := int(sel_r["cost_vp"])
		act_btn.text = "UNLOCK RACE (%d VP)" % cost
		act_btn.disabled = profile.valor_points < cost
		act_btn.add_theme_stylebox_override("normal", _make_btn_style(profile.valor_points >= cost))
		act_btn.pressed.connect(func():
			if profile.unlock_race(_codex_selected_race):
				if sound != null:
					sound.play_ui_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				show_launch_modal()
		)
	dv.add_child(act_btn)
	body.add_child(det_panel)

func _build_menu_lobby_tab(v: VBoxContainer) -> void:
	var steam_str := steam_platform.get_status_label() if steam_platform != null else "ENet Direct / LAN Ready"
	var top_lbl := Label.new()
	top_lbl.text = "ONLINE LOCKSTEP MULTIPLAYER (8 Slots • %s)" % steam_str
	top_lbl.add_theme_font_size_override("font_size", 12)
	top_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	v.add_child(top_lbl)

	# Connection / Host / Join Bar
	var conn_row := HBoxContainer.new()
	conn_row.add_theme_constant_override("separation", 6)

	var name_ed := LineEdit.new()
	name_ed.text = profile.commander_name
	name_ed.placeholder_text = "Commander Name"
	name_ed.custom_minimum_size = Vector2(140, 0)
	name_ed.text_submitted.connect(func(nt: String):
		profile.commander_name = nt.strip_edges() if nt.strip_edges() != "" else "Commander"
		profile.save_profile(steam_platform)
	)
	name_ed.text_changed.connect(func(nt: String):
		if nt.strip_edges() != "":
			profile.commander_name = nt.strip_edges()
	)
	conn_row.add_child(_labeled("Commander", name_ed))

	var ip_ed := LineEdit.new()
	ip_ed.text = _join_ip_txt
	ip_ed.custom_minimum_size = Vector2(130, 0)
	ip_ed.text_changed.connect(func(t: String): _join_ip_txt = t)
	conn_row.add_child(_labeled("Host IP", ip_ed))

	var port_ed := LineEdit.new()
	port_ed.text = _join_port_txt
	port_ed.custom_minimum_size = Vector2(76, 0)
	port_ed.text_changed.connect(func(t: String): _join_port_txt = t)
	conn_row.add_child(_labeled("Port", port_ed))

	if net_session == null or not net_session.in_lobby:
		var h_priv := Button.new()
		h_priv.text = "Host Private"
		h_priv.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.host_lobby(int(_join_port_txt), true, profile, "custom")
			if steam_platform != null and steam_platform.is_available():
				steam_platform.create_steam_lobby(true, 8)
			show_launch_modal()
		)
		var h_pub := Button.new()
		h_pub.text = "Host Public"
		h_pub.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.host_lobby(int(_join_port_txt), false, profile, "custom")
			if steam_platform != null and steam_platform.is_available():
				steam_platform.create_steam_lobby(false, 8)
			show_launch_modal()
		)
		var j_btn := Button.new()
		j_btn.text = "Join IP"
		j_btn.add_theme_stylebox_override("normal", _make_btn_style(true))
		j_btn.pressed.connect(func():
			profile.save_profile(steam_platform)
			net_session.join_lobby(_join_ip_txt.strip_edges(), int(_join_port_txt), profile)
			show_launch_modal()
		)
		conn_row.add_child(h_priv)
		conn_row.add_child(h_pub)
		conn_row.add_child(j_btn)
	else:
		var inv_btn := Button.new()
		inv_btn.text = "Invite Steam Friends"
		inv_btn.pressed.connect(func():
			if steam_platform != null and steam_platform.open_friend_invite_overlay():
				show_banner("STEAM OVERLAY", "Opened Steam Friends invite dialog")
			else:
				DisplayServer.clipboard_set("%s:%s" % [_join_ip_txt, _join_port_txt])
				show_banner("INVITE COPIED", "Share %s:%s (Install GodotSteam for Steam overlay invites)" % [_join_ip_txt, _join_port_txt])
		)
		var leave_btn := Button.new()
		leave_btn.text = "Leave Lobby"
		leave_btn.pressed.connect(func():
			net_session.leave_session()
			show_launch_modal()
		)
		conn_row.add_child(inv_btn)
		conn_row.add_child(leave_btn)
	v.add_child(conn_row)

	if net_session != null and net_session.in_lobby:
		# Settings Row (Host edits live; Clients view live)
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 8)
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
		var m_lbls := ["8P FFA", "2v2v2v2 Teams", "4v4 War"]
		for ki in range(3):
			mode_opt.add_item(m_lbls[ki], ki)
		mode_opt.selected = maxi(0, m_ids.find(str(lset.get("mode", "ffa"))))
		mode_opt.disabled = not net_session.is_host
		mode_opt.item_selected.connect(func(idx: int):
			net_session.host_update_settings({"mode": m_ids[idx]})
		)
		srow.add_child(_labeled("Format", mode_opt))

		var my_race_opt := OptionButton.new()
		var sr_i := 0
		for ri in range(profile.unlocked_races.size()):
			var rid := profile.unlocked_races[ri]
			var rs := RaceRegistry.get_race(rid)
			my_race_opt.add_item(str(rs["name"]), ri)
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
		srow.add_child(_labeled("Your Race", my_race_opt))

		var pace_opt := OptionButton.new()
		pace_opt.add_item("Draft 2:30", 0)
		pace_opt.add_item("Fast 0:35", 1)
		pace_opt.selected = int(lset.get("draft_pace", 0))
		pace_opt.disabled = not net_session.is_host
		pace_opt.item_selected.connect(func(idx: int):
			net_session.host_update_settings({"draft_pace": idx})
		)
		srow.add_child(_labeled("Draft Pace", pace_opt))
		v.add_child(srow)

		# 8-Slot Roster Grid
		var roster := GridContainer.new()
		roster.columns = 2
		roster.size_flags_vertical = Control.SIZE_EXPAND_FILL
		roster.add_theme_constant_override("h_separation", 8)
		roster.add_theme_constant_override("v_separation", 4)
		for si in range(net_session.slots.size()):
			var sl: Dictionary = net_session.slots[si]
			var st := str(sl["state"])
			var sp_panel := _make_panel()
			var sh := HBoxContainer.new()
			sh.add_theme_constant_override("separation", 6)
			var col_rect := ColorRect.new()
			col_rect.color = FactionData.PLAYER_COLORS[si]["color"]
			col_rect.custom_minimum_size = Vector2(10, 22)
			sh.add_child(col_rect)

			var race_short := str(RaceRegistry.get_race(str(sl["race_id"]))["short"])
			var status_txt := "HOST" if si == 0 else ("READY" if bool(sl["ready"]) else st.to_upper())
			var lbl := Label.new()
			lbl.text = "#%d %s • %s (%d MMR) [%s]" % [si + 1, str(sl["name"]), race_short, int(sl["mmr"]), status_txt]
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 11)
			sh.add_child(lbl)

			if net_session.is_host and si > 0 and st != "human":
				var cyc := Button.new()
				cyc.text = "AI" if st == "ai" else ("Closed" if st == "closed" else "Open")
				var target_idx := si
				var cur_st := st
				cyc.pressed.connect(func():
					var nxt_st := "ai" if cur_st == "open" else ("closed" if cur_st == "ai" else "open")
					net_session.host_set_slot_mode(target_idx, nxt_st)
				)
				sh.add_child(cyc)
			sp_panel.add_child(sh)
			roster.add_child(sp_panel)
		v.add_child(roster)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(0, 42)
		act_btn.add_theme_stylebox_override("normal", _make_btn_style(true))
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
		var guide := Label.new()
		guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
		guide.text = (
			"\nHOW TO PLAY ONLINE MULTIPLAYER:\n"
			+ "• Click 'Host Private' or 'Host Public' to open an 8-slot lockstep lobby on UDP Port %d.\n"
			+ "• Share your IP (or use Steam Friends invite once GodotSteam is dropped into addons/godotsteam/).\n"
			+ "• Friends enter Host IP & click 'Join IP' to claim any open slot and pick their Race & Hero Skin.\n"
			+ "• Run play-multiplayer-test.bat to test two local windows connecting over localhost (127.0.0.1)!"
		) % NetSession.DEFAULT_PORT
		guide.add_theme_font_size_override("font_size", 12)
		guide.add_theme_color_override("font_color", Color("#cbd5e1"))
		v.add_child(guide)

func _build_menu_ladder_tab(v: VBoxContainer) -> void:
	var rank_name := profile.get_rank_title()
	var rank_col := profile.get_rank_color()
	var banner := _make_panel()
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	var b_left := Label.new()
	b_left.text = "SEASON %d  •  %s  •  %s (%d MMR)" % [profile.season_id, profile.commander_name, rank_name.to_upper(), profile.mmr]
	b_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left.add_theme_font_size_override("font_size", 16)
	b_left.add_theme_color_override("font_color", rank_col)
	var b_right := Label.new()
	b_right.text = "Peak: %d MMR  •  Record: %dW-%dL  •  Ranked Games: %d" % [profile.peak_mmr, profile.wins, profile.losses, profile.ranked_games_played]
	b_right.add_theme_font_size_override("font_size", 12)
	b_right.add_theme_color_override("font_color", Color("#cbd5e1"))
	bh.add_child(b_left)
	bh.add_child(b_right)
	banner.add_child(bh)
	v.add_child(banner)

	# 8-Division Strip
	var div_lbl := Label.new()
	div_lbl.text = "Divisions: Bronze <900 • Silver 900+ • Gold 1050+ • Platinum 1200+ • Diamond 1400+ • Master 1600+ • Archon 1800+ • Primordial Apex 2000+"
	div_lbl.add_theme_font_size_override("font_size", 11)
	div_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	v.add_child(div_lbl)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)

	# Left: Global Season 1 Top Ladder
	var lad_panel := _make_panel()
	lad_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	var lhdr := Label.new()
	var cstatus := leaderboard.cloud_status if leaderboard != null else "Local Ladder"
	lhdr.text = "SEASON 1 RANKED LEADERBOARD (%s)" % cstatus
	lhdr.add_theme_font_size_override("font_size", 11)
	lhdr.add_theme_color_override("font_color", Color("#38bdf8"))
	lv.add_child(lhdr)

	var entries := leaderboard.get_ladder_entries(profile) if leaderboard != null else []
	for i in range(mini(12, entries.size())):
		var e: Dictionary = entries[i]
		var is_me := bool(e.get("is_self", false))
		var row_l := Label.new()
		var rshort := str(RaceRegistry.get_race(str(e["race_id"]))["short"])
		var m_val := int(e["mmr"])
		row_l.text = "#%02d  %-16s  %4d MMR (%s)  •  %s  •  %dW" % [
			int(e["rank"]), str(e["name"]), m_val, profile.get_rank_title(m_val), rshort, int(e["wins"])
		]
		row_l.add_theme_font_size_override("font_size", 11)
		row_l.add_theme_color_override("font_color", Color("#facc15") if is_me else Color("#e2e8f0"))
		lv.add_child(row_l)
	lad_panel.add_child(lv)
	cols.add_child(lad_panel)

	# Right: Recent Match History
	var hist_panel := _make_panel(Vector2(340, 0))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	var hhdr := Label.new()
	hhdr.text = "RECENT MATCH HISTORY"
	hhdr.add_theme_font_size_override("font_size", 11)
	hhdr.add_theme_color_override("font_color", Color("#38bdf8"))
	hv.add_child(hhdr)

	if profile.match_history.is_empty():
		var empty_l := Label.new()
		empty_l.text = "No matches completed yet.\nPlay Casual or Competitive Ranked to record placement & MMR!"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", Color("#94a3b8"))
		hv.add_child(empty_l)
	else:
		for i in range(mini(10, profile.match_history.size())):
			var mh: Dictionary = profile.match_history[i]
			var q := str(mh.get("queue", "casual")).to_upper()
			var md := int(mh.get("mmr_delta", 0))
			var md_txt := (" (%+d MMR)" % md) if q == "RANKED" else ""
			var ml := Label.new()
			ml.text = "#%d/%d %s • %s • %d Kills%s" % [
				int(mh.get("placement", 1)), int(mh.get("total_players", 8)), q,
				str(mh.get("race_id", "aetherian")).capitalize(), int(mh.get("kills", 0)), md_txt
			]
			ml.add_theme_font_size_override("font_size", 11)
			ml.add_theme_color_override("font_color", Color("#4ade80") if int(mh.get("placement", 8)) == 1 else Color("#cbd5e1"))
			hv.add_child(ml)
	hist_panel.add_child(hv)
	cols.add_child(hist_panel)

func _build_menu_armory_tab(v: VBoxContainer) -> void:
	var stats := Label.new()
	stats.text = (
		"COMMANDER PROFILE: %s (%d MMR)  •  Record: %dW - %dL  •  Kills: %d  •  Wallet: ◈ %d VP"
		% [profile.get_rank_title(), profile.mmr, profile.wins, profile.losses, profile.total_kills, profile.valor_points]
	)
	stats.add_theme_font_size_override("font_size", 13)
	stats.add_theme_color_override("font_color", Color("#e0f2fe"))
	v.add_child(stats)

	var sh_lbl := Label.new()
	sh_lbl.text = "PRIMORDIAL HERO GOLEM SKINS (Zero Pay-to-Win • Unlockable with Valor Points)"
	sh_lbl.add_theme_font_size_override("font_size", 11)
	sh_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	v.add_child(sh_lbl)

	var skin_grid := GridContainer.new()
	skin_grid.columns = 2
	skin_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skin_grid.add_theme_constant_override("h_separation", 8)
	skin_grid.add_theme_constant_override("v_separation", 8)
	for sk in RaceRegistry.HERO_SKINS:
		var sid: String = str(sk["id"])
		var unlocked := profile.is_skin_unlocked(sid)
		var equipped := profile.selected_hero_skin == sid
		var cost := int(sk["cost_vp"])
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 72)
		var status := "EQUIPPED" if equipped else ("EQUIP" if unlocked else "UNLOCK • %d VP" % cost)
		sb.text = "%s [%s]\n%s" % [str(sk["name"]), status, str(sk["desc"])]
		sb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sb.add_theme_font_size_override("font_size", 11)
		sb.disabled = (not unlocked and profile.valor_points < cost) or equipped
		sb.add_theme_stylebox_override("normal", _make_btn_style(equipped))
		sb.pressed.connect(func():
			if profile.unlock_skin(sid):
				if sound != null:
					sound.play_ui_click()
				preview_map_requested.emit(profile.selected_map, profile.selected_race)
				show_launch_modal()
		)
		skin_grid.add_child(sb)
	v.add_child(skin_grid)

	var tools_h := HBoxContainer.new()
	tools_h.add_theme_constant_override("separation", 8)

	var clip_cnt := sound.get_loaded_clip_count() if sound != null else 0
	var test_ann := Button.new()
	test_ann.text = "TEST ANNOUNCER VOICE (%d/21 clips)" % clip_cnt
	test_ann.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_ann.custom_minimum_size = Vector2(0, 38)
	test_ann.pressed.connect(func():
		if sound != null:
			sound.play_test_announcer()
	)
	tools_h.add_child(test_ann)

	var replay_btn := Button.new()
	var has_rep := ReplayManager.has_last_replay()
	replay_btn.text = "WATCH LAST MATCH REPLAY" if has_rep else "NO SAVED REPLAY YET"
	replay_btn.disabled = not has_rep
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_btn.custom_minimum_size = Vector2(0, 38)
	replay_btn.pressed.connect(func():
		_modal_layer.visible = false
		if cam_ctrl != null:
			cam_ctrl.set_modal_open(false)
		watch_replay_requested.emit(false)
	)
	tools_h.add_child(replay_btn)

	var back := Button.new()
	back.text = "BACK TO PLAY ARENA"
	back.custom_minimum_size = Vector2(180, 38)
	back.add_theme_stylebox_override("normal", _make_btn_style(true))
	back.pressed.connect(func():
		_menu_tab = "play"
		show_launch_modal()
	)
	tools_h.add_child(back)
	v.add_child(tools_h)

func show_victory_modal() -> void:
	_clear_modal()
	_modal_layer.visible = true
	if cam_ctrl != null:
		cam_ctrl.set_modal_open(true)

	var human := sim.players[sim.human_slot]
	var won := human.team == sim.winner_team
	var reward := {"vp_earned": 0, "mmr_delta": 0, "placement": 1}
	if profile != null and not sim.is_replay:
		var placement := sim.get_player_placement(sim.human_slot)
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

	var card := _make_panel(Vector2(660, 0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title := Label.new()
	title.text = ("REPLAY COMPLETE" if sim.is_replay else ("VICTORY! (#1)" if won else "DEFEAT (Placed #%d)" % int(reward["placement"])))
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#7dd3fc") if sim.is_replay else (Color("#facc15") if won else Color("#ff4d5e")))
	v.add_child(title)

	if not sim.is_replay:
		var rew_lbl := Label.new()
		var mmr_str := ("  •  MMR: %+d (Now %d • %s)" % [int(reward["mmr_delta"]), profile.mmr, profile.get_rank_title()]) if sim.match_queue == "ranked" else ""
		rew_lbl.text = "Earned: +◈ %d Valor Points (Total: %d VP)%s" % [int(reward["vp_earned"]), profile.valor_points, mmr_str]
		rew_lbl.add_theme_font_size_override("font_size", 14)
		rew_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
		v.add_child(rew_lbl)

	# Post-Match Multi-Column Breakdown Table
	var tbl := GridContainer.new()
	tbl.columns = 6
	tbl.add_theme_constant_override("h_separation", 14)
	tbl.add_theme_constant_override("v_separation", 4)
	for hdr in ["Commander", "Tier", "Kills", "Hero Kills", "Damage", "Cards"]:
		var hl := Label.new()
		hl.text = hdr
		hl.add_theme_font_size_override("font_size", 11)
		hl.add_theme_color_override("font_color", Color("#94a3b8"))
		tbl.add_child(hl)

	var sorted := sim.players.duplicate()
	sorted.sort_custom(func(a, b): return a.kills > b.kills)
	for p in sorted:
		for cell in [
			p.name, "T%d" % p.tier, "%d" % p.kills, "%d" % p.hero_kills,
			"%dk" % int(roundf(p.damage_dealt / 1000.0)), "%d" % p.hero_build.drafted_cards.size()
		]:
			var cl := Label.new()
			cl.text = cell
			cl.add_theme_font_size_override("font_size", 12)
			cl.add_theme_color_override("font_color", p.color)
			tbl.add_child(cl)
	v.add_child(tbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	if not sim.is_replay:
		var watch_btn := Button.new()
		watch_btn.text = "WATCH MATCH REPLAY"
		watch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		watch_btn.custom_minimum_size = Vector2(0, 42)
		watch_btn.pressed.connect(func():
			_modal_layer.visible = false
			if cam_ctrl != null:
				cam_ctrl.set_modal_open(false)
			watch_replay_requested.emit(true)
		)
		btn_row.add_child(watch_btn)

	var again := Button.new()
	again.text = "RETURN TO MAIN MENU"
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.custom_minimum_size = Vector2(0, 42)
	again.add_theme_stylebox_override("normal", _make_btn_style(true))
	again.pressed.connect(func(): show_launch_modal())
	btn_row.add_child(again)
	v.add_child(btn_row)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(card)
	_modal_layer.add_child(center)

func _clear_modal() -> void:
	for c in _modal_layer.get_children():
		c.queue_free()

func _labeled(txt: String, ctrl: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color("#94a3b8"))
	box.add_child(l)
	box.add_child(ctrl)
	return box

func _make_panel(min_sz := Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_sz
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.047, 0.068, 0.112, 0.90)
	sb.border_color = Color(0.32, 0.48, 0.72, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _make_btn_style(active: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.34, 0.52, 0.92) if active else Color(0.085, 0.12, 0.19, 0.92)
	sb.border_color = Color("#38bdf8") if active else Color(0.36, 0.46, 0.62, 0.38)
	sb.set_border_width_all(2 if active else 1)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(6)
	return sb

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Top-Left Match Bar
	var tl := _make_panel()
	tl.position = Vector2(12, 12)
	var tl_h := HBoxContainer.new()
	tl_h.add_theme_constant_override("separation", 8)
	tl.add_child(tl_h)

	var brand := Label.new()
	brand.text = "GOLEMS REVIVAL"
	brand.add_theme_font_size_override("font_size", 14)
	brand.add_theme_color_override("font_color", Color("#38bdf8"))
	tl_h.add_child(brand)

	_clock_lbl = Label.new()
	_clock_lbl.text = "PREP 10s"
	tl_h.add_child(_clock_lbl)

	_draft_lbl = Label.new()
	_draft_lbl.text = "DRAFT 02:30"
	_draft_lbl.add_theme_color_override("font_color", Color("#facc15"))
	tl_h.add_child(_draft_lbl)

	_sd_lbl = Label.new()
	_sd_lbl.text = "SD 30:00"
	tl_h.add_child(_sd_lbl)

	_perf_lbl = Label.new()
	_perf_lbl.text = "60 FPS"
	_perf_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	tl_h.add_child(_perf_lbl)

	_net_lbl = Label.new()
	_net_lbl.text = "ONLINE"
	_net_lbl.visible = false
	_net_lbl.add_theme_color_override("font_color", Color("#4ade80"))
	tl_h.add_child(_net_lbl)

	_lock_btn = Button.new()
	_lock_btn.text = "Mouse Confined [L]"
	_lock_btn.pressed.connect(func():
		if cam_ctrl != null:
			cam_ctrl.set_mouse_confined(not cam_ctrl.mouse_confined)
	)
	tl_h.add_child(_lock_btn)

	_fs_btn = Button.new()
	_fs_btn.text = "Fullscreen"
	_fs_btn.pressed.connect(func():
		var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	)
	tl_h.add_child(_fs_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "Pause"
	_pause_btn.pressed.connect(func(): pause_toggled.emit())
	tl_h.add_child(_pause_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.pressed.connect(func(): mute_toggled.emit())
	tl_h.add_child(_mute_btn)

	var new_btn := Button.new()
	new_btn.text = "New"
	new_btn.pressed.connect(func(): show_launch_modal())
	tl_h.add_child(new_btn)
	root.add_child(tl)

	# 2. Top-Center Announcer Banner & Global Event Feed
	var tc := VBoxContainer.new()
	tc.anchor_left = 0.5
	tc.anchor_right = 0.5
	tc.offset_left = -260
	tc.offset_right = 260
	tc.offset_top = 14
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_theme_constant_override("separation", 6)

	_banner_panel = _make_panel()
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_head = Label.new()
	_banner_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_head.add_theme_font_size_override("font_size", 24)
	_banner_head.add_theme_color_override("font_color", Color("#fef08a"))
	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 12)
	bv.add_child(_banner_head)
	bv.add_child(_banner_sub)
	_banner_panel.add_child(bv)
	tc.add_child(_banner_panel)

	_feed_vbox = VBoxContainer.new()
	_feed_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_child(_feed_vbox)
	root.add_child(tc)

	# 3. 10-Second Starting-Unit Picker (Upper-Center during Prep Phase)
	_prep_panel = _make_panel(Vector2(540, 0))
	_prep_panel.anchor_left = 0.5
	_prep_panel.anchor_right = 0.5
	_prep_panel.offset_left = -270
	_prep_panel.offset_right = 270
	_prep_panel.offset_top = 68
	_prep_panel.visible = false

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	_prep_panel.add_child(pv)

	var ptop := HBoxContainer.new()
	_prep_title = Label.new()
	_prep_title.text = "CHOOSE YOUR STARTING UNIT"
	_prep_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prep_title.add_theme_font_size_override("font_size", 16)
	_prep_title.add_theme_color_override("font_color", Color("#e0f2fe"))
	_prep_timer_lbl = Label.new()
	_prep_timer_lbl.text = "10s"
	_prep_timer_lbl.add_theme_font_size_override("font_size", 20)
	_prep_timer_lbl.add_theme_color_override("font_color", Color("#facc15"))
	ptop.add_child(_prep_title)
	ptop.add_child(_prep_timer_lbl)
	pv.add_child(ptop)

	var pcards := HBoxContainer.new()
	pcards.add_theme_constant_override("separation", 8)
	for sl in FactionData.SPAWN_LINES:
		var lid: String = sl["id"]
		var b := Button.new()
		b.text = "%s [%s]\n%s" % [sl["label"], sl["hotkey"], sl["hint"]]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_stylebox_override("normal", _make_btn_style(false))
		b.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "set_spawn_line", "player_id": sim.human_slot, "line": lid})
				sound.play_ui_click()
		)
		pcards.add_child(b)
		_prep_btns[lid] = b
	pv.add_child(pcards)

	var phint := Label.new()
	phint.text = "Units spawn calmly at your base at 0s • Scroll wheel to zoom out and survey the arena!"
	phint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phint.add_theme_font_size_override("font_size", 11)
	phint.add_theme_color_override("font_color", Color("#94a3b8"))
	pv.add_child(phint)
	root.add_child(_prep_panel)

	# 4. Top-Right Collapsible 8-Player Leaderboard
	var lb := _make_panel(Vector2(260, 0))
	lb.anchor_left = 1.0
	lb.anchor_right = 1.0
	lb.offset_left = -272
	lb.offset_right = -12
	lb.offset_top = 12
	var lbv := VBoxContainer.new()
	lbv.add_theme_constant_override("separation", 6)
	lb.add_child(lbv)

	var lbh := HBoxContainer.new()
	var lbt := Label.new()
	lbt.text = "ARENA (8P)"
	lbt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbt.add_theme_color_override("font_color", Color("#38bdf8"))
	lbh.add_child(lbt)

	var mass_c := Button.new()
	mass_c.text = "⚔ Center [F3]"
	mass_c.pressed.connect(func(): cam_ctrl.mass_attack(Vector2.ZERO))
	lbh.add_child(mass_c)

	_lb_toggle_btn = Button.new()
	_lb_toggle_btn.text = "–"
	_lb_toggle_btn.pressed.connect(func():
		_lb_collapsed = not _lb_collapsed
		_lb_rows_box.visible = not _lb_collapsed
		_lb_toggle_btn.text = "+" if _lb_collapsed else "–"
	)
	lbh.add_child(_lb_toggle_btn)
	lbv.add_child(lbh)

	_lb_rows_box = VBoxContainer.new()
	_lb_rows_box.add_theme_constant_override("separation", 3)
	lbv.add_child(_lb_rows_box)
	root.add_child(lb)

	# 5. Bottom-Left Live Clickable Minimap
	var mp_panel := _make_panel()
	mp_panel.anchor_top = 1.0
	mp_panel.anchor_bottom = 1.0
	mp_panel.offset_left = 12
	mp_panel.offset_top = -236
	mp_panel.offset_bottom = -12
	var mpv := VBoxContainer.new()
	mpv.add_theme_constant_override("separation", 4)
	_minimap = MinimapControl.new()
	mpv.add_child(_minimap)
	var mhint := Label.new()
	mhint.text = "L: Pan  •  R: Attack-Move"
	mhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mhint.add_theme_font_size_override("font_size", 10)
	mhint.add_theme_color_override("font_color", Color("#94a3b8"))
	mpv.add_child(mhint)
	mp_panel.add_child(mpv)
	root.add_child(mp_panel)

	# 6. Bottom-Center Deck (Essence, Kills, Tier, Hero Status, 4 Base Unit Lines, Selection)
	var deck := _make_panel(Vector2(520, 0))
	deck.anchor_left = 0.5
	deck.anchor_right = 0.5
	deck.anchor_top = 1.0
	deck.anchor_bottom = 1.0
	deck.offset_left = -270
	deck.offset_right = 270
	deck.offset_top = -176
	deck.offset_bottom = -12

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	deck.add_child(dv)

	var res_h := HBoxContainer.new()
	res_h.add_theme_constant_override("separation", 12)
	_essence_lbl = Label.new()
	_essence_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	_kills_lbl = Label.new()
	_tier_lbl = Label.new()
	_tier_lbl.add_theme_color_override("font_color", Color("#facc15"))
	_tier_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	res_h.add_child(_essence_lbl)
	res_h.add_child(_kills_lbl)
	res_h.add_child(_tier_lbl)
	dv.add_child(res_h)

	_tier_bar = ProgressBar.new()
	_tier_bar.show_percentage = false
	_tier_bar.custom_minimum_size = Vector2(0, 7)
	dv.add_child(_tier_bar)

	var hero_h := HBoxContainer.new()
	hero_h.add_theme_constant_override("separation", 8)
	_hero_lbl = Label.new()
	_hero_lbl.text = "★ HERO GOLEM"
	_hero_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_lbl.add_theme_font_size_override("font_size", 12)
	_hero_lbl.add_theme_color_override("font_color", Color("#facc15"))
	var b_hero := Button.new()
	b_hero.text = "Hero [F1]"
	b_hero.pressed.connect(func(): cam_ctrl.select_hero(true))
	hero_h.add_child(_hero_lbl)
	hero_h.add_child(b_hero)
	dv.add_child(hero_h)

	var sp_h := HBoxContainer.new()
	sp_h.add_theme_constant_override("separation", 6)
	for sl in FactionData.SPAWN_LINES:
		var lid: String = sl["id"]
		var b := Button.new()
		b.text = "%s [%s]\n%s" % [sl["label"], sl["hotkey"], sl["hint"]]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_stylebox_override("normal", _make_btn_style(false))
		b.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "set_spawn_line", "player_id": sim.human_slot, "line": lid})
				sound.play_ui_click()
		)
		sp_h.add_child(b)
		_spawn_btns[lid] = b
	dv.add_child(sp_h)

	var sel_h := HBoxContainer.new()
	sel_h.add_theme_constant_override("separation", 6)
	_sel_lbl = Label.new()
	_sel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_lbl.add_theme_font_size_override("font_size", 11)
	_sel_lbl.add_theme_color_override("font_color", Color("#94a3b8"))
	sel_h.add_child(_sel_lbl)

	var b_army := Button.new()
	b_army.text = "Army [F2]"
	b_army.pressed.connect(func(): cam_ctrl.select_all_army())
	var b_rally := Button.new()
	b_rally.text = "Rally [R]"
	b_rally.pressed.connect(func(): cam_ctrl.begin_rally_mode())
	var b_base := Button.new()
	b_base.text = "Base [Space]"
	b_base.pressed.connect(func(): cam_ctrl.focus_own_base())
	sel_h.add_child(b_army)
	sel_h.add_child(b_rally)
	sel_h.add_child(b_base)
	dv.add_child(sel_h)
	root.add_child(deck)

	# 7. Bottom-Right Clean Base Upgrades Card (Zero Tabs, Zero Clutter!)
	var upg_panel := _make_panel(Vector2(320, 0))
	upg_panel.anchor_left = 1.0
	upg_panel.anchor_right = 1.0
	upg_panel.anchor_top = 1.0
	upg_panel.anchor_bottom = 1.0
	upg_panel.offset_left = -336
	upg_panel.offset_right = -12
	upg_panel.offset_top = -152
	upg_panel.offset_bottom = -12

	var uv := VBoxContainer.new()
	uv.add_theme_constant_override("separation", 6)
	upg_panel.add_child(uv)

	var utitle := Label.new()
	utitle.text = "BASE UPGRADES"
	utitle.add_theme_font_size_override("font_size", 12)
	utitle.add_theme_color_override("font_color", Color("#38bdf8"))
	uv.add_child(utitle)

	var ugrid := GridContainer.new()
	ugrid.columns = 2
	ugrid.add_theme_constant_override("h_separation", 6)
	ugrid.add_theme_constant_override("v_separation", 6)
	for u_spec in FactionData.UPGRADES:
		var uid: String = u_spec["id"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		btn.tooltip_text = u_spec["desc"]
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func():
			if sim != null:
				sim.enqueue_command({"type": "buy_upgrade", "player_id": sim.human_slot, "upgrade": uid})
				sound.play_ui_click()
		)
		ugrid.add_child(btn)
		_upg_btns[uid] = btn
	uv.add_child(ugrid)
	root.add_child(upg_panel)

	# 8. Synchronized 4-Card Roguelike Ascension Draft Layer
	_draft_layer = ColorRect.new()
	_draft_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draft_layer.color = Color(0.015, 0.025, 0.055, 0.82)
	_draft_layer.visible = false
	var d_center := CenterContainer.new()
	d_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var d_panel := _make_panel(Vector2(920, 0))
	var d_v := VBoxContainer.new()
	d_v.add_theme_constant_override("separation", 12)
	d_panel.add_child(d_v)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 12)
	_draft_title_lbl = Label.new()
	_draft_title_lbl.text = "ASCENSION DRAFT — ROUND 1"
	_draft_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_title_lbl.add_theme_font_size_override("font_size", 24)
	_draft_title_lbl.add_theme_color_override("font_color", Color("#facc15"))
	_draft_timer_lbl = Label.new()
	_draft_timer_lbl.text = "15s"
	_draft_timer_lbl.add_theme_font_size_override("font_size", 24)
	_draft_timer_lbl.add_theme_color_override("font_color", Color("#fde047"))
	d_top.add_child(_draft_title_lbl)
	d_top.add_child(_draft_timer_lbl)
	d_v.add_child(d_top)

	_draft_timer_bar = ProgressBar.new()
	_draft_timer_bar.show_percentage = false
	_draft_timer_bar.custom_minimum_size = Vector2(0, 8)
	d_v.add_child(_draft_timer_bar)

	_draft_cards_box = HBoxContainer.new()
	_draft_cards_box.add_theme_constant_override("separation", 12)
	d_v.add_child(_draft_cards_box)

	var d_bot := HBoxContainer.new()
	d_bot.add_theme_constant_override("separation", 12)
	_draft_status_lbl = Label.new()
	_draft_status_lbl.text = "Click a card or press [1-4] to ascend your Hero Golem!"
	_draft_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_draft_status_lbl.add_theme_color_override("font_color", Color("#cbd5e1"))
	_draft_reroll_btn = Button.new()
	_draft_reroll_btn.text = "REROLL (1 left) [R]"
	_draft_reroll_btn.custom_minimum_size = Vector2(180, 38)
	_draft_reroll_btn.add_theme_stylebox_override("normal", _make_btn_style(true))
	_draft_reroll_btn.pressed.connect(func():
		if sim != null and sim.draft_active:
			sim.enqueue_command({"type": "draft_reroll", "player_id": sim.human_slot})
			sound.play_ui_click()
	)
	d_bot.add_child(_draft_status_lbl)
	d_bot.add_child(_draft_reroll_btn)
	d_v.add_child(d_bot)

	d_center.add_child(d_panel)
	_draft_layer.add_child(d_center)
	root.add_child(_draft_layer)

	# 9. Modal Layer (Launch / Victory)
	_modal_layer = ColorRect.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.color = Color(0.02, 0.03, 0.06, 0.86)
	_modal_layer.visible = false
	root.add_child(_modal_layer)

	# 10. Replay Controls Pill (Top-Center when watching a Replay)
	_replay_bar = _make_panel()
	_replay_bar.anchor_left = 0.5
	_replay_bar.anchor_right = 0.5
	_replay_bar.offset_left = -165
	_replay_bar.offset_right = 165
	_replay_bar.offset_top = 64
	_replay_bar.visible = false
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	var rl := Label.new()
	rl.text = "REPLAY"
	rl.add_theme_color_override("font_color", Color("#7dd3fc"))
	rh.add_child(rl)
	for spd_raw in [1.0, 2.0, 4.0]:
		var spd: float = float(spd_raw)
		var sbtn := Button.new()
		sbtn.text = "%dx" % int(spd)
		sbtn.add_theme_stylebox_override("normal", _make_btn_style(spd == 1.0))
		var target_spd: float = spd
		sbtn.pressed.connect(func():
			replay_speed_changed.emit(target_spd)
			for k_raw in _replay_speed_btns.keys():
				var k := float(k_raw)
				(_replay_speed_btns[k_raw] as Button).add_theme_stylebox_override("normal", _make_btn_style(is_equal_approx(k, target_spd)))
		)
		rh.add_child(sbtn)
		_replay_speed_btns[spd] = sbtn
	var ex_btn := Button.new()
	ex_btn.text = "Exit Replay"
	ex_btn.pressed.connect(func(): exit_replay_requested.emit())
	rh.add_child(ex_btn)
	_replay_bar.add_child(rh)
	root.add_child(_replay_bar)

func _unhandled_input(event: InputEvent) -> void:
	if sim == null or not sim.draft_active or _modal_layer.visible:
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
				sound.play_ui_click()
		elif kev.keycode == KEY_R and human.draft_rerolls_left > 0:
			sim.enqueue_command({"type": "draft_reroll", "player_id": sim.human_slot})
			sound.play_ui_click()

func _sync_draft_overlay(human: GolemSim.PlayerData) -> void:
	var should_open := sim.draft_active and not _modal_layer.visible and human.alive
	if should_open != _draft_ui_open:
		_draft_ui_open = should_open
		_draft_layer.visible = should_open
		_draft_rendered_sig = ""
		if cam_ctrl != null and not _modal_layer.visible:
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
		_draft_status_lbl.text = "LOCKED IN! Waiting for arena (%d / %d ready)..." % [locked, total_alive]
	else:
		_draft_status_lbl.text = "Pick 1 of 4 upgrades for your Hero Golem ([1-4] or Click)  •  %d / %d Players Ready" % [locked, total_alive]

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
		var rcol: Color = AscensionCards.RARITY_COLORS.get(rarity, Color("#94a3b8"))

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(210, 210)
		btn.disabled = human.draft_picked
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var vis_tag: String = str(card.get("visual", ""))
		var vis_txt := ("\n✦ Visual: %s" % vis_tag.replace("_", " ").to_upper()) if vis_tag != "" else ""
		btn.text = "[%d]  %s • %s\n\n%s\n\n%s%s" % [
			i + 1, rarity.to_upper(), str(card["cat"]), str(card["name"]), str(card["desc"]), vis_txt
		]
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color("#f8fafc"))

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.09, 0.16, 0.96)
		sb.border_color = rcol
		sb.set_border_width_all(3 if rarity == "mythic" or rarity == "epic" else 2)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(12)
		btn.add_theme_stylebox_override("normal", sb)

		var sb_hov := sb.duplicate() as StyleBoxFlat
		sb_hov.bg_color = rcol.darkened(0.68)
		btn.add_theme_stylebox_override("hover", sb_hov)

		var idx := i
		btn.pressed.connect(func():
			if sim != null and sim.draft_active and not human.draft_picked:
				sim.enqueue_command({"type": "draft_pick", "player_id": sim.human_slot, "card_index": idx})
				sound.play_ui_click()
		)
		_draft_cards_box.add_child(btn)

func set_pause_label(paused: bool) -> void:
	_pause_btn.text = "Resume" if paused else "Pause"

func set_mute_label(is_muted: bool) -> void:
	_mute_btn.text = "Muted" if is_muted else "SFX"
