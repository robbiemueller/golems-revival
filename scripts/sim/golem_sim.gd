class_name GolemSim
extends RefCounted

const SIM_HZ := 20.0
const SIM_DT := 1.0 / SIM_HZ
const MAX_UNITS_PER_PLAYER := 110
const NEUTRAL_TEAM := 99

const PERSONALITIES := [
	"tactician", "center_lord", "rusher", "tactician",
	"center_lord", "rusher", "tactician", "center_lord",
]

const SPREE_MILESTONES := [
	{"kills": 50, "clip": "killing_spree", "label": "KILLING SPREE!"},
	{"kills": 150, "clip": "rampage", "label": "RAMPAGE!"},
	{"kills": 300, "clip": "dominating", "label": "DOMINATING!"},
	{"kills": 500, "clip": "unstoppable", "label": "UNSTOPPABLE!"},
	{"kills": 800, "clip": "godlike", "label": "GODLIKE!"},
]

class HeroBuild:
	var max_hp_bonus: float = 0.0
	var max_shield_bonus: float = 0.0
	var damage_bonus: float = 0.0
	var armor_bonus: float = 0.0
	var move_speed_bonus: float = 0.0
	var atk_speed_bonus: float = 0.0
	var range_bonus: float = 0.0
	var splash_bonus: float = 0.0
	var chain_count: int = 0
	var lifesteal: float = 0.0
	var thorns: float = 0.0
	var crit_chance: float = 0.0
	var hero_slayer: float = 0.0
	var nova_dmg: float = 0.0
	var heal_pulse: float = 0.0
	var martyr_dmg: float = 0.0
	var aura_haste: float = 0.0
	var aura_armor: float = 0.0
	var aura_essence: float = 0.0
	var scale_bonus: float = 0.0
	var drafted_cards: Array[String] = []
	var visual_tags: Dictionary = {} # tag -> true

	func apply_card(card: Dictionary) -> void:
		drafted_cards.append(str(card["id"]))
		var vis: String = str(card.get("visual", ""))
		if vis != "":
			visual_tags[vis] = true
		var eff: Dictionary = card.get("effects", {})
		max_hp_bonus += float(eff.get("max_hp", 0.0))
		max_shield_bonus += float(eff.get("max_shield", 0.0))
		damage_bonus += float(eff.get("damage", 0.0))
		armor_bonus += float(eff.get("armor", 0.0))
		move_speed_bonus += float(eff.get("move_speed", 0.0))
		atk_speed_bonus += float(eff.get("atk_speed", 0.0))
		range_bonus += float(eff.get("range", 0.0))
		splash_bonus += float(eff.get("splash", 0.0))
		chain_count = maxi(chain_count, int(eff.get("chain_count", 0)))
		lifesteal += float(eff.get("lifesteal", 0.0))
		thorns += float(eff.get("thorns", 0.0))
		crit_chance = minf(0.85, crit_chance + float(eff.get("crit_chance", 0.0)))
		hero_slayer += float(eff.get("hero_slayer", 0.0))
		nova_dmg += float(eff.get("nova_dmg", 0.0))
		heal_pulse += float(eff.get("heal_pulse", 0.0))
		martyr_dmg += float(eff.get("martyr_dmg", 0.0))
		aura_haste += float(eff.get("aura_haste", 0.0))
		aura_armor += float(eff.get("aura_armor", 0.0))
		aura_essence += float(eff.get("aura_essence", 0.0))
		scale_bonus = minf(1.1, scale_bonus + float(eff.get("scale", 0.0)))

class UnitData:
	var id: int
	var owner: int
	var team: int
	var kind: String
	var race_id: String = "aetherian"
	var model_key: String = ""
	var rps_role: String = ""
	var tier: int = 1
	var pos: Vector2
	var prev_pos: Vector2
	var vel: Vector2 = Vector2.ZERO
	var facing: float = 0.0
	var radius: float = 0.5
	var hp: float = 100.0
	var max_hp: float = 100.0
	var shield: float = 0.0
	var max_shield: float = 0.0
	var shield_regen_delay: float = 0.0
	var damage: float = 10.0
	var armor: float = 0.0
	var attack_range: float = 1.2
	var attack_cd: float = 1.0
	var attack_timer: float = 0.0
	var move_speed: float = 4.5
	var splash: float = 0.0
	var is_structure: bool = false
	var is_hero: bool = false
	var kill_val: int = 1
	var order: String = "idle"
	var target_id: int = -1
	var target_barricade_id: int = -1
	var target_pos: Vector2 = Vector2.ZERO
	var patrol_origin: Vector2 = Vector2.ZERO
	var order_queue: Array[Dictionary] = []
	var flash_timer: float = 0.0
	var attack_anim: float = 0.0
	var hit_counter: int = 0
	var nova_timer: float = 5.0
	var heal_timer: float = 5.0
	var aura_haste_buff: float = 0.0
	var aura_armor_buff: float = 0.0
	var slow_timer: float = 0.0
	var sear_timer: float = 0.0
	var shred_timer: float = 0.0
	var deity_pulse_timer: float = 4.5
	var is_neutral: bool = false
	var is_elite: bool = false
	var neutral_camp_id: int = -1
	var neutral_aggroed: bool = false
	var home_pos: Vector2 = Vector2.ZERO
	var alive: bool = true

class CreepCampData:
	var id: int
	var site_id: int
	var pos: Vector2
	var tier: String = "small" # small, medium, elite
	var site_type: String = "wilds" # wilds, elite
	var active: bool = false
	var aggroed: bool = false
	var leash_radius: float = 22.0
	var idle_timer: float = 0.0
	var respawn_timer: float = 0.0
	var creep_ids: Array[int] = []

class ProjectileData:
	var id: int
	var owner: int
	var team: int
	var attacker_role: String
	var from_hero: bool = false
	var pos: Vector2
	var prev_pos: Vector2
	var target_pos: Vector2
	var target_id: int
	var speed: float
	var damage: float
	var splash: float
	var color: Color
	var style: String
	var race_id: String = "aetherian"
	var alive: bool = true

class BarricadeData:
	var id: int
	var pos: Vector2
	var radius: float = 3.8
	var yaw: float = 0.0
	var hp: float = 950.0
	var max_hp: float = 950.0
	var armor: float = 1.0
	var flash_timer: float = 0.0
	var model_key: String = ""
	var alive: bool = true

class PlayerData:
	var id: int
	var name: String
	var race_id: String = "aetherian"
	var trait_id: String = "arcane_aegis"
	var hero_skin: String = "monolith"
	var team: int
	var color: Color
	var color_hex: String
	var is_human: bool
	var personality: String
	var alive: bool = true
	var kills: int = 0
	var hero_kills: int = 0
	var structures_razed: int = 0
	var damage_dealt: float = 0.0
	var essence_earned: float = 0.0
	var deaths: int = 0
	var essence: float = 0.0 # Equal footing: 0 Essence at start!
	var tier: int = 1
	var active_line: String = "blade"
	var has_chosen_start: bool = false
	var spawn_timer: float = 0.4
	var mini_spawn_timer: float = 6.0
	var rally_pos: Vector2
	var core_id: int = -1
	var outpost_id: int = -1
	var outpost_pos: Vector2
	var shrine_pos: Vector2
	# Hero Golem state
	var hero_id: int = -1
	var hero_respawn_timer: float = 0.0
	var hero_build: HeroBuild = HeroBuild.new()
	# Roguelike Draft state
	var draft_choices: Array[Dictionary] = []
	var draft_picked: bool = false
	var draft_rerolls_left: int = 1
	var bonus_rerolls: int = 0
	var ai_draft_delay: float = 2.0
	# Base Upgrades & stats
	var upgrades := {"weapons": 0, "plating": 0, "cadence": 0, "outpost": 0}
	var recent_kills: int = 0
	var recent_kill_timer: float = 0.0
	var highest_spree: int = 0
	var unit_count: int = 0
	var ai_decision_timer: float = 3.0
	var ai_line_timer: float = 28.0
	var ai_push_timer: float = 26.0

var rng := RandomNumberGenerator.new()
var ai_rng := RandomNumberGenerator.new()
var map: ArenaMap
var grid: SpatialGrid

var mode: String = "ffa"
var match_queue: String = "casual" # casual, ranked, custom
var map_id: String = "vaelora"
var human_race: String = "aetherian"
var human_hero_skin: String = "monolith"
var difficulty: String = "standard"
var sudden_death_seconds: float = 1800.0
var human_slot: int = 0
var draft_schedule: Array[float] = []
var initial_config: Dictionary = {}
var slot_configs: Array[Dictionary] = []
var eliminated_order: Array[int] = []
var lockstep_turn: int = 0
var is_networked: bool = false
var command_sink: Callable = Callable()
var recorded_commands: Array[Dictionary] = []
var is_replay: bool = false
var is_sandbox: bool = false
var sandbox_freeze_ai: bool = false
var sandbox_auto_spawn: bool = true
var sandbox_god_mode: bool = false

var tick: int = 0
var elapsed_seconds: float = 0.0
var prep_remaining: float = 10.0
var battle_started: bool = false
var sudden_death_active: bool = false
var match_ended: bool = false
var winner_team: int = -1
var home_player_id: int = -1
var home_race_id: String = ""
var first_blood_taken: bool = false

# Synchronized Roguelike Draft state
var draft_active: bool = false
var draft_round: int = 0
var draft_time_remaining: float = 0.0
var next_draft_index: int = 0

var center_owner_id: int = -1
var center_owner_team: int = -1
var center_capturing_team: int = -1
var center_capture_progress: float = 0.0
var center_bonus_timer: float = 14.0

var players: Array[PlayerData] = []
var units: Array[UnitData] = []
var barricades: Array[BarricadeData] = []
var creep_camps: Array[CreepCampData] = []
var projectiles: Array[ProjectileData] = []

var _unit_by_id: Dictionary = {}
var _barricade_by_id: Dictionary = {}
var _camp_by_id: Dictionary = {}
var _wilds_spawn_timer: float = 28.0
var _elite_spawn_timer: float = 55.0
var _initial_camps_spawned: bool = false
var _next_id: int = 1
var _cmd_queue: Array[Dictionary] = []
var _events: Array[Dictionary] = []
var _scratch_neighbors: Array = []
var _last_alert_tick: Dictionary = {}

func _init(config: Dictionary = {}) -> void:
	rng.seed = int(config.get("seed", 1337))
	ai_rng.seed = rng.seed ^ 0x51F15E
	mode = str(config.get("mode", "ffa"))
	match_queue = str(config.get("match_queue", "casual"))
	map_id = str(config.get("map_id", "vaelora"))
	home_player_id = int(config.get("home_player_id", -1))
	home_race_id = str(config.get("home_race_id", ""))
	if home_race_id == "":
		home_race_id = str(RaceRegistry.get_map(map_id).get("race_id", "aetherian"))
	human_race = str(config.get("human_race", "aetherian"))
	human_hero_skin = str(config.get("human_hero_skin", "monolith"))
	difficulty = str(config.get("difficulty", "standard"))
	sudden_death_seconds = float(config.get("sudden_death_seconds", 1800.0))
	human_slot = int(config.get("human_slot", 0))
	prep_remaining = float(config.get("prep_seconds", 10.0))
	battle_started = prep_remaining <= 0.0
	is_replay = bool(config.get("is_replay", false))
	is_networked = bool(config.get("is_networked", false))
	is_sandbox = bool(config.get("is_sandbox", false))
	if is_sandbox:
		sandbox_freeze_ai = bool(config.get("sandbox_freeze_ai", true))
		sandbox_auto_spawn = bool(config.get("sandbox_auto_spawn", false))
		prep_remaining = 0.0
		battle_started = true
		sudden_death_seconds = 0.0

	if config.has("slot_configs"):
		for sc_raw in config["slot_configs"]:
			if sc_raw is Dictionary:
				slot_configs.append((sc_raw as Dictionary).duplicate())

	if config.has("draft_schedule"):
		for t in config["draft_schedule"]:
			draft_schedule.append(float(t))
	else:
		for t in AscensionCards.DRAFT_TIMES:
			draft_schedule.append(float(t))

	initial_config = {
		"seed": rng.seed,
		"mode": mode,
		"match_queue": match_queue,
		"map_id": map_id,
		"home_player_id": home_player_id,
		"home_race_id": home_race_id,
		"human_race": human_race,
		"human_hero_skin": human_hero_skin,
		"difficulty": difficulty,
		"sudden_death_seconds": sudden_death_seconds,
		"human_slot": human_slot,
		"prep_seconds": prep_remaining,
		"is_sandbox": is_sandbox,
		"draft_schedule": draft_schedule.duplicate(),
	}
	if not slot_configs.is_empty():
		initial_config["slot_configs"] = slot_configs.duplicate(true)

	map = ArenaMap.new(map_id)
	grid = SpatialGrid.new()
	_init_players()
	_init_barricades()
	_init_creep_camps()
	if is_sandbox and human_slot < players.size():
		players[human_slot].essence = 5000.0
		players[human_slot].essence_earned = 5000.0
		players[human_slot].has_chosen_start = true

