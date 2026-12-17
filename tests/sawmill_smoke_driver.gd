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
	await _tap("use")

func _tap(action: String):
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release(action)

func _run():
	var tree := get_tree()
	var isolated = Global.combat_progress.get_script().new()
	if !_check(isolated.award_xp("road/EnemyKnight", 25) &&
		isolated.award_xp("road/EnemyKnight2", 25) &&
		!isolated.award_xp("road/EnemyKnight", 25) && isolated.xp == 50,
		"distinct encounters or repeat XP rules failed"):
		return
	for i in 3:
		isolated.spend_attribute("vitality")
	isolated.award_xp("castle/gate_knight", 120)
	isolated.award_xp("sawmill/queen", 160)
	if !_check(isolated.level == 3 && isolated.points_left == 2 && isolated.skill_points() == 1,
		"level 2/3 rewards did not recover an all-vitality start"):
		return
	isolated.spend_attribute("strength")
	isolated.spend_attribute("agility")
	if !_check(isolated.learn(true) && isolated.skill_points() == 0, "skill point not consumed"):
		return
	isolated.restore({"attributes": {"strength": 2, "agility": 2},
		"circular_strike_learned": true}, true, {"ClearingWolf": true, "CampWolf": true})
	if !_check(isolated.xp == 160 && isolated.level == 2 && isolated.circular_strike_learned &&
		!isolated.award_xp("black_pine/ClearingWolf", 20) && isolated.skill_points() == 0,
		"legacy victories or learned skill did not migrate"):
		return
	Global.gate_knight_defeated = true
	tree.change_scene_to_file("res://scn/Levels/black_pine.tscn")
	await _frames(3)
	await _frames(8)
	var forest := tree.current_scene
	var player = forest.player
	var live_progress = Global.combat_progress
	for wolf_name in ["ClearingWolf", "BridgeWolf"]:
		var wolf := forest.get_node("Mobs/" + wolf_name)
		Events.playerAttack.emit(1000, wolf.get_node("Hurt"))
		Events.playerAttack.emit(1000, wolf.get_node("Hurt"))
	if !_check(live_progress.xp == 40, "two distinct wolves did not award XP exactly once"):
		return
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
	# Re-enter the mill, open the shortcut from inside, and return via the yard.
	player = forest.player
	await _frames(15)
	await _use()
	await _frames(80)
	mill = tree.current_scene
	if !_check(mill.name == "Sawmill", "forest gate did not reopen"):
		return
	player = mill.player
	player.position = Vector2(948, -276)
	await _frames(16)
	await _use()
	await _frames(80)
	var yard := tree.current_scene
	if !_check(yard.name == "CastleLevel" && Global.forest_cleared.has(Global.SAWMILL_SHORTCUT),
		"shortcut did not open from the sawmill"):
		return
	player = yard.player
	await _frames(18)
	if !_check(absf(player.position.x - 12496.0) < 20.0, "shortcut did not return to the correct yard door"):
		return
	Manager.save_game(SMOKE_SAVE)
	Global.forest_cleared.clear()
	Manager.load_game(SMOKE_SAVE)
	await _frames(22)
	if !_check(Global.forest_cleared.has(Global.SAWMILL_SHORTCUT), "shortcut did not persist"):
		return
	await _use()
	await _frames(80)
	mill = tree.current_scene
	if !_check(mill.name == "Sawmill" && absf(mill.player.position.x - 948.0) < 20.0,
		"unlocked yard door did not return to the mill"):
		return
	player = mill.player
	var queen := mill.get_node("SpiderQueen")
	var hp_before: int = queen.hp
	Events.playerAttack.emit(65, queen.get_node("Hurt"))
	if !_check(queen.hp == hp_before, "queen was vulnerable before landing"):
		return
	player.position = Vector2(1400, -60)
	await _frames(60)
	if !_check(queen.phase == queen.Phase.WARN, "queen did not telegraph its landing"):
		return
	player.position = Vector2(1650, -60)
	var player_hp: int = player.currentHealth
	await _frames(55)
	if !_check(queen.phase == queen.Phase.RECOVER && player.currentHealth == player_hp,
		"dodging after warning did not avoid the impact"):
		return
	Events.playerAttack.emit(60, queen.get_node("Hurt"))
	if !_check(queen.hp == hp_before - 60, "queen was not vulnerable during recovery"):
		return
	# Stay on the next marker: exactly one hit while holding the same position.
	for i in 240:
		if queen.phase == queen.Phase.WARN:
			break
		await _frames(1)
	if !_check(queen.phase == queen.Phase.WARN, "queen did not start a second attack"):
		return
	await _frames(85)
	if !_check(queen.phase == queen.Phase.RECOVER && player.currentHealth == player_hp - 24,
		"standing on the marker did not result in exactly one impact"):
		return
	for i in 3:
		Events.playerAttack.emit(60, queen.get_node("Hurt"))
	if !_check(queen.phase == queen.Phase.DEFEATED, "queen skipped its defeat phase"):
		return
	await _frames(40)
	if !_check(!mill.has_node("SpiderQueen") && Global.forest_cleared.has("SawmillSpiderQueen"),
		"victory was not recorded"):
		return

	var progress = Global.combat_progress
	if !_check(!progress.learn(true), "unqualified character learned the skill"):
		return
	progress.spend_attribute("strength")
	progress.spend_attribute("agility")
	if !_check(!progress.learn(false) && progress.learn(true) && !progress.learn(true),
		"skill gate or one-time learning failed"):
		return
	var targets := {}
	for offset in [-105, 105, 230]:
		var hurt := Area2D.new()
		hurt.collision_layer = 16
		hurt.collision_mask = 0
		hurt.position = Vector2(1500 + offset, -60)
		var collision := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 5
		collision.shape = circle
		hurt.add_child(collision)
		mill.add_child(hurt)
		targets[hurt] = 0
	Events.playerAttack.connect(func(damage, hit):
		if targets.has(hit) && damage == 65 + progress.bonus_damage():
			targets[hit] += 1
	)
	player.position = Vector2(1500, -60)
	await _frames(30)
	await _tap("circular_strike")
	await _frames(3)
	var hits: Array = targets.values()
	if !_check(hits == [1, 1, 0], "circular attack did not hit exactly once on both sides: %s" % str(hits)):
		return
	await _tap("circular_strike")
	await _frames(3)
	if !_check(targets.values() == [1, 1, 0], "cooldown allowed a repeated circular strike"):
		return
	var xp_before_save: int = progress.xp
	if !_check(xp_before_save == 240 && progress.level == 2 && progress.skill_points() == 0,
		"real scroll and queen did not award progression"):
		return
	var before_vitality: int = player.maxHealth
	progress.spend_attribute("vitality")
	if !_check(player.maxHealth == before_vitality + 5 && progress.attack_cooldown() < 0.65,
		"attributes did not take effect"):
		return
	Manager.save_game(SMOKE_SAVE)
	progress.restore({})
	Manager.load_game(SMOKE_SAVE)
	await _frames(8)
	DirAccess.remove_absolute(SMOKE_SAVE)
	if !_check(progress.circular_strike_learned && progress.points_left == 1 && progress.xp == xp_before_save &&
		progress.level == 2 && !progress.award_xp("sawmill/queen", 160) &&
		tree.current_scene.player.maxHealth == before_vitality + 5 &&
		!tree.current_scene.has_node("SpiderQueen"), "learned skill or boss victory did not survive load"):
		return
	print("SAWMILL_SMOKE_OK")
	tree.quit()
