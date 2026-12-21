extends RefCounted
## Preserve the native pixel grid, water reflections, grade and glow at every tier.

const FULL_ENVIRONMENT := &"_full_environment"


static func apply(harbour: Node, preset: String) -> void:
	var low := preset == "low"
	# Temporary story sets live outside the main light and camera rigs.
	for lamp in harbour.find_children("*", "Light3D", true, false):
		if lamp.has_meta("preset_shadow"):
			lamp.shadow_enabled = not low
	for lens in harbour.find_children("*", "Camera3D", true, false):
		if lens.has_meta("preset_focus"):
			lens.attributes.dof_blur_far_enabled = not low
			lens.attributes.dof_blur_near_enabled = not low and lens.get_meta("preset_focus") == 2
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


## Restore only switches we turned off. Reapplying Low must keep that history.
static func _suppress(target: Object, property: StringName, off: bool) -> void:
	var key := "_graphics_" + String(property)
	if off and target.get(property):
		target.set_meta(key, true)
		target.set(property, false)
	elif not off and target.has_meta(key):
		target.set(property, true)
		target.remove_meta(key)
