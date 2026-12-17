extends Node2D
## Low-resolution mountain layers. Each strip spans the whole camera range
## instead of wrapping a full-size texture at camera edges.

const PIXEL := 3
const W := 1120
const H := 415
const SCROLL := [0.11, 0.30, 0.57]
const PASS_SKY := [Color("#4b5360"), Color("#a29783"), Color("#ddbb88")]
const TOWER_SKY := [Color("#302d39"), Color("#776477"), Color("#bd8872")]
const PASS_RIDGES := [Color("#777d7f"), Color("#5e676a"), Color("#494e51")]
const TOWER_RIDGES := [Color("#655b69"), Color("#504754"), Color("#423943")]

var tower := false
var strips: Array[Sprite2D] = []

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sky := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var ramp := TOWER_SKY if tower else PASS_SKY
	for y in H:
		var step := floorf(float(y) / 5.0) * 5.0
		var shade: Color = ramp[0].lerp(ramp[1], smoothstep(25.0, 266.0, step))
		shade = shade.lerp(ramp[2], smoothstep(206.0, 345.0, step))
		sky.fill_rect(Rect2i(0, y, W, 1), shade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 216 if tower else 397
	for i in 47:
		var x := rng.randi_range(0, W - 82)
		var y := rng.randi_range(184, 294)
		var width := rng.randi_range(18, 82)
		for j in 3:
			var start := x + j * 5
			sky.fill_rect(Rect2i(start, y + j * 2, width - j * 7, 2), ramp[2].lerp(ramp[1], 0.55 + j * 0.12))
	_make_strip(sky)
	var tones := TOWER_RIDGES if tower else PASS_RIDGES
	for depth in 3:
		var image := Image.create(W, H, false, Image.FORMAT_RGBA8)
		var shade: Color = tones[depth]
		for x in W:
			var ridge := roundi(290 - depth * 12 + sin(x * (0.021 - depth * 0.003) + depth) * (34 + depth * 7)
				+ sin(x * 0.061 + depth * 1.7) * (18 + depth * 3) + sin(x * 0.102 + depth) * 8)
			image.fill_rect(Rect2i(x, ridge, 1, H - ridge), shade)
			# Sparse stone strata texture; avoid a solid gradient on the silhouette.
			for j in 3:
				var pos_y := ridge + 8 + j * 8 + int(sin(x * 0.075 + j) * 3)
				if (x + 29 * j) % 38 < 23:
					image.set_pixel(x, pos_y, shade.lightened(0.08 - j * 0.018))
		_make_strip(image)

func _make_strip(image: Image):
	var strip := Sprite2D.new()
	strip.texture = ImageTexture.create_from_image(image)
	strip.centered = false
	strip.scale = Vector2(PIXEL, PIXEL)
	add_child(strip)
	strips.append(strip)

func _process(_delta):
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else Vector2(533, -128)
	var travel := Vector2(center.x - 533, center.y + 128)
	strips[0].position = Vector2(-24, -880) + travel.round()
	for i in 3:
		strips[i + 1].position = Vector2(-24, -880) + (travel * Vector2(1.0 - SCROLL[i], 0.80)).round()
