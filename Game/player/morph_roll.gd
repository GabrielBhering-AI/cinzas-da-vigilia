
class_name PlayerStateMorphRoll extends PlayerState


#region /// Export Variables

@export_category("Morph Roll Settings")

@export var roll_speed: float = 220.0
@export var roll_jump_velocity: float = 375.0
@export var roll_gravity_multiplier: float = 0.86
@export var roll_jump_buffer: float = 0.12

@export var morph_in_duration: float = 0.15
@export var morph_out_duration: float = 0.15

@export var rotate_ball: bool = true
@export var roll_visual_offset: Vector2 = Vector2.ZERO

@export_category("Audio")

@export var morph_in_sound: AudioStream
@export var morph_out_sound: AudioStream

#endregion


#region /// Runtime Variables

enum Phase {
	TRANSFORMING,
	ROLLING,
	UNTRANSFORMING
}

var phase: Phase = Phase.TRANSFORMING

var timer: float = 0.0
var exit_requested: bool = false
var jump_requested: bool = false
var jump_buffer_remaining: float = 0.0

var roll_angle: float = 0.0

var morph_center: Marker2D

var sprite_base_position: Vector2
var sprite_base_rotation: float
var sprite_base_flip_h: bool = false

#endregion



func enter() -> void:
	jump_requested = false
	jump_buffer_remaining = 0.0
	next_state = null
	exit_requested = false

	player.gravity_multiplier = 1.0
	player.velocity.x = 0.0

	# Guarda a configuracao original do sprite
	sprite_base_position = player.sprite.position
	sprite_base_rotation = player.sprite.rotation
	sprite_base_flip_h = player.sprite.flip_h

	morph_center = player.sprite.get_node(
		"MorphCenter"
	) as Marker2D

	roll_angle = 0.0

	player.attack_sprite.visible = false
	player.attack_area.set_activate(false)

	# Retorna ao rolamento depois de receber dano
	if player.morph_active:

		start_rolling()

		return

	phase = Phase.TRANSFORMING
	timer = morph_in_duration

	player.set_morph_form(true)

	player.animation_player.play("morph_in")
	player.animation_player.advance(0.0)

	if morph_in_sound != null:

		AudioManager.play_world(
			morph_in_sound,
			player.global_position
		)



func exit() -> void:
	jump_requested = false
	jump_buffer_remaining = 0.0
	timer = 0.0
	next_state = null
	exit_requested = false

	player.velocity.x = 0.0
	player.gravity_multiplier = 1.0

	reset_roll_visual()

	# Nao restaura a colisao normal aqui.
	# O jogador pode receber dano dentro de um tunel.



func handle_input(event: InputEvent) -> PlayerState:

	# Somente aceita comandos enquanto transformado
	if phase != Phase.ROLLING:
		return null

	# Retorna para a forma humana
	if event.is_action_pressed("morph_roll"):

		exit_requested = true

	# Solicita um salto
	if event.is_action_pressed("jump"):

		jump_requested = true
		jump_buffer_remaining = roll_jump_buffer

	return null



func process(_delta: float) -> PlayerState:

	return null



func physics_process(delta: float) -> PlayerState:

	match phase:

		Phase.TRANSFORMING:

			player.velocity.x = 0.0

			timer -= delta

			if timer <= 0.0:

				start_rolling()

		Phase.ROLLING:

			# Movimentacao horizontal
			var axis: float = Input.get_axis(
				"left",
				"right"
			)

			player.velocity.x = axis * roll_speed

			# Atualiza a rotacao da esfera
			update_roll_visual(delta)

			# Verifica se deseja voltar ao normal
			if exit_requested:

				exit_requested = false

				if player.can_stand_up():

					jump_requested = false

					start_untransforming()

					return null

			# =====================================
			# MORPH JUMP
			# =====================================

			if jump_requested:
				jump_buffer_remaining = maxf(0.0, jump_buffer_remaining - delta)
				if player.is_on_floor():
					jump_requested = false
					jump_buffer_remaining = 0.0

					player.velocity.y = (
						-roll_jump_velocity
					)

					# Reproduz o som do salto
					AudioManager.play_world(
						AudioManager.jump,
						player.global_position
					)
				elif jump_buffer_remaining <= 0.0:
					jump_requested = false

		Phase.UNTRANSFORMING:

			player.velocity.x = 0.0

			# Verifica novamente se existe espaco
			if not player.can_stand_up():

				start_rolling()

				return null

			timer -= delta

			if timer <= 0.0:

				return finish_morph()

	return null


# =====================================
# ROLLING
# =====================================


func start_rolling() -> void:

	phase = Phase.ROLLING
	player.gravity_multiplier = roll_gravity_multiplier

	timer = 0.0

	reset_roll_visual()

	player.animation_player.play("morph_roll")
	player.animation_player.advance(0.0)

	# Impede o espelhamento da esfera
	player.sprite.flip_h = false

	# Centraliza a esfera antes de movimentar
	apply_roll_visual()

# =====================================
# UNTRANSFORMING
# =====================================

func start_untransforming() -> void:

	phase = Phase.UNTRANSFORMING
	player.gravity_multiplier = 1.0

	timer = morph_out_duration

	player.velocity.x = 0.0

	reset_roll_visual()

	player.animation_player.play("morph_out")
	player.animation_player.advance(0.0)

	if morph_out_sound != null:

		AudioManager.play_world(
			morph_out_sound,
			player.global_position
		)


# =====================================
# ROLL VISUAL
# =====================================


func update_roll_visual(_delta: float) -> void:

	if not rotate_ball:
		return

	var circle := (
		player.collision_morph.shape as CircleShape2D
	)

	if circle == null:
		return

	var radius: float = maxf(circle.radius, 1.0)

	# Distancia realmente percorrida
	var movement: float = player.get_position_delta().x

	# Calcula a rotacao a partir do deslocamento
	roll_angle = fposmod(
		roll_angle + movement / radius,
		TAU
	)

	apply_roll_visual()



func reset_roll_visual() -> void:

	roll_angle = 0.0

	player.sprite.position = sprite_base_position
	player.sprite.rotation = sprite_base_rotation
	player.sprite.flip_h = sprite_base_flip_h


# =====================================
# FINISH
# =====================================

func finish_morph() -> PlayerState:

	reset_roll_visual()

	# Restaura a colisao normal
	player.set_morph_form(false)

	if not player.is_on_floor():

		return fall

	var axis: float = Input.get_axis(
		"left",
		"right"
	)

	if not is_zero_approx(axis):

		return run

	return idle


func apply_roll_visual() -> void:

	# Mantem a esfera sem espelhamento
	player.sprite.flip_h = false

	# Aplica a rotacao
	player.sprite.rotation = (
		sprite_base_rotation + roll_angle
	)

	# Centro desejado da esfera
	var pivot: Vector2 = (
		player.collision_morph.position
		+ roll_visual_offset
	)

	# Calcula a posicao do centro visual
	var center_offset: Vector2 = (
		player.sprite.transform.basis_xform(
			morph_center.position
		)
	)

	# Mantem o centro visual fixo
	player.sprite.position = (
		pivot - center_offset
	)
