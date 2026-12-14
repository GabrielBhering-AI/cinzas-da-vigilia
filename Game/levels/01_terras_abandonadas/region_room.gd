extends Node2D
@export var room_title: String = ""
@export var room_subtitle: String = ""
@onready var title_label: Label = $RoomBanner/Title
@onready var subtitle_label: Label = $RoomBanner/Subtitle

var arrival_time := 0.0
var doorstep := Vector2.ZERO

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
	doorstep = p.global_position
	arrival_time = 3.5
	p.velocity = Vector2.ZERO
	p.respawn_grace_remaining = maxf(p.respawn_grace_remaining, 1.65)
	var camera := p.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()

func _physics_process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p) or p.hp <= 0.0 or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if arrival_time > 0.0:
		arrival_time -= _delta
		if p.global_position.distance_to(doorstep) > 24 or p.attack_area.monitoring:
			arrival_time = 0
		else:
			p.respawn_grace_remaining = maxf(p.respawn_grace_remaining,0.12)
	if $RoomBanner.visible and title_label.modulate.a > 0:
		for n in get_children():
			if (n.has_method("_on_damage_taken") and n.get("active") == true) or (n.has_method("_elite") and n.get("bar_visible") == true) or (n.get("guardian") == true and n.get("engaged") == true):
				$RoomBanner.hide()
				break
	if p.global_position.y > float($LevelBounds.height) + 70.0:
		if scene_file_path.ends_with("/06_ponte.tscn") and p.global_position.x >= 305 and p.global_position.x <= 485 and not SaveManager.persistent_data.get("switch:ponte_ajuda",false):
			SaveManager.persistent_data["switch:ponte_ajuda"] = true
			p.global_position = Vector2(86,260)
			p.velocity = Vector2.ZERO
			p.respawn_grace_remaining = 2.0
			p.get_node("Camera2D").reset_smoothing()
			var tip := Label.new()
			tip.text = "Perto do alto do salto, use C para avançar."
			tip.position = Vector2(0,60)
			tip.size = Vector2(480,24)
			tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tip.add_theme_font_override("font",preload("res://general/fonts/alagard.ttf"))
			tip.add_theme_font_size_override("font_size",13)
			tip.add_theme_constant_override("outline_size",4)
			tip.add_theme_color_override("font_outline_color",Color.BLACK)
			$RoomBanner.add_child(tip)
			var fade := create_tween()
			fade.tween_interval(4.0)
			fade.tween_property(tip,"modulate:a",0.0,0.5)
			fade.tween_callback(tip.queue_free)
			return
		p.velocity = Vector2.ZERO
		p.die()
