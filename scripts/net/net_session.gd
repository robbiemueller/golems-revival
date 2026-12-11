class_name NetSession
extends Node

signal lobby_updated
signal lobby_error(msg: String)
signal race_draft_updated(draft_state: Dictionary)
signal race_draft_cancelled
signal match_starting(match_cfg: Dictionary, local_slot: int)
signal connection_closed(reason: String)
signal desync_flagged(turn: int, expected_h: int, local_h: int)

const DEFAULT_PORT := 24777
const INPUT_DELAY_TURNS := 2

var in_lobby: bool = false
var in_match: bool = false
var is_host: bool = false
var is_private: bool = true
var local_slot: int = 0
var ping_ms: int = 0
var verified_checksums: int = 0
var desync_detected: bool = false
var last_error: String = ""

var lobby_settings := {
	"map_id": "vaelora",
	"mode": "ffa",
	"difficulty": "standard",
	"draft_pace": 0, # 0 = Standard (2:30), 1 = Fast Test (0:35)
	"sudden_death_seconds": 1800.0,
	"match_queue": "custom",
	"prep_seconds": 10.0,
}

# 8 Lobby slots: {"state": "human"|"ai"|"open"|"closed", "peer_id": int, "name": String, "race_id": String, "hero_skin": String, "mmr": int, "ready": bool}
var slots: Array[Dictionary] = []

var _signals_bound: bool = false
var _pending_join_profile: Dictionary = {}

# Lockstep state
var _host_scheduled_turn: int = 0
var _host_turn_accum: float = 0.0
var _exec_accum: float = 0.0
var _ping_accum: float = 0.0
var _host_pending_by_turn: Dictionary = {} # turn -> Array[Dictionary]
var _turn_buffer: Dictionary = {} # turn -> {"cmds": Array, "chk_turn": int, "chk_hash": int}
var _hash_history: Dictionary = {} # turn -> int
var _remote_checksums: Dictionary = {} # turn -> int
var _sim_ref: GolemSim = null

var race_draft_state: Dictionary = {"active": false}
var _draft_seed: int = 1337

func _ready() -> void:
	_init_empty_slots()
	_bind_multiplayer_signals()

func _bind_multiplayer_signals() -> void:
	if _signals_bound:
		return
	_signals_bound = true
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _init_empty_slots() -> void:
	slots.clear()
	var ai_races := RaceRegistry.get_starter_race_ids()
	for i in range(8):
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[i]
		slots.append({
			"state": "open",
			"peer_id": 0,
			"name": "%s Slot" % col_spec["name"],
			"race_id": ai_races[i % ai_races.size()],
			"hero_skin": "monolith",
			"mmr": 950 + i * 25,
			"ready": false,
		})

func host_lobby(port: int, p_private: bool, profile: PlayerProfile, queue_type: String = "custom") -> Error:
	leave_session()
	_bind_multiplayer_signals()

	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 8)
	if err != OK:
		last_error = "Failed to host on port %d (err %d)" % [port, err]
		lobby_error.emit(last_error)
		return err

	multiplayer.multiplayer_peer = peer
	is_host = true
	in_lobby = true
	in_match = false
	is_private = p_private
	local_slot = 0
	last_error = ""
	lobby_settings["match_queue"] = queue_type

	_init_empty_slots()
	slots[0] = {
		"state": "human",
		"peer_id": 1,
		"name": profile.commander_name if profile != null else "Host",
		"race_id": profile.selected_race if profile != null else "aetherian",
		"hero_skin": profile.selected_hero_skin if profile != null else "monolith",
		"mmr": profile.mmr if profile != null else 1000,
		"ready": true,
	}
	lobby_updated.emit()
	return OK

