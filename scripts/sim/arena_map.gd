class_name ArenaMap
extends RefCounted

const ARENA_RADIUS := 200.0
const PLAYABLE_RADIUS := 192.0
const CENTER_RADIUS := 26.0
const MOAT_INNER_RADIUS := 48.0
const MOAT_OUTER_RADIUS := 68.0
const BRIDGE_HALF_ANGLE := 0.18325957 # 10.5 deg per side (~21m bridge width)
const OUTPOST_RING_RADIUS := 112.0
const BASE_RING_RADIUS := 162.0
const PILLAR_RING_RADIUS := 78.0
const PILLAR_RADIUS := 4.4
const CHOKE_RADIUS := 4.8
const BARRICADE_RADIUS := 5.2

var map_id: String = "vaelora"
var bases: Array[Dictionary] = []
var pillars: Array[Vector2] = []
var obstacles: Array[Dictionary] = [] # {pos, radius, kind, yaw, scale}
var barricade_spawns: Array[Dictionary] = [] # {pos, radius, yaw, model_key}
var creep_sites: Array[Dictionary] = [] # {id, pos, tier, radius, angle}
var bridge_angles: Array[float] = []

func _init(p_map_id: String = "vaelora") -> void:
	map_id = p_map_id
	_build_symmetry()

