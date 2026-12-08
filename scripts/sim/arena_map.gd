class_name ArenaMap
extends RefCounted

const ARENA_RADIUS := 100.0
const PLAYABLE_RADIUS := 95.0
const CENTER_RADIUS := 15.0
const BASE_RING_RADIUS := 80.0
const OUTPOST_RING_RADIUS := 52.0
const PILLAR_RING_RADIUS := 34.0
const PILLAR_RADIUS := 3.4

var map_id: String = "vaelora"
var bases: Array[Dictionary] = []
var pillars: Array[Vector2] = []

func _init(p_map_id: String = "vaelora") -> void:
	map_id = p_map_id
	_build_symmetry()

func _build_symmetry() -> void:
	bases.clear()
	pillars.clear()

	for i in range(8):
		# Slot 0 placed at bottom-front so player starts looking cleanly up into the arena
		var angle := (float(i) * PI * 0.25) + PI * 0.5
		var dir := Vector2(cos(angle), sin(angle))
		var perp := Vector2(-dir.y, dir.x)

		var core_pos := dir * BASE_RING_RADIUS
		var spawn_pos := dir * (BASE_RING_RADIUS - 6.5)
		var rally_default := dir * (BASE_RING_RADIUS - 11.5)
		var shrine_pos := core_pos + perp * 6.4
		var outpost_pos := dir * OUTPOST_RING_RADIUS

		var pylons := [
			core_pos - dir * 6.0 + perp * 6.5,
			core_pos - dir * 6.0 - perp * 6.5,
		]

		bases.append({
			"player_id": i,
			"angle": angle,
			"dir": dir,
			"core_pos": core_pos,
			"spawn_pos": spawn_pos,
			"rally_default": rally_default,
			"shrine_pos": shrine_pos,
			"outpost_pos": outpost_pos,
			"pylons": pylons,
		})

		# Cover pillars halfway between radial lanes (varied tactically per Homeworld Map!)
		var mid_angle := angle + PI * 0.125
		var pr := PILLAR_RING_RADIUS
		match map_id:
			"malakor": pr = 28.5
			"meridian": pr = 38.5
			"helios": pr = 31.0
			"glaciar": pr = 35.0
			"null_threshold": pr = 29.5
			"cindervault": pr = 33.5
			"verdantia": pr = 36.5
		pillars.append(Vector2(cos(mid_angle), sin(mid_angle)) * pr)

	if map_id == "malakor" or map_id == "cindervault" or map_id == "null_threshold":
		# 4 outer tactical flank monoliths for ambush corridors
		var outer_r := 56.0 if map_id == "malakor" else (58.0 if map_id == "cindervault" else 52.0)
		for j in range(4):
			var fa := float(j) * PI * 0.5 + PI * 0.125
			pillars.append(Vector2(cos(fa), sin(fa)) * outer_r)

func clamp_to_arena(pos: Vector2) -> Vector2:
	var dist := pos.length()
	if dist > PLAYABLE_RADIUS and dist > 0.001:
		return pos * (PLAYABLE_RADIUS / dist)
	return pos

func push_out_of_obstacles(pos: Vector2, unit_radius: float) -> Vector2:
	var out := clamp_to_arena(pos)
	for p in pillars:
		var delta := out - p
		var min_d := PILLAR_RADIUS + unit_radius
		var d_sq := delta.length_squared()
		if d_sq < min_d * min_d:
			var d := sqrt(d_sq)
			if d > 0.001:
				out = p + (delta / d) * min_d
			else:
				out = p + Vector2(min_d, 0.0)
	return out

func steer_around_pillars(from: Vector2, target: Vector2) -> Vector2:
	var to_target := target - from
	var dist := to_target.length()
	if dist < 0.001:
		return Vector2.ZERO
	var desired := to_target / dist

	# Smooth tangent deflection around any mid-ring cover pillar ahead
	for p in pillars:
		var to_p := p - from
		var proj := to_p.dot(desired)
		if proj > 0.0 and proj < minf(dist, 9.5):
			var closest := from + desired * proj
			var perp := closest - p
			var clearance := PILLAR_RADIUS + 1.15
			var perp_d := perp.length()
			if perp_d < clearance:
				var away := perp / maxf(perp_d, 0.001)
				if perp_d < 0.05:
					away = Vector2(-desired.y, desired.x)
				desired = (desired + away * (1.35 * (1.0 - perp_d / clearance))).normalized()
	return desired
