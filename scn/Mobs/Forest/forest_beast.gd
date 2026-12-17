extends Node2D

enum Kind { WOLF, SPIDER }
enum Phase { WATCH, WARN, LUNGE, RECOVER, CLIMB, HURT, DEAD }

const WOLF = preload("res://scn/Mobs/Forest/wolf.gd")
const SPIDER = preload("res://scn/Mobs/Forest/spider.gd")
const RUSTLE = preload("res://assets/sounds/GRASS - Pre Jump 8.wav")
const SWISH = preload("res://assets/sounds/woosh 2.wav")
const IMPACT = preload("res://assets/sounds/BloodSound1.wav")
const SILK_HEIGHT = 218.0

@export var kind := Kind.WOLF
var phase := Phase.WATCH
var facing := -1.0
var hp: int
var clock := 0.0
var elapsed := 0.0
var duration := 1.0
var running := false
var landed_hit := false
var source: Vector2
var target: Vector2
var bounds: Vector2
var art: Node2D
@onready var level = get_parent().get_parent()
@onready var home := position

func _ready():
	if Global.forest_cleared.has(str(name)):
		set_physics_process(false)
		queue_free()
		return
	Events.playerAttack.connect(_on_player_attack)
	if kind == Kind.SPIDER:
		hp = 60
		position.y -= SILK_HEIGHT
		$Hurt/Shape.shape.size = Vector2(80, 72)
		$Strike/Shape.shape.size = Vector2(86, 56)
		$Strike.position = Vector2(0, -29)
		art = SPIDER.new()
	else:
		hp = 90
		art = WOLF.new()
	for i in level.TRAIL.size() - 1:
		if level.TRAIL[i].x <= home.x && home.x < level.TRAIL[i + 1].x:
			bounds = Vector2(level.TRAIL[i].x + 64, level.TRAIL[i + 1].x - 64)
			break
	add_child(art)

func _physics_process(delta):
	var player = level.player
	if !is_instance_valid(player) || level.leaving || player.currentHealth <= 0:
		return
	var dx: float = player.position.x - position.x
	if phase == Phase.WATCH && absf(dx) > 800:
		return
	clock += delta
	elapsed += delta
	var t := progress()
	match phase:
		Phase.WATCH:
			_watch(dx, player.position, delta)
		Phase.WARN:
			if t >= 1.0:
				_change(Phase.LUNGE, 0.33 if kind == Kind.SPIDER else 0.39)
				landed_hit = false
				_sound(SWISH, 1.55 if kind == Kind.SPIDER else 0.85)
		Phase.LUNGE:
			if kind == Kind.SPIDER:
				position = source.lerp(target, t * t)
			else:
				position = source.lerp(target, t) + Vector2.UP * (4 * t * (1 - t) * 40)
			# Query the actual player hurt box, including crouching and invulnerability.
			if !landed_hit && (kind == Kind.WOLF || t > 0.62) && $Strike.has_overlapping_areas():
				landed_hit = true
				Events.enemyAttack.emit(14 if kind == Kind.SPIDER else 18)
			if t >= 1.0:
				_change(Phase.RECOVER, 1.35 if kind == Kind.SPIDER else 0.88)
		Phase.RECOVER, Phase.HURT:
			if phase == Phase.HURT:
				position = source.lerp(target, smoothstep(0, 0.7, t))
			if t >= 1.0:
				if kind == Kind.SPIDER:
					_change(Phase.CLIMB, 0.82)
				else:
					_change(Phase.WATCH)
		Phase.CLIMB:
			position = source.lerp(home + Vector2.UP * SILK_HEIGHT, smoothstep(0, 1, t))
			if t >= 1.0:
				_change(Phase.WATCH)
		Phase.DEAD:
			position.y = lerpf(source.y, home.y, t * t)
			modulate.a = 1.0 - t * t
			if t >= 1.0:
				queue_free()
	art.queue_redraw()

func _watch(dx: float, player: Vector2, delta: float):
	var in_reach := player.y <= home.y + 10 && player.x > bounds.x - 64 && player.x < bounds.y + 64
	running = false
	if kind == Kind.SPIDER:
		position.y = home.y - SILK_HEIGHT + 5.0 * sin(clock * 2.4)
		if in_reach && absf(dx) < 280:
			target = Vector2(clampf(player.x, bounds.x, bounds.y), home.y)
			_change(Phase.WARN, 0.64)
			_sound(RUSTLE, 1.65)
		return
	if in_reach && absf(dx) < 540:
		facing = signf(dx) if absf(dx) > 1 else facing
		if absf(dx) < 256:
			target = Vector2(clampf(player.x + facing * 72, bounds.x, bounds.y), home.y)
			$Strike.position.x = facing * 52
			_change(Phase.WARN, 0.54)
			_sound(RUSTLE, 0.70)
		else:
			running = true
			position.x += facing * 202 * delta
	elif absf(home.x - position.x) > 4:
		running = true
		facing = signf(home.x - position.x)
		position.x = move_toward(position.x, home.x, delta * 115)

func _change(next: Phase, length := 1.0):
	phase = next
	source = position
	elapsed = 0.0
	duration = length
	running = false

func progress() -> float:
	return minf(1, elapsed / duration)

func _on_player_attack(damage, area):
	if area != $Hurt || phase == Phase.DEAD:
		return
	hp -= damage
	_sound(IMPACT, 1.35 if kind == Kind.SPIDER else 0.9)
	if hp <= 0:
		Global.forest_cleared[str(name)] = true
		Global.combat_progress.award_xp("black_pine/" + str(name), Global.combat_progress.FOREST_ENEMY_XP)
		$Hurt.set_deferred("monitorable", false)
		_change(Phase.DEAD, 0.43)
	else:
		_change(Phase.HURT, 0.85 if kind == Kind.SPIDER else 0.34)
		var knock := signf(position.x - level.player.position.x) * 36
		target = Vector2(clampf(position.x + knock, bounds.x, bounds.y), home.y)

func _sound(stream: AudioStream, pitch: float):
	$Sound.stream = stream
	$Sound.pitch_scale = pitch
	$Sound.play()