func join_lobby(address: String, port: int, profile: PlayerProfile) -> Error:
	leave_session()
	_bind_multiplayer_signals()

	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), port)
	if err != OK:
		last_error = "Failed to connect to %s:%d (err %d)" % [address, port, err]
		lobby_error.emit(last_error)
		return err

	multiplayer.multiplayer_peer = peer
	is_host = false
	in_lobby = true
	in_match = false
	last_error = ""
	_pending_join_profile = {
		"name": profile.commander_name if profile != null else "Player",
		"race_id": profile.selected_race if profile != null else "aetherian",
		"hero_skin": profile.selected_hero_skin if profile != null else "monolith",
		"mmr": profile.mmr if profile != null else 1000,
	}
	lobby_updated.emit()
	return OK

func leave_session() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	in_lobby = false
	in_match = false
	is_host = false
	ping_ms = 0
	_sim_ref = null
	_turn_buffer.clear()
	_host_pending_by_turn.clear()
	_hash_history.clear()
	_remote_checksums.clear()
	_init_empty_slots()
	lobby_updated.emit()

func _on_connected_to_server() -> void:
	rpc_register_player.rpc_id(1, _pending_join_profile)
	lobby_updated.emit()

func _on_connection_failed() -> void:
	last_error = "Connection to host failed."
	leave_session()
	lobby_error.emit(last_error)

func _on_server_disconnected() -> void:
	last_error = "Host disconnected."
	leave_session()
	connection_closed.emit(last_error)

func _on_peer_connected(_peer_id: int) -> void:
	pass

func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host:
		return
	var slot_idx := _find_slot_by_peer(peer_id)
	if slot_idx < 0:
		return
	if in_match:
		# Seamless mid-match AI takeover synchronized across all remaining peers!
		var t := _host_scheduled_turn + 1
		if not _host_pending_by_turn.has(t):
			_host_pending_by_turn[t] = []
		(_host_pending_by_turn[t] as Array).append(ReplayManager._serialize_val({
			"type": "peer_dropped", "player_id": slot_idx,
		}))
		slots[slot_idx]["state"] = "ai"
		slots[slot_idx]["peer_id"] = 0
	else:
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[slot_idx]
		slots[slot_idx]["state"] = "open"
		slots[slot_idx]["peer_id"] = 0
		slots[slot_idx]["name"] = "%s Slot" % col_spec["name"]
		slots[slot_idx]["ready"] = false
		rpc_sync_lobby.rpc(slots, lobby_settings)

func _find_slot_by_peer(peer_id: int) -> int:
	for i in range(slots.size()):
		if int(slots[i].get("peer_id", 0)) == peer_id:
			return i
	return -1

@rpc("any_peer", "reliable")
func rpc_register_player(info: Dictionary) -> void:
	if not is_host:
		return
	var sid := multiplayer.get_remote_sender_id()
	if in_match:
		return
	if _find_slot_by_peer(sid) >= 0:
		rpc_sync_lobby.rpc(slots, lobby_settings)
		return

	var target_idx := -1
	for i in range(1, 8):
		if str(slots[i]["state"]) == "open":
			target_idx = i
			break
	if target_idx < 0:
		for i in range(7, 0, -1):
			if str(slots[i]["state"]) == "ai":
				target_idx = i
				break
	if target_idx < 0:
		return

	slots[target_idx] = {
		"state": "human",
		"peer_id": sid,
		"name": str(info.get("name", "Player %d" % (target_idx + 1))).left(22),
		"race_id": str(info.get("race_id", "aetherian")),
		"hero_skin": str(info.get("hero_skin", "monolith")),
		"mmr": int(info.get("mmr", 1000)),
		"ready": false,
	}
	rpc_sync_lobby.rpc(slots, lobby_settings)

@rpc("authority", "call_local", "reliable")
func rpc_sync_lobby(p_slots: Array, p_settings: Dictionary) -> void:
	var incoming_slots := p_slots.duplicate(true)
	var incoming_settings := p_settings.duplicate(true)
	slots.clear()
	for s_raw in incoming_slots:
		if s_raw is Dictionary:
			slots.append(s_raw as Dictionary)
	lobby_settings = incoming_settings
	var my_id := multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else 1
	var found := _find_slot_by_peer(my_id)
	if found >= 0:
		local_slot = found
	lobby_updated.emit()

