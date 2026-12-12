extends RefCounted

const CHECKER := "res://art/world/textures/cobbles.png"


func test_px():
	T.eq(WorldScale.px(64), 1.0)
	T.eq(WorldScale.px(112), 1.75)


func test_block_material_is_world_triplanar_at_density():
	var tex: Texture2D = load(CHECKER)
	var m := WorldScale.block_material(tex)
	T.ok(m.uv1_triplanar and m.uv1_world_triplanar)
	T.eq(m.uv1_scale, Vector3(0.5, 0.5, 0.5))  # 128 px repeats every 2 m
	T.eq(m.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
	T.ok(is_equal_approx(m.roughness, 0.85), "roughness 0.85")
	T.eq(m.albedo_texture, tex)


func test_facade_size_and_glow():
	var tex: Texture2D = load(CHECKER)
	T.eq(WorldScale.facade_size(tex), Vector2(2, 2))
	var m := WorldScale.facade_material(tex, tex)
	T.ok(m.emission_enabled)
	T.eq(m.emission_texture, tex)
	# Default emission operator adds colour and texture: the colour must be black so only the glow mask lights.
	T.eq(m.emission_operator, BaseMaterial3D.EMISSION_OP_ADD)
	T.eq(m.emission, Color.BLACK)
	T.eq(m.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
	T.eq(m.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS)
	T.ok(not WorldScale.facade_material(tex).emission_enabled, "no glow without a glow layer")


func test_sprite_setup():
	var s := WorldScale.sprite(load(CHECKER))
	T.eq(s.pixel_size, 1.0 / 64.0)
	T.eq(s.billboard, BaseMaterial3D.BILLBOARD_FIXED_Y)
	T.ok(s.shaded)
	T.eq(s.alpha_cut, SpriteBase3D.ALPHA_CUT_DISCARD)
	T.eq(s.texture_filter, BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	T.eq(s.offset.y, 64.0)  # feet at the node origin
	T.eq(s.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	s.free()
