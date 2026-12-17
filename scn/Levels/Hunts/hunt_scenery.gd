extends Node2D

const ART = preload("res://scn/Levels/original_stage_art.gd")
const HORIZON = preload("res://scn/Levels/Hunts/hunt_horizon.gd")

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var horizon := HORIZON.new()
	horizon.tower = get_parent().tower
	horizon.show_behind_parent = true
	add_child(horizon)
	if horizon.tower:
		var positions := [Vector2(45, -226), Vector2(933, -242), Vector2(1639, -248), Vector2(1980, -235)]
		for i in positions.size():
			ART.add_torch(self, positions[i], i, 0.78)

func _draw():
	var stage = get_parent()
	var tower: bool = stage.tower
	if tower:
		_watchtower()
	else:
		_pass()
	for i in stage.trail.size() - 1:
		var step: Vector2 = stage.trail[i]
		var width: float = stage.trail[i + 1].x - step.x
		_terrain(Rect2(step, Vector2(width, 330)), tower)
	# These two sprites match the actual fire cover positions; distant rocks stay
	# away from the arena so they cannot be mistaken for cover.
	if tower:
		for x in [1250, 1770]:
			_prop(ART.FIELDSTONE, Rect2(x - 58, -110, 116, 112), Color(1.10, 0.97, 0.95))

func _terrain(segment: Rect2, tower: bool):
	draw_rect(segment, Color("#29252b") if tower else Color("#31302f"))
	if tower:
		ART.tile(self, ART.CASTLE, ART.MASONRY, segment, 2.0, Color(1.30, 1.12, 1.08))
		ART.tile(self, ART.CASTLE, ART.COPING, Rect2(segment.position, Vector2(segment.size.x, 26)), 2.0, Color(1.55, 1.34, 1.23))
	else:
		ART.tile(self, ART.GROUND, ART.EARTH_BODY, segment, 3.0, Color(0.84, 0.84, 0.82))
		ART.tile(self, ART.RUINS, ART.BROKEN_STONE, Rect2(segment.position, Vector2(segment.size.x, 36)), 2.0, Color(0.98, 1.02, 0.99))

func _pass():
	# Wood and moss in the approach; leave the boss lane open and high contrast.
	for setup in [[126, 0], [367, 0], [558, -74], [730, -74], [1046, 0], [1982, 0]]:
		var x: float = setup[0]
		var y: float = setup[1]
		_prop(ART.SHRUB, Rect2(x, y - 63, 135, 66), Color(0.68, 0.71, 0.61, 0.88))
	for setup in [[83, 0], [573, -74], [2114, 0]]:
		var x: float = setup[0]
		var y: float = setup[1]
		_prop(ART.FIELDSTONE, Rect2(x, y - 48, 98, 50), Color(0.69, 0.73, 0.74, 0.84))
	for x in [756, 914]:
		_prop(ART.POST, Rect2(x, -204, 32, 204), Color(0.87, 0.84, 0.78))
		_prop(ART.BANNER, Rect2(x + 7, -199, 61, 113), Color(0.91, 0.82, 0.78))
	_prop(ART.CRATE, Rect2(344, -63, 72, 64), Color(0.84, 0.83, 0.76))

func _watchtower():
	# The pass and tower share a horizon; the tower itself uses the same
	# masonry, arches and coping as the original castle.
	for x in [-12, 314, 878, 1196, 1580, 1924, 2190]:
		var top := -385.0 if x > 800 else -305.0
		var pillar := Rect2(x, top, 103, -top)
		draw_rect(pillar, Color("#42373e"))
		ART.tile(self, ART.CASTLE, ART.MASONRY, pillar, 2.0, Color(1.41, 1.19, 1.14))
		ART.tile(self, ART.CASTLE, ART.COPING, Rect2(x - 8, top - 8, 118, 26), 2.0, Color(1.50, 1.28, 1.18))
	for x in [1007, 1393, 1742, 2034]:
		var arch := Rect2(x, -448, 122, 240)
		# Join the ornamental frame to the lower pier instead of floating above the arena.
		var footing := Rect2(x + 9, -212, 104, 212)
		draw_rect(footing, Color("#403741"))
		ART.tile(self, ART.CASTLE, ART.MASONRY, footing, 2.0, Color(1.05, 0.91, 0.97))
		draw_rect(Rect2(x + 9, -391, 103, 166), Color("#b08177", 0.38))
		draw_texture_rect_region(ART.CASTLE, arch, ART.ARCH, Color(1.34, 1.07, 1.03))
	for p in [Vector2(96, -242), Vector2(1124, -250), Vector2(1986, -250)]:
		_prop(ART.LANTERN, Rect2(p, Vector2(51, 54)), Color(1.18, 1.06, 0.88))
	_prop(ART.BANNER, Rect2(360, -295, 59, 112), Color(0.86, 0.68, 0.72))

func _prop(source: Rect2, destination: Rect2, tint := Color.WHITE):
	draw_texture_rect_region(ART.PROPS, destination, source, tint)
