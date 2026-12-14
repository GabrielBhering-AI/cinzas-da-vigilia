
extends EnemyState


@export var idle_duration: float = 0.6

var timer: float = 0.0


func enter() -> void:

	timer = idle_duration

	enemy.velocity.x = 0.0

	enemy.play_animation("idle")


func physics_update(delta: float) -> void:

	# Se encontrar o jogador, inicia a perseguicao
	if enemy.has_target():

		enemy.change_state(enemy.chase_state)

		return

	timer -= delta

	# Depois de esperar, comeca a patrulhar
	if timer <= 0.0:

		enemy.change_state(enemy.patrol_state)
