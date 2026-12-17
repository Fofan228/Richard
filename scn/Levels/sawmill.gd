extends Node2D

const AXE = preload("res://scn/Items/throwable_axe.tscn")
const SCROLL_KEY = preload("res://scn/Player/combat_progress.gd").SCROLL_KEY
const ENTRY = Vector2(200, -61)
const EXIT = Vector2(124, -61)
const YARD_GATE = Vector2(948, -276)
const YARD_SPAWN = Vector2(12496, -61)
const SCROLL = Vector2(821, -251)
const WIDTH = 1940

var player: CharacterBody2D
var leaving := false
@onready var health_bar = get_node("/root/SceneTransition/PlayerUI/HealthBar")

func _enter_tree():
	Global.playerCurrentPosition = YARD_GATE if Global.sawmill_from_yard else ENTRY
	Global.sawmill_from_yard = false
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
	$Scroll.visible = !Global.forest_cleared.has(SCROLL_KEY)
	if $Scroll.visible:
		var glow := create_tween().set_loops()
		glow.tween_property($Scroll, "modulate", Color(1.28, 1.13, 0.90), 0.7)
		glow.tween_property($Scroll, "modulate", Color.WHITE, 0.7)
	_bind_player.call_deferred()

func _bind_player():
	# The save manager can replace the original scene player on load.
	player = $Player.get_child(-1)
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_right = WIDTH
	camera.limit_bottom = 156
	camera.reset_smoothing()
	Global.playerTransitionHP = player.currentHealth
	player.is_cooldown = false

func _physics_process(_delta):
	if leaving || !is_instance_valid(player) || player.is_queued_for_deletion():
		return
	var near_yard := player.position.distance_to(YARD_GATE) < 54
	$YardHint.visible = near_yard
	$YardHint.text = "E  •  Во двор" if Global.forest_cleared.has(Global.SAWMILL_SHORTCUT) else "E  •  Открыть решётку"
	var near_exit := player.position.distance_to(EXIT) < 98
	var near_scroll: bool = $Scroll.visible && player.position.distance_to(SCROLL) < 75
	$ReturnHint.visible = near_exit
	$ScrollHint.visible = near_scroll
	if !player.is_on_floor() || !Input.is_action_just_pressed("use"):
		return
	if near_scroll:
		Global.forest_cleared[SCROLL_KEY] = true
		Global.combat_progress.award_xp("sawmill/scroll", Global.combat_progress.SCROLL_XP)
		$Scroll.hide()
		$ScrollHint.hide()
		Global.sendNotification.emit("Найден свиток «Круговой удар»  •  Навыки: K")
	elif near_yard:
		Global.forest_cleared[Global.SAWMILL_SHORTCUT] = true
		leaving = true
		Events.recall_axe.emit()
		player.set_physics_process(false)
		Global.playerCurrentPosition = YARD_SPAWN
		Global.playerDirection = -1
		Global.playerTransitionHP = Global.playerCurrentHealth
		SceneTransition.change_scene_to_packed(Global.savedLevels[2])
	elif near_exit:
		leaving = true
		Events.recall_axe.emit()
		player.set_physics_process(false)
		Global.black_pine_from_sawmill = true
		SceneTransition.change_scene_to_file("res://scn/Levels/black_pine.tscn")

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
