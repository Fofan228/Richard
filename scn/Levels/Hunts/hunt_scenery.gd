extends Node2D

func _draw():
	var stage = get_parent()
	var tower: bool = stage.tower
	draw_rect(Rect2(-300, -1000, 2920, 1440), Color("#302a42") if tower else Color("#526778"))
	for i in 4:
		var x := -240.0 + i * 710.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, -90), Vector2(x + 170, -670),
			Vector2(x + 280, -501), Vector2(x + 432, -720), Vector2(x + 675, 0)]),
			Color("#424052") if tower else Color("#697c86"))
	for x in range(880, 2300, 218):
		if tower:
			draw_rect(Rect2(x, -370, 102, 370), Color("#4b3b40"))
			draw_rect(Rect2(x - 9, -385, 120, 17), Color("#816065"))
			draw_rect(Rect2(x + 31, -264, 21, 98), Color("#291f2b"))
	for i in stage.TRAIL.size() - 1:
		var step: Vector2 = stage.TRAIL[i]
		var width: float = stage.TRAIL[i + 1].x - step.x
		draw_rect(Rect2(step, Vector2(width, 330)), Color("#403937") if tower else Color("#3d535e"))
		draw_rect(Rect2(step, Vector2(width, 9)), Color("#a18175") if tower else Color("#c1cdd1"))
		for k in range(0, int(width), 82):
			draw_line(step + Vector2(k, 32), step + Vector2(k + 28, 73), Color("#8f7e80" if tower else "#6c828a"), 2)
	if tower:
		for x in [1250, 1770]:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 57, 0), Vector2(x - 46, -80),
				Vector2(x - 20, -116), Vector2(x + 33, -99), Vector2(x + 55, 0)]), Color("#766769"))
			draw_line(Vector2(x - 46, -80), Vector2(x - 20, -116), Color("#d0bfa4"), 3)
			draw_line(Vector2(x - 54, -3), Vector2(x + 54, -3), Color("#c9d2a0"), 5)
	else:
		for x in [745, 875, 1000]:
			draw_line(Vector2(x, -8), Vector2(x + 26, -182), Color("#342d32"), 6)
			draw_colored_polygon(PackedVector2Array([Vector2(x + 26, -182), Vector2(x + 74, -156),
				Vector2(x + 16, -142)]), Color("#a26851"))
