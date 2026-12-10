class_name FactionData
extends RefCounted

const PLAYER_COLORS := [
	{"id": 0, "name": "Cobalt", "color": Color("#3898ff"), "hex": "#3898ff"},
	{"id": 1, "name": "Crimson", "color": Color("#ff3b4e"), "hex": "#ff3b4e"},
	{"id": 2, "name": "Teal", "color": Color("#14e0c8"), "hex": "#14e0c8"},
	{"id": 3, "name": "Violet", "color": Color("#b85cff"), "hex": "#b85cff"},
	{"id": 4, "name": "Amber", "color": Color("#ff8c24"), "hex": "#ff8c24"},
	{"id": 5, "name": "Gold", "color": Color("#ffd83d"), "hex": "#ffd83d"},
	{"id": 6, "name": "Emerald", "color": Color("#3ce05c"), "hex": "#3ce05c"},
	{"id": 7, "name": "Ivory", "color": Color("#e4eef8"), "hex": "#e4eef8"},
]

const SPAWN_LINES := [
	{"id": "blade", "label": "Blade", "hotkey": "Z", "rps": "Vanguard", "hint": "Heavy Melee • Beats Swarm", "color": Color("#38bdf8")},
	{"id": "hound", "label": "Hound", "hotkey": "X", "rps": "Swarm", "hint": "Fast 3x • Beats Marksman", "color": Color("#4ade80")},
	{"id": "ember", "label": "Ember", "hotkey": "C", "rps": "Disruptor", "hint": "AoE Splash • Melts Swarm", "color": Color("#fb923c")},
	{"id": "bolt", "label": "Bolt", "hotkey": "V", "rps": "Marksman", "hint": "Ranged • Shreds Vanguard", "color": Color("#c084fc")},
]

const TIER_LADDER := [
	{"tier": 1, "kills": 0, "title": "Shard", "hp_mult": 1.0, "dmg_mult": 1.0, "scale": 1.0},
	{"tier": 2, "kills": 40, "title": "Awakened", "hp_mult": 1.32, "dmg_mult": 1.28, "scale": 1.07},
	{"tier": 3, "kills": 120, "title": "Tempered", "hp_mult": 1.72, "dmg_mult": 1.62, "scale": 1.14},
	{"tier": 4, "kills": 250, "title": "Ascendant", "hp_mult": 2.25, "dmg_mult": 2.05, "scale": 1.21},
	{"tier": 5, "kills": 450, "title": "Archon-Forged", "hp_mult": 2.95, "dmg_mult": 2.6, "scale": 1.28},
	{"tier": 6, "kills": 750, "title": "Prime Monolith", "hp_mult": 3.85, "dmg_mult": 3.3, "scale": 1.36},
]

