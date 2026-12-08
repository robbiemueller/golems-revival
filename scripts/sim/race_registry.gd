class_name RaceRegistry
extends RefCounted

# Scalable data-driven Race & Homeworld Registry designed to grow cleanly to 100+ Races!
# Every Race shares the universal 4-Slot Rock-Paper-Scissors Chassis:
#   [Z] vanguard  — Heavy Armored Melee (beats Swarm +35%)
#   [X] swarm     — Fast Multi-Spawn    (beats Marksman +35%)
#   [C] disruptor — Mid-Range Splash    (beats Swarm +35%)
#   [V] marksman  — Long-Range Ranged   (beats Vanguard & Disruptor +35%)

const HOMEWORLD_MAPS := [
	{
		"id": "vaelora",
		"name": "Twilight Relic Sanctuary",
		"planet": "Vaelora",
		"race_id": "aetherian",
		"theme": "Floating obsidian-slate temple over starry indigo cosmos with bronze runes and golden crystal.",
		"pillar_layout": "classic_ring",
	},
	{
		"id": "malakor",
		"name": "Bloodspire Catacombs",
		"planet": "Malakor",
		"race_id": "nocthral",
		"theme": "Jagged gothic bone-obsidian citadel beneath a crimson blood moon with glowing magma fissures.",
		"pillar_layout": "catacomb_spires",
	},
	{
		"id": "meridian",
		"name": "Iron Proving Grounds",
		"planet": "New Terra (Meridian-IV)",
		"race_id": "meridian",
		"theme": "Orbital welded-steel fortress deck with amber tactical strips, armored bunkers, and plasma core.",
		"pillar_layout": "fortress_bunkers",
	},
]

