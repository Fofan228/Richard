extends Node

const SLOT := "user://richard-campaign-smoke.save"
var bad := false

func _ready():
	_run.call_deferred()

func _frames(n: int):
	for i in n:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> bool:
	if !ok:
		bad = true
		push_error("Campaign smoke: " + message)
		DirAccess.remove_absolute(SLOT)
		get_tree().quit(1)
	return ok

func _load_scene(path: String):
	get_tree().change_scene_to_file(path)
	await _frames(18)

func _use_at(x: float, y: float):
	var level = get_tree().current_scene
	level.player.position = Vector2(x, y)
	level.player.velocity = Vector2.ZERO
	await _frames(20)
	Input.action_press("use")
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release("use")
	await _frames(75)

func _until_phase(boss: Node, wanted: int, n: int) -> bool:
	for i in n:
		if !is_instance_valid(boss):
			return false
		if boss.phase == wanted:
			return true
		await get_tree().physics_frame
	return false

func _walk_approach(stage: Node) -> bool:
	var player = stage.player
	var previous_floor := 0.0
	Input.action_press("right")
	for i in range(1, stage.trail.size() - 1):
		var step: Vector2 = stage.trail[i]
		if step.y < previous_floor:
			var budget := 145
			while player.position.x < step.x - 60.0 && budget > 0:
				budget -= 1
				await _frames(1)
			if !_check(budget > 0, "approach blocked before ledge %s at %s" % [str(step), str(player.position)]):
				Input.action_release("right")
				return false
			var landing_budget := 40
			while !player.is_on_floor() && landing_budget > 0:
				landing_budget -= 1
				await _frames(1)
			if !_check(landing_budget > 0, "approach jump began off the floor"):
				Input.action_release("right")
				return false
			Input.action_press("jump")
			await _frames(23)
			Input.action_release("jump")
			await _frames(23)
			print("Approach ", stage.name, " ", step, " => ", player.position)
		previous_floor = step.y
	var budget := 170
	while player.position.x < 883.0 && budget > 0:
		budget -= 1
		await _frames(1)
	Input.action_release("right")
	for i in 45:
		if player.is_on_floor():
			break
		await _frames(1)
	return _check(budget > 0 && player.is_on_floor(), "could not reach %s arena: %s" % [stage.name, str(player.position)])

func _run():
	await _opening_route()
	if bad:
		return
	await _use_at(12686, -61)
	if !_check(get_tree().current_scene.name == "CastleLevel", "tower opened before either hunt"):
		return
	var forest_first := OS.get_cmdline_user_args().has("--forest-first")
	if forest_first:
		await _queen_route()
	else:
		await _griffin_route()
	if bad:
		return
	await _use_at(12686, -61)
	if !_check(get_tree().current_scene.name == "CastleLevel", "tower opened after only one hunt"):
		return
	if forest_first:
		await _griffin_route()
	else:
		await _queen_route()
	if bad:
		return
	Manager.save_game(SLOT)
	Global.forest_cleared.clear()
	Manager.load_game(SLOT)
	await _frames(18)
	if !_check(Global.forest_cleared.has("SawmillSpiderQueen") && Global.forest_cleared.has("GriffinDefeated"),
		"two completed hunts did not survive reloading the yard"):
		return
	await _wyvern_route()
	if bad:
		return
	DirAccess.remove_absolute(SLOT)
	print("CAMPAIGN_SMOKE_OK ", "forest-first" if forest_first else "griffin-first")
	get_tree().quit()

