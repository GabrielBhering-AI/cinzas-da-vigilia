extends Node

const MalgarScript = preload(
	"res://general/bosses/malgar/malgar.gd"
)

@export_category("General")
@export var shake_enabled: bool = true
@export var intensity_multiplier: float = 1.0
@export var shake_frequency: float = 25.0

@export_category("Heavy Slash")
@export var slash_strength: float = 1.5
@export var slash_duration: float = 0.12

@export_category("Fire Wave")
@export var wave_strength: float = 1.8
@export var wave_duration: float = 0.18

@export_category("Fire Explosion")
@export var explosion_strength: float = 3.5
@export var explosion_duration: float = 0.35

@export_category("Double Slash")
@export var first_slash_strength: float = 1.0
@export var first_slash_duration: float = 0.10

@export var second_slash_strength: float = 2.0
@export var second_slash_duration: float = 0.16

@export_category("Death")
@export var death_strength: float = 4.0
@export var death_duration: float = 0.45

@onready var boss: MalgarScript = (
	get_parent() as MalgarScript
)

var sprite: AnimatedSprite2D
var camera: Camera2D

var shake_left: float = 0.0
var shake_total: float = 0.0
var shake_strength: float = 0.0

var sample_left: float = 0.0
var sample_offset: Vector2 = Vector2.ZERO

var base_offset: Vector2 = Vector2.ZERO
var applied_offset: Vector2 = Vector2.ZERO

var swing_shaken: bool = false
var explosion_seen: bool = false


func _ready() -> void:
	if boss == null:
		push_error("BossCameraShake precisa ser filho do Malgar.")
		set_process(false)
		return

	sprite = boss.get_node_or_null(
		"AnimatedSprite2D"
	) as AnimatedSprite2D

	if sprite == null:
		push_error("AnimatedSprite2D nao encontrado.")
		set_process(false)
		return

	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_changed.connect(_on_animation_changed)

	boss.defeated.connect(_on_boss_defeated)


func _process(delta: float) -> void:
	_restore_camera_offset()

	if not shake_enabled:
		_cancel_shake()
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		_cancel_shake()
		return

	if not boss.active and not boss.is_dead:
		_cancel_shake()
		explosion_seen = false
		return

	if not boss.is_dead:
		_check_explosion()

	_update_shake(delta)


# ==========================================
# ATAQUES DE ESPADA E ONDA DE FOGO
# ==========================================

func _on_animation_changed() -> void:
	swing_shaken = false


func _on_frame_changed() -> void:
	if boss.is_dead or not boss.active:
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		return

	if sprite.animation != "attack":
		swing_shaken = false
		return

	if sprite.frame < boss.hit_start_frame:
		swing_shaken = false
		return

	if boss.state != MalgarScript.State.ATTACK:
		return

	if swing_shaken:
		return

	swing_shaken = true

	match boss.current_attack:

		MalgarScript.AttackType.SLASH:

			shake(
				slash_strength,
				slash_duration
			)

		MalgarScript.AttackType.FIRE_WAVE:

			shake(
				wave_strength,
				wave_duration
			)

		MalgarScript.AttackType.DOUBLE_SLASH:

			if boss.combo_step == 1:

				shake(
					first_slash_strength,
					first_slash_duration
				)

			elif boss.combo_step == 2:

				shake(
					second_slash_strength,
					second_slash_duration
				)


# ==========================================
# EXPLOSAO DE CHAMAS
# ==========================================

func _check_explosion() -> void:
	var effect = boss.active_explosion

	if not is_instance_valid(effect):
		explosion_seen = false
		return

	if effect.exploded and not explosion_seen:

		explosion_seen = true

		shake(
			explosion_strength,
			explosion_duration
		)


# ==========================================
# MORTE DO BOSS
# ==========================================

func _on_boss_defeated() -> void:
	shake(
		death_strength,
		death_duration
	)


# ==========================================
# SISTEMA DE CAMERA SHAKE
# ==========================================

func shake(
	strength: float,
	duration: float
) -> void:

	if not shake_enabled:
		return

	if strength <= 0.0 or duration <= 0.0:
		return

	if intensity_multiplier <= 0.0:
		return

	shake_strength = strength * intensity_multiplier

	shake_total = duration
	shake_left = duration

	sample_left = 0.0


func _update_shake(delta: float) -> void:
	if shake_left <= 0.0:
		return

	camera = get_viewport().get_camera_2d()

	if not is_instance_valid(camera):
		shake_left = maxf(0.0, shake_left - delta)
		return

	# Intensidade diminui ao longo do tempo.
	var progress: float = clampf(
		shake_left / maxf(shake_total, 0.001),
		0.0,
		1.0
	)

	var strength: float = (
		shake_strength * progress * progress
	)

	sample_left -= delta

	if sample_left <= 0.0:

		sample_left = (
			1.0 / maxf(shake_frequency, 1.0)
		)

		sample_offset = Vector2(
			randf_range(-1.0, 1.0),
			randf_range(-0.75, 0.75)
		).limit_length(1.0)

	# Preserva o offset original da camera.
	base_offset = camera.offset

	applied_offset = sample_offset * strength * Preferences.shake

	camera.offset = base_offset + applied_offset

	shake_left = maxf(
		0.0,
		shake_left - delta
	)


func _restore_camera_offset() -> void:
	if is_instance_valid(camera):

		var expected_offset: Vector2 = (
			base_offset + applied_offset
		)

		# Evita sobrescrever uma alteracao externa
		# feita por outro sistema de camera.
		if camera.offset.is_equal_approx(expected_offset):

			camera.offset = base_offset

	applied_offset = Vector2.ZERO
	camera = null


func _cancel_shake() -> void:
	_restore_camera_offset()

	shake_left = 0.0
	shake_total = 0.0
	shake_strength = 0.0

	sample_left = 0.0
	sample_offset = Vector2.ZERO


func _exit_tree() -> void:
	_restore_camera_offset()
