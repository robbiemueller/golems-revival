class_name ReplayManager
extends RefCounted

const REPLAY_DIR := "user://replays"
const LAST_REPLAY_PATH := "user://replays/last_match.json"

static func _serialize_val(v):
	if v is Vector2:
		var vec := v as Vector2
		return {"__vec2__": true, "x": vec.x, "y": vec.y}
	if v is Dictionary:
		var out := {}
		for k in (v as Dictionary).keys():
			out[k] = _serialize_val((v as Dictionary)[k])
		return out
	if v is Array:
		var arr := []
		for item in (v as Array):
			arr.append(_serialize_val(item))
		return arr
	return v

static func _deserialize_val(v):
	if v is Dictionary:
		var d := v as Dictionary
		if bool(d.get("__vec2__", false)):
			return Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0)))
		var out := {}
		for k in d.keys():
			out[k] = _deserialize_val(d[k])
		return out
	if v is Array:
		var arr := []
		for item in (v as Array):
			arr.append(_deserialize_val(item))
		return arr
	return v

static func build_replay_payload(sim: GolemSim) -> Dictionary:
	var payload := {
		"version": 1,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"duration_seconds": sim.elapsed_seconds,
		"total_ticks": sim.tick,
		"config": _serialize_val(sim.initial_config),
		"commands": _serialize_val(sim.recorded_commands),
	}
	return payload

static func replay_to_json(sim: GolemSim) -> String:
	return JSON.stringify(build_replay_payload(sim))

static func parse_replay_json(txt: String) -> Dictionary:
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return {}
	return _deserialize_val(parsed) as Dictionary

static func save_replay(sim: GolemSim, path: String = LAST_REPLAY_PATH) -> bool:
	if sim == null:
		return false
	DirAccess.make_dir_recursive_absolute(REPLAY_DIR)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(replay_to_json(sim))
	f.close()
	return true

static func has_last_replay() -> bool:
	return FileAccess.file_exists(LAST_REPLAY_PATH)

static func load_replay(path: String = LAST_REPLAY_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	return parse_replay_json(txt)
