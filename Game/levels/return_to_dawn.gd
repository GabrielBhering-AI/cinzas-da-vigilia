extends Node2D

func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("Player") as Player
	visible = SaveManager.persistent_data.get("guardian:ultima_vigilia",false) and is_instance_valid(p) and global_position.distance_to(p.global_position) < 38 and Memories.remembrance_id < 0
	if Memories.mode != "" or not visible or SceneManager.is_transitioning or SaveManager.is_loading: return
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if Memories.mode != "" or not visible or SceneManager.is_transitioning or SaveManager.is_loading: return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_R or event.physical_keycode == KEY_R):
		get_viewport().set_input_as_handled()
		var hero := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(hero): hero.set_boss_transition_lock(self,true)
		await Memories.play_intro(true)
		SceneManager.transition_scene("res://levels/epilogue.tscn","",Vector2.ZERO,"up")

func _draw() -> void:
	var font := preload("res://general/fonts/alagard.ttf")
	var text := "[R] Rever encerramento"
	draw_string_outline(font,Vector2(-84,-90),text,HORIZONTAL_ALIGNMENT_CENTER,168,12,3,Color("150f1b"))
	draw_string(font,Vector2(-84,-90),text,HORIZONTAL_ALIGNMENT_CENTER,168,12,Color("ffe4aa"))
