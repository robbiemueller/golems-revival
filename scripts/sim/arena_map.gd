class_name ArenaMap
extends RefCounted

const ARENA_RADIUS := 100.0
const PLAYABLE_RADIUS := 95.0
const CENTER_RADIUS := 15.0
const BASE_RING_RADIUS := 80.0
const OUTPOST_RING_RADIUS := 52.0
const PILLAR_RING_RADIUS := 34.0
const PILLAR_RADIUS := 3.4
const CHOKE_RADIUS := 3.8
const BARRICADE_RADIUS := 3.8

var map_id: String = "vaelora"
var bases: Array[Dictionary] = []
var pillars: Array[Vector2] = []
var obstacles: Array[Dictionary] = [] # {pos, radius, kind, yaw, scale}
var barricade_spawns: Array[Dictionary] = [] # {pos, radius, yaw, model_key}

func _init(p_map_id: String = "vaelora") -> void:
	map_id = p_map_id
	_build_symmetry()

func _build_symmetry() -> void:
	bases.clear()
	pillars.clear()
	obstacles.clear()
	barricade_spawns.clear()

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

		# Tactical mid-angle obstacles & chokes varied cleanly per Homeworld Map (all 8-way symmetric!)
		var mid_angle := angle + PI * 0.125
		var pr := PILLAR_RADIUS_FOR(map_id)
		var p_pos := Vector2(cos(mid_angle), sin(mid_angle)) * pr
		pillars.append(p_pos)
		obstacles.append({
			"pos": p_pos, "radius": PILLAR_RADIUS, "kind": "pillar",
			"yaw": mid_angle, "scale": 1.0,
		})

		# Sculpted Choke Wall Formations separating mid-ring pockets
		var choke_r := 46.5 if map_id == "vaelora" else (27.5 if map_id == "cindervault" else 42.0)
		var choke_pos := Vector2(cos(mid_angle), sin(mid_angle)) * choke_r
		obstacles.append({
			"pos": choke_pos, "radius": CHOKE_RADIUS, "kind": "choke_wall",
			"yaw": atan2(choke_pos.x, choke_pos.y) + PI * 0.5, "scale": 1.15,
		})

		# 8 Destructible Flank Barricades blocking fast neighbor-to-neighbor backdoor shortcuts!
		var bar_r := 64.0
		var bar_pos := Vector2(cos(mid_angle), sin(mid_angle)) * bar_r
		barricade_spawns.append({
			"pos": bar_pos,
			"radius": BARRICADE_RADIUS,
			"yaw": atan2(bar_pos.x, bar_pos.y) + PI * 0.5,
			"model_key": "barricade_%s" % map_id,
		})

	if map_id == "malakor" or map_id == "cindervault" or map_id == "null_threshold":
		# 4 outer tactical flank monoliths for ambush corridors
		var outer_r := 54.0 if map_id == "malakor" else (55.5 if map_id == "cindervault" else 52.0)
		for j in range(4):
			var fa := float(j) * PI * 0.5 + PI * 0.125
			var f_pos := Vector2(cos(fa), sin(fa)) * outer_r
			pillars.append(f_pos)
			obstacles.append({
				"pos": f_pos, "radius": PILLAR_RADIUS, "kind": "pillar",
				"yaw": fa, "scale": 1.05,
			})

static func PILLAR_RADIUS_FOR(mid: String) -> float:
	match mid:
		"malakor": return 28.5
		"meridian": return 38.5
		"helios": return 31.0
		"glaciar": return 35.0
		"null_threshold": return 29.5
		"cindervault": return 43.0
		"verdantia": return 36.5
		_: return PILLAR_RING_RADIUS

func clamp_to_arena(pos: Vector2) -> Vector2:
	var dist := pos.length()
	if dist > PLAYABLE_RADIUS and dist > 0.001:
		return pos * (PLAYABLE_RADIUS / dist)
	return pos

func push_out_of_obstacles(pos: Vector2, unit_radius: float, active_barricades: Array = []) -> Vector2:
	var out := clamp_to_arena(pos)
	for ob in obstacles:
		var op: Vector2 = ob["pos"]
		var orad: float = float(ob["radius"])
		var delta := out - op
		var min_d := orad + unit_radius
		var d_sq := delta.length_squared()
		if d_sq < min_d * min_d:
			var d := sqrt(d_sq)
			out = op + (delta / d) * min_d if d > 0.001 else op + Vector2(min_d, 0.0)
	for b in active_barricades:
		if b != null and b.alive:
			var bp: Vector2 = b.pos
			var brad: float = b.radius
			var delta := out - bp
			var min_d := brad + unit_radius
			var d_sq := delta.length_squared()
			if d_sq < min_d * min_d:
				var d := sqrt(d_sq)
				out = bp + (delta / d) * min_d if d > 0.001 else bp + Vector2(min_d, 0.0)
	return out

func steer_around_pillars(from: Vector2, target: Vector2, active_barricades: Array = []) -> Vector2:
	var to_target := target - from
	var dist := to_target.length()
	if dist < 0.001:
		return Vector2.ZERO
	var desired := to_target / dist

	# Smooth deterministic tangent deflection around cover pillars, choke walls, and live barricades
	for ob in obstacles:
		desired = _deflect_circle(from, target, dist, desired, ob["pos"], float(ob["radius"]))
	for b in active_barricades:
		if b != null and b.alive:
			desired = _deflect_circle(from, target, dist, desired, b.pos, b.radius)
	return desired

func _deflect_circle(from: Vector2, target: Vector2, dist: float, desired: Vector2, cpos: Vector2, cradius: float) -> Vector2:
	var to_p := cpos - from
	var proj := to_p.dot(desired)
	if proj > 0.0 and proj < minf(dist, 13.5):
		var closest := from + desired * proj
		var perp := closest - cpos
		var clearance := cradius + 1.65
		var perp_d := perp.length()
		if perp_d < clearance:
			var away: Vector2
			if perp_d < 0.25:
				var cross_side := (target - cpos).cross(from - cpos)
				var side := -1.0 if cross_side < 0.0 else 1.0
				away = Vector2(-desired.y, desired.x) * side
			else:
				away = perp / perp_d
			return (desired + away * (1.42 * (1.0 - perp_d / clearance))).normalized()
	return desired
