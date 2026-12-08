class_name RaceRegistry
extends RefCounted

# Scalable data-driven Race, Deity, UI Theme & Homeworld Registry designed to grow to 100+ Races!
# Every Race shares the universal 4-Slot Rock-Paper-Scissors Chassis:
#   [Z] vanguard  — Heavy Armored Melee (beats Swarm +35%)
#   [X] swarm     — Fast Multi-Spawn    (beats Marksman +35%)
#   [C] disruptor — Mid-Range Splash    (beats Swarm +35%)
#   [V] marksman  — Long-Range Ranged   (beats Vanguard & Disruptor +35%)
# Layered with inter-race soft archetype counters & individual Hero Golem Deity signature passives.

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
	{
		"id": "helios",
		"name": "Sunforge Citadel",
		"planet": "Helios Prime",
		"race_id": "solari",
		"theme": "White solar marble sanctuary orbited by gilded sunfire mirrors above a blazing yellow dwarf.",
		"pillar_layout": "solar_obelisk",
	},
	{
		"id": "glaciar",
		"name": "Frozen Lattice",
		"planet": "Glaciar-IX",
		"race_id": "cryovex",
		"theme": "Glacial obsidian-ice hex deck threaded with aurora crystal conduits and cryo prisms.",
		"pillar_layout": "glacial_prisms",
	},
	{
		"id": "null_threshold",
		"name": "Shattered Horizon",
		"planet": "Null Threshold",
		"race_id": "voidborn",
		"theme": "Fractured violet singularity platform rimmed by levitating entropy monoliths and warp rifts.",
		"pillar_layout": "void_rifts",
	},
	{
		"id": "cindervault",
		"name": "Obsidian Caldera",
		"planet": "Cindervault",
		"race_id": "pyronis",
		"theme": "Volcanic basalt forge platform laced with molten bronze slag veins and furnace anvils.",
		"pillar_layout": "caldera_anvils",
	},
	{
		"id": "verdantia",
		"name": "Bioluminescent Canopy",
		"planet": "Verdantia",
		"race_id": "sylvanora",
		"theme": "Ancient mossy carved temple roots interwoven with cyan-emerald bioluminescent flora.",
		"pillar_layout": "verdant_groves",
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
		"deity_name": "Aethor, the First Monolith",
		"deity_model": "hero_golem",
		"deity_passive_id": "aegis_pulse",
		"deity_passive_name": "Starlight Aegis Pulse",
		"deity_passive_desc": "Every 4.5s restores +18 Energy Shield to nearby allied units.",
		"strong_vs": ["meridian", "sylvanora", "cryovex"],
		"weak_vs": ["pyronis", "voidborn"],
		"counter_summary": "Excels vs Attrition & Poke • Vulnerable to Pyronis Shield-Melt",
		"mastery_title": "Archivist of Vaelora",
		"lore": "Ancient celestial archivists forged of carved obsidian, brushed bronze, and bound starlight. The Conclave discovered the First Monolith on Vaelora eons ago and believes only a fully awakened Primordial Golem can halt the slow entropy tearing the cosmos apart.",
		"ui_theme": {
			"chrome": "astral_gold",
			"splash_path": "res://assets/ui/splashes/splash_aetherian.png",
			"crest_path": "res://assets/ui/crests/crest_aetherian.png",
			"bg_deep": Color("#060912"),
			"bg_panel": Color(0.043, 0.067, 0.125, 0.94),
			"bg_recessed": Color(0.027, 0.043, 0.082, 0.96),
			"gold": Color("#C6A15B"),
			"gold_bright": Color("#ECD49A"),
			"accent": Color("#2ED3EA"),
			"accent_bright": Color("#7DD3FC"),
		},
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
		"deity_name": "Vexorath, the Crimson Maw",
		"deity_model": "hero_nocthral",
		"deity_passive_id": "blood_hunt",
		"deity_passive_name": "Blood-Hunt Frenzy",
		"deity_passive_desc": "+10% Hero Lifesteal & +15% Bonus Damage against wounded targets (<45% HP).",
		"strong_vs": ["voidborn", "pyronis"],
		"weak_vs": ["solari", "cryovex"],
		"counter_summary": "Shreds Glass-Cannons & Sustain Brawls • Checked by Solari Sear & Cryovex Chill",
		"mastery_title": "Apex of Malakor",
		"lore": "Born inside the lightless obsidian catacombs of Malakor, the Nocthral Brood are gothic apex predators clad in chitinous bone-armor and burning crimson eyes. They summon Primordial Golem Deities to hunt across the stars and prove only the strongest bloodline deserves to endure.",
		"ui_theme": {
			"chrome": "gothic_bone",
			"splash_path": "res://assets/ui/splashes/splash_nocthral.png",
			"crest_path": "res://assets/ui/crests/crest_nocthral.png",
			"bg_deep": Color("#110509"),
			"bg_panel": Color(0.115, 0.036, 0.056, 0.94),
			"bg_recessed": Color(0.070, 0.020, 0.034, 0.96),
			"gold": Color("#D9A078"),
			"gold_bright": Color("#FDE2C8"),
			"accent": Color("#F43F5E"),
			"accent_bright": Color("#FDA4AF"),
		},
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
		"deity_name": "Vanguard Prime MK-IX",
		"deity_model": "hero_meridian",
		"deity_passive_id": "bastion_protocol",
		"deity_passive_name": "Aegis Bastion Protocol",
		"deity_passive_desc": "Projects +2 Armor & +10% Structure Siege Damage to nearby allies.",
		"strong_vs": ["solari", "nocthral"],
		"weak_vs": ["pyronis", "aetherian"],
		"counter_summary": "Holds Chokes & Sieges Cores • Vulnerable to Pyronis Armor-Shred",
		"mastery_title": "Marshal of New Terra",
		"lore": "When an alternate-timeline Earth cracked open its first deep-space rift, humanity found a hostile galaxy of ancient constructs and alien broods. United under the Meridian Directorate, their exo-armored legions forged a titanium Monolith Deity as mankind's unbreakable shield.",
		"ui_theme": {
			"chrome": "industrial_steel",
			"splash_path": "res://assets/ui/splashes/splash_meridian.png",
			"crest_path": "res://assets/ui/crests/crest_meridian.png",
			"bg_deep": Color("#090C10"),
			"bg_panel": Color(0.072, 0.088, 0.112, 0.95),
			"bg_recessed": Color(0.045, 0.056, 0.074, 0.96),
			"gold": Color("#F59E0B"),
			"gold_bright": Color("#FDE047"),
			"accent": Color("#38BDF8"),
			"accent_bright": Color("#BAE6FD"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Aegis Trooper", "short": "Trooper", "model": "meridian_trooper", "hint": "Exo-Armor • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Viper Striker", "short": "Striker", "model": "meridian_striker", "hint": "3x Hoverbike • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Pyro-Mech", "short": "Pyro-Mech", "model": "meridian_pyromech", "hint": "Napalm AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Rail-Strider", "short": "Strider", "model": "meridian_strider", "hint": "Railgun • Shreds Vanguard"},
		],
	},
	{
		"id": "solari",
		"name": "The Solari Dominion",
		"short": "Solari",
		"archetype": "Celestial Sun Zealots",
		"starter": true,
		"cost_vp": 0,
		"map_id": "helios",
		"homeworld": "Helios Prime — Sunforge Citadel",
		"accent_color": Color("#fde047"),
		"trait_id": "solar_radiance",
		"trait_name": "Solar Radiance",
		"trait_desc": "+12% Base Damage & attacks inflict Solar Sear (-45% enemy healing & lifesteal for 3s).",
		"deity_name": "Heliorax, the Sun Sovereign",
		"deity_model": "hero_solari",
		"deity_passive_id": "radiant_flare",
		"deity_passive_name": "Corona Flare",
		"deity_passive_desc": "Every 4th Deity strike unleashes a radiant burst (+40% splash damage) & sears targets.",
		"strong_vs": ["nocthral", "sylvanora"],
		"weak_vs": ["meridian", "cryovex"],
		"counter_summary": "Cauterizes Lifesteal & Regen Races • Checked by Heavy Armor",
		"mastery_title": "Sunblade of Helios",
		"lore": "Gilded crusaders from Helios Prime who channel starfire through white marble and mirror-forged bronze. They awaken the Radiant Sovereign Golem to cauterize corruption and crown the Sunforge as the cosmic throne.",
		"ui_theme": {
			"chrome": "solar_marble",
			"splash_path": "res://assets/ui/splashes/splash_solari.png",
			"crest_path": "res://assets/ui/crests/crest_solari.png",
			"bg_deep": Color("#110D05"),
			"bg_panel": Color(0.115, 0.088, 0.036, 0.94),
			"bg_recessed": Color(0.072, 0.054, 0.022, 0.96),
			"gold": Color("#FACC15"),
			"gold_bright": Color("#FEF08A"),
			"accent": Color("#38BDF8"),
			"accent_bright": Color("#E0F2FE"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Sunblade Paladin", "short": "Sunblade", "model": "solari_sunblade", "hint": "Solar Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Flare Hound", "short": "Flare", "model": "solari_flare", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Solar Mortar", "short": "Mortar", "model": "solari_mortar", "hint": "Sunburst AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Prism Lancer", "short": "Lancer", "model": "solari_lancer", "hint": "Beam • Shreds Vanguard"},
		],
	},
	{
		"id": "cryovex",
		"name": "The Cryovex Collective",
		"short": "Cryovex",
		"archetype": "Crystalline Hive-Machines",
		"starter": true,
		"cost_vp": 0,
		"map_id": "glaciar",
		"homeworld": "Glaciar-IX — Frozen Lattice",
		"accent_color": Color("#67e8f9"),
		"trait_id": "permafrost_hull",
		"trait_name": "Permafrost Hull",
		"trait_desc": "+16% Max HP, +1 Armor, & hits inflict Permafrost Chill (-18% Move & Attack Speed for 2.2s).",
		"deity_name": "Glacieron, the Absolute Zero",
		"deity_model": "hero_cryovex",
		"deity_passive_id": "glacial_chill",
		"deity_passive_name": "Rime Shroud",
		"deity_passive_desc": "Deity strikes freeze nearby attackers, slowing enemy tempo by 22%.",
		"strong_vs": ["nocthral", "voidborn", "solari"],
		"weak_vs": ["aetherian", "pyronis"],
		"counter_summary": "Slows High-Tempo Rushers & Flyers • Struggles vs Long-Range Shield/Melt",
		"mastery_title": "Warden of Glaciar-IX",
		"lore": "A patient crystalline hive-mind dormant beneath the aurora sheets of Glaciar-IX. The Cryovex raise geometric ice-obsidian Golems to lock chaotic warlords into eternal mathematical stillness.",
		"ui_theme": {
			"chrome": "glacial_crystal",
			"splash_path": "res://assets/ui/splashes/splash_cryovex.png",
			"crest_path": "res://assets/ui/crests/crest_cryovex.png",
			"bg_deep": Color("#051018"),
			"bg_panel": Color(0.036, 0.095, 0.145, 0.94),
			"bg_recessed": Color(0.022, 0.060, 0.098, 0.96),
			"gold": Color("#94A3B8"),
			"gold_bright": Color("#E2E8F0"),
			"accent": Color("#22D3EE"),
			"accent_bright": Color("#A5F3FC"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Glacier Guard", "short": "Glacier", "model": "cryovex_glacier", "hint": "Cryo Brute • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Shard Mite", "short": "Mite", "model": "cryovex_mite", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Rime Spitter", "short": "Rime", "model": "cryovex_rime", "hint": "Frost AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Cryo Spire", "short": "Spire", "model": "cryovex_spire", "hint": "Ice Lance • Shreds Vanguard"},
		],
	},
	{
		"id": "voidborn",
		"name": "The Voidborn Covenant",
		"short": "Voidborn",
		"archetype": "Entropy Wraiths",
		"starter": true,
		"cost_vp": 0,
		"map_id": "null_threshold",
		"homeworld": "Null Threshold — Shattered Horizon",
		"accent_color": Color("#c084fc"),
		"trait_id": "entropy_rush",
		"trait_name": "Entropy Rush",
		"trait_desc": "+15% Attack Speed & +8% Move Speed on all army units for relentless tempo.",
		"deity_name": "Nihilux, the Rift Harbinger",
		"deity_model": "hero_voidborn",
		"deity_passive_id": "phase_strike",
		"deity_passive_name": "Event-Horizon Cleave",
		"deity_passive_desc": "Deity deals +15% Bonus Damage to heavy units & Heroes (220+ Max HP).",
		"strong_vs": ["aetherian", "sylvanora"],
		"weak_vs": ["nocthral", "cryovex"],
		"counter_summary": "Overwhelms Slow Formations & Casters • Checked by Frost Slows & Brawlers",
		"mastery_title": "Herald of the Rift",
		"lore": "Echoes of vanished star-empires drifting along the event horizon of Null Threshold. The Voidborn reconstruct cosmic Wraith-Golems to unwind enemy timelines and reclaim their lost constellation.",
		"ui_theme": {
			"chrome": "astral_gold",
			"splash_path": "res://assets/ui/splashes/splash_voidborn.png",
			"crest_path": "res://assets/ui/crests/crest_voidborn.png",
			"bg_deep": Color("#0A0514"),
			"bg_panel": Color(0.078, 0.042, 0.145, 0.94),
			"bg_recessed": Color(0.048, 0.025, 0.095, 0.96),
			"gold": Color("#C084FC"),
			"gold_bright": Color("#E9D5FF"),
			"accent": Color("#38BDF8"),
			"accent_bright": Color("#7DD3FC"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Rift Reaver", "short": "Reaver", "model": "voidborn_reaver", "hint": "Phase Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Null Stalker", "short": "Stalker", "model": "voidborn_stalker", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Warp Seer", "short": "Seer", "model": "voidborn_seer", "hint": "Void AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Abyss Weaver", "short": "Weaver", "model": "voidborn_weaver", "hint": "Rift Bolt • Shreds Vanguard"},
		],
	},
	{
		"id": "pyronis",
		"name": "The Pyronis Forge",
		"short": "Pyronis",
		"archetype": "Volcanic Magma Titans",
		"starter": true,
		"cost_vp": 0,
		"map_id": "cindervault",
		"homeworld": "Cindervault — Obsidian Caldera",
		"accent_color": Color("#fb923c"),
		"trait_id": "magma_sunder",
		"trait_name": "Magma Sunder",
		"trait_desc": "+35% Bonus Damage to Energy Shields & attacks melt -2 Enemy Armor for 3s.",
		"deity_name": "Ignarok, the Furnace Lord",
		"deity_model": "hero_pyronis",
		"deity_passive_id": "caldera_cleave",
		"deity_passive_name": "Caldera Cleave",
		"deity_passive_desc": "Deity basic attacks cleave in a +1.8m molten radius & shred armor.",
		"strong_vs": ["aetherian", "meridian", "cryovex"],
		"weak_vs": ["nocthral", "sylvanora"],
		"counter_summary": "Melts Energy Shields & High Armor • Pressured by Fast Regen Swarms",
		"mastery_title": "Forgemaster of Cindervault",
		"lore": "Obsidian-clad smiths born inside the restless mantle of Cindervault. They cast Primordial Golems inside planetary magma crucibles so every shield and steel bastion across the cosmos runs molten at their feet.",
		"ui_theme": {
			"chrome": "industrial_steel",
			"splash_path": "res://assets/ui/splashes/splash_pyronis.png",
			"crest_path": "res://assets/ui/crests/crest_pyronis.png",
			"bg_deep": Color("#130805"),
			"bg_panel": Color(0.125, 0.056, 0.032, 0.94),
			"bg_recessed": Color(0.082, 0.034, 0.020, 0.96),
			"gold": Color("#FB923C"),
			"gold_bright": Color("#FED7AA"),
			"accent": Color("#38BDF8"),
			"accent_bright": Color("#BAE6FD"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Cinder Knight", "short": "Cinder", "model": "pyronis_cinderknight", "hint": "Shield-Melt • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Ember Pup", "short": "Ember Pup", "model": "pyronis_emberpup", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Magma Cannon", "short": "Magma", "model": "pyronis_magma", "hint": "Slag AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Slag Bow", "short": "Slag Bow", "model": "pyronis_slagbow", "hint": "Armor-Pierce • Shreds Vanguard"},
		],
	},
	{
		"id": "sylvanora",
		"name": "The Sylvanora Rootbound",
		"short": "Sylvanora",
		"archetype": "Bioluminescent Living Stone",
		"starter": true,
		"cost_vp": 0,
		"map_id": "verdantia",
		"homeworld": "Verdantia — Bioluminescent Canopy",
		"accent_color": Color("#34d399"),
		"trait_id": "verdant_overgrowth",
		"trait_name": "Verdant Overgrowth",
		"trait_desc": "+12% Army Spawn Rate & units regenerate +2.5% Max HP/s out of sustained fire.",
		"deity_name": "Elderoot, the World-Heart",
		"deity_model": "hero_sylvanora",
		"deity_passive_id": "living_roots",
		"deity_passive_name": "Living Roots Renewal",
		"deity_passive_desc": "Whenever Deity or nearby allies score a kill, heals nearby allies +22 HP.",
		"strong_vs": ["pyronis", "meridian"],
		"weak_vs": ["solari", "aetherian", "voidborn"],
		"counter_summary": "Out-Swarms & Out-Sustains Slow Foes • Weak to Solari Anti-Heal",
		"mastery_title": "Keeper of Verdantia",
		"lore": "Sentient monoliths overgrown with sapphire-veined roots from the canopy moon of Verdantia. They awaken the World-Heart Golem to reclaim sterile metal worlds into thriving cosmic sanctuaries.",
		"ui_theme": {
			"chrome": "verdant_stone",
			"splash_path": "res://assets/ui/splashes/splash_sylvanora.png",
			"crest_path": "res://assets/ui/crests/crest_sylvanora.png",
			"bg_deep": Color("#04120C"),
			"bg_panel": Color(0.032, 0.105, 0.072, 0.94),
			"bg_recessed": Color(0.020, 0.068, 0.046, 0.96),
			"gold": Color("#C6A15B"),
			"gold_bright": Color("#A7F3D0"),
			"accent": Color("#34D399"),
			"accent_bright": Color("#6EE7B7"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Oakguard Titan", "short": "Oakguard", "model": "sylvanora_oakguard", "hint": "Regen Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Thornling", "short": "Thornling", "model": "sylvanora_thornling", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Sporecaster", "short": "Spore", "model": "sylvanora_spore", "hint": "Bio AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Vinebow Warden", "short": "Vinebow", "model": "sylvanora_vinebow", "hint": "Thorn Volley • Shreds Vanguard"},
		],
	},
	# --- Locked Day-1 Codex Expansion Races (#9 & #10 toward the 100-Race Pantheon!) ---
	{
		"id": "abyssal",
		"name": "The Abyssal Tideborn",
		"short": "Abyssal",
		"archetype": "Deep-Sea Coral Leviathans",
		"starter": false,
		"cost_vp": 500,
		"map_id": "glaciar",
		"homeworld": "Pelagios — Sunken Trench Sanctuary",
		"accent_color": Color("#2dd4bf"),
		"trait_id": "tidal_undertow",
		"trait_name": "Tidal Undertow",
		"trait_desc": "+12% Max HP & attacks pull/slow enemy tempo by 10% for 2s.",
		"deity_name": "Thalassor, the Trench Sovereign",
		"deity_model": "hero_cryovex",
		"deity_passive_id": "glacial_chill",
		"deity_passive_name": "Abyssal Surge",
		"deity_passive_desc": "Heavy strikes slow nearby foes by 20% in the crushing deep.",
		"strong_vs": ["pyronis", "nocthral"],
		"weak_vs": ["voidborn", "aetherian"],
		"counter_summary": "Resists Burst & Slows Brawlers • Vulnerable to Range Kite",
		"mastery_title": "Leviathan of Pelagios",
		"lore": "Barnacle-forged titans surfacing from the crushing ocean trenches of Pelagios to drown the stars beneath an ancient tide.",
		"ui_theme": {
			"chrome": "glacial_crystal",
			"splash_path": "res://assets/ui/splashes/splash_cryovex.png",
			"crest_path": "res://assets/ui/crests/crest_abyssal.png",
			"bg_deep": Color("#041315"),
			"bg_panel": Color(0.028, 0.105, 0.115, 0.94),
			"bg_recessed": Color(0.018, 0.068, 0.075, 0.96),
			"gold": Color("#5EEAD4"),
			"gold_bright": Color("#CCFBF1"),
			"accent": Color("#2DD4BF"),
			"accent_bright": Color("#99F6E4"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Trenchbreaker", "short": "Breaker", "model": "cryovex_glacier", "hint": "Coral Brute • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Reef Skitter", "short": "Reef", "model": "hound", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Brine Mortar", "short": "Brine", "model": "cryovex_rime", "hint": "Tide AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Pearl Harpoon", "short": "Harpoon", "model": "bolt", "hint": "Ranged • Shreds Vanguard"},
		],
	},
	{
		"id": "chronos",
		"name": "The Chronos Automata",
		"short": "Chronos",
		"archetype": "Astrolabe Clockwork Watchers",
		"starter": false,
		"cost_vp": 650,
		"map_id": "vaelora",
		"homeworld": "Tempora — Clockwork Orrery",
		"accent_color": Color("#fbbf24"),
		"trait_id": "temporal_surge",
		"trait_name": "Temporal Surge",
		"trait_desc": "+10% Spawn Cadence & +10% Attack Speed across all clockwork units.",
		"deity_name": "Aion, the Pendulum Deity",
		"deity_model": "hero_golem",
		"deity_passive_id": "aegis_pulse",
		"deity_passive_name": "Chrono Rewind",
		"deity_passive_desc": "Every 4.5s restores +18 Energy Shield to nearby allied constructs.",
		"strong_vs": ["meridian", "sylvanora"],
		"weak_vs": ["cryovex", "nocthral"],
		"counter_summary": "High Tempo Macro & Attack Rate • Checked by Hard Chill & Burst",
		"mastery_title": "Horologist of Tempora",
		"lore": "Gilded pendulum constructs orbitally wound at the dawn of time, marching in razor-accurate cadences to synchronize every world.",
		"ui_theme": {
			"chrome": "astral_gold",
			"splash_path": "res://assets/ui/splashes/splash_aetherian.png",
			"crest_path": "res://assets/ui/crests/crest_chronos.png",
			"bg_deep": Color("#0D0B07"),
			"bg_panel": Color(0.088, 0.072, 0.042, 0.94),
			"bg_recessed": Color(0.055, 0.045, 0.026, 0.96),
			"gold": Color("#FBBF24"),
			"gold_bright": Color("#FEF08A"),
			"accent": Color("#38BDF8"),
			"accent_bright": Color("#7DD3FC"),
		},
		"units": [
			{"slot": "blade", "role": "vanguard", "hotkey": "Z", "name": "Pendulum Guard", "short": "Pendulum", "model": "blade", "hint": "Heavy Melee • Beats Swarm"},
			{"slot": "hound", "role": "swarm", "hotkey": "X", "name": "Tick Hound", "short": "Ticker", "model": "hound", "hint": "Fast 3x • Beats Marksman"},
			{"slot": "ember", "role": "disruptor", "hotkey": "C", "name": "Brass Astrolabe", "short": "Astrolabe", "model": "ember", "hint": "Arc AoE • Melts Swarm"},
			{"slot": "bolt", "role": "marksman", "hotkey": "V", "name": "Sundial Lancer", "short": "Sundial", "model": "bolt", "hint": "Ray • Shreds Vanguard"},
		],
	},
]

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
	"solari": {
		"core": {"model": "solari_core", "name": "Solar Sanctuary"},
		"pylon": {"model": "solari_pylon", "name": "Prism Obelisk"},
		"mini_factory": {"model": "solari_outpost", "name": "Sun Shrine"},
	},
	"cryovex": {
		"core": {"model": "cryovex_core", "name": "Glacial Nexus"},
		"pylon": {"model": "cryovex_pylon", "name": "Frost Spire"},
		"mini_factory": {"model": "cryovex_outpost", "name": "Rime Conduit"},
	},
	"voidborn": {
		"core": {"model": "voidborn_core", "name": "Singularity Core"},
		"pylon": {"model": "voidborn_pylon", "name": "Null Obelisk"},
		"mini_factory": {"model": "voidborn_outpost", "name": "Rift Gate"},
	},
	"pyronis": {
		"core": {"model": "pyronis_core", "name": "Caldera Foundry"},
		"pylon": {"model": "pyronis_pylon", "name": "Slag Tower"},
		"mini_factory": {"model": "pyronis_outpost", "name": "Anvil Forge"},
	},
	"sylvanora": {
		"core": {"model": "sylvanora_core", "name": "World-Tree Heart"},
		"pylon": {"model": "sylvanora_pylon", "name": "Thorn Sentinel"},
		"mini_factory": {"model": "sylvanora_outpost", "name": "Spore Grove"},
	},
}
const STRUCTURE_SET_FALLBACK := {
	"abyssal": "cryovex",
	"chronos": "aetherian",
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

static func get_all_race_ids() -> Array[String]:
	var out: Array[String] = []
	for r in RACES:
		out.append(str(r["id"]))
	return out

static func get_race_theme(race_id: String) -> Dictionary:
	var r := get_race(race_id)
	return r.get("ui_theme", {}) as Dictionary

static func get_counter_score(candidate_id: String, enemy_races: Array[String]) -> float:
	var r := get_race(candidate_id)
	var strong: Array = r.get("strong_vs", [])
	var weak: Array = r.get("weak_vs", [])
	var score := 0.0
	for er in enemy_races:
		if strong.has(er):
			score += 1.0
		if weak.has(er):
			score -= 0.9
	return score

static func get_race_avatars(race_id: String) -> Array[Dictionary]:
	var r := get_race(race_id)
	var out: Array[Dictionary] = []
	var lv := 1
	for u_raw in r["units"]:
		var u: Dictionary = u_raw
		out.append({
			"id": "%s:%s" % [race_id, str(u["slot"])],
			"race_id": race_id,
			"name": str(u["name"]),
			"portrait_key": str(u["model"]),
			"req_level": lv,
			"is_awakened": false,
		})
		lv += 1
	out.append({
		"id": "%s:deity" % race_id,
		"race_id": race_id,
		"name": str(r.get("deity_name", "Primordial Deity")),
		"portrait_key": str(r.get("deity_model", "hero_golem")),
		"req_level": 5,
		"is_awakened": false,
	})
	out.append({
		"id": "%s:awakened" % race_id,
		"race_id": race_id,
		"name": "%s (Awakened)" % str(r.get("short", race_id)),
		"portrait_key": str(r.get("deity_model", "hero_golem")),
		"req_level": 10,
		"is_awakened": true,
	})
	return out

# Cosmetic Hero Golem Skins (zero pay-to-win stats, unlockable via Valor Points or Race Mastery)
const HERO_SKINS := [
	{
		"id": "monolith",
		"name": "Carved Monolith",
		"cost_vp": 0,
		"desc": "Ancient weathered stone vessel with natural team-colored runes.",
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
	{
		"id": "gold_ascended",
		"name": "Gold-Trimmed Deity",
		"cost_vp": 0,
		"mastery_only": true,
		"desc": "Unlocked at Race Mastery Lv 8 on any civilization: radiant gilded Deity armor trim.",
		"stone_tint": Color(1.12, 1.04, 0.88),
		"use_team_color": true,
		"armor_tint": Color("#facc15"),
		"glow_tint": Color("#fde047"),
	},
]

static func get_hero_skin(skin_id: String) -> Dictionary:
	for s in HERO_SKINS:
		if s["id"] == skin_id:
			return s
	return HERO_SKINS[0]
