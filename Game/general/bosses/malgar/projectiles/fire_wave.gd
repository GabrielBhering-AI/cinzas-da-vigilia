extends Node2D

@export_category("Hitbox")
@export var hitbox_size: Vector2 = Vector2(32.0, 24.0)
@export var hitbox_position: Vector2 = Vector2(0.0, -12.0)

@export var hit_start_frame: int = 8
@export var hit_end_frame: int = 74

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var direction: float = -1.0
var speed: float = 175.0
var damage: float = 2.0
var max_distance: float = 260.0

var target_mask: int = 0
var world_mask: int = 0

var travelled: float = 0.0
var has_hit: bool = false

var frame_count: int = 0
var attack_area: AttackArea


func _ready() -> void:
	direction = signf(direction)

	if direction == 0.0:
		direction = -1.0

	if sprite.sprite_frames == null:
		push_error("FireWave: SpriteFrames nao configurado.")
		queue_free()
		return

	if not sprite.sprite_frames.has_animation("fire"):
		push_error("FireWave: animacao fire nao encontrada.")
		queue_free()
		return

	frame_count = sprite.sprite_frames.get_frame_count("fire")

	if frame_count == 0:
		queue_free()
		return

	if speed <= 0.0 or max_distance <= 0.0:
		queue_free()
		return

	# Configura a direcao do efeito.
	sprite.flip_h = direction > 0.0

	sprite.position.x = (
		absf(sprite.position.x) * -direction
	)

	# O script controla diretamente os frames.
	sprite.stop()
	sprite.animation = "fire"
	sprite.frame = 0

	_create_hitbox()


func _create_hitbox() -> void:
	attack_area = AttackArea.new()
	attack_area.name = "AttackArea"

	attack_area.damage = damage
	attack_area.collision_layer = 0
	attack_area.collision_mask = target_mask

	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()

	shape.size = hitbox_size

	collision.shape = shape
	collision.position = hitbox_position

	attack_area.add_child(collision)
	add_child(attack_area)

	attack_area.area_entered.connect(_on_wave_hit)


func _physics_process(delta: float) -> void:
	if SaveManager.is_loading or SceneManager.is_transitioning:
		queue_free()
		return

	var movement: float = minf(
		speed * delta,
		max_distance - travelled
	)

	if movement <= 0.0:
		queue_free()
		return

	var displacement := Vector2(
		direction * movement,
		0.0
	)

	# Verifica se existe uma parede no caminho.
	if _check_wall(displacement):
		queue_free()
		return

	# Move a onda horizontalmente.
	global_position += displacement

	travelled += movement

	_update_animation()
	_update_hitbox()

	# Remove a onda ao terminar o percurso.
	if travelled >= max_distance:
		queue_free()


func _update_animation() -> void:
	var progress: float = clampf(
		travelled / max_distance,
		0.0,
		1.0
	)

	var current_frame: int = int(
		progress * frame_count
	)

	sprite.frame = clampi(
		current_frame,
		0,
		frame_count - 1
	)


func _update_hitbox() -> void:
	var can_damage: bool = (
		not has_hit
		and sprite.frame >= hit_start_frame
		and sprite.frame <= hit_end_frame
	)

	if can_damage != attack_area.monitoring:
		attack_area.set_activate(can_damage)


func _check_wall(displacement: Vector2) -> bool:
	if world_mask == 0:
		return false

	var ray_origin := global_position + Vector2(
		0.0,
		hitbox_position.y
	)

	var query := PhysicsRayQueryParameters2D.create(
		ray_origin,
		ray_origin + displacement,
		world_mask
	)

	var result := (
		get_world_2d()
		.direct_space_state
		.intersect_ray(query)
	)

	return not result.is_empty()


func _on_wave_hit(area: Area2D) -> void:
	if has_hit:
		return

	if area is DamageArea:
		has_hit = true

		# Impede que a mesma onda cause dano novamente.
		attack_area.set_deferred("monitoring", false)
		attack_area.hide()
