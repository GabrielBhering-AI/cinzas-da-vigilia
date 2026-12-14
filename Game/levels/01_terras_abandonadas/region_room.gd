extends Node2D
## Room-to-room entrances use named markers, not the previous room's Y coordinate.
@export var room_title: String = ""
@export var room_subtitle: String = ""
@onready var title_label: Label = $RoomBanner/Title
@onready var subtitle_label: Label = $RoomBanner/Subtitle

func _ready() -> void:
	if has_node("Background66") or has_node("Horizon64"):
		call_deferred("_configure_exploration_camera")
	SceneManager.new_scene_ready.connect(_on_new_scene_ready)
	title_label.text = room_title
	subtitle_label.text = room_subtitle
	var tween := create_tween()
	tween.tween_interval(3.3)
	tween.tween_property($RoomBanner/Title, "modulate:a", 0.0, 0.9)
	tween.parallel().tween_property($RoomBanner/Subtitle, "modulate:a", 0.0, 0.9)

func _on_new_scene_ready(target_name: String, _offset: Vector2) -> void:
	if target_name.is_empty():
		return
	var marker := get_node_or_null(NodePath(target_name)) as Node2D
	var p := get_tree().get_first_node_in_group("Player") as Player
	if marker == null or p == null:
		return
	p.global_position = marker.global_position
	p.velocity = Vector2.ZERO
	var camera := p.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.enabled = true
		camera.make_current()
		camera.reset_smoothing()


func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or p.hp <= 0.0 or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if p.global_position.y > float($LevelBounds.height) + 70.0:
		p.velocity = Vector2.ZERO
		p.die()


# V64: use a wider exploration frame, keeping boss cameras untouched.
func _configure_exploration_camera() -> void:
	for attempt in range(60):
		if not is_inside_tree():
			return
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p):
			var camera := p.get_node_or_null("Camera2D") as Camera2D
			if is_instance_valid(camera):
				camera.zoom = Vector2(0.75, 0.75) if has_node("Background66") else Vector2(0.85, 0.85)
				camera.limit_left = 0
				camera.limit_top = 0
				camera.limit_right = int($LevelBounds.width)
				camera.limit_bottom = int($LevelBounds.height)
				camera.reset_smoothing()
				return
		await get_tree().process_frame

func _process(_delta: float) -> void:
	var background := get_node_or_null("Background66") as Node2D
	if background != null:
		_update_background66(background, _delta)
		return
	var horizon := get_node_or_null("Horizon64") as Sprite2D
	if horizon == null:
		return
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	# Canvas-items stretch has a fixed 480x270 logical base.
	var logical_size := Vector2(480.0, 270.0) / camera.zoom
	var top_left := camera.get_screen_center_position() - logical_size * 0.5
	var max_left := maxf(0.0, float($LevelBounds.width) - logical_size.x)
	var max_top := maxf(0.0, float($LevelBounds.height) - logical_size.y)
	top_left.x = clampf(top_left.x, 0.0, max_left)
	top_left.y = clampf(top_left.y, 0.0, max_top)
	horizon.position = top_left * 0.70

func _exit_tree() -> void:
	if not has_node("Background66") and not has_node("Horizon64"):
		return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p):
		var camera := p.get_node_or_null("Camera2D") as Camera2D
		if is_instance_valid(camera):
			camera.zoom = Vector2.ONE


# V66: derive horizontal displacement from the actual canvas/camera transform.
# No vertical parallax, drifting layers, or time-based translation. Every layer covers the room.
var _light_clock66: float = 0.0
func _update_background66(background: Node2D, delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var visible_size := Vector2(480.0, 270.0) / camera.zoom
	var top_left := get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
	var scroll := clampf(top_left.x, 0.0, maxf(0.0, float($LevelBounds.width) - visible_size.x))
	for child in background.get_children():
		var layer := child as Sprite2D
		if layer != null:
			layer.position = Vector2(scroll * (1.0 - float(layer.get_meta("factor", 1.0))), 0.0)
	_light_clock66 += delta
	var lamps := get_node_or_null("Lighting66")
	if lamps != null:
		for child in lamps.get_children():
			var lamp := child as PointLight2D
			if lamp != null:
				var phase := float(lamp.get_index()) * 1.73
				lamp.energy = float(lamp.get_meta("base_energy", 0.5)) * (1.0 + 0.045 * sin(_light_clock66 * 3.2 + phase) + 0.025 * sin(_light_clock66 * 7.1 + phase))
