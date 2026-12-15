extends RefCounted
## Where Rook can walk, worked out from the collision in a live harbour
## rather than from the layout tables: a flood over a 0.25 m grid, dropping a
## capsule of Rook's size onto each cell. Ledges can be walked off but not
## climbed, so edges are one way. Used by the reachability tests and the bot.
##
## `slim` trades one kind of certainty for the other. With Rook's true
## radius, everything found can be walked. With the radius cut by half a
## cell's diagonal, any gap Rook could squeeze through is found even when it
## falls between grid points, so what's missing is truly out of reach.

const STEP := 0.25
const RADIUS := 0.3
const HEIGHT := 1.6
const SLIM := RADIUS - STEP * 0.7072
## Steeper than the stairs, lower than any ledge.
const CLIMB := 0.16
const FALL := 9.0
const AROUND := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var start := Vector2i.ZERO
var ground := {}  # cell -> height
var ways := {}  # cell -> cells that can be walked to from it
var _space: PhysicsDirectSpaceState3D
var _query := PhysicsShapeQueryParameters3D.new()
var _climb := CLIMB
var _tried := {}  # cell -> [height stepped from, height landed on]


## Wait one physics tick after moving or hiding anything solid first.
func _init(harbour: Node3D, from: Vector3, radius := RADIUS) -> void:
	_space = harbour.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = radius
	body.height = HEIGHT
	_query.shape = body
	_query.collision_mask = 1
	if radius < RADIUS:
		_climb = CLIMB * 2.0
	start = cell_of(from)
	var y := _drop(start, from.y)
	if not is_finite(y):
		return
	ground[start] = y
	var queue: Array[Vector2i] = [start]
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		var out: Array[Vector2i] = []
		for d: Vector2i in AROUND:
			var next: Vector2i = cell + d
			var h := _drop(next, ground[cell])
			if not is_finite(h):
				continue
			out.append(next)
			if not ground.has(next):
				ground[next] = h
				queue.append(next)
		ways[cell] = out


static func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / STEP), roundi(p.z / STEP))


func point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * STEP, ground.get(cell, 0.0), cell.y * STEP)


## The height Rook rests at on `cell` when stepping there from height y, or
## INF when a wall is in the way or there's no ground (the water).
func _drop(cell: Vector2i, y: float) -> float:
	var known: Array = _tried.get(cell, [])
	if known.is_empty() or absf(known[0] - y) > 0.01:
		known = [y, _measure(cell, y)]
		_tried[cell] = known
	return known[1]


func _measure(cell: Vector2i, y: float) -> float:
	var from := Vector3(cell.x * STEP, y + _climb + HEIGHT / 2.0, cell.y * STEP)
	_query.transform.origin = from
	_query.motion = Vector3.ZERO
	if not _space.intersect_shape(_query, 1).is_empty():
		return INF
	_query.motion = Vector3.DOWN * FALL
	var t := _space.cast_motion(_query)[0]
	if t >= 1.0:
		return INF
	# The cast can stop a little inside the floor; the ray under it is exact.
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * FALL, 1)
	var hit := _space.intersect_ray(ray)
	return maxf(y + _climb - t * FALL, hit.position.y if hit else -INF)


## Cells from which a person (Npc) or hotspot (Trigger) answers.
func spots_for(target: Node3D) -> Array:
	return ground.keys().filter(func(c): return answers(target, point(c)))


static func answers(target: Node3D, p: Vector3) -> bool:
	if target is Trigger:
		var d: float = target.distance_to_point(p)
		return d <= 0.0 if target.kind == "step" else d <= Harbour.REACH
	return Vector2(p.x - target.global_position.x, p.z - target.global_position.z).length() <= Harbour.REACH


## Cells Rook can walk into but never back to the start from.
func pockets() -> Array:
	var into := {}
	for cell in ways:
		for next in ways[cell]:
			into.get_or_add(next, []).append(cell)
	var home := {start: true}
	var queue := [start]
	var i := 0
	while i < queue.size():
		for prev in into.get(queue[i], []):
			if not home.has(prev):
				home[prev] = true
				queue.append(prev)
		i += 1
	return ground.keys().filter(func(c): return not home.has(c))


## Corner points of a shortest walk to the nearest goal cell, or [] if there
## is none. `from` is any place in the flood, the start when left out.
func path_to(goals: Array, from := Vector3.INF) -> Array[Vector3]:
	var begin := cell_of(from) if from.is_finite() else start
	# Standing flush against furniture, the nearest cell can overlap it.
	# Start from the closest open cell next to it instead.
	if from.is_finite() and not ways.has(begin):
		var best := INF
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var c := begin + Vector2i(dx, dz)
				var d := Vector2(point(c).x - from.x, point(c).z - from.z).length()
				if ways.has(c) and d < best:
					best = d
					begin = c
	var wanted := {}
	for g in goals:
		wanted[g] = true
	var cost := {begin: 0.0}
	var came := {}
	var open := {0: [begin]}  # buckets of a tenth of a cell
	var b := 0
	var found = null
	var last := 0
	while b <= last and found == null:
		for cell in open.get(b, []):
			if roundi(cost[cell] * 10.0) != b:
				continue
			if wanted.has(cell):
				found = cell
				break
			for next in ways.get(cell, []):
				var c: float = cost[cell] + Vector2(next - cell).length()
				if c < cost.get(next, INF) - 0.001:
					cost[next] = c
					came[next] = cell
					var at := roundi(c * 10.0)
					open.get_or_add(at, []).append(next)
					last = maxi(last, at)
		b += 1
	var out: Array[Vector3] = []
	if found == null:
		return out
	var cell: Vector2i = found
	var heading := Vector2i.ZERO
	while came.has(cell):
		var prev: Vector2i = came[cell]
		if cell - prev != heading:
			out.append(point(cell))
			heading = cell - prev
		cell = prev
	if out.is_empty():
		out.append(point(found))
	out.reverse()
	return out
