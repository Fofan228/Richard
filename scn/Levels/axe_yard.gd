extends Node2D

const CASTLE_EXIT = Vector2(4820, -252)
const YARD_SPAWN = Vector2(320, -61)
const RETURN_GATE = Vector2(136, -60)
const TOWER_GATE = Vector2(686, -61)
const GRIFFIN_GATE = Vector2(330, -61)
const SAWMILL_GATE = Vector2(496, -61)
const FOREST_GATE = Vector2(954, -276)

@onready var castle = get_parent()
@onready var court = $Courtyard
@onready var camera = $Courtyard/Camera2D
@onready var hint = $Courtyard/Hint
@onready var indoor_light = castle.get_node("Decorations/DirectionalLight2D")
var leaving := false

func _ready():
	indoor_light.enabled = true
	$Courtyard/SawmillGrate/LockedBars.visible = !Global.forest_cleared.has(Global.SAWMILL_SHORTCUT)

func _physics_process(_delta):
	# Loading a save replaces the original player and can start inside the yard.
	var player = castle.get("player")
	if leaving || !is_instance_valid(player) || player.is_queued_for_deletion():
		return
	var local_pos: Vector2 = court.to_local(player.global_position)
	var inside := local_pos.x >= 0 && local_pos.x < 1068
	if inside && !camera.is_current():
		_use_yard_camera()
	var near_door: bool = (local_pos.distance_to(RETURN_GATE) if inside else
		player.global_position.distance_to(CASTLE_EXIT)) < 100
	$Entrance/Prompt.visible = !inside && near_door
	$Courtyard/ReturnPrompt.visible = inside && near_door
	if inside:
		_update_hint(local_pos)
		if local_pos.distance_to(TOWER_GATE) < 52 && _tower_open() && player.is_on_floor() && Input.is_action_just_pressed("use"):
			_leave_yard(player, "res://scn/Levels/Hunts/watchtower.tscn", false)
			return
		if local_pos.distance_to(GRIFFIN_GATE) < 52 && player.is_on_floor() && Input.is_action_just_pressed("use"):
			_leave_yard(player, "res://scn/Levels/Hunts/griffin_pass.tscn", false)
			return
		if local_pos.distance_to(SAWMILL_GATE) < 54 && Global.forest_cleared.has(Global.SAWMILL_SHORTCUT) && player.is_on_floor() && Input.is_action_just_pressed("use"):
			_leave_yard(player, "res://scn/Levels/sawmill.tscn", true)
			return
		if local_pos.distance_to(FOREST_GATE) < 82 && player.is_on_floor() && Input.is_action_just_pressed("use"):
			_leave_yard(player, "res://scn/Levels/black_pine.tscn", false)
			return
	if near_door && player.is_on_floor() && Input.is_action_just_pressed("use"):
		Events.recall_axe.emit()
		player.velocity = Vector2.ZERO
		player.global_position = CASTLE_EXIT if inside else court.to_global(YARD_SPAWN)
		if inside:
			indoor_light.enabled = true
			camera.enabled = false
			player.get_node("Camera2D").make_current()
			player.get_node("Camera2D").reset_smoothing()
		else:
			_use_yard_camera()

func _leave_yard(player: CharacterBody2D, path: String, from_yard: bool):
	leaving = true
	Events.recall_axe.emit()
	var snapshot := PackedScene.new()
	snapshot.pack(castle)
	Global.savedLevels[2] = snapshot
	player.set_physics_process(false)
	Global.sawmill_from_yard = from_yard
	SceneTransition.change_scene_to_file(path)

func _use_yard_camera():
	indoor_light.enabled = false
	camera.enabled = true
	camera.make_current()

func _tower_open() -> bool:
	return Global.forest_cleared.has("SawmillSpiderQueen") && Global.forest_cleared.has("GriffinDefeated")

func _update_hint(pos: Vector2):
	if pos.distance_to(TOWER_GATE) < 52:
		hint.text = "E  •  Дозорная башня" if _tower_open() else "Башня откроется после двух охот"
	elif pos.distance_to(GRIFFIN_GATE) < 52:
		hint.text = "E  •  Грифоний перевал"
	elif pos.distance_to(SAWMILL_GATE) < 54:
		hint.text = "E  •  На лесопилку" if Global.forest_cleared.has(Global.SAWMILL_SHORTCUT) else "Решётка заперта со стороны лесопилки"
	elif pos.distance_to(FOREST_GATE) < 82:
		hint.text = "E  •  В Чёрный бор"
	elif pos.x > 700 && pos.y < -250:
		hint.text = "Чёрный бор  →     •     Крепость  ←"
	elif Global.is_axeThrown:
		var axe = castle.get_node_or_null("Items/ThrowableAxe")
		if axe && axe.embedded && axe.global_position.y > -52:
			hint.text = "Слишком низко! Верни топор и подойди ближе к дереву"
		elif axe && axe.embedded:
			hint.text = "Запрыгни на рукоять, затем на уступ  •  Удерживай пробел"
		else:
			hint.text = "ПКМ или X — вернуть топор"
	else:
		hint.text = "ПКМ или X — брось топор в дерево с зарубками справа"
