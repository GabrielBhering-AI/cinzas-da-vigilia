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
	var level=load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.35).timeout
	var boss=level.get_node("LichKing")
	var player: Player=get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	boss.target=player
	boss.active=true
	player.set_physics_process(false)
	player.set_process(false)
	player.is_invulnerable=false
	player.hp=17.0
	player.heal_charges=2
	boss.hp=12.0
	boss.global_position=Vector2(420,304)
	player.global_position=Vector2(370,304)
	boss._start_ritual()
	check(boss.state=="ritual_entry" and boss.global_position.x==420 and boss._intangible(),"entry starts at original location, not teleport")
	var before:=player.global_position.x
	for i in range(32):
		boss.state_time+=1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	check(player.global_position.x==before and boss.global_position.x==420,"charge before repulsion")
	for i in range(53):
		boss.state_time+=1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	check(absf(player.global_position.x-26.0)<2.0,"player is pushed to left refuge by collision-aware motion")
	check(player.hp==17.0 and player.heal_charges==2,"repulsion does not consume life or healing")
	check(absf(boss.global_position.x-420.0)<2.0,"boss moves after repulsion")
	for i in range(35):
		boss.state_time+=1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	check(boss.global_position.x<420 and boss.global_position.x>320,"boss travels continuously toward center")
	for i in range(100):
		if boss.state=="ritual": break
		boss.state_time+=1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	check(boss.state=="ritual" and is_equal_approx(boss.global_position.x,320.0) and boss.special.is_empty(),"ritual begins at center after entry")
	for x in [24.0,616.0]:
		boss.projectiles.clear()
		player.global_position.x=x
		boss._spawn_ritual_bolt()
		var b: Dictionary=boss.projectiles[0]
		check(absf(b.pos.x-x)>500.0,"corner gets projectile from opposite wall")
		var origin: Vector2=b.pos
		boss._update_effects(0.4)
		check(b.pos==origin and b.age<0 and player.hp==17.0,"warning is stationary and harmless")
		player.global_position.x=origin.x+30.0*signf(b.vel.x)
		boss._update_effects(0.3)
		check(boss.projectiles.is_empty() and player.hp==17.0,"close player cancels launch")
	boss.reset_pattern()
	boss.active=true
	boss.hp=12.0
	boss.global_position=Vector2(140,304)
	player.global_position=Vector2(210,304)
	boss._start_ritual()
	for i in range(220):
		if boss.state=="ritual": break
		boss.state_time+=1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	check(absf(player.global_position.x-614.0)<2.0,"repulsion works toward right refuge")
	player.is_invulnerable=true
	var wave_count:=0
	var bolt_count:=0
	var sword_count:=0
	var max_active:=0
	var separate:=true
	var ground_overlap:=false
	for i in range(2400):
		boss.state_time+=1.0/60.0
		boss._update_effects(1.0/60.0)
		boss._update_special(1.0/60.0)
		var before_b: int=boss.projectiles.size()
		var before_s: int=boss.special.size()
		var before_w: int=boss.ritual_step
		boss._ritual_tick()
		if boss.ritual_step>before_w and boss.ritual_step<=boss.RITUAL_WAVES: wave_count+=1
		bolt_count+=maxi(0,boss.projectiles.size()-before_b)
		if boss.special.size()>before_s:
			for h in boss.special:
				if h.kind=="sword" and h.age==0.0: sword_count+=1
		var active_cols:=0
		for col in boss.pillars:
			if col.age>=col.warning and col.age<col.warning+col.active: active_cols+=1
		max_active=maxi(max_active,active_cols)
		if active_cols>0:
			for bolt in boss.projectiles:
				if bolt.age>=0 and bolt.pos.y+9.0>boss.ground_y-56.0: ground_overlap=true
			for h in boss.special:
				if h.kind=="sword" and h.age>=h.delay: separate=false
		if boss.ultimate_finished: break
	check(wave_count==10 and bolt_count==30 and sword_count==28,"ten waves, thirty bolts, twenty-eight swords")
	check(max_active==5 and separate and ground_overlap,"columns overlap ground bolts intentionally, never falling swords")
	check(boss.ultimate_finished and boss.state=="exhausted" and boss.special.is_empty(),"ritual completes, clears hazards and exhausts boss")
	check(boss.ECLIPSE_ATLAS.get_width()==192*24,"24-frame textured eclipse atlas loaded")
	check(boss._final_blast_rect(1).position.x==32.0 and boss._final_blast_rect(1).end.x==608.0,"narrow escape corners")
	print("RESULT LICH V13 passed=",passed," failures=",failed)
	get_tree().quit(failed)
