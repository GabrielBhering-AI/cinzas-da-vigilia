extends "res://levels/01_terras_abandonadas/region_room.gd"
func _on_new_scene_ready(target_name: String, offset: Vector2) -> void:
	super._on_new_scene_ready(target_name, offset)
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and not target_name.is_empty():
		p.respawn_grace_remaining = maxf(p.respawn_grace_remaining, 0.85)
