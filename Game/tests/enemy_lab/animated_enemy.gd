extends Slime
## V70 regional enemy. Original artist frames; movement and hit timing are independent of image scale.
@export_enum("skeleton", "hound", "demonkin", "nightborne", "archdemon") var kind: String = "skeleton"
@export var guardian_id: String = ""
# Negative means no left boundary. Tower hound cannot enter the checkpoint alcove.
@export var patrol_min_x: float = -1.0
@export var patrol_max_x: float = -1.0
var turn_cooldown := 0.0
const FRAMES := {
	"skeleton": preload("res://tests/enemy_lab/sprites/skeleton/animations.tres"),
	"hound": preload("res://tests/enemy_lab/sprites/hound/animations.tres"),
	"demonkin": preload("res://tests/enemy_lab/sprites/demonkin/animations.tres"),
	"nightborne": preload("res://tests/enemy_lab/sprites/nightborne/animations.tres"),
	"archdemon": preload("res://tests/enemy_lab/sprites/archdemon/animations.tres")
}
const SCALE_BY_KIND := {"skeleton": 1.0, "hound": 1.0, "demonkin": 1.0, "nightborne": 2.0, "archdemon": 1.0}
const BODY := {"skeleton": Vector2(24, 36), "hound": Vector2(32, 23), "demonkin": Vector2(27, 47), "nightborne": Vector2(30, 54), "archdemon": Vector2(30, 59)}
const START_RANGE := {"skeleton": 66.0, "hound": 70.0, "demonkin": 50.0, "nightborne": 64.0, "archdemon": 113.0}
const ACTIVE_FIRST := {"skeleton": 13, "hound": 1, "demonkin": 6, "nightborne": 9, "archdemon": 7}
const ACTIVE_LAST := {"skeleton": 18, "hound": 5, "demonkin": 10, "nightborne": 11, "archdemon": 12}
const CHASE := {"skeleton": 88.0, "hound": 88.0, "demonkin": 82.0, "nightborne": 104.0, "archdemon": 160.0}
const RECOVER := {"skeleton": 0.22, "hound": 0.52, "demonkin": 0.34, "nightborne": 0.68, "archdemon": 1.25}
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
var arch_move_time := 0.0
var arch_move_dir := 1.0
var arch_has_engaged := false
var stagger_cooldown := 0.0
var projectiles: Array[Dictionary] = []
var release_done := false
# The guardian has a separate readable, fixed-location spike attack and a ground wave.
const NIGHT_SPIKE_WARNING := 1.05
const NIGHT_SPIKE_RISE := 0.14
const NIGHT_SPIKE_HOLD := 0.23
const NIGHT_SPIKE_FALL := 0.16
const NIGHT_SPIKE_HEIGHT := 39.0
const NIGHT_SPIKE_WIDTH := 54.0
const NIGHT_WAVE_WARNING := 0.82
var night_spike_center := Vector2.ZERO
var night_spike_hit := false
var night_spike_visible := false

const SHOT_RADIUS := 7.0
@export var death_blast_damage: float = 2.0
var death_blast_hit: bool = false
# Core of the explosion in world units, from the visible death-frame bounds.
# Sprite textures are 320x160, offset (0,-32), scale 2; no damage on the preparatory flashes.
const DEATH_BLAST_CENTERS: Array[Vector2] = [Vector2(-4, -37), Vector2(-5, -28), Vector2(-5, -29), Vector2(-8, -33)]
const DEATH_BLAST_RADII: Array[float] = [60.0, 54.0, 55.0, 49.0]

