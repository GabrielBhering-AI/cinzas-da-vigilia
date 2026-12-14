
extends EnemyState


@export var death_duration: float = 0.6

var timer: float = 0.0


func enter() -> void:

	timer = death_duration

	# Interrompe a movimentacao horizontal
	enemy.velocity.x = 0.0

	# Restaura a cor
	enemy.sprite.modulate = Color.WHITE

	# Reproduz o som de morte
	if enemy.death_sound != null:

		AudioManager.play_world(
			enemy.death_sound,
			enemy.global_position
		)

	# Reproduz a animacao de morte
	enemy.play_animation("death")


func physics_update(delta: float) -> void:

	timer -= delta

	# Remove o inimigo ao finalizar
	if timer <= 0.0:

		enemy.queue_free()
