extends Node2D
## Controlador das duas fases. A cena do Lich pode ser atribuida no Inspector.
signal lich_phase_ready(spawn_position: Vector2)
signal final_boss_defeated
@export var start_at_lich_for_test := false
var victory_shown := false
enum Phase { CRAWLLER, TRANSITION, LICH_READY }
@export var lich_scene: PackedScene
@export var enable_abilities_for_test := false
@export var enable_upgrades_for_test := false
var test_player: Player
var old_test_flags: Array[bool] = []
var phase: Phase = Phase.CRAWLLER
@onready var arena = $FinalBossArena
@onready var crawller = $Crawller
var shake_left := 0.0
var shake_strength := 0.0
var shake_camera: Camera2D
var saved_offset := Vector2.ZERO

func _ready() -> void:
	crawller.defeated.connect(_on_crawller_defeated)
	crawller.death_animation_finished.connect(_on_crawller_death_finished)
	crawller.impact_occurred.connect(_shake)
	arena.phase_changed.connect(_on_arena_phase_changed)
	if enable_abilities_for_test:
		_enable_test_abilities()
	if start_at_lich_for_test:
		crawller.hide()
		crawller.set_physics_process(false)
		crawller.damage_area.set_deferred("monitorable", false)
		phase = Phase.TRANSITION
		arena.set_phase(1)

func _enable_test_abilities() -> void:
	# PlayerSpawn instancia o jogador de forma adiada. Somente a cena de teste ativa isso.
	for i in range(30):
		await get_tree().process_frame
		var player := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(player):
			test_player = player
			old_test_flags.assign([player.unlock_all_abilities_for_testing, player.test_upgraded_dash, player.test_upgraded_ground_slam])
			player.unlock_all_abilities_for_testing = true
			if enable_upgrades_for_test:
				player.test_upgraded_dash = true
				player.test_upgraded_ground_slam = false
			return

func _on_crawller_defeated() -> void:
	if phase != Phase.CRAWLLER:
		return
	# O circulo do ritual fica no ponto de surgimento do Lich.
	arena.show_ritual_circle()
	_shake(3.0)

func _on_crawller_death_finished() -> void:
	if phase != Phase.CRAWLLER:
		return
	phase = Phase.TRANSITION
	_shake(4.5)
	arena.transition_to_blood()

func _on_arena_phase_changed(arena_phase: int) -> void:
	if phase != Phase.TRANSITION or arena_phase != 1:
		return
	phase = Phase.LICH_READY
	var player := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(player):
		player.restore_health_and_heals()
	var spawn: Vector2 = arena.get_node("LichSpawn").global_position
	if lich_scene != null:
		var lich := lich_scene.instantiate() as Node2D
		if lich != null:
			lich.position = to_local(spawn)
			add_child(lich)
			if lich.has_signal("impact_occurred"):
				lich.connect("impact_occurred", _shake)
			if lich.has_signal("death_animation_finished"):
				lich.connect("death_animation_finished", _on_final_boss_defeated)
	lich_phase_ready.emit(spawn)

func _shake(strength: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if not is_instance_valid(cam):
		return
	if shake_left <= 0.0 or cam != shake_camera:
		_restore_camera()
		shake_camera = cam
		saved_offset = cam.offset
	shake_strength = maxf(shake_strength, strength)
	shake_left = 0.24

func _process(delta: float) -> void:
	if shake_left <= 0.0:
		return
	shake_left = maxf(0.0, shake_left - delta)
	if not is_instance_valid(shake_camera):
		return
	if shake_left == 0.0:
		_restore_camera()
	else:
		shake_camera.offset = saved_offset + Vector2(sin(shake_left * 117.0), cos(shake_left * 93.0)) * shake_strength * (shake_left / 0.24)

func _restore_camera() -> void:
	if is_instance_valid(shake_camera):
		shake_camera.offset = saved_offset
	shake_camera = null
	shake_strength = 0.0

func _exit_tree() -> void:
	_restore_camera()
	if is_instance_valid(test_player) and old_test_flags.size() == 3:
		test_player.unlock_all_abilities_for_testing = old_test_flags[0]
		test_player.test_upgraded_dash = old_test_flags[1]
		test_player.test_upgraded_ground_slam = old_test_flags[2]


func _on_final_boss_defeated() -> void:
	if victory_shown:
		return
	victory_shown = true
	final_boss_defeated.emit()
	var overlay := CanvasLayer.new()
	overlay.layer = 18
	add_child(overlay)
	var label := Label.new()
	overlay.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.position = get_viewport_rect().size * 0.5 - Vector2(180, 24)
	label.size = Vector2(360, 48)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "A VIGÍLIA FOI VENCIDA"
	label.add_theme_font_override("font", preload("res://general/fonts/alagard.ttf"))
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("f6ce9e"))
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 1.0, 0.7)
	tween.tween_interval(3.5)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.tween_callback(overlay.queue_free)
