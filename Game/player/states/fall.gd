
class_name PlayerStateFall extends PlayerState


@export var fall_gravity_multiplier: float = 1.165
@export var coyote_time: float = 0.125
@export var jump_buffer_time: float = 0.2


var coyote_timer: float = 0.0
var buffer_timer: float = 0.0


func init() -> void:
	pass


func enter() -> void:

	player.animation_player.play("jump")
	player.animation_player.pause()

	player.gravity_multiplier = fall_gravity_multiplier

	# Permite Coyote Time somente quando
	# sai de um estado terrestre
	if (
		player.previous_state == idle
		or player.previous_state == run
		or player.previous_state == crouch
	):

		coyote_timer = coyote_time

	else:

		coyote_timer = 0.0


func exit() -> void:

	player.gravity_multiplier = 1.0

	buffer_timer = 0.0


func handle_input(event: InputEvent) -> PlayerState:

	# Ataque durante a queda
	if event.is_action_pressed("attack"):
		return attack

	if event.is_action_pressed("jump"):

		# Salto normal ou Coyote Time
		if player.is_on_floor() or coyote_timer > 0.0:
			return jump

		# Salto duplo
		if player.can_double_jump():
			return double_jump_state

		# Armazena o comando de salto
		buffer_timer = jump_buffer_time

	return next_state


func process(_delta: float) -> PlayerState:

	coyote_timer = maxf(
		coyote_timer - _delta,
		0.0
	)

	buffer_timer = maxf(
		buffer_timer - _delta,
		0.0
	)

	set_jump_frame()

	return next_state


func physics_process(_delta: float) -> PlayerState:

	if player.is_on_floor():

		# Executa o salto armazenado
		if buffer_timer > 0.0:
			return jump

		return idle

	player.velocity.x = (
		player.direction.x * player.move_speed
	)

	return next_state


func set_jump_frame() -> void:

	var frame: float = remap(
		player.velocity.y,
		0.0,
		player.max_fall_velocity,
		0.5,
		1.0
	)

	frame = clampf(frame, 0.5, 1.0)

	player.animation_player.seek(frame, true)