func _team_for_slot(slot: int) -> int:
	if mode == "4v4":
		return 0 if slot < 4 else 1
	if mode == "2v2v2v2":
		return slot / 2
	return slot

func _init_players() -> void:
	var start_lines := ["blade", "hound", "ember", "bolt"]
	var pool := RaceRegistry.get_starter_race_ids()
	var use_slots := slot_configs.size() == 8
	var ai_pool: Array[String] = []
	for rid_s in pool:
		if rid_s != human_race:
			ai_pool.append(rid_s)
	var rot := int(rng.seed % maxi(1, ai_pool.size()))
	var ai_cursor := 0
	for i in range(8):
		var b := map.bases[i]
		var col_spec: Dictionary = FactionData.PLAYER_COLORS[i]
		var is_active := true
		var is_hum := (i == human_slot)
		var rid: String = human_race
		if not is_hum:
			rid = ai_pool[(ai_cursor + rot) % ai_pool.size()] if not ai_pool.is_empty() else "aetherian"
			ai_cursor += 1
		var skin := human_hero_skin if is_hum else "monolith"
		var custom_name := ""

		if use_slots:
			var sc: Dictionary = slot_configs[i]
			is_active = bool(sc.get("active", true))
			is_hum = bool(sc.get("is_human", false))
			rid = str(sc.get("race_id", rid))
			skin = str(sc.get("hero_skin", "monolith"))
			custom_name = str(sc.get("name", ""))

		var r_spec := RaceRegistry.get_race(rid)
		var p := PlayerData.new()
		p.id = i
		p.race_id = rid
		p.trait_id = str(r_spec["trait_id"])
		p.hero_skin = skin
		if custom_name != "":
			p.name = custom_name
		else:
			p.name = "You (%s)" % str(r_spec["short"]) if (i == human_slot) else "%s %s" % [col_spec["name"], str(r_spec["short"])]
		p.team = _team_for_slot(i)
		p.color = col_spec["color"]
		p.color_hex = col_spec["hex"]
		p.is_human = is_hum
		p.alive = is_active
		p.personality = PERSONALITIES[i]
		p.essence = 0.0
		p.active_line = "blade" if is_hum else start_lines[i % 4]
		p.has_chosen_start = false
		p.rally_pos = b["rally_default"]
		p.outpost_pos = b["outpost_pos"]
		p.shrine_pos = b["shrine_pos"]
		p.ai_decision_timer = 1.8 + float(i) * 0.65
		p.ai_line_timer = 26.0 + float(i) * 4.0
		p.ai_push_timer = 24.0 + float(i) * 3.5
		players.append(p)

		if is_active:
			var core := spawn_unit(i, "core", b["core_pos"])
			p.core_id = core.id
			for py_pos in b["pylons"]:
				spawn_unit(i, "pylon", py_pos)

			# Every player awakens their shared Blank-Slate Base Hero Golem beside their Core!
			var hero := spawn_unit(i, "hero_golem", b["spawn_pos"])
			var b_dir: Vector2 = b["dir"]
			hero.facing = atan2(-b_dir.x, -b_dir.y)
			p.hero_id = hero.id

func enqueue_command(cmd: Dictionary) -> void:
	if is_replay:
		return
	if is_networked and command_sink.is_valid():
		command_sink.call(cmd)
		return
	_cmd_queue.append(cmd)

func enqueue_net_command(cmd: Dictionary) -> void:
	_cmd_queue.append(cmd)

func enqueue_replay_command(cmd: Dictionary) -> void:
	_cmd_queue.append(cmd)

func _enqueue_ai_command(cmd: Dictionary) -> void:
	if is_replay:
		return
	_cmd_queue.append(cmd)

func advance_lockstep_turn() -> void:
	lockstep_turn += 1
	if match_ended:
		return
	if draft_active:
		step_draft(SIM_DT)
	else:
		step()

func consume_events() -> Array[Dictionary]:
	if _events.is_empty():
		return []
	var copy := _events.duplicate()
	_events.clear()
	return copy

func get_unit(uid: int) -> UnitData:
	return _unit_by_id.get(uid, null)

func get_next_draft_seconds() -> float:
	if next_draft_index < draft_schedule.size():
		return draft_schedule[next_draft_index]
	return -1.0

func step_draft(real_dt: float) -> void:
	if not draft_active:
		return
	_process_commands()

	# In live matches, AI bots pick their Ascension Card cleanly within 0.8s..2.6s.
	# During deterministic replays, recorded AI picks arrive via enqueue_replay_command!
	if not is_replay:
		for p in players:
			if not p.alive or p.is_human or p.draft_picked:
				continue
			p.ai_draft_delay -= real_dt
			if p.ai_draft_delay <= 0.0:
				var best_idx := _pick_best_ai_card(p)
				_record_draft_cmd({"type": "draft_pick", "player_id": p.id, "card_index": best_idx})
				_apply_draft_pick(p, best_idx)

		draft_time_remaining = maxf(0.0, draft_time_remaining - real_dt)
	else:
		draft_time_remaining = maxf(0.0, draft_time_remaining - real_dt)

	var all_done := true
	for p in players:
		if p.alive and not p.draft_picked:
			all_done = false
			break

	if all_done or (not is_replay and draft_time_remaining <= 0.0):
		# Auto-pick card 0 for anyone who timed out
		for p in players:
			if p.alive and not p.draft_picked and not p.draft_choices.is_empty():
				if not is_replay:
					_record_draft_cmd({"type": "draft_pick", "player_id": p.id, "card_index": 0})
				_apply_draft_pick(p, 0)
		draft_active = false
		_events.append({"type": "draft_ended", "round": draft_round})

func _record_draft_cmd(cmd: Dictionary) -> void:
	if is_replay:
		return
	recorded_commands.append({"tick": tick, "draft": true, "cmd": cmd.duplicate(true)})

func _start_synchronized_draft() -> void:
	draft_active = true
	draft_round += 1
	draft_time_remaining = AscensionCards.DRAFT_PICK_SECONDS
	for p in players:
		if not p.alive:
			p.draft_picked = true
			continue
		p.draft_picked = false
		p.draft_rerolls_left = 1 + p.bonus_rerolls
		p.bonus_rerolls = 0
		p.ai_draft_delay = ai_rng.randf_range(0.8, 2.6)
		p.draft_choices = AscensionCards.roll_four_cards(rng, draft_round, _get_player_luck(p))
	_events.append({"type": "draft_started", "round": draft_round})
	_events.append({
		"type": "announcer", "clip": "draft_started", "player_id": -1,
		"headline": "ASCENSION DRAFT — ROUND %d" % draft_round,
		"subtext": "All combat paused • Pick 1 of 4 Hero Golem Evolutions!",
		"priority": 88,
	})

func _get_player_luck(p: PlayerData) -> float:
	var luck := 0.0
	if center_owner_id == p.id:
		luck += 1.0
	luck += minf(1.2, float(p.kills) / 250.0)
	return luck

func _pick_best_ai_card(p: PlayerData) -> int:
	var best_i := 0
	var best_score := -1.0
	var rarity_val := {"common": 1.0, "rare": 2.2, "epic": 3.8, "mythic": 6.0}
	for i in range(p.draft_choices.size()):
		var c: Dictionary = p.draft_choices[i]
		var sc: float = rarity_val.get(c["rarity"], 1.0) + ai_rng.randf_range(0.0, 0.5)
		if sc > best_score:
			best_score = sc
			best_i = i
	return best_i

func _apply_draft_pick(p: PlayerData, card_idx: int) -> void:
	if p.draft_picked or card_idx < 0 or card_idx >= p.draft_choices.size():
		return
	var card: Dictionary = p.draft_choices[card_idx]
	p.draft_picked = true
	p.hero_build.apply_card(card)
	_sync_hero_stats(p, true)
	_events.append({
		"type": "hero_ascended", "player_id": p.id,
		"card_name": str(card["name"]), "rarity": str(card["rarity"]),
	})

func _sync_hero_stats(p: PlayerData, heal_gain: bool) -> void:
	var hero := get_unit(p.hero_id)
	if hero == null or not hero.alive:
		return
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES["hero_golem"]
	var hb := p.hero_build
	var old_max_hp := hero.max_hp
	var old_max_sh := hero.max_shield
	hero.max_hp = roundf(float(arch["hp"]) + hb.max_hp_bonus)
	hero.max_shield = roundf(float(arch["shield"]) + hb.max_shield_bonus)
	if heal_gain:
		hero.hp = minf(hero.max_hp, hero.hp + maxf(0.0, hero.max_hp - old_max_hp) + 120.0)
		hero.shield = minf(hero.max_shield, hero.shield + maxf(0.0, hero.max_shield - old_max_sh) + 80.0)
	hero.damage = roundf(float(arch["dmg"]) + hb.damage_bonus)
	hero.armor = float(arch["armor"]) + hb.armor_bonus
	hero.move_speed = float(arch["speed"]) + hb.move_speed_bonus
	hero.attack_cd = maxf(0.28, float(arch["cd"]) / (1.0 + hb.atk_speed_bonus))
	hero.attack_range = float(arch["range"]) + hb.range_bonus
	hero.splash = float(arch["splash"]) + hb.splash_bonus
	hero.radius = float(arch["radius"]) * (1.0 + hb.scale_bonus * 0.65)

func step() -> void:
	if match_ended or draft_active:
		return
	tick += 1

	# 10-Second Starting-Unit Selection Prep Phase
	if not battle_started:
		_update_ai_prep()
		_process_commands()
		prep_remaining = maxf(0.0, prep_remaining - SIM_DT)
		if prep_remaining <= 0.0:
			battle_started = true
			for p in players:
				p.has_chosen_start = true
				p.spawn_timer = 0.15
			_events.append({"type": "battle_started"})
			_events.append({
				"type": "announcer", "clip": "battle_begins", "player_id": -1,
				"headline": "BATTLE BEGINS!",
				"subtext": "Base Golems & your Hero Golem are ready for war",
				"priority": 75,
			})
		return

	elapsed_seconds += SIM_DT

	# Trigger Synchronized 4-Card Ascension Draft on Global Clock!
	if next_draft_index < draft_schedule.size() and elapsed_seconds >= draft_schedule[next_draft_index]:
		next_draft_index += 1
		_start_synchronized_draft()
		return

	_update_ai()
	_process_commands()

	# Sudden Death check
	if not sudden_death_active and sudden_death_seconds > 0.0 and elapsed_seconds >= sudden_death_seconds:
		sudden_death_active = true
		_events.append({"type": "sudden_death"})
		_events.append({
			"type": "announcer", "clip": "sudden_death", "player_id": -1,
			"headline": "SUDDEN DEATH", "subtext": "Core shields failing • Center yield doubled!",
			"priority": 95,
		})

	# Rebuild spatial grid & tick player/hero respawn timers
	grid.clear()
	for p in players:
		p.unit_count = 0
		if p.recent_kill_timer > 0.0:
			p.recent_kill_timer -= SIM_DT
			if p.recent_kill_timer <= 0.0:
				p.recent_kills = 0
		if p.alive:
			p.essence += 1.2 * SIM_DT
			p.essence_earned += 1.2 * SIM_DT
			# Hero Golem Respawn Timer (League / WC3 style)
			if p.hero_respawn_timer > 0.0:
				p.hero_respawn_timer = maxf(0.0, p.hero_respawn_timer - SIM_DT)
				if p.hero_respawn_timer <= 0.0:
					var base := map.bases[p.id]
					var hero := spawn_unit(p.id, "hero_golem", base["spawn_pos"])
					var b_dir: Vector2 = base["dir"]
					hero.facing = atan2(-b_dir.x, -b_dir.y)
					p.hero_id = hero.id
					_sync_hero_stats(p, false)
					hero.hp = hero.max_hp
					hero.shield = hero.max_shield
					_events.append({"type": "hero_respawned", "player_id": p.id, "pos": hero.pos})
					if p.id == human_slot:
						_events.append({
							"type": "announcer", "clip": "hero_respawned", "player_id": p.id,
							"headline": "HERO GOLEM AWAKENED!",
							"subtext": "Your Primordial Vessel returns to battle",
							"priority": 60,
						})

	for b in barricades:
		if b.alive and b.flash_timer > 0.0:
			b.flash_timer = maxf(0.0, b.flash_timer - SIM_DT)

	for u in units:
		if not u.alive:
			continue
		u.prev_pos = u.pos
		u.aura_haste_buff = 0.0
		u.aura_armor_buff = 0.0
		if u.flash_timer > 0.0:
			u.flash_timer = maxf(0.0, u.flash_timer - SIM_DT)
		if u.attack_anim > 0.0:
			u.attack_anim = maxf(0.0, u.attack_anim - SIM_DT)
		if u.slow_timer > 0.0:
			u.slow_timer = maxf(0.0, u.slow_timer - SIM_DT)
		if u.sear_timer > 0.0:
			u.sear_timer = maxf(0.0, u.sear_timer - SIM_DT)
		if u.shred_timer > 0.0:
			u.shred_timer = maxf(0.0, u.shred_timer - SIM_DT)
		var has_owner := (u.owner >= 0 and u.owner < players.size())
		if u.max_shield > 0.0 and u.shield < u.max_shield:
			if sudden_death_active and u.kind == "core":
				u.shield = maxf(0.0, u.shield - 25.0 * SIM_DT)
			elif u.shield_regen_delay > 0.0:
				u.shield_regen_delay -= SIM_DT
			else:
				var regen_rate := 0.075 if (has_owner and players[u.owner].trait_id == "arcane_aegis") else 0.05
				u.shield = minf(u.max_shield, u.shield + u.max_shield * regen_rate * SIM_DT)
		elif u.shield_regen_delay > 0.0:
			u.shield_regen_delay -= SIM_DT
		if not u.is_structure and has_owner and players[u.owner].trait_id == "verdant_overgrowth" and u.shield_regen_delay <= 0.0 and u.hp < u.max_hp:
			var regen_mult := 0.55 if u.sear_timer > 0.0 else 1.0
			u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.025 * regen_mult * SIM_DT)
		grid.insert(u)
		if not u.is_structure and not u.is_hero and has_owner:
			players[u.owner].unit_count += 1

	_apply_hero_auras_and_pulses()
	_update_spawners()
	_update_creep_camps()
	_update_center()
	_update_units()
	_update_projectiles()
	_compact_dead()
	_check_victory()

