extends Slime
## V70 regional enemy. Original artist frames; movement and hit timing are independent of image scale.
@export_enum("skeleton", "hound", "demonkin", "nightborne", "archdemon") var kind: String = "skeleton"
@export var guardian_id: String = ""
const FRAMES := {
	"skeleton": preload("res://tests/enemy_lab/sprites/skeleton/animations.tres"),
	"hound": preload("res://tests/enemy_lab/sprites/hound/animations.tres"),
	"demonkin": preload("res://tests/enemy_lab/sprites/demonkin/animations.tres"),
	"nightborne": preload("res://tests/enemy_lab/sprites/nightborne/animations.tres"),
	"archdemon": preload("res://tests/enemy_lab/sprites/archdemon/animations.tres")
}
const SCALE_BY_KIND := {"skeleton": 1.0, "hound": 1.0, "demonkin": 1.0, "nightborne": 2.0, "archdemon": 1.0}
const BODY := {"skeleton": Vector2(24, 36), "hound": Vector2(32, 23), "demonkin": Vector2(27, 47), "nightborne": Vector2(30, 54), "archdemon": Vector2(30, 59)}
const START_RANGE := {"skeleton": 51.0, "hound": 88.0, "demonkin": 50.0, "nightborne": 64.0, "archdemon": 128.0}
const ACTIVE_FIRST := {"skeleton": 13, "hound": 1, "demonkin": 6, "nightborne": 9, "archdemon": 7}
const ACTIVE_LAST := {"skeleton": 18, "hound": 5, "demonkin": 10, "nightborne": 11, "archdemon": 12}
const CHASE := {"skeleton": 64.0, "hound": 110.0, "demonkin": 82.0, "nightborne": 104.0, "archdemon": 58.0}
const RECOVER := {"skeleton": 0.38, "hound": 0.30, "demonkin": 0.34, "nightborne": 0.40, "archdemon": 0.46}
var animated: AnimatedSprite2D
var mode: String = "patrol"
var wait_time: float = 0.0
var home: Vector2
var did_hit := false
var poise := 0
var attack_direction := 1.0
var attack_variant := 0
var attack_count := 0
var attack_elapsed := 0.0
var attack_duration := 0.0
var jump_started := false
var aggro_time := 0.0
var jump_cooldown := 0.0
var flash_time := 0.0
var bar_visible := true
var pulse_time := -1.0
var pulse_hit := false
var pulse_center := Vector2.ZERO
var pulse_radius := 0.0
var pulse_previous := 0.0
var pulse_damage := 0.0

func _ready() -> void:
	health = max_health
	home = global_position
	# A saved defeat, or an already collected ability from a legacy save, removes only campaign guardians.
	if not guardian_id.is_empty():
		var ability_key := "dash" if kind == "nightborne" else "double_jump"
		var p := get_tree().get_first_node_in_group("Player") as Player
		if bool(SaveManager.persistent_data.get("guardian:" + guardian_id, false)) or bool(SaveManager.save_data.get(ability_key, false)) or (is_instance_valid(p) and p.has_ability(ability_key)):
			is_dead = true
			health = 0.0
			hide()
			queue_free()
			return
	attack_area.set_deferred("monitoring", false)
	$SlimeVisual.process_mode = Node.PROCESS_MODE_DISABLED
	animation_player.stop()
	sprite.hide()
	damage_area.damage_taken.connect(_on_damage_taken)
	animated = AnimatedSprite2D.new()
	animated.sprite_frames = FRAMES[kind]
	animated.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animated.scale = Vector2.ONE * float(SCALE_BY_KIND[kind])
	animated.offset = Vector2(0, -32)
	add_child(animated)
	var body: Vector2 = BODY[kind]
	_resize($CollisionShape2D, body, Vector2(0, -body.y * 0.5 + 1))
	_resize($DamageArea/CollisionShape2D, body + Vector2(4, 2), Vector2(0, -body.y * 0.5))
	_resize($ContactArea/CollisionShape2D, body, Vector2(0, -body.y * 0.5))
	$ContactArea.contact_damage = attack_damage
	$ContactArea.set_deferred("monitoring", true)
	ground_check.position.x = body.x * 0.5 + 4
	ground_check.target_position = Vector2(0, 23)
	wall_check.position.y = -body.y * 0.45
	wall_check.target_position.x = body.x * 0.5 + 4
	wall_check.collision_mask = 3
	poise = 2 if _elite() else 1 if kind == "demonkin" else 0
	patrol_speed = maxf(patrol_speed, 24.0)
	chase_speed = maxf(chase_speed, float(CHASE[kind]))
	_face(-1.0)
	_play("idle")

