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
	var frame := int(beast.clock * 6.0) % FRAME_COUNT
	var stretch := Vector2.ONE
	var offset := Vector2.ZERO
	var tilt := 0.0
	var t: float = beast.progress()
	var spider := _is_spider()
	var forward := 1.0 if spider else float(beast.facing)
	match beast.phase:
		beast.Phase.WATCH:
			if beast.running:
				animation = &"move"
				frame = int(beast.clock * 16.0) % FRAME_COUNT
		beast.Phase.WARN:
			animation = &"warn"
			var coil := smoothstep(0.0, 0.55, t)
			var release := smoothstep(0.8, 1.0, t)
			var tension := coil * (1.0 - release * 0.7)
			frame = _phase_frame(t, 0.0, 0.66)
			stretch = Vector2(1.0 + tension * 0.08, 1.0 - tension * (0.17 if spider else 0.13))
			offset = Vector2(-forward * tension * (0.0 if spider else 8.0), tension * 6.0)
		beast.Phase.LUNGE:
			animation = &"attack"
			var burst := sin(t * PI)
			frame = _phase_frame(t, 0.0, 0.96)
			stretch = Vector2(1.0 - burst * 0.08, 1.0 + burst * 0.18) if spider else Vector2(1.0 + burst * 0.14, 1.0 - burst * 0.08)
			tilt = 0.0 if spider else forward * (-0.13 + 0.28 * t)
		beast.Phase.RECOVER:
			animation = &"recover"
			var impact := 1.0 - smoothstep(0.0, 0.4, t)
			frame = _phase_frame(t, 0.0, 0.72)
			stretch = Vector2(1.0 + 0.12 * impact, 1.0 - 0.20 * impact)
			offset.y = impact * 7.0
		beast.Phase.HURT:
			animation = &"hurt"
			frame = _phase_frame(t, 0.0, 0.65)
			var recoil := 1.0 - smoothstep(0.0, 0.5, t)
			tilt = -forward * recoil * 0.12
			offset.y = -4.0 * recoil
		beast.Phase.CLIMB:
			animation = &"climb"
			frame = _phase_frame(t, 0.0, 1.0)
			var pull := sin(t * TAU * 2.0) * sin(t * PI)
			stretch = Vector2(1.0 - 0.06 * pull, 1.0 + 0.09 * pull)
		beast.Phase.DEAD:
			animation = &"death"
			# Reach the last pose early enough to let it sit visibly on the ground.
			frame = _phase_frame(t, 0.02, 0.69)
			var fall := smoothstep(0.06, 0.60, t)
			offset.y = fall * 3.0
	if sprite.animation != animation:
		sprite.animation = animation
	sprite.frame = frame
	sprite.flip_h = not spider and forward < 0
	# Offset from the soles rather than scaling in place around the body centre.
	offset.y += 32.0 * (1.0 - stretch.y)
	sprite.position = Vector2(0, -49) + offset.round()
	sprite.scale = Vector2(2.0, 2.0) * stretch
	sprite.rotation = tilt
	sprite.modulate = Color(1.48, 1.12, 1.08) if beast.phase == beast.Phase.HURT and beast.elapsed < 0.08 else Color.WHITE
	queue_redraw()

func _phase_frame(t: float, start: float, finish: float) -> int:
	return mini(FRAME_COUNT - 1, int(clampf(inverse_lerp(start, finish, t), 0.0, 1.0) * FRAME_COUNT))

func _draw():
	if not is_instance_valid(beast) or beast.phase == beast.Phase.DEAD:
		return
	var t: float = beast.progress()
	var spider := _is_spider()
	if spider:
		var warning: bool = beast.phase == beast.Phase.WARN
		var anchor: Vector2 = beast.home - beast.position + Vector2.UP * 615
		var tension := smoothstep(0.05, 0.85, t) if warning else 0.0
		var beat: float = sin(beast.clock * 28.0)
		_thread(anchor, Vector2(0, -57), (4.0 + 7.0 * tension) * beat if warning else 0.0,
			Color(0.79, 0.85, 0.79, 0.70).lerp(Color(1.0, 0.82, 0.51), tension))
		if warning:
			var aim: Vector2 = beast.target - beast.position
			_thread(Vector2(0, -45), aim, 5.0 * beat,
				Color(0.86, 0.69, 0.40, 0.52 + 0.35 * tension))
			var width := lerpf(39.0, 27.0, tension)
			var shade := Color(1, 0.77, 0.40, 0.58 + 0.32 * tension)
			draw_line(aim + Vector2(-width, 0), aim + Vector2(width, 0), shade, 3)
			for side in [-1, 1]:
				var side_tip := aim + Vector2(width * side, 0)
				draw_line(side_tip, side_tip + Vector2(7.0 * side, -6.0), shade, 2)
	elif beast.phase == beast.Phase.LUNGE and t < 0.60:
		var strength := sin(t / 0.60 * PI)
		var behind: float = -beast.facing
		for i in 3:
			var origin := Vector2(behind * (38.0 + i * 7.0), -42.0 + i * 8.0)
			draw_line(origin, origin + Vector2(behind * (18.0 + strength * 24.0), 2.0),
				Color(0.83, 0.78, 0.63, strength * 0.30), 2)
	if beast.phase == beast.Phase.RECOVER and t < 0.32:
		var dust := t / 0.32
		for i in 5:
			var side := -1.0 if i % 2 == 0 else 1.0
			var puff := Vector2(side * (18.0 + i * 4.0 + 27.0 * dust), -2.0 - (i + 2.0) * 2.6 * dust).round()
			draw_rect(Rect2(puff, Vector2(4, 3)), Color(0.65, 0.55, 0.37, 0.55 * (1.0 - dust)))

func _thread(a: Vector2, b: Vector2, wave: float, shade: Color):
	var points := PackedVector2Array()
	for i in 17:
		var p := a.lerp(b, i / 16.0)
		p.x += wave * sin(i * PI / 4)
		points.append(p)
	draw_polyline(points, shade, 2)