const RACES := [
	{
		"id": "aetherian",
		"name": "The Aetherian Conclave",
		"short": "Aetherian",
		"archetype": "Runic Constructs",
		"starter": true,
		"cost_vp": 0,
		"map_id": "vaelora",
		"homeworld": "Vaelora — Twilight Relic Sanctuary",
		"accent_color": Color("#38bdf8"),
		"trait_id": "arcane_aegis",
		"trait_name": "Arcane Aegis",
		"trait_desc": "+25% Max Energy Shields & 50% faster shield recharge on all army units.",
		"lore": "Ancient celestial archivists forged of carved obsidian, brushed bronze, and bound starlight. The Conclave discovered the First Monolith on Vaelora eons ago and believes only a fully awakened Primordial Golem can halt the slow entropy tearing the cosmos apart.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Blade Golem", "short": "Blade", "model": "blade", "hint": "Heavy Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Hound Golem", "short": "Hound", "model": "hound", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Ember Golem", "short": "Ember", "model": "ember", "hint": "AoE Splash • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Bolt Golem", "short": "Bolt", "model": "bolt", "hint": "Ranged • Shreds Vanguard"},
		],
	},
	{
		"id": "nocthral",
		"name": "The Nocthral Brood",
		"short": "Nocthral",
		"archetype": "Gothic Alien Beasts",
		"starter": true,
		"cost_vp": 0,
		"map_id": "malakor",
		"homeworld": "Malakor — Bloodspire Catacombs",
		"accent_color": Color("#f43f5e"),
		"trait_id": "predatory_frenzy",
		"trait_name": "Predatory Frenzy",
		"trait_desc": "+14% Move Speed, +18% Max HP (no shields), & 16% Lifesteal on every attack.",
		"lore": "Born inside the lightless obsidian catacombs of Malakor, the Nocthral Brood are gothic apex predators clad in chitinous bone-armor and burning crimson eyes. They worship the Primordial Golems as the ultimate apex deities—summoning them to hunt across the stars and prove only the strongest bloodline deserves to endure.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Ravager", "short": "Ravager", "model": "nocthral_ravager", "hint": "Bone Brute • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Skitter", "short": "Skitter", "model": "nocthral_skitter", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Blightmaw", "short": "Blightmaw", "model": "nocthral_blightmaw", "hint": "Acid Splash • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Spinefiend", "short": "Spinefiend", "model": "nocthral_spinefiend", "hint": "Spines • Shreds Vanguard"},
		],
	},
	{
		"id": "meridian",
		"name": "The Meridian Directorate",
		"short": "Meridian",
		"archetype": "Alternate-Universe Humans",
		"starter": true,
		"cost_vp": 0,
		"map_id": "meridian",
		"homeworld": "New Terra (Meridian-IV) — Iron Proving Grounds",
		"accent_color": Color("#f59e0b"),
		"trait_id": "fortified_ordnance",
		"trait_name": "Fortified Ordnance",
		"trait_desc": "+2 Base Armor on all units & +18% Bonus Damage against Structures & Vanguards.",
		"lore": "When an alternate-timeline Earth cracked open its first deep-space rift, humanity found a hostile galaxy of ancient constructs and ravenous alien broods. United under the Meridian Directorate on New Terra, their exo-armored legions reverse-engineered Monolith resonance—vowing to wield a Golem as humanity's unbreakable shield.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Aegis Trooper", "short": "Trooper", "model": "meridian_trooper", "hint": "Exo-Armor • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Viper Striker", "short": "Striker", "model": "meridian_striker", "hint": "3x Hoverbike • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Pyro-Mech", "short": "Pyro-Mech", "model": "meridian_pyromech", "hint": "Napalm AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Rail-Strider", "short": "Strider", "model": "meridian_strider", "hint": "Railgun • Shreds Vanguard"},
		],
	},
	# --- Unlockable Expansion Races (demonstrating the 100-Race Valor Point Progression!) ---
	{
		"id": "solari",
		"name": "The Solari Dominion",
		"short": "Solari",
		"archetype": "Celestial Zealots",
		"starter": false,
		"cost_vp": 500,
		"map_id": "vaelora",
		"homeworld": "Helios Prime — Sunforge Citadel",
		"accent_color": Color("#fde047"),
		"trait_id": "solar_radiance",
		"trait_name": "Solar Radiance",
		"trait_desc": "+12% Base Attack Damage on all army units.",
		"lore": "Gilded crusaders from a tidally locked sun-world who channel starfire through mirror-forged armor. They seek to crown a single Radiant Golem to illuminate every dark corner of the universe.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Sunblade", "short": "Sunblade", "model": "blade", "hint": "Heavy Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Flare Hound", "short": "Flare", "model": "hound", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Solar Mortar", "short": "Mortar", "model": "ember", "hint": "Sunburst AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Prism Lancer", "short": "Lancer", "model": "bolt", "hint": "Beam • Shreds Vanguard"},
		],
	},
	{
		"id": "cryovex",
		"name": "The Cryovex Collective",
		"short": "Cryovex",
		"archetype": "Crystalline Hive-Machines",
		"starter": false,
		"cost_vp": 650,
		"map_id": "meridian",
		"homeworld": "Glaciar-IX — Frozen Lattice",
		"accent_color": Color("#67e8f9"),
		"trait_id": "permafrost_hull",
		"trait_name": "Permafrost Hull",
		"trait_desc": "+16% Max HP & +1 Armor on all army units.",
		"lore": "A patient crystalline intelligence dormant inside rogue ice-moons. The Cryovex summon Golems not in anger, but to freeze turbulent galaxies into timeless mathematical symmetry.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Glacier Guard", "short": "Glacier", "model": "meridian_trooper", "hint": "Heavy Ice • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Shard Mite", "short": "Mite", "model": "hound", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Rime Spitter", "short": "Rime", "model": "ember", "hint": "Frost AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Cryo Spire", "short": "Spire", "model": "bolt", "hint": "Sniper • Shreds Vanguard"},
		],
	},
	{
		"id": "voidborn",
		"name": "The Voidborn Covenant",
		"short": "Voidborn",
		"archetype": "Entropy Wraiths",
		"starter": false,
		"cost_vp": 800,
		"map_id": "malakor",
		"homeworld": "Null Threshold — Shattered Horizon",
		"accent_color": Color("#c084fc"),
		"trait_id": "entropy_rush",
		"trait_name": "Entropy Rush",
		"trait_desc": "+15% Attack Speed & +8% Move Speed on all army units.",
		"lore": "Echoes of vanished civilizations drifting along event horizons. The Voidborn believe Golems are keys capable of rewinding collapsed stars and restoring their lost worlds.",
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Rift Reaver", "short": "Reaver", "model": "nocthral_ravager", "hint": "Phase Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Null Stalker", "short": "Stalker", "model": "nocthral_skitter", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Warp Seer", "short": "Seer", "model": "nocthral_blightmaw", "hint": "Void AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Abyss Weaver", "short": "Weaver", "model": "nocthral_spinefiend", "hint": "Rift Bolt • Shreds Vanguard"},
		],
	},
]

