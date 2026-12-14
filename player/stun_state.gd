
class_name PlayerStateStun extends PlayerState


@export var stun_duration: float = 0.35
@export var knockback_speed: float = 160.0
@export var knockback_upward_speed: float = 110.0
@export var knockback_friction: float = 650.0


var timer: float = 0.0
var knockback_direction: float = 0.0
var morph_hit_pending: bool = false


func enter() -> void:

	timer = stun_duration
	next_state = null

	# Verifica se recebeu dano enquanto transformado
	morph_hit_pending = player.morph_active

	if player.morph_active:

		play_morph_hurt_animation()

	else:

		play_normal_hurt_animation()

	# Aplica o knockback
	player.velocity.x = (
		knockback_direction * knockback_speed
	)

	player.velocity.y = -knockback_upward_speed

	# Deixa o personagem vermelho
	player.sprite.modulate = Color(
		1.0, 0.5, 0.5
	)


func exit() -> void:

	timer = 0.0
	next_state = null
	morph_hit_pending = false

	# Restaura a posicao original antes
	# de retornar ao estado MorphRoll
	if player.morph_active:

		player.morph_state.reset_roll_visual()

	player.sprite.modulate = Color.WHITE


func handle_input(_event: InputEvent) -> PlayerState:

	return null


func process(delta: float) -> PlayerState:

	# Aguarda a verificacao de espaco
	if morph_hit_pending:

		return null

	timer -= delta

	if timer <= 0.0:

		if player.is_on_floor():

			return idle

		else:

			return fall

	return null


func physics_process(delta: float) -> PlayerState:

	# Reduz gradualmente o knockback horizontal
	player.velocity.x = move_toward(
		player.velocity.x,
		0.0,
		knockback_friction * delta
	)

	return null


# =====================================
# NORMAL HURT
# =====================================

func play_normal_hurt_animation() -> void:

	if player.animation_player.has_animation("take_damage"):

		player.animation_player.play("take_damage")
		player.animation_player.advance(0.0)

	elif player.animation_player.has_animation("hurt"):

		player.animation_player.play("hurt")
		player.animation_player.advance(0.0)

	else:

		player.animation_player.stop()


# =====================================
# MORPH HURT
# =====================================

func play_morph_hurt_animation() -> void:

	player.animation_player.play("morph_roll")
	player.animation_player.advance(0.0)

	# Mantem a esfera centralizada
	player.morph_state.apply_roll_visual()


# =====================================
# RESOLVE MORPH HIT
# =====================================

func resolve_morph_hit() -> bool:

	if not morph_hit_pending:
		return false

	morph_hit_pending = false

	if not player.morph_active:
		return false

	# Verifica se existe espaco para ficar em pe
	if player.can_stand_up():

		# Restaura a posicao do sprite humano
		player.morph_state.reset_roll_visual()

		# Cancela a transformacao
		player.set_morph_form(false)

		# Reproduz a animacao humana de dano
		play_normal_hurt_animation()

		player.sprite.modulate = Color(
			1.0, 0.5, 0.5
		)

		return true

	else:

		# Mantem a esfera centralizada
		play_morph_hurt_animation()

		player.sprite.modulate = Color(
			1.0, 0.5, 0.5
		)

	return false
