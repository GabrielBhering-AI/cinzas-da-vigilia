extends Node
var attacks: Dictionary = {}
var failures := 0
var passed := 0
func check(ok: bool, message: String) -> void:
	if ok:
		passed += 1
		print("PASS ", message)
	else:
		failures += 1
		push_error("FAIL " + message)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.3).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	check(level.arena.phase == 1 and not level.crawller.visible and not level.crawller.is_physics_processing(), "standalone phase II scene")
	boss.attack_started.connect(func(a): attacks[a] = attacks.get(a, 0) + 1)
	player.is_invulnerable = true
	player.damage_cooldown.stop()
	var safe := true
	# Test real autonomous decisions across both health thresholds and different positions.
	for i in range(110):
		if i % 14 == 0:
			player.global_position = Vector2(120 + (i * 31) % 390, 304)
			player.velocity = Vector2.ZERO
		if i == 50:
			boss.hp = 30.0
			boss.health_bar.value = boss.hp
		await get_tree().create_timer(0.45).timeout
		safe = safe and boss.global_position.x >= boss.arena_left and boss.global_position.x <= boss.arena_right
	check(safe, "AI respects arena limits")
	check(attacks.size() == 4, "AI actually executes all four patterns")
	check(boss.rage_announced, "rage transition executed")
	check(player.hp == player.max_hp, "invulnerability respected across AI attacks")
	# Verify real AttackArea collision and actual sweep contact, not only direct method calls.
	boss.set_physics_process(false)
	boss._rest(5.0)
	boss.global_position = Vector2(320, 304)
	player.global_position = Vector2(290,304)
	player.velocity = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	var old: float = boss.hp
	player.attack_area.flip(1.0)
	player.attack_area.set_activate(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.attack_area.set_activate(false)
	check(boss.hp < old, "real player sword overlaps Lich hurtbox")
	boss._rest(1.0)
	boss._face(210.0)
	boss._prepare_attack("StaffSweep")
	check(boss.state == "windup" and boss.anim == "Idle", "extra sweep warning precedes original animation")
	player.global_position = Vector2(249, 304)
	player.velocity = Vector2.ZERO
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	old = player.hp
	boss.set_physics_process(true)
	await get_tree().create_timer(0.18).timeout
	check(player.hp == old, "sweep warning is harmless")
	await get_tree().create_timer(0.64).timeout
	check(player.hp == old - boss.sweep_damage, "real sweep inflicts its intended damage")
	print("RESULT LICH AI passed=", passed, " failures=", failures, " patterns=", attacks)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
