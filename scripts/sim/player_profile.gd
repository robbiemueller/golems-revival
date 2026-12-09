class_name PlayerProfile
extends RefCounted

const SAVE_PATH := "user://golems_profile.json"
const CLOUD_FILENAME := "golems_profile.json"

const RANK_DIVISIONS := [
	{"name": "Primordial Apex", "min_mmr": 2000, "color": Color("#fde047")},
	{"name": "Archon",          "min_mmr": 1800, "color": Color("#f43f5e")},
	{"name": "Master",          "min_mmr": 1600, "color": Color("#c084fc")},
	{"name": "Diamond",         "min_mmr": 1400, "color": Color("#38bdf8")},
	{"name": "Platinum",        "min_mmr": 1200, "color": Color("#2dd4bf")},
	{"name": "Gold",            "min_mmr": 1050, "color": Color("#facc15")},
	{"name": "Silver",          "min_mmr": 900,  "color": Color("#cbd5e1")},
	{"name": "Bronze",          "min_mmr": 0,    "color": Color("#cd7f32")},
]

# 10-Level Race Mastery Progression Track
const MASTERY_XP_THRESHOLDS := [0, 100, 250, 450, 700, 1050, 1450, 1950, 2550, 3250, 4100]
const MASTERY_BONUS_VP := {2: 50, 4: 75, 6: 100, 8: 125, 10: 200}

const BORDER_STYLES := [
	{"id": "default", "name": "Sanctuary Rim", "req_level": 0, "color": Color("#94a3b8")},
	{"id": "mythic_anim", "name": "Mythic Astral Foil", "req_level": 7, "color": Color("#facc15")},
]

const BANNER_STYLES := [
	{"id": "default", "name": "Standard Sigil", "req_level": 0, "color": Color("#64748b")},
	{"id": "ascended_banner", "name": "Pantheon Heraldic Flair", "req_level": 9, "color": Color("#38bdf8")},
]

var commander_name: String = "Commander"
var valor_points: int = 250
var mmr: int = 1000
var peak_mmr: int = 1000
var ranked_games_played: int = 0
var season_id: int = 1
var wins: int = 0
var losses: int = 0
var total_kills: int = 0
var selected_race: String = "aetherian"
var selected_map: String = "vaelora"
var selected_hero_skin: String = "monolith"
var selected_ui_theme: String = "aetherian"
var auto_match_hud_theme: bool = false
var health_bar_mode: String = "damaged" # "damaged", "always"
var quick_cast: bool = false
var edge_scroll_speed: float = 1.0
var minimap_right_click: String = "move" # "move", "attack_move", "disabled"
var show_range_rings: bool = true
var equipped_avatar: String = "aetherian:blade"
var equipped_border: String = "default"
var equipped_title: String = ""
var equipped_banner: String = "default"
var unlocked_races: Array[String] = []
var unlocked_skins: Array[String] = ["monolith"]
var race_mastery: Dictionary = {} # race_id -> {"xp": int, "level": int, "games": int, "wins": int, "kills": int}
var match_history: Array[Dictionary] = []

func _init() -> void:
	for sr in RaceRegistry.get_starter_race_ids():
		if not unlocked_races.has(sr):
			unlocked_races.append(sr)
	_ensure_mastery_entries()
	load_profile()

func _ensure_mastery_entries() -> void:
	for rid in RaceRegistry.get_all_race_ids():
		if not race_mastery.has(rid):
			race_mastery[rid] = {"xp": 0, "level": 0, "games": 0, "wins": 0, "kills": 0}

func get_race_mastery(race_id: String) -> Dictionary:
	_ensure_mastery_entries()
	return race_mastery.get(race_id, {"xp": 0, "level": 0, "games": 0, "wins": 0, "kills": 0}) as Dictionary

func get_race_level(race_id: String) -> int:
	return int(get_race_mastery(race_id).get("level", 0))

func get_highest_mastery_level() -> int:
	var best := 0
	for rid_raw in race_mastery.keys():
		var lv := int((race_mastery[rid_raw] as Dictionary).get("level", 0))
		if lv > best:
			best = lv
	return best

static func level_for_xp(xp: int) -> int:
	var lvl := 0
	for i in range(1, MASTERY_XP_THRESHOLDS.size()):
		if xp >= int(MASTERY_XP_THRESHOLDS[i]):
			lvl = i
	return mini(10, lvl)

