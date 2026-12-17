extends "res://scn/Mobs/Forest/spider.gd"

const SHADOW := Color("#281923")
const JOINT := Color("#9b626e")
var hit_flash := 0.0
var ridge: Texture2D

func _ready():
	super._ready()
	ridge = pixels([
		"....k...k...",
		"..kkhk.khkk.",
		".khhhkkhhhkk",
		"khmgmhmgmhkk",
		".kddmhmddk..",
		"...kkkkkk...",
	], {
		"k": Color("#1a0e13"), "d": Color("#4b495e"), "m": Color("#765462"),
		"h": Color("#ae8a86"), "g": Color("#c39942"),
	})

func flash():
	hit_flash = 0.14

func _process(delta: float):
	hit_flash = maxf(0.0, hit_flash - delta)
	queue_redraw()

func _draw():
	if !abdomen || !mask:
		return
	var t: float = minf(beast.elapsed / beast.duration, 1.0)
	var beat: float = beast.elapsed * 18.0
	var spread := 0.0
	var lift := 0.0
	var lean := 0.0
	var palette := JOINT
	match beast.phase:
		beast.Phase.PERCH:
			lift = sin(beat * 0.3) * 1.5
		beast.Phase.WARN:
			spread = -4.0 - 4.0 * t
			lift = -2.0 + sin(beat * 2.2) * 1.3
			palette = Color("#d28f73")
		beast.Phase.DROP:
			spread = -7.0 + 14.0 * t
			lean = -0.07 * sin(t * PI)
		beast.Phase.RECOVER:
			spread = 6.0 * (1.0 - t)
			lift = 5.0 * (1.0 - t)
		beast.Phase.CLIMB:
			spread = -4.0 + sin(beat) * 2.0
			lift = -4.0
		beast.Phase.DEFEATED:
			spread = lerpf(3, -15, t)
			lift = 11 * t
			lean = t * 0.17
	self_modulate = Color(1.75, 1.25, 1.12) if hit_flash > 0 else Color.WHITE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(Vector2.ZERO, lean, Vector2(5, 5))
	for side in [-1, 1]:
		for i in 4:
			var s := float(side)
			var rhythm := sin(beat + i * 0.9) * (1.6 if beast.phase == beast.Phase.CLIMB else 0.4)
			var joint := Vector2(s * (7.0 + i), -11.0 + i * 2.0 + lift)
			var knee := Vector2(s * (13.0 + i * 2.0 + spread * 0.4), -15.0 + i * 3.0 + rhythm + lift)
			var foot := Vector2(s * (19.0 + i * 1.4 + spread), -2.0 + rhythm)
			draw_polyline(PackedVector2Array([joint, knee, foot]), SHADOW, 3.0)
			draw_polyline(PackedVector2Array([joint, knee, foot]), palette, 1.0)
	draw_texture(abdomen, Vector2(-9, -27 + lift))
	draw_texture(mask, Vector2(-8, -15 + lift))
	draw_texture(ridge, Vector2(-6, -21 + lift))
	if beast.phase == beast.Phase.WARN:
		draw_rect(Rect2(-4, -13 + lift, 2, 1), Color("#e9c47b"))
		draw_rect(Rect2(2, -13 + lift, 2, 1), Color("#e9c47b"))
