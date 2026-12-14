
extends EnemyState


func enter() -> void:

	enemy.play_animation("move")


func physics_update(_delta: float) -> void:

	# Detectou o jogador
	if enemy.has_target():

		enemy.change_state(enemy.chase_state)

		return

	# Encontrou parede ou precipicio
	if not enemy.can_walk():

		# Inverte a direcao
		enemy.set_facing(-enemy.facing)

		enemy.velocity.x = 0.0

		enemy.change_state(enemy.idle_state)

		return

	# Movimentacao normal
	enemy.velocity.x = (
		enemy.facing * enemy.patrol_speed
	)
