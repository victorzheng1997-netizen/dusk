class_name FoliageBatch
extends MultiMeshInstance3D
## Populates a MultiMesh from serialized positions so headless map rebuilds
## keep every instance transform (Godot's dummy renderer omits MultiMesh.buffer).

@export var positions: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	if multimesh == null or positions.is_empty():
		return
	var n := positions.size()
	if multimesh.instance_count == n and multimesh.buffer.size() == n * 12:
		return
	if multimesh.transform_format != MultiMesh.TRANSFORM_3D:
		multimesh.instance_count = 0
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = n
	var buf := PackedFloat32Array()
	buf.resize(n * 12)
	for i in n:
		var p := positions[i]
		var o := i * 12
		buf[o] = 1.0
		buf[o + 3] = p.x
		buf[o + 5] = 1.0
		buf[o + 7] = p.y
		buf[o + 10] = 1.0
		buf[o + 11] = p.z
	multimesh.buffer = buf
