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
	boss.target=player
	boss.active=true
	player.is_invulnerable=true
	boss.hp=26.0
	boss._enter_stage(3)
	boss.global_position.x=400.0
	player.global_position.x=500.0
	boss._begin_attack("SpectralDash")
	check(is_equal_approx(boss.dash_goal,48.0),"first dash crosses to opposite half even with player behind")
	var arrivals: Array[float]=[]
	var flight_was_complete:=false
	var within_bounds:=true
	for i in range(540):
		if boss.state!="spectral_dash": break
		boss.state_time+=1.0/60.0
		boss._dash_tick(1.0/60.0)
		var complete: bool=boss.dash_launched and boss.dash_flight>=boss.dash_duration
		if complete and not flight_was_complete: arrivals.append(boss.global_position.x)
		flight_was_complete=complete
		within_bounds=within_bounds and boss.global_position.x>=48.0 and boss.global_position.x<=592.0
	check(arrivals==[48.0,592.0,48.0],"three dashes arrive at alternating ends")
	check(within_bounds,"movement inside physical margins")
	check(boss.state=="rest","recovery after triple dash")
	var old_x: float=boss.global_position.x
	boss._glide_to(140.0,145.0,1.0/60.0)
	check(boss.global_position.x-old_x<3.0,"smooth return from wall margin")
	boss.hp=12.0
	boss._start_ritual()
	for i in range(220):
		if boss.state != "ritual_entry": break
		boss.state_time += 1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	var old_step:=0
	var bolts:=0
	var waves:=0
	var same_side:=true
	var alternating:=true
	var prev_dir:=0.0
	for i in range(1800):
		boss.state_time+=1.0/60.0
		boss._update_effects(1.0/60.0)
		boss._update_special(1.0/60.0)
		var before: int=boss.projectiles.size()
		boss._ritual_tick()
		if boss.ritual_step!=old_step and boss.ritual_step<=boss.RITUAL_WAVES:
			waves+=1
		var count: int=boss.projectiles.size()-before
		if count>0:
			bolts+=count
			for j in range(before,boss.projectiles.size()):
				same_side=same_side and absf(boss.projectiles[j].pos.x-player.global_position.x)>=boss.RITUAL_BOLT_CLEARANCE
				alternating=alternating and boss.projectiles[j].age<0.0
		old_step=boss.ritual_step
		if boss.ultimate_finished: break
	check(waves==8 and bolts==6,"8 waves and 6 horizontal bolts")
	check(same_side and alternating,"distant origin and warning before each shot")
	check(boss.ultimate_finished and boss.special.is_empty(),"ritual completes with clean hazards")
	check(boss.PILLAR_ATLAS.get_width()==56*12,"12-frame pillar texture imported")
	print("RESULT LICH V11 passed=",passed," failures=",failed)
	get_tree().quit(failed)
