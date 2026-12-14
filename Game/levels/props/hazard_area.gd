@icon( "res://general/icons/hazard_area.svg" )
class_name HazardArea extends Area2D


#region /// Export Variables

@export var damage: float = 4.0
@export var repeat_interval: float = 0.2
@export var swing_angle: float = 13.0

#endregion


#region /// Onready Variables

@onready var visual_pivot: Node2D = $VisualPivot
@onready var damage_area: DamageArea = $DamageArea
@onready var damage_timer: Timer = $DamageTimer

#endregion


var swing_tween: Tween


func _ready() -> void:

	# Configura o timer de dano
	damage_timer.one_shot = false
	damage_timer.wait_time = maxf(
		repeat_interval,
		0.05
	)

	# Detecta quando o jogador encosta
	body_entered.connect(_on_body_entered)

	# Verifica dano enquanto o jogador permanece na area
	damage_timer.timeout.connect(
		_on_damage_timer_timeout
	)

	# Detecta quando a espada atinge o boneco
	damage_area.damage_taken.connect(
		_on_damage_taken
	)



# =====================================
# DANO POR CONTATO
# =====================================

func _on_body_entered(body: Node2D) -> void:

	if body is Player:

		var player: Player = body as Player

		# Causa dano ao jogador
		player.take_damage(
			damage,
			global_position
		)

		# Continua verificando o contato
		if damage_timer.is_stopped():
			damage_timer.start()



func _on_damage_timer_timeout() -> void:

	var found_player: bool = false

	for body in get_overlapping_bodies():

		if body is Player:

			found_player = true

			var player: Player = body as Player

			player.take_damage(
				damage,
				global_position
			)

	# Para o timer se nao houver jogador
	if not found_player:
		damage_timer.stop()



# =====================================
# REACAO AO ATAQUE DA ESPADA
# =====================================

func _on_damage_taken(attack_area: AttackArea) -> void:

	# Descobre de que lado veio o ataque
	var swing_direction: float = 1.0

	if attack_area.global_position.x > global_position.x:
		swing_direction = -1.0

	# Executa a animacao de balanco
	swing(swing_direction)



# =====================================
# ANIMACAO DE BALANCO
# =====================================

func swing(swing_direction: float) -> void:

	# Interrompe a animacao anterior
	if swing_tween and swing_tween.is_running():
		swing_tween.kill()

	# Preserve a posicao atual para reagir suavemente a golpes sucessivos.

	swing_tween = create_tween()

	swing_tween.set_trans(
		Tween.TRANS_SINE
	)

	swing_tween.set_ease(
		Tween.EASE_OUT
	)

	# Primeiro impacto
	swing_tween.tween_property(
		visual_pivot,
		"rotation_degrees",
		swing_angle * swing_direction,
		0.08
	)

	# Balanca para o lado contrario
	swing_tween.tween_property(
		visual_pivot,
		"rotation_degrees",
		-swing_angle * 0.55 * swing_direction,
		0.14
	)

	# Balanco menor
	swing_tween.tween_property(
		visual_pivot,
		"rotation_degrees",
		swing_angle * 0.25 * swing_direction,
		0.12
	)

	# Retorna suavemente ao normal
	swing_tween.tween_property(
		visual_pivot,
		"rotation_degrees",
		0.0,
		0.16
	)
