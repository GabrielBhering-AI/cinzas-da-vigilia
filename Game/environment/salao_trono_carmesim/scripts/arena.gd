
extends Node2D

signal transition_started
signal phase_changed(phase: int)

const PORTAL_VIOLET = preload("res://environment/salao_trono_carmesim/efeitos/vortice_violeta.png")
const PORTAL_BLOOD = preload("res://environment/salao_trono_carmesim/efeitos/vortice_blood.png")

@export_enum("Violeta", "Blood") var initial_phase: int = 0
@export var transition_duration: float = 3.2
@export var ambient_enabled: bool = true

@onready var blood_art: Node2D = $Architecture/Blood

@onready var violet_fx: Node2D = $Magic/Violet
@onready var blood_fx: Node2D = $Magic/Blood

@onready var violet_rune: Sprite2D = $Magic/Violet/Rune
@onready var blood_rune: Sprite2D = $Magic/Blood/Rune

@onready var portal: Sprite2D = $Magic/TransitionPortal
@onready var particles: Node2D = $Magic/Particles

var phase: int = 0
var phase_mix: float = 0.0
var transitioning: bool = false
var elapsed: float = 0.0


# =====================================
# INICIALIZACAO
# =====================================

func _ready() -> void:
	set_phase(initial_phase)
	particles.visible = ambient_enabled

	hide_ritual_circle()


# =====================================
# ANIMACOES DO AMBIENTE
# =====================================

func _process(delta: float) -> void:
	elapsed += delta

	for group in [violet_fx, blood_fx]:

		for i in range(4):

			var flame: Sprite2D = group.get_node("Flame%d" % i)

			flame.frame = (
				int(elapsed * 12.0) + i * 3
			) % 12

			var glow: Sprite2D = group.get_node("Glow%d" % i)

			glow.modulate.a = (
				0.48 + 0.12 * sin(elapsed * 6.5 + i * 2.0)
			)

		var rune: Sprite2D = group.get_node("Rune")

		rune.frame = int(elapsed * 12.0) % 16

		var fog: Sprite2D = group.get_node("Fog")

		fog.position.x = (
			320.0 + 22.0 * sin(elapsed * 0.18)
		)

	portal.frame = int(elapsed * 15.0) % 24

	if transitioning:

		portal.texture = (
			PORTAL_BLOOD if phase_mix >= 0.5
			else PORTAL_VIOLET
		)

		portal.modulate.a = sin(
			PI * clampf(phase_mix, 0.0, 1.0)
		)

		portal.scale = Vector2.ONE * (
			0.65 + 0.85 * sin(PI * phase_mix)
		)

	particles.modulate = Color("ae61ff").lerp(
		Color("ff3852"),
		phase_mix
	)


# =====================================
# CONTROLE DO CIRCULO MAGICO
# =====================================

func show_ritual_circle() -> void:

	violet_rune.show()
	blood_rune.show()


func hide_ritual_circle() -> void:

	violet_rune.hide()
	blood_rune.hide()


# =====================================
# MISTURA DAS CORES DA ARENA
# =====================================

func _apply_mix(value: float) -> void:

	phase_mix = clampf(value, 0.0, 1.0)

	blood_art.modulate.a = phase_mix

	violet_fx.modulate.a = 1.0 - phase_mix
	blood_fx.modulate.a = phase_mix

	blood_art.visible = phase_mix > 0.0
	blood_fx.visible = phase_mix > 0.0
	violet_fx.visible = phase_mix < 1.0


# =====================================
# DEFINIR FASE DIRETAMENTE
# =====================================

func set_phase(value: int) -> void:

	if transitioning:
		return

	phase = clampi(value, 0, 1)

	_apply_mix(float(phase))

	portal.hide()
	hide_ritual_circle()

	phase_changed.emit(phase)


# =====================================
# TRANSICAO PARA O LICH KING
# =====================================

func transition_to_blood() -> void:

	if transitioning or phase == 1:
		return

	transitioning = true

	# O Eclipse do Trono substitui o circulo ritual antigo.
	hide_ritual_circle()

	portal.show()
	portal.modulate.a = 0.0

	transition_started.emit()

	var tween := create_tween()

	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_method(
		_apply_mix,
		phase_mix,
		1.0,
		maxf(0.2, transition_duration)
	)

	tween.finished.connect(_finish_transition)


# =====================================
# FINALIZAR TRANSICAO
# =====================================

func _finish_transition() -> void:

	transitioning = false
	phase = 1

	_apply_mix(1.0)

	portal.hide()
	hide_ritual_circle()

	phase_changed.emit(phase)
