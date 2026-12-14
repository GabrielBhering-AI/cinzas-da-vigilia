
@icon( "res://general/icons/breakable.svg" )
class_name Breakable extends Node2D

@export var max_health: float = 1.0
@export var break_duration: float = 0.2
@export var break_sound: AudioStream


var health: float = 0.0
var is_broken: bool = false
var hit_tween: Tween


@onready var body_sprite: Node2D = get_node_or_null("Sprite2D") as Node2D

@onready var wall_tiles: TileMapLayer = get_node_or_null("TileMapLayer3") as TileMapLayer

@onready var damage_area: DamageArea = $DamageArea

@onready var collision_shape: CollisionShape2D = $DamageArea/CollisionShape2D

@onready var solid_collision: CollisionShape2D = get_node_or_null(
	"StaticBody2D/CollisionShape2D"
) as CollisionShape2D




# Inicializa o objeto

func _ready() -> void:
	health = max_health

	# Se nao tiver Sprite2D, utiliza a parede de tiles
	if body_sprite == null:
		body_sprite = wall_tiles

	if body_sprite == null:
		push_error("Breakable sem Sprite2D ou TileMapLayer3!")
		return

	damage_area.damage_taken.connect(_on_damage_taken)



# Recebe os ataques do jogador


func _on_damage_taken(attack_area: AttackArea) -> void:
	if is_broken:
		return

	health -= attack_area.damage

	if health <= 0:
		break_object()
	else:
		hit_effect()




# Efeito visual quando recebe dano

func hit_effect() -> void:
	if hit_tween and hit_tween.is_running():
		hit_tween.kill()

	body_sprite.modulate = Color(1.0, 0.5, 0.5)

	hit_tween = create_tween()

	hit_tween.tween_property(
		body_sprite,
		"modulate",
		Color.WHITE,
		0.15
	)



# Destroi o objeto

func break_object() -> void:
	if is_broken:
		return

	is_broken = true

	# Interrompe a animacao de dano anterior
	if hit_tween and hit_tween.is_running():
		hit_tween.kill()

	body_sprite.modulate = Color.WHITE

	# Som de madeira quebrando
	if break_sound != null:
		AudioManager.play_world(
			break_sound,
			global_position
		)

	# Impede novos ataques
	
# Desativa a area que recebe golpes
	damage_area.set_deferred("monitorable", false)
	collision_shape.set_deferred("disabled", true)

# Caso seja uma caixa com StaticBody2D
	if solid_collision != null:
		solid_collision.set_deferred("disabled", true)

# Caso seja uma parede feita com TileMapLayer
	if wall_tiles != null:
		wall_tiles.set_deferred("collision_enabled", false)


	# Animacao de destruicao
	
	# =====================================
	# ANIMACAO DE DESTRUICAO
	# =====================================

	var break_tween: Tween = create_tween()

	# PAREDE DE PEDRA
	if wall_tiles != null:

		var original_position: Vector2 = wall_tiles.position

		# Pequeno brilho ao quebrar
		break_tween.tween_property(
			wall_tiles,
			"modulate",
			Color(1.0, 0.8, 0.7, 1.0),
			0.06
		)

		# Tremor para a esquerda
		break_tween.tween_property(
			wall_tiles,
			"position",
			original_position + Vector2(-2, 0),
			0.05
		)

		# Tremor para a direita
		break_tween.tween_property(
			wall_tiles,
			"position",
			original_position + Vector2(2, 0),
			0.05
		)

		# Segundo tremor
		break_tween.tween_property(
			wall_tiles,
			"position",
			original_position + Vector2(-1, 0),
			0.05
		)

		# Volta para a posicao original
		break_tween.tween_property(
			wall_tiles,
			"position",
			original_position,
			0.05
		)

		# Desaparece gradualmente
		break_tween.tween_property(
			wall_tiles,
			"modulate:a",
			0.0,
			break_duration
		).set_trans(
			Tween.TRANS_CUBIC
		).set_ease(
			Tween.EASE_IN
		)

	# CAIXA DE MADEIRA
	else:

		# Mantem a animacao original da caixa
		break_tween.tween_property(
			body_sprite,
			"scale",
			Vector2.ZERO,
			break_duration
		).set_trans(
			Tween.TRANS_QUAD
		).set_ease(
			Tween.EASE_IN
		)

		break_tween.parallel().tween_property(
			body_sprite,
			"modulate:a",
			0.0,
			break_duration
		)

	# Remove o objeto ao terminar a animacao
	break_tween.tween_callback(queue_free)
