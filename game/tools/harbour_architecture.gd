extends RefCounted
## Decorative joinery and roofwork. All geometry uses the builder's shared
## world-space materials and leaves the building blocks as the only solids.

const PX := 1.0 / WorldScale.TEXELS_PER_METRE


static func build(builder, world: Node3D) -> void:
	var wood: Material = builder._block_mat("planks", 0.85, Color("#A89689"))
	var stone: Material = builder._block_mat("step_tread", 0.85)
	var slate: Material = builder._block_mat("slate_roof_v2", 0.7)
	var brick: Material = builder._block_mat("quay_wall", 0.85)
	for f in HarbourLayout.FACADES:
		if f.name not in ["InnFront", "InnSide", "CottageFront", "CottageSide"]:
			continue
		# Local origin is the top left of the painted face. +Z points out.
		var face := Node3D.new()
		face.rotation.y = Vector3.BACK.signed_angle_to(f.facing, Vector3.UP)
		face.position = Vector3(f.centre.x, f.size_px.y * PX, f.centre.y) \
				- face.basis.x * (f.size_px.x * PX * 0.5)
		builder._add(world, face, f.name + "Trim")
		match f.name:
			"InnFront":
				# Keep the heads behind the lantern string, 4.48 texels off the wall.
				_window(builder, face, "UpperWest", Rect2i(43, 18, 48, 56), wood, wood, 3)
				_window(builder, face, "UpperEast", Rect2i(228, 18, 48, 56), wood, wood, 3)
				_window(builder, face, "LowerWest", Rect2i(33, 108, 63, 61), wood, wood)
				_window(builder, face, "LowerEast", Rect2i(224, 108, 63, 61), wood, wood)
				_door(builder, face, 132, 120, wood, stone)
				_trim(builder, face, "FloorBeam", Rect2i(2, 85, 316, 9), 7, wood)
				for x in [4, 108, 206, 309]:
					_trim(builder, face, "Post%d" % x, Rect2i(x, 94, 7, 83), 4, wood)
					_trim(builder, face, "Corbel%d" % x, Rect2i(x - 1, 94, 9, 7), 6, wood)
					_trim(builder, face, "Foot%d" % x, Rect2i(x - 1, 177, 9, 15), 6, stone)
			"InnSide":
				_window(builder, face, "Upper", Rect2i(45, 20, 39, 51), wood, wood)
				_window(builder, face, "Lower", Rect2i(33, 108, 55, 57), wood, wood)
				_trim(builder, face, "FloorBeam", Rect2i(1, 85, 126, 9), 7, wood)
			"CottageFront":
				_window(builder, face, "West", Rect2i(22, 44, 50, 53), wood, stone)
				_window(builder, face, "East", Rect2i(152, 43, 51, 53), wood, stone)
				_door(builder, face, 84, 72, wood, stone)
			"CottageSide":
				_window(builder, face, "Side", Rect2i(33, 42, 48, 53), wood, stone)

	for r in HarbourLayout.ROOFS:
		if r.name not in ["InnRoof", "CottageRoof"]:
			continue
		var roof := Node3D.new()
		roof.position = Vector3((r.min.x + r.max.x) * 0.5, r.min.y, r.max.z)
		builder._add(world, roof, r.name + "Trim")
		var size: Vector3 = r.max - r.min
		_roof_edges(builder, roof, size, wood, stone)
		if r.name == "InnRoof":
			_chimney(builder, roof, Vector3(-3.5, size.y, -1.5), 1.0, brick, stone, slate)
			_dormer(builder, roof, wood, slate)
		else:
			_chimney(builder, roof, Vector3(2.375, size.y, -1.25), 0.75, brick, stone, slate)


# Bounds in source texels, inset one texel where the painted outline should show.
static func _trim(builder, face: Node3D, label: String, rect: Rect2i, depth: int, mat: Material) -> void:
	var lo := Vector3(rect.position.x, -rect.end.y, -1) * PX
	var hi := Vector3(rect.end.x, -rect.position.y, depth) * PX
	builder._box(face, label, lo, hi, mat, false)


