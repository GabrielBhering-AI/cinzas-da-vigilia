extends Node
## HIDDEN preserves mouse-button attacks and normal mouse input.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_update_cursor()

func _process(_delta: float) -> void:
	_update_cursor()

func _update_cursor() -> void:
	var show_cursor := false
	var scene := get_tree().current_scene
	var death_menu := get_tree().get_first_node_in_group("cursor_game_over") as CanvasLayer
	if is_instance_valid(death_menu) and death_menu.visible and not death_menu.is_queued_for_deletion():
		show_cursor = true
	elif not SceneManager.is_transitioning and (Memories.mode == "journal" or PlayerStatus.opened or WorldMap.owns_pause):
		show_cursor = true
	elif Memories.mode == "" and not SceneManager.is_transitioning:
		if is_instance_valid(scene) and scene.scene_file_path == "res://tile_screen/title_screen.tscn":
			show_cursor = not bool(scene.get("title_transitioning"))
		elif is_instance_valid(scene) and scene.scene_file_path == "res://levels/epilogue.tscn":
			show_cursor = bool(scene.get("finished"))
		elif get_tree().paused:
			for menu in get_tree().get_nodes_in_group("cursor_pause_menu"):
				if is_instance_valid(menu) and menu.visible and not menu.is_queued_for_deletion():
					show_cursor = true
					break
	if Preferences.visible or (SaveManager.has_node("Review") and SaveManager.get_node("Review").panel.visible):show_cursor=true
	var target := Input.MOUSE_MODE_VISIBLE if show_cursor else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != target:
		Input.mouse_mode = target
