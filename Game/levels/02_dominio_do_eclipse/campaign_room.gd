extends "res://levels/01_terras_abandonadas/region_room.gd"
func _on_new_scene_ready(target_name: String, offset: Vector2) -> void:
	super._on_new_scene_ready(target_name, offset)
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and not target_name.is_empty():
		p.respawn_grace_remaining = maxf(p.respawn_grace_remaining, 0.85)

		# Legacy saves can return from the far side without becoming trapped behind the new gate.
		if scene_file_path.ends_with("/07_forja.tscn") and target_name == "From_Right" and not p.has_ability("dash_upgrade"):
			p.global_position = Vector2(1200, 261)
			p.velocity = Vector2.ZERO
			var camera := p.get_node_or_null("Camera2D") as Camera2D
			if camera != null: camera.reset_smoothing()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not scene_file_path.ends_with("/06_desfiladeiro.tscn"): return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or SceneManager.is_transitioning or SaveManager.is_loading: return
	if p.global_position.x >= 265.0 and p.global_position.x <= 325.0 and p.hp > 0.0:
		SaveManager.persistent_data["switch:morph_tunnel_seen"] = true
	var hint := get_node_or_null("InstrucaoRoll") as Label
	if hint != null:
		hint.text = "Q: Rolamento\nEspaço / Z: salto em esfera" if p.has_ability("morph_roll") else "Passagem estreita\nProcure o selo no Baluarte."
