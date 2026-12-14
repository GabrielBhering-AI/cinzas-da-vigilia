
class_name PlayerDamage extends DamageArea

@onready var player: Player = get_parent() as Player


func _ready() -> void:
	damage_taken.connect(_on_damage_taken)


func _on_damage_taken(attack_area: AttackArea) -> void:
	if player == null:
		return

	player.take_damage(
		attack_area.damage,
		attack_area.global_position
	)