func _elite() -> bool:
	return kind == "nightborne" or kind == "archdemon"

func _resize(node: CollisionShape2D, size: Vector2, at: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	node.shape = shape
	node.position = at

func _face(dir: float) -> void:
	if absf(dir) < 0.01:
		return
	set_facing(dir)
	# Both the skeleton and Hell Hound source sprites face left.
	animated.flip_h = (facing > 0.0) if kind in ["skeleton", "hound"] else (facing < 0.0)

func _play(anim: String) -> void:
	if not animated.sprite_frames.has_animation(anim):
		anim = "idle"
	if animated.animation != anim or not animated.is_playing():
		animated.play(anim)

func _start_attack(dx: float, variant: int) -> void:
	if absf(dx) > 3.0:
		_face(signf(dx))
	mode = "attack"
	attack_direction = facing
	attack_variant = variant
	attack_count += 1
	attack_elapsed = 0.0
	did_hit = false
	jump_started = false
	poise = 2 if _elite() else 1 if kind == "demonkin" else 0
	velocity.x = 0.0
	# The new attacks reuse original poses, with distinct movement, timing and collision rules.
	var speed := 1.0
	if variant == 1:
		speed = 1.24 if kind in ["nightborne", "demonkin"] else 0.92
	animated.play("attack", speed)
	animated.set_frame_and_progress(0, 0.0)
	attack_duration = float(animated.sprite_frames.get_frame_count("attack")) / (animated.sprite_frames.get_animation_speed("attack") * speed)

func _step_toward(dir: float, speed: float, dy: float) -> void:
	_face(dir)
	if can_walk():
		velocity.x = facing * speed
	elif is_on_floor() and jump_cooldown <= 0.0 and absf(dy) < 95.0 and kind != "archdemon" and dy < -12.0:
		# A short hop onto nearby raised terrain, not a jump across an unseen abyss.
		wall_check.force_raycast_update()
		if wall_check.is_colliding():
			velocity.y = -260.0
			velocity.x = facing * speed
			jump_cooldown = 0.8
		else:
			velocity.x = 0.0
	else:
		velocity.x = 0.0

func _physics_process(delta: float) -> void:
	if is_dead or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	target = get_tree().get_first_node_in_group("Player") as Player
	var valid := is_instance_valid(target) and target.hp > 0.0
	var dx := target.global_position.x - global_position.x if valid else 9999.0
	var dy := target.global_position.y - global_position.y if valid else 9999.0
	var seen := valid and absf(dx) < (340.0 if _elite() else 255.0) and absf(dy) < 110.0 and _clear_path(target)
	aggro_time = 2.0 if seen else maxf(0.0, aggro_time - delta)
	jump_cooldown = maxf(0.0, jump_cooldown - delta)
	flash_time = maxf(0.0, flash_time - delta)
	animated.self_modulate = Color(1.0, 0.30, 0.30) if flash_time > 0.0 else Color.WHITE
	velocity.y = minf(velocity.y + gravity * delta, max_fall_velocity)
	wait_time -= delta
	_update_pulse(delta, valid)
	match mode:
		"patrol":
			if valid and aggro_time > 0.0:
				var dist := absf(dx)
				var variant := 0
				if kind in ["nightborne", "demonkin"] and (attack_count % 2 == 1 or dist > float(START_RANGE[kind])):
					variant = 1
				if kind == "archdemon" and (dist < 62.0 or attack_count % 3 == 1):
					variant = 1
				var reach := float(START_RANGE[kind])
				if variant == 1 and kind in ["nightborne", "demonkin"]: reach += 40.0
				if kind == "archdemon" and variant == 1: reach = 100.0
				if seen and dist <= reach and absf(dy) < (64.0 if _elite() else 48.0) and is_on_floor() and pulse_time < 0.0:
					_start_attack(dx, variant)
				elif kind == "archdemon" and dist < 65.0 and absf(dy) < 60.0:
					_step_toward(-signf(dx) if dist > 2.0 else -facing, chase_speed, dy)
				else:
					_step_toward(signf(dx) if dist > 3.0 else facing, chase_speed, dy)
			else:
				if absf(global_position.x - home.x) > 96.0:
					_face(signf(home.x - global_position.x))
				elif not can_walk():
					_face(-facing)
				velocity.x = facing * patrol_speed if can_walk() else 0.0
			if mode == "patrol":
				_play("move" if absf(velocity.x) > 1.0 else "idle")
		"attack":
			attack_elapsed += delta
			var frame := animated.frame
			var active := frame >= int(ACTIVE_FIRST[kind]) and frame <= int(ACTIVE_LAST[kind])
			velocity.x = 0.0
			if kind == "hound" and frame >= 1:
				if not jump_started:
					jump_started = true
					if is_on_floor(): velocity.y = -205.0
				if not is_on_floor() or can_walk(): velocity.x = attack_direction * 174.0
			elif kind == "nightborne" and attack_variant == 1 and frame >= 4 and frame <= 10:
				# Shadow lunge: commits direction at the start, not homing after launch.
				if can_walk(): velocity.x = attack_direction * 196.0
			elif kind == "nightborne" and frame >= 8 and frame <= 10:
				if can_walk(): velocity.x = attack_direction * 74.0
			elif kind == "demonkin" and attack_variant == 1 and frame >= 2 and frame <= 8:
				# Running axe sweep, distinct from the standing axe attack.
				if can_walk(): velocity.x = attack_direction * 128.0
			if kind == "archdemon" and attack_variant == 1:
				if frame >= 7 and not did_hit:
					did_hit = true
					pulse_center = global_position
					pulse_time = 0.0
					pulse_hit = false
					pulse_radius = 0.0
					pulse_previous = 0.0
					pulse_damage = attack_damage
			elif active and valid and not did_hit:
				var front := dx * attack_direction
				var hit := front >= -7.0 and front <= float(START_RANGE[kind]) + 7.0 and absf(dy) < 42.0
				if kind == "hound": hit = absf(dx) <= 32.0 and absf(dy) < 34.0
				if kind == "archdemon":
					var wave_x := float([42, 56, 69, 83, 93, 99][clampi(frame - 7, 0, 5)])
					hit = absf(front - wave_x) <= 29.0 and absf(dy) < 40.0
				if hit and _clear_path(target): did_hit = target.take_damage(attack_damage, global_position)
			# Time fallback prevents a stuck animation from permanently freezing AI.
			if not animated.is_playing() or attack_elapsed >= attack_duration + 0.06:
				mode = "recover"
				wait_time = float(RECOVER[kind])
				velocity.x = 0.0
				_play("idle")
		"recover", "hurt":
			velocity.x = move_toward(velocity.x, 0.0, 430.0 * delta)
			if mode == "recover" and kind == "archdemon" and valid and absf(dx) < 48.0 and absf(dy) < 40.0 and wait_time < 0.20:
				_step_toward(-signf(dx) if absf(dx) > 2.0 else -facing, chase_speed * 0.65, dy)
			if wait_time <= 0.0:
				mode = "patrol"
				_play("idle")
	move_and_slide()
	if global_position.y > home.y + 200.0:
		global_position = home
		velocity = Vector2.ZERO
		mode = "recover"
		wait_time = 0.4
		_play("idle")
	queue_redraw()

func _update_pulse(delta: float, valid: bool) -> void:
	if pulse_time < 0.0:
		return
	pulse_time += delta
	pulse_previous = pulse_radius
	pulse_radius = minf(115.0, pulse_time * 280.0)
	if valid and not pulse_hit:
		var rel := target.global_position - pulse_center
		if absf(rel.y) < 33.0 and absf(rel.x) >= maxf(0.0, pulse_previous - 9.0) and absf(rel.x) <= pulse_radius + 9.0 and _clear_path(target):
			pulse_hit = target.take_damage(pulse_damage, pulse_center)
	if pulse_time >= 0.48:
		pulse_time = -1.0

func _clear_path(p: Player) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0,-17), p.global_position + Vector2(0,-17), 3)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hit.damage <= 0.0: return
	var old := health
	health = maxf(0.0, health - hit.damage)
	hit.confirm_enemy_damage(self, old - health)
	flash_time = 0.17
	animated.self_modulate = Color(1.0,0.30,0.30)
	aggro_time = 2.0
	queue_redraw()
	if hit_sound != null: AudioManager.play_world(hit_sound, global_position)
	if health <= 0.0:
		die()
		return
	if mode == "attack" and poise > 0:
		poise -= 1
		return
	mode = "hurt"
	wait_time = 0.18 if _elite() or kind == "demonkin" else 0.23
	if animated.sprite_frames.has_animation("hurt"):
		animated.play("hurt")
	else:
		_play("idle")
	velocity.x = signf(global_position.x - hit.global_position.x) * 36.0

