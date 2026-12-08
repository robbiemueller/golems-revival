class_name PlayerProfile
extends RefCounted

const SAVE_PATH := "user://golems_profile.json"

var valor_points: int = 250
var mmr: int = 1000
var wins: int = 0
var losses: int = 0
var total_kills: int = 0
var selected_race: String = "aetherian"
var selected_map: String = "vaelora"
var selected_hero_skin: String = "monolith"
var unlocked_races: Array[String] = ["aetherian", "nocthral", "meridian"]
var unlocked_skins: Array[String] = ["monolith"]

func _init() -> void:
	load_profile()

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
	save_profile()
	return true

func is_skin_unlocked(skin_id: String) -> bool:
	return unlocked_skins.has(skin_id)

func unlock_skin(skin_id: String) -> bool:
	if is_skin_unlocked(skin_id):
		selected_hero_skin = skin_id
		save_profile()
		return true
	var s := RaceRegistry.get_hero_skin(skin_id)
	var cost: int = int(s.get("cost_vp", 300))
	if valor_points < cost:
		return false
	valor_points -= cost
	unlocked_skins.append(skin_id)
	selected_hero_skin = skin_id
	save_profile()
	return true

func get_rank_title() -> String:
	if mmr >= 1800:
		return "Primordial Apex"
	if mmr >= 1500:
		return "Archon"
	if mmr >= 1250:
		return "Vanguard"
	if mmr >= 1050:
		return "Ascendant"
	return "Initiate"

func record_match(won: bool, kills: int, is_ranked: bool) -> Dictionary:
	var vp_earned := (120 if won else 55) + mini(120, kills / 4)
	valor_points += vp_earned
	total_kills += kills
	if won:
		wins += 1
	else:
		losses += 1
	var mmr_delta := 0
	if is_ranked:
		mmr_delta = 28 if won else -18
		mmr = maxi(600, mmr + mmr_delta)
	save_profile()
	return {"vp_earned": vp_earned, "mmr_delta": mmr_delta}

func save_profile() -> void:
	var data := {
		"valor_points": valor_points,
		"mmr": mmr,
		"wins": wins,
		"losses": losses,
		"total_kills": total_kills,
		"selected_race": selected_race,
		"selected_map": selected_map,
		"selected_hero_skin": selected_hero_skin,
		"unlocked_races": unlocked_races,
		"unlocked_skins": unlocked_skins,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		valor_points = int(parsed.get("valor_points", valor_points))
		mmr = int(parsed.get("mmr", mmr))
		wins = int(parsed.get("wins", wins))
		losses = int(parsed.get("losses", losses))
		total_kills = int(parsed.get("total_kills", total_kills))
		selected_race = str(parsed.get("selected_race", selected_race))
		selected_map = str(parsed.get("selected_map", selected_map))
		selected_hero_skin = str(parsed.get("selected_hero_skin", selected_hero_skin))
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
	for sr in RaceRegistry.get_starter_race_ids():
		if not unlocked_races.has(sr):
			unlocked_races.append(sr)
	if not unlocked_skins.has("monolith"):
		unlocked_skins.append("monolith")
