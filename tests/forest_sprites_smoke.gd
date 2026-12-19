extends SceneTree

const VISUAL = preload("res://scn/Mobs/Forest/forest_beast_sprites.gd")

func _initialize():
	_run.call_deferred()

func _run():
	root.get_node("Global").forest_cleared.clear()
	root.get_node("Global").gate_knight_defeated = true
	change_scene_to_file("res://scn/Levels/black_pine.tscn")
	for i in 12:
		await physics_frame
	var wolf = current_scene.get_node("Mobs/ClearingWolf")
	var spider = current_scene.get_node("Mobs/RidgeSpider")
	for mob in [wolf, spider]:
		mob.set_physics_process(false)
		var art = mob.get_node("Art")
		var sprite: AnimatedSprite2D = art.sprite
		var sheet: Texture2D = VISUAL.WOLF_SHEET if mob == wolf else VISUAL.SPIDER_SHEET
		for row in VISUAL.ROWS.size():
			var clip: StringName = VISUAL.ROWS[row]
			for column in VISUAL.FRAME_COUNT:
				var tex := sprite.sprite_frames.get_frame_texture(clip, column) as AtlasTexture
				if tex == null or tex.atlas != sheet or tex.region != Rect2(Vector2i(column, row) * VISUAL.CELL, VISUAL.CELL):
					push_error("Missing or incorrect forest animation frame: " + clip)
					quit(1)
					return
		var pairs := {mob.Phase.WARN: &"warn", mob.Phase.LUNGE: &"attack",
			mob.Phase.RECOVER: &"recover", mob.Phase.HURT: &"hurt",
			mob.Phase.CLIMB: &"climb", mob.Phase.DEAD: &"death"}
		for phase in pairs:
			mob._change(phase, 1.0)
			mob.elapsed = 0.97
			art.update_pose()
			if sprite.animation != pairs[phase] or sprite.frame != 7:
				push_error("Forest animation did not advance to its last frame")
				quit(1)
				return
		mob._change(mob.Phase.WARN, 0.6)
		mob.elapsed = 0.30
		art.update_pose()
		if sprite.scale.y >= 1.94 or sprite.position.y <= -49.0:
			push_error("Missing foot-anchored windup compression")
			quit(1)
			return
		mob._change(mob.Phase.DEAD, 0.78)
		mob.elapsed = 0.55
		art.update_pose()
		if sprite.frame != 7:
			push_error("Death must hold the final pose before fading")
			quit(1)
			return
		mob.facing = -1.0
		art.update_pose()
		if sprite.flip_h != (mob == wolf):
			push_error("Wolf must mirror without flipping the front-facing spider")
			quit(1)
			return
		mob._change(mob.Phase.WATCH)
		mob.running = true
		art.update_pose()
		if sprite.animation != &"move":
			push_error("Running animation missing")
			quit(1)
			return
	print("FOREST_SPRITES_OK wolf and spider, 128 frames, 6 timed states each")
	quit()
