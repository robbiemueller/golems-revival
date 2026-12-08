class_name AscensionCards
extends RefCounted

# Synchronized global draft timestamps (seconds into battle)
const DRAFT_TIMES := [150.0, 330.0, 540.0, 780.0, 1050.0, 1350.0, 1650.0]
const DRAFT_PICK_SECONDS := 15.0

const RARITY_COLORS := {
	"common": Color("#94a3b8"),
	"rare": Color("#38bdf8"),
	"epic": Color("#c084fc"),
	"mythic": Color("#facc15"),
}

# 24 Pure Auto-Trigger / Passive Roguelike Ascension Cards across 4 Rarities!
# Visual attachment tags ("blades", "pauldrons", "crown", "aura_fire", "aura_storm", "aura_bulwark", "titan")
# visibly evolve the blank-slate 3D Monolith Hero Golem as you draft them!
const CARDS := [
	# --- COMMON (8 cards) ---
	{
		"id": "granite_hide", "name": "Granite Hide", "rarity": "common", "cat": "Defense",
		"desc": "+350 Max HP & +3 Armor. Hero grows slightly larger.",
		"effects": {"max_hp": 350.0, "armor": 3.0, "scale": 0.08}, "visual": "pauldrons",
	},
	{
		"id": "honed_fists", "name": "Honed Fists", "rarity": "common", "cat": "Offense",
		"desc": "+22 Attack Damage & +10% Attack Speed.",
		"effects": {"damage": 22.0, "atk_speed": 0.10}, "visual": "blades",
	},
	{
		"id": "swift_vessel", "name": "Swift Vessel", "rarity": "common", "cat": "Mobility",
		"desc": "+1.1 Move Speed & +15% Attack Speed.",
		"effects": {"move_speed": 1.1, "atk_speed": 0.15}, "visual": "",
	},
	{
		"id": "aether_shell", "name": "Aether Shell", "rarity": "common", "cat": "Defense",
		"desc": "+320 Max Shield & faster shield recharge.",
		"effects": {"max_shield": 320.0}, "visual": "aura_bulwark",
	},
	{
		"id": "cleave_edge", "name": "Cleave Edge", "rarity": "common", "cat": "Attack Shape",
		"desc": "Hero attacks cleave nearby foes (+1.6 Splash Radius) & +12 Damage.",
		"effects": {"splash": 1.6, "damage": 12.0}, "visual": "blades",
	},
	{
		"id": "vanguard_rally", "name": "Vanguard Rally", "rarity": "common", "cat": "Army Aura",
		"desc": "Allies within 11m gain +15% Attack Speed.",
		"effects": {"aura_haste": 0.15}, "visual": "aura_bulwark",
	},
	{
		"id": "stone_ward", "name": "Stone Ward", "rarity": "common", "cat": "Army Aura",
		"desc": "Allies within 11m gain +2 Armor.",
		"effects": {"aura_armor": 2.0}, "visual": "aura_bulwark",
	},
	{
		"id": "essence_tithe", "name": "Essence Tithe", "rarity": "common", "cat": "Economy",
		"desc": "Hero kills & assists within 12m grant +6 Bonus Essence.",
		"effects": {"aura_essence": 6.0}, "visual": "",
	},

	# --- RARE (7 cards) ---
	{
		"id": "shatter_cleave", "name": "Shatter Cleave", "rarity": "rare", "cat": "Attack Shape",
		"desc": "+34 Damage & +2.4 Splash Radius on every strike.",
		"effects": {"damage": 34.0, "splash": 2.4, "scale": 0.08}, "visual": "blades",
	},
	{
		"id": "arc_conduit", "name": "Arc Conduit", "rarity": "rare", "cat": "Attack Proc",
		"desc": "Every 3rd hit arcs Chain Lightning to 3 enemies for 65% damage.",
		"effects": {"chain_count": 3, "damage": 16.0}, "visual": "aura_storm",
	},
	{
		"id": "blood_leech", "name": "Siphon Core", "rarity": "rare", "cat": "Sustain",
		"desc": "Hero heals for 24% of all attack damage dealt + 280 Max HP.",
		"effects": {"lifesteal": 0.24, "max_hp": 280.0}, "visual": "aura_fire",
	},
	{
		"id": "thorn_monolith", "name": "Thorn Monolith", "rarity": "rare", "cat": "Defense",
		"desc": "Reflects 28% damage taken back to attackers + 4 Armor + 420 HP.",
		"effects": {"thorns": 0.28, "armor": 4.0, "max_hp": 420.0}, "visual": "pauldrons",
	},
	{
		"id": "warlord_banner", "name": "Warlord Banner", "rarity": "rare", "cat": "Army Aura",
		"desc": "Allies within 12m gain +25% Attack Speed & +12% Move Speed.",
		"effects": {"aura_haste": 0.25, "move_speed": 0.6}, "visual": "crown",
	},
	{
		"id": "prism_lance", "name": "Prism Lance", "rarity": "rare", "cat": "Attack Shape",
		"desc": "Awakens ranged plasma blasts (+4.2 Attack Range) & +28 Damage.",
		"effects": {"range": 4.2, "damage": 28.0}, "visual": "crown",
	},
	{
		"id": "frost_nova_proc", "name": "Glacial Pulse", "rarity": "rare", "cat": "Defense Proc",
		"desc": "Every 6s emits a 6m Frost Nova dealing 65 AoE damage.",
		"effects": {"nova_dmg": 65.0, "max_shield": 260.0}, "visual": "aura_storm",
	},

	# --- EPIC (5 cards) ---
	{
		"id": "colossus_frame", "name": "Colossus Frame", "rarity": "epic", "cat": "Titan Form",
		"desc": "+950 Max HP, +6 Armor, +25% Size & +30 Damage.",
		"effects": {"max_hp": 950.0, "armor": 6.0, "damage": 30.0, "scale": 0.22}, "visual": "titan",
	},
	{
		"id": "twin_resonance", "name": "Twin Resonance", "rarity": "epic", "cat": "Offense",
		"desc": "+45% Attack Speed & 25% Critical Strike (2x damage).",
		"effects": {"atk_speed": 0.45, "crit_chance": 0.25}, "visual": "blades",
	},
	{
		"id": "volatile_martyrs", "name": "Volatile Martyrs", "rarity": "epic", "cat": "Army Aura",
		"desc": "Friendly units dying within 14m of your Hero explode for 75 AoE damage!",
		"effects": {"martyr_dmg": 75.0, "max_hp": 350.0}, "visual": "aura_fire",
	},
	{
		"id": "storm_overlord", "name": "Storm Overlord", "rarity": "epic", "cat": "Attack Proc",
		"desc": "Attacks bounce Chain Lightning to 5 targets + 40 Damage + 350 Shield.",
		"effects": {"chain_count": 5, "damage": 40.0, "max_shield": 350.0}, "visual": "crown",
	},
	{
		"id": "aegis_pulse", "name": "Aegis Sanctum", "rarity": "epic", "cat": "Army Aura",
		"desc": "Every 5s restores 95 Shield/HP to your Hero and nearby allies + 450 Max Shield.",
		"effects": {"heal_pulse": 95.0, "max_shield": 450.0}, "visual": "aura_bulwark",
	},

	# --- MYTHIC (4 cards) ---
	{
		"id": "primordial_avatar", "name": "Primordial Avatar", "rarity": "mythic", "cat": "Deity Form",
		"desc": "+1600 Max HP, +800 Shield, +65 Damage, +35% Size & +20% Lifesteal!",
		"effects": {"max_hp": 1600.0, "max_shield": 800.0, "damage": 65.0, "lifesteal": 0.20, "scale": 0.30},
		"visual": "titan",
	},
	{
		"id": "cataclysm_nova", "name": "Cataclysm Engine", "rarity": "mythic", "cat": "Attack Proc",
		"desc": "Every 5s unleashes a 9m 180-damage Nova + 3.0 Splash + 50 Damage!",
		"effects": {"nova_dmg": 180.0, "splash": 3.0, "damage": 50.0},
		"visual": "aura_fire",
	},
	{
		"id": "sovereign_command", "name": "Sovereign Command", "rarity": "mythic", "cat": "Army Aura",
		"desc": "Allies within 16m gain +40% Attack Speed, +4 Armor & +10 Essence/kill!",
		"effects": {"aura_haste": 0.40, "aura_armor": 4.0, "aura_essence": 10.0},
		"visual": "crown",
	},
	{
		"id": "executioner_god", "name": "Executioner God", "rarity": "mythic", "cat": "Offense",
		"desc": "+85 Damage, +40% Attack Speed, 35% Crit (2x) & +50% Bonus vs Heroes/Cores!",
		"effects": {"damage": 85.0, "atk_speed": 0.40, "crit_chance": 0.35, "hero_slayer": 0.50},
		"visual": "blades",
	},
]

