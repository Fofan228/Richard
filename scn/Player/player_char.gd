extends CharacterBody2D

enum STATE {
	IDLE,
	MOVE,
	DEATH,
	CROUCH,
	CROUCHWALK,
	CROUCHATTACK,
	JUMP,
	FALL,
	ATTACK1,
	ATTACK2,
	TAKEHIT,
	CLIMB,
	THROW,
	HEAVY_CHARGE,
	HEAVY_STRIKE,
	BACKSTEP
}
const SPEED = 400.0
const JUMP_VELOCITY_STEP = -25
const gravity = 980
const SKILL_PANEL = preload("res://scn/UI/combat_progress_panel.gd")
const MOTION_FX = preload("res://scn/Player/combat_motion_fx.gd")
const CIRCULAR_EFFECT = preload("res://scn/Player/circular_strike_effect.gd")
const CIRCULAR_RADIUS = 128.0
const CIRCULAR_DAMAGE = 65
const CIRCULAR_COOLDOWN = 2.2
const COMBO_BUFFER_START := 0.055
const FOLLOWUP_DAMAGE := 38
const HEAVY_DAMAGE := 82
const HEAVY_CHARGE_MIN := 0.36
const HEAVY_CHARGE_MAX := 0.72
const BACKSTEP_SPEED := 575.0
const BACKSTEP_DURATION := 0.21
const BACKSTEP_COOLDOWN := 0.85
var circular_cooldown := 0.0
var _swing_clip := &""
var _swing_started_on_ground := false
var _queue_followup := false
var _special_targets := {}
var _charge_time := 0.0
var _backstep_time := 0.0
var _backstep_cooldown := 0.0
var _backstep_direction := 0.0
var _charge_cue_played := false
var _skills_panel: CanvasLayer

var jumpPower = 0
var jumpTimer = 0.0
var jumpTimerMax = 0.2
var is_jumping = false
var is_climbing = false
var speedCoef = 1
var _applied_vitality := 0
var maxHealth = 80
var currentHealth = maxHealth
var damage = 50
var currentState = STATE.IDLE
var is_cooldown = false
var numOfAttacksInAir = 0
var oneWayLayer = 10
var posBeforeFall = 0

const standingCollShape = preload("res://resources/player_standingCollisionShape.tres")
const crouchingCollShape = preload("res://resources/player_crouchingCollisionShape.tres")
const standingHurtBox = preload("res://resources/player_hurtBoxStanding.tres")
const crouchingHurtBox = preload("res://resources/player_hurtBoxCrouching.tres")

const soundJump0 = preload("res://assets/sounds/Stone Jump.wav")
const soundJump1 = preload("res://assets/sounds/Stone Chain Jump.wav")
const soundLand = preload("res://assets/sounds/land in grass 10.wav")
const soundSwing = preload("res://assets/sounds/swordswing.wav")
const swordHit = preload("res://assets/sounds/Sword Impact Hit 3.wav")
const soundHurt = preload("res://assets/sounds/ArmorSound.wav")
const soundHealing = preload("res://assets/sounds/HealPotion.wav")
const soundMaxHealth = preload("res://assets/sounds/MaxHealthPotion.wav")

@onready var collShape = $CollisionShape2D
@onready var hurtBox = $AttackDirection/DamageBox/HurtBox/CollisionShape2D
@onready var animSprite = $AnimatedSprite2D
@onready var animPlayer = $AnimationPlayer
@onready var crouchingRayCasts = $CrouchingRayCasts
@onready var groundRayCast = $AttackDirection/GroundRayCast

func _ready():
	add_to_group("Persist")
	_skills_panel = SKILL_PANEL.new()
	add_child(_skills_panel)
	animPlayer.animation_finished.connect(_on_swing_finished)
	position = Global.playerCurrentPosition
	maxHealth = Global.playerMaxHealth
	_applied_vitality = Global.combat_progress.bonus_health()
	Global.combat_progress.changed.connect(_apply_vitality)
	currentHealth = Global.playerCurrentHealth
	changeHorizontalPos(Global.playerDirection)
	Events.connect("enemyAttack", Callable(self, "_on_take_hit"))
	Events.connect("healthPotionPicked", Callable(self, "_on_pick_health_potion"))
	Events.connect("maxHealthPotionPicked", Callable(self, "_on_pick_max_health_potion"))