const UNIT_ARCHETYPES := {
	"hero_golem": {
		"name": "Primordial Golem", "short": "Hero", "rps_role": "hero",
		"hp": 960.0, "shield": 340.0, "dmg": 64.0, "armor": 5.0,
		"range": 2.45, "cd": 0.94, "speed": 8.2, "radius": 1.55,
		"splash": 1.85, "batch": 0, "interval": 0.0,
		"proj_style": "", "proj_speed": 34.0, "structure": false, "is_hero": true, "kill_val": 12,
	},
	"core": {
		"name": "Golem Core", "short": "Core", "rps_role": "structure",
		"hp": 10000.0, "shield": 5000.0, "dmg": 260.0, "armor": 12.0,
		"range": 15.5, "cd": 0.85, "speed": 0.0, "radius": 3.0,
		"splash": 1.4, "batch": 0, "interval": 0.0,
		"proj_style": "plasma", "proj_speed": 36.0, "structure": true, "is_hero": false, "kill_val": 25,
	},
	"pylon": {
		"name": "Defense Pylon", "short": "Pylon", "rps_role": "structure",
		"hp": 3000.0, "shield": 1500.0, "dmg": 220.0, "armor": 8.0,
		"range": 13.5, "cd": 0.9, "speed": 0.0, "radius": 1.55,
		"splash": 0.0, "batch": 0, "interval": 0.0,
		"proj_style": "bolt", "proj_speed": 36.0, "structure": true, "is_hero": false, "kill_val": 5,
	},
	"mini_factory": {
		"name": "Outpost Relay", "short": "Outpost", "rps_role": "structure",
		"hp": 1100.0, "shield": 550.0, "dmg": 16.0, "armor": 3.0,
		"range": 7.0, "cd": 1.2, "speed": 0.0, "radius": 1.75,
		"splash": 0.0, "batch": 0, "interval": 0.0,
		"proj_style": "bolt", "proj_speed": 30.0, "structure": true, "is_hero": false, "kill_val": 10,
	},
	"blade": {
		"name": "Blade Golem", "short": "Blade", "rps_role": "vanguard",
		"hp": 145.0, "shield": 65.0, "dmg": 21.0, "armor": 2.0,
		"range": 1.65, "cd": 0.92, "speed": 7.4, "radius": 0.92,
		"splash": 1.05, "batch": 2, "interval": 5.4,
		"proj_style": "", "proj_speed": 0.0, "structure": false, "is_hero": false, "kill_val": 1,
	},
	"hound": {
		"name": "Hound Golem", "short": "Hound", "rps_role": "swarm",
		"hp": 78.0, "shield": 24.0, "dmg": 13.0, "armor": 0.0,
		"range": 1.35, "cd": 0.58, "speed": 10.0, "radius": 0.78,
		"splash": 0.0, "batch": 3, "interval": 5.0,
		"proj_style": "", "proj_speed": 0.0, "structure": false, "is_hero": false, "kill_val": 1,
	},
	"ember": {
		"name": "Ember Golem", "short": "Ember", "rps_role": "disruptor",
		"hp": 120.0, "shield": 45.0, "dmg": 18.0, "armor": 1.0,
		"range": 4.0, "cd": 1.08, "speed": 7.0, "radius": 0.90,
		"splash": 2.2, "batch": 2, "interval": 5.6,
		"proj_style": "ember", "proj_speed": 26.0, "structure": false, "is_hero": false, "kill_val": 1,
	},
	"bolt": {
		"name": "Bolt Golem", "short": "Bolt", "rps_role": "marksman",
		"hp": 96.0, "shield": 44.0, "dmg": 17.0, "armor": 1.0,
		"range": 7.4, "cd": 0.85, "speed": 7.4, "radius": 0.82,
		"splash": 0.0, "batch": 2, "interval": 5.3,
		"proj_style": "bolt", "proj_speed": 36.0, "structure": false, "is_hero": false, "kill_val": 1,
	},
	"creep_small": {
		"name": "Wilds Guardian", "short": "Guardian", "rps_role": "vanguard",
		"hp": 210.0, "shield": 40.0, "dmg": 19.0, "armor": 2.0,
		"range": 1.8, "cd": 1.05, "speed": 6.4, "radius": 0.95,
		"splash": 0.0, "batch": 0, "interval": 0.0,
		"proj_style": "", "proj_speed": 0.0, "structure": false, "is_hero": false, "kill_val": 1,
	},
	"creep_elite": {
		"name": "Elite Relic Guardian", "short": "Elite", "rps_role": "hero",
		"hp": 1650.0, "shield": 450.0, "dmg": 58.0, "armor": 6.0,
		"range": 2.6, "cd": 1.12, "speed": 6.0, "radius": 1.75,
		"splash": 2.4, "batch": 0, "interval": 0.0,
		"proj_style": "", "proj_speed": 0.0, "structure": false, "is_hero": false, "kill_val": 8,
	},
}

static func get_rps_multiplier(attacker_role: String, target_role: String) -> float:
	# Explicit 4-Role Rock-Paper-Scissors counter bonus (+35%)
	if attacker_role == "vanguard" and target_role == "swarm":
		return 1.35
	if attacker_role == "swarm" and target_role == "marksman":
		return 1.35
	if attacker_role == "disruptor" and target_role == "swarm":
		return 1.35
	if attacker_role == "marksman" and (target_role == "vanguard" or target_role == "disruptor"):
		return 1.35
	return 1.0

const UPGRADES := [
	{
		"id": "weapons", "name": "Weapon Resonance",
		"base_cost": 80, "step": 65, "max_lvl": 10,
		"desc": "+14% Attack Damage per level",
	},
	{
		"id": "plating", "name": "Monolith Plating",
		"base_cost": 80, "step": 65, "max_lvl": 10,
		"desc": "+1 Armor & +12% HP/Shield per level",
	},
	{
		"id": "cadence", "name": "Warp Cadence",
		"base_cost": 110, "step": 90, "max_lvl": 6,
		"desc": "+10% Faster Factory Spawn Rate",
	},
	{
		"id": "outpost", "name": "Outpost Relay",
		"base_cost": 160, "step": 140, "max_lvl": 3,
		"desc": "Deploy/Upgrade forward Mini-Factory",
	},
]

static func get_upgrade_spec(id: String) -> Dictionary:
	for u in UPGRADES:
		if u["id"] == id:
			return u
	return {}

static func get_upgrade_cost(id: String, current_lvl: int) -> int:
	var spec := get_upgrade_spec(id)
	if spec.is_empty():
		return 99999
	return int(spec["base_cost"]) + current_lvl * int(spec["step"])
