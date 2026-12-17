extends CharacterBody2D

enum STATE {
	IDLE,
	CHASE,
	ATTACK,
	FALL,
	JUMP,
	TAKEHIT,
	RECOVER,
	DEATH
}
var currentState : int = STATE.IDLE:
	set(value):
		currentState = value
		match currentState:
			STATE.IDLE:
				idle()
			STATE.CHASE:
				chase()
			STATE.ATTACK:
				attack()
			STATE.FALL:
				fall()
			STATE.JUMP:
				jump()
			STATE.TAKEHIT:
				takeHit()
			STATE.RECOVER:
				recover()
			STATE.DEATH:
				death()

const SPEED = 310
const JUMP_VELOCITY = -490
# Local Y runs downwards. Feet are at 88, Richard's head at -33 standing or -1 crouched.
const ATTACKS = [
	{"clip": &"attack1", "zone": Rect2(30, -32, 120, 16)},
	{"clip": &"attack2", "zone": Rect2(30, 52, 120, 32)},
	{"clip": &"attack3", "zone": Rect2(30, -32, 120, 116)},
]
const STRIKE_FRAME = 2

var gravity = 980
var health = 220
var damage = 35
var is_alive = true
var is_inChaseArea = false
var direction = Vector2.ZERO
var player
var next_attack := 0
var strike_zone: Rect2
var hit_landed := false

@onready var animPlayer = $AnimationPlayer
@onready var animSprite = $AnimatedSprite2D
@onready var attack_range = $AttackDirection/AttackRange
@onready var hit_shape = $AttackDirection/DamageBox/HitBox/CollisionPolygon2D
@onready var groundDetector = $AttackDirection/GrounDetector
@onready var jumpBlock = $AttackDirection/JumpBlockDetector

const soundDeath = preload("res://assets/sounds/BloodSound1.wav")
const soundSword0 = preload("res://assets/sounds/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 1.wav")
const soundSword1 = preload("res://assets/sounds/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 2.wav")
const soundSword2 = preload("res://assets/sounds/SFX/Attacks/Sword Attacks Hits and Blocks/Sword Attack 3.wav")

func _ready():
	add_to_group("Persist")
	player = get_parent().get_parent().find_child("Player").get_child(-1)
	if !is_alive || Global.gate_knight_defeated:
		queue_free()
		return

	animPlayer.animation_finished.connect(_on_animation_finished)
	Events.connect("playerAttack", Callable(self, "_on_take_hit"))

func _physics_process(delta):
	if !is_alive:
		return
	if !is_on_floor():
		velocity.y += gravity * delta

	match currentState:
		STATE.ATTACK:
			_update_strike()
		STATE.TAKEHIT, STATE.RECOVER:
			pass
		_:
			if !is_on_floor():
				currentState = STATE.FALL
			elif !is_inChaseArea:
				currentState = STATE.IDLE
			elif attack_range.overlaps_body(player):
				currentState = STATE.ATTACK
			else:
				currentState = STATE.CHASE
	move_and_slide()

func _on_animation_finished(clip: StringName):
	match clip:
		&"attack1", &"attack2", &"attack3", &"hit":
			currentState = STATE.RECOVER
		&"recover":
			currentState = STATE.IDLE
		&"death":
			Events.emit_signal("bossDefeated")
			Events.emit_signal("mobDeath", self)

func idle():
	velocity.x = 0
	animPlayer.play("idle")

func chase():
	direction = (player.global_position - global_position).normalized()
	velocity.x = direction.x * SPEED
	animPlayer.play("run")
	if direction.x > 0 && animSprite.is_flipped_h():
		animSprite.flip_h = false
		$AttackDirection.scale.x = 1
	elif direction.x < 0 && !animSprite.is_flipped_h():
		animSprite.flip_h = true
		$AttackDirection.scale.x = -1
	
	if !groundDetector.has_overlapping_bodies() || is_on_wall():
		if !jumpBlock.has_overlapping_bodies():
			currentState = STATE.JUMP

