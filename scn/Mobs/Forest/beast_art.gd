extends Node2D

@onready var beast = get_parent()

func pixels(rows: Array, palette: Dictionary) -> ImageTexture:
	var width := 0
	for line in rows:
		width = maxi(width, line.length())
	var canvas := Image.create(width, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if line[x] != ".":
				canvas.set_pixel(x, y, palette[line[x]])
	return ImageTexture.create_from_image(canvas)

func _process(_delta):
	if beast.phase == beast.Phase.HURT && beast.elapsed < 0.11:
		modulate = Color(2.4, 1.1, 1.0)
	else:
		modulate = Color.WHITE
