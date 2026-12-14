
extends Node


#region /// References

@onready var enemy: Enemy = get_parent() as Enemy
@onready var sprite: Sprite2D = $"../Sprite2D"

#endregion


#region /// Idle Animation

@export_category("Idle Animation")

@export var idle_amplitude: float = 0.055
@export var idle_frequency: float = 1.4

#endregion


#region /// Movement Animation

@export_category("Movement Animation")

@export var movement_amplitude: float = 0.12
@export var movement_frequency: float = 3.0

#endregion


#region /// Attack Animation

@export_category("Attack Animation")

@export var preparation_scale: Vector2 = Vector2(1.35, 0.65)
@export var jump_scale: Vector2 = Vector2(0.75, 1.35)
@export var falling_scale: Vector2 = Vector2(0.88, 1.20)

#endregion


#region /// Landing Animation


@export_category("Landing Animation")

@export var landing_scale: Vector2 = Vector2(1.50, 0.50)
@export var rebound_scale: Vector2 = Vector2(0.85, 1.20)
@export var landing_duration: float = 0.35
@export var landing_hold_time: float = 0.08


#endregion


#region /// General Settings

@export_category("General Settings")

@export var deformation_speed: float = 25.0
@export var foot_pivot_y: float = 0.0

#endregion


#region /// Runtime Variables

var base_scale: Vector2 = Vector2.ONE
var base_position: Vector2 = Vector2.ZERO

var current_shape: Vector2 = Vector2.ONE

var idle_time: float = 0.0
var movement_phase: float = 0.0

var landing_elapsed: float = 0.0

var was_on_floor: bool = false
var floor_initialized: bool = false

#endregion


# =====================================
# INITIALIZATION
# =====================================

func _ready() -> void:

	base_scale = sprite.scale
	base_position = sprite.position

	landing_elapsed = landing_duration


# =====================================
# VISUAL UPDATE
# =====================================

func _physics_process(delta: float) -> void:

	if enemy.current_state == null:
		return

	# Verifica se esta no chao
	var grounded: bool = enemy.is_on_floor()

	# Detecta a aterrissagem
	if floor_initialized:

		if not was_on_floor and grounded:

			if not enemy.is_dead:
				landing_elapsed = 0.0

	was_on_floor = grounded
	floor_initialized = true

	# Atualiza o tempo da respiracao
	idle_time += delta

	# Preserva a animacao original de morte
	if enemy.is_dead:

		current_shape = Vector2.ONE
		apply_shape(current_shape)

		return

	# Define a deformacao desejada
	var target_shape: Vector2 = Vector2.ONE

	# STUN
	if enemy.current_state == enemy.stun_state:

		landing_elapsed = landing_duration

		target_shape = Vector2.ONE

	# ATERRISSAGEM
	
	# ATERRISSAGEM
	elif landing_elapsed < landing_duration:

		# Aplica a deformacao sem suavizacao adicional
		current_shape = get_landing_shape()

		apply_shape(current_shape)

		landing_elapsed += delta

		return


	# ATAQUE
	elif enemy.current_state == enemy.attack_state:

		target_shape = get_attack_shape()

	# NO AR
	elif not grounded:

		target_shape = get_air_shape()

	# MOVIMENTACAO
	elif absf(enemy.get_real_velocity().x) > 1.0:

		target_shape = get_movement_shape(delta)

	# IDLE
	else:

		target_shape = get_idle_shape()

	# Suaviza a deformacao
	var weight: float = (
		1.0 - exp(-deformation_speed * delta)
	)

	current_shape = current_shape.lerp(
		target_shape,
		weight
	)

	apply_shape(current_shape)


# =====================================
# IDLE ANIMATION
# =====================================

func get_idle_shape() -> Vector2:

	var breathing: float = sin(
		idle_time * TAU * idle_frequency
	) * idle_amplitude

	return Vector2(
		1.0 + breathing,
		1.0 - breathing
	)


# =====================================
# MOVEMENT ANIMATION
# =====================================

func get_movement_shape(delta: float) -> Vector2:

	var movement_speed: float = absf(
		enemy.get_real_velocity().x
	)

	var speed_multiplier: float = clampf(
		movement_speed / maxf(enemy.patrol_speed, 1.0),
		0.7,
		1.8
	)

	movement_phase += (
		delta
		* TAU
		* movement_frequency
		* speed_multiplier
	)

	var wave: float = sin(movement_phase)

	return Vector2(
		1.0 + wave * movement_amplitude,
		1.0 - wave * movement_amplitude
	)


# =====================================
# ATTACK ANIMATION
# =====================================

func get_attack_shape() -> Vector2:

	# Comprime antes de saltar
	if enemy.is_on_floor():

		return preparation_scale

	# Estica durante a subida
	if enemy.velocity.y < 0.0:

		return jump_scale

	# Deformacao durante a queda
	return falling_scale


# =====================================
# AIR ANIMATION
# =====================================

func get_air_shape() -> Vector2:

	if enemy.velocity.y < 0.0:

		return Vector2(0.88, 1.15)

	return Vector2(0.94, 1.10)


# =====================================
# LANDING ANIMATION
# =====================================


func get_landing_shape() -> Vector2:

	# Mantem o Slime achatado por um instante
	if landing_elapsed < landing_hold_time:

		return landing_scale

	# Calcula o progresso da recuperacao
	var progress: float = clampf(
		(landing_elapsed - landing_hold_time)
		/ maxf(landing_duration - landing_hold_time, 0.01),
		0.0,
		1.0
	)

	# Primeira etapa: efeito de rebote
	if progress < 0.40:

		var rebound_progress: float = progress / 0.40

		return landing_scale.lerp(
			rebound_scale,
			smoothstep(0.0, 1.0, rebound_progress)
		)

	# Segunda etapa: volta ao formato normal
	var recovery_progress: float = (
		(progress - 0.40) / 0.60
	)

	return rebound_scale.lerp(
		Vector2.ONE,
		smoothstep(0.0, 1.0, recovery_progress)
	)


# =====================================
# APPLY DEFORMATION
# =====================================

func apply_shape(shape: Vector2) -> void:

	# Deforma somente o sprite
	sprite.scale = base_scale * shape

	# Mantem a base do Slime alinhada
	sprite.position = base_position

	sprite.position.y = (
		foot_pivot_y
		+ (base_position.y - foot_pivot_y)
		* shape.y
	)