@rpc("any_peer", "reliable")
func rpc_update_my_slot(race_id: String, skin_id: String, ready: bool) -> void:
	if not is_host:
		return
	var sid := multiplayer.get_remote_sender_id()
	if sid == 0:
		sid = 1
	var idx := _find_slot_by_peer(sid)
	if idx < 0:
		return
	slots[idx]["race_id"] = race_id
	slots[idx]["hero_skin"] = skin_id
	slots[idx]["ready"] = true if idx == 0 else ready
	rpc_sync_lobby.rpc(slots, lobby_settings)

func update_my_slot(race_id: String, skin_id: String, ready: bool) -> void:
	if not in_lobby:
		return
	if is_host:
		slots[0]["race_id"] = race_id
		slots[0]["hero_skin"] = skin_id
		slots[0]["ready"] = true
		rpc_sync_lobby.rpc(slots, lobby_settings)
	else:
		rpc_update_my_slot.rpc_id(1, race_id, skin_id, ready)

func host_set_slot_mode(slot_idx: int, mode_str: String) -> void:
	if not is_host or slot_idx <= 0 or slot_idx >= 8:
		return
	if str(slots[slot_idx]["state"]) == "human":
		return
	var col_spec: Dictionary = FactionData.PLAYER_COLORS[slot_idx]
	slots[slot_idx]["state"] = mode_str
	slots[slot_idx]["name"] = ("%s AI" % col_spec["name"]) if mode_str == "ai" else (("%s Closed" % col_spec["name"]) if mode_str == "closed" else ("%s Slot" % col_spec["name"]))
	rpc_sync_lobby.rpc(slots, lobby_settings)

func host_update_settings(new_settings: Dictionary) -> void:
	if not is_host:
		return
	for k in new_settings.keys():
		lobby_settings[k] = new_settings[k]
	rpc_sync_lobby.rpc(slots, lobby_settings)

func get_lobby_avg_mmr() -> int:
	var sum := 0
	var cnt := 0
	for s in slots:
		if str(s["state"]) == "human" or str(s["state"]) == "ai":
			sum += int(s.get("mmr", 1000))
			cnt += 1
	return sum / maxi(1, cnt)

func host_launch_match(custom_seed: int = -1) -> void:
	if not is_host or not in_lobby:
		return
	var slot_cfgs: Array[Dictionary] = []
	var ai_pool := RaceRegistry.get_starter_race_ids()
	var used_races := {}
	for i in range(8):
		if str(slots[i]["state"]) == "human":
			used_races[str(slots[i]["race_id"])] = true
	for i in range(8):
		var s: Dictionary = slots[i]
		var st := str(s["state"])
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[i]
		if st == "closed":
			slot_cfgs.append({"active": false, "is_human": false})
		elif st == "human":
			slot_cfgs.append({
				"active": true,
				"is_human": true,
				"name": str(s["name"]),
				"race_id": str(s["race_id"]),
				"hero_skin": str(s["hero_skin"]),
				"mmr": int(s["mmr"]),
			})
		else:
			var ar := str(ai_pool[i % ai_pool.size()])
			for cand in ai_pool:
				if not used_races.has(cand):
					ar = cand
					used_races[cand] = true
					break
			var r_spec := RaceRegistry.get_race(ar)
			slot_cfgs.append({
				"active": true,
				"is_human": false,
				"name": "%s %s" % [col_spec["name"], str(r_spec["short"])],
				"race_id": ar,
				"hero_skin": "monolith",
				"mmr": int(s.get("mmr", 1000)),
			})

	var sched := [35.0, 90.0, 165.0, 260.0, 380.0, 520.0] if int(lobby_settings.get("draft_pace", 0)) == 1 else AscensionCards.DRAFT_TIMES
	var match_seed := custom_seed if custom_seed >= 0 else (int(Time.get_unix_time_from_system()) ^ randi())
	var order: Array = race_draft_state.get("pick_order", [])
	var home_slot := int(order[0]) if not order.is_empty() else 0
	var home_race := str(slot_cfgs[home_slot].get("race_id", "aetherian")) if home_slot < slot_cfgs.size() else "aetherian"
	var use_override := bool(lobby_settings.get("manual_map_override", false))
	var chosen_map := str(lobby_settings.get("map_id", "vaelora")) if use_override else str(RaceRegistry.get_race(home_race).get("map_id", "vaelora"))
	var shared_cfg := {
		"seed": match_seed,
		"mode": str(lobby_settings.get("mode", "ffa")),
		"match_queue": str(lobby_settings.get("match_queue", "custom")),
		"map_id": chosen_map,
		"home_player_id": home_slot,
		"home_race_id": home_race,
		"difficulty": str(lobby_settings.get("difficulty", "standard")),
		"sudden_death_seconds": float(lobby_settings.get("sudden_death_seconds", 1800.0)),
		"prep_seconds": float(lobby_settings.get("prep_seconds", 10.0)),
		"draft_schedule": sched,
		"slot_configs": slot_cfgs,
		"is_networked": true,
	}
	rpc_start_match.rpc(shared_cfg)