func _opening_route():
	await _load_scene("res://scn/MainMenu/menu.tscn")
	get_tree().current_scene._on_play_btn_pressed()
	await _frames(86)
	var road := get_tree().current_scene
	if !_check(road.name == "FirstLevel", "new game did not open the road"):
		return
	# Position at the existing sensors to smoke-test handoffs without a long walkthrough.
	await _use_at(57, 1440)
	var dungeon := get_tree().current_scene
	if !_check(dungeon.name == "DungeonLevel", "road did not hand off to the dungeon"):
		return
	var axe := dungeon.get_node("Items/ThrowableAxe")
	axe._pick_up()
	dungeon._on_axe_detector_body_entered(null)
	if !_check(Global.is_axePicked && dungeon.is_leverActivated, "axe pickup did not support the dungeon lever"):
		return
	await _use_at(8078, 449)
	road = get_tree().current_scene
	if !_check(road.name == "FirstLevel", "dungeon did not return to the road"):
		return
	road._on_axe_detector_body_entered(null)
	if !_check(road.is_leverActivated, "bridge did not activate"):
		return
	await _frames(60)
	Manager.save_game(SLOT)
	Global.is_axePicked = false
	Global.is_dungeonGateOpen = false
	Global.road_bridge_open = false
	Global.playerMaxHealth = 1
	Manager.load_game(SLOT)
	await _frames(18)
	road = get_tree().current_scene
	if !_check(Global.is_axePicked && Global.is_dungeonGateOpen && road.is_leverActivated && Global.playerMaxHealth == 80,
		"opening progress did not survive restoring the road"):
		return
	await _use_at(11200, 346)
	var castle := get_tree().current_scene
	if !_check(castle.name == "CastleLevel" && !Global.gate_knight_defeated, "road did not lead to an uncleared castle"):
		return
	var knight := castle.get_node("Mobs/KnightBoss")
	for i in 5:
		Events.playerAttack.emit(50, knight.get_node("AttackDirection/DamageBox/HurtBox"))
	await _frames(110)
	if !_check(Global.gate_knight_defeated && castle.has_node("AxeYard"), "knight victory did not open the courtyard"):
		return
	await _use_at(4820, -252)
	_check(castle.player.position.x > 12000.0, "castle door did not enter the courtyard")

func _queen_route():
	await _use_at(12954, -276)
	if !_check(get_tree().current_scene.name == "BlackPine", "yard gate did not load Black Pine"):
		return
	await _use_at(5510, -61)
	var stage := get_tree().current_scene
	if !_check(stage.name == "Sawmill", "Black Pine did not lead to the mill"):
		return
	var queen := stage.get_node("SpiderQueen")
	stage.player.position = Vector2(1410, -60)
	if !_check(await _until_phase(queen, queen.Phase.WARN, 90), "queen did not warn"):
		return
	stage.player.position = Vector2(1690, -60)
	if !_check(await _until_phase(queen, queen.Phase.RECOVER, 120), "queen did not land"):
		return
	await _frames(9)
	for i in 5:
		Events.playerAttack.emit(50, queen.get_node("Hurt"))
	await _frames(42)
	if !_check(Global.forest_cleared.has("SawmillSpiderQueen") && !Global.forest_cleared.has("SawmillCircularStrikeScroll"),
		"queen could not be beaten without the scroll"):
		return
	await _use_at(124, -61)
	if !_check(get_tree().current_scene.name == "BlackPine", "mill exit did not return to Black Pine"):
		return
	await _use_at(126, -60)
	_check(get_tree().current_scene.name == "CastleLevel", "Black Pine exit did not return to the yard")

