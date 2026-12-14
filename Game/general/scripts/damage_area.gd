@icon( "res://general/icons/damage_area.svg" )
class_name DamageArea extends Area2D

signal damage_taken( attack_area )

@export var audio : AudioStream


func take_damage(attack_area: AttackArea) -> void:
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
