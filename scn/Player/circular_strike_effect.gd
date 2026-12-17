extends Node2D

var elapsed := 0.0

func _process(delta: float):
	elapsed += delta
	if elapsed >= 0.32:
		queue_free()
	else:
		queue_redraw()

func _draw():
	var t := minf(elapsed / 0.32, 1.0)
	var tint := Color(1.0, 0.83, 0.52, (1.0 - t) * 0.85)
	var radius := lerpf(47.0, 130.0, t)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, tint, 9.0 * (1.0 - t) + 1.0, true)
	draw_arc(Vector2.ZERO, radius - 10.0, PI * 0.1, PI * 0.9, 20, tint, 2.0, true)
