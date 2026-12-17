extends "res://scn/Mobs/Forest/beast_art.gd"

const FUR = {
	"k": Color("1a0e13"), "b": Color("2b2931"), "g": Color("4b495e"),
	"s": Color("697484"), "l": Color("9ba8af"), "w": Color("d8cbb1"),
	"o": Color("c39942"), "y": Color("ffe178"), "r": Color("934325")
}
var body: Texture2D
var head: Texture2D
var tail: Texture2D

func _ready():
	body = pixels([
		"....................l...l..l",
		"...................lsl.llslsk",
		"..............ll..lssllsssggsk",
		"....llllllllllssllsssgssgsgggsk",
		"..klsssssssssssssggggggggsgggssk",
		".ksssggggggggggggbgggbbgggggggsk",
		"ksgggggbbgbgbbbbbbbbbbbggggggglsk",
		"kggggbbgbbbbbbbbbbbbbbbbggggggllk",
		"kgggbbbgbbbbbbbbbbbbbbbbggggglllk",
		"kgggggbbbbbbbbbbbbbbgbbbbggglllsk",
		"kbgggggbbbbbbbbbbbbgggbbbgglllslk",
		"kbgggggbbbgssssssssggggbbgslllsk",
		".kbgggggggssllllllsssggggssllsk",
		".kbbggsssllkkk..kkklssgggssllk",
		"..kbbgsssk..........kkggggssk",
		"...kbbgsk............kbgggsk",
		"....kkbk..............kbbgk",
		".......................kkk"], FUR)
	head = pixels([
		"..k.......k",
		"..kk.....kk",
		"..ksk...ksk",
		"..ksgk.ksgk",
		"l.kssgksgbk",
		"sllsgbbgbbsk",
		".ssggbbggggsk",
		"lssgbbgggsggsk",
		".sggbgggslskgsk",
		"ssggggsslkyokgsk",
		".gggggsssgkkgggssskkk",
		"..ggggsslllllssgggkkk",
		".gggsslwwwwlllllllkk",
		"..gssllllkkwwwwwwkk",
		"..sslllllkkk.k..k",
		"...slllslk",
		"...llsslsk",
		"....l.lsk"], FUR)
	tail = pixels([
		".............lllk",
		"...........llsssk",
		".........llssgggk",
		".......llssgggbk",
		"....lllssgggbbk",
		".lllsssggggbbk",
		"..lssggggbbbk",
		"lsssgggbbbbk",
		".ssggbbbbbkk",
		"sggbbbkkk",
		"gbbkk",
		"bk"], FUR)

func _draw():
	var t: float = beast.progress()
	var step: float = beast.clock * 15 if beast.running else 0.0
	var breathing: float = sin(beast.clock * 3.8)
	var windup: bool = beast.phase == beast.Phase.WARN
	var flying: bool = beast.phase == beast.Phase.LUNGE
	var dead: bool = beast.phase == beast.Phase.DEAD
	var drop := 5.0 * smoothstep(0, 0.6, t) if windup else 0.0
	if beast.phase == beast.Phase.RECOVER:
		drop = 4 * (1 - smoothstep(0, 0.5, t))
	if dead:
		drop = 10 * t
	var bob := roundf(drop + absf(sin(step)) * 1.5 + breathing * 0.55)
	var scale_px := Vector2(3 * beast.facing, 3)
	draw_set_transform(Vector2.ZERO, 0, scale_px)
	_leg(-12, step + PI, false, bob, flying, true)
	_leg(8, step, true, bob, flying, true)
	var tail_y := roundf(-24 + bob + (4 * t if dead else 1.6 * sin(beast.clock * 4.5)))
	draw_texture(tail, Vector2(-31, tail_y))
	draw_texture(body, Vector2(-17, -27 + bob))
	_leg(-10, step, false, bob, flying, false)
	_leg(11, step + PI, true, bob, flying, false)
	var muzzle := Vector2(9, -35 + bob + (4 if windup else 0))
	if flying:
		muzzle += Vector2(3, 3)
	if dead:
		muzzle += Vector2(4, roundf(5 * t))
	var gape := 3 if windup || flying else 0
	draw_rect(Rect2(muzzle + Vector2(8, 13), Vector2(10, 2 + gape)), FUR.k)
	draw_rect(Rect2(muzzle + Vector2(10, 14), Vector2(6, gape)), FUR.r)
	draw_rect(Rect2(muzzle + Vector2(9, 15 + gape), Vector2(9, 1)), FUR.l)
	draw_texture(head, muzzle)
	if windup:
		draw_rect(Rect2(muzzle + Vector2(12, 9), Vector2(3, 1)), FUR.y)
		draw_line(muzzle + Vector2(15, 9), muzzle + Vector2(18 + 5 * t, 9), Color("ff971d", 0.75), 1)

func _leg(x: int, step: float, front: bool, bob: float, flying: bool, far: bool):
	var root := Vector2(x, -16 + bob)
	var paw := Vector2(x + roundf(cos(step) * 4), -2 - roundf(maxf(0, sin(step)) * 5))
	if flying:
		paw = Vector2(x + (9 if front else -11), -8 if far else -5)
	if beast.phase == beast.Phase.DEAD:
		paw = paw.lerp(Vector2(x + (5 if front else -4), -3), beast.progress()).round()
	var joint := root.lerp(paw, 0.5) + Vector2(-2 if front else 3, 0)
	var hock := joint.lerp(paw, 0.56) + Vector2(0 if front else -3, 0)
	var shade: Color = FUR.b if far else FUR.g
	draw_polyline(PackedVector2Array([root, joint, hock, paw]), FUR.k, 5)
	draw_line(root, joint, shade, 5)
	draw_line(joint, hock, shade, 3)
	draw_line(hock, paw, shade, 3)
	draw_rect(Rect2(paw + Vector2(-2, -1), Vector2(6, 3)), FUR.k)
	draw_rect(Rect2(paw + Vector2(-1, -1), Vector2(4, 2)), FUR.g if far else FUR.s)