static func get_level_reward_label(level: int, race_id: String = "aetherian") -> String:
	var r := RaceRegistry.get_race(race_id)
	var units: Array = r.get("units", [])
	match level:
		1, 2, 3, 4:
			var uname := str((units[level - 1] as Dictionary)["short"]) if level - 1 < units.size() else "Unit"
			var vp_str := " (+%d VP)" % int(MASTERY_BONUS_VP[level]) if MASTERY_BONUS_VP.has(level) else ""
			return "%s Unit Avatar%s" % [uname, vp_str]
		5:
			return "%s Deity Avatar" % str(r.get("short", race_id))
		6:
			return "Title: '%s' (+100 VP)" % str(r.get("mastery_title", "Champion"))
		7:
			return "Mythic Animated Avatar Border"
		8:
			return "Gold-Trimmed Deity Skin (+125 VP)"
		9:
			return "Pantheon Banner Flair"
		10:
			return "Awakened Foil Deity Avatar (+200 VP)"
	return ""

func is_avatar_unlocked(avatar_id: String) -> bool:
	var parts := avatar_id.split(":")
	if parts.size() != 2:
		return avatar_id == "aetherian:blade"
	var rid := parts[0]
	var slot := parts[1]
	if rid == "aetherian" and slot == "blade":
		return true
	var lvl := get_race_level(rid)
	var r := RaceRegistry.get_race(rid)
	var units: Array = r.get("units", [])
	for i in range(units.size()):
		if str((units[i] as Dictionary)["slot"]) == slot:
			return lvl >= (i + 1)
	if slot == "deity":
		return lvl >= 5
	if slot == "awakened":
		return lvl >= 10
	return false

func is_border_unlocked(border_id: String) -> bool:
	if border_id == "default":
		return true
	return get_highest_mastery_level() >= 7

func is_banner_unlocked(banner_id: String) -> bool:
	if banner_id == "default":
		return true
	return get_highest_mastery_level() >= 9

func is_title_unlocked(title_str: String) -> bool:
	if title_str == "":
		return true
	for r in RaceRegistry.RACES:
		if str(r.get("mastery_title", "")) == title_str:
			return get_race_level(str(r["id"])) >= 6
	return false

func is_race_unlocked(race_id: String) -> bool:
	return unlocked_races.has(race_id)

func unlock_race(race_id: String) -> bool:
	if is_race_unlocked(race_id):
		return true
	var r := RaceRegistry.get_race(race_id)
	var cost: int = int(r.get("cost_vp", 500))
	if valor_points < cost:
		return false
	valor_points -= cost
	unlocked_races.append(race_id)
	selected_race = race_id
	selected_ui_theme = race_id
	save_profile()
	return true

func is_skin_unlocked(skin_id: String) -> bool:
	if skin_id == "gold_ascended":
		return get_highest_mastery_level() >= 8 or unlocked_skins.has("gold_ascended")
	return unlocked_skins.has(skin_id)

func unlock_skin(skin_id: String) -> bool:
	if is_skin_unlocked(skin_id):
		selected_hero_skin = skin_id
		save_profile()
		return true
	var s := RaceRegistry.get_hero_skin(skin_id)
	if bool(s.get("mastery_only", false)):
		return false
	var cost: int = int(s.get("cost_vp", 300))
	if valor_points < cost:
		return false
	valor_points -= cost
	unlocked_skins.append(skin_id)
	selected_hero_skin = skin_id
	save_profile()
	return true

func get_display_title() -> String:
	return equipped_title if equipped_title != "" else get_rank_title()

func get_rank_title(target_mmr: int = -1) -> String:
	var m := mmr if target_mmr < 0 else target_mmr
	for div in RANK_DIVISIONS:
		if m >= int(div["min_mmr"]):
			return str(div["name"])
	return "Bronze"

func get_rank_color(target_mmr: int = -1) -> Color:
	var m := mmr if target_mmr < 0 else target_mmr
	for div in RANK_DIVISIONS:
		if m >= int(div["min_mmr"]):
			return div["color"] as Color
	return Color("#cd7f32")

func calculate_elo_delta(placement: int, total_players: int, lobby_avg_mmr: int) -> int:
	var n := maxi(2, total_players)
	var clamped_p := clampi(placement, 1, n)
	var actual := float(n - clamped_p) / float(n - 1)
	var expected := 1.0 / (1.0 + pow(10.0, float(lobby_avg_mmr - mmr) / 400.0))
	var k_factor := 56.0 if ranked_games_played < 10 else 38.0
	return int(roundf(k_factor * (actual - expected)))

