extends StaticBody2D

const GROUND = preload("res://assets/backgrounds/TX Tileset Ground.png")
const RUINS = preload("res://assets/backgrounds/Tiles.png")
const PROPS = preload("res://assets/backgrounds/TX Village Props Edited.png")
const GATE = preload("res://assets/objects/castleGateInsideOpen.png")
const FONT = preload("res://fonts/belwebdbtrusbyme_bold.otf")
const MOSS = Color(0.79, 0.87, 0.75)
const WOOD = Color(0.89, 0.82, 0.72)
var rng := RandomNumberGenerator.new()

func _draw():
	rng.seed = 1325
	var trail = get_parent().TRAIL
	# Dark undergrowth sits in front of the parallax layers.
	for i in trail.size() - 1:
		var start: Vector2 = trail[i]
		var end: int = trail[i + 1].x
		for x in range(int(start.x), end, 82):
			var h := rng.randi_range(46, 118)
			var left := clampi(x - 64, int(start.x), end - 206)
			_prop(Rect2(714, 568, 160, 72), Rect2(left, start.y - h, 206, h + 8), Color("486677"))
	for i in trail.size() - 1:
		var start: Vector2 = trail[i]
		var end: int = trail[i + 1].x
		draw_rect(Rect2(start.x, start.y + 10, end - start.x, 380), Color("17181e"))
		for x in range(int(start.x), end, 96):
			var w := mini(96, end - x)
			draw_texture_rect_region(GROUND, Rect2(x, start.y, w, 192),
				Rect2(400, 96, w / 3.0, 64), MOSS)
			draw_texture_rect_region(GROUND, Rect2(x, start.y + 192, w, 180),
				Rect2(16, 16, w / 3.0, 60), MOSS)
		for x in range(int(start.x), end, 17):
			if x < 2304 || x > 3056:
				_grass(x, int(start.y))
	_gate()
	_bridge()
	_sign(516, 0, "Чёрный бор")
	_sign(3160, 0, "Лесопилка")
	for x in [1420, 3304, 4072]:
		_cocoon(Vector2(x, -245))
	for x in [1980, 4360, 4985]:
		var y := -96 if x < 2100 else 0
		_prop(Rect2(101, 510, 184, 99), Rect2(x, y - 97, 182, 100), WOOD)
	_end_of_trail()

func _grass(x: int, y: int):
	var color := Color("70964b") if rng.randi() % 3 else Color("b1b860")
	for i in 4:
		var base := Vector2(x + rng.randi_range(0, 12), y + 6)
		var lean := Vector2(rng.randi_range(-6, 6), -rng.randi_range(6, 18))
		draw_line(base, base + lean, color, 3)
	if rng.randi() % 16 == 0:
		for i in 2:
			var p := Vector2(x + i * 10, y)
			var h := 11 + i * 5
			draw_rect(Rect2(p - Vector2(2, h), Vector2(4, h)), Color("e6c399"))
			draw_rect(Rect2(p - Vector2(7, h + 4), Vector2(14, 6)), Color("b23e2e"))
			draw_rect(Rect2(p - Vector2(4, h + 7), Vector2(8, 4)), Color("ea7942"))
	if rng.randi() % 6 == 0:
		_prop(Rect2(320, 225, 28, 33), Rect2(x, y - 34, 30, 36), MOSS)

func _gate():
	for y in range(-336, 0, 48):
		draw_texture_rect_region(RUINS, Rect2(-20, y, 252, 50), Rect2(37, 26, 78, 20), Color("bbc3b6"))
	draw_texture_rect_region(RUINS, Rect2(-20, -371, 274, 70), Rect2(131, 16, 89, 23), MOSS)
	draw_texture_rect(GATE, Rect2(29, -207, 204, 207), false)
	_prop(Rect2(740, 418, 60, 122), Rect2(179, -342, 54, 110))
	_prop(Rect2(705, 568, 190, 72), Rect2(196, -59, 162, 62), MOSS)

func _sign(x: int, y: int, caption: String):
	_prop(Rect2(392, 128, 16, 170), Rect2(x - 9, y - 156, 18, 156))
	var board := PackedVector2Array([Vector2(x - 91, y - 146), Vector2(x + 70, y - 146),
		Vector2(x + 95, y - 124), Vector2(x + 70, y - 102), Vector2(x - 91, y - 102)])
	draw_colored_polygon(board, Color("372b26"))
	draw_line(board[0], board[1], Color("af8053"), 4)
	draw_line(board[3], board[4], Color("1d1b20"), 5)
	draw_string(FONT, Vector2(x - 87, y - 116), caption, HORIZONTAL_ALIGNMENT_CENTER, 156, 20, Color("ffe6aa"))

func _bridge():
	# Match the walkable surface of the deck to the adjoining banks.
	draw_rect(Rect2(2320, 0, 736, 165), Color("3d5554"))
	for i in 80:
		draw_rect(Rect2(rng.randi_range(2320, 2980), rng.randi_range(34, 162),
			rng.randi_range(6, 76), 3), Color("788c83", 0.55))
	for x in range(2320, 3056, 184):
		_prop(Rect2(864, 112, 128, 80), Rect2(x, -102, 184, 115), WOOD)
		_prop(Rect2(0, 928, 256, 96), Rect2(x, 0, 184, 114), WOOD)

func _cocoon(p: Vector2):
	var silk := Color("b9ccc3", 0.78)
	draw_line(p, p + Vector2.UP * 380, silk, 2)
	for i in range(-10, 11):
		var r := int(sqrt(100 - i * i) * 1.8)
		draw_rect(Rect2(p.x - r, p.y + i * 4, r * 2, 4), Color("798888"))
	for i in range(-7, 8, 2):
		draw_line(p + Vector2(-14, i * 4 - 6), p + Vector2(14, i * 4 + 8), silk, 3)
		draw_line(p + Vector2(14, i * 4 - 6), p + Vector2(-14, i * 4 + 8), silk, 2)

func _end_of_trail():
	# The mill road is still blocked at the edge of this section.
	for i in 5:
		_prop(Rect2(392, 128, 16, 170), Rect2(5536 + i * 32, -392, 34, 392), WOOD)
	_prop(Rect2(14, 8, 82, 88), Rect2(5502, -96, 92, 96), WOOD)
	var hub := Vector2(5510, -180)
	var silk := Color("d2e6df", 0.56)
	for i in 12:
		var dir := Vector2.RIGHT.rotated(i * TAU / 12)
		var next := dir.rotated(TAU / 12)
		draw_line(hub, hub + dir * 223, silk, 2)
		for ring in range(30, 181, 30):
			var sag := hub + (dir + next) * ring * 0.44 + Vector2.DOWN * 5
			draw_line(hub + dir * ring, sag, silk, 2)
			draw_line(sag, hub + next * ring, silk, 2)

func _prop(src: Rect2, dest: Rect2, tint := Color.WHITE):
	draw_texture_rect_region(PROPS, dest, src, tint)
