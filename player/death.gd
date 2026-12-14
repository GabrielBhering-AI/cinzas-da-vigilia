
class_name PlayerStateDeath extends PlayerState

@export var death_duration: float = 1.4
@export var death_sound: AudioStream


var death_timer: float = 0.0
var game_over_shown: bool = false


func enter() -> void:
	next_state = null

	death_timer = death_duration
	game_over_shown = false

	# Interrompe a movimentacao
	player.velocity = Vector2.ZERO
	
	# Reproduz o som de morte
	if death_sound != null:
		AudioManager.play_world(
			death_sound,
			player.global_position
		)


	# Desativa os ataques
	player.attack_area.set_deferred("monitoring", false)

	# Restaura a aparencia do personagem
	player.sprite.modulate = Color.WHITE
	player.sprite.self_modulate.a = 1.0

	# Reproduz a animacao de morte
	if player.animation_player.has_animation("death"):
		player.animation_player.play("death")
	else:
		player.animation_player.stop()


func exit() -> void:
	death_timer = 0.0

	player.sprite.modulate = Color.WHITE
	player.sprite.self_modulate.a = 1.0


func handle_input(_event: InputEvent) -> PlayerState:
	return null


func process(delta: float) -> PlayerState:
	if game_over_shown:
		return null

	death_timer -= delta

	# Aguarda a animacao terminar
	if death_timer <= 0.0:
		game_over_shown = true

		# Abre a tela de Game Over
		player.show_game_over()

	return null


func physics_process(_delta: float) -> PlayerState:
	return null
