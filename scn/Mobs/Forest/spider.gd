extends "res://scn/Mobs/Forest/beast_art.gd"

const SHELL = {
	"k": Color("1a0e13"), "b": Color("2b2026"), "v": Color("493441"),
	"m": Color("765462"), "l": Color("ae8a86"), "a": Color("b56b4a"),
	"y": Color("e9c47b"), "w": Color("e6d9c9")
}
var abdomen: Texture2D
var mask: Texture2D

func _ready():
	abdomen = pixels([
		"......kkkkkk",
		"....kkllllllkk",
		"...kllmmmmmmllk",
		"..klmmvvaavvmmlk",
		".klmvvvaaaavvvmlk",
		".kmvaaayaayaaavmk",
		"kmvvbaayyyyaabvvmk",
		"kmvvbbbaaaabbbvvmk",
		"kmvabbbbaabbbbavmk",
		"kvvaabbbyybbbaavvk",
		".kvbaabbbbbbaabvk",
		".kvbbabbbbbbabbbk",
		"..kbbbbbbbbbbbbk",
		"...kkbbbbbbbbkk",
		".....kkkkkkkk"], SHELL)
	mask = pixels([
		"....kkkkkkkk",
		"..kkvvvmmvvvkk",
		".kvvaaabbaaavvk",
		"kbbbyyabbayybbbk",
		"kbabbbbkkbbbbabk",
		"kbybbkkbbkkbbybk",
		".kbbvmbbbbmvbbk",
		"..kkwlkkkklwkk",
		"....lw....wl",
		".....w....w"], SHELL)

func _draw():
	var warning: bool = beast.phase == beast.Phase.WARN
	var dead: bool = beast.phase == beast.Phase.DEAD
	var dropping: bool = beast.phase == beast.Phase.LUNGE
	var t: float = beast.progress()
	var beat: float = beast.clock * (34 if warning else 6)
	var anchor: Vector2 = beast.home - beast.position + Vector2.UP * 615
	if !dead:
		_thread(anchor, Vector2(0, -70), 8 * sin(beat) if warning else 0, warning)
	if warning:
		var aim: Vector2 = beast.target - beast.position
		_thread(Vector2(0, -34), aim, 5 * sin(beat), true)
		draw_line(aim + Vector2.LEFT * 40, aim + Vector2.RIGHT * 40, Color("ffe391", 0.6 + 0.4 * t), 4)
	draw_set_transform(Vector2.ZERO, 0, Vector2(3, 3))
	var lift := roundf(sin(beat) * 1.5)
	if dropping:
		lift = -3
	elif beast.phase == beast.Phase.RECOVER:
		lift = roundf(3.0 * (1.0 - smoothstep(0.0, 0.55, t)))
	if dead:
		lift = 5 * t
	for side in [-1, 1]:
		for i in 4:
			var stride := sin(beat + i * 1.7 + side)
			var knee := Vector2(side * (12 + i * 3), -28 + i * 5 + roundf(stride * 2))
			var foot := Vector2(side * (15 + i * 3 + roundf(stride * 2)), -2 - (3 - i) * 2)
			if dropping || warning:
				foot.x += side * 4
				knee.y -= 4
			if dead:
				foot = foot.lerp(Vector2(side * 4, -17), t)
				knee = knee.lerp(Vector2(side * 9, -10), t)
			var joint := Vector2(side * 5, -12 + lift)
			draw_polyline(PackedVector2Array([joint, knee, foot]), SHELL.k, 3)
			draw_line(joint, knee, SHELL.m, 1)
			draw_line(knee, knee.lerp(foot, 0.68), SHELL.v, 1)
			draw_rect(Rect2(knee - Vector2.ONE, Vector2(2, 2)), SHELL.a if warning else SHELL.l)
	draw_texture(abdomen, Vector2(-9, -28 + lift))
	draw_texture(mask, Vector2(-8, -16 + lift))

func _thread(a: Vector2, b: Vector2, wave: float, bright: bool):
	var points := PackedVector2Array()
	for i in 17:
		var p := a.lerp(b, i / 16.0)
		p.x += wave * sin(i * PI / 4)
		points.append(p)
	draw_polyline(points, Color("ffe7ae") if bright else Color("bdd7d3", 0.78), 3 if bright else 2)
