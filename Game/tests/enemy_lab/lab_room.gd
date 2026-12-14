extends "res://levels/01_terras_abandonadas/region_room.gd"

func _ready() -> void:
	# Original room camera and parallax; no checkpoint or pickup nodes in these copies.
	super._ready()
	call_deferred("_prepare_lab")

func _prepare_lab() -> void:
	for i in range(60):
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p):
			p.progression_test_mode = true
			var advanced := scene_file_path.ends_with("05_archdemon_double_jump.tscn")
			p.dash = advanced
			p.double_jump = false
			p.apply_progression({"health": 1, "damage": 1} if advanced else {}, true)
			p.reset_after_death()
			p.global_position = $PlayerSpawn.global_position
			p.velocity = Vector2.ZERO
			return
		await get_tree().process_frame

func allows_test_room_retry() -> bool:
	return true

func restore_arena_camera() -> void:
	await _configure_exploration_camera()
