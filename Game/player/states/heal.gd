extends PlayerState
## Canal de cura: consome a carga somente quando completa; dano interrompe.
func enter() -> void:
	next_state = null
	player.heal_casting = true
	player.heal_progress = 0.0
	player.velocity.x = 0.0
	player.animation_player.play("heal")
	player.animation_player.advance(0.0)
	player.animation_player.pause()
	player.queue_redraw()

func exit() -> void:
	player.heal_casting = false
	player.heal_progress = 0.0
	player.queue_redraw()

func handle_input(_event: InputEvent) -> PlayerState:
	return null

func process(_delta: float) -> PlayerState:
	return null

func physics_process(delta: float) -> PlayerState:
	player.velocity.x = 0.0
	if not player.is_on_floor() or SaveManager.is_loading or SceneManager.is_transitioning:
		return idle if player.is_on_floor() else fall
	player.heal_progress = minf(1.0, player.heal_progress + delta / maxf(player.heal_cast_time, 0.05))
	player.animation_player.seek(player.heal_progress * 0.85, true)
	player.queue_redraw()
	if player.heal_progress >= 1.0:
		player.complete_heal()
		return idle
	return null
