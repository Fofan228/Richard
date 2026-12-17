extends Node2D

const ART = preload("res://scn/Levels/original_stage_art.gd")
const FOREST = preload("res://assets/backgrounds/bg2.png")
const WIDTH := 1940.0
const WOOD_DARK := Color(0.78, 0.71, 0.65)
const WARM := Color(1.09, 0.91, 0.76)

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 3:
		ART.add_torch(self, Vector2([157, 1112, 1820][i], -238), i + 1, 0.72)

func _draw():
	draw_rect(Rect2(-200, -900, 2340, 1440), Color("#1c2225"))
	_wall()
	_floor()
	_deck()
	_draw_grate(Vector2(948, -216))
	_web(Vector2(823, -359), 133.0)
	for x in [1250, 1510, 1780]:
		_web(Vector2(x, -350), 112.0)

func _wall():
	var backdrop := Rect2(0, -452, WIDTH, 454)
	draw_rect(backdrop, Color("#282b29"))
	for x in range(0, int(WIDTH), 68):
		var tone := Color("#343332").lerp(Color("#272c2a"), (x % 190) / 190.0)
		draw_rect(Rect2(x, -434, 64, 434), tone)
		for y in range(-402 + (x % 61), 0, 90):
			draw_rect(Rect2(x + 10, y, 4, 34), Color("#51433a", 0.44))
	for x in [318, 1136, 1660]:
		var window := Rect2(x, -326, 132, 133)
		draw_rect(window, Color("#857667"))
		draw_texture_rect_region(FOREST, window.grow(-6), Rect2(x * 0.19, 420, 290, 350), Color(1.55, 1.38, 1.30))
		draw_rect(window.grow(-6), Color("#bdb28d", 0.19))
		ART.tile(self, ART.PROPS, Rect2(659, 656, 32, 13),
			Rect2(x - 9, -196, 150, 18), 1.5, WOOD_DARK)
		draw_rect(Rect2(x + 59, -319, 11, 120), Color("#35302c"))
		draw_rect(Rect2(x + 6, -264, 120, 10), Color("#35302c"))
	for x in [30, 465, 970, 1370, 1870]:
		_prop(ART.POST, Rect2(x, -431, 55, 431), WOOD_DARK)
	ART.tile(self, ART.CASTLE, ART.TIMBER, Rect2(0, -452, WIDTH, 32), 2.0, WARM)
	for x in [214, 1060, 1795]:
		_prop(ART.LANTERN, Rect2(x, -366, 53, 56), WARM)
	draw_rect(Rect2(73, -166, 112, 166), Color("#222321"))
	_prop(ART.CRATE, Rect2(242, -58, 61, 58), WOOD_DARK)
	_prop(ART.LOG_PILE, Rect2(430, -68, 153, 69), WOOD_DARK)
	_prop(ART.WHEEL, Rect2(1060, -81, 64, 79), WOOD_DARK)
	_prop(ART.LOG_PILE, Rect2(1660, -57, 134, 57), WOOD_DARK)

func _floor():
	var base := Rect2(0, 0, WIDTH, 150)
	draw_rect(base, Color("#302322"))
	ART.tile(self, ART.CASTLE, ART.MASONRY, base, 2.0, Color(1.16, 0.92, 0.78))
	ART.tile(self, ART.CASTLE, ART.TIMBER, Rect2(0, 0, WIDTH, 26), 2.0, WARM)

func _deck():
	# Paint the exact AxeWood boundary; retain the three axe marks at the
	# original target, without making decorative timber look interactive.
	draw_rect(Rect2(680, -216, 328, 216), Color("#46352d"))
	for x in range(684, 1004, 23):
		draw_rect(Rect2(x, -207, 3, 206), Color("#221e1e", 0.60))
		draw_rect(Rect2(x + 5, -207 + (x % 19), 2, 194), Color("#9b7049", 0.51))
	_prop(ART.FLOOR_BRACE, Rect2(680, -216, 328, 117), Color(1.08, 0.91, 0.77))
	_prop(ART.POST, Rect2(680, -204, 42, 206), WARM)
	ART.tile(self, ART.CASTLE, ART.TIMBER, Rect2(680, -216, 328, 15), 1.5, WARM)
	for i in 3:
		var cut := Vector2(682, -177 + i * 18)
		draw_line(cut, cut + Vector2(24, -10), Color("#35231c"), 8)
		draw_line(cut, cut + Vector2(22, -9), Color("#dfaf71"), 3)

func _draw_grate(origin: Vector2):
	var opening := Rect2(origin + Vector2(-35, -120), Vector2(70, 120))
	draw_rect(opening, Color("#262423"))
	draw_rect(opening.grow(3), Color("#a18166"), false, 4)
	if !Global.forest_cleared.has(Global.SAWMILL_SHORTCUT):
		for x in range(-24, 25, 12):
			draw_line(origin + Vector2(x, -118), origin + Vector2(x, 0), Color("#88867b"), 3)

func _web(hub: Vector2, width: float):
	var silk := Color("#b8af98", 0.52)
	var roof := hub.y - 94
	for dx in [-width, -width * 0.48, 0.0, width * 0.51, width]:
		var anchor := Vector2(hub.x + dx, roof + absf(dx) * 0.10)
		draw_line(hub, anchor, silk, 2)
		for ratio in [0.32, 0.57, 0.78]:
			var left := hub.lerp(anchor, ratio)
			draw_line(left, left + Vector2(24, 4), silk, 1)
	draw_line(hub, hub + Vector2(25, 91), Color("#c1bba4", 0.50), 2)

func _prop(source: Rect2, destination: Rect2, tint := Color.WHITE):
	draw_texture_rect_region(ART.PROPS, destination, source, tint)