const NIGHT_SWORD_ROWS := [[Rect2(-28, -110, 44, 2), Rect2(-30, -108, 54, 2), Rect2(-22, -106, 50, 2), Rect2(0, -104, 30, 2), Rect2(6, -102, 30, 2), Rect2(12, -100, 28, 2), Rect2(16, -98, 28, 2), Rect2(22, -96, 26, 2), Rect2(28, -94, 24, 2), Rect2(34, -92, 20, 2), Rect2(38, -90, 18, 2), Rect2(42, -88, 16, 2), Rect2(44, -86, 18, 2), Rect2(46, -84, 18, 2), Rect2(48, -82, 18, 2), Rect2(50, -80, 18, 2), Rect2(52, -78, 18, 2), Rect2(54, -76, 18, 2), Rect2(56, -74, 16, 2), Rect2(56, -72, 16, 2), Rect2(56, -70, 18, 2), Rect2(58, -68, 16, 2), Rect2(58, -66, 18, 2), Rect2(58, -64, 18, 2), Rect2(60, -62, 16, 2), Rect2(60, -60, 18, 2), Rect2(60, -58, 18, 2), Rect2(60, -56, 18, 2), Rect2(60, -54, 18, 2), Rect2(60, -52, 18, 2), Rect2(58, -50, 20, 2), Rect2(58, -48, 20, 2), Rect2(22, -46, 2, 2), Rect2(26, -46, 2, 2), Rect2(58, -46, 20, 2), Rect2(58, -44, 20, 2), Rect2(58, -42, 20, 2), Rect2(58, -40, 20, 2), Rect2(58, -38, 20, 2), Rect2(58, -36, 20, 2), Rect2(58, -34, 20, 2), Rect2(58, -32, 20, 2), Rect2(0, -30, 6, 2), Rect2(10, -30, 2, 2), Rect2(56, -30, 22, 2), Rect2(6, -28, 6, 2), Rect2(56, -28, 22, 2), Rect2(54, -26, 24, 2), Rect2(50, -24, 26, 2), Rect2(-4, -22, 2, 2), Rect2(2, -22, 2, 2), Rect2(46, -22, 30, 2), Rect2(-2, -20, 20, 2), Rect2(42, -20, 32, 2), Rect2(-6, -18, 80, 2), Rect2(-4, -16, 78, 2), Rect2(-4, -14, 76, 2), Rect2(-10, -12, 2, 2), Rect2(-4, -12, 76, 2), Rect2(-4, -10, 74, 2), Rect2(-4, -8, 72, 2), Rect2(-4, -6, 66, 2), Rect2(64, -6, 2, 2), Rect2(-4, -4, 68, 2), Rect2(-4, -2, 60, 2), Rect2(58, -2, 2, 2), Rect2(-4, 0, 62, 2), Rect2(-4, 2, 56, 2), Rect2(-4, 4, 42, 2), Rect2(42, 4, 6, 2), Rect2(-2, 6, 46, 2), Rect2(2, 8, 4, 2), Rect2(10, 8, 28, 2), Rect2(6, 10, 26, 2)],
	[Rect2(20, -46, 2, 2), Rect2(24, -46, 2, 2), Rect2(-18, -34, 2, 2), Rect2(-20, -32, 4, 2), Rect2(-22, -30, 10, 2), Rect2(0, -30, 6, 2), Rect2(-24, -28, 12, 2), Rect2(6, -28, 2, 2), Rect2(-24, -26, 12, 2), Rect2(-26, -24, 14, 2), Rect2(56, -24, 2, 2), Rect2(-28, -22, 18, 2), Rect2(16, -22, 2, 2), Rect2(22, -22, 2, 2), Rect2(54, -22, 4, 2), Rect2(-30, -20, 22, 2), Rect2(-2, -20, 2, 2), Rect2(16, -20, 2, 2), Rect2(20, -20, 4, 2), Rect2(50, -20, 8, 2), Rect2(-32, -18, 26, 2), Rect2(-4, -18, 2, 2), Rect2(16, -18, 2, 2), Rect2(46, -18, 12, 2), Rect2(-32, -16, 32, 2), Rect2(40, -16, 16, 2), Rect2(-34, -14, 40, 2), Rect2(14, -14, 40, 2), Rect2(-34, -12, 6, 2), Rect2(-26, -12, 80, 2), Rect2(-34, -10, 4, 2), Rect2(-28, -10, 78, 2), Rect2(-26, -8, 74, 2), Rect2(-24, -6, 72, 2), Rect2(-22, -4, 66, 2), Rect2(-18, -2, 58, 2), Rect2(-14, 0, 50, 2), Rect2(-10, 2, 38, 2), Rect2(-4, 4, 22, 2)]]
const ARC_BOXES := [Rect2(33,-33,48,21), Rect2(49,-40,49,28), Rect2(58,-39,46,29), Rect2(61,-39,43,27)]

