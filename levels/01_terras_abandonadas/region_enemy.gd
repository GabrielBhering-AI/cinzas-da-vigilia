extends Slime
## V67 regional AI. Attack directions lock at the end of the anticipation, not during the strike.
@export_enum("slime", "hound", "sentinel", "wretch", "idol") var kind: String = "slime"
@export var elite: bool = false
const ART := "res://levels/01_terras_abandonadas/art/v67/"
const CRIMSON := preload("res://levels/01_terras_abandonadas/art/v67/slime_crimson.png")
var pose: Sprite2D
var idle_texture: Texture2D
var attack_texture: Texture2D
var phase: String = "patrol"
var remaining: float = 0.0
var windup: float = 0.42
var active_time: float = 0.24
var recovery: float = 0.65
var reach: float = 45.0
var sight: float = 150.0
var body_height: float = 25.0
var pose_height: float = 45.0
var pose_scale: float = 1.0
var did_hit: bool = false
var home: Vector2
var clock: float = 0.0
var hurt_flash: float = 0.0
var poise: int = 0
var anim_name: String = ""
var start_direction: float = 1.0
var attack_sequence: int = 0
var chain_pending: bool = false

func _ready() -> void:
	health = max_health
	home = global_position
	attack_area.damage = attack_damage
	attack_area.set_deferred("monitoring", false)
	$ContactArea.set_deferred("monitoring", false)
	$ContactArea.set_physics_process(false)
	$SlimeVisual.process_mode = Node.PROCESS_MODE_DISABLED
	damage_area.damage_taken.connect(_on_damage_taken)
	match kind:
		"slime":
			reach = 54.0; windup = 0.38; active_time = 0.48; recovery = 0.82
			body_height = 18.0; sight = 142.0
			sprite.texture = CRIMSON
		"hound":
			reach = 68.0; windup = 0.34; active_time = 0.34; recovery = 0.76
			body_height = 26.0; pose_height = 43.0; sight = 190.0
		"sentinel":
			reach = 51.0; windup = 0.60; active_time = 0.24; recovery = 0.92
			body_height = 44.0; pose_height = 77.0; sight = 165.0
		"wretch":
			reach = 48.0; windup = 0.50; active_time = 0.25; recovery = 0.80
			body_height = 38.0; pose_height = 55.0; sight = 155.0
		"idol":
			reach = 67.0; windup = 0.72; active_time = 0.32; recovery = 1.18
			body_height = 45.0; pose_height = 62.0; sight = 105.0
	if elite:
		pose_height *= 1.20
		body_height *= 1.12
		reach += 9.0
		recovery *= 0.88
		poise = 2
	if kind != "slime":
		sprite.hide()
		idle_texture = load(ART + kind + "_idle.png") as Texture2D
		attack_texture = load(ART + kind + "_attack.png") as Texture2D
		pose = Sprite2D.new()
		pose.centered = false
		pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(pose)
		pose_scale = pose_height / float(idle_texture.get_height())
		if kind == "wretch" or kind == "idol":
			var glow := PointLight2D.new()
			glow.texture = preload("res://levels/01_terras_abandonadas/art/v66/light_radial.png")
			glow.color = Color(1.0, 0.34, 0.16)
			glow.energy = 0.31 if kind == "wretch" else 0.24
			glow.texture_scale = 0.34
			glow.position = Vector2(0, -body_height * 0.65)
			add_child(glow)
		var bw: float = 32.0 if kind == "hound" or kind == "idol" else 23.0
		_resize_shape($CollisionShape2D, Vector2(bw, body_height), Vector2(0, -body_height * 0.5 + 1.0))
		_resize_shape($DamageArea/CollisionShape2D, Vector2(bw + 7.0, body_height + 4.0), Vector2(0, -body_height * 0.5))
		ground_check.position.x = bw * 0.5 + 5.0
		wall_check.position.y = -body_height * 0.55
		wall_check.target_position.x = bw * 0.5 + 5.0
	else:
		_play_slime("idle")
	set_facing(1.0)
	_update_pose()

