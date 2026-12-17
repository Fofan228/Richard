extends Node

var isGamePaused = false

@onready var pauseMenu = get_node(^"/root/SceneTransition/PlayerUI/PauseMenu")
@onready var healthBar = get_node(^"/root/SceneTransition/PlayerUI/HealthBar")
@onready var optionsNode = get_node(^"/root/SceneTransition/PlayerUI/Options")
@onready var gameOverWindow = get_node(^"/root/SceneTransition/PlayerUI/GameOverWindow")

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.connect("continuePressed", Callable(self, "_on_continue_pressed"))
	Events.connect("quitPressed", Callable(self, "_on_quit_pressed"))
	Events.connect("savePressed", Callable(self, "_on_save_pressed"))
	Events.connect("loadPressed", Callable(self, "_on_load_pressed"))

func _process(_delta):
	if get_parent().has_node("Menu") || (get_tree().current_scene && get_tree().current_scene.is_in_group("NoHUD")):
		healthBar.visible = false
	else:
		healthBar.visible = true
	
	if (Input.is_action_just_pressed("ui_cancel") && !get_parent().has_node("Menu")
	&& !(get_tree().current_scene && get_tree().current_scene.is_in_group("NoHUD"))
	&& optionsNode != null && optionsNode.visible != true
	&& gameOverWindow != null && gameOverWindow.visible != true):
		isGamePaused = !isGamePaused
	
	if isGamePaused == true:
		get_tree().paused = true
		pauseMenu.show()
	else:
		get_tree().paused = false
		pauseMenu.hide()

func _on_continue_pressed():
	isGamePaused = !isGamePaused

func _on_quit_pressed():
	isGamePaused = false
	get_tree().get_first_node_in_group("Persist").queue_free()
	SceneTransition.change_scene_to_file("res://scn/MainMenu/menu.tscn")

func _on_save_pressed():
	save_game()
	isGamePaused = !isGamePaused

func _on_load_pressed():
	load_game()
	isGamePaused = !isGamePaused

func save_game(save_path: String = "user://savegame.save"):
	var levelNode = get_tree().current_scene
	if !is_instance_valid(levelNode) || !levelNode.has_method("saveData"):
		return
	var saveFile = FileAccess.open(save_path, FileAccess.WRITE)
	if saveFile == null:
		push_warning("Не удалось открыть сохранение для записи")
		return
	var saveNodes = get_tree().get_nodes_in_group("Persist")
	var scene = PackedScene.new()
	scene.pack(levelNode)
	match levelNode.get_name():
		"FirstLevel":
			Global.savedLevels[0] = scene
		"DungeonLevel":
			Global.savedLevels[1] = scene
		"CastleLevel":
			Global.savedLevels[2] = scene
	
	var playerNode = levelNode.get_node("Player").get_child(-1)
	
	# firstly saving level and player nodes
	var level_data = levelNode.saveData()
	level_data["gate_knight_defeated"] = Global.gate_knight_defeated
	level_data["forest_cleared"] = Global.forest_cleared
	level_data["combat_progress"] = Global.combat_progress.snapshot()
	level_data["has_axe"] = Global.is_axePicked || Global.is_axeThrown
	level_data["dungeon_gate_open"] = Global.is_dungeonGateOpen
	level_data["road_bridge_open"] = Global.road_bridge_open
	level_data["max_health"] = Global.playerMaxHealth
	level_data["health"] = playerNode.currentHealth
	saveFile.store_line(JSON.stringify(level_data))
	saveFile.store_line(JSON.stringify(playerNode.saveData()))
	for node in saveNodes:
		if node == playerNode || node == levelNode:
			continue
		if node.scene_file_path.is_empty():
			print("сохраняемый узел '%s' не является экземпляром сцены, пропущен" % node.name)
			continue
		
		if !node.has_method("saveData"):
			print("'%s' не имеет функции saveData(), пропущен" % node.name)
			continue
		
		var nodeData = node.call("saveData")
		var jsonString = JSON.stringify(nodeData)
		saveFile.store_line(jsonString)

