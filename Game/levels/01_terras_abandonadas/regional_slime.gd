extends Slime
## V71: quicker response, attack poise and shorter stagger windows.
@export var patrol_min_x: float = -1.0
@export var patrol_max_x: float = -1.0
@export var aggro_min_x: float = -1.0
var hurt_lock: float = 0.0
var hit_flash: float = 0.0

func _ready() -> void:
	super._ready()
	var detect_shape := CircleShape2D.new()
	detect_shape.radius = 195.0
	$DetectionArea/CollisionShape2D.shape = detect_shape
	target_height_tolerance = 58.0
	attack_range = 74.0
	attack_cooldown = 0.72
	jump_attack_speed = 158.0
	jump_attack_force = 235.0
	chase_speed = maxf(chase_speed, 72.0)
	patrol_speed = maxf(patrol_speed, 33.0)
	$ContactArea.contact_damage = attack_damage
	$States/Attack.preparation_duration = 0.18
	$States/Stun.stun_duration = 0.12
	$States/Idle.idle_duration = 0.14
	knockback_speed = 42.0
	knockback_force = 30.0

func _physics_process(delta: float) -> void:
	hurt_lock = maxf(0.0, hurt_lock - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	if patrol_min_x >= 0.0 and not is_dead and global_position.x <= patrol_min_x + 1.0 and velocity.x < 0.0:
		velocity.x = 0.0
		set_facing(1.0)
		if current_state == attack_state:
			change_state(idle_state)
	super._physics_process(delta)
	if patrol_max_x >= 0.0 and not is_dead and global_position.x >= patrol_max_x:
		global_position.x = patrol_max_x
		if velocity.x > 0.0:
			velocity.x = 0.0
			set_facing(-1.0)
			if current_state == attack_state or current_state == chase_state:
				change_state(idle_state)
	if patrol_min_x >= 0.0 and not is_dead and global_position.x < patrol_min_x:
		global_position.x = patrol_min_x
		velocity.x = maxf(velocity.x, 0.0)
		set_facing(1.0)
		if current_state == attack_state:
			change_state(idle_state)
	if not is_dead:
		sprite.self_modulate = Color(1.0,0.36,0.30) if hit_flash > 0.0 else Color.WHITE

func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hit.damage <= 0.0: return
	# A hit during the leap must not cancel the entire attack. The first hit outside a leap still staggers.
	var previous := health
	health = maxf(0.0, health - hit.damage)
	hit.confirm_enemy_damage(self, previous - health)
	hit_flash = 0.17
	if health <= 0.0001:
		die()
		return
	if hit_sound != null: AudioManager.play_world(hit_sound, global_position)
	if current_state == attack_state or hurt_lock > 0.0: return
	hurt_lock = 0.72
	knockback_direction = signf(global_position.x - hit.global_position.x)
	if is_zero_approx(knockback_direction): knockback_direction = -facing
	change_state(stun_state, true)

# Only slimes with an explicit entrance exclusion use this limit.
func update_target() -> void:
	super.update_target()
	if patrol_max_x >= 0.0 and is_instance_valid(target) and target.global_position.x > patrol_max_x:
		target = null
		if current_state == attack_state or current_state == chase_state:
			velocity.x = 0.0
			change_state(idle_state)
	if aggro_min_x >= 0.0 and is_instance_valid(target) and target.global_position.x < aggro_min_x:
		target = null
		if current_state == attack_state or current_state == chase_state:
			velocity.x = 0.0
			change_state(idle_state)