func _ready() -> void:
	health = max_health
	home = global_position
	# A saved defeat, or an already collected ability from a legacy save, removes only campaign guardians.
	if not guardian_id.is_empty():
		var ability_key := "dash" if guardian_id == "nightborne" else "double_jump" # Legacy save IDs represent the ability slot.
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
	var contact_body := Vector2(22, 46) if kind == "nightborne" else body
	_resize($ContactArea/CollisionShape2D, contact_body, Vector2(0, -contact_body.y * 0.5))
	$ContactArea.contact_damage = attack_damage
	$ContactArea.set_deferred("monitoring", true)
	ground_check.position.x = body.x * 0.5 + 4
	ground_check.target_position = Vector2(0, 23)
	wall_check.position.y = -body.y * 0.45
	wall_check.target_position.x = body.x * 0.5 + 4
	wall_check.collision_mask = 3
	poise = (5 if kind == "archdemon" else 3) if _elite() else 1 if kind in ["demonkin", "skeleton"] else 0
	patrol_speed = maxf(patrol_speed, 24.0)
	chase_speed = maxf(chase_speed, float(CHASE[kind]))
	_face(-1.0)
	_play("idle")

func _arena_active() -> bool:
	if guardian_id.is_empty(): return true
	var barrier := get_parent().get_node_or_null("ArenaBarrier")
	return barrier == null or bool(barrier.get("closed"))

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
	if kind == "nightborne": variant = posmod(variant, 3)
	if absf(dx) > 3.0:
		_face(signf(dx))
	mode = "attack"
	attack_direction = facing
	attack_variant = variant
	attack_count += 1
	attack_elapsed = 0.0
	did_hit = false
	release_done = false
	jump_started = false
	poise = (5 if kind == "archdemon" else 3) if _elite() else 1 if kind in ["demonkin", "skeleton"] else 0
	velocity.x = 0.0
	# The new attacks reuse original poses, with distinct movement, timing and collision rules.
	var speed := 1.45 if kind == "skeleton" else (1.62 if health <= max_health * 0.5 else 1.42) if kind == "archdemon" else 0.90 if kind == "hound" else 1.0
	if variant == 1:
		speed = 1.24 if kind in ["nightborne", "demonkin"] else speed
	if kind == "nightborne":
		# Slower preparation for the original sword and lunge, never change their active-frame hitboxes.
		speed = 0.92 if variant == 0 else 1.0
	var anim := "pulse" if kind == "archdemon" and variant != 0 else "attack"
	animated.play(anim, speed)
	animated.set_frame_and_progress(0, 0.0)
	attack_duration = float(animated.sprite_frames.get_frame_count(anim)) / (animated.sprite_frames.get_animation_speed(anim) * speed)

