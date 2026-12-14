
extends EnemyState


@export var preparation_duration: float = 0.18

var preparation_timer: float = 0.0
var flight_time: float = 0.0
var has_jumped: bool = false


func enter() -> void:

	preparation_timer = preparation_duration

	flight_time = 0.0

	has_jumped = false

	enemy.velocity.x = 0.0

	enemy.face_target()

	enemy.play_animation("attack")


func exit() -> void:

	# Desativa a area de ataque
	enemy.attack_area.set_deferred(
		"monitoring",
		false
	)

	# Inicia o cooldown
	enemy.attack_cooldown_timer = (
		enemy.attack_cooldown
	)


func physics_update(delta: float) -> void:

	# Preparacao antes do salto
	if not has_jumped:

		enemy.velocity.x = 0.0

		preparation_timer -= delta

		if preparation_timer <= 0.0:

			if not enemy.target_in_attack_range():

				enemy.change_state(enemy.idle_state)

				return

			enemy.face_target()

			# Aplica o impulso horizontal
			enemy.velocity.x = (
				enemy.facing
				* enemy.jump_attack_speed
			)

			# Aplica o impulso vertical
			enemy.velocity.y = (
				-enemy.jump_attack_force
			)

			# Ativa o dano durante o salto
			enemy.attack_area.set_deferred(
				"monitoring",
				true
			)

			has_jumped = true

		return

	# Conta o tempo no ar
	flight_time += delta

	# Detecta a aterrissagem
	if (
		enemy.is_on_floor()
		and flight_time > 0.08
	):

		finish_attack()

	elif flight_time > 0.9:

		finish_attack()


func finish_attack() -> void:

	enemy.velocity.x = 0.0

	if enemy.has_target():

		enemy.change_state(enemy.chase_state)

	else:

		enemy.change_state(enemy.idle_state)