static func get_card(card_id: String) -> Dictionary:
	for c in CARDS:
		if c["id"] == card_id:
			return c
	return {}

static func roll_four_cards(rng: RandomNumberGenerator, draft_round: int, luck_bonus: float) -> Array[Dictionary]:
	# Higher draft rounds + Center/Kill luck boost Rare / Epic / Mythic odds!
	var w_mythic := clampf(0.03 + float(draft_round - 1) * 0.045 + luck_bonus * 0.06, 0.02, 0.28)
	var w_epic := clampf(0.12 + float(draft_round - 1) * 0.06 + luck_bonus * 0.08, 0.10, 0.38)
	var w_rare := clampf(0.35 + float(draft_round - 1) * 0.04, 0.30, 0.48)

	var by_rarity := {"common": [], "rare": [], "epic": [], "mythic": []}
	for c in CARDS:
		(by_rarity[c["rarity"]] as Array).append(c)

	var picked: Array[Dictionary] = []
	var used_ids := {}
	var attempts := 0
	while picked.size() < 4 and attempts < 40:
		attempts += 1
		var r := rng.randf()
		var rarity := "common"
		if r < w_mythic:
			rarity = "mythic"
		elif r < w_mythic + w_epic:
			rarity = "epic"
		elif r < w_mythic + w_epic + w_rare:
			rarity = "rare"
		var pool: Array = by_rarity[rarity]
		if pool.is_empty():
			continue
		var cand: Dictionary = pool[rng.randi() % pool.size()]
		if not used_ids.has(cand["id"]):
			used_ids[cand["id"]] = true
			picked.append(cand)
	return picked
