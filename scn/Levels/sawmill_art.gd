extends Node2D

func _draw():
	draw_rect(Rect2(-200, -900, 1820, 1440), Color("#172327"))
	draw_rect(Rect2(0, -400, 1420, 440), Color("#263034"))
	for x in range(38, 1420, 42):
		draw_line(Vector2(x, -420), Vector2(x, 0), Color("#303a39"), 2)
	for x in [30, 465, 970, 1370]:
		draw_rect(Rect2(x, -445, 27, 445), Color("#563c30"))
		draw_rect(Rect2(x, -445, 5, 445), Color("#77563d"))
	draw_rect(Rect2(0, -452, 1420, 44), Color("#594133"))
	draw_rect(Rect2(0, -452, 1420, 6), Color("#8b6445"))
	for x in [318, 1136]:
		draw_rect(Rect2(x, -324, 122, 128), Color("#121f23"))
		draw_rect(Rect2(x + 9, -315, 104, 110), Color("#52615b"))
		draw_line(Vector2(x + 61, -315), Vector2(x + 61, -205), Color("#121f23"), 7)
		draw_line(Vector2(x + 9, -260), Vector2(x + 113, -260), Color("#121f23"), 7)
	draw_rect(Rect2(73, -166, 112, 166), Color("#121e20"))
	draw_rect(Rect2(65, -177, 128, 12), Color("#78563d"))
	draw_rect(Rect2(0, 0, 1420, 150), Color("#2d211f"))
	draw_rect(Rect2(0, 0, 1420, 7), Color("#876449"))
	# The marked deck matches the solid AxeWood collider.
	draw_rect(Rect2(680, -216, 328, 216), Color("#5b3e31"))
	for y in range(-216, 0, 26):
		draw_line(Vector2(681, y), Vector2(1007, y), Color("#856144"), 3)
	draw_rect(Rect2(680, -216, 13, 216), Color("#ad8152"))
	for y in [-177, -156, -135]:
		draw_line(Vector2(680, y + 6), Vector2(695, y - 2), Color("#f1c47b"), 3)
	draw_polyline(PackedVector2Array([Vector2(697, -373), Vector2(823, -359), Vector2(990, -376)]), Color("#848981"), 2)
	for x in [728, 915]:
		draw_line(Vector2(x, -366), Vector2(x + 23, -308), Color("#848981"), 1)

	_draw_grate(Vector2(948, -216))

func _draw_grate(origin: Vector2):
	var opening := Rect2(origin + Vector2(-35, -120), Vector2(70, 120))
	draw_rect(opening, Color("#181c1d"))
	draw_rect(opening.grow(3), Color("#ac8e68"), false, 4)
	if !Global.forest_cleared.has(Global.SAWMILL_SHORTCUT):
		for x in range(-24, 25, 12):
			draw_line(origin + Vector2(x, -118), origin + Vector2(x, 0), Color("#727571"), 4)
