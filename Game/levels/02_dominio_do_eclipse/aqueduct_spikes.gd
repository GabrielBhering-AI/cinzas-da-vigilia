extends Area2D
@export var damage: float = 2.0
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage(damage, global_position)
