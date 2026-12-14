extends "res://general/bosses/final_boss/final_boss_controller.gd"
func _ready() -> void:
	super._ready()
	SceneManager.new_scene_ready.connect(_arrive)
	final_boss_defeated.connect(_record_victory)
	call_deferred("restore_arena_camera")
func _arrive(marker: String, _offset: Vector2) -> void:
	if marker.is_empty(): return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p):
		p.global_position = $PlayerSpawn.global_position
		p.velocity = Vector2.ZERO
		p.respawn_grace_remaining = 0.9
	restore_arena_camera()
func _record_victory() -> void:
	var saved := SaveManager.record_victory()
	var hero := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(hero):
		hero.respawn_grace_remaining = 10.0
		hero.set_boss_transition_lock(self,true)
	await get_tree().create_timer(2.95,false).timeout
	if not is_inside_tree(): return
	if not saved: SaveManager.record_victory()
	await Memories.play_intro(true)
	await SceneManager.transition_scene("res://levels/epilogue.tscn","",Vector2.ZERO,"up")
