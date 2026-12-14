class_name PlayerStateGroundSlam extends PlayerState

@export_category("Ground Slam Settings")
@export var preparation_duration: float = 0.12
@export var slam_speed: float = 650.0
@export var recovery_duration: float = 0.25
@export var slam_damage: float = 3.0
@export var hitbox_duration: float = 0.12

@export_category("Upgraded Ground Slam")
@export var upgraded_slam_speed: float = 800.0
@export var upgraded_slam_damage: float = 6.0
@export var upgraded_hitbox_width: float = 150.0
@export var upgraded_recovery_protection: float = 0.18
@export var upgraded_player_tint: Color = Color(0.72, 0.72, 0.72, 1.0)

@export_category("Audio")
@export var impact_sound: AudioStream
@export var upgraded_impact_sound: AudioStream

enum Phase {PREPARATION, FALLING, RECOVERY}
var phase: Phase = Phase.PREPARATION
var timer: float = 0.0
var upgraded: bool = false
var protection_remaining: float = 0.0
var impact_shape: CollisionShape2D
var original_shape: Shape2D
var upgraded_shape: RectangleShape2D
var original_sprite_color: Color = Color.WHITE
var tint_applied: bool = false


func init() -> void:
	# Localiza a forma existente, sem alterar a mascara de colisao.
	for child in player.slam_attack_area.get_children():
		if child is CollisionShape2D:
			impact_shape = child as CollisionShape2D
			break
	if is_instance_valid(impact_shape):
		original_shape = impact_shape.shape
		if original_shape is RectangleShape2D:
			upgraded_shape = original_shape.duplicate() as RectangleShape2D
		else:
			push_warning("Impacto da Forja: SlamAttackArea precisa de RectangleShape2D para ampliar o alcance.")
	else:
		push_warning("Impacto da Forja: CollisionShape2D nao encontrada.")


func enter() -> void:
	next_state = null
	phase = Phase.PREPARATION
	timer = preparation_duration
	upgraded = player.has_upgraded_ground_slam()
	protection_remaining = 0.0
	player.slam_invulnerable = false
	player.gravity_multiplier = 0.0
	player.velocity = Vector2.ZERO
	player.animation_player.play("ground_slam_prepare")
	player.animation_player.advance(0.0)
	player.attack_sprite.visible = false
	if upgraded:
		player.ability_visuals.upgraded_slam_prepare()


func exit() -> void:
	timer = 0.0
	next_state = null
	protection_remaining = 0.0
	player.slam_invulnerable = false
	player.gravity_multiplier = 1.0
	player.velocity.x = 0.0
	player.slam_attack_area.call_deferred("set_activate", false)
	if upgraded:
		player.slam_attack_area.damage = slam_damage
		if is_instance_valid(impact_shape) and original_shape != null:
			impact_shape.set_deferred("shape", original_shape)
	restore_sprite_color()
	upgraded = false


func get_active_slam_speed() -> float:
	return upgraded_slam_speed if upgraded else slam_speed


func handle_input(_event: InputEvent) -> PlayerState:
	return null


func process(_delta: float) -> PlayerState:
	return null


func physics_process(delta: float) -> PlayerState:
	match phase:
		Phase.PREPARATION:
			player.velocity = Vector2.ZERO
			if player.is_on_floor():
				return finish_slam()
			timer -= delta
			if timer <= 0.0:
				start_falling()

		Phase.FALLING:
			if player.is_on_floor():
				land_impact()
			else:
				player.velocity.x = 0.0
				player.velocity.y = get_active_slam_speed()
				if upgraded:
					player.ability_visuals.upgraded_slam_fall_update(delta)
				else:
					player.ability_visuals.slam_fall_update(delta)

		Phase.RECOVERY:
			player.velocity.x = 0.0
			if upgraded:
				protection_remaining = maxf(0.0, protection_remaining - delta)
				player.slam_invulnerable = protection_remaining > 0.0
				if not player.slam_invulnerable:
					restore_sprite_color()
			timer -= delta
			if timer <= 0.0:
				return finish_slam()
	return null


func start_falling() -> void:
	phase = Phase.FALLING
	player.velocity.x = 0.0
	player.velocity.y = get_active_slam_speed()
	player.animation_player.play("ground_slam")
	player.animation_player.advance(0.0)
	if upgraded:
		player.slam_invulnerable = true
		apply_shadow_tint()
		player.ability_visuals.upgraded_slam_fall_start()
	else:
		player.ability_visuals.slam_fall_start()


func land_impact() -> void:
	phase = Phase.RECOVERY
	timer = recovery_duration
	player.velocity = Vector2.ZERO
	player.gravity_multiplier = 1.0
	player.animation_player.play("ground_slam_land")
	player.animation_player.advance(0.0)

	if upgraded:
		protection_remaining = clampf(upgraded_recovery_protection, 0.0, recovery_duration)
		player.slam_invulnerable = protection_remaining > 0.0
		if not player.slam_invulnerable:
			restore_sprite_color()
		player.slam_attack_area.damage = upgraded_slam_damage
		var visual_radius: float = upgraded_hitbox_width * 0.5
		if is_instance_valid(impact_shape) and upgraded_shape != null:
			# Recurso duplicado: o Slam basico nao perde sua forma original.
			upgraded_shape.size = Vector2(maxf(upgraded_hitbox_width, 1.0), (original_shape as RectangleShape2D).size.y)
			impact_shape.shape = upgraded_shape
			visual_radius = upgraded_shape.size.x * absf(impact_shape.global_scale.x) * 0.5
		elif is_instance_valid(impact_shape) and original_shape != null:
			visual_radius = player.ability_visuals.slam_wave_radius
		player.slam_attack_area.activate(hitbox_duration)
		player.ability_visuals.upgraded_ground_slam_effect(visual_radius)
	else:
		player.slam_attack_area.damage = slam_damage
		player.slam_attack_area.activate(hitbox_duration)
		player.ability_visuals.ground_slam_effect()

	var sound: AudioStream = impact_sound
	if upgraded and upgraded_impact_sound != null:
		sound = upgraded_impact_sound
	if sound == null:
		sound = AudioManager.land
	if sound != null:
		AudioManager.play_world(sound, player.global_position)


func apply_shadow_tint() -> void:
	original_sprite_color = player.sprite.self_modulate
	tint_applied = true
	player.sprite.self_modulate = Color(original_sprite_color.r * upgraded_player_tint.r, original_sprite_color.g * upgraded_player_tint.g, original_sprite_color.b * upgraded_player_tint.b, original_sprite_color.a)


func restore_sprite_color() -> void:
	if not tint_applied:
		return
	var current_alpha: float = player.sprite.self_modulate.a
	player.sprite.self_modulate = Color(original_sprite_color.r, original_sprite_color.g, original_sprite_color.b, current_alpha)
	tint_applied = false


func finish_slam() -> PlayerState:
	if not player.is_on_floor():
		return fall
	var input_direction: float = Input.get_axis("left", "right")
	if not is_zero_approx(input_direction):
		return run
	return idle