func attack():
	velocity.x = 0
	var strike = ATTACKS[next_attack]
	next_attack = (next_attack + 1) % ATTACKS.size()
	hit_landed = false
	strike_zone = strike.zone
	var start := strike_zone.position
	var end := strike_zone.end
	hit_shape.polygon = PackedVector2Array([start, Vector2(end.x, start.y), end, Vector2(start.x, end.y)])
	animPlayer.play(strike.clip)
	queue_redraw()

func _update_strike():
	if animSprite.frame < STRIKE_FRAME:
		queue_redraw()
		return
	if animSprite.frame > STRIKE_FRAME:
		hit_shape.disabled = true
		return
	if !hit_shape.disabled:
		return
	hit_shape.disabled = false
	queue_redraw()
	var randStream = AudioStreamRandomizer.new()
	randStream.add_stream(0, soundSword0)
	randStream.add_stream(1, soundSword1)
	randStream.add_stream(2, soundSword2)
	randStream.random_pitch = 1.2
	$Sounds.stream = randStream
	$Sounds.play()

func _draw():
	if currentState != STATE.ATTACK || animSprite.frame >= STRIKE_FRAME:
		return
	# Mark both edges of the wide sweep, so the warning also works without colour.
	draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if animSprite.flip_h else 1, 1))
	var pulse := 0.6 + 0.3 * sin(animPlayer.current_animation_position * 24)
	var heights := [strike_zone.get_center().y]
	if strike_zone.size.y > 50:
		heights = [strike_zone.position.y + 8, strike_zone.end.y - 8]
	for height in heights:
		var start := Vector2(strike_zone.position.x, height)
		var end := Vector2(strike_zone.end.x, height)
		draw_line(start, end, Color(0.65, 0.12, 0.04, pulse), 7)
		draw_line(start, end, Color(1.0, 0.83, 0.42, pulse), 3)

func fall():
	animPlayer.play("fall")
	if is_inChaseArea:
		velocity.x = direction.x * SPEED

func jump():
	velocity.y += JUMP_VELOCITY
	animPlayer.play("jump")

func hpCheckSubtract(receivedDamage):
	if !is_alive:
		return
	hit_shape.set_deferred("disabled", true)
	queue_redraw()
	health -= receivedDamage
	if health <= 0:
		currentState = STATE.DEATH
	else:
		currentState = STATE.TAKEHIT

func _on_detector_body_entered(_body):
	is_inChaseArea = true

func _on_detector_body_exited(_body):
	is_inChaseArea = false

func takeHit():
	velocity.x = 0
	animPlayer.play("hit")

func recover():
	hit_shape.disabled = true
	queue_redraw()
	animPlayer.play("recover", -1, 1.5 if hit_landed else 1.0)

func death():
	is_alive = false
	Global.gate_knight_defeated = true
	Global.combat_progress.award_xp("castle/gate_knight", Global.combat_progress.GATE_KNIGHT_XP)
	$Sounds.stream = soundDeath
	$Sounds.play()
	animPlayer.play("death")

func _on_hurt_box_body_entered(_body):
	hpCheckSubtract(15)

func _on_hit_box_area_entered(_area):
	if currentState != STATE.ATTACK || hit_landed || hit_shape.disabled:
		return
	hit_landed = true
	Events.emit_signal("enemyAttack", damage)

func _on_take_hit(playerDamage, area):
	if area == $AttackDirection/DamageBox/HurtBox:
		hpCheckSubtract(playerDamage)

func saveData():
	var saveDict = {
		"filename" : get_scene_file_path(),
		"parent" : get_parent().get_path(),
		"pos_x" : position.x,
		"pos_y" : position.y,
		"health" : health,
		"is_inChaseArea": is_inChaseArea,
		"direction": direction,
		"is_alive" : is_alive
	}
	return saveDict