func _apply_hero_auras_and_pulses() -> void:
	for p in players:
		if not p.alive:
			continue
		var hero := get_unit(p.hero_id)
		if hero == null or not hero.alive:
			continue
		var hb := p.hero_build

		# Race Hero Golem Deity Signature Passives
		var d_passive := str(RaceRegistry.get_race(p.race_id).get("deity_passive_id", ""))
		if d_passive == "bastion_protocol":
			grid.query_radius(hero.pos, 12.0, _scratch_neighbors)
			for ally_raw in _scratch_neighbors:
				var ally: UnitData = ally_raw
				if ally.team == hero.team and not ally.is_structure:
					ally.aura_armor_buff = maxf(ally.aura_armor_buff, 2.0)
		elif d_passive == "aegis_pulse":
			hero.deity_pulse_timer -= SIM_DT
			if hero.deity_pulse_timer <= 0.0:
				hero.deity_pulse_timer = 4.5
				grid.query_radius(hero.pos, 11.0, _scratch_neighbors)
				for a_raw in _scratch_neighbors:
					var a: UnitData = a_raw
					if a.team == hero.team and not a.is_structure and a.max_shield > 0.0:
						a.shield = minf(a.max_shield, a.shield + 18.0)

		# Army Commander Auras (Haste & Armor)
		if hb.aura_haste > 0.0 or hb.aura_armor > 0.0:
			grid.query_radius(hero.pos, 13.0, _scratch_neighbors)
			for ally_raw in _scratch_neighbors:
				var ally: UnitData = ally_raw
				if ally.team != hero.team or ally.is_structure:
					continue
				ally.aura_haste_buff = maxf(ally.aura_haste_buff, hb.aura_haste)
				ally.aura_armor_buff = maxf(ally.aura_armor_buff, hb.aura_armor)

		# Auto-trigger Frost / Cataclysm Nova Pulse
		if hb.nova_dmg > 0.0:
			hero.nova_timer -= SIM_DT
			if hero.nova_timer <= 0.0:
				hero.nova_timer = 5.5
				var nova_r := 8.5 if hb.nova_dmg >= 150.0 else 6.2
				var hit_any := false
				grid.query_radius(hero.pos, nova_r, _scratch_neighbors)
				for e_raw in _scratch_neighbors:
					var e: UnitData = e_raw
					if e.team == hero.team:
						continue
					hit_any = true
					_apply_damage(e, hb.nova_dmg, p, hero)
				if hit_any:
					_events.append({
						"type": "hit", "pos": hero.pos,
						"color": Color("#fb923c") if hb.nova_dmg >= 150.0 else Color("#38bdf8"),
						"radius": nova_r, "style": "blast",
					})

		# Auto-trigger Aegis Heal Pulse
		if hb.heal_pulse > 0.0:
			hero.heal_timer -= SIM_DT
			if hero.heal_timer <= 0.0:
				hero.heal_timer = 5.0
				grid.query_radius(hero.pos, 11.0, _scratch_neighbors)
				for a_raw in _scratch_neighbors:
					var a: UnitData = a_raw
					if a.team != hero.team or a.is_structure:
						continue
					a.shield = minf(a.max_shield, a.shield + hb.heal_pulse)
					a.hp = minf(a.max_hp, a.hp + hb.heal_pulse * 0.5)
				_events.append({
					"type": "hit", "pos": hero.pos, "color": Color("#34d399"),
					"radius": 9.5, "style": "blast",
				})

func _apply_order_dict(u: UnitData, od: Dictionary) -> void:
	u.order = str(od.get("order", "idle"))
	u.target_pos = od.get("pos", u.pos)
	u.target_id = int(od.get("target_id", -1))
	u.target_barricade_id = int(od.get("barricade_id", -1))
	u.patrol_origin = od.get("patrol_origin", u.pos)

func _pop_next_order(u: UnitData) -> bool:
	if u.order_queue.is_empty():
		return false
	var next_od: Dictionary = u.order_queue.pop_front()
	_apply_order_dict(u, next_od)
	return true

func _queue_or_apply_order(u: UnitData, od: Dictionary, queue: bool) -> void:
	if queue and u.order != "idle" and u.order != "hold":
		if u.order_queue.size() < 16:
			var q_od := od.duplicate(true)
			if str(q_od.get("order", "")) == "patrol":
				var prev_pos: Vector2 = u.target_pos if u.order_queue.is_empty() else u.order_queue[-1].get("pos", u.pos)
				q_od["patrol_origin"] = prev_pos
			u.order_queue.append(q_od)
	else:
		u.order_queue.clear()
		if str(od.get("order", "")) == "move":
			u.attack_anim = 0.0
		var d := od.duplicate(true)
		if str(d.get("order", "")) == "patrol":
			d["patrol_origin"] = u.pos
		_apply_order_dict(u, d)

func _compute_arrival_slots(center: Vector2, group: Array[UnitData], spacing: float = 1.65) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if group.size() <= 1:
		out.append(map.push_out_of_obstacles(map.clamp_to_arena(center), 0.75, barricades))
		return out
	group.sort_custom(func(a: UnitData, b: UnitData) -> bool:
		if a.is_hero != b.is_hero:
			return a.is_hero
		var da := a.pos.distance_squared_to(center)
		var db := b.pos.distance_squared_to(center)
		if not is_equal_approx(da, db):
			return da < db
		return a.id < b.id
	)
	for i in range(group.size()):
		if i == 0:
			out.append(map.push_out_of_obstacles(map.clamp_to_arena(center), group[i].radius, barricades))
		else:
			var ang := float(i) * 2.39996323
			var rad := spacing * sqrt(float(i)) * 0.65
			var raw_p := map.clamp_to_arena(center + Vector2(cos(ang), sin(ang)) * rad)
			out.append(map.push_out_of_obstacles(raw_p, group[i].radius, barricades))
	return out

func _process_commands() -> void:
	for cmd in _cmd_queue:
		if not is_replay:
			recorded_commands.append({"tick": tick, "draft": draft_active, "cmd": cmd.duplicate(true)})
		var pid: int = cmd.get("player_id", -1)
		if pid < 0 or pid >= players.size():
			continue
		var p := players[pid]
		if not p.alive:
			continue
		var ctype: String = cmd.get("type", "")
		match ctype:
			"peer_dropped":
				p.is_human = false
			"draft_pick":
				if draft_active:
					_apply_draft_pick(p, int(cmd.get("card_index", 0)))
			"draft_reroll":
				if draft_active and not p.draft_picked and p.draft_rerolls_left > 0:
					p.draft_rerolls_left -= 1
					p.draft_choices = AscensionCards.roll_four_cards(rng, draft_round, _get_player_luck(p))
			"set_spawn_line":
				var line: String = cmd.get("line", "blade")
				if FactionData.UNIT_ARCHETYPES.has(line):
					p.active_line = line
					p.has_chosen_start = true
			"set_rally":
				p.rally_pos = map.clamp_to_arena(cmd["pos"])
			"move":
				var tpos := map.clamp_to_arena(cmd["pos"])
				var is_q := bool(cmd.get("queue", false))
				var mv_units: Array[UnitData] = []
				for uid in cmd["unit_ids"]:
					var u := get_unit(uid)
					if u and u.alive and u.owner == pid and not u.is_structure:
						mv_units.append(u)
				var slots := _compute_arrival_slots(tpos, mv_units, 2.45)
				for si in range(mv_units.size()):
					_queue_or_apply_order(mv_units[si], {"order": "move", "pos": slots[si], "target_id": -1}, is_q)
			"attack_move":
				var tpos := map.clamp_to_arena(cmd["pos"])
				var is_q := bool(cmd.get("queue", false))
				var am_units: Array[UnitData] = []
				for uid in cmd["unit_ids"]:
					var u := get_unit(uid)
					if u and u.alive and u.owner == pid and not u.is_structure:
						am_units.append(u)
				var slots := _compute_arrival_slots(tpos, am_units, 2.65)
				for si in range(am_units.size()):
					_queue_or_apply_order(am_units[si], {"order": "attack_move", "pos": slots[si], "target_id": -1}, is_q)
			"attack_unit":
				var target := get_unit(cmd["target_id"])
				var is_q := bool(cmd.get("queue", false))
				if target and target.alive and target.team != p.team:
					for uid in cmd["unit_ids"]:
						var u := get_unit(uid)
						if u and u.alive and u.owner == pid and not u.is_structure:
							_queue_or_apply_order(u, {"order": "attack_unit", "pos": target.pos, "target_id": target.id}, is_q)
			"attack_barricade":
				var bar := get_barricade(int(cmd.get("barricade_id", -1)))
				var is_q := bool(cmd.get("queue", false))
				if bar and bar.alive:
					for uid in cmd["unit_ids"]:
						var u := get_unit(uid)
						if u and u.alive and u.owner == pid and not u.is_structure:
							_queue_or_apply_order(u, {"order": "attack_barricade", "pos": bar.pos, "target_id": -1, "barricade_id": bar.id}, is_q)
			"patrol":
				var tpos := map.clamp_to_arena(cmd["pos"])
				var is_q := bool(cmd.get("queue", false))
				for uid in cmd["unit_ids"]:
					var u := get_unit(uid)
					if u and u.alive and u.owner == pid and not u.is_structure:
						_queue_or_apply_order(u, {"order": "patrol", "pos": tpos, "target_id": -1}, is_q)
			"stop":
				for uid in cmd["unit_ids"]:
					var u := get_unit(uid)
					if u and u.alive and u.owner == pid and not u.is_structure:
						u.order_queue.clear()
						u.order = "idle"
						u.target_id = -1
						u.target_barricade_id = -1
			"hold":
				for uid in cmd["unit_ids"]:
					var u := get_unit(uid)
					if u and u.alive and u.owner == pid and not u.is_structure:
						u.order_queue.clear()
						u.order = "hold"
						u.target_id = -1
						u.target_barricade_id = -1
			"mass_attack":
				var tpos := map.clamp_to_arena(cmd["pos"])
				for u in units:
					if u.alive and u.owner == pid and not u.is_structure:
						u.order_queue.clear()
						u.order = "attack_move"
						u.target_id = -1
						u.target_barricade_id = -1
						u.target_pos = tpos + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
			"buy_upgrade":
				var upg_id: String = cmd.get("upgrade", "")
				var spec := FactionData.get_upgrade_spec(upg_id)
				if spec.is_empty():
					continue
				var lvl: int = p.upgrades[upg_id]
				if lvl >= int(spec["max_lvl"]):
					continue
				var cost := FactionData.get_upgrade_cost(upg_id, lvl)
				if p.essence < float(cost):
					continue
				p.essence -= float(cost)
				p.upgrades[upg_id] = lvl + 1
				if upg_id == "outpost":
					_deploy_or_upgrade_outpost(p)
				elif upg_id == "weapons" or upg_id == "plating":
					_reapply_upgrades(p)
	_cmd_queue.clear()

func _deploy_or_upgrade_outpost(p: PlayerData) -> void:
	var ex := get_unit(p.outpost_id)
	if ex and ex.alive:
		ex.max_hp += 450.0
		ex.hp = minf(ex.max_hp, ex.hp + 450.0)
		ex.max_shield += 250.0
		ex.shield = minf(ex.max_shield, ex.shield + 250.0)
	else:
		var out := spawn_unit(p.id, "mini_factory", p.outpost_pos)
		p.outpost_id = out.id