func _step_toward(dir: float, speed: float, dy: float) -> void:
	if absf(dir) < 0.01: return
	if dir != facing and turn_cooldown > 0.0:
		velocity.x = 0.0
		return
	if dir != facing: turn_cooldown = 0.16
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
	if SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if is_dead:
		if kind == "nightborne":
			_check_death_blast()
		return
	target = get_tree().get_first_node_in_group("Player") as Player
	var valid := is_instance_valid(target) and target.hp > 0.0
	if valid and patrol_min_x >= 0.0 and target.global_position.x < patrol_min_x:
		valid = false
		aggro_time = 0.0
		if mode == "attack":
			mode = "recover"
			night_spike_visible = false
			wait_time = float(RECOVER[kind])
			_play("idle")
	var dx := target.global_position.x - global_position.x if valid else 9999.0
	var dy := target.global_position.y - global_position.y if valid else 9999.0
	if not _arena_active():
		velocity.x = 0.0
		velocity.y = minf(velocity.y + gravity * delta, max_fall_velocity)
		move_and_slide()
		_play("idle")
		return
	var seen := valid and absf(dx) < (380.0 if _elite() else 290.0) and absf(dy) < 110.0 and _clear_path(target)
	aggro_time = 3.0 if seen or (kind == "archdemon" and valid and _arena_active()) else maxf(0.0, aggro_time - delta)
	jump_cooldown = maxf(0.0, jump_cooldown - delta)
	turn_cooldown = maxf(0.0, turn_cooldown - delta)
	stagger_cooldown = maxf(0.0, stagger_cooldown - delta)
	flash_time = maxf(0.0, flash_time - delta)
	animated.self_modulate = Color(1.0, 0.30, 0.30) if flash_time > 0.0 else Color.WHITE
	velocity.y = minf(velocity.y + gravity * delta, max_fall_velocity)
	if not (kind == "archdemon" and mode == "recover" and (pulse_time >= 0.0 or not projectiles.is_empty())):
		wait_time -= delta
	_update_pulse(delta, valid)
	_update_projectiles(delta, valid)
	match mode:
		"patrol":
			if kind == "archdemon" and valid and aggro_time > 0.0 and not arch_has_engaged:
				arch_has_engaged = true
				_begin_arch_move(dx)
			elif valid and aggro_time > 0.0:
				var dist := absf(dx)
				var variant := 0
				if kind == "demonkin" and (attack_count % 2 == 1 or dist > float(START_RANGE[kind])):
					variant = 1
				if _elite():
					variant = attack_count % 3
				var reach := float(START_RANGE[kind])
				if variant == 1 and kind in ["nightborne", "demonkin"]: reach += 40.0
				if kind == "archdemon" and variant == 1: reach = 190.0
				if kind == "archdemon" and variant == 2: reach = 320.0
				if kind == "nightborne" and variant == 2: reach = 220.0
				var height_limit := 110.0 if variant == 2 and _elite() else 85.0 if kind == "archdemon" else 64.0 if _elite() else 48.0
				if seen and dist <= reach and absf(dy) < height_limit and is_on_floor() and pulse_time < 0.0 and (kind != "nightborne" or projectiles.is_empty()):
					_start_attack(dx, variant)
				else:
					_step_toward(signf(dx) if dist > 3.0 else facing, chase_speed, dy)
			else:
				if patrol_min_x >= 0.0 and patrol_max_x >= 0.0 and patrol_max_x - patrol_min_x < 40.0:
					# Narrow ledges are guard posts, not places to pace rapidly.
					velocity.x = 0.0
					_play("idle")
				elif absf(global_position.x - home.x) > 96.0:
					_face(signf(home.x - global_position.x))
				elif not _patrol_direction_clear(facing) and turn_cooldown <= 0.0:
					var old_facing := facing
					_face(-old_facing)
					if not _patrol_direction_clear(facing): _face(old_facing)
					turn_cooldown = 0.30
				if patrol_min_x < 0.0 or patrol_max_x < 0.0 or patrol_max_x - patrol_min_x >= 40.0:
					velocity.x = facing * patrol_speed if _patrol_direction_clear(facing) else 0.0
			if mode == "patrol":
				_play("move" if absf(velocity.x) > 1.0 else "idle")
		"reposition":
			arch_move_time -= delta
			_face(arch_move_dir)
			if not can_walk():
				arch_move_dir = -arch_move_dir
				_face(arch_move_dir)
			velocity.x = arch_move_dir * chase_speed if can_walk() else 0.0
			if valid and absf(dx) > 3.0: animated.flip_h = dx < 0.0
			_play("idle")
			if arch_move_time <= 0.0:
				mode = "patrol"
				velocity.x = 0.0
				if valid: _face(signf(dx))
		"attack":
			attack_elapsed += delta
			var frame := animated.frame
			var active := frame >= int(ACTIVE_FIRST[kind]) and frame <= int(ACTIVE_LAST[kind])
			velocity.x = 0.0
			if kind == "skeleton" and frame >= 2 and frame <= 11:
				if can_walk(): velocity.x = attack_direction * 64.0
			elif kind == "hound" and frame >= 1:
				if not jump_started:
					jump_started = true
					if is_on_floor(): velocity.y = -205.0
				if not is_on_floor() or can_walk(): velocity.x = attack_direction * 145.0
			elif kind == "nightborne" and attack_variant == 1 and frame >= 4 and frame <= 10:
				# Shadow lunge: commits direction at the start, not homing after launch.
				if can_walk(): velocity.x = attack_direction * 196.0
			elif kind == "nightborne" and attack_variant == 0 and frame >= 8 and frame <= 10:
				if can_walk(): velocity.x = attack_direction * 74.0
			elif kind == "archdemon" and attack_variant == 0 and frame >= 3 and frame <= 6:
				if can_walk(): velocity.x = attack_direction * 100.0
			elif kind == "demonkin" and attack_variant == 1 and frame >= 2 and frame <= 8:
				# Running axe sweep, distinct from the standing axe attack.
				if can_walk(): velocity.x = attack_direction * 128.0
			if _elite() and attack_variant == 2:
				var release_frame := 7 if kind == "archdemon" else 9
				if frame >= release_frame and not release_done:
					release_done = true
					_fire_projectiles(valid)
			elif kind == "archdemon" and attack_variant == 1:
				if frame >= 7 and not release_done and pulse_time < 0.0:
					release_done = true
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
				if kind == "nightborne":
					hit = false
					if frame == 9 or frame == 10:
						for rect: Rect2 in NIGHT_SWORD_ROWS[frame - 9]:
							if _weapon_rect_hits(rect, target):
								hit = true
								break
				if kind == "archdemon":
					hit = false
					if frame >= 7 and frame <= 11:
						hit = _weapon_rect_hits(ARC_BOXES[mini(frame - 7, 3)], target)
				if hit and _clear_path(target): did_hit = target.take_damage(attack_damage, global_position)
			# Time fallback prevents a stuck animation from permanently freezing AI.
			if not animated.is_playing() or attack_elapsed >= attack_duration + 0.06:
				mode = "recover"
				wait_time = float(RECOVER[kind])
				velocity.x = 0.0
				_play("idle")
		"recover", "hurt":
			velocity.x = move_toward(velocity.x, 0.0, 430.0 * delta)
			if wait_time <= 0.0:
				if kind == "archdemon" and valid and aggro_time > 0.0 and pulse_time < 0.0 and attack_count % 3 == 0 and absf(dx) < 45.0:
					_begin_arch_move(dx)
				else:
					mode = "patrol"
					_play("idle")
	if patrol_min_x >= 0.0 and velocity.x < 0.0:
		velocity.x = maxf(velocity.x, -maxf(0.0, global_position.x - patrol_min_x) / maxf(delta, 0.001))
	if patrol_max_x >= 0.0 and velocity.x > 0.0:
		velocity.x = minf(velocity.x, maxf(0.0, patrol_max_x - global_position.x) / maxf(delta, 0.001))

	move_and_slide()
	if _fell_into_void():
		die()
		return
	queue_redraw()

