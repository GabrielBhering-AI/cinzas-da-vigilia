extends Node
var passed := 0
var failures := 0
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
	seed(701)
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.3).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	boss.active = true
	boss.target = player
	player.is_invulnerable = true
	player.damage_cooldown.stop()
	boss.global_position = Vector2(350,304)
	player.global_position = Vector2(250,304)
	boss.hp = 54.0
	check(not boss.enraged, "above two thirds is normal")
	boss._begin_attack("Summon")
	boss.hp = 53.0
	check(boss.enraged, "below two thirds is enraged")
	boss._advance_animation(0.59)
	check(boss.pillars.size() == 1 and boss.pillars[0].height == 134.0, "cast snapshots height at startup across threshold")
	boss.pillars.clear()
	boss._begin_attack("Summon")
	boss._advance_animation(0.59)
	check(boss.pillars.size() == 2, "enraged cast creates two columns")
	var p: Dictionary = boss.pillars[0]
	var rect: Rect2 = boss._pillar_rect(p)
	check(is_equal_approx(rect.position.y, boss.arena_ceiling_y) and is_equal_approx(rect.end.y, boss.ground_y), "column covers floor to actual ceiling")
	player.global_position = Vector2(p.pos.x, 62.0)
	player.is_invulnerable = false
	player.dash_invulnerable = false
	player.slam_invulnerable = false
	player.damage_cooldown.stop()
	var old := player.hp
	boss._update_effects(0.8)
	check(player.hp == old, "full-height column warning is harmless")
	boss._update_effects(0.21)
	check(player.hp == old - boss.pillar_damage, "column damages player high above floor")
	player.global_position = Vector2((boss.pillars[0].pos.x + boss.pillars[1].pos.x) * 0.5, 62.0)
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	old = player.hp
	boss._update_effects(0.1)
	check(player.hp == old, "lateral safe space between columns")
	boss.pillars.clear()
	player.global_position = Vector2(250,304)
	player.is_invulnerable = true
	boss.global_position = Vector2(350,304)
	boss._prepare_attack("StaffSweep")
	check(boss.state == "windup" and boss.anim == "StaffSweep", "visible staff pose instead of hitbox indicator")
	boss._begin_attack("StaffSweep")
	var start: float = boss.global_position.x
	var goal: float = boss.attack_goal
	for i in range(15):
		boss._attack_motion(1.0/60.0)
		boss._advance_animation(1.0/60.0)
	check(boss.global_position.x < start - 20.0, "staff attack lunges toward player")
	player.global_position.x = 450.0
	boss._attack_motion(1.0/60.0)
	check(boss.attack_goal == goal and boss.facing == -1.0, "lunge does not track after tell")
	boss.global_position.x = 380.0
	player.global_position.x = 190.0
	boss._begin_attack("Cast")
	start = boss.global_position.x
	for i in range(30):
		boss._attack_motion(1.0/60.0)
		boss._advance_animation(1.0/60.0)
	check(absf(boss.global_position.x-start) > 30.0, "mage moves during spell charge")
	boss._rest(2.5)
	start = boss.global_position.x
	for i in range(90):
		boss._recovery_glide(1.0/60.0)
	check(absf(boss.global_position.x-start) > 20.0 and boss.anim == "Float", "continuous pressure while waiting for cooldown")
	boss.projectiles.clear()
	boss.pillars.clear()
	boss.reset_pattern()
	boss.hp = 39.0
	boss.announced_stage = 2
	boss.rage_announced = true
	boss._rest(0.1)
	player.global_position = Vector2(250,304)
	boss.set_physics_process(true)
	var moved := 0.0
	var previous: float = boss.global_position.x
	var moving := 0
	for i in range(120):
		await get_tree().create_timer(0.1).timeout
		var distance := absf(boss.global_position.x - previous)
		moved += distance
		if distance > 1.0:
			moving += 1
		previous = boss.global_position.x
	check(moved > 450.0 and moving >= 35, "autonomous fight has sustained movement against stationary player")
	print("MOVEMENT 12s distance=", moved, " moving_samples=", moving, "/120")
	print("RESULT LICH V7 passed=", passed, " failures=", failures)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