func host_start_race_draft(custom_seed: int = -1) -> void:
	if not is_host or not in_lobby:
		return
	_draft_seed = custom_seed if custom_seed >= 0 else (int(Time.get_unix_time_from_system()) ^ randi())
	var rng_d := RandomNumberGenerator.new()
	rng_d.seed = _draft_seed
	var order: Array[int] = []
	for i in range(8):
		if str(slots[i]["state"]) != "closed":
			order.append(i)
	for i in range(order.size() - 1, 0, -1):
		var j := rng_d.randi() % (i + 1)
		var tmp := order[i]
		order[i] = order[j]
		order[j] = tmp
	var first_slot := order[0] if not order.is_empty() else 0
	var is_hum_turn := str(slots[first_slot]["state"]) == "human"
	race_draft_state = {
		"active": true,
		"seed": _draft_seed,
		"pick_order": order,
		"cursor": 0,
		"picks": {},
		"taken": [],
		"slots": slots.duplicate(true),
		"turn_remaining": 20.0 if is_hum_turn else 1.2,
	}
	rpc_sync_race_draft.rpc(race_draft_state)

func submit_draft_race_pick(race_id: String) -> void:
	if not bool(race_draft_state.get("active", false)):
		return
	if is_host:
		_apply_host_draft_pick(local_slot, race_id)
	else:
		rpc_submit_draft_race_pick.rpc_id(1, race_id)

func cancel_race_draft() -> void:
	if is_host:
		rpc_cancel_race_draft.rpc()

@rpc("authority", "call_local", "reliable")
func rpc_cancel_race_draft() -> void:
	race_draft_state = {"active": false}
	race_draft_cancelled.emit()

@rpc("any_peer", "reliable")
func rpc_submit_draft_race_pick(race_id: String) -> void:
	if not is_host or not bool(race_draft_state.get("active", false)):
		return
	var sid := multiplayer.get_remote_sender_id()
	var idx := _find_slot_by_peer(sid if sid > 0 else 1)
	if idx >= 0:
		_apply_host_draft_pick(idx, race_id)

@rpc("authority", "call_local", "reliable")
func rpc_sync_race_draft(state_dict: Dictionary) -> void:
	race_draft_state = state_dict.duplicate(true)
	race_draft_updated.emit(race_draft_state)

func pump_race_draft(dt: float) -> void:
	if not is_host or not bool(race_draft_state.get("active", false)):
		return
	var order: Array = race_draft_state.get("pick_order", [])
	var cursor: int = int(race_draft_state.get("cursor", 0))
	if cursor >= order.size():
		return
	var active_slot: int = int(order[cursor])
	var rem := float(race_draft_state.get("turn_remaining", 1.2)) - dt
	race_draft_state["turn_remaining"] = rem
	if rem <= 0.0:
		var taken: Array = race_draft_state.get("taken", [])
		var taken_strs: Array[String] = []
		for t_raw in taken:
			taken_strs.append(str(t_raw))
		var pick := _pick_counter_race(taken_strs, _draft_seed + cursor)
		_apply_host_draft_pick(active_slot, pick)