func _reapply_upgrades(p: PlayerData) -> void:
	var dmg_mult := 1.0 + float(p.upgrades["weapons"]) * 0.14
	var hp_mult := 1.0 + float(p.upgrades["plating"]) * 0.12
	var sh_mult := hp_mult
	var bonus_arm := 0.0
	if p.trait_id == "arcane_aegis":
		sh_mult *= 1.25
	elif p.trait_id == "predatory_frenzy":
		hp_mult *= 1.18
		sh_mult = 0.0
	elif p.trait_id == "fortified_ordnance":
		bonus_arm += 2.0
	elif p.trait_id == "solar_radiance":
		dmg_mult *= 1.12
	elif p.trait_id == "permafrost_hull" or p.trait_id == "tidal_undertow":
		hp_mult *= 1.16 if p.trait_id == "permafrost_hull" else 1.12
		bonus_arm += 1.0 if p.trait_id == "permafrost_hull" else 0.0

	for u in units:
		if not u.alive or u.owner != p.id or u.is_structure or u.is_hero:
			continue
		var arch: Dictionary = FactionData.UNIT_ARCHETYPES[u.kind]
		var t_spec: Dictionary = FactionData.TIER_LADDER[u.tier - 1]
		var new_hp := roundf(float(arch["hp"]) * float(t_spec["hp_mult"]) * hp_mult)
		var new_sh := roundf(float(arch["shield"]) * float(t_spec["hp_mult"]) * sh_mult)
		var ratio := u.hp / maxf(1.0, u.max_hp)
		u.max_hp = new_hp
		u.hp = maxf(1.0, roundf(new_hp * ratio))
		u.max_shield = new_sh
		u.shield = minf(u.shield, new_sh)
		u.armor = float(arch["armor"]) + float(p.upgrades["plating"]) + bonus_arm
		u.damage = roundf(float(arch["dmg"]) * float(t_spec["dmg_mult"]) * dmg_mult)

func _update_spawners() -> void:
	if not sandbox_auto_spawn:
		return
	for p in players:
		if not p.alive:
			continue
		var arch: Dictionary = FactionData.UNIT_ARCHETYPES[p.active_line]
		var cadence := 1.0 + float(p.upgrades["cadence"]) * 0.10
		if p.trait_id == "verdant_overgrowth":
			cadence *= 1.12
		elif p.trait_id == "temporal_surge":
			cadence *= 1.10
		p.spawn_timer -= SIM_DT * cadence
		if p.spawn_timer <= 0.0:
			p.spawn_timer = float(arch["interval"])
			if p.unit_count < MAX_UNITS_PER_PLAYER:
				var base := map.bases[p.id]
				var batch := mini(int(arch["batch"]), MAX_UNITS_PER_PLAYER - p.unit_count)
				for _k in range(batch):
					var jitter := Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.2, 2.2))
					var u := spawn_unit(p.id, p.active_line, base["spawn_pos"] + jitter)
					var r_ang := float(u.id % 12) * 2.39996323
					var r_rad := 2.2 + float((u.id >> 1) % 3) * 1.45
					u.order = "attack_move"
					u.target_pos = map.clamp_to_arena(p.rally_pos + Vector2(cos(r_ang), sin(r_ang)) * r_rad)

		var outpost := get_unit(p.outpost_id)
		if outpost and outpost.alive:
			p.mini_spawn_timer -= SIM_DT * (1.0 + float(p.upgrades["outpost"] - 1) * 0.22)
			if p.mini_spawn_timer <= 0.0:
				p.mini_spawn_timer = 6.4
				if p.unit_count < MAX_UNITS_PER_PLAYER:
					var jitter := Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
					var u := spawn_unit(p.id, p.active_line, outpost.pos + jitter)
					u.order = "attack_move"
					u.target_pos = p.rally_pos

func _update_center() -> void:
	grid.query_radius(Vector2.ZERO, ArenaMap.CENTER_RADIUS, _scratch_neighbors)
	var teams := {}
	for u_raw in _scratch_neighbors:
		var u: UnitData = u_raw
		if u.is_structure or u.is_neutral:
			continue
		if not teams.has(u.team):
			teams[u.team] = u.owner

	if teams.size() == 1:
		var sole_team: int = teams.keys()[0]
		var lead_pid: int = teams[sole_team]
		if center_owner_team != sole_team:
			if center_capturing_team != sole_team:
				center_capturing_team = sole_team
				center_capture_progress = 0.0
			center_capture_progress = minf(1.0, center_capture_progress + SIM_DT * 0.22)
			if center_capture_progress >= 1.0:
				center_owner_team = sole_team
				center_owner_id = lead_pid
				var owner_p := players[lead_pid]
				owner_p.bonus_rerolls = mini(2, owner_p.bonus_rerolls + 1)
				_events.append({"type": "center_captured", "player_id": lead_pid, "team": sole_team})
				_events.append({
					"type": "announcer", "clip": "center_captured", "player_id": lead_pid,
					"headline": "CENTER CITADEL CAPTURED!",
					"subtext": "%s gains +1 Draft Reroll & Higher Card Luck!" % owner_p.name,
					"priority": 65,
				})
	elif teams.is_empty():
		center_capture_progress = maxf(0.0, center_capture_progress - SIM_DT * 0.08)

	if center_owner_id >= 0:
		var owner_p := players[center_owner_id]
		if not owner_p.alive:
			center_owner_id = -1
			center_owner_team = -1
			center_capture_progress = 0.0
			return
		var sd_mult := 2.0 if sudden_death_active else 1.0
		owner_p.essence += 5.5 * sd_mult * SIM_DT
		owner_p.essence_earned += 5.5 * sd_mult * SIM_DT
		center_bonus_timer -= SIM_DT * sd_mult
		if center_bonus_timer <= 0.0:
			center_bonus_timer = 14.0
			if owner_p.unit_count < MAX_UNITS_PER_PLAYER:
				var u := spawn_unit(owner_p.id, owner_p.active_line, Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5)))
				u.order = "attack_move"
				u.target_pos = owner_p.rally_pos

func _update_units() -> void:
	const AGGRO_RANGE := 18.0
	for u in units:
		if not u.alive:
			continue
		var haste := (1.0 + u.aura_haste_buff) * (0.82 if u.slow_timer > 0.0 else 1.0)
		if u.attack_timer > 0.0:
			u.attack_timer = maxf(0.0, u.attack_timer - SIM_DT * haste)

		var target: UnitData = null
		var attacking_bar: BarricadeData = null
		var in_range := false

		if u.order == "attack_barricade":
			var cand_bar := get_barricade(u.target_barricade_id)
			if cand_bar != null and cand_bar.alive:
				attacking_bar = cand_bar
				u.target_id = -1
				var b_delta := cand_bar.pos - u.pos
				var b_edge := b_delta.length() - u.radius - cand_bar.radius
				if b_edge <= u.attack_range + 0.35:
					in_range = true
					u.facing = lerp_angle(u.facing, atan2(b_delta.x, b_delta.y), 0.55)
					if u.attack_timer <= 0.0:
						_perform_barricade_attack(u, cand_bar)
						u.attack_timer = u.attack_cd
						u.attack_anim = 0.62 if u.is_hero else clampf(u.attack_cd * 0.68, 0.36, 0.56)
			else:
				u.target_barricade_id = -1
				if not _pop_next_order(u):
					u.order = "idle"

		if attacking_bar == null:
			if u.target_id > 0:
				var cand := get_unit(u.target_id)
				if cand and cand.alive and cand.team != u.team:
					target = cand
				else:
					u.target_id = -1

			if target == null and u.order != "move" and u.order != "attack_barricade":
				if u.order == "attack_unit":
					if not _pop_next_order(u):
						u.order = "idle"
				if not u.is_neutral or u.neutral_aggroed:
					var search_r := u.attack_range + 1.0 if (u.is_structure or u.order == "hold") else (16.0 if u.is_neutral else maxf(AGGRO_RANGE, u.attack_range + 2.5))
					target = grid.find_nearest_enemy(u.pos, u.team, search_r)
					if target:
						u.target_id = target.id

			if target != null:
				var delta := target.pos - u.pos
				var edge_d := delta.length() - u.radius - target.radius
				if edge_d <= u.attack_range:
					in_range = true
					u.facing = lerp_angle(u.facing, atan2(delta.x, delta.y), 0.55)
					if u.attack_timer <= 0.0:
						_perform_attack(u, target)
						u.attack_timer = u.attack_cd
						u.attack_anim = 0.62 if u.is_hero else clampf(u.attack_cd * 0.68, 0.36, 0.56)
				elif u.is_structure or u.order == "hold":
					u.target_id = -1
					target = null

		if u.is_structure:
			continue

		var desired := Vector2.ZERO
		var wants_move := false
		var throttle := 1.0

		if u.order == "move":
			var d := u.pos.distance_to(u.target_pos)
			if d > 0.75:
				var crowded_arrived := false
				if d < 3.4:
					grid.query_radius(u.pos, u.radius * 2.4, _scratch_neighbors)
					var allies_at_goal := 0
					for o_raw in _scratch_neighbors:
						var o: UnitData = o_raw
						if o.id != u.id and o.team == u.team and not o.is_structure and o.order == "idle":
							allies_at_goal += 1
					if allies_at_goal >= 3:
						crowded_arrived = true
				if crowded_arrived:
					if not _pop_next_order(u):
						u.order = "idle"
				else:
					desired = map.steer_around_pillars(u.pos, u.target_pos, barricades)
					throttle = clampf(d / 1.35, 0.58, 1.0)
					wants_move = true
			else:
				if not _pop_next_order(u):
					u.order = "idle"
		elif attacking_bar != null and not in_range:
			var b_dist := u.pos.distance_to(attacking_bar.pos)
			if b_dist <= attacking_bar.radius + maxf(u.attack_range + 3.0, 7.0):
				desired = (attacking_bar.pos - u.pos).normalized()
			else:
				desired = map.steer_around_pillars(u.pos, attacking_bar.pos, barricades)
			wants_move = true
		elif target != null and not in_range and u.order != "hold":
			desired = map.steer_around_pillars(u.pos, target.pos, barricades)
			var d_to_target := u.pos.distance_to(target.pos)
			if u.attack_range <= 3.0 and d_to_target < 8.5 and d_to_target > u.radius + target.radius + u.attack_range:
				# Smooth continuous melee flank wrap around engaged frontliners without oscillation
				grid.query_radius(u.pos, u.radius * 2.2, _scratch_neighbors)
				var ahead_blocked := false
				for f_raw in _scratch_neighbors:
					var f_u: UnitData = f_raw
					if f_u.id != u.id and f_u.team == u.team and not f_u.is_structure:
						var to_f := f_u.pos - u.pos
						if to_f.length() > 0.01 and to_f.normalized().dot(desired) > 0.35:
							ahead_blocked = true
							break
				if ahead_blocked:
					var perp := Vector2(-desired.y, desired.x) * (1.0 if (u.id % 2 == 0) else -1.0)
					desired = (desired + perp * 0.42).normalized()
			wants_move = true
		elif u.order == "attack_move" and not in_range:
			var d := u.pos.distance_to(u.target_pos)
			if d > 1.35:
				var crowded_am := false
				if d < 4.2:
					grid.query_radius(u.pos, u.radius * 2.4, _scratch_neighbors)
					var am_allies := 0
					for o_raw in _scratch_neighbors:
						var o: UnitData = o_raw
						if o.id != u.id and o.team == u.team and not o.is_structure and o.order == "idle":
							am_allies += 1
					if am_allies >= 3:
						crowded_am = true
				if crowded_am:
					if not _pop_next_order(u):
						u.order = "idle"
				else:
					desired = map.steer_around_pillars(u.pos, u.target_pos, barricades)
					throttle = clampf(d / 1.6, 0.58, 1.0)
					wants_move = true
			else:
				if not _pop_next_order(u):
					u.order = "idle"
		elif u.order == "patrol" and not in_range:
			if u.pos.distance_to(u.target_pos) <= 1.8:
				var tmp := u.patrol_origin
				u.patrol_origin = u.target_pos
				u.target_pos = tmp
			desired = map.steer_around_pillars(u.pos, u.target_pos, barricades)
			wants_move = true

		var sep := Vector2.ZERO
		var slide := Vector2.ZERO
		var is_ranged_mover := (u.attack_range > 3.0 and wants_move)
		grid.query_radius(u.pos, u.radius * 2.5 if is_ranged_mover else u.radius * 2.15, _scratch_neighbors)
		for other_raw in _scratch_neighbors:
			var other: UnitData = other_raw
			if other.id == u.id:
				continue
			var diff: Vector2 = u.pos - other.pos
			var pad := 0.36 if (is_ranged_mover and not other.is_structure) else 0.18
			var min_d: float = u.radius + other.radius + pad
			var d_sq: float = diff.length_squared()
			if d_sq < min_d * min_d:
				var dist: float = sqrt(d_sq)
				var push: float = (min_d - dist) / min_d
				if dist > 0.001:
					var away: Vector2 = diff / dist
					var w: float = 2.4 if other.is_structure else 0.68
					sep += away * (push * w)
					if other.is_structure and wants_move:
						var tang := Vector2(-away.y, away.x)
						if tang.dot(desired) < 0.0:
							tang = -tang
						slide += tang * (push * 0.95)
				else:
					sep += Vector2(float((u.id % 5) - 2) * 0.15, float(((u.id >> 2) % 5) - 2) * 0.15)

		var eff_speed := u.move_speed * (0.82 if u.slow_timer > 0.0 else 1.0)
		var sep_scale := 0.90 if in_range else (1.85 if wants_move else 1.05)
		var move_dir := (desired + slide).normalized() if (wants_move and (desired + slide).length_squared() > 0.001) else desired
		var target_vel := (move_dir * (eff_speed * throttle) if wants_move else Vector2.ZERO) + sep * sep_scale
		if target_vel.length() > eff_speed:
			target_vel = target_vel.normalized() * eff_speed

		var vel_blend := 0.62 if wants_move else 0.76
		u.vel = u.vel.lerp(target_vel, vel_blend)
		var spd := u.vel.length()
		if spd > 0.25:
			u.pos = map.push_out_of_obstacles(u.pos + u.vel * SIM_DT, u.radius, barricades)
			if not in_range and wants_move and move_dir.length_squared() > 0.01:
				u.facing = lerp_angle(u.facing, atan2(move_dir.x, move_dir.y), 0.62)
		else:
			u.vel = Vector2.ZERO

