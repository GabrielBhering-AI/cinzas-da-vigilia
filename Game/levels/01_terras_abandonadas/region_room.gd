extends Node2D
@export var room_title: String = ""
@export var room_subtitle: String = ""
@onready var title_label: Label = $RoomBanner/Title
@onready var subtitle_label: Label = $RoomBanner/Subtitle

func _ready() -> void:
	SceneManager.new_scene_ready.connect(_on_new_scene_ready)
	title_label.text = room_title
	subtitle_label.text = room_subtitle
	var fade := create_tween()
	fade.tween_interval(2.5)
	fade.tween_property(title_label, "modulate:a", 0.0, 0.7)
	fade.parallel().tween_property(subtitle_label, "modulate:a", 0.0, 0.7)
	call_deferred("_reset_camera")

func _reset_camera() -> void:
	for attempt in range(60):
		if not is_inside_tree():
			return
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p):
			var camera := p.get_node_or_null("Camera2D") as Camera2D
			if is_instance_valid(camera):
				camera.zoom = Vector2.ONE
				camera.limit_left = 0
				camera.limit_top = 0
				camera.limit_right = int($LevelBounds.width)
				camera.limit_bottom = int($LevelBounds.height)
				camera.enabled = true
				camera.make_current()
				camera.reset_smoothing()
				return
		await get_tree().process_frame

func _on_new_scene_ready(target_name: String, _offset: Vector2) -> void:
	if target_name.is_empty():
		return
	var marker := get_node_or_null(NodePath(target_name)) as Node2D
	var p := get_tree().get_first_node_in_group("Player") as Player
	if marker == null or p == null:
		return
	p.global_position = marker.global_position
	p.velocity = Vector2.ZERO
	if scene_file_path.ends_with("/06_ponte.tscn") and target_name == "From_02_bosque":
		p.respawn_grace_remaining = maxf(p.respawn_grace_remaining, 0.65)
	if scene_file_path.ends_with("/09_cripta.tscn"):
		p.respawn_grace_remaining = maxf(p.respawn_grace_remaining, 1.0)
	var camera := p.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or p.hp <= 0.0 or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if p.global_position.y > float($LevelBounds.height) + 70.0:
		p.velocity = Vector2.ZERO
		p.die()
