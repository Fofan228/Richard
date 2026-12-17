extends Control

const FONT = preload("res://fonts/belwebdbtrusbyme_bold.otf")

func _ready():
	var background := ColorRect.new()
	background.color = Color("#181c2a")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	center.add_child(box)
	var title := Label.new()
	title.text = "Пограничье свободно"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 44)
	box.add_child(title)
	var story := Label.new()
	story.text = "Матка, грифон и виверна повержены.\nДорога через пограничье снова открыта."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_override("font", FONT)
	story.add_theme_font_size_override("font_size", 24)
	box.add_child(story)
	var button := Button.new()
	button.text = "Вернуться во двор"
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(_return_to_yard.bind(button))
	box.add_child(button)
	button.grab_focus()

func _return_to_yard(button: Button):
	button.disabled = true
	Global.playerCurrentPosition = Vector2(12686, -61)
	Global.playerDirection = -1
	Global.playerTransitionHP = Global.playerCurrentHealth
	SceneTransition.change_scene_to_packed(Global.savedLevels[2])