func _patrol_direction_clear(dir: float) -> bool:
	if dir < 0.0 and patrol_min_x >= 0.0 and global_position.x <= patrol_min_x + 1.0: return false
	if dir > 0.0 and patrol_max_x >= 0.0 and global_position.x >= patrol_max_x - 1.0: return false
	return can_walk()

func _begin_arch_move(dx: float) -> void:
	mode = "reposition"
	arch_move_time = 0.22
	var toward := signf(dx) if absf(dx) > 2.0 else facing
	arch_move_dir = -toward if absf(dx) < 95.0 else toward
	_face(arch_move_dir)
	if not can_walk():
		arch_move_dir = -arch_move_dir
		_face(arch_move_dir)

func _active_player_shape(p: Player) -> CollisionShape2D:
	for node_name in ["CollisionMorph", "CollisionCrouch", "CollisionStand"]:
		var node := p.get_node_or_null(node_name) as CollisionShape2D
		if node != null and not node.disabled:
			return node
	return null

func _world_rect_hits(rect: Rect2, p: Player) -> bool:
	var player_shape := _active_player_shape(p)
	if player_shape == null: return false
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	return shape.collide(Transform2D(0.0, rect.get_center()), player_shape.shape, player_shape.global_transform)

func _weapon_rect_hits(rect: Rect2, p: Player) -> bool:
	if attack_direction < 0.0: rect.position.x = -rect.end.x
	rect.position += global_position
	return _world_rect_hits(rect, p)

