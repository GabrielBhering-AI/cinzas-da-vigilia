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
func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame
func press_heal(player: Player) -> void:
	var event := InputEventAction.new()
	event.action = &"heal"
	event.pressed = true
	player._unhandled_input(event)
func _ready() -> void:
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	await frames(30)
	var boss = level.get_node("Crawller")
	var player: Player = get_tree().get_first_node_in_group("Player")
	player.apply_progression({"health": 2, "flasks": 2}, true)
	boss.set_physics_process(false)
	boss._rest()
	player.global_position = Vector2(140, boss.ground_y)
	player.velocity = Vector2.ZERO
	await frames(12)
	check(InputMap.has_action("heal") and InputMap.action_get_events("heal")[0].physical_keycode == KEY_F, "F binding")
	check(player.heal_charges == player.max_heal_charges and is_instance_valid(player.get_node("PlayerHud").heal_hud), "initial charges and HUD")
	press_heal(player)
	check(not player.heal_casting, "full HP cannot consume charge")
	player.hp = 12.0
	press_heal(player)
	check(player.heal_casting and player.current_state == player.heal_state, "heal input starts channel")
	await frames(25)
	check(player.heal_casting and player.hp == 12.0 and player.heal_charges == player.max_heal_charges, "no immediate healing or consumption")
	await frames(35)
	check(not player.heal_casting and player.hp == 17.0 and player.heal_charges == player.max_heal_charges - 1, "completed heal consumes one charge and gives five HP")
	press_heal(player)
	await frames(10)
	check(player.take_damage(2.0, player.global_position + Vector2(30, 0)), "damage accepted during channel")
	check(not player.heal_casting and player.heal_charges == player.max_heal_charges - 1 and player.hp == 15.0, "hit interrupts with no charge loss")
	await frames(80)
	player.global_position = Vector2(140, boss.ground_y)
	player.velocity = Vector2.ZERO
	await frames(10)
	player.hp = 19.0
	press_heal(player)
	await frames(60)
	check(player.hp == 20.0 and player.heal_charges == player.max_heal_charges - 2, "healing clamps to maximum")
	player.hp = 10.0
	player.heal_charges = 1
	press_heal(player)
	await frames(60)
	check(player.heal_charges == 0 and player.hp == 15.0, "third charge consumed")
	press_heal(player)
	check(not player.heal_casting, "no infinite healing with empty charges")
	player.refill_heals()
	check(player.heal_charges == player.max_heal_charges and player.hp == 15.0, "refill independent of HP")
	# Contact is tested in each tangible state, with player exactly inside core.
	boss.active = true
	var valid := true
	for st in [boss.State.REST, boss.State.TAKEOFF, boss.State.FLY, boss.State.DIVE_START, boss.State.DIVE, boss.State.DIVE_END, boss.State.IMPACT, boss.State.PROJECTILE, boss.State.EXPLOSION, boss.State.LAND]:
		boss.state = st
		boss._update_hurtbox()
		player.global_position = boss.hurt_shape.global_position + Vector2(0,28)
		player.hp = player.max_hp
		player.is_invulnerable = false
		player.damage_cooldown.stop()
		valid = valid and boss._apply_contact_damage() and player.hp == player.max_hp - boss.contact_attack_damage
		valid = valid and not boss._apply_contact_damage()
	check(valid, "contact damages in all ten tangible states, with cooldown")
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	player.dash_invulnerable = true
	check(not boss._apply_contact_damage(), "dash immunity respected")
	player.dash_invulnerable = false
	boss.state = boss.State.TELEPORT_OUT
	check(not boss._apply_contact_damage(), "no invisible teleport contact")
	boss.state = boss.State.TELEPORT_IN
	check(not boss._apply_contact_damage(), "no intangible reappearance contact")
	boss._rest()
	player.global_position = Vector2(100, boss.ground_y)
	player.velocity = Vector2.ZERO
	check(not boss._apply_contact_damage(), "no damage outside core")
	player.global_position = boss.hurt_shape.global_position + Vector2(0,28)
	player.hp = 20
	player.is_invulnerable = false
	player.damage_cooldown.stop()
	boss.set_physics_process(true)
	await frames(2)
	check(player.hp == 18.0, "physics loop applies contact without manual attack")
	boss.set_physics_process(false)
	player.global_position = Vector2(100, boss.ground_y)
	player.velocity = Vector2.ZERO
	player.hp = 4.0
	player.heal_charges = 0
	boss._rest()
	boss.hp = 0
	boss._die()
	check(not boss._apply_contact_damage(), "dead boss does not damage by contact")
	await get_tree().create_timer(5.2).timeout
	check(player.hp == 4.0 and player.heal_charges == 0 and not level.has_node("LichKing"), "false victory does not refill early")
	for i in range(480):
		if level.has_node("LichKing"): break
		await get_tree().physics_frame
	check(level.phase == level.Phase.LICH_READY and player.hp == player.max_hp and player.heal_charges == player.max_heal_charges, "phase II restores full HP and all charges")
	player.hp = 11.0
	player.heal_charges = 1
	level._on_arena_phase_changed(1)
	check(player.hp == 11.0 and player.heal_charges == 1, "phase refill only once")
	player.reset_after_death()
	check(player.hp == player.max_hp and player.heal_charges == player.max_heal_charges, "respawn refills charges")
	# Existing save data without charges remains compatible, while partial charges restore.
	SaveManager.save_data = {"hp": 9, "max_hp":20, "heal_charges":1, "x":140, "y":304}
	await SaveManager.setup_player()
	check(player.hp == 9 and player.heal_charges == 1, "saved charges restored")
	SaveManager.save_data.erase("heal_charges")
	await SaveManager.setup_player()
	check(player.heal_charges == player.max_heal_charges, "legacy save defaults to full charges")
	print("RESULT V4 passed=", passed, " failures=", failures)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
