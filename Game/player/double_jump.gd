
class_name PlayerStateDoubleJump extends PlayerState


@export var double_jump_velocity: float = 405.0
@export var double_jump_sound: AudioStream


func enter() -> void:

	# Consome o salto adicional
	player.air_jump_used = true

	# Aplica a força do segundo salto
	player.velocity.y = -get_jump_velocity()

	# Restaura a gravidade normal
	player.gravity_multiplier = 1.0

	# Reutiliza a animação de salto
	player.animation_player.play("double_jump")
	player.animation_player.pause()
	player.animation_player.seek(0.0, true)
	# Efeito visual do salto duplo
	player.ability_visuals.double_jump_effect()

	# Reproduz o som
	if double_jump_sound != null:

		AudioManager.play_world(
			double_jump_sound,
			player.global_position
		)

	else:

		AudioManager.play_world(
			AudioManager.jump,
			player.global_position
		)


func exit() -> void:
	pass


func handle_input(event: InputEvent) -> PlayerState:

	# Permite atacar durante o segundo salto
	if event.is_action_pressed("attack"):
		return attack

	# Permite controlar a altura do salto
	if event.is_action_released("jump"):
		return fall

	return next_state


func process(_delta: float) -> PlayerState:

	set_jump_frame()

	return next_state


func physics_process(_delta: float) -> PlayerState:

	if player.is_on_floor():
		return idle

	if player.velocity.y >= 0.0:
		return fall

	# Permite movimentação horizontal no ar
	player.velocity.x = (
		player.direction.x * player.move_speed
	)

	return next_state


func set_jump_frame() -> void:

	var frame: float = remap(
		player.velocity.y,
		-get_jump_velocity(),
		0.0,
		0.0,
		0.5
	)

	frame = clampf(frame, 0.0, 0.5)

	player.animation_player.seek(frame, true)


func get_jump_velocity() -> float:
	return double_jump_velocity * (1.12 if player.has_upgraded_double_jump() else 1.0)
