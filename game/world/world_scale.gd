class_name WorldScale
extends RefCounted
## The 2.5D texel-density contract: 64 texels per metre on every texture,
## facade, prop and sprite, so pixels are the same size everywhere.

const TEXELS_PER_METRE := 64.0


static func px(n: float) -> float:
	return n / TEXELS_PER_METRE


## Tiling world texture mapped in world space (triplanar), so any box gets
## the right density without UV work.
static func block_material(tex: Texture2D, roughness := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	var s := TEXELS_PER_METRE / tex.get_width()
	m.uv1_scale = Vector3(s, s, s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = roughness
	return m


## A building's wall face, shown on a quad of facade_size(tex).
static func facade_material(tex: Texture2D, glow: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 0.9
	if glow:
		m.emission_enabled = true
		m.emission_texture = glow
		m.emission = Color.BLACK  # ADD operator: the glow texture alone lights it
		m.emission_energy_multiplier = 2.0
	return m


static func facade_size(tex: Texture2D) -> Vector2:
	return Vector2(px(tex.get_width()), px(tex.get_height()))


## Upright, lit, shadow-casting sprite with its feet at the node origin.
static func sprite(tex: Texture2D) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = 1.0 / TEXELS_PER_METRE
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.offset = Vector2(0, tex.get_height() / 2.0)
	return s


## Round contact shadow under a person or creature.
static func contact_shadow(tex: Texture2D = preload("res://art/world/fx/shadow_person.png")) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "Shadow"
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = facade_size(tex)
	mesh.mesh = quad
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material_override = mat
	mesh.position.y = 0.02
	return mesh
