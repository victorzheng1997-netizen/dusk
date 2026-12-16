extends RefCounted
## Outdoor maps keep something moving in the air, within the harbour's budget.

const MAPS := ["res://prologue/city.tscn", "res://maps/churchyard.tscn", "res://maps/marsh.tscn",
	"res://maps/cannery.tscn"]


func _amount(root: Node) -> int:
	var total := 0
	for p in root.find_children("*", "GPUParticles3D", true, false):
		total += (p as GPUParticles3D).amount
	return total


func test_each_outdoor_map_has_moving_air():
	for path in MAPS:
		var root: Node = load(path).instantiate()
		var air := root.get_node_or_null("Air")
		T.ok(air != null, "%s has an Air node" % path)
		if air:
			T.ok(air.find_children("*", "GPUParticles3D", false, false).size() >= 4, "%s has at least four emitters" % path)
		root.free()


func test_air_stays_within_the_harbour_budget():
	var harbour: Node = load("res://maps/harbour.tscn").instantiate()
	var budget := _amount(harbour)
	harbour.free()
	for path in MAPS:
		var root: Node = load(path).instantiate()
		var used := _amount(root)
		T.ok(used <= budget, "%s uses %d particles, budget %d" % [path, used, budget])
		root.free()


# The gardens between the street and the bus stop are planted, not bare lawn,
# and nothing in them stands tall enough to hide Rook on the street.
func test_street_gardens_are_dressed():
	var city: Node = load("res://prologue/city.tscn").instantiate()
	var count := 0
	for s in city.get_node("World").find_children("*", "Sprite3D", true, false):
		var at: Vector3 = (s as Sprite3D).position
		if at.z > 4.4 and at.z < 9.1:
			count += 1
			var tall := (s as Sprite3D).texture.get_height() / WorldScale.TEXELS_PER_METRE
			T.ok(at.z > 7.0 or tall <= 1.0, "%s is low enough near the street" % s.name)
	T.ok(count >= 45, "the gardens hold %d plants and stones" % count)
	city.free()
