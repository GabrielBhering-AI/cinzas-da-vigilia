extends CanvasLayer
const VIEW := preload("res://00_global/status/status_view.gd")
var panel: Control
var opened := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 31
	panel = VIEW.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.hide()
	SceneManager.load_scene_started.connect(_transition)
func _input(event: InputEvent) -> void:
	if Preferences.visible:return
	if opened and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		var click=event is InputEventMouseButton and event.button_index==1
		var accept=event.is_action_pressed("ui_accept")
		var dir=int(event.is_action_pressed("ui_down"))-int(event.is_action_pressed("ui_up"))
		if panel.detail:
			if click or accept or event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):panel.detail=false
		elif dir:
			for n in range(1,5):
				var next=posmod(panel.cursor+n*dir,4)
				if panel.player.has_ability(panel.Book.IDS[next]):
					panel.cursor=next
					break
		elif click or accept:
			if click:
				var pos=event.position*Vector2(480,270)/panel.size
				for n in range(4):
					if Rect2(219,93+n*35,238,31).has_point(pos) and panel.player.has_ability(panel.Book.IDS[n]):
						panel.cursor=n
						panel.detail=true
				if not panel.detail:
					_nav_click(pos)
			else:panel.detail=panel.player.has_ability(panel.Book.IDS[panel.cursor])
		else:
			_handle(event)
			return
		get_viewport().set_input_as_handled()
		panel.queue_redraw()
		return
	_handle(event)

func _nav_click(pos):
	if Rect2(341,43,124,24).has_point(pos):
		_close(false)
		Memories.open_journal()
	elif Rect2(211,43,124,24).has_point(pos):_show_map()

func _handle(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and opened:
		var p: Vector2 = event.position * Vector2(480,270) / panel.size
		if Rect2(341,43,124,24).has_point(p):
			get_viewport().set_input_as_handled()
			_close(false)
			Memories.open_journal()
		elif Rect2(211,43,124,24).has_point(p):
			get_viewport().set_input_as_handled()
			_show_map()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	var key: int = event.physical_keycode if event.physical_keycode!=0 else event.keycode
	if opened:
		if event.is_action_pressed("journal"):
			get_viewport().set_input_as_handled()
			_close(false)
			Memories.open_journal()
			return
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("map"): _show_map()
		elif event.is_action_pressed("inventory") or key==KEY_ESCAPE: _close(true)
	elif event.is_action_pressed("inventory") and WorldMap.can_open():
		get_viewport().set_input_as_handled()
		_open()
func _open() -> void:
	panel.player=get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(panel.player): return
	panel.cursor=0
	panel.detail=false
	opened=true
	get_tree().paused=true
	panel.show()
	panel.queue_redraw()
func _show_map() -> void:
	_close(false)
	WorldMap._open()
func _transition() -> void:
	_close(false)
func _close(unpause: bool) -> void:
	if not opened: return
	opened=false
	panel.hide()
	if unpause and not SceneManager.is_transitioning: get_tree().paused=false
