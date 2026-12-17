extends Node2D

const AXE = preload("res://scn/Items/throwable_axe.tscn")
const ENTRY = Vector2(268, -61)
const SAWMILL_GATE = Vector2(5510, -61)
const EXIT = Vector2(126, -60)
const YARD_RETURN = Vector2(12910, -277)
const WIDTH = 5632
# Each section starts at (x, surface_y). The same edges drive scenery and collision.
const TRAIL = [Vector2(0, 0), Vector2(1264, -96), Vector2(2144, 0),
	Vector2(3248, -96), Vector2(4208, 0), Vector2(WIDTH, 0)]

var player: CharacterBody2D
var leaving := false
@onready var health_bar = get_node("/root/SceneTransition/PlayerUI/HealthBar")

func _enter_tree():
	Global.playerCurrentPosition = SAWMILL_GATE if Global.black_pine_from_sawmill else ENTRY
	Global.playerDirection = -1 if Global.black_pine_from_sawmill else 1
	Global.black_pine_from_sawmill = false
	Global.playerTransitionHP = Global.playerCurrentHealth
	Global.is_axePicked = true
	Global.is_axeThrown = false

func _ready():
	Global.loadedLevel = load(scene_file_path)
	Events.playerDeath.connect(_on_death)
	Events.throwAxe.connect(_throw_axe)
	Events.healthChanged.connect(_health_changed)
	health_bar.max_value = Global.playerMaxHealth
	_health_changed(Global.playerCurrentHealth)
	for i in TRAIL.size() - 1:
		var start: Vector2 = TRAIL[i]
		_add_solid(Rect2(start, Vector2(TRAIL[i + 1].x - start.x, 384)))
	_add_solid(Rect2(-48, -720, 48, 960))
	_add_solid(Rect2(WIDTH - 48, -720, 48, 960))
	for item in $Supplies.get_children():
		var key := str(item.name)
		if Global.forest_cleared.has(key):
			item.queue_free()
		else:
			item.picked_up.connect(func(): Global.forest_cleared[key] = true)
	# The save manager replaces the player while restoring a level.
	_bind_player.call_deferred()

func _bind_player():
	player = $Player.get_child(-1)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_right = WIDTH
	camera.limit_bottom = 156
	camera.reset_smoothing()
	Global.playerTransitionHP = player.currentHealth
	# Cooldown timers are transient and are not restored by the save manager.
	player.is_cooldown = false

func _add_solid(rect: Rect2):
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = rect.get_center()
	$Terrain.add_child(collider)

func _physics_process(_delta):
	if leaving || !is_instance_valid(player):
		return
	var near_exit := player.position.distance_to(EXIT) < 112
	$ReturnHint.visible = near_exit
	$EndHint.visible = player.position.x > WIDTH - 330
	if player.position.distance_to(SAWMILL_GATE) < 95 && player.is_on_floor() && Input.is_action_just_pressed("use"):
		leaving = true
		Events.recall_axe.emit()
		player.set_physics_process(false)
		SceneTransition.change_scene_to_file("res://scn/Levels/sawmill.tscn")
		return
	if near_exit && player.is_on_floor() && Input.is_action_just_pressed("use"):
		leaving = true
		Events.recall_axe.emit()
		player.set_physics_process(false)
		Global.playerCurrentPosition = YARD_RETURN
		Global.playerDirection = -1
		Global.playerTransitionHP = Global.playerCurrentHealth
		SceneTransition.change_scene_to_packed(Global.savedLevels[2])

func _throw_axe(direction):
	if leaving:
		return
	Global.throwDirection = direction
	var axe = AXE.instantiate()
	axe.position = player.position + Vector2.UP * 35
	$Items.add_child(axe)

func _health_changed(hp):
	health_bar.value = hp
	Global.playerCurrentHealth = hp

func _on_death():
	if leaving:
		return
	leaving = true
	_health_changed(Global.playerTransitionHP)
	SceneTransition.change_scene_to_file("res://scn/MainMenu/menu.tscn")

func saveData():
	return {
		"filename": scene_file_path, "nodeName": name,
		"parent": get_parent().get_path(), "pos_x": position.x, "pos_y": position.y
	}
