
extends EnemyState


@export var stun_duration: float = 0.25
@export var knockback_friction: float = 450.0

var timer: float = 0.0


func enter() -> void:

	timer = stun_duration

	# Interrompe qualquer ataque
	enemy.attack_area.set_deferred(
		"monitoring",
		false
	)

	# Aplica o empurrao horizontal
	enemy.velocity.x = (
		enemy.knockback_direction
		* enemy.knockback_speed
	)

	# Aplica um pequeno impulso vertical
	enemy.velocity.y = -enemy.knockback_force

	# Feedback de dano
	enemy.sprite.modulate = Color(
		1.0,
		0.45,
		0.45
	)

	enemy.play_animation("take_damage")


func exit() -> void:

	enemy.sprite.modulate = Color.WHITE

	timer = 0.0


func physics_update(delta: float) -> void:

	timer -= delta

	# Reduz gradualmente o empurrao
	enemy.velocity.x = move_toward(
		enemy.velocity.x,
		0.0,
		knockback_friction * delta
	)

	# Recupera o controle
	if timer <= 0.0:

		if enemy.has_target():

			enemy.change_state(enemy.chase_state)

		else:

			enemy.change_state(enemy.idle_state)
