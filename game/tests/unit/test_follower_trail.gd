extends RefCounted


func test_follower_takes_vacated_cell():
	var t := FollowerTrail.new(Vector2i(5, 5), Vector2i(5, 6))
	T.eq(t.leader_moved(Vector2i(5, 5), Vector2i(5, 4)), Vector2i(5, 5))
	T.eq(t.leader_moved(Vector2i(5, 4), Vector2i(6, 4)), Vector2i(5, 4))
	T.eq(t.follower, Vector2i(5, 4))


func test_follower_swap_when_walked_into():
	var t := FollowerTrail.new(Vector2i(5, 5), Vector2i(5, 6))
	T.eq(t.leader_moved(Vector2i(5, 5), Vector2i(5, 6)), Vector2i(5, 5))
	T.eq(t.leader, Vector2i(5, 6))