func die() -> void:
	if is_dead: return
	is_dead = true
	health = 0.0
	pulse_time = -1.0
	velocity = Vector2.ZERO
	if not guardian_id.is_empty():
		SaveManager.persistent_data["guardian:" + guardian_id] = true
	# Redraw now, not in physics_process (which stops immediately on death).
	queue_redraw()
	damage_area.set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)
	$ContactArea.set_deferred("monitoring", false)
	attack_area.set_deferred("monitoring", false)
	if death_sound != null: AudioManager.play_world(death_sound, global_position)
	animated.self_modulate = Color.WHITE
	if animated.sprite_frames.has_animation("death"):
		animated.play("death")
		await animated.animation_finished
	else:
		_play("idle")
	bar_visible = false
	queue_redraw()
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.35, 0.15)
	fade.tween_property(self, "modulate:a", 0.0, 0.25)
	fade.tween_callback(queue_free)

func _draw() -> void:
	if pulse_time >= 0.0 and not is_dead:
		var origin := to_local(pulse_center) + Vector2(0, -12)
		var alpha := clampf(1.0 - pulse_time / 0.48, 0.0, 1.0)
		for sign_dir in [-1.0, 1.0]:
			var front := origin + Vector2(float(sign_dir) * pulse_radius, 0)
			var angle := PI if float(sign_dir) < 0.0 else 0.0
			draw_arc(front, 12.0, angle - 1.4, angle + 1.4, 14, Color(0.72,0.25,1.0,alpha), 3.0, true)
			draw_circle(front, 8.0, Color(0.50,0.12,0.85,alpha * 0.32))
	if not _elite() or not bar_visible: return
	var caption := "NightBorne — Guardião do Dash" if kind == "nightborne" else "ArchDemon — Guardião do Salto Duplo"
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, Vector2(-width * 0.5, -110), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.9,0.83,0.75))
	draw_rect(Rect2(-39,-105,78,5), Color(0.08,0.05,0.06))
	if health > 0.0:
		draw_rect(Rect2(-38,-104,76 * clampf(health/max_health,0.0,1.0),3), Color(0.7,0.24,0.24))
