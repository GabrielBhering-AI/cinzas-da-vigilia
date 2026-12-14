class_name PlayerStateAttack extends PlayerState


@export var speed: float = 150

var combo: int = 0
var combo_buffered: bool = false


@export var combo_extra_time: float = 0.4

var combo_waiting: bool = false
var combo_wait_timer: float = 0.0



@onready var attack_sprite_2d: Sprite2D = %AttackSprite2D
@export var dash_cancel_delay: float = 0.15

var attack_elapsed: float = 0.0
var dash_buffered: bool = false



# What happens when this state is initialized?
func init() -> void:
	attack_sprite_2d.visible = false
	pass


# What happens when we enter the state?
func enter() -> void:

	attack_elapsed = 0.0
	dash_buffered = false

	do_attack()

	player.animation_player.animation_finished.connect(
		_on_animation_finished
	)


# What happens when we exit this state?

func exit() -> void:

	combo_buffered = false
	combo_waiting = false
	combo_wait_timer = 0.0
	combo = 0

	# Limpa o comando de Dash
	dash_buffered = false
	attack_elapsed = 0.0

	player.animation_player.animation_finished.disconnect(
		_on_animation_finished
	)

	next_state = null

	attack_sprite_2d.visible = false

	# Desativa o dano quando o ataque e interrompido
	player.attack_area.set_activate(false)






func handle_input(_event: InputEvent) -> PlayerState:
	if _event.is_action_pressed("attack"):
		if combo_waiting:
			combo_waiting = false
			combo_wait_timer = 0.0
			combo = wrapi(combo + 1, 0, 2)
			do_attack()
		else:
			combo_buffered = true

	if _event.is_action_pressed("jump"):
		if player.is_on_floor() and player.velocity.y >= 0.0:
			return jump

	return null



#What happens each process tick in this state?



func process(delta: float) -> PlayerState:

	# Atualiza o tempo do ataque
	attack_elapsed += delta

	# Verifica se existe um Dash armazenado
	if dash_buffered:

		if not player.can_dash():

			dash_buffered = false

		elif attack_elapsed >= dash_cancel_delay * player.attack_duration / 0.30:

			dash_buffered = false

			return player.dash_state

		else:

			return null

	# Funcionamento normal do combo
	if combo_waiting:

		combo_wait_timer -= delta

		if combo_wait_timer <= 0.0:

			combo_waiting = false

			if player.is_on_floor():
				next_state = idle
			else:
				next_state = fall

	return next_state




#What happens each physics_process tick in this state?
func physics_process( _delta : float) -> PlayerState:
	player.velocity.x = player.direction.x * speed
	# Sample the training-dummy collision throughout the visible slash frames.
	# Enemy hit timing, damage and reach remain unchanged.
	if not combo_waiting and player.animation_player.is_playing():
		var animation_name := player.animation_player.current_animation
		if animation_name == &"attack" or animation_name == &"attack_2":
			var animation_time := player.animation_player.current_animation_position
			var sword_frame := mini(int(animation_time / 0.05), 3)
			if animation_name == &"attack_2":
				sword_frame += 4
			player.attack_area.check_training_swing(attack_sprite_2d, sword_frame)
	return null




func do_attack() -> void:

	# Reinicia o tempo a cada golpe do combo
	attack_elapsed = 0.0

	var anim_name: String = "attack"

	if combo > 0:
		anim_name = "attack_2"

	if combo == 0:

		AudioManager.play_world(
			AudioManager.attack_1,
			player.global_position
		)

	else:

		AudioManager.play_world(
			AudioManager.attack_2,
			player.global_position
		)

	var base_duration := player.animation_player.get_animation(anim_name).length
	var playback_speed := base_duration / player.attack_duration
	player.animation_player.play(anim_name, -1.0, playback_speed)
	player.attack_area.begin_training_swing()
	player.attack_area.activate(0.1 / playback_speed)





func _end_attack() -> void:
	if combo_buffered:
		combo_buffered = false
		combo = wrapi(combo + 1, 0, 2)
		do_attack()

	elif combo == 0:
		combo_waiting = true
		combo_wait_timer = combo_extra_time
		attack_sprite_2d.visible = false
		player.attack_area.set_activate(false)

	else:
		if player.is_on_floor():
			next_state = idle
		else:
			next_state = fall




func _on_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"attack" or anim_name == &"attack_2":
		_end_attack()
