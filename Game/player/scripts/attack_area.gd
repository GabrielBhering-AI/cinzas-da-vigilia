@icon( "res://general/icons/attack_area.svg" )
class_name AttackArea extends Area2D

@export var damage : float = 1
var activation_id: int = 0
var essence_targets: Dictionary = {}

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
	essence_targets.clear()
	monitoring = value
	visible = value



func flip( direction_x : float ) -> void:
	if direction_x > 0:
		scale.x = 1
	elif direction_x < 0:
		scale.x = -1
	pass

# Only sword/slam owned by Player; at most one essence reward per target per swing.
func confirm_enemy_damage(enemy: Node, actual_damage: float) -> void:
	if actual_damage <= 0.0 or not is_instance_valid(enemy):
		return
	var player := get_parent() as Player
	if player == null or (self != player.attack_area and self != player.slam_attack_area):
		return
	var id := enemy.get_instance_id()
	if essence_targets.has(id):
		return
	essence_targets[id] = true
	player.gain_heal_essence()
