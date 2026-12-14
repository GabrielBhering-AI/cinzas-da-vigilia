extends Node
var passed := 0
var failures := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print("PASS ",msg)
	else:
		failures += 1
		push_error("FAIL " + msg)
func frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame
func _ready() -> void:
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	await frames(35)
	var boss = level.get_node("Crawller")
	var p: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	boss.reset_pattern()
	boss.target = p
	p.global_position = Vector2(450, boss.ground_y)
	await frames(8)
	check(p.has_upgraded_dash(), "test scene provides upgraded dash")
	check(not p.can_ground_slam(), "slam remains disabled")
	boss.hp = boss.max_hp
	check(boss._wave_height() == 110.0, "phase I is original tall wave")
	boss.goal = Vector2(320, boss.ground_y)
	boss._release_waves(boss._wave_height())
	check(boss.waves.size()==2 and boss.waves[0].speed==245.0 and boss.waves[1].speed==245.0, "phase I speed and two waves")
	boss.hp = boss.max_hp / 2.0
	check(boss._wave_height() == boss.ground_y - boss.arena_ceiling_y, "phase II spans floor to ceiling")
	check(boss.waves[0].speed==245.0 and boss.waves[0].height==110.0, "existing wave keeps phase I parameters")
	boss.waves.clear()
	boss._release_waves(boss._wave_height())
	var w: Dictionary = boss.waves[1]
	check(w.speed==380.0 and is_equal_approx(w.pos.y-w.height/2.0,0.0), "phase II faster and top reaches ceiling")
	check(is_equal_approx(w.pos.y+w.height/2.0,boss.ground_y), "phase II bottom reaches floor")
	# Real player hurt test at maximum double-jump height.
	p.global_position = Vector2(w.pos.x, boss.ground_y-175)
	p.is_invulnerable = false
	p.damage_cooldown.stop()
	p.hp = 20
	check(boss._damage_in_rect(w.pos, Vector2(40,w.height),boss.impact_damage), "phase II hits airborne player")
	p.reset_after_death()
	p.global_position = Vector2(450,boss.ground_y)
	p.velocity=Vector2.ZERO
	await frames(10)
	boss.waves.clear()
	boss.goal=Vector2(370,boss.ground_y)
	boss._release_waves(boss._wave_height())
	p.sprite.flip_h=true
	var hp_before := p.hp
	var e := InputEventAction.new()
	e.action=&"dash"
	e.pressed=true
	p._unhandled_input(e)
	check(p.dash_invulnerable, "actual upgraded dash grants immunity")
	for i in range(12):
		await get_tree().physics_frame
		boss._update_effects(1.0/60.0)
	check(p.hp==hp_before and p.global_position.x < 450, "real dash crosses moving phase II wave without damage")
	check(not p.dash_invulnerable, "dash immunity ends")
	boss.waves.clear()
	p.global_position=Vector2(100,boss.ground_y)
	boss.global_position=Vector2(435,boss.ground_y-120)
	boss._land_after_attack()
	check(boss.state==boss.State.LAND and boss.sprite.animation==&"takeoff" and boss.sprite.frame==5, "landing begins with flight pose")
	var y_before: float = boss.global_position.y
	boss.set_physics_process(true)
	await frames(15)
	check(boss.state==boss.State.LAND and boss.global_position.y>y_before and boss.global_position.y<boss.ground_y and boss.sprite.frame<5, "landing traverses intermediate positions and frames")
	await frames(32)
	check(boss.state==boss.State.REST and is_equal_approx(boss.global_position.y,boss.ground_y) and boss.sprite.animation==&"idle", "landing ends at exact ground in idle")
	boss.set_physics_process(false)
	p.hp=20
	p.refill_heals()
	await frames(40)
	if DisplayServer.get_name() != "headless" and "--capture-hud" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/mnt/data/Cinzas_da_Vigilia_HUD_V24.png")
	print("RESULT V24 passed=",passed," failures=",failures)
	get_tree().quit(failures)