func _night_spike_location() -> Vector2:
	var x := target.global_position.x if is_instance_valid(target) else global_position.x + attack_direction * 75.0
	var left := get_parent().get_node_or_null("ArenaBarrier") as Node2D
	var right := get_parent().get_node_or_null("Seal") as Node2D
	if left != null and right != null:
		x = clampf(x, left.global_position.x + 33.0, right.global_position.x - 33.0)
	var floor_y := global_position.y + 1.0
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x, floor_y - 160.0), Vector2(x, floor_y + 40.0), 3)
	var result := get_world_2d().direct_space_state.intersect_ray(ray)
	if not result.is_empty():
		floor_y = float(result.position.y)
	return Vector2(x, floor_y)

func _night_spike_fraction() -> float:
	var age := attack_elapsed - NIGHT_SPIKE_WARNING
	if age < 0.0: return 0.0
	if age < NIGHT_SPIKE_RISE: return age / NIGHT_SPIKE_RISE
	if age < NIGHT_SPIKE_RISE + NIGHT_SPIKE_HOLD: return 1.0
	return clampf(1.0 - (age - NIGHT_SPIKE_RISE - NIGHT_SPIKE_HOLD) / NIGHT_SPIKE_FALL, 0.0, 1.0)

func _night_spike_polygon(index: int, fraction: float) -> PackedVector2Array:
	var x := -NIGHT_SPIKE_WIDTH * 0.5 + float(index) * 18.0
	var height := NIGHT_SPIKE_HEIGHT * fraction * (1.0 if index == 1 else 0.85)
	return PackedVector2Array([Vector2(x,0), Vector2(x+8.0,-height), Vector2(x+18.0,0)])

func _update_night_special(valid: bool) -> void:
	velocity.x = 0.0
	var warning := NIGHT_SPIKE_WARNING if attack_variant == 2 else NIGHT_WAVE_WARNING
	if attack_elapsed >= warning and not release_done:
		release_done = true
		animated.play("attack", 1.0)
		animated.set_frame_and_progress(9, 0.0)
		if attack_variant == 3:
			pulse_center = global_position
			pulse_time = 0.0
			pulse_hit = false
			pulse_radius = 0.0
			pulse_previous = 0.0
			pulse_damage = attack_damage * 0.85
	if attack_variant == 2 and release_done:
		var fraction := _night_spike_fraction()
		if valid and fraction > 0.05 and not night_spike_hit:
			var player_shape := _active_player_shape(target)
			if player_shape != null:
				for index in range(3):
					var shape := ConvexPolygonShape2D.new()
					shape.points = _night_spike_polygon(index, fraction)
					if shape.collide(Transform2D(0.0, night_spike_center), player_shape.shape, player_shape.global_transform):
						night_spike_hit = target.take_damage(attack_damage, night_spike_center)
						if night_spike_hit: break
	var end_time := warning + (NIGHT_SPIKE_RISE + NIGHT_SPIKE_HOLD + NIGHT_SPIKE_FALL if attack_variant == 2 else 0.64)
	if attack_elapsed >= end_time:
		night_spike_visible = false
		mode = "recover"
		wait_time = 0.82
		_play("idle")

func _draw_night_special() -> void:
	if kind != "nightborne" or mode != "attack": return
	if attack_variant == 2 and night_spike_visible:
		var origin := to_local(night_spike_center)
		if not release_done:
			var progress := clampf(attack_elapsed / NIGHT_SPIKE_WARNING,0.0,1.0)
			var rect := Rect2(origin + Vector2(-NIGHT_SPIKE_WIDTH*0.5,-5), Vector2(NIGHT_SPIKE_WIDTH,5))
			draw_rect(rect,Color(0.75,0.15,0.36,0.22+progress*0.38))
			draw_rect(rect,Color("ffb16c"),false,1.0)
			draw_line(rect.position,rect.position+Vector2(rect.size.x*progress,0),Color("ffe0a0"),2.0)
			for index in range(3):
				var at := origin + Vector2(-18.0+index*18.0,-7.0)
				draw_polyline(PackedVector2Array([at+Vector2(-4,2),at+Vector2(0,-4),at+Vector2(4,2)]),Color("e898b9"),1.2,true)
		else:
			var fraction := _night_spike_fraction()
			if fraction > 0.0:
				for index in range(3):
					var points := _night_spike_polygon(index,fraction)
					for i in range(points.size()): points[i] += origin
					draw_colored_polygon(points,Color("a93f78"))
					draw_polyline(PackedVector2Array([points[0],points[1],points[2]]),Color("ef9bcc"),1.5,true)
	elif attack_variant == 3 and not release_done:
		var progress := clampf(attack_elapsed/NIGHT_WAVE_WARNING,0.0,1.0)
		draw_line(Vector2(-26, -2),Vector2(26,-2),Color(0.86,0.49,0.94,0.3+progress*0.7),3.0,true)
		draw_arc(Vector2(0,-14),18.0+progress*12.0,PI,TAU,24,Color("dfb3fa"),1.6,true)

