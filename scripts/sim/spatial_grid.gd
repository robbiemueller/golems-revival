class_name SpatialGrid
extends RefCounted

const CELL_SIZE := 6.0
const HALF_WORLD := 216.0
const GRID_DIM := 72 # covers [-216, +216] cleanly for 2.0x grand arenas

var _buckets: Array = []

func _init() -> void:
	_buckets.resize(GRID_DIM * GRID_DIM)
	for i in range(_buckets.size()):
		_buckets[i] = []

func clear() -> void:
	for i in range(_buckets.size()):
		(_buckets[i] as Array).clear()

func _cell_coord(v: float) -> int:
	return clampi(int(floor((v + HALF_WORLD) / CELL_SIZE)), 0, GRID_DIM - 1)

func insert(unit) -> void:
	var cx := _cell_coord(unit.pos.x)
	var cy := _cell_coord(unit.pos.y)
	(_buckets[cy * GRID_DIM + cx] as Array).append(unit)

func query_radius(center: Vector2, radius: float, out_results: Array) -> void:
	out_results.clear()
	var min_x := _cell_coord(center.x - radius)
	var max_x := _cell_coord(center.x + radius)
	var min_y := _cell_coord(center.y - radius)
	var max_y := _cell_coord(center.y + radius)
	var r_sq := radius * radius

	for cy in range(min_y, max_y + 1):
		var row_off := cy * GRID_DIM
		for cx in range(min_x, max_x + 1):
			var bucket: Array = _buckets[row_off + cx]
			for u in bucket:
				if not u.alive:
					continue
				if u.pos.distance_squared_to(center) <= r_sq:
					out_results.append(u)

func find_nearest_enemy(center: Vector2, team: int, max_radius: float):
	var min_x := _cell_coord(center.x - max_radius)
	var max_x := _cell_coord(center.x + max_radius)
	var min_y := _cell_coord(center.y - max_radius)
	var max_y := _cell_coord(center.y + max_radius)

	var best = null
	var best_score := max_radius * max_radius

	for cy in range(min_y, max_y + 1):
		var row_off := cy * GRID_DIM
		for cx in range(min_x, max_x + 1):
			var bucket: Array = _buckets[row_off + cx]
			for u in bucket:
				if not u.alive or u.team == team:
					continue
				if u.is_neutral and not u.neutral_aggroed:
					continue
				var dist := maxf(0.0, u.pos.distance_to(center) - u.radius)
				var sc := dist * dist
				if sc < best_score:
					best_score = sc
					best = u
	return best