func load_game(save_path: String = "user://savegame.save"): # not safe
	if !FileAccess.file_exists(save_path):
		return 
	
	var saveNodes = get_tree().get_nodes_in_group("Persist")
	# delete current level node
	if saveNodes.size() != 0:
		saveNodes[0].free()
	
	var saveFile = FileAccess.open(save_path, FileAccess.READ)
	# load level and delete old nodes in it
	loadLevel(saveFile)
	# get new nodes from loaded level
	saveNodes = get_tree().get_nodes_in_group("Persist")
	# Older saves did not serialize authored encounter IDs. Match surviving
	# actors of the same kind to the nearest unused placed encounter.
	var legacy_encounters := {}
	for candidate in saveNodes:
		if "xp_id" in candidate && !candidate.xp_id.is_empty():
			legacy_encounters[candidate.xp_id] = [candidate.scene_file_path, candidate.position]
	for i in saveNodes:
		if i == saveNodes[0]:
			continue
		i.queue_free()
	
	while saveFile.get_position() + 1 < saveFile.get_length():
		var jsonString = saveFile.get_line()
		var json = JSON.new()
		var parseResult = json.parse(jsonString)
		if parseResult != OK:
			print("JSON Parse Error: ", json.get_error_message(), " in ", jsonString, " at line ", json.get_error_line())
			continue
		
		var nodeData = json.get_data()
		if !nodeData.has("xp_id"):
			var nearest := ""
			var nearest_distance := INF
			var saved_position := Vector2(nodeData["pos_x"], nodeData["pos_y"])
			for id in legacy_encounters:
				var entry: Array = legacy_encounters[id]
				if entry[0] == nodeData["filename"]:
					var distance := saved_position.distance_squared_to(entry[1])
					if distance < nearest_distance:
						nearest = id
						nearest_distance = distance
			if !nearest.is_empty():
				nodeData["xp_id"] = nearest
		legacy_encounters.erase(nodeData.get("xp_id", ""))
		var newObject = load(nodeData["filename"]).instantiate()
		get_node(nodeData["parent"]).add_child(newObject)
		# Include restored actors when a door packs the level for the return trip.
		newObject.owner = get_tree().current_scene
		newObject.position = Vector2(nodeData["pos_x"], nodeData["pos_y"])
		newObject.add_to_group("Persist")
		for i in nodeData.keys():
			if i == "currentHealth":
				Events.emit_signal("healthChanged", int(nodeData[i]))
			
			if i == "filename" || i == "parent" || i == "pos_x" || i == "pos_y":
				continue
			
			newObject.set(i, nodeData[i])

func loadLevel(saveFile):
	var jsonString = saveFile.get_line()
	var json = JSON.new()
	json.parse(jsonString)
	var nodeData = json.get_data()
	Global.gate_knight_defeated = nodeData.get("gate_knight_defeated", false)
	nodeData.erase("gate_knight_defeated")
	Global.forest_cleared = nodeData.get("forest_cleared", {})
	nodeData.erase("forest_cleared")
	Global.combat_progress.restore(nodeData.get("combat_progress", {}), Global.gate_knight_defeated, Global.forest_cleared)
	nodeData.erase("combat_progress")
	Global.is_axePicked = Global.gate_knight_defeated || nodeData.get("has_axe", Global.is_axePicked)
	Global.is_axeThrown = false
	Global.is_dungeonGateOpen = nodeData.get("dungeon_gate_open", nodeData.get("is_gateOpen", Global.is_dungeonGateOpen))
	Global.road_bridge_open = nodeData.get("road_bridge_open", nodeData.get("is_leverActivated", false))
	Global.playerMaxHealth = maxi(1, int(nodeData.get("max_health", 80 + Global.combat_progress.bonus_health())))
	Global.playerCurrentHealth = clampi(int(nodeData.get("health", Global.playerCurrentHealth)), 1, Global.playerMaxHealth)
	for key in ["has_axe", "dungeon_gate_open", "road_bridge_open", "max_health", "health"]:
		nodeData.erase(key)

	var newObject
	if nodeData["filename"] == "" && Global.savedLevels[0] != null:
		match nodeData["nodeName"]:
			"FirstLevel":
				newObject = Global.savedLevels[0].instantiate()
			"DungeonLevel":
				newObject = Global.savedLevels[1].instantiate()
			"CastleLevel":
				newObject = Global.savedLevels[2].instantiate()
	else:
		newObject = load(nodeData["filename"]).instantiate()
	
	get_node(nodeData["parent"]).add_child(newObject)
	# SceneTree needs the restored level as its current scene for the next transition.
	get_tree().current_scene = newObject
	newObject.position = Vector2(nodeData["pos_x"], nodeData["pos_y"])
	newObject.add_to_group("Persist")
	for i in nodeData.keys():
		if i == "filename" || i == "parent" || i == "pos_x" || i == "pos_y":
			continue
		
		newObject.set(i, nodeData[i])
