class_name PlayerStateIdle extends PlayerState


# What happens when this state is initialized?
func init() -> void:
	pass


# What happens when we enter the state?
func enter() -> void:
	player.animation_player.play( "idle" )
	pass


# What happens when we exit this state?
func exit() -> void:
	pass

# What happens when an input is pressed?


func handle_input(_event: InputEvent) -> PlayerState:
	if _event.is_action_pressed( "attack" ):
		return attack
	if _event.is_action_pressed("jump"):
		return jump
	return null



#What happens each process tick in this state?
func process( _delta : float) -> PlayerState:
	if player.direction.x != 0:
		return run
	elif player.direction.y > 0.5:
		return crouch
	return null

#What happens each physics_process tick in this state?
func physics_process( _delta : float) -> PlayerState:
	player.velocity.x = 0
	if player.is_on_floor() == false:
		return fall
	return next_state
