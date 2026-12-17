extends SceneTree
## Loading/asset smoke test; not a screenshot or a subjective visual check.

const ART = preload("res://scn/Levels/original_stage_art.gd")

func _initialize():
	_run.call_deferred()

func _scene(path: String):
	change_scene_to_file("res://scn/Levels/" + path + ".tscn")
	for i in 16:
		await physics_frame

func _require(condition: bool, message: String) -> bool:
	if not condition:
		push_error("Art smoke: " + message)
		quit(1)
	return condition

func _in_atlas(texture: Texture2D, region: Rect2) -> bool:
	return Rect2(Vector2.ZERO, texture.get_size()).encloses(region)

func _running_torches(backdrop: Node) -> int:
	var count := 0
	for child in backdrop.get_children():
		var flame := child.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if flame && flame.is_playing() && flame.sprite_frames.get_frame_count("default") == 4:
			count += 1
	return count

func _run():
	for region in [ART.MASONRY, ART.COPING, ART.ARCH, ART.TIMBER]:
		if not _require(_in_atlas(ART.CASTLE, region), "castle region leaves the original atlas"):
			return
	var brick := ART.CASTLE.get_image().get_region(Rect2i(ART.MASONRY))
	for y in brick.get_height():
		for x in brick.get_width():
			if not _require(brick.get_pixel(x, y).a > 0.99, "masonry includes a transparent seam"):
				return
	for region in [ART.FIELDSTONE, ART.CRATE, ART.LOG_PILE, ART.POST, ART.BANNER, ART.WHEEL, ART.SHRUB, ART.LANTERN, ART.FLOOR_BRACE]:
		if not _require(_in_atlas(ART.PROPS, region), "prop region leaves the original atlas"):
			return
	root.get_node("Global").gate_knight_defeated = true
	await _scene("castle_level")
	var yard_gate := current_scene.find_child("ReturnGate", true, false) as Sprite2D
	if not _require(yard_gate && yard_gate.texture.resource_path.ends_with("castleGateInsideOpen.png"),
		"yard no longer uses the original castle gate"):
		return
	await _scene("black_pine")
	var pines := current_scene.get_node("Pines")
	if not _require(pines.layers.size() == 5 && pines.layers[4].texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"forest lost a parallax layer or pixel filtering"):
		return
	await _scene("sawmill")
	if not _require(_running_torches(current_scene.get_node("Backdrop")) == 3 && is_instance_valid(current_scene.get_node("SpiderQueen").art),
		"sawmill lost the original animated torch or the Queen artwork"):
		return
	await _scene("Hunts/griffin_pass")
	var gryphon := current_scene.get_node("HuntBoss/Art")
	var gryphon_pixels: PackedByteArray = gryphon.torso.get_image().get_data()
	if not _require(current_scene.get_node("Scenery").get_child(0).strips.size() == 4 &&
		gryphon.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "pass lost parallax or pixel filtering"):
		return
	await _scene("Hunts/watchtower")
	var wyvern := current_scene.get_node("HuntBoss/Art")
	if not _require(current_scene.get_node("Scenery").get_child(0).strips.size() == 4 &&
		_running_torches(current_scene.get_node("Scenery")) == 4 &&
		wyvern.torso.get_image().get_data() != gryphon_pixels,
		"tower lost its parallax, flames, or distinct wyvern art"):
		return
	await _scene("Hunts/hunt_ending")
	var picture := current_scene.get_child(0) as TextureRect
	if not _require(picture && picture.texture.resource_path.ends_with("mainmenu.jpg"),
		"ending no longer uses Richard's original menu illustration"):
		return
	print("ART_STYLE_OK yard, black_pine, sawmill, griffin_pass, watchtower, ending")
	quit()