func award_race_mastery(race_id: String, xp_gain: int, won: bool, kills: int) -> Dictionary:
	_ensure_mastery_entries()
	var m: Dictionary = (race_mastery.get(race_id, {"xp": 0, "level": 0, "games": 0, "wins": 0, "kills": 0}) as Dictionary).duplicate()
	var old_lvl := int(m.get("level", 0))
	var new_xp := int(m.get("xp", 0)) + maxi(0, xp_gain)
	var new_lvl := level_for_xp(new_xp)
	m["xp"] = new_xp
	m["level"] = new_lvl
	m["games"] = int(m.get("games", 0)) + 1
	m["wins"] = int(m.get("wins", 0)) + (1 if won else 0)
	m["kills"] = int(m.get("kills", 0)) + maxi(0, kills)
	race_mastery[race_id] = m

	var unlocks: Array[String] = []
	var bonus_vp := 0
	for lvl in range(old_lvl + 1, new_lvl + 1):
		if MASTERY_BONUS_VP.has(lvl):
			var b := int(MASTERY_BONUS_VP[lvl])
			bonus_vp += b
			valor_points += b
		if lvl == 8 and not unlocked_skins.has("gold_ascended"):
			unlocked_skins.append("gold_ascended")
		unlocks.append(get_level_reward_label(lvl, race_id))
	return {
		"xp_gained": xp_gain,
		"old_level": old_lvl,
		"new_level": new_lvl,
		"new_unlocks": unlocks,
		"bonus_vp": bonus_vp,
	}

func record_match(won: bool, kills: int, is_ranked: bool) -> Dictionary:
	return record_match_detailed(1 if won else 5, 8, mmr, kills, is_ranked, selected_race, selected_map)

func record_match_detailed(
	placement: int,
	total_players: int,
	lobby_avg_mmr: int,
	kills: int,
	is_ranked: bool,
	race_id: String,
	map_id: String
) -> Dictionary:
	var won := (placement == 1)
	var vp_earned := (120 if won else 55) + mini(120, kills / 4)
	valor_points += vp_earned
	total_kills += kills
	if won:
		wins += 1
	else:
		losses += 1

	var mmr_delta := 0
	if is_ranked:
		mmr_delta = calculate_elo_delta(placement, total_players, lobby_avg_mmr)
		mmr = maxi(600, mmr + mmr_delta)
		peak_mmr = maxi(peak_mmr, mmr)
		ranked_games_played += 1

	var xp_gain := (180 if won else (130 if placement <= 3 else 95)) + mini(140, kills / 3)
	var m_res := award_race_mastery(race_id, xp_gain, won, kills)

	match_history.push_front({
		"unix": int(Time.get_unix_time_from_system()),
		"queue": "ranked" if is_ranked else "casual",
		"placement": placement,
		"total_players": maxi(2, total_players),
		"kills": kills,
		"mmr_delta": mmr_delta,
		"mmr_after": mmr,
		"race_id": race_id,
		"map_id": map_id,
	})
	if match_history.size() > 15:
		match_history.resize(15)

	save_profile()
	return {
		"vp_earned": vp_earned + int(m_res["bonus_vp"]),
		"mmr_delta": mmr_delta,
		"placement": placement,
		"xp_gained": int(m_res["xp_gained"]),
		"old_level": int(m_res["old_level"]),
		"new_level": int(m_res["new_level"]),
		"new_unlocks": m_res["new_unlocks"],
		"bonus_vp": int(m_res["bonus_vp"]),
	}

func _to_dict() -> Dictionary:
	return {
		"commander_name": commander_name,
		"valor_points": valor_points,
		"mmr": mmr,
		"peak_mmr": peak_mmr,
		"ranked_games_played": ranked_games_played,
		"season_id": season_id,
		"wins": wins,
		"losses": losses,
		"total_kills": total_kills,
		"selected_race": selected_race,
		"selected_map": selected_map,
		"selected_hero_skin": selected_hero_skin,
		"selected_ui_theme": selected_ui_theme,
		"auto_match_hud_theme": auto_match_hud_theme,
		"health_bar_mode": health_bar_mode,
		"quick_cast": quick_cast,
		"edge_scroll_speed": edge_scroll_speed,
		"minimap_right_click": minimap_right_click,
		"show_range_rings": show_range_rings,
		"equipped_avatar": equipped_avatar,
		"equipped_border": equipped_border,
		"equipped_title": equipped_title,
		"equipped_banner": equipped_banner,
		"unlocked_races": unlocked_races,
		"unlocked_skins": unlocked_skins,
		"race_mastery": race_mastery,
		"match_history": match_history,
	}

