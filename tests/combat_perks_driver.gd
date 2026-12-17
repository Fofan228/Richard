extends Node

const SLOT := "user://combat-perks-smoke.save"
const MOTION_FX = preload("res://scn/Player/combat_motion_fx.gd")
var front: Area2D
var rear: Area2D
var front_hits: Array[int] = []
var rear_hits: Array[int] = []
var animation_cues: Array[StringName] = []

func _ready():
	_run.call_deferred()

func _frames(count: int):
	for i in count:
		await get_tree().physics_frame

func _check(condition: bool, message: String) -> bool:
	if !condition:
		push_error("Combat perks: " + message)
		DirAccess.remove_absolute(SLOT)
		get_tree().quit(1)
	return condition

func _press(action: String):
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release(action)

func _key(k: Key):
	var event := InputEventKey.new()
	event.physical_keycode = k
	event.pressed = true
	get_tree().root.push_input(event)

func _target(parent: Node, pos: Vector2) -> Area2D:
	var hurt := Area2D.new()
	hurt.collision_layer = 16
	hurt.collision_mask = 0
	hurt.position = pos
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 13
	collider.shape = shape
	hurt.add_child(collider)
	parent.add_child(hurt)
	return hurt

func _on_child_entered(child: Node):
	if child.get_script() == MOTION_FX:
		animation_cues.append(child.cue)

func _cue_matches_active_frame(player: Node, clip: StringName, cue: StringName) -> bool:
	var anim: Animation = player.animPlayer.get_animation(clip)
	var hitbox := anim.find_track(NodePath("AttackDirection/DamageBox/HitBox/CollisionPolygon2D:disabled"), Animation.TYPE_VALUE)
	var pose := anim.find_track(NodePath("AnimatedSprite2D:frame"), Animation.TYPE_VALUE)
	var method := anim.find_track(NodePath("."), Animation.TYPE_METHOD)
	if hitbox < 0 || pose < 0 || method < 0 || anim.track_get_key_count(hitbox) != 3:
		return false
	var active_time := anim.track_get_key_time(hitbox, 1)
	for key in anim.track_get_key_count(method):
		if anim.method_track_get_name(method, key) != &"_combat_motion_cue" || anim.method_track_get_params(method, key) != [cue]:
			continue
		var active_key := anim.track_find_key(pose, active_time)
		return active_key >= 0 && anim.track_get_key_value(pose, active_key) == 6 && \
			is_equal_approx(active_time, anim.track_get_key_time(method, key)) && \
			anim.track_get_key_value(hitbox, 1) == false && anim.track_get_key_value(hitbox, 2) == true
	return false