func _perform_attack(attacker: UnitData, target: UnitData) -> void:
	var has_owner := (attacker.owner >= 0 and attacker.owner < players.size())
	var owner_p: PlayerData = players[attacker.owner] if has_owner else null
	var atk_col: Color = owner_p.color if owner_p != null else (Color("#e879f9") if attacker.is_elite else Color("#f59e0b"))
	var atk_race: String = owner_p.race_id if owner_p != null else map_id
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES[attacker.kind]
	var proj_style: String = arch["proj_style"]
	var dmg := attacker.damage

	# Hero Golem Crit, Hero/Core Slayer, 3rd-Hit Seismic Slam & Race Deity Signature Attack Passives!
	var eff_splash := attacker.splash
	var passive_triggered := ""
	var is_hero_slam := false
	if attacker.is_hero and owner_p != null:
		attacker.hit_counter += 1
		var hb := owner_p.hero_build
		var d_passive := str(RaceRegistry.get_race(owner_p.race_id).get("deity_passive_id", ""))
		if hb.crit_chance > 0.0 and rng.randf() < hb.crit_chance:
			dmg *= 2.0
		if hb.hero_slayer > 0.0 and (target.is_hero or target.kind == "core"):
			dmg *= (1.0 + hb.hero_slayer)
		if d_passive == "blood_hunt" and target.hp < target.max_hp * 0.45:
			dmg *= 1.15
			passive_triggered = "blood_hunt"
		elif d_passive == "phase_strike" and target.max_hp >= 220.0:
			dmg *= 1.15
			passive_triggered = "phase_strike"
		elif d_passive == "radiant_flare" and attacker.hit_counter % 4 == 0:
			eff_splash = maxf(eff_splash, 2.2)
			dmg *= 1.40
			passive_triggered = "radiant_flare"
		elif d_passive == "caldera_cleave":
			eff_splash = maxf(eff_splash, 1.8)
			passive_triggered = "caldera_cleave"
		# Every 3rd Hero strike delivers a heavy Seismic Ground-Slam with micro-knockback!
		if attacker.hit_counter % 3 == 0:
			is_hero_slam = true
			dmg *= 1.45
			eff_splash = maxf(eff_splash, 3.6)
			grid.query_radius(target.pos, eff_splash, _scratch_neighbors)
			for kb_raw in _scratch_neighbors:
				var kbu: UnitData = kb_raw
				if kbu.alive and kbu.team != attacker.team and not kbu.is_structure:
					var kb_d := kbu.pos - attacker.pos
					var push_dir := kb_d.normalized() if kb_d.length_squared() > 0.001 else Vector2(sin(attacker.facing), cos(attacker.facing))
					var kb_dist := 0.65 if kbu.is_hero else 1.85
					kbu.pos = map.push_out_of_obstacles(map.clamp_to_arena(kbu.pos + push_dir * kb_dist), kbu.radius, barricades)
					kbu.vel = push_dir * 4.2
		# If Prism Lance gave ranged attacks to Hero, fire glowing plasma bolts!
		if attacker.attack_range >= 3.5:
			proj_style = "plasma"

		# Auto-trigger Chain Lightning bounce on every 3rd hit (or every hit at 5+ chains!)
		if hb.chain_count > 0 and (hb.chain_count >= 5 or attacker.hit_counter % 3 == 0):
			_trigger_chain_lightning(attacker, target, dmg * 0.65, hb.chain_count, owner_p)

	_events.append({
		"type": "attack_fx", "pos": attacker.pos, "target_pos": target.pos,
		"facing": attacker.facing, "color": atk_col,
		"race_id": atk_race, "slot": attacker.kind,
		"is_hero": attacker.is_hero, "is_ranged": proj_style != "",
		"style": proj_style, "splash": eff_splash, "passive_id": passive_triggered,
		"hero_slam": is_hero_slam,
	})
	if is_hero_slam and owner_p != null:
		_events.append({
			"type": "hero_slam", "pos": target.pos, "player_id": owner_p.id,
			"color": owner_p.color, "radius": eff_splash,
		})

	if proj_style != "":
		var proj := ProjectileData.new()
		proj.id = _next_id
		_next_id += 1
		proj.owner = attacker.owner
		proj.team = attacker.team
		proj.attacker_role = attacker.rps_role
		proj.from_hero = attacker.is_hero
		proj.pos = attacker.pos
		proj.prev_pos = attacker.pos
		proj.target_pos = target.pos
		proj.target_id = target.id
		proj.speed = float(arch["proj_speed"]) if float(arch["proj_speed"]) > 0.0 else 26.0
		proj.damage = dmg
		proj.splash = eff_splash
		proj.color = atk_col
		proj.style = proj_style
		proj.race_id = atk_race
		projectiles.append(proj)
	else:
		var rps_mult := FactionData.get_rps_multiplier(attacker.rps_role, target.rps_role)
		if eff_splash > 0.0:
			grid.query_radius(target.pos, eff_splash, _scratch_neighbors)
			for v_raw in _scratch_neighbors:
				var v: UnitData = v_raw
				if v.team == attacker.team:
					continue
				var mult := 1.0 if v.id == target.id else 0.6
				var rm := FactionData.get_rps_multiplier(attacker.rps_role, v.rps_role)
				_apply_damage(v, dmg * mult * rm, owner_p, attacker)
		else:
			_apply_damage(target, dmg * rps_mult, owner_p, attacker)
			if rps_mult > 1.05 and owner_p != null and (owner_p.id == human_slot or target.is_hero):
				_events.append({
					"type": "counter_hit", "pos": target.pos,
					"owner": owner_p.id, "color": owner_p.color,
				})
		_events.append({
			"type": "hit", "pos": target.pos, "color": atk_col,
			"radius": maxf(0.6, eff_splash),
			"style": "blast" if eff_splash >= 1.8 else "spark",
		})

func _trigger_chain_lightning(hero: UnitData, first_target: UnitData, bounce_dmg: float, hops: int, owner_p: PlayerData) -> void:
	var hit_ids := {}
	var cur := first_target
	var prev_pos := hero.pos
	var cur_dmg := bounce_dmg
	for _h in range(hops):
		if cur == null or not cur.alive:
			break
		hit_ids[cur.id] = true
		_apply_damage(cur, cur_dmg, owner_p, hero)
		_events.append({"type": "chain_arc", "from": prev_pos, "to": cur.pos, "color": Color("#38bdf8")})
		_events.append({"type": "hit", "pos": cur.pos, "color": Color("#38bdf8"), "radius": 0.9, "style": "spark"})
		prev_pos = cur.pos
		cur_dmg *= 0.8
		var next_t: UnitData = null
		var best_d := 6.5 * 6.5
		grid.query_radius(prev_pos, 6.5, _scratch_neighbors)
		for cand_raw in _scratch_neighbors:
			var cand: UnitData = cand_raw
			if cand.team == hero.team or hit_ids.has(cand.id):
				continue
			var d_sq := cand.pos.distance_squared_to(prev_pos)
			if d_sq < best_d:
				best_d = d_sq
				next_t = cand
		cur = next_t

func _update_projectiles() -> void:
	for p in projectiles:
		if not p.alive:
			continue
		p.prev_pos = p.pos
		var t_unit := get_unit(p.target_id)
		if t_unit and t_unit.alive:
			p.target_pos = t_unit.pos

		var delta := p.target_pos - p.pos
		var dist := delta.length()
		var step_d := p.speed * SIM_DT
		if dist <= step_d + 0.35:
			p.pos = p.target_pos
			p.alive = false
			var owner_p: PlayerData = players[p.owner] if (p.owner >= 0 and p.owner < players.size()) else null
			var hero_src := get_unit(owner_p.hero_id) if (p.from_hero and owner_p != null) else null
			if p.splash > 0.0:
				grid.query_radius(p.pos, p.splash, _scratch_neighbors)
				for v_raw in _scratch_neighbors:
					var v: UnitData = v_raw
					if v.team == p.team:
						continue
					var d: float = v.pos.distance_to(p.pos)
					var falloff: float = maxf(0.4, 1.0 - d / (p.splash * 1.15))
					var rm := FactionData.get_rps_multiplier(p.attacker_role, v.rps_role)
					_apply_damage(v, p.damage * falloff * rm, owner_p, hero_src)
				_events.append({
					"type": "hit", "pos": p.pos, "color": p.color,
					"radius": p.splash, "style": "blast", "race_id": p.race_id,
				})
			elif t_unit and t_unit.alive:
				var rm := FactionData.get_rps_multiplier(p.attacker_role, t_unit.rps_role)
				_apply_damage(t_unit, p.damage * rm, owner_p, hero_src)
				if rm > 1.05 and owner_p != null and (owner_p.id == human_slot or t_unit.is_hero):
					_events.append({
						"type": "counter_hit", "pos": t_unit.pos,
						"owner": owner_p.id, "color": owner_p.color,
					})
				_events.append({
					"type": "hit", "pos": t_unit.pos, "color": p.color,
					"radius": 0.65, "style": "spark", "race_id": p.race_id,
				})
		else:
			p.pos += (delta / dist) * step_d

func _apply_damage(victim: UnitData, raw_dmg: float, attacker: PlayerData, attacker_unit: UnitData = null) -> void:
	if not victim.alive:
		return
	if sandbox_god_mode and victim.owner == human_slot:
		return
	var eff_raw := raw_dmg
	if attacker != null:
		# Racial Trait Soft Counters
		if attacker.trait_id == "fortified_ordnance" and (victim.is_structure or victim.rps_role == "vanguard"):
			eff_raw *= 1.18
		elif attacker.trait_id == "magma_sunder":
			if victim.shield > 0.0:
				eff_raw *= 1.35
			victim.shred_timer = 3.0
		elif attacker.trait_id == "solar_radiance":
			victim.sear_timer = 3.0
		elif attacker.trait_id == "permafrost_hull" or attacker.trait_id == "tidal_undertow":
			victim.slow_timer = 2.2

	var armor_pen := 2.0 if victim.shred_timer > 0.0 else 0.0
	var eff_armor := maxf(0.0, victim.armor + victim.aura_armor_buff - armor_pen)
	var dmg := maxf(2.0, eff_raw - eff_armor)
	if attacker != null:
		attacker.damage_dealt += dmg
	victim.flash_timer = 0.14
	victim.shield_regen_delay = 4.5
	if victim.is_neutral and victim.neutral_camp_id >= 0 and attacker_unit != null:
		_aggro_camp(victim.neutral_camp_id, attacker_unit)
	if (victim.is_structure or victim.is_hero) and victim.owner >= 0 and tick - int(_last_alert_tick.get(victim.owner, -999)) >= 60:
		_last_alert_tick[victim.owner] = tick
		_events.append({
			"type": "under_attack", "player_id": victim.owner,
			"pos": victim.pos, "is_core": victim.kind == "core", "is_hero": victim.is_hero,
		})

	# Hero Lifesteal + Nocthral Brood Predatory Frenzy / Blood-Hunt Lifesteal
	var heal_cut := 0.55 if (attacker_unit != null and attacker_unit.sear_timer > 0.0) else 1.0
	if attacker_unit != null and attacker_unit.alive and attacker != null:
		if attacker_unit.is_hero:
			var ls := attacker.hero_build.lifesteal
			if str(RaceRegistry.get_race(attacker.race_id).get("deity_passive_id", "")) == "blood_hunt":
				ls += 0.10
			if ls > 0.0:
				attacker_unit.hp = minf(attacker_unit.max_hp, attacker_unit.hp + dmg * ls * heal_cut)
		elif not attacker_unit.is_structure and attacker.trait_id == "predatory_frenzy":
			attacker_unit.hp = minf(attacker_unit.max_hp, attacker_unit.hp + dmg * 0.16 * heal_cut)

	# Hero Thorns Reflect proc
	if victim.is_hero and victim.owner >= 0 and attacker_unit != null and attacker_unit.alive and not attacker_unit.is_structure:
		var vp := players[victim.owner]
		if vp.hero_build.thorns > 0.0:
			var ref_dmg := dmg * vp.hero_build.thorns
			attacker_unit.hp -= ref_dmg
			if attacker_unit.hp <= 0.0:
				attacker_unit.hp = 0.0
				attacker_unit.alive = false
				_on_unit_killed(attacker_unit, vp)

	if victim.shield > 0.0:
		var absorbed := minf(victim.shield, dmg)
		victim.shield -= absorbed
		dmg -= absorbed
	if dmg > 0.0:
		victim.hp -= dmg
	if victim.hp <= 0.0:
		victim.hp = 0.0
		victim.alive = false
		_on_unit_killed(victim, attacker)