func _pick_counter_race(taken: Array[String], seed_val: int) -> String:
	var pool := RaceRegistry.get_starter_race_ids()
	var avail: Array[String] = []
	for r in pool:
		if not taken.has(r):
			avail.append(r)
	if avail.is_empty():
		return "aetherian"
	var best := avail[0]
	var best_sc := -999.0
	var rng_d := RandomNumberGenerator.new()
	rng_d.seed = seed_val
	for cand in avail:
		var sc := RaceRegistry.get_counter_score(cand, taken) + rng_d.randf_range(0.0, 0.35)
		if sc > best_sc:
			best_sc = sc
			best = cand
	return best

func _apply_host_draft_pick(slot_idx: int, race_id: String) -> void:
	if not bool(race_draft_state.get("active", false)):
		return
	var order: Array = race_draft_state.get("pick_order", [])
	var cursor: int = int(race_draft_state.get("cursor", 0))
	if cursor >= order.size() or int(order[cursor]) != slot_idx:
		return
	var taken: Array = race_draft_state.get("taken", [])
	if taken.has(race_id):
		return
	taken.append(race_id)
	var picks: Dictionary = race_draft_state.get("picks", {})
	picks[slot_idx] = race_id
	slots[slot_idx]["race_id"] = race_id
	cursor += 1
	race_draft_state["cursor"] = cursor
	race_draft_state["picks"] = picks
	race_draft_state["taken"] = taken
	race_draft_state["slots"] = slots.duplicate(true)
	if cursor >= order.size():
		race_draft_state["active"] = false
		rpc_sync_race_draft.rpc(race_draft_state)
		host_launch_match(_draft_seed)
		return
	var next_slot: int = int(order[cursor])
	var next_hum := str(slots[next_slot]["state"]) == "human"
	race_draft_state["turn_remaining"] = 20.0 if next_hum else 1.2
	rpc_sync_race_draft.rpc(race_draft_state)

@rpc("authority", "call_local", "reliable")
func rpc_start_match(shared_cfg: Dictionary) -> void:
	in_match = true
	_host_scheduled_turn = 0
	_host_turn_accum = 0.0
	_exec_accum = 0.0
	_ping_accum = 0.0
	verified_checksums = 0
	desync_detected = false
	_host_pending_by_turn.clear()
	_turn_buffer.clear()
	_hash_history.clear()
	_remote_checksums.clear()

	var my_id := multiplayer.get_unique_id() if multiplayer.multiplayer_peer != null else 1
	var found := _find_slot_by_peer(my_id)
	if found >= 0:
		local_slot = found

	var cfg := shared_cfg.duplicate(true)
	cfg["human_slot"] = local_slot
	cfg["is_networked"] = true
	match_starting.emit(cfg, local_slot)

func submit_local_command(cmd: Dictionary) -> void:
	if not in_match:
		return
	var ser := ReplayManager._serialize_val(cmd) as Dictionary
	if is_host:
		var t := _host_scheduled_turn + INPUT_DELAY_TURNS
		if not _host_pending_by_turn.has(t):
			_host_pending_by_turn[t] = []
		(_host_pending_by_turn[t] as Array).append(ser)
	else:
		rpc_submit_command.rpc_id(1, ser)

@rpc("any_peer", "reliable")
func rpc_submit_command(ser_cmd: Dictionary) -> void:
	if not is_host or not in_match:
		return
	var sid := multiplayer.get_remote_sender_id()
	var pid := int(ser_cmd.get("player_id", -1))
	if pid < 0 or pid >= 8 or int(slots[pid].get("peer_id", 0)) != sid:
		return
	var t := _host_scheduled_turn + INPUT_DELAY_TURNS
	if not _host_pending_by_turn.has(t):
		_host_pending_by_turn[t] = []
	(_host_pending_by_turn[t] as Array).append(ser_cmd)

