class_name PlayerStateDash extends PlayerState


#region /// Export Variables

@export var dash_speed: float = 450.0
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.6

@export var dash_sound: AudioStream


@export_category("Upgraded Dash")

@export var upgraded_dash_sound: AudioStream

@export_range(1, 32, 1)
var enemy_collision_layer: int = 6


@export_category("Upgraded Dash Visual")

@export var upgraded_player_tint: Color = Color(
	0.70, 0.70, 0.70, 1.0
)

#endregion


#region /// Runtime Variables

var timer: float = 0.0
var dash_direction: float = 1.0

var upgraded: bool = false
var previous_enemy_mask: bool = false

var original_sprite_color: Color = Color.WHITE

#endregion


func init() -> void:
	pass


func enter() -> void:

	timer = dash_duration
	next_state = null

	# Define a direcao do Dash
	dash_direction = (
		-1.0 if player.sprite.flip_h else 1.0
	)

	# Inicia o cooldown
	player.dash_cooldown_remaining = dash_cooldown

	# Consome o Dash aereo
	if not player.is_on_floor():

		player.air_dash_used = true

	# Verifica se possui o aprimoramento
	upgraded = player.has_upgraded_dash()

	if upgraded:

		previous_enemy_mask = (
			player.get_collision_mask_value(
				enemy_collision_layer
			)
		)

		# Permite atravessar inimigos
		player.set_collision_mask_value(
			enemy_collision_layer,
			false
		)

		# Ativa a invulnerabilidade
		player.dash_invulnerable = true

	# Suspende temporariamente a gravidade
	player.gravity_multiplier = 0.0

	# Aplica o impulso horizontal
	player.velocity.x = (
		dash_direction * dash_speed
	)

	# Cancela o movimento vertical
	player.velocity.y = (
		10.0 if player.is_on_floor() else 0.0
	)

	# Reproduz a animacao
	player.animation_player.play("dash")
	player.animation_player.advance(0.0)

	# =====================================
	# EFEITOS VISUAIS
	# =====================================

	if upgraded:

		# Escurece levemente o personagem
		apply_shadow_tint()

		# Inicia os efeitos aprimorados
		player.ability_visuals.upgraded_dash_start(
			dash_direction
		)

	else:

		player.ability_visuals.dash_start()

	# =====================================
	# AUDIO
	# =====================================

	var sound: AudioStream = dash_sound

	if upgraded and upgraded_dash_sound != null:

		sound = upgraded_dash_sound

	if sound != null:

		AudioManager.play_world(
			sound,
			player.global_position
		)


func exit() -> void:

	timer = 0.0
	next_state = null

	if upgraded:

		# Restaura a colisao original
		player.set_collision_mask_value(
			enemy_collision_layer,
			previous_enemy_mask
		)

		# Restaura a aparencia original
		restore_sprite_color()

		# Encerra os efeitos aprimorados
		player.ability_visuals.upgraded_dash_end()

	# Encerra a invulnerabilidade
	player.dash_invulnerable = false

	upgraded = false

	# Restaura a gravidade
	player.gravity_multiplier = 1.0

	# Encerra o impulso
	player.velocity.x = 0.0


func handle_input(_event: InputEvent) -> PlayerState:

	return null


func process(_delta: float) -> PlayerState:

	return null


func physics_process(delta: float) -> PlayerState:

	timer -= delta

	# Consome o Dash aereo
	if not player.is_on_floor():

		player.air_dash_used = true

	# Encerra ao encontrar uma parede
	if player.is_on_wall():

		return finish_dash()

	# Encerra quando o tempo terminar
	if timer <= 0.0:

		return finish_dash()

	# =====================================
	# ATUALIZA OS EFEITOS VISUAIS
	# =====================================

	if upgraded:

		player.ability_visuals.upgraded_dash_update(
			delta,
			dash_direction
		)

	else:

		player.ability_visuals.dash_update(delta)

	# Mantem o impulso horizontal
	player.velocity.x = (
		dash_direction * dash_speed
	)

	# Mantem a altura durante o Dash
	player.velocity.y = (
		10.0 if player.is_on_floor() else 0.0
	)

	return null


# =====================================
# SHADOW TINT
# =====================================

func apply_shadow_tint() -> void:

	# Guarda a cor original do personagem
	original_sprite_color = player.sprite.self_modulate

	# Escurece somente o sprite principal
	# sem alterar sua transparencia
	player.sprite.self_modulate = Color(
		original_sprite_color.r * upgraded_player_tint.r,
		original_sprite_color.g * upgraded_player_tint.g,
		original_sprite_color.b * upgraded_player_tint.b,
		original_sprite_color.a
	)


func restore_sprite_color() -> void:

	# Preserva a transparencia atual
	var current_alpha: float = (
		player.sprite.self_modulate.a
	)

	# Restaura as cores originais
	player.sprite.self_modulate = Color(
		original_sprite_color.r,
		original_sprite_color.g,
		original_sprite_color.b,
		current_alpha
	)


# =====================================
# FINISH DASH
# =====================================

func finish_dash() -> PlayerState:

	if player.is_on_floor():

		var input_direction: float = Input.get_axis(
			"left",
			"right"
		)

		if not is_zero_approx(input_direction):

			return run

		return idle

	return fall