func _on_unit_killed(victim: UnitData, killer: PlayerData) -> void:
	if victim.is_neutral:
		var ncol := Color("#e879f9") if victim.is_elite else Color("#f59e0b")
		_events.append({
			"type": "unit_died", "unit_id": victim.id, "pos": victim.pos, "color": ncol,
			"radius": victim.radius, "is_structure": false, "is_hero": victim.is_elite,
			"race_id": map_id, "kind": victim.kind, "model_key": victim.model_key, "facing": victim.facing,
		})
		if killer != null:
			killer.kills += victim.kill_val
			var ness := float(victim.kill_val * 12)
			killer.essence += ness
			killer.essence_earned += ness
			for i in range(FactionData.TIER_LADDER.size() - 1, -1, -1):
				var ts: Dictionary = FactionData.TIER_LADDER[i]
				if killer.kills >= int(ts["kills"]):
					var new_t: int = ts["tier"]
					if new_t > killer.tier:
						killer.tier = new_t
						_reapply_upgrades(killer)
					break
		var camp: CreepCampData = _camp_by_id.get(victim.neutral_camp_id, null)
		if camp != null and camp.active:
			camp.creep_ids.erase(victim.id)
			var any_alive := false
			for cid in camp.creep_ids:
				var cu := get_unit(cid)
				if cu != null and cu.alive:
					any_alive = true
					break
			if not any_alive:
				_on_camp_cleared(camp, killer)
		return

	var vp := players[victim.owner]
	vp.deaths += 1
	_events.append({
		"type": "unit_died", "unit_id": victim.id, "pos": victim.pos, "color": vp.color,
		"radius": victim.radius, "is_structure": victim.is_structure, "is_hero": victim.is_hero,
		"race_id": vp.race_id, "kind": victim.kind, "model_key": victim.model_key, "facing": victim.facing,
	})

	# Volatile Martyrs proc when an ally dies near their Hero Golem!
	if not victim.is_structure and not victim.is_hero and vp.hero_build.martyr_dmg > 0.0:
		var v_hero := get_unit(vp.hero_id)
		if v_hero != null and v_hero.alive and v_hero.pos.distance_to(victim.pos) <= 14.0:
			grid.query_radius(victim.pos, 3.2, _scratch_neighbors)
			for e_raw in _scratch_neighbors:
				var e: UnitData = e_raw
				if e.team != vp.team:
					_apply_damage(e, vp.hero_build.martyr_dmg, vp)
			_events.append({"type": "hit", "pos": victim.pos, "color": Color("#fb923c"), "radius": 3.2, "style": "blast"})

	if killer == null:
		if victim.is_hero:
			vp.hero_id = -1
			vp.hero_respawn_timer = minf(45.0, 15.0 + floorf(elapsed_seconds / 90.0) * 5.0)
			_events.append({"type": "hero_slain", "victim_id": vp.id, "killer_id": -1, "respawn": vp.hero_respawn_timer, "pos": victim.pos})
		return

	killer.kills += victim.kill_val
	var ess_gain := float(victim.kill_val * 10)
	# Sylvanora Living Roots Deity passive: heals nearby allies +22 HP when Deity/nearby unit scores a kill
	if str(RaceRegistry.get_race(killer.race_id).get("deity_passive_id", "")) == "living_roots":
		var kh := get_unit(killer.hero_id)
		if kh != null and kh.alive and kh.pos.distance_to(victim.pos) <= 14.0:
			var healed_any := false
			grid.query_radius(kh.pos, 11.0, _scratch_neighbors)
			for a_raw in _scratch_neighbors:
				var a: UnitData = a_raw
				if a.team == killer.team and not a.is_structure:
					if a.hp < a.max_hp:
						healed_any = true
					a.hp = minf(a.max_hp, a.hp + 22.0)
			if healed_any:
				_events.append({
					"type": "deity_proc", "pos": kh.pos,
					"text": "LIVING ROOTS +22", "color": killer.color,
				})

	# Essence Tithe / Sovereign Command Aura bonus
	if killer.hero_build.aura_essence > 0.0:
		var k_hero := get_unit(killer.hero_id)
		if k_hero != null and k_hero.alive and k_hero.pos.distance_to(victim.pos) <= 16.0:
			ess_gain += killer.hero_build.aura_essence
	killer.essence += ess_gain
	killer.essence_earned += ess_gain

	if victim.is_structure:
		killer.structures_razed += 1

	# Hero Golem Slain -> Big Bounty + Scaling Respawn Timer!
	if victim.is_hero:
		killer.hero_kills += 1
		killer.essence += 140.0
		killer.essence_earned += 140.0
		vp.hero_id = -1
		vp.hero_respawn_timer = minf(45.0, 15.0 + floorf(elapsed_seconds / 90.0) * 5.0)
		_events.append({
			"type": "hero_slain", "victim_id": vp.id, "killer_id": killer.id,
			"respawn": vp.hero_respawn_timer, "pos": victim.pos,
		})
		_events.append({
			"type": "announcer", "clip": "hero_slain", "player_id": killer.id,
			"headline": "HERO GOLEM SLAIN!",
			"subtext": "%s slew %s's Primordial Golem (+140 Essence)" % [killer.name, vp.name],
			"priority": 78,
		})

	if not first_blood_taken and not victim.is_structure:
		first_blood_taken = true
		_events.append({
			"type": "announcer", "clip": "first_blood", "player_id": killer.id,
			"headline": "FIRST BLOOD!", "subtext": "%s draws first blood" % killer.name,
			"priority": 80,
		})

	if not victim.is_structure:
		killer.recent_kills += 1
		killer.recent_kill_timer = 4.2
		if killer.id == human_slot:
			match killer.recent_kills:
				2: _events.append({"type": "announcer", "clip": "double_kill", "player_id": killer.id, "headline": "DOUBLE KILL!", "priority": 30})
				4: _events.append({"type": "announcer", "clip": "multi_kill", "player_id": killer.id, "headline": "MULTI KILL!", "priority": 40})
				7: _events.append({"type": "announcer", "clip": "mega_kill", "player_id": killer.id, "headline": "MEGA KILL!", "priority": 52})
				12: _events.append({"type": "announcer", "clip": "ultra_kill", "player_id": killer.id, "headline": "ULTRA KILL!", "priority": 68})
				20: _events.append({"type": "announcer", "clip": "monster_kill", "player_id": killer.id, "headline": "M-M-MONSTER KILL!", "priority": 85})

	for sp in SPREE_MILESTONES:
		if killer.kills >= int(sp["kills"]) and killer.highest_spree < int(sp["kills"]):
			killer.highest_spree = int(sp["kills"])
			if killer.id == human_slot or int(sp["kills"]) >= 300:
				_events.append({
					"type": "announcer", "clip": sp["clip"], "player_id": killer.id,
					"headline": sp["label"], "subtext": "%s reached %d kills!" % [killer.name, int(sp["kills"])],
					"priority": 62,
				})

	for i in range(FactionData.TIER_LADDER.size() - 1, -1, -1):
		var ts: Dictionary = FactionData.TIER_LADDER[i]
		if killer.kills >= int(ts["kills"]):
			var new_t: int = ts["tier"]
			if new_t > killer.tier:
				killer.tier = new_t
				killer.bonus_rerolls = mini(2, killer.bonus_rerolls + 1)
				_events.append({"type": "tier_up", "player_id": killer.id, "tier": new_t, "title": ts["title"]})
				if killer.id == human_slot:
					_events.append({
						"type": "announcer", "clip": "tier_up", "player_id": killer.id,
						"headline": "TIER %d UNLOCKED!" % new_t,
						"subtext": "%s Constructs online (+1 Draft Reroll)" % ts["title"],
						"priority": 72,
					})
			break

	if victim.kind == "core":
		vp.alive = false
		if not eliminated_order.has(vp.id):
			eliminated_order.append(vp.id)
		killer.essence += 320.0
		_events.append({"type": "core_destroyed", "victim_id": vp.id, "killer_id": killer.id, "pos": victim.pos})
		var is_local := (vp.id == human_slot)
		_events.append({
			"type": "announcer",
			"clip": "defeat" if is_local else "core_destroyed",
			"player_id": killer.id,
			"headline": "YOUR CORE HAS FALLEN" if is_local else "GOLEM CORE DESTROYED!",
			"subtext": "%s eliminated %s (+320 Essence)" % [killer.name, vp.name],
			"priority": 92,
		})
		for u in units:
			if u.alive and u.owner == vp.id and u.is_structure:
				u.alive = false
				_events.append({
					"type": "unit_died", "pos": u.pos, "color": vp.color,
					"radius": u.radius, "is_structure": true, "is_hero": false,
				})

func _update_ai_prep() -> void:
	if is_replay:
		return
	var lines := ["blade", "hound", "ember", "bolt"]
	for p in players:
		if not p.alive or p.is_human or p.has_chosen_start:
			continue
		p.ai_decision_timer -= SIM_DT
		if p.ai_decision_timer <= 0.0:
			var pick: String = lines[ai_rng.randi() % 4]
			if p.personality == "rusher" and ai_rng.randf() < 0.6:
				pick = "hound" if ai_rng.randf() < 0.5 else "blade"
			elif p.personality == "center_lord" and ai_rng.randf() < 0.6:
				pick = "ember" if ai_rng.randf() < 0.5 else "blade"
			_enqueue_ai_command({"type": "set_spawn_line", "player_id": p.id, "line": pick})
			p.ai_decision_timer = 3.0

func _get_rps_counter_line(enemy_line: String) -> String:
	match enemy_line:
		"blade":
			return "bolt"
		"hound":
			return "blade" if ai_rng.randf() < 0.5 else "ember"
		"ember":
			return "bolt"
		"bolt":
			return "hound"
	return "blade"

func _update_ai() -> void:
	if is_replay or sandbox_freeze_ai:
		return
	var tempo := 0.78 if difficulty == "brutal" else (1.65 if difficulty == "relaxed" else 1.0)
	var lines := ["blade", "hound", "ember", "bolt"]
	for p in players:
		if not p.alive or p.is_human:
			continue
		p.ai_decision_timer -= SIM_DT
		p.ai_line_timer -= SIM_DT
		p.ai_push_timer -= SIM_DT

		if p.ai_line_timer <= 0.0:
			p.ai_line_timer = ai_rng.randf_range(22.0, 38.0) * tempo
			var pick: String = lines[ai_rng.randi() % 4]
			# Smart AI RPS Counter-Switching against the strongest enemy threat!
			if difficulty != "relaxed":
				var top_enemy: PlayerData = null
				var top_score := -1
				for other in players:
					if other.alive and other.team != p.team:
						var sc := other.kills * 2 + other.unit_count
						if sc > top_score:
							top_score = sc
							top_enemy = other
				if top_enemy != null and ai_rng.randf() < (0.78 if difficulty == "brutal" else 0.65):
					pick = _get_rps_counter_line(top_enemy.active_line)
			if pick != p.active_line:
				_enqueue_ai_command({"type": "set_spawn_line", "player_id": p.id, "line": pick})

		if p.ai_decision_timer <= 0.0:
			p.ai_decision_timer = ai_rng.randf_range(2.6, 4.5) * tempo
			var order := ["weapons", "plating", "cadence", "outpost"]
			if p.personality == "rusher":
				order = ["cadence", "weapons", "outpost", "plating"]
			elif p.personality == "center_lord":
				order = ["plating", "weapons", "outpost", "cadence"]
			for uid in order:
				var spec := FactionData.get_upgrade_spec(uid)
				var lvl: int = p.upgrades[uid]
				if lvl >= int(spec["max_lvl"]):
					continue
				if p.essence >= float(FactionData.get_upgrade_cost(uid, lvl)):
					_enqueue_ai_command({"type": "buy_upgrade", "player_id": p.id, "upgrade": uid})
					break

		if p.ai_push_timer <= 0.0:
			p.ai_push_timer = ai_rng.randf_range(14.0, 24.0) * tempo
			var my_core_pos: Vector2 = map.bases[p.id]["core_pos"]
			var threat: UnitData = null
			for u in units:
				if u.alive and u.team != p.team and not u.is_structure:
					if u.pos.distance_squared_to(my_core_pos) < 22.0 * 22.0:
						threat = u
						break
			if threat != null:
				_enqueue_ai_command({"type": "mass_attack", "player_id": p.id, "pos": threat.pos})
				continue

			if p.unit_count < 10:
				continue
			var enemies: Array[PlayerData] = []
			for other in players:
				if other.alive and other.team != p.team:
					enemies.append(other)
			if enemies.is_empty():
				continue

			var center_chance := 0.72 if p.personality == "center_lord" else (0.35 if p.personality == "rusher" else 0.55)
			if ai_rng.randf() < center_chance:
				_enqueue_ai_command({
					"type": "mass_attack", "player_id": p.id,
					"pos": Vector2(ai_rng.randf_range(-6.0, 6.0), ai_rng.randf_range(-6.0, 6.0)),
				})
			elif p.unit_count >= 16:
				var tgt := enemies[ai_rng.randi() % enemies.size()]
				_enqueue_ai_command({
					"type": "mass_attack", "player_id": p.id,
					"pos": map.bases[tgt.id]["core_pos"],
				})

