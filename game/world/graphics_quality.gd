extends RefCounted
## Preserve the native pixel grid, water reflections, grade and glow at every tier.

const FULL_ENVIRONMENT := &"_full_environment"
const SWAY_SHADER := preload("res://world/shaders/sway.gdshader")
const WET_STONE_SHADER := preload("res://world/shaders/wet_stone.gdshader")


# RenderingServer settings are shared across maps. Only reallocate when
# crossing the Max boundary, even if a scene reapplies its lighting.
static var _max_active := false


static func _renderer(view: Viewport, maximum: bool) -> void:
	var atlas := 4096 if maximum else 2048
	if view.positional_shadow_atlas_size != atlas:
		view.positional_shadow_atlas_size = atlas
	if maximum == _max_active:
		return
	_max_active = maximum
	# Match project.godot and the Forward+ defaults when leaving Max.
	RenderingServer.directional_shadow_atlas_set_size(atlas, true)
	var filter := RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if maximum else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	RenderingServer.positional_soft_shadow_filter_set_quality(filter)
	var fog := 96 if maximum else 64
	RenderingServer.environment_set_volumetric_fog_volume_size(fog, fog)
	RenderingServer.environment_set_ssao_quality(
			RenderingServer.ENV_SSAO_QUALITY_HIGH if maximum else RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
			true, 0.5, 2, 50.0, 300.0)
	RenderingServer.camera_attributes_set_dof_blur_quality(
			RenderingServer.DOF_BLUR_QUALITY_MEDIUM if maximum else RenderingServer.DOF_BLUR_QUALITY_VERY_LOW, false)


static func apply(harbour: Node, preset: String) -> void:
	var maximum := preset == "max"
	var low := preset == "low"
	_renderer(harbour.get_viewport(), maximum)
	_walk_tree(harbour, maximum, low)
	_details(harbour, maximum)
	for path in ["World/Water", "World/PaperScenery/Channel"]:
		var water := harbour.get_node_or_null(path) as MeshInstance3D
		if water:
			water.set_instance_shader_parameter("fine_swell", maximum)
	# The flat bank of mist can cross the fighters at ankle height.
	# Let the volumetric pass carry the haze in close shots on Max.
	var quay_mist := harbour.get_node_or_null("Fx/QuayMist") as GPUParticles3D
	if quay_mist:
		quay_mist.set_instance_shader_parameter("mist_weight", 0.22 if maximum else 1.0)
	var sun := harbour.get_node_or_null("Lights/Moon") as DirectionalLight3D
	if sun and sun.has_meta("day_exterior"):
		sun.shadow_enabled = not low
	var world := harbour.get_node_or_null("Environment") as WorldEnvironment
	if world and world.environment:
		# The packed scene shares its Environment across instances. Keep the
		# original intact and retain its height fog on the cheaper copy.
		if low or preset == "balanced":
			if world.environment.volumetric_fog_enabled:
				var mist := world.environment.duplicate() as Environment
				mist.volumetric_fog_enabled = false
				world.set_meta(FULL_ENVIRONMENT, world.environment)
				world.environment = mist
		elif world.has_meta(FULL_ENVIRONMENT):
			world.environment = world.get_meta(FULL_ENVIRONMENT)
			world.remove_meta(FULL_ENVIRONMENT)

		_suppress(world.environment, &"ssao_enabled", low)

	# Keep the moon's shadows and all lamp light. Only the two shadowed
	# quay lamps need extra passes. Wick and the actor fill are separate.
	var lights := harbour.get_node_or_null("Lights")
	if lights:
		for lamp in lights.get_children():
			if lamp is OmniLight3D:
				_suppress(lamp, &"shadow_enabled", low)
				var air := lamp.get_node_or_null("LightAir")
				if air:
					air.quality(preset)
	var camera := harbour.get_node_or_null("CameraRig/Camera") as Camera3D
	if camera and camera.attributes is CameraAttributesPractical:
		# CameraRig creates these per instance and animates focus distances.
		_suppress(camera.attributes, &"dof_blur_far_enabled", low)
		_suppress(camera.attributes, &"dof_blur_near_enabled", low)


## Single pass over the scene tree for lights, cameras and per-instance shaders.
static func _walk_tree(root: Node, maximum: bool, low: bool) -> void:
	var stack: Array[Node] = []
	for child in root.get_children():
		stack.append(child)
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is GeometryInstance3D:
			var paint := (node as GeometryInstance3D).material_override as ShaderMaterial
			if paint:
				if paint.shader == SWAY_SHADER:
					(node as GeometryInstance3D).set_instance_shader_parameter("coastal_wind", maximum)
				elif paint.shader == WET_STONE_SHADER:
					(node as GeometryInstance3D).set_instance_shader_parameter("pools", maximum)
		elif node is Light3D:
			if node.has_meta("preset_shadow"):
				(node as Light3D).shadow_enabled = not low
		elif node is Camera3D:
			if node.has_meta("preset_focus"):
				var lens := node as Camera3D
				lens.attributes.dof_blur_far_enabled = not low
				lens.attributes.dof_blur_near_enabled = not low and lens.get_meta("preset_focus") == 2
		for i in node.get_child_count():
			stack.append(node.get_child(i))


## Use per-instance uniforms so switching one viewport never edits a packed material.
static func _details(room: Node, maximum: bool) -> void:
	var sparks := room.get_node_or_null("Wick/Embers") as GPUParticles3D
	if sparks:
		if not sparks.has_meta("base_count"):
			sparks.set_meta("base_count", sparks.amount)
		var count := int(sparks.get_meta("base_count")) * (3 if maximum else 1)
		if count != sparks.amount:
			sparks.amount = count
	var weather := room.get_node_or_null("CameraRig/Weather") as Weather
	if weather:
		weather.quality(maximum)
	var place: String = room.get_meta("map_id", "harbour")
	if place not in ["harbour", "marsh", "marsh_road", "cannery", "churchyard"] or not room.has_node("World"):
		return
	var bank := room.get_node_or_null("World/Drift") as FogVolume
	if maximum and not bank:
		bank = FogVolume.new()
		bank.name = "Drift"
		bank.size = Vector3(82, 2.8, 14 if place == "harbour" else 36)
		bank.position = Vector3(0, -0.94, 8.4) if place == "harbour" else Vector3(0, 0.12, -4)
		var fog := ShaderMaterial.new()
		fog.shader = preload("res://world/shaders/tide_fog.gdshader")
		bank.material = fog
		room.get_node("World").add_child(bank)
	if bank:
		bank.visible = maximum


## Restore only switches we turned off. Reapplying Low must keep that history.
static func _suppress(target: Object, property: StringName, off: bool) -> void:
	var key := "_graphics_" + String(property)
	if off and target.get(property):
		target.set_meta(key, true)
		target.set(property, false)
	elif not off and target.has_meta(key):
		target.set(property, true)
		target.remove_meta(key)
