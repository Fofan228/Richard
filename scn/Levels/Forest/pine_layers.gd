extends Node2D

# Paint at sprite resolution once. Every layer spans the entire camera travel,
# so individual trees don't repeat at the edges of a scrolling texture.
const PIXEL = 3
const ORIGINAL_CANOPY = preload("res://assets/backgrounds/bg3.png")
const HEIGHT = 336
const SPEEDS = [0.0, 0.13, 0.32, 0.58, 0.84]
const TREE_SHADES = [Color("888b79"), Color("626d5b"), Color("455440"), Color("303930")]
var layers: Array[Sprite2D] = []
var rng := RandomNumberGenerator.new()
var clock := 0.0

func _ready():
	rng.seed = 1511
	for i in SPEEDS.size():
		var w := ceili((1100 + get_parent().WIDTH * SPEEDS[i]) / PIXEL)
		var canvas := Image.create(w, HEIGHT, false, Image.FORMAT_RGBA8)
		if i == 0:
			_sky(canvas)
		else:
			_forest(canvas, i)
		var sprite := Sprite2D.new()
		sprite.show_behind_parent = true
		if i == 4:
			# Use the original first-level silhouettes as the nearest stratum.
			var source := ORIGINAL_CANOPY.get_image()
			var unit := source.get_size()
			source.resize(ceili(float(unit.x) / 3), ceili(float(unit.y) / 3), Image.INTERPOLATE_NEAREST)
			for offset in range(0, w, source.get_width()):
				canvas.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i(offset, -7))
		sprite.texture = ImageTexture.create_from_image(canvas)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.scale = Vector2(PIXEL, PIXEL)
		add_child(sprite)
		layers.append(sprite)

func _process(delta):
	var camera := get_viewport().get_camera_2d()
	if !camera:
		return
	var center := camera.get_screen_center_position()
	var travel := Vector2(center.x - 533, center.y + 135)
	for i in layers.size():
		layers[i].position = Vector2(-12, -720) + (travel * (1.0 - SPEEDS[i])).round()
	clock += delta
	queue_redraw()

func _sky(canvas: Image):
	var width := canvas.get_width()
	for y in HEIGHT:
		var tint := Color("414959").lerp(Color("a0aa92"), smoothstep(25, 137, y))
		tint = tint.lerp(Color("d9b786"), smoothstep(119, 191, y))
		canvas.fill_rect(Rect2i(0, y, width, 1), tint)
	for y in range(-48, 49):
		for x in range(-48, 49):
			var dist := Vector2(x, y).length()
			var pos := Vector2i(202 + x, 139 + y)
			var color := canvas.get_pixelv(pos).lerp(Color("ffdfaa"), 1.0 - smoothstep(12, 48, dist))
			canvas.set_pixelv(pos, Color("fff4cc") if dist < 19 else color)
	for i in 32:
		var x := rng.randi_range(0, width)
		var y := rng.randi_range(115, 160)
		canvas.fill_rect(Rect2i(x, y, rng.randi_range(7, 45), 1), Color("fed6ad"))
	for x in width:
		var y := int(177 + 12 * sin(x * 0.043) + sin(x * 0.12) * 4 + sin(x * 0.81))
		canvas.fill_rect(Rect2i(x, y, 1, HEIGHT - y), Color("8b927d"))

func _forest(canvas: Image, depth: int):
	var shade: Color = TREE_SHADES[depth - 1]
	var width := canvas.get_width()
	var x := -20
	while x < width + 60:
		var y := int(203 + depth * 16 + sin(x * 0.038) * 6)
		var h := rng.randi_range(40, 77) + (depth - 1) * 32
		if depth < 4:
			_pine(canvas, x, y, h, shade.lightened(rng.randf_range(0, 0.055)))
			x += rng.randi_range(7, 17) * depth
		else:
			_trunk(canvas, x, rng.randi_range(11, 23), shade)
			x += rng.randi_range(69, 134)
	if depth < 4:
		for y in range(168, HEIGHT):
			var fog := Color("a7ad96", smoothstep(168, 248, y) * 0.38)
			if y > 211 + 14 * depth:
				canvas.fill_rect(Rect2i(0, y, width, 1), shade.blend(fog))
			else:
				for column in width:
					canvas.set_pixel(column, y, canvas.get_pixel(column, y).blend(fog))
	else:
		# Soft diagonal bars of sunlight between the nearest trees.
		for origin in range(260, width + 200, 320):
			for y in range(75, 235):
				var beam := Color("ffe6a4", 0.11 * smoothstep(235, 138, y) * smoothstep(75, 130, y))
				var start := origin - int(0.54 * (y - 75))
				for offset in [0, 43, 54]:
					var span := 35 if offset == 0 else 5
					for column in range(start + offset, mini(width, start + offset + span)):
						canvas.set_pixel(column, y, canvas.get_pixel(column, y).blend(beam))

func _pine(canvas: Image, x: int, base: int, height: int, color: Color):
	var tip := base - height
	var trunk := maxi(1, height / 29)
	canvas.fill_rect(Rect2i(x - trunk / 2, tip, trunk, height), color)
	for i in 10:
		var top := tip + int(height * i * 0.068)
		var length := int(height * (0.095 + 0.012 * i))
		for y in length:
			var width := int((0.55 + i * 0.038) * y) + 1
			var left := x - width + rng.randi_range(0, 2)
			canvas.fill_rect(Rect2i(left, top + y, width * 2 + rng.randi_range(-1, 2), 1), color)
			if y == length - 1:
				for j in range(0, width * 2, 3):
					canvas.fill_rect(Rect2i(left + j, top + y, 2, rng.randi_range(1, 5)), color)

func _trunk(canvas: Image, x: int, w: int, color: Color):
	canvas.fill_rect(Rect2i(x, 0, w, HEIGHT), color)
	canvas.fill_rect(Rect2i(x, 0, 2, HEIGHT), Color("555e44"))
	for i in 65:
		var tint := color.lightened(0.06) if i % 3 == 0 else color.darkened(0.22)
		canvas.fill_rect(Rect2i(x + rng.randi_range(1, w - 2), rng.randi_range(0, 245),
			rng.randi_range(1, 3), rng.randi_range(4, 33)), tint)
	for side in [-1, 1]:
		for i in 6:
			var y := rng.randi_range(40, 173)
			var length := rng.randi_range(9, 42) if y < 130 else rng.randi_range(6, 14)
			for j in length:
				var px := int(x + w * 0.5 + side * (w * 0.45 + j))
				var py := y - int(sqrt(j) * 2.5)
				var tuft := rng.randi_range(3, 13) if y < 130 else 0
				canvas.fill_rect(Rect2i(px, py, 1, int(5.0 * (length - j) / length) + 1 + tuft), color)

func _draw():
	var camera := get_viewport().get_camera_2d()
	if !camera:
		return
	var center := camera.get_screen_center_position()
	for i in 38:
		var x := fposmod(i * 193.0 + clock * 9.0 - center.x, 1160.0) - 580.0
		var y := -28.0 - (i * 43 % 330) + sin(clock * 1.6 + i) * 12.0
		var p := Vector2(center.x + x, y).round()
		var glow := 0.45 + 0.4 * sin(clock * 2 + i * 5)
		draw_rect(Rect2(p, Vector2(3, 3)), Color("ffe999", glow))
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(9, 9)), Color("e5c986", glow * 0.08))
