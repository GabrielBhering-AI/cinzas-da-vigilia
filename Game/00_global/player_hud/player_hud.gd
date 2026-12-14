
extends CanvasLayer

@export var hp_animation_speed: float = 25.0

@onready var hp_bar: TextureProgressBar = $Control/HPMarginContainer/NinePatchRect/HPBar

@onready var player: Player = get_parent() as Player
var heal_hud: Control


func _ready() -> void:
	if player == null:
		push_error("PlayerHud precisa ser filho do Player!")
		set_process(false)
		return

	hp_bar.min_value = 0.0
	hp_bar.max_value = maxf(player.max_hp, 1.0)
	hp_bar.step = 0.01
	hp_bar.value = clampf(player.hp, 0.0, hp_bar.max_value)
	heal_hud = preload("res://00_global/player_hud/heal_hud.gd").new()
	heal_hud.player = player
	$Control.add_child(heal_hud)
	heal_hud.position = Vector2(7, 23)
	heal_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE





func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return

	update_health_bar(delta)




func update_health_bar(delta: float) -> void:
	# Atualiza a capacidade maxima da barra
	hp_bar.max_value = maxf(player.max_hp, 1.0)

	# Define a vida que a barra deve mostrar
	var target_hp: float = clampf(
		player.hp, 0.0, hp_bar.max_value
	)

	# Move o preenchimento suavemente
	hp_bar.value = move_toward(
		hp_bar.value,
		target_hp,
		hp_animation_speed * delta
	)
