class_name FollowerTrail
extends RefCounted
## The follower steps into whatever cell the leader just left.

var leader: Vector2i
var follower: Vector2i


func _init(leader_cell: Vector2i, follower_cell: Vector2i) -> void:
	leader = leader_cell
	follower = follower_cell


## Returns the follower's new cell. Walking into the follower swaps them.
func leader_moved(from: Vector2i, to: Vector2i) -> Vector2i:
	leader = to
	follower = from
	return follower
