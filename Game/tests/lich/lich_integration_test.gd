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
func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	await frames(20)
	var player: Player = get_tree().get_first_node_in_group("Player")
	var crawller = level.get_node("Crawller")
	crawller.set_physics_process(false)
	player.global_position = Vector2(105, 304)
	player.hp = 3.0
	player.heal_charges = 0
	crawller._die()
	await get_tree().create_timer(5.3).timeout
	var lich = level.get_node_or_null("LichKing")
	check(lich != null, "real Lich spawns after Crawller death and transition")
	if lich == null:
		get_tree().quit(1)
		return
	check(level.arena.phase == 1, "blood arena")
	check(player.hp == player.max_hp and player.heal_charges == player.max_heal_charges, "phase refill")
	check(lich.global_position == level.arena.get_node("LichSpawn").global_position, "correct spawn")
	lich.set_physics_process(false)
	lich.target = player
	lich.active = true
	check(lich.DATA.ANIMS.size() == 10 and lich.DATA.FX.size() == 3, "10 animations and 3 effects")
	lich._rest(0.8)
	var old: float = lich.hp
	player.attack_area.damage = 2.0
	player.attack_area.activation_id += 1
	lich._on_damage_taken(player.attack_area)
	lich._on_damage_taken(player.attack_area)
	check(is_equal_approx(lich.hp, old - 2.0), "sword damage only once per activation")
	player.slam_attack_area.damage = 4.0
	player.slam_attack_area.activation_id += 1
	old = lich.hp
	lich._on_damage_taken(player.slam_attack_area)
	check(is_equal_approx(lich.hp, old - 5.0), "slam bonus")
	lich.global_position = Vector2(380, 304)
	player.global_position = Vector2(190, 304)
	lich._begin_attack("Cast")
	lich._advance_animation(0.64)
	check(lich.projectiles.is_empty(), "no shot before frame seven")
	lich._advance_animation(0.02)
	check(lich.projectiles.size() == 1, "bolt fires at original frame seven")
	lich.projectiles.clear()
	lich.hp = lich.max_hp * 0.4
	lich._begin_attack("Cast")
	lich._advance_animation(0.66)
	check(lich.projectiles.size() == 3, "enraged triple volley")
	lich.projectiles.clear()
	lich._begin_attack("Summon")
	lich._advance_animation(0.59)
	check(lich.pillars.size() == 2, "enraged two pillars")
	var point: Vector2 = lich.pillars[0].pos
	player.global_position = point
	player.is_invulnerable = false
	player.dash_invulnerable = false
	player.slam_invulnerable = false
	player.damage_cooldown.stop()
	old = player.hp
	lich._update_effects(0.8)
	check(player.hp == old, "pillar warning deals no damage")
	lich._update_effects(0.21)
	check(player.hp == old - lich.pillar_damage, "pillar active damage")
	lich.pillars.clear()
	lich._rest(0.8)
	player.global_position = lich.global_position
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	old = player.hp
	check(lich._apply_contact_damage() and player.hp == old - lich.contact_attack_damage, "contact hurts")
	check(not lich._apply_contact_damage(), "contact respects invulnerability")
	lich._begin_attack("TeleportOut")
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	check(not lich._apply_contact_damage(), "teleport no contact")
	old = lich.hp
	player.attack_area.activation_id += 1
	lich._on_damage_taken(player.attack_area)
	check(lich.hp == old, "teleport invulnerability")
	check(absf(lich.teleport_x - player.global_position.x) >= 95.0, "safe teleport destination")
	lich._rest(0.8)
	player.global_position = Vector2(110, 304)
	var seen: Dictionary = {}
	for i in range(100):
		lich.clock += 7.0
		var next: String = lich._choose_attack()
		seen[next] = true
		lich.last_pattern = next
	check(seen.size() == 4, "all four decision patterns available")
	lich._begin_attack("StaffSweep")
	lich._advance_animation(0.31)
	check(lich.frame_index == 4, "sweep active frame aligned")
	lich._rest(0.8)
	player.hp = 0.0
	lich.set_physics_process(true)
	await frames(3)
	check(lich.hp == lich.max_hp and lich.state == "intro" and lich.projectiles.is_empty(), "death resets phase II combat")
	player.reset_after_death()
	player.global_position = Vector2(100,304)
	lich.set_physics_process(false)
	lich._rest(0.8)
	player.attack_area.damage = 1000
	player.attack_area.activation_id += 1
	lich._on_damage_taken(player.attack_area)
	check(lich.hp == 12.0 and not lich.is_dead, "lethal damage cannot skip ritual")
	lich.ultimate_started = true
	lich.ultimate_finished = true
	player.attack_area.activation_id += 1
	lich._on_damage_taken(player.attack_area)
	check(lich.is_dead and not lich._apply_contact_damage(), "death disables combat")
	await get_tree().create_timer(4.2).timeout
	check(level.victory_shown and lich.anim == "Death" and lich.finished, "death animation and victory")
	print("RESULT LICH passed=", passed, " failures=", failures)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
