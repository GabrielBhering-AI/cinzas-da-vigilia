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
	SaveManager.persistent_data["guardian:ultima_vigilia"] = true
	await get_tree().create_timer(5.5).timeout
	if not is_inside_tree(): return
	var overlay := CanvasLayer.new()
	overlay.layer = 22
	add_child(overlay)
	var bg := ColorRect.new()
	bg.color = Color(0.025,0.012,0.025,0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(bg)
	var col := VBoxContainer.new()
	bg.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	col.position = get_viewport_rect().size/2-Vector2(170,47)
	col.size = Vector2(340,94)
	var title := Label.new()
	title.text = "A ÚLTIMA VIGÍLIA TERMINOU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",preload("res://general/fonts/alagard.ttf"))
	title.add_theme_font_size_override("font_size",18)
	title.add_theme_color_override("font_color",Color("eac58f"))
	col.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Cinzas da Vigília — Fim"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subtitle)
	var back := Button.new()
	back.text = "Voltar ao menu"
	col.add_child(back)
	back.pressed.connect(_return_to_menu)
	back.grab_focus()
func _return_to_menu() -> void:
	var p := get_tree().get_first_node_in_group("Player")
	if is_instance_valid(p): p.queue_free()
	SceneManager.transition_scene("res://tile_screen/title_screen.tscn","",Vector2.ZERO,"up")
