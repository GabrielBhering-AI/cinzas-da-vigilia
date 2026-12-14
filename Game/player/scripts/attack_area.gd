@icon( "res://general/icons/attack_area.svg" )
class_name AttackArea extends Area2D

@export var damage : float = 1
var activation_id: int = 0

func _ready() -> void:
	body_entered.connect( _on_body_entered )
	area_entered.connect( _on_body_entered )
	visible = false
	monitorable = false
	monitoring = false
	pass



func _on_body_entered(body: Node2D) -> void:
	if body is DamageArea:
		body.take_damage(self)
		pass
	pass



func activate(duration: float = 0.1) -> void:
	set_activate(true)

	var this_activation: int = activation_id

	await get_tree().create_timer(duration).timeout

	if this_activation == activation_id:
		set_activate(false)


func set_activate(value: bool = true) -> void:
	activation_id += 1
	monitoring = value
	visible = value



func flip( direction_x : float ) -> void:
	if direction_x > 0:
		scale.x = 1
	elif direction_x < 0:
		scale.x = -1
	pass
