extends Node2D

const ART = preload("res://scn/Levels/original_stage_art.gd")
const CASTLE = preload("res://assets/backgrounds/main_lev_build.png")
const PROPS = preload("res://assets/backgrounds/TX Village Props Edited.png")

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw():
	# Evening sky and distant watchtowers, behind the inner curtain wall.
	for i in 48:
		var sky := Color("453946").lerp(Color("d4a47b"), i / 47.0)
		draw_rect(Rect2(-16, -546 + i * 10, 1100, 10), sky)
	for y in range(-48, 49, 4):
		var half := floorf(sqrt(48 * 48 - y * y) / 4) * 4
		draw_rect(Rect2(430 - half, -317 + y, half * 2, 4), Color("f4d293"))
	for bank in [Vector2(340, -290), Vector2(745, -358), Vector2(668, -280)]:
		for i in 4:
			draw_rect(Rect2(bank + Vector2(13 * i, -4 * i), Vector2(146 - 34 * i, 4)), Color("e99870", 0.48))
	for x in [282, 578, 870]:
		var top: int = -316 if x == 578 else -266
		draw_rect(Rect2(x, top, 72, 240), Color("6b4142"))
		for i in 4:
			draw_rect(Rect2(x + i * 20, top - 14, 12, 14), Color("6b4142"))
		for i in 3:
			draw_rect(Rect2(x + 13 + 19 * i, top + 18, 6, 18), Color("462d36"))
		draw_rect(Rect2(x, top + 43, 72, 5), Color("57353b"))
		draw_rect(Rect2(x + 56, top, 16, 156), Color("57353b"))
	for i in 45:
		var height := 130 + (i * 43) % 70
		var x := i * 25
		for row in 12:
			draw_rect(Rect2(x - row * 3, -height - 46 + row * 9, 6 * row + 4, 12), Color("422c31"))
	for i in 12:
		_bricks(Rect2(i * 96, -114, 96, 114))
		_bricks(Rect2(i * 96, -150, 54, 36))
	_bricks(Rect2(0, -370, 242, 370))
	_bricks(Rect2(940, -422, 140, 422))
	for x in [0, 80, 160, 940, 1020]:
		_bricks(Rect2(x, -408 if x < 900 else -460, 52, 40))
	for x in [0, 1032]:
		for y in range(-540, 0, 90):
			_bricks(Rect2(x, y, 36, 90))
	_prop(Rect2(740, 418, 60, 122), Rect2(952, -410, 68, 150))
	_prop(Rect2(624, 416, 115, 176), Rect2(48, -372, 112, 176))
	_prop(Rect2(740, 418, 60, 122), Rect2(142, -368, 60, 122))
	_prop(Rect2(14, 8, 82, 88), Rect2(440, -110, 102, 110))
	_prop(Rect2(340, 32, 58, 64), Rect2(524, -78, 70, 78))
	# A braced timber face under the ledge. The three fresh cuts mark the target.
	draw_rect(Rect2(700, -216, 332, 216), Color("322024"))
	for i in 3:
		_prop(Rect2(560, 704, 64, 80), Rect2(704 + 108 * i, -205, 108, 205))
	_prop(Rect2(0, 928, 256, 96), Rect2(700, -216, 332, 125))
	_prop(Rect2(392, 128, 16, 170), Rect2(700, -201, 48, 201))
	_prop(Rect2(747, 0, 53, 96), Rect2(918, -341, 69, 125))
	for i in 3:
		var cut := Vector2(700, -105 + i * 16)
		draw_line(cut, cut + Vector2(30, -10), Color("3c2119"), 8)
		draw_line(cut, cut + Vector2(27, -8), Color("ffce7e"), 4)
	for x in range(0, 1080, 128):
		_bricks(Rect2(x, 0, 128, 84))
		ART.tile(self, ART.CASTLE, ART.COPING, Rect2(x, 0, 128, 26), 2.0, Color(1.35, 1.20, 1.14))

func _bricks(rect: Rect2):
	# Crop partial courses instead of stretching the bricks to fit each wall.
	var stone := Color(1.45, 1.26, 1.20)
	for y in range(0, int(rect.size.y), 224):
		var size := Vector2(rect.size.x, minf(224, rect.size.y - y))
		draw_texture_rect_region(CASTLE, Rect2(rect.position + Vector2(0, y), size),
			Rect2(Vector2(896, 272), size / 2), stone)

func _prop(source: Rect2, dest: Rect2):
	draw_texture_rect_region(PROPS, dest, source)
