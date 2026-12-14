extends Node2D

var target: Player

@export var damage: float = 4.0
@export_flags_2d_physics var target_mask: int = 0

# Mantido para compatibilidade com malgar.gd.
@export var facing: float = 1.0

@export var windup: float = 1.10
@export var active_duration: float = 0.40
@export var fade_duration: float = 0.28

@export_category("Charge Visual")
@export var charge_center: Vector2 = Vector2(0.0, -50.0)
@export var charge_scale: float = 0.20
@export var charge_max_frame: int = 8

@export_category("Flame Visual")
@export var pillar_offsets: Array[float] = [
	-84.0, -28.0, 28.0, 84.0
]

@export var pillar_scales: Array[float] = [
	0.32, 0.38, 0.36, 0.33
]

@export var ground_alignment: float = -185.0

@export_category("Hitbox")
@export var pillar_hitbox_width: float = 38.0
@export var pillar_hitbox_height: float = 62.0

@onready var charge_sprite: AnimatedSprite2D = $ChargeSprite
@onready var flame_template: AnimatedSprite2D = $FlameSprite

var elapsed: float = 0.0

var exploded: bool = false
var finished: bool = false
var cancelled: bool = false
var has_hit: bool = false
var damage_active: bool = false

var attack_area: AttackArea

var pillars: Array[AnimatedSprite2D] = []


func _ready() -> void:
	z_index = 1

	windup = maxf(0.1, windup)
	active_duration = maxf(0.05, active_duration)
	fade_duration = maxf(0.05, fade_duration)

	# Configura a esfera de energia.
	charge_sprite.stop()
	charge_sprite.animation = "charge"
	charge_sprite.frame = 0

	charge_sprite.position = charge_center
	charge_sprite.scale = Vector2.ONE * charge_scale

	charge_sprite.show()

	# O sprite original serve apenas como modelo.
	flame_template.stop()
	flame_template.hide()

	_create_flames()
	_create_hitbox()

	queue_redraw()


func _create_flames() -> void:
	for i in range(pillar_offsets.size()):

		var pillar := (
			flame_template.duplicate(0) as AnimatedSprite2D
		)

		pillar.name = "Flame_%d" % i

		add_child(pillar)

		var scale_value: float = _get_flame_scale(i)

		pillar.scale = Vector2.ONE * scale_value

		pillar.position = Vector2(
			pillar_offsets[i],
			ground_alignment * scale_value
		)

		pillar.flip_h = pillar_offsets[i] < 0.0

		pillar.stop()
		pillar.animation = "flames"
		pillar.frame = 0

		pillar.hide()

		pillars.append(pillar)


func _get_flame_scale(index: int) -> float:
	if pillar_scales.is_empty():
		return 0.35

	if index < pillar_scales.size():
		return pillar_scales[index]

	return pillar_scales[pillar_scales.size() - 1]


func _create_hitbox() -> void:
	attack_area = AttackArea.new()

	attack_area.name = "ExplosionAttackArea"

	attack_area.damage = damage
	attack_area.collision_layer = 0
	attack_area.collision_mask = target_mask

	attack_area.monitoring = false
	attack_area.monitorable = false

	# Todas as chamas compartilham a mesma AttackArea.
	# Isso evita dano multiplicado entre as colunas.
	for offset_x in pillar_offsets:

		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()

		shape.size = Vector2(
			pillar_hitbox_width,
			pillar_hitbox_height
		)

		collision.shape = shape

		collision.position = Vector2(
			offset_x,
			-pillar_hitbox_height * 0.5
		)

		attack_area.add_child(collision)

	add_child(attack_area)

	# Desconecta o comportamento padrao nesta instancia.
	var default_handler := Callable(
		attack_area,
		"_on_body_entered"
	)

	if attack_area.area_entered.is_connected(default_handler):
		attack_area.area_entered.disconnect(default_handler)

	if attack_area.body_entered.is_connected(default_handler):
		attack_area.body_entered.disconnect(default_handler)

	attack_area.area_entered.connect(_on_player_hit)


