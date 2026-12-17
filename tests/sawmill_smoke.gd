extends Node

func _ready():
	var driver := Node.new()
	driver.set_script(preload("res://tests/sawmill_smoke_driver.gd"))
	get_tree().root.add_child.call_deferred(driver)
