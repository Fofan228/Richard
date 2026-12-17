extends CharacterBody2D

const SPEED = 1500.0
const FOOTHOLD = preload("res://scn/Items/axe_foothold.tscn")

var is_nearPlayer = false
var is_picked = Global.is_axePicked
var gravity = 980
var direction
var is_hitTheWall = false
var embedded := false
var was_thrown := false
var damage = 60

@onready var animSprite = get_node("AnimatedSprite2D")
@onready var animPlayer = get_node("AnimationPlayer")

const soundHit = preload("res://assets/sounds/Sword Impact Hit 1.wav")
const soundLand = preload("res://assets/sounds/land in grass 10.wav")

func _ready():
	$EquipLabel.text = InputMap.action_get_events("use")[0].as_text()[0] + " Взять"
	if is_picked:
		queue_free()
	elif Global.is_axeThrown:
		was_thrown = true
		Events.recall_axe.connect(_pick_up)

func _pick_up():
	Global.is_axeThrown = false
	Global.is_axePicked = true
	is_picked = true
	queue_free()

func _exit_tree():
	# A thrown axe is not packed with a level when the player leaves it.
	if was_thrown && !is_picked && Global.gate_knight_defeated:
		Global.is_axePicked = true
		Global.is_axeThrown = false

func _physics_process(delta):
	direction = Global.throwDirection
	
	if is_on_floor():
		is_hitTheWall = false
		if animPlayer.is_playing() && animPlayer.current_animation != "default":
			var randStream = AudioStreamRandomizer.new()
			randStream.add_stream(0, soundLand)
			randStream.random_pitch = 2
			$Sounds.stream = randStream
			$Sounds.play()
		
		animPlayer.play("default")
		velocity.y = 0
		velocity.x = 0
		if is_nearPlayer:
			$EquipLabel.visible = true
			if Input.is_action_just_pressed("use"):
				_pick_up()
				return
	
	if direction == 1 && !animSprite.is_flipped_h():
		animSprite.flip_h = true
	elif direction == -1 && animSprite.is_flipped_h():
		animSprite.flip_h = true
	
	if !is_on_floor() && !is_hitTheWall:
		animPlayer.play("flight")
		velocity.y += gravity * delta * 0.9
		velocity.x = direction * SPEED
	elif is_hitTheWall:
		animPlayer.play("fall")
	
	move_and_slide()
	if Global.gate_knight_defeated && was_thrown && !is_hitTheWall && is_on_wall():
		for i in get_slide_collision_count():
			var impact := get_slide_collision(i)
			if impact.get_normal().x * direction < -0.9 && impact.get_collider().is_in_group("axe_wood"):
				_embed(impact.get_position())
				break

func _embed(contact: Vector2):
	embedded = true
	set_physics_process(false)
	velocity = Vector2.ZERO
	animPlayer.stop()
	animSprite.hide()
	$EquipLabel.hide()
	$CollisionShape2D.disabled = true
	$HitArea.monitoring = false
	$WallDetector.monitoring = false
	var support = FOOTHOLD.instantiate()
	support.scale.x = direction
	add_child(support)
	support.global_position = contact
	$Sounds.stream = soundHit
	$Sounds.play()

# calls when playing fall animation
func fall():
	velocity.y = gravity * 0.7
	velocity.x = 0

func _on_pick_area_body_entered(_body):
	is_nearPlayer = true

func _on_pick_area_body_exited(_body):
	is_nearPlayer = false
	$EquipLabel.visible = false

func _on_wall_detector_body_entered(body):
	if embedded || (Global.gate_knight_defeated && was_thrown && body.is_in_group("axe_wood")):
		return
	is_hitTheWall = true
	animPlayer.play("fall")

func _on_hit_area_area_entered(area):
	if embedded:
		return
	is_hitTheWall = true
	animPlayer.play("fall")
	var randStream = AudioStreamRandomizer.new()
	randStream.add_stream(0, soundHit)
	randStream.random_pitch = 2
	$Sounds.stream = randStream
	$Sounds.play()
	Events.emit_signal("playerAttack", damage, area)
