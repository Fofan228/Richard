extends Node2D

const AXE = preload("res://scn/Items/throwable_axe.tscn")
const BOSS = preload("res://scn/Mobs/Hunts/winged_boss.tscn")
const TONIC = preload("res://scn/Items/health_potion.tscn")
const FONT = preload("res://fonts/belwebdbtrusbyme_bold.otf")
const WIDTH := 2250.0
const GRIFFIN := "GriffinDefeated"
const WYVERN := "WyvernDefeated"
const YARD_GRIFFIN := Vector2(12330, -61)
const PASS_TRAIL := [Vector2(0, 0), Vector2(495, -74), Vector2(850, 0), Vector2(WIDTH, 0)]
const TOWER_TRAIL := [Vector2(0, 0), Vector2(305, -54), Vector2(470, -108), Vector2(650, -54), Vector2(850, 0), Vector2(WIDTH, 0)]
@export var tower := false
var trail: Array:
	get:
		return TOWER_TRAIL if tower else PASS_TRAIL

var player: CharacterBody2D
var leaving := false
var exit_prompt: Label
var far_prompt: Label
@onready var health_bar = get_node("/root/SceneTransition/PlayerUI/HealthBar")

func _enter_tree():
	Global.playerCurrentPosition = Vector2(176, -61)
	Global.playerDirection = 1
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
	for i in trail.size() - 1:
		var step: Vector2 = trail[i]
		_solid(Rect2(step, Vector2(trail[i + 1].x - step.x, 330)))
	_solid(Rect2(-42, -700, 42, 950))
	_solid(Rect2(WIDTH, -700, 42, 950))
	exit_prompt = _label(Vector2(50, -179), "E  •  Во двор", 22)
	far_prompt = _label(Vector2(1880, -184), "", 22)
	_label(Vector2(235, -340), "Дозорная башня" if tower else "Грифоний перевал", 30)
	_label(Vector2(858, -136), "Камень укроет от огня" if tower else "Следи за крыльями. Уходи с линии пикирования.", 18)
	var potion_key := _clear_key() + "TrailTonic"
	if !Global.forest_cleared.has(potion_key):
		var tonic = TONIC.instantiate()
		tonic.position = Vector2(725, -88) if tower else Vector2(725, -108)
		$Supplies.add_child(tonic)
		tonic.picked_up.connect(func(): Global.forest_cleared[potion_key] = true)
	if !Global.forest_cleared.has(_clear_key()):
		var boss = BOSS.instantiate()
		boss.wyvern = tower
		boss.position = Vector2(1540, 0)
		boss.name = "HuntBoss"
		add_child(boss)
	_bind_player.call_deferred()

func _clear_key() -> String:
	return WYVERN if tower else GRIFFIN

func _label(pos: Vector2, value: String, size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.text = value
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("#ffe4b9"))
	label.add_theme_color_override("font_outline_color", Color("#1c2226"))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label

func _bind_player():
	player = $Player.get_child(-1)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_right = int(WIDTH)
	camera.limit_bottom = 156
	camera.reset_smoothing()
	Global.playerTransitionHP = player.currentHealth
	player.is_cooldown = false

func _solid(rect: Rect2):
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var c := CollisionShape2D.new()
	c.shape = shape
	c.position = rect.get_center()
	$Terrain.add_child(c)

func _physics_process(_delta: float):
	if leaving || !is_instance_valid(player) || player.is_queued_for_deletion():
		return
	var near_exit := player.position.x < 190
	var near_far := player.position.x > 2060
	var won := Global.forest_cleared.has(_clear_key())
	exit_prompt.visible = near_exit
	far_prompt.visible = near_far
	far_prompt.text = "E  •  " + ("Завершить охоту" if tower else "Короткий путь во двор") if won else "Путь открывается после победы"
	if !player.is_on_floor() || !Input.is_action_just_pressed("use"):
		return
	if near_far && won && tower:
		_depart()
		SceneTransition.change_scene_to_file("res://scn/Levels/Hunts/hunt_ending.tscn")
	elif near_exit || (near_far && won):
		_depart()
		Global.playerCurrentPosition = Vector2(12686, -61) if tower else YARD_GRIFFIN
		Global.playerDirection = -1
		Global.playerTransitionHP = Global.playerCurrentHealth
		SceneTransition.change_scene_to_packed(Global.savedLevels[2])

func _depart():
	leaving = true
	Events.recall_axe.emit()
	player.set_physics_process(false)

func _throw_axe(direction):
	if leaving || !is_instance_valid(player):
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