func _fire_projectiles(valid: bool) -> void:
	var origin := global_position + Vector2(attack_direction * 23.0, -25.0)
	if kind == "nightborne":
		# Original energy orb: one horizontal projectile at weapon height.
		projectiles.append({"pos": origin, "vel": Vector2(attack_direction * 245.0, 0), "life": 0.95})
	else:
		var aim := Vector2(attack_direction, 0.0)
		if valid:
			var diff := target.global_position + Vector2(0,-23) - origin
			if absf(diff.x) > 12.0 and signf(diff.x) == attack_direction:
				aim = Vector2(attack_direction, clampf(diff.y / absf(diff.x), -0.65, 0.65)).normalized()
		for angle in [-0.24, 0.0, 0.24]:
			projectiles.append({"pos": origin, "vel": aim.rotated(float(angle)) * 250.0, "life": 1.45})

func _update_projectiles(delta: float, valid: bool) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[i]
		var old: Vector2 = shot["pos"]
		var shot_velocity: Vector2 = shot["vel"]
		var next: Vector2 = old + shot_velocity * delta
		shot["life"] = float(shot["life"]) - delta
		var ray := PhysicsRayQueryParameters2D.create(old, next, 3)
		if float(shot["life"]) <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
			projectiles.remove_at(i)
			continue
		shot["pos"] = next
		var player_shape := _active_player_shape(target) if valid else null
		if player_shape != null:
			var circle := CircleShape2D.new()
			circle.radius = SHOT_RADIUS
			if circle.collide(Transform2D(0.0, next), player_shape.shape, player_shape.global_transform):
				target.take_damage(attack_damage, old)
				projectiles.remove_at(i)
				continue
		projectiles[i] = shot


func _update_pulse(delta: float, valid: bool) -> void:
	if pulse_time < 0.0:
		return
	pulse_time += delta
	pulse_previous = pulse_radius
	pulse_radius = minf(225.0, pulse_time * 365.0)
	if valid and not pulse_hit:
		for dir in [-1.0, 1.0]:
			var x1 := pulse_center.x + float(dir) * pulse_previous
			var x2 := pulse_center.x + float(dir) * pulse_radius
			var box := Rect2(minf(x1,x2)-9.0, pulse_center.y-24.0, absf(x2-x1)+18.0, 24.0)
			if _world_rect_hits(box, target) and _clear_path(target):
				pulse_hit = target.take_damage(pulse_damage, pulse_center)
				if pulse_hit: break
	if pulse_time >= 0.64:
		pulse_time = -1.0

func _clear_path(p: Player) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0,-17), p.global_position + Vector2(0,-17), 3)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hit.damage <= 0.0 or not _arena_active(): return
	var old := health
	health = maxf(0.0, health - hit.damage)
	if is_zero_approx(health): health=0.0
	hit.confirm_enemy_damage(self, old - health)
	flash_time = 0.17
	animated.self_modulate = Color(1.0,0.30,0.30)
	aggro_time = 2.0
	queue_redraw()
	if hit_sound != null: AudioManager.play_world(hit_sound, global_position)
	if health <= 0.0001:
		die()
		return
	if kind == "archdemon" and mode == "recover":
		return
	if mode == "attack" and poise > 0:
		poise -= 1
		return
	# Avoid stun-locking the skeleton or boss with every consecutive swing.
	if stagger_cooldown > 0.0:
		return
	stagger_cooldown = 1.05 if kind == "archdemon" else 0.85 if kind == "skeleton" else 0.65
	if kind == "archdemon":
		pulse_time = -1.0
	night_spike_visible = false
	mode = "hurt"
	wait_time = 0.13 if kind in ["skeleton", "archdemon"] else 0.18 if _elite() or kind == "demonkin" else 0.23
	if animated.sprite_frames.has_animation("hurt"):
		animated.play("hurt")
	else:
		_play("idle")
	velocity.x = signf(global_position.x - hit.global_position.x) * 36.0

