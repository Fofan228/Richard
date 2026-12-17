extends Node2D
## Frames from the two original 8×8 sheets recovered from the Codex review.
## Numbered rows: idle, move, warning, attack, recovery, hurt, climb, death.
const WOLF_SHEET = preload("res://assets/forest_beasts/wolf.png")
const SPIDER_SHEET = preload("res://assets/forest_beasts/spider.png")
const CELL := Vector2i(80, 48)
const ROWS := [&"idle", &"move", &"warn", &"attack", &"recover", &"hurt", &"climb", &"death"]
const FRAME_COUNT := 8
static var cached_frames: Dictionary = {}

@onready var beast = get_parent()
@onready var sprite: AnimatedSprite2D = $Sprite

func _ready():
	var sheet: Texture2D = SPIDER_SHEET if _is_spider() else WOLF_SHEET
	if not cached_frames.has(sheet):
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		for row in ROWS.size():
			frames.add_animation(ROWS[row])
			frames.set_animation_loop(ROWS[row], row <= 1)
			for column in FRAME_COUNT:
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(Vector2i(column, row) * CELL, CELL)
				frame.filter_clip = true
				frames.add_frame(ROWS[row], frame)
		cached_frames[sheet] = frames
	sprite.sprite_frames = cached_frames[sheet]
	# The transparent border above the frame keeps the visible sprite near the existing hurtbox.
	sprite.position = Vector2(0, -49)
	update_pose()

func _is_spider() -> bool:
	return beast.kind == beast.Kind.SPIDER

func update_pose():
	var animation: StringName = &"idle"
	var frame := int(beast.clock * 8.0) % FRAME_COUNT
	match beast.phase:
		beast.Phase.WATCH:
			if beast.running:
				animation = &"move"
				frame = int(beast.clock * 14.0) % FRAME_COUNT
		beast.Phase.WARN:
			animation = &"warn"
		beast.Phase.LUNGE:
			animation = &"attack"
		beast.Phase.RECOVER:
			animation = &"recover"
		beast.Phase.HURT:
			animation = &"hurt"
		beast.Phase.CLIMB:
			animation = &"climb"
		beast.Phase.DEAD:
			animation = &"death"
	if beast.phase != beast.Phase.WATCH:
		frame = mini(FRAME_COUNT - 1, int(beast.progress() * FRAME_COUNT))
	if sprite.animation != animation:
		sprite.animation = animation
	sprite.frame = frame
	sprite.flip_h = not _is_spider() and beast.facing < 0
	sprite.modulate = Color(2.4, 1.1, 1.0) if beast.phase == beast.Phase.HURT and beast.elapsed < 0.11 else Color.WHITE
	if _is_spider():
		queue_redraw()

func _draw():
	if not is_instance_valid(beast) or not _is_spider() or beast.phase == beast.Phase.DEAD:
		return
	var warning: bool = beast.phase == beast.Phase.WARN
	var anchor: Vector2 = beast.home - beast.position + Vector2.UP * 615
	var beat: float = sin(beast.clock * 34.0)
	_thread(anchor, Vector2(0, -57), 8 * beat if warning else 0.0, warning)
	if warning:
		var aim: Vector2 = beast.target - beast.position
		_thread(Vector2(0, -34), aim, 5 * beat, true)
		draw_line(aim + Vector2.LEFT * 40, aim + Vector2.RIGHT * 40,
			Color("ffe391", 0.6 + 0.4 * beast.progress()), 4)

func _thread(a: Vector2, b: Vector2, wave: float, bright: bool):
	var points := PackedVector2Array()
	for i in 17:
		var p := a.lerp(b, i / 16.0)
		p.x += wave * sin(i * PI / 4)
		points.append(p)
	draw_polyline(points, Color("ffe7ae") if bright else Color("bdd7d3", 0.78), 3 if bright else 2)