func _build_symmetry() -> void:
	bases.clear()
	pillars.clear()
	obstacles.clear()
	barricade_spawns.clear()
	creep_sites.clear()
	bridge_angles.clear()

	for i in range(8):
		# Slot 0 placed at bottom-front so player starts looking cleanly up into the arena
		var angle := (float(i) * PI * 0.25) + PI * 0.5
		bridge_angles.append(angle)
		var dir := Vector2(cos(angle), sin(angle))
		var perp := Vector2(-dir.y, dir.x)

		var core_pos := dir * BASE_RING_RADIUS
		var spawn_pos := dir * (BASE_RING_RADIUS - 11.0)
		var rally_default := dir * (BASE_RING_RADIUS - 20.0)
		var shrine_pos := core_pos + perp * 9.5
		var outpost_pos := dir * OUTPOST_RING_RADIUS

		var pylons := [
			core_pos - dir * 9.5 + perp * 10.5,
			core_pos - dir * 9.5 - perp * 10.5,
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

		# Tactical mid-angle obstacles & chokes varied per Homeworld Map (8-way fair)
		var mid_angle := angle + PI * 0.125
		var pr := PILLAR_RADIUS_FOR(map_id)
		var p_pos := Vector2(cos(mid_angle), sin(mid_angle)) * pr
		pillars.append(p_pos)
		obstacles.append({
			"pos": p_pos, "radius": PILLAR_RADIUS, "kind": "pillar",
			"yaw": mid_angle, "scale": 1.25,
		})

		# Sculpted Choke Wall Formations separating mid-ring & wilds glades
		var choke_r := 106.0 if map_id == "vaelora" else (100.0 if map_id == "cindervault" else 104.0)
		var choke_pos := Vector2(cos(mid_angle), sin(mid_angle)) * choke_r
		obstacles.append({
			"pos": choke_pos, "radius": CHOKE_RADIUS, "kind": "choke_wall",
			"yaw": atan2(choke_pos.x, choke_pos.y) + PI * 0.5, "scale": 1.35,
		})

		# 8 Destructible Flank Barricades blocking fast neighbor-to-neighbor backdoor shortcuts
		var bar_r := 142.0
		var bar_pos := Vector2(cos(mid_angle), sin(mid_angle)) * bar_r
		barricade_spawns.append({
			"pos": bar_pos,
			"radius": BARRICADE_RADIUS,
			"yaw": atan2(bar_pos.x, bar_pos.y) + PI * 0.5,
			"model_key": "barricade_%s" % map_id,
		})

		# 8 Wilds Glade Neutral Creep Sites + 4 Alternating Mid-Ring Elite Relic Alcoves
		creep_sites.append({
			"id": creep_sites.size(),
			"pos": Vector2(cos(mid_angle), sin(mid_angle)) * 124.0,
			"tier": "wilds",
			"radius": 11.5,
			"angle": mid_angle,
		})
		if i % 2 == 0:
			creep_sites.append({
				"id": creep_sites.size(),
				"pos": Vector2(cos(mid_angle), sin(mid_angle)) * 91.0,
				"tier": "elite",
				"radius": 11.0,
				"angle": mid_angle,
			})

	if map_id == "malakor" or map_id == "cindervault" or map_id == "null_threshold":
		# 4 outer tactical flank monoliths for ambush corridors (offset off glade center)
		var outer_r := 112.0 if map_id == "malakor" else (114.0 if map_id == "cindervault" else 110.0)
		for j in range(4):
			var fa := float(j) * PI * 0.5 + PI * 0.125 + 0.095
			var f_pos := Vector2(cos(fa), sin(fa)) * outer_r
			pillars.append(f_pos)
			obstacles.append({
				"pos": f_pos, "radius": PILLAR_RADIUS, "kind": "pillar",
				"yaw": fa, "scale": 1.25,
			})

static func PILLAR_RADIUS_FOR(mid: String) -> float:
	match mid:
		"malakor": return 74.0
		"meridian": return 80.0
		"helios": return 76.0
		"glaciar": return 78.0
		"null_threshold": return 75.0
		"cindervault": return 82.0
		"verdantia": return 79.0
		_: return PILLAR_RING_RADIUS

func clamp_to_arena(pos: Vector2) -> Vector2:
	var dist := pos.length()
	if dist > PLAYABLE_RADIUS and dist > 0.001:
		return pos * (PLAYABLE_RADIUS / dist)
	return pos

func _nearest_bridge_info(pos: Vector2) -> Array:
	var ang := atan2(pos.y, pos.x)
	var best_a := bridge_angles[0] if not bridge_angles.is_empty() else 0.0
	var best_d := 999.0
	for ba in bridge_angles:
		var d := absf(wrapf(ang - ba, -PI, PI))
		if d < best_d:
			best_d = d
			best_a = ba
	return [best_a, best_d]

func is_in_moat(pos: Vector2, pad: float = 0.0) -> bool:
	var r := pos.length()
	if r <= MOAT_INNER_RADIUS - pad or r >= MOAT_OUTER_RADIUS + pad:
		return false
	var bi := _nearest_bridge_info(pos)
	var da := float(bi[1])
	var safe_da := maxf(0.03, BRIDGE_HALF_ANGLE - atan2(pad, maxf(24.0, r)))
	return da > safe_da

func push_out_of_obstacles(pos: Vector2, unit_radius: float, active_barricades: Array = []) -> Vector2:
	var out := clamp_to_arena(pos)
	var r := out.length()
	if r > MOAT_INNER_RADIUS - unit_radius and r < MOAT_OUTER_RADIUS + unit_radius:
		var ang := atan2(out.y, out.x)
		var bi := _nearest_bridge_info(out)
		var ba := float(bi[0])
		var sdiff := wrapf(ang - ba, -PI, PI)
		var safe_da := maxf(0.03, BRIDGE_HALF_ANGLE - atan2(unit_radius, maxf(24.0, r)))
		if absf(sdiff) > safe_da:
			var d_in := r - (MOAT_INNER_RADIUS - unit_radius)
			var d_out := (MOAT_OUTER_RADIUS + unit_radius) - r
			var d_bridge := r * (absf(sdiff) - safe_da)
			if d_bridge <= d_in and d_bridge <= d_out:
				var clamped_a := ba + (safe_da if sdiff >= 0.0 else -safe_da)
				out = Vector2(cos(clamped_a), sin(clamped_a)) * r
			elif d_in <= d_out:
				var n_in := out / maxf(0.001, r)
				out = n_in * (MOAT_INNER_RADIUS - unit_radius)
			else:
				var n_out := out / maxf(0.001, r)
				out = n_out * (MOAT_OUTER_RADIUS + unit_radius)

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
	var eff_target := target
	var r_from := from.length()
	var r_tgt := target.length()
	if (r_from < MOAT_INNER_RADIUS and r_tgt > MOAT_INNER_RADIUS + 4.0) or (r_from > MOAT_OUTER_RADIUS and r_tgt < MOAT_OUTER_RADIUS - 4.0):
		var mid := (from + target) * 0.5
		var ref_p := from if mid.length_squared() < 16.0 else mid
		var bi := _nearest_bridge_info(ref_p)
		var ba := float(bi[0])
		var from_da := absf(wrapf(atan2(from.y, from.x) - ba, -PI, PI))
		if from_da > BRIDGE_HALF_ANGLE * 0.65:
			var gate_r := (MOAT_INNER_RADIUS - 5.0) if r_from < 58.0 else (MOAT_OUTER_RADIUS + 5.0)
			eff_target = Vector2(cos(ba), sin(ba)) * gate_r

	var to_target := eff_target - from
	var dist := to_target.length()
	if dist < 0.001:
		return Vector2.ZERO
	var desired := to_target / dist

	# Smooth deterministic tangent deflection around cover pillars, choke walls, and live barricades
	for ob in obstacles:
		desired = _deflect_circle(from, eff_target, dist, desired, ob["pos"], float(ob["radius"]))
	for b in active_barricades:
		if b != null and b.alive:
			desired = _deflect_circle(from, eff_target, dist, desired, b.pos, b.radius)
	return desired

func _deflect_circle(from: Vector2, target: Vector2, dist: float, desired: Vector2, cpos: Vector2, cradius: float) -> Vector2:
	var to_p := cpos - from
	var proj := to_p.dot(desired)
	if proj > 0.0 and proj < minf(dist, 14.5):
		var closest := from + desired * proj
		var perp := closest - cpos
		var clearance := cradius + 1.85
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