func _check_death_blast() -> void:
	if death_blast_hit or not is_instance_valid(animated) or animated.animation != &"death":
		return
	var index: int = animated.frame - 12
	if index < 0 or index >= DEATH_BLAST_RADII.size():
		return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or p.hp <= 0.0:
		return
	var player_shape := _active_player_shape(p)
	if player_shape == null or player_shape.shape == null:
		return
	var center: Vector2 = DEATH_BLAST_CENTERS[index]
	if animated.flip_h:
		center.x = -center.x
	center += animated.global_position
	var blast := CircleShape2D.new()
	blast.radius = DEATH_BLAST_RADII[index]
	if not blast.collide(Transform2D(0.0, center), player_shape.shape, player_shape.global_transform):
		return
	var ray := PhysicsRayQueryParameters2D.create(center, player_shape.global_position, 3)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	death_blast_hit = p.take_damage(death_blast_damage, center)

func die() -> void:
	if is_dead: return
	is_dead = true
	projectiles.clear()
	night_spike_visible = false
	health = 0.0
	pulse_time = -1.0
	velocity = Vector2.ZERO
	if not guardian_id.is_empty():
		SaveManager.persistent_data["guardian:" + guardian_id] = true
		SaveManager.persist_progress()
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
	if not is_dead:
		for shot in projectiles:
			var at := to_local(shot["pos"])
			var shot_velocity: Vector2 = shot["vel"]
			var dir := shot_velocity.normalized()
			var tint := Color("d898ff") if kind == "nightborne" else Color("f46791")
			draw_line(at - dir * 16.0, at, Color(tint, 0.45), 4.0, true)
			draw_circle(at, SHOT_RADIUS + 3.0, Color(tint, 0.17))
			draw_circle(at, SHOT_RADIUS, tint)
			draw_circle(at, 3.0, Color("fff0de"))
		if mode == "attack" and attack_variant == 2 and _elite() and not release_done:
			var at := Vector2(attack_direction * 23.0, -25.0)
			var tint := Color("d898ff") if kind == "nightborne" else Color("f46791")
			draw_arc(at, 8.0 + 3.0 * sin(attack_elapsed * 18.0), 0.0, TAU, 20, tint, 1.5, true)
	if pulse_time >= 0.0 and not is_dead:
		var origin := to_local(pulse_center) + Vector2(0, -12)
		var alpha := clampf(1.0 - pulse_time / 0.64, 0.0, 1.0)
		for sign_dir in [-1.0, 1.0]:
			var front := origin + Vector2(float(sign_dir) * pulse_radius, 0)
			var angle := PI if float(sign_dir) < 0.0 else 0.0
			draw_arc(front, 12.0, angle - 1.4, angle + 1.4, 14, Color(0.72,0.25,1.0,alpha), 3.0, true)
			draw_circle(front, 8.0, Color(0.50,0.12,0.85,alpha * 0.32))
	if not _elite() or not bar_visible: return
	var caption := "Arauto do Lamento" if kind == "nightborne" else "Vigia da Penumbra"
	if guardian_id == "nightborne": caption = "Vigia da Penumbra"
	elif guardian_id == "archdemon": caption = "Arauto do Lamento"
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(font, Vector2(-width * 0.5, -110), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.9,0.83,0.75))
	draw_rect(Rect2(-39,-105,78,5), Color(0.08,0.05,0.06))
	if health > 0.0:
		draw_rect(Rect2(-38,-104,76 * clampf(health/max_health,0.0,1.0),3), Color(0.7,0.24,0.24))

func _fell_into_void() -> bool:
	var scene := get_tree().current_scene
	if scene != null:
		var bounds := scene.get_node_or_null("LevelBounds")
		if bounds != null:
			return global_position.y > float(bounds.get("height")) + 70.0
	return global_position.y > home.y + 240.0
