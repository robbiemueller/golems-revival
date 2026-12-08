class_name LeaderboardService
extends Node

signal cloud_ladder_updated

const SEED_COMMANDERS := [
	{"name": "Kaelen_Vael",  "mmr": 2140, "race_id": "aetherian", "wins": 148},
	{"name": "MalakorApex",  "mmr": 2035, "race_id": "nocthral",  "wins": 132},
	{"name": "IronValkyrie", "mmr": 1910, "race_id": "meridian",  "wins": 119},
	{"name": "SolariPrime",  "mmr": 1825, "race_id": "solari",    "wins": 104},
	{"name": "CryoLattice",  "mmr": 1730, "race_id": "cryovex",   "wins": 96},
	{"name": "VoidHeretic",  "mmr": 1645, "race_id": "voidborn",  "wins": 89},
	{"name": "ArchonZeta",   "mmr": 1560, "race_id": "aetherian", "wins": 78},
	{"name": "BloodFrenzy",  "mmr": 1475, "race_id": "nocthral",  "wins": 71},
	{"name": "TerraBastion", "mmr": 1390, "race_id": "meridian",  "wins": 63},
	{"name": "MonolithX",    "mmr": 1295, "race_id": "aetherian", "wins": 54},
	{"name": "ViperMain",    "mmr": 1190, "race_id": "meridian",  "wins": 45},
	{"name": "SkitterSwarm", "mmr": 1095, "race_id": "nocthral",  "wins": 36},
	{"name": "NovaInitiate", "mmr": 990,  "race_id": "aetherian", "wins": 22},
	{"name": "OrbitalWatch", "mmr": 910,  "race_id": "meridian",  "wins": 14},
]

var cloud_endpoint_url: String = ""
var cloud_status: String = "Local Season 1 Ladder Active"
var _http: HTTPRequest
var _remote_entries: Array[Dictionary] = []

func _ready() -> void:
	cloud_endpoint_url = OS.get_environment("GOLEMS_CLOUD_URL").strip_edges()
	_http = HTTPRequest.new()
	add_child(_http)
	_http.request_completed.connect(_on_http_completed)
	if cloud_endpoint_url != "":
		cloud_status = "Cloud Ladder Configured (%s)" % cloud_endpoint_url

func sync_cloud_ladder(profile: PlayerProfile) -> void:
	if cloud_endpoint_url == "" or profile == null:
		return
	var payload := JSON.stringify({
		"commander_name": profile.commander_name,
		"mmr": profile.mmr,
		"race_id": profile.selected_race,
		"wins": profile.wins,
		"losses": profile.losses,
	})
	var headers := ["Content-Type: application/json"]
	var err := _http.request(cloud_endpoint_url.trim_suffix("/") + "/ladder", headers, HTTPClient.METHOD_POST, payload)
	if err == OK:
		cloud_status = "Syncing Cloud Ladder..."

func _on_http_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code != 200:
		cloud_status = "Cloud Offline (Using Local Season 1 Ladder)"
		return
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if parsed is Array:
		_remote_entries.clear()
		for item in parsed:
			if item is Dictionary:
				_remote_entries.append((item as Dictionary).duplicate())
		cloud_status = "Cloud Ladder Synced (%d entries)" % _remote_entries.size()
		cloud_ladder_updated.emit()

func get_ladder_entries(profile: PlayerProfile) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not _remote_entries.is_empty():
		for r in _remote_entries:
			entries.append({
				"name": str(r.get("name", "Commander")),
				"mmr": int(r.get("mmr", 1000)),
				"race_id": str(r.get("race_id", "aetherian")),
				"wins": int(r.get("wins", 0)),
				"is_self": false,
			})
	else:
		for s in SEED_COMMANDERS:
			entries.append({
				"name": str(s["name"]),
				"mmr": int(s["mmr"]),
				"race_id": str(s["race_id"]),
				"wins": int(s["wins"]),
				"is_self": false,
			})

	if profile != null:
		entries.append({
			"name": profile.commander_name,
			"mmr": profile.mmr,
			"race_id": profile.selected_race,
			"wins": profile.wins,
			"is_self": true,
		})

	entries.sort_custom(func(a, b):
		if int(a["mmr"]) != int(b["mmr"]):
			return int(a["mmr"]) > int(b["mmr"])
		return bool(a["is_self"])
	)
	for i in range(entries.size()):
		entries[i]["rank"] = i + 1
	return entries
