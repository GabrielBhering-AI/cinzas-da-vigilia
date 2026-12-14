extends Node
var failures := 0
var passed := 0
func check(ok: bool, description: String) -> void:
	if ok:
		passed += 1
		print("PASS ", description)
	else:
		failures += 1
		push_error("FAIL " + description)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	seed(213)
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.3).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	player.is_invulnerable = true
	player.damage_cooldown.stop()
	boss.set_physics_process(false)
	boss.target = player
	boss.active = true
	boss.global_position = Vector2(350,304)
	player.global_position = Vector2(275,304)
	boss._rest(0.47)
	check(boss.anim == "Idle" and boss.recovery_hold >= 0.12, "short counterattack window retained")
	var start: float = boss.global_position.x
	boss._recovery_glide(0.1)
	check(boss.global_position.x > start and boss.anim == "Float", "recovery retreat uses original float animation")
	boss.global_position.x = 535.0
	for i in range(40):
		boss._glide_to(700.0, 205.0, 1.0/60.0)
	check(boss.global_position.x <= boss.arena_right, "gliding clamps to arena")
	boss.global_position = Vector2(350,304)
	boss._begin_attack("StaffSweep")
	boss._advance_animation(0.4)
	check(boss.sweep_flashes.size() == 1, "sweep flash triggers on original strike frame")
	boss._begin_attack("Cast")
	boss._advance_animation(0.66)
	check(boss.projectiles.size() == 1, "projectile timing remains synced")
	boss.projectiles.clear()
	boss.global_position = Vector2(400,304)
	boss.hp = 30.0
	boss.rage_announced = true
	boss.announced_stage = 2
	boss._begin_attack("TeleportOut")
	boss.set_physics_process(true)
	await get_tree().create_timer(1.0).timeout
	check(boss.teleport_bursts.size() > 0, "teleport leaves visual burst")
	await get_tree().create_timer(1.25).timeout
	check(boss.combo_cooldown > boss.clock and boss.last_pattern != "TeleportOut", "enraged teleport leads to attack")
	boss.reset_pattern()
	check(boss.afterimages.is_empty() and boss.teleport_bursts.is_empty() and boss.sweep_flashes.is_empty(), "reset clears V6 effects")
	boss.set_physics_process(false)
	boss._rest(1.0)
	boss.state = "move"
	boss.glide_speed = 145.0
	boss._update_visual_trails(0.07)
	check(boss.afterimages.size() == 1, "fast motion produces a sprite trail")
	boss.state = "rest"
	boss.glide_speed = 0.0
	boss._update_visual_trails(0.3)
	check(boss.afterimages.is_empty(), "sprite trails expire")
	print("RESULT LICH V6 passed=", passed, " failures=", failures)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