# Race-specific base structures (Core / Defense Pylon / Outpost Relay).
# Expansion races borrow a starter set until their own models are authored.
const STRUCTURE_SETS := {
	"aetherian": {
		"core": {"model": "core", "name": "Golem Core"},
		"pylon": {"model": "pylon", "name": "Defense Pylon"},
		"mini_factory": {"model": "aetherian_outpost", "name": "Outpost Relay"},
	},
	"nocthral": {
		"core": {"model": "nocthral_core", "name": "Hive Heart"},
		"pylon": {"model": "nocthral_pylon", "name": "Spine Turret"},
		"mini_factory": {"model": "nocthral_outpost", "name": "Brood Nest"},
	},
	"meridian": {
		"core": {"model": "meridian_core", "name": "Command Bastion"},
		"pylon": {"model": "meridian_pylon", "name": "Railgun Turret"},
		"mini_factory": {"model": "meridian_outpost", "name": "Forward Depot"},
	},
}
const STRUCTURE_SET_FALLBACK := {
	"solari": "aetherian",
	"cryovex": "meridian",
	"voidborn": "nocthral",
}

static func get_structure_spec(race_id: String, kind: String) -> Dictionary:
	var rid := race_id
	if not STRUCTURE_SETS.has(rid):
		rid = str(STRUCTURE_SET_FALLBACK.get(rid, "aetherian"))
	var s: Dictionary = STRUCTURE_SETS[rid]
	return s.get(kind, {"model": kind, "name": kind.capitalize()})

static func get_race(race_id: String) -> Dictionary:
	for r in RACES:
		if r["id"] == race_id:
			return r
	return RACES[0]

static func get_map(map_id: String) -> Dictionary:
	for m in HOMEWORLD_MAPS:
		if m["id"] == map_id:
			return m
	return HOMEWORLD_MAPS[0]

static func get_unit_spec(race_id: String, slot: String) -> Dictionary:
	var r := get_race(race_id)
	for u in r["units"]:
		if u["slot"] == slot:
			return u
	return r["units"][0]

static func get_starter_race_ids() -> Array[String]:
	var out: Array[String] = []
	for r in RACES:
		if bool(r["starter"]):
			out.append(str(r["id"]))
	return out

# Cosmetic Hero Golem Skins (zero pay-to-win stats, unlockable via Valor Points)
const HERO_SKINS := [
	{
		"id": "monolith",
		"name": "Carved Monolith",
		"cost_vp": 0,
		"desc": "Ancient unadorned weathered stone vessel with natural team-colored runes.",
		"stone_tint": Color(1.0, 1.0, 1.0),
		"use_team_color": true,
		"armor_tint": Color("#38bdf8"),
		"glow_tint": Color("#38bdf8"),
	},
	{
		"id": "obsidian_monarch",
		"name": "Obsidian Monarch",
		"cost_vp": 300,
		"desc": "Volcanic dark-obsidian stone carved with regal crimson-gold filigree.",
		"stone_tint": Color(0.42, 0.40, 0.48),
		"use_team_color": false,
		"armor_tint": Color("#d97706"),
		"glow_tint": Color("#fbbf24"),
	},
	{
		"id": "starforged_avatar",
		"name": "Starforged Avatar",
		"cost_vp": 450,
		"desc": "Celestial silver-marble vessel humming with pure starlight energy.",
		"stone_tint": Color(1.28, 1.32, 1.42),
		"use_team_color": false,
		"armor_tint": Color("#a855f7"),
		"glow_tint": Color("#67e8f9"),
	},
	{
		"id": "molten_titan",
		"name": "Molten Titan",
		"cost_vp": 600,
		"desc": "Charred basalt vessel cracked open with blazing solar magma veins.",
		"stone_tint": Color(0.55, 0.42, 0.38),
		"use_team_color": false,
		"armor_tint": Color("#dc2626"),
		"glow_tint": Color("#fb923c"),
	},
]

static func get_hero_skin(skin_id: String) -> Dictionary:
	for s in HERO_SKINS:
		if s["id"] == skin_id:
			return s
	return HERO_SKINS[0]