func _run():
	var tree := get_tree()
	Global.gate_knight_defeated = true
	Global.forest_cleared["SawmillSpiderQueen"] = true
	tree.change_scene_to_file("res://scn/Levels/sawmill.tscn")
	await _frames(18)
	var mill := tree.current_scene
	mill.child_entered_tree.connect(_on_child_entered)
	var player = mill.player
	if !_check(_cue_matches_active_frame(player, &"attack2", &"combo_swing") &&
		_cue_matches_active_frame(player, &"heavyStrike", &"heavy_swing"),
		"the action frame, hitbox, and visible swing must begin on the same key"):
		return
	player.position = Vector2(430, -60)
	await _frames(35)
	if !_check(player.is_on_floor(), "test floor unreachable"):
		return
	var origin: Vector2 = player.position
	front = _target(mill, origin + Vector2(77, -10))
	rear = _target(mill, origin + Vector2(-77, -10))
	Events.playerAttack.connect(func(amount: int, hit: Area2D):
		if hit == front:
			front_hits.append(amount)
		elif hit == rear:
			rear_hits.append(amount)
	)
	var progress = Global.combat_progress
	progress.spend_attribute("agility")
	progress.spend_attribute("strength")
	if !_check(!progress.learn_double_strike() && !progress.learn_heavy_strike() && !progress.learn_backstep(),
		"level 1 could learn a perk without a skill point"):
		return
	await _press("attack")
	await _frames(7)
	await _press("attack")
	await _frames(68)
	if !_check(front_hits == [52] && rear_hits.is_empty() && animation_cues.is_empty(),
		"unlearned combo added a hit, or normal hit missing: %s / %s" % [front_hits, rear_hits]):
		return
	progress.award_xp("fixture/start", 100)
	var panel = player._skills_panel
	_key(KEY_K)
	await _frames(4)
	if !_check(panel.is_open() && !panel.double_strike_button.disabled && !panel.heavy_strike_button.disabled &&
		!panel.backstep_button.disabled, "K or level-2 perk choices not available"):
		return
	panel.double_strike_button.pressed.emit()
	if !_check(progress.double_strike_learned && progress.skill_points() == 0 &&
		panel.heavy_strike_button.disabled && panel.backstep_button.disabled,
		"perks did not share the same skill-point pool"):
		return
	front_hits.clear()
	await _press("attack")
	await _frames(55)
	if !_check(front_hits.is_empty(), "clicking in the open perk menu swung the sword"):
		return
	_key(KEY_K)
	await _frames(3)
	Input.action_press("attack")
	await _frames(30)
	Input.action_release("attack")
	await _frames(45)
	if !_check(front_hits == [52], "holding attack generated a combo: %s" % [front_hits]):
		return
	front_hits.clear()
	await _press("attack")
	await _frames(7)
	await _press("attack")
	await _frames(68)
	if !_check(front_hits == [52, 40] && rear_hits.is_empty() &&
		animation_cues.count(&"combo_swing") == 1 && animation_cues.count(&"impact_light") == 1 &&
		animation_cues.count(&"combo_buffer") == 1,
		"double strike did not hit exactly twice and only in front: %s / %s" % [front_hits, rear_hits]):
		return
	front_hits.clear()
	animation_cues.clear()
	await _press("attack")
	await _frames(7)
	await _press("attack")
	await _frames(7)
	player.hpCheckSubtract(1)
	await _frames(80)
	if !_check(!front_hits.has(40) && animation_cues.count(&"combo_swing") == 0 &&
		player.animSprite.offset == Vector2.ZERO, "taking damage did not clear the follow-up effects and pose"):
		return

	progress.award_xp("fixture/heavy", 350)
	if !_check(progress.learn_heavy_strike(), "level 4 did not unlock an available heavy strike"):
		return
	front_hits.clear()
	animation_cues.clear()
	await _press("heavy_strike")
	await _frames(50)
	if !_check(front_hits.is_empty() && !animation_cues.has(&"charge_ready") && player.animSprite.offset == Vector2.ZERO, "a tap armed or landed a charged attack: %s %s %s" % [front_hits, animation_cues, player.animSprite.offset]):
		return
	animation_cues.clear()
	Input.action_press("heavy_strike")
	await _frames(27)
	if !_check(player.currentState == player.STATE.HEAVY_CHARGE && front_hits.is_empty() &&
		animation_cues == [&"charge_start", &"charge_ready"], "heavy attack charge telegraph did not precede the swing"):
		return
	Input.action_release("heavy_strike")
	await _frames(70)
	if !_check(front_hits == [84] && rear_hits.is_empty() &&
		animation_cues.count(&"heavy_swing") == 1 && animation_cues.count(&"impact_heavy") == 1,
		"charged attack did not land with one swing cue and one impact: %s" % [front_hits]):
		return
	front_hits.clear()
	animation_cues.clear()
	Input.action_press("heavy_strike")
	await _frames(13)
	player.hpCheckSubtract(1)
	await _frames(34)
	Input.action_release("heavy_strike")
	await _frames(80)
	if !_check(front_hits.is_empty() && !animation_cues.has(&"heavy_swing") && !animation_cues.has(&"charge_ready") &&
		player.animSprite.offset == Vector2.ZERO, "interrupted heavy attack left a ready/swing effect or pose"):
		return

	Input.action_press("heavy_strike")
	await _frames(105)
	Input.action_release("heavy_strike")
	if !_check(front_hits == [84], "maximum charge did not auto-release once: %s" % [front_hits]):
		return
	progress.award_xp("fixture/backstep", 550)
	if !_check(progress.learn_backstep(), "level 6 did not unlock an available backstep"):
		return
	var before: Vector2 = player.position
	animation_cues.clear()
	await _press("backstep")
	await _frames(15)
	var after: Vector2 = player.position
	if !_check(after.x < before.x - 55.0 && !player.animSprite.flip_h && player.is_on_floor() &&
		animation_cues == [&"step_push", &"step_brake"] && player.animSprite.offset == Vector2.ZERO,
		"backstep did not move backward and keep facing: %s -> %s" % [before, after]):
		return
	await _press("backstep")
	await _frames(15)
	if !_check(absf(player.position.x - after.x) < 3.0, "backstep repeated before cooldown"):
		return
	await _frames(55)
	player.changeHorizontalPos(-1)
	var before_left: Vector2 = player.position
	await _press("backstep")
	await _frames(16)
	if !_check(player.position.x > before_left.x + 55.0 && player.animSprite.flip_h, "left-facing backstep went the wrong way"):
		return

	await _frames(55)
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.position = player.position + Vector2(59, -35)
	var wall_collision := CollisionShape2D.new()
	var wall_shape := RectangleShape2D.new()
	wall_shape.size = Vector2(14, 110)
	wall_collision.shape = wall_shape
	wall.add_child(wall_collision)
	mill.add_child(wall)
	await _frames(5)
	await _press("backstep")
	await _frames(17)
	if !_check(player.position.x < wall.position.x && player.currentState != player.STATE.BACKSTEP,
		"backstep phased through the wall or got stuck"):
		return
	wall.queue_free()

	progress.award_xp("fixture/circular", 750)
	Global.forest_cleared[progress.SCROLL_KEY] = true
	if !_check(progress.learn(true) && progress.skill_points() == 0, "circular strike regressed with other perks"):
		return
	# Save during the new charge state; after load it must not resume a wind-up.
	Input.action_press("heavy_strike")
	await _frames(9)
	if !_check(player.currentState == player.STATE.HEAVY_CHARGE, "could not start charge before saving"):
		return
	Manager.save_game(SLOT)
	Input.action_release("heavy_strike")
	progress.restore({})
	Manager.load_game(SLOT)
	await _frames(20)
	DirAccess.remove_absolute(SLOT)
	player = tree.current_scene.player
	if !_check(progress.double_strike_learned && progress.heavy_strike_learned && progress.backstep_learned &&
		progress.circular_strike_learned && progress.skill_points() == 0 && player.currentState != player.STATE.HEAVY_CHARGE,
		"perks, spent points or transient combat state did not survive load correctly"):
		return
	print("COMBAT_PERKS_OK shared_points, normal_hit, combo, charge, interruption, backstep, save, animation_cues")
	tree.quit()
