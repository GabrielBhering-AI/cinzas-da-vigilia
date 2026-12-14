
extends EnemyState


func enter() -> void:

	enemy.play_animation("move")


func physics_update(_delta: float) -> void:

	# Perdeu o jogador ou ele mudou de altura
	if not enemy.has_target():

		enemy.velocity.x = 0.0

		enemy.change_state(enemy.idle_state)

		return

	# Vira na direcao do jogador
	enemy.face_target()

	# Verifica a distancia de ataque
	if enemy.target_in_attack_range():

		enemy.velocity.x = 0.0

		if (
			enemy.attack_cooldown_timer <= 0.0
			and enemy.is_on_floor()
		):

			enemy.change_state(enemy.attack_state)

		else:

			enemy.play_animation("idle")

		return

	# Evita paredes e precipicios
	if not enemy.can_walk():

		enemy.velocity.x = 0.0

		enemy.play_animation("idle")

		return

	# Persegue o jogador
	enemy.play_animation("move")

	enemy.velocity.x = (
		enemy.facing * enemy.chase_speed
	)
