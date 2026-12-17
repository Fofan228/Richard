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