func _compact_dead() -> void:
	var alive_u: Array[UnitData] = []
	for u in units:
		if u.alive:
			alive_u.append(u)
		else:
			_unit_by_id.erase(u.id)
	units = alive_u

	var alive_p: Array[ProjectileData] = []
	for p in projectiles:
		if p.alive:
			alive_p.append(p)
	projectiles = alive_p

func _check_victory() -> void:
	if is_sandbox:
		return
	var alive_teams := {}
	for p in players:
		if p.alive:
			alive_teams[p.team] = true
	if alive_teams.size() <= 1:
		match_ended = true
		winner_team = alive_teams.keys()[0] if alive_teams.size() == 1 else -1
		var human := players[human_slot]
		var won := (human.team == winner_team)
		_events.append({"type": "match_ended", "winner_team": winner_team})
		_events.append({
			"type": "announcer", "clip": "victory" if won else "defeat",
			"player_id": human_slot,
			"headline": "VICTORY!" if won else "DEFEAT",
			"subtext": "Total Golem Domination" if won else "Your Core has fallen",
			"priority": 100,
		})

func get_victory_summary() -> Dictionary:
	var best_p: PlayerData = null
	for p in players:
		if p.team == winner_team:
			if best_p == null or (p.alive and not best_p.alive) or (p.alive == best_p.alive and p.kills > best_p.kills):
				best_p = p
	if best_p == null and not players.is_empty():
		best_p = players[human_slot]
	var w_pid := best_p.id if best_p != null else 0
	var w_rid := best_p.race_id if best_p != null else "aetherian"
	var w_spec := RaceRegistry.get_race(w_rid)
	var w_rname := str(w_spec.get("name", "The Aetherian Conclave"))
	var w_deity := str(w_spec.get("deity_name", "Primordial Deity")).split(",")[0]
	var w_col: Color = best_p.color if best_p != null else Color("#38bdf8")
	var m_spec := RaceRegistry.get_map(map_id)
	var planet := str(m_spec.get("planet", "Vaelora"))
	var is_defended := false
	if home_player_id >= 0 and home_player_id < players.size():
		is_defended = (players[home_player_id].team == winner_team)
	else:
		is_defended = (w_rid == home_race_id)
	var verb := "HAS DEFENDED" if is_defended else "HAS TAKEN OVER"
	return {
		"winner_pid": w_pid,
		"winner_name": best_p.name if best_p != null else "Commander",
		"winner_race_id": w_rid,
		"winner_race_name": w_rname,
		"winner_deity_name": w_deity,
		"winner_color": w_col,
		"home_player_id": home_player_id,
		"home_race_id": home_race_id,
		"home_planet": planet,
		"is_defended": is_defended,
		"conquest_headline": "%s %s %s" % [w_rname.to_upper(), verb, planet.to_upper()],
		"conquest_verb": verb,
	}

func get_player_placement(pid: int) -> int:
	if pid < 0 or pid >= players.size():
		return 8
	var p := players[pid]
	if p.alive or (match_ended and p.team == winner_team):
		return 1
	var active_cnt := 0
	for i in range(8):
		if slot_configs.size() == 8:
			if bool(slot_configs[i].get("active", true)):
				active_cnt += 1
		else:
			active_cnt += 1
	var idx := eliminated_order.find(pid)
	if idx >= 0:
		return clampi(active_cnt - idx, 1, active_cnt)
	return clampi(active_cnt, 1, 8)

func compute_state_hash() -> int:
	var h: int = 216613626
	h = (h * 1664525 + tick) & 0x7FFFFFFF
	h = (h * 1664525 + draft_round * 7 + (1 if draft_active else 0)) & 0x7FFFFFFF
	h = (h * 1664525 + units.size()) & 0x7FFFFFFF
	for p in players:
		h = (h * 1664525 + p.kills * 13 + int(roundf(p.essence * 10.0))) & 0x7FFFFFFF
		h = (h * 1664525 + p.hero_build.drafted_cards.size() * 31) & 0x7FFFFFFF
	for u in units:
		if not u.alive:
			continue
		h = (h * 1664525 + u.id) & 0x7FFFFFFF
		h = (h * 1664525 + int(roundf(u.pos.x * 20.0))) & 0x7FFFFFFF
		h = (h * 1664525 + int(roundf(u.pos.y * 20.0))) & 0x7FFFFFFF
		h = (h * 1664525 + int(roundf(u.hp))) & 0x7FFFFFFF
	for b in barricades:
		h = (h * 1664525 + b.id * 17 + (1 if b.alive else 0)) & 0x7FFFFFFF
		h = (h * 1664525 + int(roundf(b.hp))) & 0x7FFFFFFF
	for c in creep_camps:
		h = (h * 1664525 + c.id * 23 + (1 if c.active else 0)) & 0x7FFFFFFF
	return h

func _init_creep_camps() -> void:
	creep_camps.clear()
	_camp_by_id.clear()
	for site in map.creep_sites:
		var c := CreepCampData.new()
		c.id = creep_camps.size() + 1
		c.site_id = int(site["id"])
		c.pos = site["pos"]
		c.site_type = str(site["tier"])
		c.tier = "elite" if c.site_type == "elite" else "small"
		c.leash_radius = 26.0 if c.site_type == "elite" else 22.0
		c.active = false
		c.aggroed = false
		creep_camps.append(c)
		_camp_by_id[c.id] = c

func _spawn_neutral_creep(camp: CreepCampData, kind: String, pos: Vector2, stat_scale: float = 1.0) -> UnitData:
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES[kind]
	var u := UnitData.new()
	u.id = _next_id
	_next_id += 1
	u.owner = -1
	u.team = NEUTRAL_TEAM
	u.kind = kind
	u.race_id = map_id
	var is_el := (kind == "creep_elite")
	u.model_key = "creep_%s_%s" % [map_id, "elite" if is_el else "small"]
	u.rps_role = str(arch.get("rps_role", ""))
	u.tier = 3 if is_el else (2 if stat_scale > 1.1 else 1)
	u.pos = map.push_out_of_obstacles(pos, float(arch["radius"]), barricades)
	u.prev_pos = u.pos
	u.home_pos = u.pos
	u.facing = atan2(-camp.pos.x, -camp.pos.y)
	u.radius = float(arch["radius"])
	u.max_hp = roundf(float(arch["hp"]) * stat_scale)
	u.hp = u.max_hp
	u.max_shield = roundf(float(arch["shield"]) * stat_scale)
	u.shield = u.max_shield
	u.damage = roundf(float(arch["dmg"]) * stat_scale)
	u.armor = float(arch["armor"])
	u.attack_range = float(arch["range"])
	u.attack_cd = float(arch["cd"])
	u.move_speed = float(arch["speed"])
	u.splash = float(arch["splash"])
	u.is_structure = false
	u.is_hero = false
	u.is_neutral = true
	u.is_elite = is_el
	u.neutral_camp_id = camp.id
	u.neutral_aggroed = false
	u.kill_val = int(arch["kill_val"])
	units.append(u)
	_unit_by_id[u.id] = u
	return u

func _spawn_camp_units(camp: CreepCampData, camp_tier: String) -> void:
	camp.creep_ids.clear()
	camp.tier = camp_tier
	camp.active = true
	camp.aggroed = false
	camp.idle_timer = 0.0
	if camp_tier == "elite":
		var boss := _spawn_neutral_creep(camp, "creep_elite", camp.pos, 1.0 + floorf(elapsed_seconds / 180.0) * 0.25)
		camp.creep_ids.append(boss.id)
		for side: float in [-1.0, 1.0]:
			var esc := _spawn_neutral_creep(camp, "creep_small", camp.pos + Vector2(3.4 * side, 2.2), 1.25)
			camp.creep_ids.append(esc.id)
		_events.append({
			"type": "elite_spawned", "pos": camp.pos, "camp_id": camp.id,
		})
		_events.append({
			"type": "announcer", "clip": "center_captured", "player_id": -1,
			"headline": "ELITE RELIC GUARDIAN!",
			"subtext": "Mid-Ring Guardian awakened • Slay it for an instant Hero Relic!",
			"priority": 68,
		})
	else:
		var cnt := 4 if camp_tier == "medium" else 3
		var sc := (1.30 if camp_tier == "medium" else 1.0) + floorf(elapsed_seconds / 240.0) * 0.18
		for k in range(cnt):
			var ang := float(k) * (TAU / float(cnt))
			var off := Vector2(cos(ang), sin(ang)) * 2.8
			var cr := _spawn_neutral_creep(camp, "creep_small", camp.pos + off, sc)
			camp.creep_ids.append(cr.id)

func _aggro_camp(camp_id: int, attacker_unit: UnitData) -> void:
	var camp: CreepCampData = _camp_by_id.get(camp_id, null)
	if camp == null or not camp.active:
		return
	camp.aggroed = true
	camp.idle_timer = 0.0
	for cid in camp.creep_ids:
		var cu := get_unit(cid)
		if cu != null and cu.alive:
			cu.neutral_aggroed = true
			if cu.target_id < 0 and attacker_unit != null and attacker_unit.alive and attacker_unit.team != NEUTRAL_TEAM:
				cu.target_id = attacker_unit.id

func _on_camp_cleared(camp: CreepCampData, killer: PlayerData) -> void:
	camp.active = false
	camp.aggroed = false
	camp.idle_timer = 0.0
	camp.creep_ids.clear()
	if killer == null or not killer.alive:
		return
	var is_el := (camp.tier == "elite")
	var ess_bounty := 260.0 if is_el else (155.0 if camp.tier == "medium" else 95.0)
	killer.essence += ess_bounty
	killer.essence_earned += ess_bounty
	killer.kills += (10 if is_el else (5 if camp.tier == "medium" else 3))

	if is_el:
		var cards := AscensionCards.roll_four_cards(rng, maxi(1, draft_round + 1), _get_player_luck(killer))
		if not cards.is_empty():
			var bonus_card: Dictionary = cards[0]
			killer.hero_build.apply_card(bonus_card)
			_sync_hero_stats(killer, true)
			_events.append({
				"type": "elite_slain", "pos": camp.pos, "player_id": killer.id,
				"color": killer.color, "card_name": str(bonus_card["name"]),
			})
			_events.append({
				"type": "announcer", "clip": "deity_ascension", "player_id": killer.id,
				"headline": "ELITE RELIC CLAIMED!",
				"subtext": "%s claimed +%d Essence & %s" % [killer.name, int(ess_bounty), str(bonus_card["name"])],
				"priority": 72,
			})
	else:
		var hp_g := 60.0 if camp.tier == "medium" else 35.0
		var dmg_g := 7.0 if camp.tier == "medium" else 4.0
		killer.hero_build.max_hp_bonus += hp_g
		killer.hero_build.damage_bonus += dmg_g
		_sync_hero_stats(killer, true)
		_events.append({
			"type": "camp_cleared", "pos": camp.pos, "player_id": killer.id,
			"color": killer.color, "essence": int(ess_bounty), "tier": camp.tier,
		})

