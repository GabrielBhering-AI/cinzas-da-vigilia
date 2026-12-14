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
## Temporary playtest mode; disable to restore the normal Game Over.
@export var retry_in_room_for_test := false
var test_player: Player
var old_test_flags: Array[bool] = []
var old_progression: Dictionary = {}
var old_hp: float
var old_charges: int
var old_essence: int
var phase: Phase = Phase.CRAWLLER
@onready var arena = $FinalBossArena
@onready var crawller = $Crawller
var shake_left := 0.0
var shake_strength := 0.0
var shake_camera: Camera2D
var saved_offset := Vector2.ZERO
var shake_phase := 0.0
var shake_duration := 0.24
@export var awakening_tremor_duration := 1.15
@export var awakening_fade_duration := 3.60
var entrance_player: Player

const TRANSITION_AUDIO = preload("res://general/bosses/final_boss/arena_transition_audio.gd")
@export var enable_extra_death_dissolve := true
var transition_audio

const PHASE_FX = preload("res://general/bosses/final_boss/phase_fx/phase_fx.gd")
@export var false_victory_duration := 4.5
var throne_fx: Node2D
var throne_clock := -1.0
var throne_active := false
var calm_pending := false
var lich_spawned := false
var death_origin := Vector2.ZERO

func _ready() -> void:
	# The persistent Player camera can already be current on a room retry.
	restore_arena_camera()
	transition_audio = TRANSITION_AUDIO.new()
	transition_audio.name = "ArenaTransitionAudio"
	add_child(transition_audio)
	throne_fx = PHASE_FX.new()
	add_child(throne_fx)
	throne_fx.center = arena.get_node("LichSpawn").global_position
	throne_fx.floor_y = throne_fx.center.y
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

func restore_arena_camera() -> void:
	# Explicitly select this room's fixed camera, not the persistent Player camera.
	var camera := get_node_or_null("ArenaCamera") as Camera2D
	if not is_instance_valid(camera):
		return
	camera.enabled = true
	camera.make_current()
	camera.reset_smoothing()
	camera.force_update_scroll()

func allows_test_room_retry() -> bool:
	return retry_in_room_for_test

func _enable_test_abilities() -> void:
	# PlayerSpawn instancia o jogador de forma adiada. Somente a cena de teste ativa isso.
	for i in range(30):
		await get_tree().process_frame
		var player := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(player):
			test_player = player
			old_test_flags.assign([player.unlock_all_abilities_for_testing, player.test_upgraded_dash])
			old_progression = player.upgrade_levels.duplicate()
			old_hp = player.hp
			old_charges = player.heal_charges
			old_essence = player.essence_hits
			player.progression_test_mode = true
			player.apply_progression(Player.MAX_UPGRADE_LEVELS, true)
			player.unlock_all_abilities_for_testing = true
			if enable_upgrades_for_test:
				player.test_upgraded_dash = true
			return

func _on_crawller_defeated() -> void:
	if phase != Phase.CRAWLLER:
		return
	# No ritual hint or refill during false victory.
	death_origin = crawller.global_position
	throne_fx.origin = death_origin
	throne_fx.load_group(2,-1,2.0)
	throne_clock = .30
	throne_active = true
	_shake(3.0)

func _on_crawller_death_finished() -> void:
	if phase != Phase.CRAWLLER:
		return
	phase = Phase.TRANSITION
	throne_active = false
	throne_fx.clear()
	calm_pending = true
	transition_audio.play_cue(&"arena_false_calm")
	await get_tree().create_timer(false_victory_duration,false).timeout
	if not is_inside_tree() or not calm_pending: return
	calm_pending = false
	var player := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(player) or player.hp <= 0.0: return
	entrance_player = player
	player.set_boss_transition_lock(self,true,throne_fx.center.x)
	# Shake first while the chamber is still purple, then begin the ritual.
	_shake(10.0, awakening_tremor_duration + 0.75)
	transition_audio.play_cue(&"arena_awakening_rumble")
	await get_tree().create_timer(awakening_tremor_duration,false).timeout
	if not is_inside_tree() or not is_instance_valid(player) or player.hp <= 0.0:
		transition_audio.stop_all()
		_release_entrance_player()
		return
	# From the ritual onward, let the player see the materialization.
	_soften_awakening_shake(2.2,awakening_fade_duration + 0.65)
	throne_fx.load_group(2,2.0)
	throne_clock = 6.30
	throne_active = true
	arena.transition_duration = awakening_fade_duration
	arena.transition_to_blood()
	arena.portal.hide()
	transition_audio.play_cue(&"arena_awakening_soft_rumble")
	transition_audio.play_cue(&"arena_ritual_transition")

