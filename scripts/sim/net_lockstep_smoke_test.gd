extends SceneTree

# Headless Two-Peer ENet Lockstep Integration Test:
# Launches an isolated HostPeer + ClientPeer inside the same SceneTree, joins over localhost UDP,
# starts an 8-player match with Fast Drafts, sends real commands from BOTH peers, picks Ascension
# Draft cards on BOTH peers, and verifies 100% deterministic checksum parity past turn 120!

var host_root: Node
var client_root: Node
var host_net: NetSession
var client_net: NetSession
var host_sim: GolemSim
var client_sim: GolemSim

var _launched: bool = false
var _sent_combat_cmds: bool = false
var _host_picked: bool = false
var _client_picked: bool = false
var _frames: int = 0
var _start_msec: int = 0
var _booted: bool = false

func _initialize() -> void:
	_start_msec = Time.get_ticks_msec()

func _boot_peers() -> void:
	_booted = true
	host_root = Node.new()
	host_root.name = "HostPeer"
	root.add_child(host_root)
	var host_mp := SceneMultiplayer.new()
	host_mp.root_path = host_root.get_path()
	set_multiplayer(host_mp, host_root.get_path())

	client_root = Node.new()
	client_root.name = "ClientPeer"
	root.add_child(client_root)
	var client_mp := SceneMultiplayer.new()
	client_mp.root_path = client_root.get_path()
	set_multiplayer(client_mp, client_root.get_path())

	host_net = NetSession.new()
	host_net.name = "NetSession"
	host_root.add_child(host_net)
	client_net = NetSession.new()
	client_net.name = "NetSession"
	client_root.add_child(client_net)

	host_net.match_starting.connect(func(cfg: Dictionary, local_slot: int):
		assert(local_slot == 0)
		host_sim = GolemSim.new(cfg)
		host_sim.draft_schedule = [2.5, 60.0]
		host_sim.command_sink = func(c: Dictionary): host_net.submit_local_command(c)
	)
	client_net.match_starting.connect(func(cfg: Dictionary, local_slot: int):
		assert(local_slot == 1)
		client_sim = GolemSim.new(cfg)
		client_sim.draft_schedule = [2.5, 60.0]
		client_sim.command_sink = func(c: Dictionary): client_net.submit_local_command(c)
	)
	client_net.desync_flagged.connect(func(t: int, exp_h: int, loc_h: int):
		push_error("DESYNC at turn %d: expected=%d local=%d" % [t, exp_h, loc_h])
		quit(2)
	)

	var hprof := PlayerProfile.new()
	hprof.commander_name = "TestHost"
	hprof.selected_race = "aetherian"
	var cprof := PlayerProfile.new()
	cprof.commander_name = "TestClient"
	cprof.selected_race = "nocthral"

	var port := 24791
	var err_h := host_net.host_lobby(port, false, hprof, "custom")
	assert(err_h == OK)
	var err_c := client_net.join_lobby("127.0.0.1", port, cprof)
	assert(err_c == OK)

func _process(_delta: float) -> bool:
	_frames += 1
	if not _booted:
		_boot_peers()
	if host_net != null and host_net.multiplayer != null:
		host_net.multiplayer.poll()
	if client_net != null and client_net.multiplayer != null:
		client_net.multiplayer.poll()
	if Time.get_ticks_msec() - _start_msec > 18000:
		push_error("TIMEOUT in net_lockstep_smoke_test (launched=%s host_turn=%d client_turn=%d)" % [
			str(_launched),
			host_sim.lockstep_turn if host_sim != null else -1,
			client_sim.lockstep_turn if client_sim != null else -1,
		])
		quit(3)
		return true

	# Step 1: Wait for Client to join Host's Slot 1, then configure & launch match!
	if not _launched and host_net.slots.size() > 1 and str(host_net.slots[1]["state"]) == "human":
		_launched = true
		host_net.host_update_settings({
			"map_id": "malakor",
			"mode": "ffa",
			"draft_pace": 1,
			"prep_seconds": 1.0,
		})
		# Force ultra-fast draft schedule (2.0s into battle) for automated verification
		host_net.lobby_settings["prep_seconds"] = 1.0
		client_net.update_my_slot("nocthral", "monolith", true)
		host_net.host_launch_match(424242)
		# Override draft schedule right after start? Better: test with standard Fast schedule?
		# Wait — host_launch_match uses 35s for pace 1. Let's override schedule deterministically only if needed,
		# OR pump slightly faster ticks (dt = 0.05 * N) cleanly in 3 seconds!
		return false

	if host_sim != null and client_sim != null:
		# Pump ENet lockstep deterministically; pause host once target post-draft turn is reached so client catches up cleanly
		var host_target_reached := host_sim.lockstep_turn >= 140 and host_sim.draft_round >= 1 and not host_sim.draft_active
		if not host_target_reached:
			host_net.pump_lockstep(host_sim, 0.15)
		client_net.pump_lockstep(client_sim, 0.15)
		host_sim.consume_events()
		client_sim.consume_events()

		if not _sent_combat_cmds and host_sim.battle_started:
			_sent_combat_cmds = true
			host_sim.enqueue_command({"type": "set_spawn_line", "player_id": 0, "line": "bolt"})
			client_sim.enqueue_command({"type": "set_spawn_line", "player_id": 1, "line": "hound"})
			host_sim.enqueue_command({"type": "mass_attack", "player_id": 0, "pos": Vector2(0.0, 0.0)})
			client_sim.enqueue_command({"type": "mass_attack", "player_id": 1, "pos": Vector2(0.0, 0.0)})

		if host_sim.draft_active and not _host_picked:
			_host_picked = true
			host_sim.enqueue_command({"type": "draft_pick", "player_id": 0, "card_index": 0})
		if client_sim.draft_active and not _client_picked:
			_client_picked = true
			client_sim.enqueue_command({"type": "draft_pick", "player_id": 1, "card_index": 1})

		if host_target_reached and client_sim.lockstep_turn == host_sim.lockstep_turn and not client_sim.draft_active:
			assert(not client_net.desync_detected)
			assert(client_net.verified_checksums >= 3)
			assert(host_sim.compute_state_hash() == client_sim.compute_state_hash())
			assert(host_sim.units.size() == client_sim.units.size())
			assert(host_sim.players[0].active_line == "bolt" and client_sim.players[0].active_line == "bolt")
			assert(host_sim.players[1].active_line == "hound" and client_sim.players[1].active_line == "hound")
			assert(host_sim.players[0].hero_build.drafted_cards.size() == 1)
			assert(client_sim.players[0].hero_build.drafted_cards == host_sim.players[0].hero_build.drafted_cards)
			assert(host_sim.players[1].hero_build.drafted_cards.size() == 1)
			assert(client_sim.players[1].hero_build.drafted_cards == host_sim.players[1].hero_build.drafted_cards)

			print("GODOT_NET_LOCKSTEP_OK turns=%d units=%d checks=%d hash=%d" % [
				client_sim.lockstep_turn, client_sim.units.size(), client_net.verified_checksums, client_sim.compute_state_hash()
			])
			host_net.leave_session()
			client_net.leave_session()
			quit(0)
			return true

	return false
