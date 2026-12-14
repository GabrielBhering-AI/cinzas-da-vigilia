extends Node
var failures := 0
var attacks: Dictionary = {}
var phases: Array[int] = []
var damage_events := 0
var lich_ready_count := 0
func check(value: bool, description: String) -> void:
	if value:
		print("PASS: ", description)
	else:
		push_error("FAIL: " + description)
		failures += 1

func _ready() -> void:
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	var boss = level.get_node("Crawller")
	var arena = level.get_node("FinalBossArena")
	boss.attack_started.connect(func(a): attacks[a] = attacks.get(a, 0) + 1)
	arena.phase_changed.connect(func(p): phases.append(p))
	level.lich_phase_ready.connect(func(_p): lich_ready_count += 1)
	# Optional spawn path tested with a simple marker, never included in gameplay.
	var placeholder := Node2D.new()
	placeholder.name = "TestLich"
	var scene := PackedScene.new()
	scene.pack(placeholder)
	placeholder.free()
	level.lich_scene = scene
	await get_tree().create_timer(0.3).timeout
	var player = get_tree().get_first_node_in_group("Player")
	check(is_instance_valid(player), "player spawned")
	check(boss.sprite.sprite_frames.get_animation_names().size() == 12, "12 original animations")
	check(boss.sprite.sprite_frames.get_frame_texture(&"idle", 0).get_size() == Vector2(256, 256), "enhanced atlas 256px frame")
	check(player.can_use_ability("dash") and player.can_use_ability("double_jump") and player.can_use_ability("ground_slam"), "abilities available in test scene")
	check(boss._flight_height() == 120.0, "double jump flight height")
	check(boss.active, "boss proximity activation")
	check(arena.phase == 0, "initial arena violet")
	# Move into range and leave player invulnerable for a full AI cycle.
	player.global_position = Vector2(300, 304)
	player.is_invulnerable = true
	player.damage_cooldown.stop()
	await get_tree().create_timer(43.0).timeout
	for a in boss.ATTACKS:
		check(attacks.has(a), "AI executed " + String(a))
	check(boss.global_position.x >= boss.arena_left and boss.global_position.x <= boss.arena_right, "arena limits")
	# AttackArea protocol, same activation must not damage twice.
	boss._rest()
	player.global_position = boss.global_position + Vector2(-25, 0)
	var player_attack: AttackArea = player.get_node("AttackArea")
	var real_old: float = boss.hp
	player_attack.flip(1.0)
	player_attack.set_activate(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	player_attack.set_activate(false)
	check(boss.hp < real_old, "player AttackArea overlap damages boss")
	var hit := AttackArea.new()
	hit.damage = 5.0
	add_child(hit)
	var old: float = boss.hp
	boss.damage_area.take_damage(hit)
	check(boss.hp == old - 5.0, "player hit reduces boss HP")
	boss.damage_area.take_damage(hit)
	check(boss.hp == old - 5.0, "duplicate activation ignored")
	boss._enter(boss.State.TELEPORT_OUT, &"teleport_out")
	hit.activation_id += 1
	boss.damage_area.take_damage(hit)
	check(boss.hp == old - 5.0, "teleport invulnerable")
	boss._enter(boss.State.FLY, &"fly", 1.0)
	hit.activation_id += 1
	old = boss.hp
	boss.damage_area.take_damage(hit)
	check(is_equal_approx(boss.hp, old - hit.damage * boss.armor_damage_multiplier), "armor halves sword damage during attack")
	boss._rest()
	old = boss.hp
	player.slam_attack_area.activation_id += 1
	boss.damage_area.take_damage(player.slam_attack_area)
	check(is_equal_approx(boss.hp, old - player.slam_attack_area.damage * boss.slam_recovery_multiplier), "ground slam bonus during recovery")
	# Test real player damage function and dash invulnerability.
	boss._rest()
	player.is_invulnerable = false
	player.dash_invulnerable = false
	player.slam_invulnerable = false
	var player_hp: float = player.hp
	check(boss._damage_in_rect(player.global_position + Vector2(0, -28), Vector2(50, 60), 2.0), "attack hits player through real combat")
	check(player.hp == player_hp - 2.0, "player damage value")
	check(not boss._damage_in_rect(player.global_position + Vector2(0, -28), Vector2(50, 60), 2.0), "player invulnerability respected")
	# Reset on player death while a pattern is active.
	player.hp = 0
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(boss.hp == boss.max_hp and boss.state == boss.State.REST and boss.projectiles.is_empty(), "combat resets after player death")
	player.hp = player.max_hp
	await get_tree().physics_frame
	await get_tree().physics_frame
	boss._rest()
	hit.damage = boss.max_hp * 0.55
	hit.activation_id += 1
	boss.damage_area.take_damage(hit)
	check(boss.enraged, "enrage below 50 percent")
	check(boss._wave_height() > 105.0, "enraged wave higher than normal jump")
	boss.goal = Vector2(320, boss.ground_y)
	boss._release_waves(boss._wave_height())
	check(boss.waves.size() == 2 and boss.waves[0].height == boss.high_wave_height, "high shockwaves generated")
	# Actual damage geometry: feet at normal-jump apex remain in tall wave; double-jump clears it.
	var wave: Dictionary = boss.waves[0]
	player.is_invulnerable = false
	player.dash_invulnerable = false
	player.slam_invulnerable = false
	player.global_position = Vector2(wave.pos.x, boss.ground_y - 102.0)
	check(boss._damage_in_rect(wave.pos, Vector2(40, wave.height), boss.impact_damage), "normal jump apex intersects tall wave")
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	player.global_position = Vector2(wave.pos.x, boss.ground_y - 150.0)
	check(not boss._damage_in_rect(wave.pos, Vector2(40, wave.height), boss.impact_damage), "double jump height clears tall wave")
	player.global_position = Vector2(wave.pos.x, boss.ground_y)
	player.dash_invulnerable = true
	check(not boss._damage_in_rect(wave.pos, Vector2(40, wave.height), boss.impact_damage), "upgraded dash crosses tall wave without damage")
	player.dash_invulnerable = false
	boss.waves.clear()
	boss.projectiles.clear()
	boss._fire_volley()
	boss._fire_volley(3)
	check(boss.projectiles.size() == 8, "enraged projectile double volley")
	boss.projectiles.clear()
	# Without test abilities, fallback remains viable.
	player.unlock_all_abilities_for_testing = false
	player.double_jump = false
	check(boss._wave_height() == 24.0 and boss._flight_height() <= 75.0, "accessible fallback without double jump")
	player.unlock_all_abilities_for_testing = true
	hit.damage = 100.0
	hit.activation_id += 1
	boss.damage_area.take_damage(hit)
	check(boss.is_dead and arena.phase == 0 and not arena.transitioning, "death animation precedes transition")
	await get_tree().create_timer(1.4).timeout
	check(arena.transitioning, "transition started after death animation")
	await get_tree().create_timer(3.5).timeout
	check(arena.phase == 1 and level.phase == level.Phase.LICH_READY, "blood arena reached")
	check(lich_ready_count == 1 and level.has_node("TestLich"), "Lich spawn hook once")
	check(level.get_node("TestLich").global_position == arena.get_node("LichSpawn").global_position, "Lich spawn position")
	check(boss.projectiles.is_empty() and boss.waves.is_empty() and not boss.sprite.visible, "death clears attacks and sprite")
	print("RESULT failures=", failures, " attacks=", attacks)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
