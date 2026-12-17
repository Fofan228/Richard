extends Node

signal sendNotification(notificationText)

# level after main menu
var loadedLevel = preload("res://scn/Levels/first_level.tscn")
var savedLevels = [load("res://scn/Levels/first_level.tscn"), 
	load("res://scn/Levels/dungeon_level.tscn"), 
	load("res://scn/Levels/castle_level.tscn")]
var is_axePicked = false
var is_axeThrown = false
var gate_knight_defeated := false
var forest_cleared: Dictionary = {}
var combat_progress = preload("res://scn/Player/combat_progress.gd").new()
# One-shot spawn hint for the return from the sawmill. Saves restore the player's position separately.
var black_pine_from_sawmill := false
var sawmill_from_yard := false
const SAWMILL_SHORTCUT = "SawmillYardShortcut"
var throwDirection = 0
var is_dungeonGateOpen = false
var road_bridge_open := false
var playerMaxHealth = 80
var playerCurrentHealth = 80
var playerTransitionHP = 80
var playerDirection = 1
var playerCurrentPosition = Vector2(2100, 596)


func _ready():
	combat_progress.leveled_up.connect(func(level: int): sendNotification.emit("Уровень %d  •  Прокачка: K" % level))

# Authored paths are stable per encounter; save the key before actors are reparented.
func legacy_mob_encounter_id(actor: Node) -> String:
	var level_node := actor.get_parent().get_parent()
	var region: String = {
		"FirstLevel": "road", "DungeonLevel": "dungeon", "CastleLevel": "castle",
	}.get(String(level_node.name), "")
	var actor_name := String(actor.name)
	if region.is_empty() || !(actor_name.begins_with("EnemyKnight") || actor_name.begins_with("EnemyWarrior")):
		return ""
	return region + "/" + actor_name
