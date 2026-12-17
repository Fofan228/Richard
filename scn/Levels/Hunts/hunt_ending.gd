extends Control

const BACKDROP = preload("res://assets/backgrounds/mainmenu.jpg")
const BUTTON_THEME = preload("res://themes/btn_theme.tres")
const FONT = preload("res://fonts/belwebdbtrusbyme_bold.otf")

func _ready():
	var background := TextureRect.new()
	background.texture = BACKDROP
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil := ColorRect.new()
	veil.color = Color("#17151f", 0.64)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#201b24", 0.95)
	frame.border_color = Color("#94765c")
	frame.set_border_width_all(3)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, 27.0)
	panel.add_theme_stylebox_override("panel", frame)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Пограничье свободно"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color("#f0d7a8"))
	box.add_child(title)
	var story := Label.new()
	story.text = "Матка, грифон и виверна повержены.\nДорога через пограничье снова открыта."
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story.add_theme_font_override("font", FONT)
	story.add_theme_font_size_override("font_size", 24)
	box.add_child(story)
	var button := Button.new()
	button.text = "Вернуться во двор"
	button.theme = BUTTON_THEME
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