func _on_arena_phase_changed(arena_phase: int) -> void:
	if phase != Phase.TRANSITION or arena_phase != 1:
		return
	phase = Phase.LICH_READY
	var player := get_tree().get_first_node_in_group("Player") as Player
	var spawn: Vector2 = arena.get_node("LichSpawn").global_position
	if lich_scene != null:
		var lich := lich_scene.instantiate() as Node2D
		if lich != null:
			lich.position = to_local(spawn)
			add_child(lich)
			lich_spawned = true
			if throne_active:
				_soften_awakening_shake(1.65,1.65)
				transition_audio.play_cue(&"arena_spawn_rumble_tail")
			transition_audio.play_cue(&"lich_entrance")
			if is_instance_valid(player):
				player.restore_health_and_heals()
				if player.hp > 0.0:
					transition_audio.play_cue(&"arena_restore")
				lich.target = player
				player.set_boss_transition_lock(lich,true,spawn.x)
				lich.active = true
				lich.hud.show()
			if lich.has_signal("impact_occurred"):
				lich.connect("impact_occurred", _shake)
			if lich.has_signal("death_animation_finished"):
				lich.connect("death_animation_finished", _on_final_boss_defeated)
	_release_entrance_player()
	lich_phase_ready.emit(spawn)

func _release_entrance_player() -> void:
	if is_instance_valid(entrance_player): entrance_player.set_boss_transition_lock(self,false)
	entrance_player = null

func _shake(strength: float, seconds: float = 0.24) -> void:
	var cam := get_viewport().get_camera_2d()
	if not is_instance_valid(cam): return
	if shake_left <= 0.0 or cam != shake_camera:
		_restore_camera()
		shake_camera = cam
		saved_offset = cam.offset
		shake_phase = 0.0
	shake_strength = maxf(shake_strength, strength)
	shake_left = maxf(shake_left, seconds)
	shake_duration = maxf(shake_duration, seconds)

func _soften_awakening_shake(strength: float, seconds: float) -> void:
	if not is_instance_valid(shake_camera) or shake_left <= 0.0:
		_shake(strength, seconds)
		return
	# Keep the original camera offset and phase, but extend the weaker tremor.
	shake_strength = minf(shake_strength,strength)
	shake_left = seconds
	shake_duration = seconds

func _process(delta: float) -> void:
	if throne_active:
		# Preserve the materialization cue at 8.85, but slow its buildup.
		var rate := 2.55 / awakening_fade_duration if throne_clock >= 6.30 and not lich_spawned else 1.0
		var previous_clock := throne_clock
		throne_clock += delta * rate
		throne_fx.tick(throne_clock,death_origin)
		_play_throne_cues(previous_clock, throne_clock)
		if throne_clock >= 10.9:
			throne_active = false
			throne_fx.clear()
	if shake_left <= 0.0: return
	shake_left = maxf(0.0, shake_left - delta)
	if not is_instance_valid(shake_camera):
		_restore_camera()
		return
	if shake_left == 0.0:
		_restore_camera()
	else:
		shake_phase += delta
		var envelope := minf(1.0, shake_left / minf(0.65,shake_duration))
		shake_camera.offset = saved_offset + Vector2(sin(shake_phase * 107.0), cos(shake_phase * 83.0)) * shake_strength * envelope

func _play_throne_cues(previous: float, current: float) -> void:
	# Same clock as the visual effects; no separate approximate audio timers.
	if phase == Phase.CRAWLLER and enable_extra_death_dissolve:
		if previous < 0.70 and current >= 0.70:
			transition_audio.play_cue(&"arena_crawller_dissolve")
	elif phase == Phase.TRANSITION or phase == Phase.LICH_READY:
		if previous < 6.75 and current >= 6.75:
			transition_audio.play_cue(&"arena_throne_eclipse")
		if previous < 8.20 and current >= 8.20:
			transition_audio.play_cue(&"arena_throne_lotus")
		if previous < 8.60 and current >= 8.60:
			transition_audio.play_cue(&"arena_throne_mist")

func _restore_camera() -> void:
	if is_instance_valid(shake_camera): shake_camera.offset = saved_offset
	shake_camera = null
	shake_strength = 0.0
	shake_left = 0.0
	shake_duration = 0.24

func _exit_tree() -> void:
	_release_entrance_player()
	_restore_camera()
	if is_instance_valid(test_player) and not test_player.is_queued_for_deletion() and old_test_flags.size() == 2:
		test_player.unlock_all_abilities_for_testing = old_test_flags[0]
		test_player.test_upgraded_dash = old_test_flags[1]
		test_player.progression_test_mode = false
		test_player.apply_progression(old_progression)
		test_player.hp = clampf(old_hp, 0.0, test_player.max_hp)
		test_player.heal_charges = clampi(old_charges, 0, test_player.max_heal_charges)
		test_player.essence_hits = 0 if test_player.heal_charges == test_player.max_heal_charges else old_essence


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