# delta - moment of time
func _physics_process(delta):
	circular_cooldown = maxf(0.0, circular_cooldown - delta)
	_backstep_cooldown = maxf(0.0, _backstep_cooldown - delta)
	if _can_start_ground_skill() && Input.is_action_just_pressed("circular_strike") && Global.combat_progress.circular_strike_learned && circular_cooldown == 0.0:
		_circular_strike()
		move_and_slide()
		return
	if _can_start_ground_skill() && Input.is_action_just_pressed("heavy_strike") && Global.combat_progress.heavy_strike_learned:
		_start_heavy_charge()
	elif _can_start_ground_skill(false) && Input.is_action_just_pressed("backstep") && Global.combat_progress.backstep_learned && _backstep_cooldown <= 0.0:
		_start_backstep()
	var direction = Input.get_axis("left", "right")
	var recall = Global.gate_knight_defeated && Global.is_axeThrown && Input.is_action_just_pressed("throw")
	match int(currentState):
		STATE.IDLE:
			idle()
		STATE.MOVE:
			move(direction)
		STATE.DEATH:
			death()
		STATE.CROUCH:
			crouch()
		STATE.CROUCHWALK:
			crouchWalk(direction)
		STATE.CROUCHATTACK:
			crouchAttack()
		STATE.JUMP:
			jump(direction, delta)
		STATE.FALL:
			fall(direction, delta)
		STATE.ATTACK1:
			attack()
		STATE.ATTACK2, STATE.HEAVY_STRIKE:
			_ground_special_attack()
		STATE.HEAVY_CHARGE:
			_heavy_charge(delta)
		STATE.BACKSTEP:
			_backstep(delta)
		STATE.TAKEHIT:
			takeHit()
		STATE.CLIMB:
			climb()
		STATE.THROW:
			throw()
	
	# Consume the press after the state update so recall cannot trigger another throw.
	if recall:
		Events.recall_axe.emit()
	move_and_slide()

