class_name VFXFrames
extends RefCounted

static func build(texture: Texture2D, frame_size: int, columns: int, rows: int, fps: float, loop := false) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if not frames.has_animation("default"):
		frames.add_animation("default")
	while frames.get_frame_count("default") > 0:
		frames.remove_frame("default", 0)
	frames.set_animation_speed("default", fps)
	frames.set_animation_loop("default", loop)
	for row in rows:
		for col in columns:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(col * frame_size, row * frame_size, frame_size, frame_size)
			atlas.filter_clip = true
			frames.add_frame("default", atlas)
	return frames

static func additive_material() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material
