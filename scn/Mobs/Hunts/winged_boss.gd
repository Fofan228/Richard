extends Node2D

enum Phase { IDLE, WARN, STRIKE, RECOVER, RISE, FALLEN }
const RUSTLE = preload("res://assets/sounds/woosh 2.wav")
const FIRE_COVER = [1250.0, 1770.0]
const STRIKE_WIDTH := 168.0
const HP_GRIFFIN := 250
const HP_WYVERN := 360
var wyvern := false
var phase := Phase.IDLE
var hp := HP_GRIFFIN
var max_hp := HP_GRIFFIN
var elapsed := 0.0
var duration := 0.5
var target: Vector2
var start: Vector2
var is_breath := false
var landed := false
var flash := 0.0
@onready var level = get_parent()
@onready var perch := position + Vector2.UP * 233.0

func _ready():
	max_hp = HP_WYVERN if wyvern else HP_GRIFFIN
	hp = max_hp
	position = perch
	$Hurt.monitorable = false
	Events.playerAttack.connect(_on_player_attack)
	$WingSound.stream = RUSTLE

func _physics_process(delta: float):
	if phase == Phase.FALLEN:
		elapsed += delta
		if elapsed >= duration:
			queue_free()
		queue_redraw()
		return
	var player = level.player
	if level.leaving || !is_instance_valid(player) || player.currentHealth <= 0:
		return
	if phase == Phase.IDLE && player.position.x < 970.0:
		return
	elapsed += delta
	flash = maxf(0.0, flash - delta)
	var t := minf(1.0, elapsed / duration)
	match phase:
		Phase.IDLE:
			position.y = perch.y + 7.0 * sin(elapsed * 8.0)
			if t >= 1.0:
				is_breath = wyvern && hp <= max_hp / 2.0
				target = Vector2(clampf(player.position.x, 1060.0, 2000.0), 0.0)
				if is_breath:
					target.x = 1530.0
				_enter(Phase.WARN, 1.12 if is_breath else 0.93)
				$WingSound.play()
		Phase.WARN:
			if t >= 1.0:
				landed = false
				_enter(Phase.STRIKE, 0.49 if is_breath else 0.37)
		Phase.STRIKE:
			if is_breath:
				if !landed && t >= 0.54:
					landed = true
					if _fire_can_hit(player):
						Events.enemyAttack.emit(32)
				if t >= 1.0:
					position = target
					_enter(Phase.RECOVER, 2.05)
			else:
				position = start.lerp(target, t * t)
				if t >= 1.0:
					_enter(Phase.RECOVER, 1.75)
		Phase.RECOVER:
			if !landed && elapsed > 0.055:
				landed = true
				if $Impact.has_overlapping_areas():
					Events.enemyAttack.emit(26 if wyvern else 22)
			if t >= 1.0:
				perch.x = 1730.0 if position.x < 1460.0 else 1280.0
				_enter(Phase.RISE, 0.71)
		Phase.RISE:
			position = start.lerp(perch, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				_enter(Phase.IDLE, 0.55)
	queue_redraw()

func _fire_can_hit(player: CharacterBody2D) -> bool:
	var pos := player.position
	var hurt := player.get_node("AttackDirection/DamageBox/HurtBox/CollisionShape2D") as CollisionShape2D
	if hurt.disabled || pos.x < 1010.0 || pos.x > 2108.0 || pos.y < -150.0:
		return false
	for x in FIRE_COVER:
		if absf(pos.x - x) <= 55.0:
			return false
	return true

func _enter(next: Phase, length: float):
	start = position
	phase = next
	duration = length
	elapsed = 0.0
	$Hurt.set_deferred("monitorable", next == Phase.RECOVER)

func _on_player_attack(damage: int, area: Area2D):
	if phase != Phase.RECOVER || !landed || area != $Hurt:
		return
	hp = maxi(0, hp - damage)
	flash = 0.15
	if hp == 0:
		var key := "WyvernDefeated" if wyvern else "GriffinDefeated"
		Global.forest_cleared[key] = true
		Global.combat_progress.award_xp("hunt/" + key, 250 if wyvern else 180)
		Global.sendNotification.emit("Виверна повержена. Путь к финишу открыт." if wyvern else "Грифон повержен. Открылся короткий путь.")
		_enter(Phase.FALLEN, 0.72)

func _draw():
	var t := minf(1.0, elapsed / duration)
	if phase == Phase.WARN || phase == Phase.STRIKE:
		if is_breath:
			var fill := Color(0.91, 0.32, 0.12, 0.56 if phase == Phase.STRIKE else 0.2 + 0.18 * t)
			var ground := to_local(Vector2(1010.0, 0.0))
			var cursor := 1010.0
			for c in FIRE_COVER:
				draw_rect(Rect2(ground + Vector2(cursor - 1010.0, -89), Vector2(c - 55 - cursor, 89)), fill)
				cursor = c + 55
			draw_rect(Rect2(ground + Vector2(cursor - 1010.0, -89), Vector2(2108.0 - cursor, 89)), fill)
		else:
			var local := to_local(target)
			draw_line(Vector2(0, -54), local, Color(1.0, 0.75, 0.46, 0.74), 3)
			draw_line(local + Vector2(-STRIKE_WIDTH * 0.5, -4), local + Vector2(STRIKE_WIDTH * 0.5, -4), Color("#e8a56c"), 6)
	var wing := sin(elapsed * 24.0) * 13.0
	if phase == Phase.WARN && !is_breath:
		wing = lerpf(8, 39, t)
	if phase == Phase.STRIKE:
		wing = -24.0 if is_breath else 28.0
	if phase == Phase.RECOVER || phase == Phase.FALLEN:
		wing = 46.0
	var alpha := 1.0 - t if phase == Phase.FALLEN else 1.0
	var shell := Color("#6a4e47") if wyvern else Color("#73543c")
	var pinion := Color("#a77467") if wyvern else Color("#b38f64")
	if phase == Phase.RECOVER:
		pinion = Color("#d0a478") if wyvern else Color("#dab884")
	if flash > 0.0:
		shell = Color("#de9277")
		pinion = Color("#ffe4b9")
	shell.a = alpha
	pinion.a = alpha
	for side in [-1, 1]:
		var s := float(side)
		var a := Vector2(s * 140, -112 + wing)
		var elbow := Vector2(s * 89, -125 + wing * 0.65)
		draw_colored_polygon(PackedVector2Array([Vector2(s * 21, -64), elbow, a,
			Vector2(s * 113, -45 + wing * 0.45), Vector2(s * 75, -74 + wing),
			Vector2(s * 56, -30 + wing * 0.38)]), pinion)
		draw_polyline(PackedVector2Array([Vector2(s * 17, -55), elbow, a]), shell, 4)
		draw_polyline(PackedVector2Array([Vector2(s * 24, -45), Vector2(s * 46, -23), Vector2(s * 55, -6)]), shell, 8)
	draw_colored_polygon(PackedVector2Array([Vector2(-55, -65), Vector2(19, -80), Vector2(57, -61),
		Vector2(51, -22), Vector2(-21, -16), Vector2(-70, -34)]), shell)
	draw_colored_polygon(PackedVector2Array([Vector2(-19, -83), Vector2(22, -106), Vector2(36, -77),
		Vector2(61, -70), Vector2(34, -55), Vector2(0, -53)]), pinion)
	var eye := Color("#ffdaa1")
	eye.a = alpha
	draw_circle(Vector2(24, -76), 4, eye)
	if phase != Phase.FALLEN:
		draw_rect(Rect2(-65, -151, 130, 9), Color("#211b24"))
		draw_rect(Rect2(-63, -149, 126.0 * hp / max_hp, 5), Color("#cb8060"))