func advance(delta: float) -> bool:
	if finished or cancelled:
		return true

	if not is_instance_valid(target):
		cancel()
		return true

	if target.hp <= 0.0:
		cancel()
		return true

	elapsed += delta

	# Preparacao da explosao.
	if elapsed < windup:

		_update_charge_visual()

		queue_redraw()

		return false

	# Inicia a explosao uma unica vez.
	if not exploded:
		_begin_burst()

	var burst_time: float = elapsed - windup

	# Periodo em que as chamas causam dano.
	if burst_time < active_duration:
		return false

	# Desativa o dano antes do desaparecimento visual.
	_deactivate_hitbox()

	var fade_progress: float = clampf(
		(burst_time - active_duration) / fade_duration,
		0.0,
		1.0
	)

	# Desaparecimento gradual.
	for pillar in pillars:

		if is_instance_valid(pillar):

			pillar.modulate.a = 1.0 - fade_progress

	# Finaliza o ataque.
	if fade_progress >= 1.0:

		finished = true

		return true

	return false


func _update_charge_visual() -> void:
	var progress: float = clampf(
		elapsed / windup,
		0.0,
		1.0
	)

	var frame_count: int = (
		charge_sprite.sprite_frames.get_frame_count("charge")
	)

	if frame_count <= 0:
		return

	var last_frame: int = mini(
		charge_max_frame,
		frame_count - 1
	)

	# Reproduz apenas a parte de crescimento da esfera.
	charge_sprite.frame = clampi(
		int(progress * last_frame),
		0,
		last_frame
	)

	var pulse: float = (
		1.0 + sin(elapsed * 15.0) * 0.06
	)

	var grow: float = lerpf(
		0.85,
		1.20,
		progress
	)

	charge_sprite.scale = (
		Vector2.ONE * charge_scale * pulse * grow
	)


func _begin_burst() -> void:
	exploded = true

	charge_sprite.hide()

	for i in range(pillars.size()):

		var pillar := pillars[i]

		pillar.modulate = Color.WHITE

		pillar.show()
		pillar.stop()

		# Pequenas variacoes de velocidade.
		pillar.speed_scale = 1.0 + float(i) * 0.06

		pillar.play("flames")

		# Evita que todas as chamas tenham
		# exatamente a mesma aparencia.
		var frame_count: int = (
			pillar.sprite_frames.get_frame_count("flames")
		)

		pillar.frame = mini(
			i * 2,
			frame_count - 1
		)

	damage_active = true

	attack_area.damage = damage
	attack_area.set_activate(true)
	attack_area.hide()

	queue_redraw()


func _on_player_hit(area: Area2D) -> void:
	if cancelled or finished:
		return

	if not damage_active or has_hit:
		return

	if not is_instance_valid(target):
		return

	var player_damage_area := area as DamageArea

	if player_damage_area == null:
		return

	if not target.is_ancestor_of(player_damage_area):
		return

	if target.hp <= 0.0:
		return

	has_hit = true
	damage_active = false

	player_damage_area.take_damage(attack_area)

	attack_area.set_deferred("monitoring", false)
	attack_area.hide()


func _deactivate_hitbox() -> void:
	damage_active = false

	if is_instance_valid(attack_area):

		attack_area.set_deferred("monitoring", false)
		attack_area.hide()


func cancel() -> void:
	cancelled = true
	finished = true

	_deactivate_hitbox()

	if is_instance_valid(charge_sprite):
		charge_sprite.hide()

	for pillar in pillars:

		if is_instance_valid(pillar):
			pillar.stop()
			pillar.hide()

	hide()


func _draw() -> void:
	if exploded or cancelled or finished:
		return

	var progress: float = clampf(
		elapsed / windup,
		0.0,
		1.0
	)

	var pulse: float = (
		0.5 + 0.5 * sin(elapsed * 18.0)
	)

	var opacity: float = (
		0.20 + progress * 0.35 + pulse * 0.20
	)

	# Aviso visual indicando onde as chamas aparecerao.
	for offset_x in pillar_offsets:

		var warning_rect := Rect2(
			Vector2(
				offset_x - pillar_hitbox_width * 0.5,
				-3.0
			),
			Vector2(
				pillar_hitbox_width,
				3.0
			)
		)

		draw_rect(
			warning_rect,
			Color(1.0, 0.32, 0.04, opacity)
		)
