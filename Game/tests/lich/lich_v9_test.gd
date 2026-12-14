extends Node
var passed := 0
var failed := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		passed += 1
		print("PASS ",msg)
	else:
		failed += 1
		push_error("FAIL "+msg)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.35).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	boss.target = player
	boss.active = true
	player.is_invulnerable = true
	boss.hp = 25.0
	boss._enter_stage(3)
	boss.global_position.x = 420
	player.global_position.x = 180
	boss._begin_attack("SpectralDash")
	var goal: float = boss.dash_goal
	for i in range(48):
		boss.state_time += 1.0/60
		boss._dash_tick(1.0/60)
		boss._update_pose(1.0/60)
	check(not boss.dash_launched and boss.global_position.x>420,"first dash holds visible backward anticipation for 0.8 s")
	check(absf(boss.pose_lean)>0.10,"preparation has clear body tilt")
	player.global_position.x=500
	check(boss.dash_goal==goal,"destination remains locked")
	for i in range(8):
		boss.state_time += 1.0/60
		boss._dash_tick(1.0/60)
	var initial_speed: float=absf(boss.glide_speed)
	check(boss.dash_launched,"dash launches after tell")
	for i in range(12):
		boss.state_time += 1.0/60
		boss._dash_tick(1.0/60)
	check(absf(boss.glide_speed)>initial_speed,"dash accelerates")
	for i in range(480):
		if boss.state != "spectral_dash": break
		boss.state_time += 1.0/60
		boss._dash_tick(1.0/60)
	check(boss.dash_count==3 and boss.state=="rest","three attacks each with a warning and recovery")
	boss.hp=12.0
	boss._start_ritual()
	for i in range(220):
		if boss.state != "ritual_entry": break
		boss.state_time += 1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	var wave_count:=0
	var old_step:=0
	var safe:=true
	for i in range(1800):
		boss.state_time+=1.0/60
		boss._update_effects(1.0/60)
		boss._update_special(1.0/60)
		boss._ritual_tick()
		if boss.ritual_step!=old_step and boss.ritual_step<=boss.RITUAL_WAVES:
			wave_count+=1
			check(boss.pillars.size()>=5,"wave %s launches five columns"%wave_count)
			for col in boss.pillars:
				safe=safe and col.height>=boss.ground_y-boss.arena_ceiling_y
		old_step=boss.ritual_step
		if boss.ultimate_finished: break
	check(wave_count==8 and safe,"eight full-height column waves")
	check(boss.state=="exhausted" and boss.special.is_empty() and boss.pillars.is_empty(),"ritual ends with clean exhaustion")
	check(boss.ritual_overlay.color.a==0.0,"lighting restored")
	print("RESULT LICH V9 passed=",passed," failures=",failed)
	get_tree().quit(failed)