static func _window(builder, face: Node3D, label: String, rect: Rect2i,
		head: Material, sill: Material, depth := 5) -> void:
	var lintel := Rect2i(rect.position.x + 1, rect.position.y + 1, rect.size.x - 2, 3)
	_trim(builder, face, label + "Lintel", lintel, depth, head)
	_trim(builder, face, label + "Sill", Rect2i(rect.position.x, rect.end.y - 5, rect.size.x, 4), 8, sill)


static func _door(builder, face: Node3D, x: int, y: int, wood: Material, stone: Material) -> void:
	_trim(builder, face, "DoorHead", Rect2i(x, y + 1, 56, 4), 8, wood)
	_trim(builder, face, "Threshold", Rect2i(x - 1, y + 68, 58, 4), 12, stone)


# The roof's origin is the middle of its street eave. Follow both pitches
# up the gable ends, burying the upper cuts inside the ridge cap.
static func _roof_edges(builder, roof: Node3D, size: Vector3, wood: Material, stone: Material) -> void:
	var half := size.x * 0.5
	var run := size.z * 0.5
	var length := Vector2(run, size.y).length()
	var pitch := atan2(size.y, run)
	builder._box(roof, "Fascia", Vector3(-half, -4 * PX, -0.5),
			Vector3(half, 0, PX), wood, false)
	builder._box(roof, "Ridge", Vector3(-half - 3 * PX, size.y - 5 * PX, -run - 6 * PX),
			Vector3(half + 3 * PX, size.y + 3 * PX, -run + 6 * PX), stone, false)
	for side in [-1, 1]:
		for slope in [-1, 1]:
			var centre := Vector3(side * half, size.y * 0.5, -run + slope * run * 0.5)
			var extent := Vector3(2 * PX, 2 * PX, length * 0.5)
			var verge: MeshInstance3D = builder._box(roof, "Verge%d_%d" % [side, slope],
					centre - extent, centre + extent, wood, false)
			verge.rotation.x = slope * pitch


# Embed the stack into the pitch. A narrow dark neck separates the two
# oversailing stone courses, so the cap reads against the terrace behind.
static func _chimney(builder, roof: Node3D, top: Vector3, width: float,
		brick: Material, stone: Material, slate: Material) -> void:
	var stack := Node3D.new()
	stack.position = top
	builder._add(roof, stack, "Chimney")
	var w := width * 0.5
	builder._box(stack, "Stack", Vector3(-w, -top.y, -0.375), Vector3(w, 0, 0.375), brick, false)
	builder._box(stack, "Course", Vector3(-w - 2 * PX, 0, -0.4375), Vector3(w + 2 * PX, 4 * PX, 0.4375), stone, false)
	builder._box(stack, "Neck", Vector3(-w, 4 * PX, -0.375), Vector3(w, 10 * PX, 0.375), slate, false)
	builder._box(stack, "Cap", Vector3(-w - 3 * PX, 10 * PX, -0.46875), Vector3(w + 3 * PX, 15 * PX, 0.46875), stone, false)


# A louvred loft over the inn door. The rear of the gable dies into the
# main slate, with the front sill seated across the sloping tiles.
static func _dormer(builder, roof: Node3D, wood: Material, slate: Material) -> void:
	builder._box(roof, "Loft", Vector3(-0.875, 0.125, -1.25), Vector3(0.875, 1.25, -0.25), wood, false)
	builder._box(roof, "LoftSill", Vector3(-0.96875, 0.3125, -0.5), Vector3(0.96875, 0.4375, -0.125), wood, false)
	var gable := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(2.25, 0.875, 1.875)
	gable.mesh = prism
	gable.material_override = slate
	gable.position = Vector3(0, 1.6875, -1)
	builder._add(roof, gable, "LoftRoof")
	builder._box(roof, "Vent", Vector3(-0.5625, 0.5, -0.3125), Vector3(0.5625, 1.1875, -0.21875), slate, false)
	for i in 3:
		var y := (18 + 7 * i) * PX
		builder._box(roof, "Louvre%d" % i, Vector3(-0.59375, y, -0.25),
				Vector3(0.59375, y + 3 * PX, -0.09375), wood, false)