func _resize_shape(node: CollisionShape2D, dimensions: Vector2, offset: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	node.shape = shape
	node.position = offset

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if SceneManager.is_transitioning or SaveManager.is_loading:
		return
	clock += delta
	hurt_flash = maxf(0.0, hurt_flash - delta)
	remaining -= delta
	velocity.y = minf(velocity.y + gravity * delta, max_fall_velocity)
	target = get_tree().get_first_node_in_group("Player") as Player
	var valid: bool = is_instance_valid(target) and target.hp > 0.0
	var dx: float = target.global_position.x - global_position.x if valid else 100000.0
	var dy: float = target.global_position.y - global_position.y if valid else 100000.0
	var near: bool = valid and absf(dx) <= sight and absf(dy) <= 48.0 and _clear_path(target)
	match phase:
		"patrol":
			if near:
				if absf(dx) > 3.0:
					set_facing(signf(dx))
				if absf(dx) <= reach and absf(dy) <= 34.0 and is_on_floor():
					phase = "windup"; remaining = windup; velocity.x = 0.0; did_hit = false
					attack_sequence += 1
					chain_pending = elite and attack_sequence % 2 == 0
					if kind == "slime": _play_slime("attack")
				elif kind != "idol" and can_walk():
					velocity.x = facing * chase_speed
				else:
					velocity.x = 0.0
			else:
				if kind == "idol":
					velocity.x = 0.0
				else:
					if absf(global_position.x - home.x) > 120.0 or not can_walk():
						set_facing(-facing)
					velocity.x = facing * patrol_speed if can_walk() else 0.0
			if kind == "slime" and phase == "patrol": _play_slime("move" if absf(velocity.x) > 1.0 else "idle")
		"windup":
			velocity.x = 0.0
			if remaining <= 0.0:
				if valid and absf(dx) > 3.0: set_facing(signf(dx))
				start_direction = facing
				phase = "strike"; remaining = active_time
				if kind == "slime":
					velocity.y = -205.0
				elif kind == "hound":
					velocity.y = -105.0
		"strike":
			if kind == "slime" or kind == "hound":
				velocity.x = start_direction * (142.0 if kind == "slime" else 172.0) if can_walk() else 0.0
			else:
				velocity.x = 0.0
			if valid and not did_hit:
				var strike_reach: float = 25.0 if kind == "slime" else (38.0 if kind == "hound" else reach)
				var in_front: bool = kind == "idol" or dx * start_direction >= -8.0
				if absf(dx) <= strike_reach and absf(dy) <= body_height + 15.0 and in_front and _clear_path(target):
					did_hit = target.take_damage(attack_damage, global_position)
			if remaining <= 0.0:
				if chain_pending and near:
					chain_pending = false
					phase = "windup"; remaining = 0.43 if kind == "sentinel" else 0.62; velocity.x = 0.0; did_hit = false
				else:
					chain_pending = false
					phase = "recover"; remaining = recovery; velocity.x = 0.0
					if kind == "slime": _play_slime("idle")
		"recover", "stun":
			velocity.x = move_toward(velocity.x, 0.0, 450.0 * delta)
			if remaining <= 0.0: phase = "patrol"
	move_and_slide()
	if _fell_into_void():
		die()
		return
	_update_pose()

func _clear_path(p: Player) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0,-12), p.global_position + Vector2(0,-12), 3)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func _play_slime(name_to_play: String) -> void:
	if anim_name != name_to_play:
		anim_name = name_to_play
		play_animation(name_to_play)

func _update_pose() -> void:
	var color := Color.WHITE
	if phase == "windup": color = Color(1.0, 0.72 + 0.18 * sin(clock * 13.0), 0.65)
	if hurt_flash > 0.0: color = Color(1.0, 0.46, 0.40)
	if kind == "slime":
		sprite.self_modulate = color
		var deformation := Vector2.ONE
		if phase == "windup": deformation = Vector2(1.22, 0.72)
		elif phase == "strike": deformation = Vector2(0.86, 1.18)
		elif phase == "patrol": deformation = Vector2(1.0 + 0.04 * sin(clock * 10.0), 1.0 - 0.04 * sin(clock * 10.0))
		sprite.scale = deformation
		sprite.position.y = -16.0 * deformation.y
		return
	if not is_instance_valid(pose): return
	var attacking: bool = phase == "strike"
	pose.texture = attack_texture if attacking else idle_texture
	var sx: float = pose_scale
	var sy: float = pose_scale
	if phase == "windup": sy *= 0.94 + 0.03 * sin(clock * 13.0)
	elif phase == "patrol" and absf(velocity.x) > 1.0: sy *= 1.0 + 0.026 * sin(clock * 13.0)
	else: sy *= 1.0 + 0.009 * sin(clock * 3.0)
	var w: float = pose.texture.get_width() * sx
	var h: float = pose.texture.get_height() * sy
	var anchor: float = 0.5 if kind == "idol" or kind == "hound" else (0.31 if attacking else 0.43)
	pose.flip_h = facing < 0.0 and kind != "idol"
	if pose.flip_h: anchor = 1.0 - anchor
	pose.scale = Vector2(sx, sy)
	pose.position = Vector2(-w * anchor, -h + 1.0)
	pose.self_modulate = color

func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hit.damage <= 0.0: return
	var old: float = health
	health = maxf(0.0, health - hit.damage)
	hit.confirm_enemy_damage(self, old - health)
	hurt_flash = 0.13
	if hit_sound != null: AudioManager.play_world(hit_sound, global_position)
	if health <= 0.0:
		die(); return
	# Elites have limited poise so repeated swings cannot permanently prevent their attacks.
	if elite and (phase == "windup" or phase == "strike") and poise > 0:
		poise -= 1
		return
	if elite: poise = 2
	chain_pending = false
	phase = "stun"; remaining = 0.19 if elite else 0.27
	velocity.x = signf(global_position.x - hit.global_position.x) * (25.0 if elite else 55.0)
	if kind == "slime": _play_slime("take_damage")

func die() -> void:
	if is_dead: return
	is_dead = true; health = 0.0
	velocity = Vector2.ZERO
	damage_area.set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)
	attack_area.set_deferred("monitoring", false)
	if death_sound != null: AudioManager.play_world(death_sound, global_position)
	if kind == "slime": _play_slime("death")
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.48)
	fade.tween_callback(queue_free)

func _fell_into_void() -> bool:
	var scene := get_tree().current_scene
	if scene != null:
		var bounds := scene.get_node_or_null("LevelBounds")
		if bounds != null:
			return global_position.y > float(bounds.get("height")) + 70.0
	return global_position.y > home.y + 240.0