func _update_creep_camps() -> void:
	if not battle_started:
		return
	if not _initial_camps_spawned:
		_initial_camps_spawned = true
		var wilds_list: Array[CreepCampData] = []
		for c in creep_camps:
			if c.site_type == "wilds":
				wilds_list.append(c)
		# Shuffle deterministically and populate 4 random starting Wilds camps
		for idx in range(wilds_list.size() - 1, 0, -1):
			var sw := rng.randi_range(0, idx)
			var tmp := wilds_list[idx]
			wilds_list[idx] = wilds_list[sw]
			wilds_list[sw] = tmp
		for k in range(mini(4, wilds_list.size())):
			_spawn_camp_units(wilds_list[k], "medium" if k == 0 else "small")

	var active_wilds := 0
	var active_elite := 0
	var free_wilds: Array[CreepCampData] = []
	var free_elite: Array[CreepCampData] = []
	for c in creep_camps:
		if c.site_type == "elite":
			if c.active:
				active_elite += 1
			else:
				free_elite.append(c)
		else:
			if c.active:
				active_wilds += 1
			else:
				free_wilds.append(c)

		if c.active and c.aggroed:
			var max_dist := 0.0
			for cid in c.creep_ids:
				var cu := get_unit(cid)
				if cu != null and cu.alive:
					max_dist = maxf(max_dist, cu.pos.distance_to(c.pos))
			grid.query_radius(c.pos, c.leash_radius, _scratch_neighbors)
			var hostiles_near := false
			for nu_raw in _scratch_neighbors:
				var nu: UnitData = nu_raw
				if nu.alive and not nu.is_neutral and not nu.is_structure:
					hostiles_near = true
					break
			if not hostiles_near:
				c.idle_timer += SIM_DT
			else:
				c.idle_timer = 0.0
			if max_dist > c.leash_radius or c.idle_timer >= 3.2:
				c.aggroed = false
				c.idle_timer = 0.0
				for cid in c.creep_ids:
					var cu := get_unit(cid)
					if cu != null and cu.alive:
						cu.neutral_aggroed = false
						cu.target_id = -1
						cu.order = "move"
						cu.target_pos = cu.home_pos
		elif c.active and not c.aggroed:
			for cid in c.creep_ids:
				var cu := get_unit(cid)
				if cu != null and cu.alive and cu.hp < cu.max_hp:
					cu.hp = minf(cu.max_hp, cu.hp + cu.max_hp * 0.16 * SIM_DT)
					cu.shield = minf(cu.max_shield, cu.shield + cu.max_shield * 0.16 * SIM_DT)

	_wilds_spawn_timer -= SIM_DT
	if _wilds_spawn_timer <= 0.0:
		_wilds_spawn_timer = rng.randf_range(28.0, 38.0)
		if active_wilds < 6 and not free_wilds.is_empty():
			var pick := free_wilds[rng.randi_range(0, free_wilds.size() - 1)]
			var tier_roll := "medium" if (elapsed_seconds >= 90.0 and rng.randf() < 0.45) else "small"
			_spawn_camp_units(pick, tier_roll)

	_elite_spawn_timer -= SIM_DT
	if _elite_spawn_timer <= 0.0:
		_elite_spawn_timer = 75.0
		if active_elite == 0 and not free_elite.is_empty():
			var epick := free_elite[rng.randi_range(0, free_elite.size() - 1)]
			_spawn_camp_units(epick, "elite")

func _init_barricades() -> void:
	barricades.clear()
	_barricade_by_id.clear()
	for sp in map.barricade_spawns:
		var b := BarricadeData.new()
		b.id = _next_id
		_next_id += 1
		b.pos = sp.get("pos", Vector2.ZERO)
		b.radius = float(sp.get("radius", ArenaMap.BARRICADE_RADIUS))
		b.yaw = float(sp.get("yaw", 0.0))
		b.max_hp = 950.0
		b.hp = b.max_hp
		b.armor = 1.0
		b.model_key = "barricade_%s" % map_id
		b.alive = true
		barricades.append(b)
		_barricade_by_id[b.id] = b

func get_barricade(bid: int) -> BarricadeData:
	return _barricade_by_id.get(bid, null)

func _perform_barricade_attack(attacker: UnitData, bar: BarricadeData) -> void:
	if not bar.alive:
		return
	var owner_p := players[attacker.owner]
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES[attacker.kind]
	var proj_style: String = str(arch.get("proj_style", ""))
	if attacker.is_hero and attacker.attack_range >= 3.5:
		proj_style = "plasma"
	_events.append({
		"type": "attack_fx", "pos": attacker.pos, "target_pos": bar.pos,
		"facing": attacker.facing, "color": owner_p.color,
		"race_id": owner_p.race_id, "slot": attacker.kind,
		"is_hero": attacker.is_hero, "is_ranged": proj_style != "",
		"style": proj_style, "splash": 0.0, "passive_id": "",
	})
	var eff := maxf(2.0, attacker.damage - bar.armor)
	bar.hp -= eff
	bar.flash_timer = 0.14
	_events.append({
		"type": "hit", "pos": bar.pos + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9)),
		"color": Color("#fb923c"), "radius": 1.15, "style": "spark",
	})
	if bar.hp <= 0.0:
		bar.hp = 0.0
		bar.alive = false
		_events.append({
			"type": "barricade_destroyed", "barricade_id": bar.id,
			"pos": bar.pos, "radius": bar.radius, "yaw": bar.yaw, "model_key": bar.model_key,
		})
		_events.append({
			"type": "hit", "pos": bar.pos,
			"color": Color("#fb923c"), "radius": bar.radius * 1.4, "style": "blast",
		})

func spawn_unit(owner_id: int, kind: String, pos: Vector2) -> UnitData:
	var p := players[owner_id]
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES[kind]
	var t_spec: Dictionary = FactionData.TIER_LADDER[p.tier - 1]
	var is_struct: bool = arch["structure"]
	var is_hero: bool = bool(arch.get("is_hero", false))
	var dmg_mult := 1.0 if (is_struct or is_hero) else float(t_spec["dmg_mult"]) * (1.0 + float(p.upgrades["weapons"]) * 0.14)
	var hp_mult := 1.0 if (is_struct or is_hero) else float(t_spec["hp_mult"]) * (1.0 + float(p.upgrades["plating"]) * 0.12)
	var sh_mult := hp_mult
	var spd_mult := 1.0
	var cd_mult := 1.0
	var bonus_arm := 0.0

	if not is_struct and not is_hero:
		match p.trait_id:
			"arcane_aegis":
				sh_mult *= 1.25
			"predatory_frenzy":
				hp_mult *= 1.18
				sh_mult = 0.0
				spd_mult *= 1.14
			"fortified_ordnance":
				bonus_arm += 2.0
			"solar_radiance":
				dmg_mult *= 1.12
			"permafrost_hull":
				hp_mult *= 1.16
				bonus_arm += 1.0
			"entropy_rush":
				cd_mult *= 0.87
				spd_mult *= 1.08
			"verdant_overgrowth":
				hp_mult *= 1.06
			"temporal_surge":
				cd_mult *= 0.90

	var u := UnitData.new()
	u.id = _next_id
	_next_id += 1
	u.owner = owner_id
	u.team = p.team
	u.kind = kind
	u.race_id = p.race_id
	if is_hero:
		u.model_key = str(RaceRegistry.get_race(p.race_id).get("deity_model", "hero_golem"))
	elif is_struct:
		u.model_key = str(RaceRegistry.get_structure_spec(p.race_id, kind).get("model", kind))
	else:
		u.model_key = str(RaceRegistry.get_unit_spec(p.race_id, kind).get("model", kind))
	u.rps_role = str(arch.get("rps_role", ""))
	u.tier = p.tier
	u.pos = map.push_out_of_obstacles(pos, float(arch["radius"]))
	u.prev_pos = u.pos
	u.facing = atan2(-u.pos.x, -u.pos.y)
	u.radius = float(arch["radius"]) * (1.0 if (is_struct or is_hero) else minf(1.25, float(t_spec["scale"])))
	u.max_hp = roundf(float(arch["hp"]) * hp_mult)
	u.hp = u.max_hp
	u.max_shield = roundf(float(arch["shield"]) * sh_mult)
	u.shield = u.max_shield
	u.damage = roundf(float(arch["dmg"]) * dmg_mult)
	u.armor = float(arch["armor"]) + (0.0 if (is_struct or is_hero) else float(p.upgrades["plating"]) + bonus_arm)
	u.attack_range = float(arch["range"])
	u.attack_cd = float(arch["cd"]) * cd_mult
	u.move_speed = float(arch["speed"]) * spd_mult
	u.splash = float(arch["splash"])
	u.is_structure = is_struct
	u.is_hero = is_hero
	u.kill_val = int(arch["kill_val"])

	units.append(u)
	_unit_by_id[u.id] = u
	return u

# ------------------------------------------------------------------------------
# Dev Testing Sandbox Utilities
# ------------------------------------------------------------------------------

func sandbox_spawn_batch(owner_id: int, kind: String, world_pos: Vector2, count: int = 1, override_race: String = "") -> Array[UnitData]:
	var spawned: Array[UnitData] = []
	var n := clampi(count, 1, 25)
	var arch_key := kind if FactionData.UNIT_ARCHETYPES.has(kind) else "blade"
	var arch: Dictionary = FactionData.UNIT_ARCHETYPES[arch_key]
	for i in range(n):
		var ang := float(i) * 2.39996323
		var rad := 0.0 if n == 1 else (1.45 + sqrt(float(i)) * 1.45)
		var off := Vector2(cos(ang), sin(ang)) * rad
		var p_clamped := map.push_out_of_obstacles(world_pos + off, float(arch["radius"]), barricades)
		if arch_key == "creep_small" or arch_key == "creep_elite":
			var is_el := (arch_key == "creep_elite")
			var u := UnitData.new()
			u.id = _next_id
			_next_id += 1
			u.owner = -1
			u.team = NEUTRAL_TEAM
			u.kind = arch_key
			u.race_id = map_id
			u.model_key = "creep_%s_%s" % [map_id, "elite" if is_el else "small"]
			u.rps_role = str(arch.get("rps_role", ""))
			u.tier = 3 if is_el else 2
			u.pos = p_clamped
			u.prev_pos = p_clamped
			u.home_pos = p_clamped
			u.facing = atan2(-p_clamped.x, -p_clamped.y)
			u.radius = float(arch["radius"])
			u.max_hp = float(arch["hp"])
			u.hp = u.max_hp
			u.max_shield = float(arch["shield"])
			u.shield = u.max_shield
			u.damage = float(arch["dmg"])
			u.armor = float(arch["armor"])
			u.attack_range = float(arch["range"])
			u.attack_cd = float(arch["cd"])
			u.move_speed = float(arch["speed"])
			u.splash = float(arch["splash"])
			u.is_structure = false
			u.is_hero = false
			u.is_neutral = true
			u.is_elite = is_el
			u.neutral_camp_id = -1
			u.neutral_aggroed = false
			u.kill_val = int(arch["kill_val"])
			units.append(u)
			_unit_by_id[u.id] = u
			spawned.append(u)
		else:
			var oid := clampi(owner_id, 0, players.size() - 1)
			var u := spawn_unit(oid, arch_key, p_clamped)
			if override_race != "":
				u.race_id = override_race
				if u.is_hero:
					u.model_key = str(RaceRegistry.get_race(override_race).get("deity_model", "hero_golem"))
				else:
					u.model_key = str(RaceRegistry.get_unit_spec(override_race, arch_key).get("model", arch_key))
			if oid != human_slot and not u.is_structure:
				u.order = "hold"
				u.target_pos = u.pos
			spawned.append(u)
	return spawned

func sandbox_clear_units(scope: String = "all") -> void:
	for u in units:
		if not u.alive or u.is_structure:
			continue
		if u.is_hero and u.owner == human_slot and scope != "all_incl_hero":
			continue
		match scope:
			"all", "all_incl_hero":
				u.alive = false
			"enemies":
				if u.owner >= 0 and players[u.owner].team != players[human_slot].team:
					u.alive = false
			"own":
				if u.owner == human_slot:
					u.alive = false
			"neutrals":
				if u.is_neutral or u.owner < 0:
					u.alive = false
	for c in creep_camps:
		if c.active:
			var any_alive := false
			for cid in c.creep_ids:
				var cu := get_unit(cid)
				if cu != null and cu.alive:
					any_alive = true
					break
			if not any_alive:
				c.active = false
				c.aggroed = false
	_compact_dead()

func sandbox_set_tier(player_id: int, new_tier: int) -> void:
	if player_id < 0 or player_id >= players.size():
		return
	var p := players[player_id]
	p.tier = clampi(new_tier, 1, FactionData.TIER_LADDER.size())
	_reapply_upgrades(p)
	_sync_hero_stats(p, true)

func sandbox_add_essence(player_id: int, amount: float) -> void:
	if player_id < 0 or player_id >= players.size():
		return
	players[player_id].essence += amount
	players[player_id].essence_earned += maxf(0.0, amount)

func sandbox_trigger_draft() -> void:
	if not draft_active:
		_start_synchronized_draft()

func sandbox_respawn_all_camps() -> void:
	var elite_active := false
	for c in creep_camps:
		if c.site_type == "elite" and c.active:
			elite_active = true
			break
	for c in creep_camps:
		if not c.active:
			if c.site_type == "wilds":
				var c_tier := "medium" if (c.site_id % 2 == 1) else "small"
				_spawn_camp_units(c, c_tier)
			elif c.site_type == "elite" and not elite_active:
				_spawn_camp_units(c, "elite")
				elite_active = true

func sandbox_heal_all() -> void:
	for u in units:
		if u.alive:
			u.hp = u.max_hp
			u.shield = u.max_shield
			u.shred_timer = 0.0
			u.sear_timer = 0.0
			u.slow_timer = 0.0
	if human_slot < players.size():
		var hp := players[human_slot]
		var h := get_unit(hp.hero_id)
		if h == null or not h.alive:
			hp.hero_respawn_timer = 0.0
			var base := map.bases[hp.id]
			var hero := spawn_unit(hp.id, "hero_golem", base["spawn_pos"])
			hp.hero_id = hero.id
			_sync_hero_stats(hp, true)
			hero.hp = hero.max_hp
			hero.shield = hero.max_shield

func sandbox_clear_barricades() -> void:
	for b in barricades:
		if b.alive:
			b.alive = false
			b.hp = 0.0
			_events.append({"type": "barricade_destroyed", "pos": b.pos})
