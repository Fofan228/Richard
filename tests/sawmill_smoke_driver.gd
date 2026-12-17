extends Node

const SMOKE_SAVE = "user://sawmill-smoke-test.save"

func _ready():
	_run.call_deferred()

func _frames(count: int):
	for i in count:
		await get_tree().physics_frame

func _check(condition: bool, message: String) -> bool:
	if !condition:
		push_error("Sawmill smoke: " + message)
		get_tree().quit(1)
	return condition

func _use():
	Input.action_press("use")
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release("use")

func _run():
	var tree := get_tree()
	Global.gate_knight_defeated = true
	tree.change_scene_to_file("res://scn/Levels/black_pine.tscn")
	await _frames(3)
	await _frames(8)
	var forest := tree.current_scene
	var player = forest.player
	player.position = Vector2(5510, -61)
	await _frames(25)
	if !_check(player.is_on_floor(), "forest gate is not on reachable floor"):
		return
	await _use()
	await _frames(72)
	var mill := tree.current_scene
	if !_check(mill.name == "Sawmill", "forest gate did not load the sawmill"):
		return
	player = mill.player
	player.position = Vector2(560, -60)
	await _frames(20)
	# Throw via the real player animation, and wait for contact with the marked beam.
	Input.action_press("throw")
	await tree.process_frame
	await tree.physics_frame
	Input.action_release("throw")
	await _frames(50)
	var items := mill.get_node("Items")
	if !_check(items.get_child_count() == 1 && items.get_child(0).embedded, "thrown axe did not create its foothold"):
		return
	# Use the actual movement and jump actions for both steps.
	Input.action_press("jump")
	Input.action_press("right")
	await _frames(14)
	Input.action_release("right")
	await _frames(7)
	Input.action_release("jump")
	await _frames(28)
	print("Foothold landing: ", player.position, " floor=", player.is_on_floor())
	if !_check(player.is_on_floor() && player.position.y < -100, "first jump missed the axe handle"):
		return
	Input.action_press("jump")
	Input.action_press("right")
	await _frames(25)
	Input.action_release("right")
	Input.action_release("jump")
	await _frames(32)
	print("Deck landing: ", player.position, " floor=", player.is_on_floor())
	if !_check(player.is_on_floor() && player.position.y < -216 && player.position.x > 700,
		"second jump did not reach the upper deck"):
		return
	Input.action_press("right")
	await _frames(14)
	Input.action_release("right")
	await _frames(3)
	await _use()
	if !_check(Global.forest_cleared.has("SawmillCircularStrikeScroll") && !mill.get_node("Scroll").visible,
		"scroll was not picked up"):
		return
	Manager.save_game(SMOKE_SAVE)
	Global.forest_cleared.clear()
	Manager.load_game(SMOKE_SAVE)
	DirAccess.remove_absolute(SMOKE_SAVE)
	await _frames(8)
	mill = tree.current_scene
	if !_check(mill.name == "Sawmill" && Global.forest_cleared.has("SawmillCircularStrikeScroll") &&
		!mill.get_node("Scroll").visible, "scroll did not persist across save and load"):
		return
	player = mill.player
	player.position = Vector2(124, -61)
	await _frames(20)
	await _use()
	await _frames(72)
	forest = tree.current_scene
	if !_check(forest.name == "BlackPine" && forest.player.position.x > 5350,
		"return gate did not spawn at the sawmill end of Black Pine"):
		return
	print("SAWMILL_SMOKE_OK")
	tree.quit()
