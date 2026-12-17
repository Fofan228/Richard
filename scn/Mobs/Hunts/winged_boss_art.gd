extends "res://scn/Mobs/Forest/beast_art.gd"
## Pieces share the 3x nearest-neighbor pixel grid of Richard and the forest mobs.
## Palette references: Richard idle (1a0e13/88919d/cad5d7/c39942) and warrior (48372f/b68752).

const GRIFFIN := {
	"k": Color("#1a0e13"), "d": Color("#48372f"), "m": Color("#78543c"), "h": Color("#b68752"),
	"c": Color("#88919d"), "w": Color("#cad5d7"), "g": Color("#c39942"), "e": Color("#f0da9a")
}
const WYVERN := {
	"k": Color("#1a0e13"), "d": Color("#2d2221"), "m": Color("#63434a"), "h": Color("#976654"),
	"c": Color("#4b495e"), "w": Color("#a49d9b"), "g": Color("#934325"), "e": Color("#f0da9a")
}

var torso: Texture2D
var wing: Texture2D
var tail: Texture2D
var colors: Dictionary

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	colors = WYVERN if beast.wyvern else GRIFFIN
	if beast.wyvern:
		_make_wyvern()
	else:
		_make_griffin()

func _make_griffin():
	torso = pixels([
		"..............................k....",
		".........................kk..kwk...",
		".......................kkcwwkwwkk..",
		"......................kwcwwwwwwck..",
		".....................kwwwwcwewkggk.",
		"....................kwcwwwcwwwkgghk",
		"....................kwwcwwwcwwkkgk.",
		"..............kkkkkkwwcwwccwwk.kk..",
		"..........kkkkhhhmmkcwwwcwwck......",
		".......kkkhhhhhmhmmdkcwwwwcck.......",
		".....kkhhmmhhmhmmdmddkcwcwmck.......",
		"...kkhmmmmmmmmmdmdmdddkcwmmdk.......",
		"..khmmmmmmmdmmmddmdddddmmdmdk.......",
		".khmmmkkkkddmdmddddddddmmdmdk.......",
		"khmmkk....kkdmdddddkddmmmddk........",
		"kmdk........kkdddddkddmdddk.........",
		".kk...........kkkkkdddmkkk..........",
		"...................kkkk.............",
	], colors)
	wing = pixels([
		"......................kkkkkk",
		"..................kkkkhhmmdk",
		"..............kkkkhhmhhmdkk.",
		"..........kkkkhmmhmmmdmdk...",
		".......kkkhmhhmhmmdmdmkk....",
		"....kkkhhmhmmmdmmmdmk.k.....",
		"..kkhmhmhhmmddmdmmmk.k......",
		".khmmhmhmddmddmmmdk.k.......",
		"khmmhmmmdmdmddmmdk.k........",
		"khmhmmdmdddmddmdk.k.........",
		".kmmmdddmdmdmdmk.k..........",
		"..kmddmdmdmdmdk.k...........",
		"...kdddmdddmdk.k............",
		"....kdddmdddk.k.............",
		".....kkddkk.k...............",
		".......kk.k.................",
	], colors)
	tail = pixels([
		"...kkkkkk........",
		"..kchhhmmkkkk....",
		".kcwmmddddmmmk...",
		"kwwmdkkkddmmdmk..",
		".kkk....kkkdmmdk.",
		"...........kkkk..",
	], colors)

func _make_wyvern():
	torso = pixels([
		"...........................k....k.",
		".......................k..khk..khk",
		".......................khkmhkkkhk.",
		"......................kmhmhmmhmk..",
		".....................khmhmhhmhmkk.",
		".....................kmhmhmmehmggk",
		"....................kmhmdmmhmmkgk.",
		"...................kmmhmdmmdmmmmk.",
		"..................kmhmdmmdmddkkk..",
		"...........kkk...kmhmdmmdmdk......",
		".........kkhmmkkkmhmdmddmdk.......",
		".......kkhhmhmdmmmdmdmdddk........",
		".....kkhmmhmmmdmmddmdddmdk........",
		"...kkmhmhmmddmmddmdddmdmdk........",
		"..khmhmmdmdmddmdddmdddmdk.........",
		".kmhmddmddmdddddmdddmdmk..........",
		"khmdmddddkdmdddddddmddk...........",
		".kdddkkk..kkdddddmddkk............",
		"..kkk.......kkkkkkkk..............",
	], colors)
	wing = pixels([
		"..............................kk",
		"...........................kkkmk",
		".......................kkkkhmkk.",
		"...................kkkkhhmmdk...",
		"...............kkkkhmmmdmdkk....",
		"...........kkkkhmmhmmddmdk......",
		"........kkkhmhmmmmhgddddk.......",
		".....kkkhmmhmmmdmhggdddk........",
		"...kkhmmhmmdmmhggggdddkkkk......",
		"..khmmhmmdmmhgggggdddkgggkk.....",
		".khmmhmmmmhggggggdddkggggggk....",
		"khmhmmdmmhggggggdddkkgggkkk.....",
		"kmmmdmmdhggggggddkkgggkk........",
		".kmddmmdhgggggddk.kgkk...........",
		"..kmddmdggggddkk...k............",
		"...kddddggddkk..................",
		"....kkddddkk....................",
		"......kkkk......................",
	], colors)
	tail = pixels([
		"..k.mm.............",
		".kcmkck...kkkk.....",
		"kcmkmdkkkkdddkk....",
		".kkdmhmmdddmmmdkk..",
		"...kkkmdmdddmmdmdk.",
		"......kkkkkkddddkk.",
		"............kkkk...",
	], colors)

