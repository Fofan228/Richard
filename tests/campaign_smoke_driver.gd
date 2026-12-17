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

func _run():
	Global.gate_knight_defeated = true
	Global.playerCurrentPosition = Vector2(12330, -61)
	await _load_scene("res://scn/Levels/castle_level.tscn")
	await _griffin_route()
	if bad:
		return
	print("GRIFFIN_SMOKE_OK")
	get_tree().quit()

func _griffin_route():
	await _use_at(12330, -61)
	var stage := get_tree().current_scene
	if !_check(stage.name == "GriffinPass", "yard gate did not load Griffin Pass"):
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
	Manager.save_game(SLOT)
	Global.forest_cleared.clear()
	Manager.load_game(SLOT)
	await _frames(18)
	if !_check(Global.forest_cleared.has("GriffinDefeated") && !get_tree().current_scene.has_node("HuntBoss"),
		"griffin respawned after save/load"):
		return
	DirAccess.remove_absolute(SLOT)
	await _use_at(2100, -61)
	_check(get_tree().current_scene.name == "CastleLevel" &&
		absf(get_tree().current_scene.player.position.x - 12330.0) < 30, "pass shortcut did not return to the yard")
