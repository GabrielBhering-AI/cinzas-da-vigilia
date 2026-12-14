
class_name PlayerStateJump extends PlayerState


@export var jump_velocity: float = 450.0


func init() -> void:
	pass


func enter() -> void:

	player.animation_player.play("jump")
	player.animation_player.pause()

	player.velocity.y = -jump_velocity

	AudioManager.play_world(
		AudioManager.jump,
		player.global_position
	)

	# Trata o salto registrado pelo Jump Buffer
	if (
		player.previous_state == fall
		and not Input.is_action_pressed("jump")
	):

		await get_tree().physics_frame

		# Evita interromper outro estado
		if player.current_state != self:
			return

		player.velocity.y *= 0.5

		player.change_state(fall)


func exit() -> void:
	pass


func handle_input(event: InputEvent) -> PlayerState:

	# Ataque aéreo
	if event.is_action_pressed("attack"):
		return attack

	# Salto duplo
	if event.is_action_pressed("jump"):

		if player.can_double_jump():
			return double_jump_state

	# Altura variável do salto
	if event.is_action_released("jump"):
		return fall

	return next_state


func process(_delta: float) -> PlayerState:

	set_jump_frame()

	return next_state


func physics_process(_delta: float) -> PlayerState:

	if player.is_on_floor():
		return idle

	elif player.velocity.y >= 0.0:
		return fall

	player.velocity.x = (
		player.direction.x * player.move_speed
	)

	return next_state


func set_jump_frame() -> void:

	var frame: float = remap(
		player.velocity.y,
		-jump_velocity,
		0.0,
		0.0,
		0.5
	)

	frame = clampf(frame, 0.0, 0.5)

	player.animation_player.seek(frame, true)