@rpc("authority", "call_local", "reliable")
func rpc_turn_packet(turn: int, cmds_ser: Array, chk_turn: int, chk_hash: int) -> void:
	var decoded: Array[Dictionary] = []
	for c_raw in cmds_ser:
		var dec = ReplayManager._deserialize_val(c_raw)
		if dec is Dictionary:
			decoded.append(dec as Dictionary)
	_turn_buffer[turn] = {
		"cmds": decoded,
		"chk_turn": chk_turn,
		"chk_hash": chk_hash,
	}
	if not is_host and chk_turn > 0 and chk_hash >= 0:
		_remote_checksums[chk_turn] = chk_hash

@rpc("any_peer", "unreliable")
func rpc_ping(sent_msec: int) -> void:
	var sid := multiplayer.get_remote_sender_id()
	if sid > 0:
		rpc_pong.rpc_id(sid, sent_msec)

@rpc("any_peer", "unreliable")
func rpc_pong(sent_msec: int) -> void:
	ping_ms = maxi(1, Time.get_ticks_msec() - sent_msec)

func pump_lockstep(sim: GolemSim, dt: float) -> void:
	if sim == null or not in_match or multiplayer.multiplayer_peer == null:
		return
	_sim_ref = sim

	# Periodic RTT ping probe
	if not is_host:
		_ping_accum += dt
		if _ping_accum >= 2.0:
			_ping_accum = 0.0
			rpc_ping.rpc_id(1, Time.get_ticks_msec())

	# 1. Host schedules lockstep turn packets cleanly ahead of execution
	if is_host:
		_host_turn_accum += dt
		var sched_steps := 0
		while _host_turn_accum >= GolemSim.SIM_DT and sched_steps < 4 and (_host_scheduled_turn - sim.lockstep_turn) < 6:
			_host_turn_accum -= GolemSim.SIM_DT
			sched_steps += 1
			_host_scheduled_turn += 1
			var cmds: Array = _host_pending_by_turn.get(_host_scheduled_turn, [])
			_host_pending_by_turn.erase(_host_scheduled_turn)
			var chk_t := 0
			var chk_h := -1
			if (_host_scheduled_turn % 20) == 0 and sim.lockstep_turn > 0 and _hash_history.has(sim.lockstep_turn):
				chk_t = sim.lockstep_turn
				chk_h = int(_hash_history[chk_t])
			rpc_turn_packet.rpc(_host_scheduled_turn, cmds, chk_t, chk_h)

	# 2. All peers (Host & Clients) execute turns in deterministic lockstep order
	_exec_accum += dt
	var exec_steps := 0
	while _exec_accum >= GolemSim.SIM_DT and exec_steps < 6:
		var next_t := sim.lockstep_turn + 1
		if not _turn_buffer.has(next_t):
			break
		_exec_accum -= GolemSim.SIM_DT
		exec_steps += 1
		var pkt: Dictionary = _turn_buffer[next_t]
		_turn_buffer.erase(next_t)
		var pkt_cmds: Array = pkt["cmds"]
		for c_raw in pkt_cmds:
			sim.enqueue_net_command(c_raw as Dictionary)
		sim.advance_lockstep_turn()
		_hash_history[sim.lockstep_turn] = sim.compute_state_hash()

		# Cleanup old hashes
		var prune_t := sim.lockstep_turn - 120
		if _hash_history.has(prune_t):
			_hash_history.erase(prune_t)

	# 3. Verify any pending Host checksums once Client reaches those turns!
	if not is_host and not _remote_checksums.is_empty():
		var checked: Array = []
		for ct_raw in _remote_checksums.keys():
			var ct := int(ct_raw)
			if _hash_history.has(ct):
				var local_h := int(_hash_history[ct])
				var exp_h := int(_remote_checksums[ct])
				checked.append(ct_raw)
				if local_h == exp_h:
					verified_checksums += 1
				else:
					desync_detected = true
					desync_flagged.emit(ct, exp_h, local_h)
		for ck in checked:
			_remote_checksums.erase(ck)
