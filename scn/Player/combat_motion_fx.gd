extends Node2D
## Short world-space accents. No collision, camera shake, or hitstop.

const STEEL := Color("#d5e0dc")
const STEEL_SHADOW := Color("#768790")
const GOLD := Color("#ffda92")
const GOLD_SHADOW := Color("#bd764b")
const DUST := Color("#938273")

var cue: StringName
var facing := 1.0
var life := 0.18
var age := 0.0
var ghost: Sprite2D

func configure(kind: StringName, forward: float):
	cue = kind
	facing = forward
	match cue:
		&"combo_buffer":
			life = 0.22
		&"charge_start":
			life = 0.30
		&"charge_ready":
			life = 0.26
		&"step_push", &"step_brake":
			life = 0.23
		&"impact_light", &"impact_heavy":
			life = 0.20
		_:
			life = 0.16
	z_index = 8

func set_ghost(sprite: AnimatedSprite2D, relative_origin: Vector2):
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return
	ghost = Sprite2D.new()
	ghost.texture = texture
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.position = relative_origin
	ghost.scale = sprite.global_scale
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.55, 0.66, 0.70, 0.37)
	add_child(ghost)

func _process(delta: float):
	age += delta
	if age >= life:
		queue_free()
		return
	if is_instance_valid(ghost):
		ghost.modulate.a = 0.37 * pow(1.0 - age / life, 2.0)
	queue_redraw()

func _draw():
	var t := clampf(age / life, 0.0, 1.0)
	var alpha := 1.0 - t
	match cue:
		&"combo_buffer":
			_sparks(t, STEEL, 4, 14.0, alpha * 0.65)
		&"combo_swing":
			_arc(t, STEEL, STEEL_SHADOW, 116.0, 9.0, -0.83, 0.24)
		&"charge_start":
			_charge_motes(t)
		&"charge_ready":
			_sparks(t, GOLD, 6, 22.0, alpha)
			_pixel(Vector2.ZERO, 6, GOLD, alpha)
		&"heavy_swing":
			_arc(t, GOLD, GOLD_SHADOW, 134.0, 17.0, -0.71, 0.31)
		&"impact_light", &"impact_heavy":
			var heavy := cue == &"impact_heavy"
			_sparks(t, GOLD if heavy else STEEL, 8 if heavy else 5, 37.0 if heavy else 24.0, alpha)
		&"step_push", &"step_brake":
			_dust(t, -facing if cue == &"step_brake" else facing, alpha)

func _arc(t: float, bright: Color, shade: Color, radius: float, width: float, start: float, finish: float):
	var alpha := pow(1.0 - t, 1.7)
	var segments := 9
	var tail := start - 0.08 + t * 0.20
	var tip := finish - 0.13 + t * 0.32
	for i in segments:
		var ratio := float(i) / float(segments)
		var a := lerpf(tail, tip, ratio)
		var b := lerpf(tail, tip, float(i + 1) / float(segments))
		var thickness := maxf(2.0, sin(PI * (ratio * 0.80 + 0.12)) * width)
		_arc_tile(a, b, radius, radius - thickness, shade, alpha * 0.82)
		_arc_tile(a, b, radius, radius - maxf(2.0, thickness * 0.36), bright, alpha)

func _arc_tile(a: float, b: float, outer: float, inner: float, color: Color, alpha: float):
	var first := Vector2.from_angle(a)
	var second := Vector2.from_angle(b)
	draw_colored_polygon(PackedVector2Array([
		_snap(first * outer), _snap(second * outer), _snap(second * inner), _snap(first * inner),
	]), Color(color, alpha))

func _snap(p: Vector2) -> Vector2:
	return (p * Vector2(facing, 1.0)).snapped(Vector2(2, 2))

func _pixel(p: Vector2, width: float, color: Color, alpha: float):
	var size := Vector2(width, width)
	draw_rect(Rect2(_snap(p) - size * 0.5, size), Color(color, alpha))

func _sparks(t: float, color: Color, count: int, distance: float, alpha: float):
	for i in count:
		var angle := -1.3 + i * 0.63
		var point := Vector2.from_angle(angle) * (4.0 + distance * t * (0.65 + float(i % 3) * 0.27))
		_pixel(point + Vector2(0, 17.0 * t * t), 4 if i % 2 == 0 else 2, color, alpha)

func _charge_motes(t: float):
	for i in 6:
		var p := Vector2.from_angle(i * TAU / 6.0 + t * 0.55) * (28.0 - t * 23.0)
		_pixel(p, 3, GOLD_SHADOW if i % 2 == 0 else GOLD, sin(t * PI) * 0.8)

func _dust(t: float, direction: float, alpha: float):
	for i in 7:
		var spread := 4 + i * 4
		var p := Vector2(direction * spread * (0.27 + t), -sin(t * PI) * (3 + i % 4 * 3))
		_pixel(p, 5 if i % 3 == 0 else 3, DUST, alpha * 0.68)
