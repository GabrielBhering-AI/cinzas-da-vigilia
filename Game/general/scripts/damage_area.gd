@icon( "res://general/icons/damage_area.svg" )
class_name DamageArea extends Area2D

signal damage_taken( attack_area )

@export var audio : AudioStream
var _recent_activations: Dictionary = {}


func take_damage(attack_area: AttackArea) -> void:
	if attack_area == null or not is_instance_valid(attack_area):
		return
	var attacker_id := attack_area.get_instance_id()
	var activation := attack_area.activation_id
	if int(_recent_activations.get(attacker_id, -1)) == activation:
		return
	_recent_activations[attacker_id] = activation
	if audio != null:
		AudioManager.play_world(
			audio,
			global_position
		)

	damage_taken.emit(attack_area)



func make_invunerable( duration : float = 1.0 ) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer( duration ).timeout
	process_mode = Node.PROCESS_MODE_INHERIT
	pass
