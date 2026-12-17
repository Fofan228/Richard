extends Node2D

enum Phase { PERCH, WARN, DROP, RECOVER, CLIMB, DEFEATED }
const HP_MAX := 240
const CLEAR_KEY := "SawmillSpiderQueen"
const ROOF_HEIGHT := 225.0
const HIT_WIDTH := 184.0
const RUSTLE = preload("res://assets/sounds/GRASS - Pre Jump 8.wav")

var phase := Phase.PERCH
var hp := HP_MAX
var elapsed := 0.0
var duration := 0.45
var hit_committed := false
var target: Vector2
var source: Vector2
var beam_index := 0
@onready var floor_y := position.y
@onready var level = get_parent()

func _ready():
	if Global.forest_cleared.has(CLEAR_KEY):
		queue_free()
		return
	position.y -= ROOF_HEIGHT
	$Silk.stream = RUSTLE
	Events.playerAttack.connect(_on_player_attack)

func _physics_process(delta: float):
	if phase == Phase.DEFEATED:
		return
	var player = level.player
	if level.leaving || !is_instance_valid(player) || player.currentHealth <= 0:
		return
	if phase == Phase.PERCH && (player.position.x < 1160 || player.position.y < -175):
		return
	elapsed += delta
	var t := minf(elapsed / duration, 1.0)
	match phase:
		Phase.PERCH:
			if t >= 1.0:
				target = Vector2(clampf(player.position.x, 1200, 1770), floor_y)
				_enter(Phase.WARN, 0.9)
				$Silk.play()
		Phase.WARN:
			if t >= 1.0:
				hit_committed = false
				_enter(Phase.DROP, 0.32)
		Phase.DROP:
			position = source.lerp(target, t * t)
			# Wait until the impact collider has reached the landing point and
			# physics has evaluated overlaps at that point.
			if t >= 1.0:
				_enter(Phase.RECOVER, 1.65)
		Phase.RECOVER:
			if !hit_committed && elapsed >= 0.05:
				hit_committed = true
				if $Impact.has_overlapping_areas():
					Events.enemyAttack.emit(24)
			if t >= 1.0:
				beam_index = 1 - beam_index
				target = Vector2(1290 if beam_index == 0 else 1670, floor_y - ROOF_HEIGHT)
				_enter(Phase.CLIMB, 0.65)
		Phase.CLIMB:
			position = source.lerp(target, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				_enter(Phase.PERCH, 0.4)
	queue_redraw()

func _enter(next: Phase, length: float):
	source = position
	elapsed = 0.0
	duration = length
	phase = next

func _on_player_attack(damage: int, area: Area2D):
	if phase != Phase.RECOVER || area != $Hurt:
		return
	hp = maxi(0, hp - damage)
	if hp == 0:
		phase = Phase.DEFEATED
		Global.forest_cleared[CLEAR_KEY] = true
		Global.sendNotification.emit("Матка пауков повержена")
		queue_free()
	else:
		queue_redraw()

func _draw():
	if phase == Phase.WARN || phase == Phase.DROP:
		var landing := to_local(target)
		var sheen := sin(elapsed * 53.0) * 8.0
		draw_polyline(PackedVector2Array([Vector2(0, -70), landing * 0.45 + Vector2(sheen, 0), landing]), Color("#e6cca2"), 3)
		draw_line(landing + Vector2(-HIT_WIDTH / 2, -3), landing + Vector2(HIT_WIDTH / 2, -3), Color("#e5ad67"), 5)
	else:
		draw_line(Vector2(0, -70), Vector2(0, -200), Color("#979781"), 2)
	var exposed := phase == Phase.RECOVER
	for side in [-1, 1]:
		for i in 4:
			var joint := Vector2(side * (35 + i * 5), -53 + i * 8)
			var knee := Vector2(side * (63 + i * 9), -69 + i * 14)
			var foot := Vector2(side * (76 + i * 9), -34 + i * 9)
			draw_polyline(PackedVector2Array([joint, knee, foot]), Color("#251a29"), 8)
			draw_polyline(PackedVector2Array([joint, knee, foot]), Color("#836064"), 2)
	draw_circle(Vector2(0, -58), 48, Color("#33243b"))
	draw_circle(Vector2(0, -33), 29, Color("#583d53"))
	for x in [-18, -6, 6, 18]:
		draw_circle(Vector2(x, -35), 4, Color("#ffc37d") if exposed else Color("#bc6b58"))
	if phase != Phase.PERCH || position.y > floor_y - ROOF_HEIGHT + 5.0:
		draw_rect(Rect2(-62, -120, 124, 9), Color("#201718"))
		draw_rect(Rect2(-60, -118, 120.0 * hp / HP_MAX, 5), Color("#d48c6a"))
