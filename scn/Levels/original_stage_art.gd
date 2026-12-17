extends RefCounted
## Atlas regions shared by the new locations; preserve the repository's pixel grid.

const CASTLE = preload("res://assets/backgrounds/main_lev_build.png")
const PROPS = preload("res://assets/backgrounds/TX Village Props Edited.png")
const GROUND = preload("res://assets/backgrounds/TX Tileset Ground.png")
const TORCH = preload("res://scn/Items/torch.tscn")
const RUINS = preload("res://assets/backgrounds/Tiles.png")

const MASONRY := Rect2(902, 40, 54, 51)
const COPING := Rect2(761, 161, 52, 13)
const ARCH := Rect2(675, 196, 61, 120)
const TIMBER := Rect2(1239, 81, 50, 11)
const BROKEN_STONE := Rect2(57, 29, 59, 18)
const EARTH_EDGE := Rect2(352, 96, 32, 32)
const EARTH_BODY := Rect2(16, 16, 50, 37)
const FIELDSTONE := Rect2(448, 552, 97, 60)
const POST := Rect2(382, 126, 32, 191)
const CRATE := Rect2(126, 0, 100, 96)
const LOG_PILE := Rect2(99, 514, 183, 97)
const WHEEL := Rect2(625, 331, 56, 70)
const SHRUB := Rect2(416, 626, 177, 64)
const BANNER := Rect2(736, 415, 66, 122)
const LANTERN := Rect2(447, 126, 34, 36)
const FLOOR_BRACE := Rect2(5, 930, 245, 94)

static func tile(item: CanvasItem, atlas: Texture2D, region: Rect2, area: Rect2, pixel_scale: float, color := Color.WHITE):
	var step := Vector2i(region.size * pixel_scale)
	for y in range(0, ceili(area.size.y), step.y):
		for x in range(0, ceili(area.size.x), step.x):
			var size := Vector2(minf(step.x, area.size.x - x), minf(step.y, area.size.y - y))
			item.draw_texture_rect_region(atlas, Rect2(area.position + Vector2(x, y), size),
				Rect2(region.position, size / pixel_scale), color)

static func add_torch(parent: Node2D, pos: Vector2, variation: int, sprite_scale := 1.0):
	var torch := TORCH.instantiate() as Node2D
	torch.position = pos
	torch.scale = Vector2.ONE * sprite_scale
	# Keep the original drawn flame, but don't brighten collision telegraphs or
	# change how these encounters are lit.
	torch.get_node("TextureLight").enabled = false
	torch.get_node("Shadow").enabled = false
	var sprite := torch.get_node("AnimatedSprite2D") as AnimatedSprite2D
	sprite.set_frame_and_progress(variation % 4, 0.18 * float(variation % 4))
	parent.add_child(torch)
