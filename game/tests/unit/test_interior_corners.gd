extends RefCounted
## Cutscenes frame the rooms lower and wider than play does. The front corner
## posts must hide the ends of the side walls, beams and floor, or those ends
## show as loose slabs beside the post.

const ROOMS := ["res://maps/cottage.tscn", "res://maps/bedroom.tscn", "res://maps/inn.tscn",
	"res://maps/inn_room.tscn", "res://maps/office.tscn", "res://prologue/flat.tscn", "res://prologue/laundry.tscn"]


func _box(room: Node, id: String) -> AABB:
	var mi := room.get_node("World/" + id) as MeshInstance3D
	var size: Vector3 = (mi.mesh as BoxMesh).size
	return AABB(mi.position - size * 0.5, size)


func test_front_corner_posts_cover_every_end():
	for path in ROOMS:
		var room: Node = load(path).instantiate()
		var floor := _box(room, "Floor")
		var front := floor.end.z
		for s in [-1, 1]:
			var post := _box(room, "Post%d" % s).grow(0.001)
			for id in ["Return%d" % s, "Beam%d" % s]:
				var piece := _box(room, id)
				# The part of the piece in front of the post's back face.
				var tip := AABB(Vector3(piece.position.x, piece.position.y, post.position.z), Vector3(piece.size.x, piece.size.y, piece.end.z - post.position.z))
				T.ok(post.encloses(tip), "%s %s ends inside the post" % [path.get_file(), id])
			var edge := AABB(Vector3(post.position.x, floor.position.y, front - 0.01), Vector3(post.size.x, floor.size.y, 0.01))
			T.ok(post.encloses(edge), "%s floor edge behind Post%d" % [path.get_file(), s])
			T.ok(post.end.y >= _box(room, "Beam%d" % s).end.y, "%s Post%d reaches the beam's top" % [path.get_file(), s])
		room.free()
