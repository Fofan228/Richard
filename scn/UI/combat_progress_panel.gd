extends CanvasLayer

const NAMES := {"strength": "Сила", "agility": "Ловкость", "vitality": "Живучесть"}
const FONT = preload("res://fonts/belwebdbtrusbyme_bold.otf")
var panel := PanelContainer.new()
var xp_label := Label.new()
var points_label := Label.new()
var skill_label := Label.new()
var learn_button := Button.new()
var buttons := {}
var double_strike_button: Button
var heavy_strike_button: Button
var backstep_button: Button

func _ready():
	layer = 12
	add_child(panel)
	panel.position = Vector2(26, 72)
	panel.custom_minimum_size = Vector2(360, 0)
	panel.hide()
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 19
	panel.theme = theme
	var margin := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Ричард · боевые навыки"
	box.add_child(title)
	box.add_child(xp_label)
	box.add_child(points_label)
	Global.combat_progress.changed.connect(refresh)
	for key in NAMES:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_spend.bind(key))
		box.add_child(button)
		buttons[key] = button
	box.add_child(HSeparator.new())
	box.add_child(skill_label)
	learn_button.focus_mode = Control.FOCUS_NONE
	learn_button.text = "Изучить за 1 очко навыка"
	learn_button.pressed.connect(_learn)
	box.add_child(learn_button)
	double_strike_button = _add_perk_button(box, _learn_double_strike)
	heavy_strike_button = _add_perk_button(box, _learn_heavy_strike)
	backstep_button = _add_perk_button(box, _learn_backstep)
	var close := Button.new()
	close.focus_mode = Control.FOCUS_NONE
	close.text = "Закрыть (K)"
	close.pressed.connect(panel.hide)
	box.add_child(close)

func is_open() -> bool:
	return panel.visible

func _add_perk_button(box: VBoxContainer, callback: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	box.add_child(button)
	return button

func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("combat_skills") && !event.is_echo():
		panel.visible = !panel.visible
		if panel.visible:
			refresh()
		get_viewport().set_input_as_handled()

func _spend(key: String):
	Global.combat_progress.spend_attribute(key)
	refresh()

func _learn():
	if Global.combat_progress.learn(_has_scroll()):
		Global.sendNotification.emit("Изучен «Круговой удар»  •  Q")
	refresh()

func _learn_double_strike():
	if Global.combat_progress.learn_double_strike():
		Global.sendNotification.emit("Изучен «Двойной удар»  •  Повтор атаки")

func _learn_heavy_strike():
	if Global.combat_progress.learn_heavy_strike():
		Global.sendNotification.emit("Изучен «Тяжёлый удар»  •  Удерживай R")

func _learn_backstep():
	if Global.combat_progress.learn_backstep():
		Global.sendNotification.emit("Изучен «Отскок»  •  F")

func _has_scroll() -> bool:
	return Global.forest_cleared.has(Global.combat_progress.SCROLL_KEY)

func refresh():
	var progress = Global.combat_progress
	var start: int = progress.threshold(progress.level)
	xp_label.text = "Уровень %d · Опыт %d/%d · Навыки: %d" % [progress.level, progress.xp - start, progress.threshold(progress.level + 1) - start, progress.skill_points()]
	points_label.text = "Очки характеристик: %d" % progress.points_left
	for key in NAMES:
		buttons[key].text = "%s: %d   +" % [NAMES[key], progress.attributes[key]]
		buttons[key].disabled = progress.points_left == 0
	if progress.circular_strike_learned:
		skill_label.text = "Круговой удар изучен (Q)"
	elif !_has_scroll():
		skill_label.text = "Круговой удар: найди свиток"
	else:
		skill_label.text = "Круговой удар: Сила ≥ 2, Ловкость ≥ 2\nСвободных очков навыка: %d" % progress.skill_points()
	learn_button.disabled = !progress.can_learn(_has_scroll())

	double_strike_button.text = "Двойной удар: повтор атаки" if progress.double_strike_learned else "Двойной удар · Ловкость 2 · 1 очко"
	double_strike_button.disabled = !progress.can_learn_double_strike()

	heavy_strike_button.text = "Тяжёлый удар: удерживай R" if progress.heavy_strike_learned else "Тяжёлый удар · Сила 2 · 1 очко"
	heavy_strike_button.disabled = !progress.can_learn_heavy_strike()

	backstep_button.text = "Отскок: F" if progress.backstep_learned else "Отскок · Ловкость 2 · 1 очко"
	backstep_button.disabled = !progress.can_learn_backstep()