func _process(_delta: float):
	queue_redraw()

func _draw():
	if torso == null:
		return
	var t := minf(1.0, beast.elapsed / beast.duration)
	var phase: int = beast.phase
	var p: int = roundi(sin(beast.elapsed * 24.0) * 4.0)
	var crouch := 0
	var tilt := 0
	match phase:
		beast.Phase.WARN:
			p = 1 if beast.is_breath else roundi(2.0 + 8.0 * t)
			tilt = -2 if beast.is_breath else 0
		beast.Phase.STRIKE:
			p = -8 if beast.is_breath else 8
			tilt = -2 if beast.is_breath else 2
		beast.Phase.RECOVER:
			p = 10
			crouch = roundi(4.0 * (1.0 - smoothstep(0.0, 0.6, t)))
		beast.Phase.RISE:
			p = -4 + p
			tilt = -2
		beast.Phase.FALLEN:
			p = 12
			crouch = roundi(8.0 * t)
			tilt = 3
	var alpha := 1.0 - t if phase == beast.Phase.FALLEN else 1.0
	modulate = Color(1.60, 1.27, 1.10, alpha) if beast.flash > 0 else Color(1, 1, 1, alpha)
	# Pieces are snapped in source pixels before the common integer scaling.
	var wing_y := -36 + p + crouch
	var pivot_y := -22 + crouch + tilt
	var quill_x := 11.0 if beast.wyvern else 7.0
	var quill_y := 16.0 if beast.wyvern else 14.0
	# Both wing roots are tied to the torso in every pose, while the
	# separate atlases can still move across the pixel grid.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(3, 3))
	_wing_joint(Vector2(-6, pivot_y), Vector2(-2 - quill_x, wing_y + quill_y + 2), true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-3, 3))
	draw_texture(wing, Vector2(2, wing_y + 2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(3, 3))
	draw_texture(tail, Vector2(-28 if beast.wyvern else -26, -17 + crouch + tilt))
	_feet(crouch)
	draw_texture(torso, Vector2(-19, -31 + crouch + tilt))
	_wing_joint(Vector2(3, pivot_y), Vector2(1 + quill_x, wing_y + quill_y), false)
	draw_texture(wing, Vector2(1, wing_y))
	# The near wing folds over the body, but the beak/horns must stay readable.
	var head := Rect2(21, 0, torso.get_width() - 21, 9)
	draw_texture_rect_region(torso, Rect2(Vector2(2, -31 + crouch + tilt), head.size), head)
	if beast.is_breath && phase in [beast.Phase.WARN, beast.Phase.STRIKE]:
		var color: Color = colors.e if phase == beast.Phase.STRIKE else colors.g
		draw_rect(Rect2(15, -25 + crouch + tilt, 3, 2), color)

func _wing_joint(shoulder: Vector2, tip: Vector2, distant: bool):
	draw_line(shoulder, tip, colors.k, 6)
	draw_line(shoulder, tip, colors.d if distant else colors.m, 4)
	if !distant:
		draw_line(shoulder + Vector2.UP, tip + Vector2.UP, colors.h, 1)

func _feet(crouch: int):
	# Floor anchor follows the original boss position and not the visual crouch.
	for x in [-12, 3]:
		var foot := Vector2(x, -3 if beast.phase == beast.Phase.RECOVER else -7)
		var knee := Vector2(x + 3, -13 + crouch)
		draw_line(knee, foot, colors.k, 4)
		draw_line(knee, foot, colors.m, 2)
		draw_rect(Rect2(foot, Vector2(6, 2)), colors.k)
		draw_rect(Rect2(foot + Vector2(1, 0), Vector2(4, 1)), colors.h)
