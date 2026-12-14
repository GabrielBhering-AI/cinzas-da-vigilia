extends Node
## Run from its own scene. Changes the actual current room and tests two deaths.
## No checkpoint is loaded or saved.
var failures := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS V56 retry: ", message)
	else:
		failures += 1
		push_error("FAIL V56 retry: " + message)

func wait_for_room(previous_id: int) -> bool:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var room := get_tree().current_scene
		var player := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(room) and room.get_instance_id() != previous_id and room.scene_file_path == "res://final_boss_test.tscn" and is_instance_valid(player) and not SceneManager.is_transitioning and not player.test_room_retry_pending and player.hp > 0.0:
			return true
	return false

func verify_camera() -> void:
	var room := get_tree().current_scene
	var camera := room.get_node_or_null("ArenaCamera") as Camera2D
	var player := get_tree().get_first_node_in_group("Player") as Player
	check(is_instance_valid(camera) and camera.is_current() and room.get_viewport().get_camera_2d() == camera, "fixed arena camera is current")
	if is_instance_valid(camera):
		check(camera.position.is_equal_approx(Vector2(320, 180)) and camera.zoom.is_equal_approx(Vector2(0.75, 0.75)), "original arena framing preserved")
	if is_instance_valid(player):
		var player_camera := player.get_node_or_null("Camera2D") as Camera2D
		check(is_instance_valid(player_camera) and not player_camera.is_current(), "Player camera is not current in arena")

func verify_reset() -> void:
	verify_camera()
	var room = get_tree().current_scene
	var player := get_tree().get_first_node_in_group("Player") as Player
	var spawn := room.get_node("PlayerSpawn") as Node2D
	var crawller = room.get_node("Crawller")
	check(is_equal_approx(player.hp, player.max_hp) and player.heal_charges == player.max_heal_charges and player.essence_hits == 0, "HP, flasks and essence reset")
	check(player.global_position.distance_to(spawn.global_position) < 20.0, "player returned to arena spawn")
	check(room.phase == 0 and not room.lich_spawned and room.get_node_or_null("LichKing") == null, "whole encounter reset to Crawller")
	check(not crawller.is_dead and is_equal_approx(crawller.hp, crawller.max_hp), "Crawller has full HP")
	check(not is_instance_valid(player.game_over_instance), "no Game Over menu")

func run() -> void:
	# Detach the runner before the current test scene is destroyed.
	reparent(get_tree().root)
	var result := get_tree().change_scene_to_file("res://final_boss_test.tscn")
	if result != OK or not await wait_for_room(0):
		check(false, "arena loaded")
		get_tree().quit(1)
		return
	var room = get_tree().current_scene
	var player := get_tree().get_first_node_in_group("Player") as Player
	verify_camera()
	var old_id: int = room.get_instance_id()
	room.get_node("Crawller").hp = 1.0
	player.heal_charges = 0
	player.die()
	if not await wait_for_room(old_id):
		check(false, "automatic retry after Crawller death")
		get_tree().quit(1)
		return
	verify_reset()
	# Reach the real Lich spawn hook without replaying the whole Crawller fight.
	room = get_tree().current_scene
	room.crawller.hide()
	room.crawller.set_physics_process(false)
	room.phase = 1
	room.arena.set_phase(1)
	await get_tree().process_frame
	var lich = room.get_node_or_null("LichKing")
	check(is_instance_valid(lich), "Lich spawns for second retry test")
	if not is_instance_valid(lich):
		get_tree().quit(1)
		return
	player = get_tree().get_first_node_in_group("Player") as Player
	lich.hp = 0.0
	lich.announced_stage = 3
	lich._begin_false_victory()
	lich._start_ritual()
	old_id = room.get_instance_id()
	player.heal_charges = 1
	player.die()
	if not await wait_for_room(old_id):
		check(false, "automatic retry during Last Vigil")
		get_tree().quit(1)
		return
	verify_reset()
	print("V56 retry failures: ", failures)
	get_tree().quit(failures)