func _wyvern_route():
	await _use_at(12686, -61)
	var stage := get_tree().current_scene
	if !_check(stage.name == "Watchtower", "tower did not unlock after both hunts"):
		return
	if !await _walk_approach(stage):
		return
	var dragon := stage.get_node("HuntBoss")
	dragon.set_physics_process(false)
	await _use_at(2135, -61)
	if !_check(get_tree().current_scene == stage, "ending was available before defeating the wyvern"):
		return
	stage.player.position = Vector2(1510, -60)
	dragon.set_physics_process(true)
	if !_check(await _until_phase(dragon, dragon.Phase.WARN, 100), "wyvern did not start the first phase"):
		return
	# Ensure the target cannot be the old exit-side position from the gate check.
	stage.player.position = Vector2(1180 if dragon.target.x > 1450 else 1890, -60)
	if !_check(!dragon.is_breath && await _until_phase(dragon, dragon.Phase.RECOVER, 140), "first phase did not dive and land"):
		return
	await _frames(9)
	for i in 3:
		Events.playerAttack.emit(65, dragon.get_node("Hurt"))
	if !_check(dragon.hp > 0 && dragon.hp <= dragon.max_hp / 2.0, "fight did not reach phase two"):
		return
	stage.player.position = Vector2(1250, -60)
	var before: int = stage.player.currentHealth
	if !_check(await _until_phase(dragon, dragon.Phase.WARN, 250) && dragon.is_breath, "second phase did not warn before fire"):
		return
	if !_check(await _until_phase(dragon, dragon.Phase.RECOVER, 140), "wyvern did not land after fire"):
		return
	if !_check(stage.player.currentHealth == before, "marked cover did not block the fire"):
		return
	stage.player.position = Vector2(1510, -60)
	if !_check(await _until_phase(dragon, dragon.Phase.WARN, 250) && await _until_phase(dragon, dragon.Phase.RECOVER, 140),
		"wyvern did not repeat the fire cycle"):
		return
	if !_check(stage.player.currentHealth == before - 32, "exposed player did not take exactly one fire hit"):
		return
	for i in 3:
		Events.playerAttack.emit(65, dragon.get_node("Hurt"))
	await _frames(50)
	if !_check(Global.forest_cleared.has("WyvernDefeated") && Global.combat_progress.rewarded.get("hunt/WyvernDefeated") == 250, "wyvern victory or XP was not recorded"):
		return
	await _use_at(2135, -61)
	_check(get_tree().current_scene.name == "HuntEnding", "final gate did not display the campaign ending")

func _griffin_route():
	await _use_at(12330, -61)
	var stage := get_tree().current_scene
	if !_check(stage.name == "GriffinPass", "yard gate did not load Griffin Pass"):
		return
	if !await _walk_approach(stage):
		return
	var boss := stage.get_node("HuntBoss")
	var initial_hp: int = boss.hp
	Events.playerAttack.emit(50, boss.get_node("Hurt"))
	if !_check(boss.hp == initial_hp, "griffin can be hit before landing"):
		return
	stage.player.position = Vector2(1450, -60)
	if !_check(await _until_phase(boss, boss.Phase.WARN, 90), "griffin did not warn before dive"):
		return
	stage.player.position = Vector2(1820, -60)
	if !_check(await _until_phase(boss, boss.Phase.RECOVER, 100), "griffin did not land"):
		return
	await _frames(7)
	if !_check(stage.player.currentHealth == 80, "moving away did not dodge the griffin"):
		return
	for i in 5:
		Events.playerAttack.emit(50, boss.get_node("Hurt"))
	await _frames(50)
	if !_check(Global.forest_cleared.has("GriffinDefeated") && !stage.has_node("HuntBoss"), "griffin victory was not recorded"):
		return
	var progress = Global.combat_progress
	var saved_xp: int = progress.xp
	var saved_level: int = progress.level
	Manager.save_game(SLOT)
	Global.forest_cleared.clear()
	progress.restore({})
	Manager.load_game(SLOT)
	await _frames(18)
	if !_check(progress.xp == saved_xp && progress.level == saved_level &&
		progress.rewarded.get("hunt/GriffinDefeated") == 180 &&
		!progress.award_xp("hunt/GriffinDefeated", 180), "griffin XP or level did not persist"):
		return
	if !_check(Global.forest_cleared.has("GriffinDefeated") && !get_tree().current_scene.has_node("HuntBoss"),
		"griffin respawned after save/load"):
		return
	DirAccess.remove_absolute(SLOT)
	await _use_at(2100, -61)
	_check(get_tree().current_scene.name == "CastleLevel" &&
		absf(get_tree().current_scene.player.position.x - 12330.0) < 30, "pass shortcut did not return to the yard")
