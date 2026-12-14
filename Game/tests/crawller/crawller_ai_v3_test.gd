extends Node
var failures := 0
var passed := 0

func check(value: bool, label: String) -> void:
	if value:
		passed += 1
		print("PASS: ", label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func frames(count: int) -> void:
	for i in range(count):
		await get_tree().physics_frame

func _ready() -> void:
	seed(137)
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	await frames(30)
	var boss = level.get_node("Crawller")
	var player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	player.global_position = Vector2(320, boss.ground_y)
	boss.global_position = Vector2(320, boss.ground_y - 120)
	boss.reset_pattern()
	boss.global_position = Vector2(320, boss.ground_y - 120)
	boss.observed_velocity = Vector2(1000, -1000)
	check(is_equal_approx(boss._predicted_x(1.0), 320.0 + boss.prediction_limit), "prediction bounded even for dash speed")
	boss.observed_velocity = Vector2.ZERO
	boss.global_position = Vector2(320, boss.ground_y)
	boss.moving_ratio = 0.0
	boss.airborne_ratio = 0.0
	boss.edge_ratio = 0.0
	var still_score: float = boss._attack_score(&"impact")
	var still_dive: float = boss._attack_score(&"dive")
	boss.moving_ratio = 1.0
	boss.airborne_ratio = 1.0
	check(boss._attack_score(&"impact") < still_score and boss._attack_score(&"dive") > still_dive, "moving airborne player changes priorities")
	var center_teleport: float = boss._attack_score(&"teleport")
	boss.edge_ratio = 1.0
	check(boss._attack_score(&"teleport") > center_teleport, "edge camping increases teleport score")
	var calm: float = boss._attack_score(&"explosion")
	boss.aggression = 1.0
	check(boss._attack_score(&"explosion") > calm, "aggression increases close-range explosion score")
	check(boss._safe_side(boss.arena_left + 5, -1.0, 125.0) == 1.0 and boss._safe_side(boss.arena_right - 5, 1.0, 125.0) == -1.0, "repositioning avoids arena corners")
	boss.reset_pattern()
	var counts := {}
	var previous: StringName = &""
	var no_repetition := true
	var cooldown_ok := true
	var last_impact := -100.0
	var last_teleport := -100.0
	for i in range(100):
		boss.ai_clock = i * 2.0
		var selected: StringName = boss._choose_attack()
		counts[selected] = counts.get(selected, 0) + 1
		no_repetition = no_repetition and selected != previous
		if selected == &"impact":
			cooldown_ok = cooldown_ok and boss.ai_clock - last_impact >= boss.impact_cooldown
			last_impact = boss.ai_clock
		if selected == &"teleport":
			cooldown_ok = cooldown_ok and boss.ai_clock - last_teleport >= boss.teleport_cooldown
			last_teleport = boss.ai_clock
		previous = selected
	check(no_repetition, "100 selections without identical consecutive patterns")
	check(cooldown_ok, "impact and teleport cooldowns respected")
	var diverse := true
	for attack in boss.ATTACKS:
		diverse = diverse and counts.get(attack, 0) >= 10
	check(diverse, "all five attacks remain represented over 100 choices")
	boss.attack_order.assign([&"impact"])
	boss.last_attack = &"dive"
	boss.last_used.clear()
	boss.projectiles.append({"pos": Vector2.ZERO})
	check(boss._choose_attack() != &"impact", "impact never starts on lingering projectiles")
	boss.reset_pattern()
	check(boss.last_used.is_empty() and boss.recent_attacks.is_empty() and boss.aggression == 0.0 and boss.ai_clock == 0.0, "AI memory cleared on reset")
	for rage in [false, true]:
		boss.reset_pattern()
		boss.hp = boss.max_hp * (0.40 if rage else 1.0)
		player.global_position = Vector2(320, boss.ground_y)
		player.is_invulnerable = true
		boss.global_position = Vector2(200, boss.ground_y - 120)
		boss._begin_attack(&"impact")
		var contact: float = boss.impact_contact_time
		var release: float = boss.impact_wave_time
		check(contact >= 1.0 and release - contact >= 0.33, "minimum warning and delayed release, rage=" + str(rage))
		var locked: Vector2 = boss.goal
		var height: float = boss.impact_height_locked
		player.global_position.x += 100
		boss.elapsed = contact - 0.01
		boss._update_impact_attack()
		check(boss.fired == 0 and boss.waves.is_empty() and boss.goal == locked, "no damage activation before contact; target locked, rage=" + str(rage))
		boss.elapsed = contact
		boss._update_impact_attack()
		check(boss.fired == 1 and boss.waves.is_empty() and boss.sprite.frame == 10 and boss.global_position.is_equal_approx(locked), "landing synced to frame 10 without barriers, rage=" + str(rage))
		boss.elapsed = release - 0.01
		boss._update_impact_attack()
		check(boss.waves.is_empty(), "barriers absent until release, rage=" + str(rage))
		boss.elapsed = release
		boss._update_impact_attack()
		boss._update_impact_attack()
		check(boss.waves.size() == 2 and boss.waves[0].height == height and boss.waves[0].dir == -1.0 and boss.waves[1].dir == 1.0, "two locked-height barriers released exactly once, rage=" + str(rage))
		boss.elapsed = boss.duration
		boss._update_impact_attack()
		check(boss.state == boss.State.REST and boss.sprite.is_playing(), "idle animation resumes after manual frames, rage=" + str(rage))
	# Test actual player jump physics while a high barrier moves toward the player.
	boss.reset_pattern()
	boss.hp = boss.max_hp
	player.global_position = Vector2(430, boss.ground_y)
	player.velocity = Vector2.ZERO
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	player.hp = player.max_hp
	await frames(10)
	var start_y: float = player.global_position.y
	check(player.is_on_floor(), "player grounded before real jump test")
	boss.goal = Vector2(320, boss.ground_y)
	var hp_before: float = player.hp
	var jump := InputEventAction.new()
	jump.action = &"jump"
	jump.pressed = true
	player._unhandled_input(jump)
	await frames(25)
	player._unhandled_input(jump)
	await frames(12)
	check(player.air_jump_used and start_y - player.global_position.y > boss.first_phase_wave_height, "real double jump reaches above tall wave")
	boss._release_waves(boss.first_phase_wave_height)
	for i in range(36):
		await get_tree().physics_frame
		boss._update_effects(1.0 / 60.0)
	check(player.hp == hp_before, "real double jump clears moving barrier without damage")
	print("RESULT V3 passed=", passed, " failures=", failures, " choices=", counts)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
