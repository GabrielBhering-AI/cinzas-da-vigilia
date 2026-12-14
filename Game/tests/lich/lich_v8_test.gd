extends Node
var passed := 0
var failures := 0
func check(ok: bool, description: String) -> void:
	if ok:
		passed += 1
		print("PASS ",description)
	else:
		failures += 1
		push_error("FAIL " + description)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	seed(123)
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.35).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	boss.target = player
	boss.active = true
	player.is_invulnerable = true
	boss.hp = 80.0
	check(boss.combat_stage == 1 and not boss.enraged, "stage I normal")
	boss.hp = 53.0
	check(boss.combat_stage == 2 and boss.enraged, "stage II at two thirds")
	boss.hp = 26.0
	check(boss.combat_stage == 3, "stage III at one third")
	check(boss.stage_ticks.size() == 2, "three bar segments")
	boss.global_position = Vector2(330,304)
	player.global_position = Vector2(260,304)
	boss._enter_stage(3)
	var choices: Dictionary = {}
	for i in range(160):
		boss.clock += 8.0
		var pattern: String = boss._choose_attack()
		choices[pattern] = true
		boss.last_pattern = pattern
	check(choices.size()==6 and not choices.has("Cast") and not choices.has("Summon") and not choices.has("TeleportOut"), "exactly six stage III patterns")
	for spec in [["SwordRain","Summon",0.59,7,"sword"],["Eclipse","Cast",0.66,1,"eclipse"],["RuinSlash","StaffSweep",0.50,2,"ruin"],["Legion","Summon",0.59,4,"ghost"]]:
		boss._clear_hazards()
		boss._begin_attack(spec[0])
		check(boss.anim==spec[1] and boss.special.is_empty(), spec[0]+" uses original pose before release")
		boss._advance_animation(spec[2])
		check(boss.special.size()==spec[3] and boss.special[0].kind==spec[4], spec[0]+" releases on original frame")
	boss._clear_hazards()
	boss._begin_attack("SwordRain")
	boss._advance_animation(0.59)
	var y: float = boss.special[0].pos.y
	boss._update_special(0.3)
	check(boss.special[0].pos.y==y, "swords hang visibly before falling")
	boss._update_special(0.5)
	check(boss.special[0].pos.y>y,"sword falls after warning")
	boss._clear_hazards()
	boss._spawn_eclipse()
	player.global_position = Vector2(boss.special[0].pos.x-75.0,304)
	var before: float = player.global_position.x
	boss._update_special(0.8)
	check(player.global_position.x>before,"eclipse pulls player laterally")
	player.dash_invulnerable = true
	before = player.global_position.x
	boss._update_special(0.1)
	check(player.global_position.x==before,"upgraded dash escapes pull")
	player.dash_invulnerable = false
	boss._clear_hazards()
	boss.global_position.x = 350.0
	player.global_position.x = 200.0
	boss._begin_attack("SpectralDash")
	var goal: float = boss.dash_goal
	player.global_position.x = 480.0
	boss.state_time = 0.3
	boss._dash_tick(0.016)
	check(boss.global_position.x>=350.0 and not boss.dash_launched and boss.dash_goal==goal,"dash tell and locked destination")
	for i in range(480):
		if boss.state != "spectral_dash": break
		boss.state_time+=1.0/60.0
		boss._dash_tick(1.0/60.0)
	check(boss.dash_count==3 and boss.state=="rest","three dashes then recovery")
	check(boss.global_position.x>=boss._dash_left() and boss.global_position.x<=boss._dash_right(),"dash respects physical wall margins")
	boss.hp = 14.0
	boss._rest(1.0)
	player.attack_area.damage = 1000.0
	player.attack_area.activation_id += 1
	boss._on_damage_taken(player.attack_area)
	check(boss.hp==12.0 and not boss.is_dead,"lethal hit stops at 15 percent")
	var ritual_count := [0]
	boss.attack_started.connect(func(a): if a == &"LastVigil": ritual_count[0] += 1)
	boss._physics_process(1.0/60.0)
	check(boss.state=="ritual_entry" and boss.ultimate_started and boss._intangible(),"forced ritual and invulnerability")
	for i in range(2200):
		boss._physics_process(1.0/60.0)
		if boss.ultimate_finished: break
	check(boss.ultimate_finished and boss.state=="exhausted" and ritual_count[0]==1,"ritual completes exactly once")
	check(boss.special.is_empty() and boss.pillars.is_empty() and boss.projectiles.is_empty(),"ritual hazards clear")
	check(boss.ritual_overlay.color.a==0.0,"ritual lighting restored")
	for i in range(200): boss._physics_process(1.0/60.0)
	check(ritual_count[0]==1 and boss.state!="ritual","ritual cannot repeat")
	boss.reset_pattern()
	check(not boss.ultimate_started and boss.special.is_empty() and boss.announced_stage==1,"reset clears stage and ritual")
	print("RESULT LICH V8 passed=",passed," failures=",failures)
	level.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit(failures)
