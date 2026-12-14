extends CanvasLayer
## Map uses the campaign's actual door graph; no unvisited room data is displayed.
const MAP_VIEW = preload("res://00_global/world_map/map_view.gd")
var rooms: Dictionary = {}
var known: Dictionary = {}
var current_path: String = ""
var panel: Control
var owns_pause: bool = false
var transition: Tween
var preview_all: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://00_global/world_map/rooms.json"))
	if data is Dictionary:
		rooms = data
	panel = MAP_VIEW.new()
	panel.manager = self
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	SceneManager.scene_entered.connect(_on_entered)
	SceneManager.load_scene_started.connect(_on_transition)

func _on_entered(_uid: String) -> void:
	_register_current()

func _on_transition() -> void:
	# SceneManager owns the pause during transitions.
	if owns_pause:
		_close(false)

func _process(delta: float) -> void:
	if not SceneManager.is_transitioning and not SaveManager.is_loading:
		var path: String = SceneManager.get_current_scene_path()
		if path != current_path:
			_register_current()
	if owns_pause:
		if not rooms.has(SceneManager.get_current_scene_path()):
			_close(true)
		else:
			panel.tick(delta)

func _register_current() -> void:
	current_path = SceneManager.get_current_scene_path()
	if not rooms.has(current_path):
		return
	# Store paths (stable even for scenes that have no imported UID).
	if current_path not in SaveManager.discovered_areas:
		SaveManager.discovered_areas.append(current_path)
		if SaveManager.has_active_checkpoint and not SaveManager.is_loading:
			SaveManager.persist_progress.call_deferred()

func refresh_known() -> void:
	known.clear()
	for item in SaveManager.discovered_areas:
		var path := str(item)
		if path.begins_with("uid://"):
			path = SceneManager.resolve_scene_path(path)
		if rooms.has(path):
			known[path] = true
	if rooms.has(current_path):
		known[current_path] = true
	if preview_all and OS.has_feature("editor"):
		for key in rooms:
			known[key] = true


func has_known_region(target_region: int) -> bool:
	for key in known.keys():
		if rooms.has(key) and int(rooms[key].region) == target_region:
			return true
	if rooms.has(current_path) and int(rooms[current_path].region) == target_region:
		return true
	return false

func can_open() -> bool:
	if get_tree().paused or SceneManager.is_transitioning or SaveManager.is_loading:
		return false
	if not rooms.has(SceneManager.get_current_scene_path()):
		return false
	var p := get_tree().get_first_node_in_group("Player") as Player
	return is_instance_valid(p) and p.hp > 0.0 and not p.is_boss_transition_locked() and not is_instance_valid(p.game_over_instance)

func _input(event: InputEvent) -> void:
	if PlayerStatus.opened: return
	if owns_pause and event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_J or event.keycode == KEY_J):
		get_viewport().set_input_as_handled()
		show_memories()
		return
	if owns_pause and event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_I or event.keycode == KEY_I):
		get_viewport().set_input_as_handled()
		show_status()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_M or event.keycode == KEY_M:
			if owns_pause:
				get_viewport().set_input_as_handled()
				_close(true)
			elif can_open():
				get_viewport().set_input_as_handled()
				_open()
			return
		if owns_pause and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			_close(true)
			return
	if owns_pause:
		if OS.has_feature("editor") and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
			preview_all = not preview_all
			refresh_known()
			if not has_known_region(int(panel.region)): panel.reset_view()
			panel.queue_redraw()
			get_viewport().set_input_as_handled()
			return
		panel.handle_event(event)
		get_viewport().set_input_as_handled()

func _open() -> void:
	_register_current()
	refresh_known()
	owns_pause = true
	get_tree().paused = true
	panel.reset_view()
	panel.show()
	if transition and transition.is_running(): transition.kill()
	panel.modulate.a = 0.0
	transition = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	transition.tween_property(panel, "modulate:a", 1.0, 0.16)

func _close(unpause: bool) -> void:
	if not owns_pause: return
	owns_pause = false
	preview_all = false
	if transition and transition.is_running(): transition.kill()
	panel.hide()
	panel.modulate.a = 1.0
	if unpause and not SceneManager.is_transitioning:
		get_tree().paused = false

func edge_visible(edge: Dictionary) -> bool:
	var key := str(edge.get("secret",""))
	return key.is_empty() or bool(SaveManager.persistent_data.get(key,false))

func edge_locked(edge: Dictionary) -> bool:
	var ability := str(edge.get("ability", ""))
	var gate := str(edge.get("switch", ""))
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not ability.is_empty() and (not is_instance_valid(p) or not p.has_ability(ability)):
		return true
	if gate == "morph_tunnel_seen" and is_instance_valid(p) and p.has_ability("morph_roll"): return false
	if gate == "malgar_eclipse":
		return not bool(SaveManager.persistent_data.get("guardian:" + gate, false))
	return not gate.is_empty() and not bool(SaveManager.persistent_data.get("switch:" + gate, false))

func icon_active(item: Dictionary) -> bool:
	var k := str(item.key)
	match str(item.type):
		"upgrade": return not bool(SaveManager.persistent_data.get("upgrade:" + k, false))
		"ability":
			var p := get_tree().get_first_node_in_group("Player") as Player
			return is_instance_valid(p) and not p.has_ability(k)
		"boss": return not bool(SaveManager.persistent_data.get("guardian:" + k, false))
	return true

func show_status() -> void:
	_close(false)
	PlayerStatus._open()

func show_memories() -> void:
	_close(false)
	Memories.open_journal()