func _circular_strike():
	circular_cooldown = CIRCULAR_COOLDOWN
	velocity.x = 0.0
	setOnCooldown()
	var shape := CircleShape2D.new()
	shape.radius = CIRCULAR_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = 16
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var seen := {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var area := hit["collider"] as Area2D
		if is_instance_valid(area) && !seen.has(area):
			var wall := PhysicsRayQueryParameters2D.create(global_position, area.global_position, 1)
			if !get_world_2d().direct_space_state.intersect_ray(wall).is_empty():
				continue
			seen[area] = true
			Events.playerAttack.emit(CIRCULAR_DAMAGE + Global.combat_progress.bonus_damage(), area)
	var effect := CIRCULAR_EFFECT.new()
	effect.z_index = 7
	add_child(effect)

func idle():
	if !is_on_floor() && !groundRayCast.is_colliding():
		posBeforeFall = position.y
		currentState = STATE.FALL
	else:
		if collShape.shape != standingCollShape:
			changeCollision()
		
		animPlayer.play("idle")
		jumpTimer = 0
		is_jumping = false
		velocity.x = move_toward(velocity.x, 0, SPEED)
		numOfAttacksInAir = 1
		if (Input.is_anything_pressed() 
			|| (Input.is_anything_pressed() && !Input.is_action_pressed("left") && !Input.is_action_pressed("right"))):
			currentState = STATE.MOVE
		
		if Input.is_action_just_pressed("jump"):
			currentState = STATE.JUMP
		
		if Input.is_action_just_pressed("throw") && Global.is_axePicked && !is_cooldown:
			currentState = STATE.THROW
		
		if Input.is_action_just_pressed("crouch"):
			animPlayer.play("startCrouch")
			currentState = STATE.CROUCH
		
		if _attack_pressed() && !is_cooldown:
			currentState = STATE.ATTACK1
		
		if is_climbing && Input.is_action_just_pressed("jump"):
			currentState = STATE.CLIMB

func move(direction):
	if is_on_floor():
		velocity.y = 0
	
	if !is_on_floor() && !groundRayCast.is_colliding():
		posBeforeFall = position.y
		currentState = STATE.FALL
	else:
		changeHorizontalPos(direction)
		if Input.is_action_just_pressed("jump"):
			currentState = STATE.JUMP
		
		if Input.is_action_just_pressed("crouch"):
			currentState = STATE.CROUCH
		
		if Input.is_action_just_pressed("throw") && Global.is_axePicked && !is_cooldown:
			currentState = STATE.THROW
		
		if _attack_pressed() && !is_cooldown:
			if $Sounds.playing == false:
				$Sounds.playing = false
			currentState = STATE.ATTACK1
		
		if is_climbing && Input.is_action_just_pressed("jump"):
			currentState = STATE.CLIMB

func applyJumpForce(power):
	if power >= -540:
		velocity.y = power

func jump(direction, delta):
	changeHorizontalPos(direction)
	if is_on_floor() && !is_jumping:
		jumpPower = -300
		jumpTimer = 0.0
		is_jumping = true
		animPlayer.play("jump")
		var randStream = AudioStreamRandomizer.new()
		randStream.add_stream(0, soundJump0)
		randStream.add_stream(1, soundJump1)
		$Sounds.stream = randStream
		$Sounds.play()
	elif is_on_floor() || groundRayCast.is_colliding():
		currentState = STATE.IDLE
	
	if Input.is_action_pressed("jump") && is_jumping && jumpTimer < jumpTimerMax:
		jumpPower += JUMP_VELOCITY_STEP
		applyJumpForce(jumpPower)
	
	if is_climbing && Input.is_action_just_pressed("jump"):
		currentState = STATE.CLIMB
	
	if !is_on_floor() && !groundRayCast.is_colliding():
		jumpTimer += delta
	
	if !is_on_floor() && !groundRayCast.is_colliding() && jumpTimer >= jumpTimerMax:
		velocity.y += gravity * delta * 2
	
	if _attack_pressed() && !is_cooldown:
		numOfAttacksInAir -= 1
		currentState = STATE.ATTACK1
	
	if velocity.y > 0:
		posBeforeFall = position.y
		currentState = STATE.FALL

func fall(direction, delta):
	if !is_on_floor() && !groundRayCast.is_colliding():
		animPlayer.play("fall")
		velocity.y += gravity * delta * 1.5
		changeHorizontalPos(direction)
		if _attack_pressed() && !is_cooldown:
			numOfAttacksInAir -= 1
			currentState = STATE.ATTACK1
		
		if is_climbing && Input.is_action_just_pressed("jump"):
			currentState = STATE.CLIMB
	else:
		if posBeforeFall - position.y < -500:
			var fallDamage = 10
			if posBeforeFall - position.y < -750:
				fallDamage = 20
			if posBeforeFall - position.y < -1000:
				fallDamage = 100
			
			_on_take_hit(fallDamage)
		else:
			var randStream = AudioStreamRandomizer.new()
			randStream.add_stream(0, soundLand)
			randStream.random_pitch = 2
			$Sounds.stream = randStream
			$Sounds.play()
			currentState = STATE.IDLE

func crouch():
	if collShape.shape != crouchingCollShape:
		changeCollision()
	
	speedCoef = 0.5
	if !is_on_floor():
		speedCoef = 1
		posBeforeFall = position.y
		currentState = STATE.FALL
	else:
		if (!Input.is_anything_pressed() || (Input.is_action_pressed("left") && Input.is_action_pressed("right")) 
			|| (Input.is_anything_pressed() && !Input.is_action_pressed("left") && !Input.is_action_pressed("right"))):
			animPlayer.play("crouch")
		else:
			currentState = STATE.CROUCHWALK
		
		if Input.is_action_just_pressed("crouch"):
			if checkForUpCollision() == false:
				animPlayer.play("endCrouch")
				speedCoef = 1
				currentState = STATE.IDLE
		
		if Input.is_action_just_pressed("jump"):
			if checkForUpCollision() == false:
				animPlayer.play("endCrouch")
				speedCoef = 1
				currentState = STATE.IDLE
		
		if Input.is_action_just_pressed("left") || Input.is_action_just_pressed("right"):
			currentState = STATE.CROUCHWALK
		
		if _attack_pressed() && !is_cooldown:
			currentState = STATE.CROUCHATTACK

func crouchWalk(direction):
	if !is_on_floor():
		speedCoef = 1
		changeCollision()
		posBeforeFall = position.y
		currentState = STATE.FALL
	else:
		changeHorizontalPos(direction)
		if Input.is_action_just_pressed("jump"):
			if checkForUpCollision() == false:
				speedCoef = 1
				changeCollision()
				currentState = STATE.JUMP
		
		if Input.is_action_just_pressed("crouch"):
			if checkForUpCollision() == false:
				animPlayer.play("endCrouch")
				speedCoef = 1
				changeCollision()
				currentState = STATE.MOVE
		
		if _attack_pressed() && !is_cooldown:
			currentState = STATE.CROUCHATTACK

func crouchAttack():
	if animPlayer.current_animation != "crouchAttack":
		var randStream = AudioStreamRandomizer.new()
		randStream.add_stream(0, soundSwing)
		randStream.random_pitch = 2
		$Sounds.stream = randStream
		$Sounds.play()
		
	animPlayer.play("crouchAttack")
	velocity.x = 0
	await animPlayer.animation_finished
	setOnCooldown()
	if Input.is_action_pressed("left") || Input.is_action_pressed("right"):
		currentState = STATE.CROUCHWALK
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		currentState = STATE.CROUCH

func _can_start_ground_skill(require_attack_ready := true) -> bool:
	return !_skills_panel.is_open() && is_on_floor() && currentState in [STATE.IDLE, STATE.MOVE] && (!require_attack_ready || !is_cooldown)

func _start_heavy_charge():
	_charge_time = 0.0
	_charge_cue_played = false
	currentState = STATE.HEAVY_CHARGE
	animPlayer.play(&"heavyCharge")
	_combat_motion_cue(&"charge_start")

func _heavy_charge(delta: float):
	velocity.x = 0
	# A charged move does not persist through terrain drops or the perk menu.
	if !is_on_floor() || _skills_panel.is_open():
		_cancel_swing()
		currentState = STATE.IDLE if is_on_floor() else STATE.FALL
		return
	if Input.is_action_pressed("heavy_strike"):
		_charge_time += delta
		if !_charge_cue_played && _charge_time >= HEAVY_CHARGE_MIN:
			_charge_cue_played = true
			_combat_motion_cue(&"charge_ready")
		if _charge_time < HEAVY_CHARGE_MAX:
			return
	if _charge_time < HEAVY_CHARGE_MIN:
		_cancel_swing()
		currentState = STATE.IDLE
		return
	_swing_started_on_ground = true
	_special_targets.clear()
	currentState = STATE.HEAVY_STRIKE
	_start_swing(&"heavyStrike", $ParallelSFX)

func _start_backstep():
	currentState = STATE.BACKSTEP
	_backstep_time = BACKSTEP_DURATION
	_backstep_cooldown = BACKSTEP_COOLDOWN
	_backstep_direction = 1.0 if animSprite.flip_h else -1.0
	animPlayer.play(&"backstep")

func _backstep(delta: float):
	var blocked := is_on_wall() && get_wall_normal().x * _backstep_direction < -0.1
	if !is_on_floor() || blocked || _backstep_time <= 0.0:
		if is_on_floor():
			_combat_motion_cue(&"step_brake")
		_cancel_swing()
		velocity.x = 0.0
		posBeforeFall = position.y
		currentState = STATE.IDLE if is_on_floor() else STATE.FALL
		return
	velocity.x = _backstep_direction * BACKSTEP_SPEED * lerpf(0.45, 1.0, _backstep_time / BACKSTEP_DURATION)
	_backstep_time -= delta

func _attack_pressed() -> bool:
	return !_skills_panel.is_open() && Input.is_action_just_pressed("attack")

func _start_swing(clip: StringName, audio: AudioStreamPlayer):
	_swing_clip = clip
	if clip == &"attack1":
		_play_swing_sound(audio, 2.0)
	animPlayer.play(clip)

func _play_swing_sound(audio: AudioStreamPlayer, variation: float):
	var swing := AudioStreamRandomizer.new()
	swing.add_stream(0, soundSwing)
	swing.random_pitch = variation
	audio.stream = swing
	audio.play()

func attack():
	if _swing_clip == &"":
		_swing_started_on_ground = is_on_floor()
		_queue_followup = false
		if !_swing_started_on_ground && numOfAttacksInAir < 0:
			currentState = STATE.FALL
			return
		_start_swing(&"attack1", $ParallelSFX if _swing_started_on_ground else $Sounds)
	elif _swing_started_on_ground && is_on_floor() && Global.combat_progress.double_strike_learned && !_queue_followup && _attack_pressed() && animPlayer.current_animation_position >= COMBO_BUFFER_START:
		_queue_followup = true
		_combat_motion_cue(&"combo_buffer")
	velocity.x = 0
	if !_swing_started_on_ground && !is_on_floor():
		velocity.y = -40

func _ground_special_attack():
	velocity.x = 0
	if !is_on_floor():
		_cancel_swing()
		setOnCooldown()
		currentState = STATE.FALL

func _on_swing_finished(clip: StringName):
	if _swing_clip != clip || !(currentState in [STATE.ATTACK1, STATE.ATTACK2, STATE.HEAVY_STRIKE]):
		return
	if clip == &"attack1" && _queue_followup && is_on_floor() && !_skills_panel.is_open():
		_queue_followup = false
		_special_targets.clear()
		currentState = STATE.ATTACK2
		_start_swing(&"attack2", $ParallelSFX)
		return
	_finish_swing()

func _finish_swing():
	var ground_swing := _swing_started_on_ground
	_cancel_swing()
	if ground_swing:
		setOnCooldown()
	if !is_on_floor():
		currentState = STATE.FALL
	elif Input.is_action_pressed("left") || Input.is_action_pressed("right"):
		currentState = STATE.MOVE
	else:
		currentState = STATE.IDLE

func _cancel_swing():
	if animPlayer.current_animation in [&"attack2", &"heavyCharge", &"heavyStrike", &"backstep"]:
		# Stop writing pose offsets before restoring the neutral sprite.
		animPlayer.stop(true)
	animSprite.offset = Vector2.ZERO
	if _swing_clip != &"":
		$AttackDirection/DamageBox/HitBox/CollisionPolygon2D.set_deferred("disabled", true)
	_swing_clip = &""
	_queue_followup = false
	_charge_time = 0.0
	_special_targets.clear()

func _combat_motion_cue(cue: StringName):
	# Stale deferred animation callbacks must not fire after an interruption.
	match cue:
		&"combo_swing":
			if currentState != STATE.ATTACK2 || _swing_clip != &"attack2":
				return
		&"heavy_swing":
			if currentState != STATE.HEAVY_STRIKE || _swing_clip != &"heavyStrike":
				return
		&"step_push":
			if currentState != STATE.BACKSTEP:
				return
	if cue in [&"combo_swing", &"heavy_swing"]:
		_play_swing_sound($ParallelSFX, 1.12)
	var forward := -1.0 if animSprite.flip_h else 1.0
	var anchor := global_position
	match cue:
		&"charge_start", &"charge_ready":
			anchor += Vector2(-32.0 * forward, -75)
		&"combo_buffer":
			anchor += Vector2(42.0 * forward, -28)
		&"combo_swing", &"heavy_swing":
			anchor += Vector2(10.0 * forward, -15.0)
		&"step_push", &"step_brake":
			anchor += Vector2(0, 27.0)
	_spawn_combat_fx(cue, anchor, forward, cue == &"step_push")

func _spawn_combat_fx(cue: StringName, anchor: Vector2, forward: float, afterimage := false):
	var level := get_tree().current_scene as Node2D
	if !is_instance_valid(level) || !level.is_ancestor_of(self):
		return
	var fx := MOTION_FX.new()
	fx.configure(cue, forward)
	fx.position = level.to_local(anchor)
	if afterimage:
		fx.set_ghost(animSprite, level.to_local(animSprite.global_position) - fx.position)
	# Impacts can be requested while the physics server is flushing area signals.
	level.add_child.call_deferred(fx)

func takeHit():
	if animPlayer.current_animation != "hit":
		var randStream = AudioStreamRandomizer.new()
		randStream.add_stream(0, soundHurt)
		randStream.random_pitch = 1.5
		$ParallelSFX.stream = randStream
		$ParallelSFX.play()
	
	velocity.x = 0
	velocity.y = 0
	if checkForUpCollision() == false:
		animPlayer.play("hit")
		await animPlayer.animation_finished
		currentState = STATE.IDLE
	else:
		currentState = STATE.CROUCH

func death():
	if animPlayer.current_animation != "death":
		var randStream = AudioStreamRandomizer.new()
		randStream.add_stream(0, soundHurt)
		randStream.random_pitch = 1.5
		$ParallelSFX.stream = randStream
		$ParallelSFX.play()
		velocity.x = 0
		velocity.y = 100
		animPlayer.play("death")
		await animPlayer.animation_finished
		Events.emit_signal("playerDeath")
		set_physics_process(false)

func changeHorizontalPos(direction):
	if direction:
		velocity.x = direction * SPEED * speedCoef
		if velocity.y == 0 && Input.is_action_just_pressed("crouch"):
			velocity.x = move_toward(velocity.x, 0, SPEED)
			currentState = STATE.CROUCH
		elif (velocity.y == 0 && Input.is_action_just_pressed("crouch") && 
			(Input.is_action_pressed("left") || Input.is_action_pressed("right"))):
			currentState = STATE.CROUCHWALK
		
		if  groundRayCast.is_colliding() || (currentState == STATE.MOVE && velocity.y == 0):
			animPlayer.play("run")
		
		if currentState == STATE.CROUCHWALK && velocity.y == 0:
			animPlayer.play("crouchWalk")
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		if currentState == STATE.MOVE && velocity.y == 0:
			currentState = STATE.IDLE
			
		if currentState == STATE.CROUCHWALK && velocity.y == 0:
			currentState = STATE.CROUCH
	
	# mirroring character sprite horisontal in different direction
	if direction == 1 && animSprite.is_flipped_h():
		animSprite.flip_h = false
		$AttackDirection.scale.x = 1
	elif direction == -1 && !animSprite.is_flipped_h():
		animSprite.flip_h = true
		$AttackDirection.scale.x = -1

func climb():
	animPlayer.play("idle")
	if !is_on_floor():
		animPlayer.play("hang")
	
	if is_climbing:
		velocity.y = 0
		velocity.x = 0
		if Input.is_action_pressed("jump"):
			velocity.y = -SPEED
		elif Input.is_action_pressed("crouch"):
			velocity.y = SPEED
		elif Input.is_action_pressed("left") || Input.is_action_pressed("right"):
			is_climbing = false
			$AttackDirection/LadderDetector/CollisionShape2D.disabled = true
			await get_tree().create_timer(0.2).timeout
			$AttackDirection/LadderDetector/CollisionShape2D.disabled = false
	elif !is_on_floor():
		posBeforeFall = position.y
		currentState = STATE.FALL
	
	if is_climbing && is_on_floor() && Input.is_anything_pressed() && !Input.is_action_pressed("jump"):
		currentState = STATE.IDLE

func throw():
	if !is_on_floor():
		posBeforeFall = position.y
		currentState = STATE.FALL
	else:
		animPlayer.play("throwAxe")
		velocity.x = 0
		await animPlayer.animation_finished
		setOnCooldown()
		currentState = STATE.IDLE

func changeCollision():
	if collShape.shape == crouchingCollShape:
		collShape.shape = standingCollShape
		collShape.position.y = 0
		hurtBox.shape = standingHurtBox
		hurtBox.position.y = 0
	else:
		collShape.shape = crouchingCollShape
		collShape.position.y = 5.5
		hurtBox.shape = crouchingHurtBox
		hurtBox.position.y = 5.333
	
	return

# calls when playing throw animation
func emitThrowSignal():
	var direction
	if animSprite.is_flipped_h():
		direction = -1
	else:
		direction = 1
	
	Global.is_axePicked = false
	Global.is_axeThrown = true
	Events.emit_signal("throwAxe", direction)

# cooldown between attacks
func setOnCooldown():
	is_cooldown = true
	await get_tree().create_timer(Global.combat_progress.attack_cooldown()).timeout
	is_cooldown = false

# invulnerability after take damage
func getInvulnerable():
	$"AttackDirection/DamageBox/HurtBox/CollisionShape2D".disabled = true
	await get_tree().create_timer(1.5).timeout
	$"AttackDirection/DamageBox/HurtBox/CollisionShape2D".disabled = false

func hpCheckSubtract(enemyDamage):
	_cancel_swing()
	currentHealth -= enemyDamage
	if currentHealth <= 0:
		currentHealth = 0
		Events.emit_signal("healthChanged", currentHealth)
		currentState = STATE.DEATH
	else:
		Events.emit_signal("healthChanged", currentHealth)
		currentState = STATE.TAKEHIT

func checkForUpCollision():
	for rayCast in crouchingRayCasts.get_children():
		if rayCast.is_colliding():
			return true
	
	return false

func _on_hit_box_area_entered(area):
	if _swing_clip == &"":
		return
	var base_damage: int = damage
	if _swing_clip in [&"attack2", &"heavyStrike"]:
		var id: int = area.get_instance_id()
		if _special_targets.has(id):
			return
		_special_targets[id] = true
		base_damage = FOLLOWUP_DAMAGE if _swing_clip == &"attack2" else HEAVY_DAMAGE
		var forward := -1.0 if animSprite.flip_h else 1.0
		_spawn_combat_fx(&"impact_light" if _swing_clip == &"attack2" else &"impact_heavy",
			Vector2(clampf(area.global_position.x, global_position.x - 137, global_position.x + 137),
				clampf(area.global_position.y, global_position.y - 78, global_position.y + 13)), forward)
	var randStream = AudioStreamRandomizer.new()
	randStream.add_stream(0, swordHit)
	randStream.random_pitch = 2
	$Sounds.stream = randStream
	$Sounds.play()
	Events.emit_signal("playerAttack", base_damage + Global.combat_progress.bonus_damage(), area)

func _on_crouch_hit_box_area_entered(area):
	var randStream = AudioStreamRandomizer.new()
	randStream.add_stream(0, swordHit)
	randStream.random_pitch = 2
	$Sounds.stream = randStream
	$Sounds.play()
	Events.emit_signal("playerAttack", damage + Global.combat_progress.bonus_damage(), area)

func _on_ladder_detector_body_entered(_body):
	if is_climbing == false:
		is_climbing = true

func _on_ladder_detector_body_exited(_body):
	if is_climbing == true:
		is_climbing = false

# damage from traps
func _on_hurt_box_body_entered(_body):
	hpCheckSubtract(20)

# damage from mobs
func _on_take_hit(enemyDamage):
	velocity.x = 0
	speedCoef = 1
	hpCheckSubtract(enemyDamage)

# heal
func _on_pick_health_potion(healPoints):
	$ParallelSFX.stream = soundHealing
	$ParallelSFX.play()
	currentHealth += healPoints
	if currentHealth > maxHealth:
		currentHealth = maxHealth
	
	Events.emit_signal("healthChanged", currentHealth)

func _apply_vitality():
	var bonus: int = Global.combat_progress.bonus_health()
	var increase := bonus - _applied_vitality
	if increase <= 0:
		return
	_applied_vitality = bonus
	var level_node := get_tree().current_scene
	if is_instance_valid(level_node) && "maxHealthSpawn" in level_node:
		level_node.maxHealthSpawn += increase
	maxHealth += increase
	Global.playerMaxHealth = maxHealth
	get_node("/root/SceneTransition/PlayerUI/HealthBar").max_value = maxHealth
	Events.maxHealthChanged.emit(maxHealth)
	if currentHealth > 0:
		currentHealth = mini(currentHealth + increase, maxHealth)
		Events.healthChanged.emit(currentHealth)

func _on_pick_max_health_potion(healPoints):
	$ParallelSFX.stream = soundMaxHealth
	$ParallelSFX.play()
	maxHealth += healPoints
	Events.emit_signal("maxHealthChanged", maxHealth)

func _on_one_way_detector_body_entered(_body):
	set_collision_mask_value(oneWayLayer, true)

func _on_one_way_detector_body_exited(_body):
	set_collision_mask_value(oneWayLayer, false)

func _input(event):
	if event.is_action_released("jump") && is_jumping:
		jumpTimer = jumpTimerMax
	
	if (event.is_action_pressed("crouch") && is_on_floor() 
	&& (currentState == STATE.CROUCH || currentState == STATE.MOVE)):
		set_collision_mask_value(oneWayLayer, false)

func saveData():
	Global.playerDirection = -1 if animSprite.is_flipped_h() else 1
	var saveDict = {
		"filename" : get_scene_file_path(),
		"parent" : get_parent().get_path(),
		"pos_x" : position.x,
		"pos_y" : position.y,
		"currentHealth" : currentHealth,
		"currentState" : STATE.IDLE if currentState in [STATE.ATTACK1, STATE.ATTACK2, STATE.HEAVY_CHARGE, STATE.HEAVY_STRIKE, STATE.BACKSTEP] else currentState,
		"is_cooldown" : false,
		"velocity.x" : velocity.x,
		"velocity.y" : velocity.y,
		"numOfAttacksInAir" : numOfAttacksInAir
	}
	return saveDict