func _apply_dict(parsed: Dictionary) -> void:
	commander_name = str(parsed.get("commander_name", commander_name)).strip_edges()
	if commander_name == "":
		commander_name = "Commander"
	valor_points = int(parsed.get("valor_points", valor_points))
	mmr = int(parsed.get("mmr", mmr))
	peak_mmr = maxi(mmr, int(parsed.get("peak_mmr", peak_mmr)))
	ranked_games_played = int(parsed.get("ranked_games_played", ranked_games_played))
	season_id = int(parsed.get("season_id", season_id))
	wins = int(parsed.get("wins", wins))
	losses = int(parsed.get("losses", losses))
	total_kills = int(parsed.get("total_kills", total_kills))
	selected_race = str(parsed.get("selected_race", selected_race))
	selected_map = str(parsed.get("selected_map", selected_map))
	selected_hero_skin = str(parsed.get("selected_hero_skin", selected_hero_skin))
	selected_ui_theme = str(parsed.get("selected_ui_theme", selected_ui_theme))
	auto_match_hud_theme = bool(parsed.get("auto_match_hud_theme", auto_match_hud_theme))
	var hbm := str(parsed.get("health_bar_mode", health_bar_mode))
	health_bar_mode = hbm if (hbm == "always" or hbm == "damaged") else "damaged"
	quick_cast = bool(parsed.get("quick_cast", quick_cast))
	edge_scroll_speed = clampf(float(parsed.get("edge_scroll_speed", edge_scroll_speed)), 0.5, 2.0)
	var mrc := str(parsed.get("minimap_right_click", minimap_right_click))
	minimap_right_click = mrc if (mrc == "move" or mrc == "attack_move" or mrc == "disabled") else "move"
	show_range_rings = bool(parsed.get("show_range_rings", show_range_rings))
	equipped_avatar = str(parsed.get("equipped_avatar", equipped_avatar))
	equipped_border = str(parsed.get("equipped_border", equipped_border))
	equipped_title = str(parsed.get("equipped_title", equipped_title))
	equipped_banner = str(parsed.get("equipped_banner", equipped_banner))
	var arr = parsed.get("unlocked_races", null)
	if arr is Array:
		unlocked_races.clear()
		for r in arr:
			unlocked_races.append(str(r))
	var sarr = parsed.get("unlocked_skins", null)
	if sarr is Array:
		unlocked_skins.clear()
		for sk in sarr:
			unlocked_skins.append(str(sk))
	var rm = parsed.get("race_mastery", null)
	if rm is Dictionary:
		for rid_raw in (rm as Dictionary).keys():
			var d = (rm as Dictionary)[rid_raw]
			if d is Dictionary:
				race_mastery[str(rid_raw)] = (d as Dictionary).duplicate()
	var harr = parsed.get("match_history", null)
	if harr is Array:
		match_history.clear()
		for h_raw in harr:
			if h_raw is Dictionary:
				match_history.append((h_raw as Dictionary).duplicate())
	for sr in RaceRegistry.get_starter_race_ids():
		if not unlocked_races.has(sr):
			unlocked_races.append(sr)
	if not is_race_unlocked(selected_ui_theme):
		selected_ui_theme = selected_race if is_race_unlocked(selected_race) else "aetherian"
	if not unlocked_skins.has("monolith"):
		unlocked_skins.append("monolith")
	_ensure_mastery_entries()

func save_profile(steam: SteamPlatform = null) -> void:
	var txt := JSON.stringify(_to_dict(), "\t")
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()
	if steam != null and steam.is_available():
		steam.cloud_write_json(CLOUD_FILENAME, txt)

func load_profile(steam: SteamPlatform = null) -> void:
	if steam != null and steam.is_available():
		var cloud_txt := steam.cloud_read_json(CLOUD_FILENAME)
		if cloud_txt != "":
			var cparsed = JSON.parse_string(cloud_txt)
			if cparsed is Dictionary:
				_apply_dict(cparsed as Dictionary)
				return
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		_apply_dict(parsed as Dictionary)
