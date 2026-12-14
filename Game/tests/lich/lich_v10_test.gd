extends Node
var passed := 0
var failed := 0
func check(ok: bool, msg: String) -> void:
	if ok:
		passed+=1
		print("PASS ",msg)
	else:
		failed+=1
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
	boss.active=true
	boss.target=player
	player.is_invulnerable=true
	boss.hp=26.0
	boss._enter_stage(3)
	boss._spawn_swords()
	var y: float=boss.special[0].pos.y
	boss._update_special(0.5)
	check(boss.special[0].pos.y==y,"swords suspend before dropping")
	boss._update_special(0.2)
	var speed1: float=boss.special[0].pos.y-y
	y=boss.special[0].pos.y
	boss._update_special(0.2)
	check(boss.special[0].pos.y-y>speed1,"fall accelerates")
	var saw_impact:=false
	for i in range(120):
		boss._update_special(1.0/60.0)
		for h in boss.special:
			if h.kind=="sword_impact": saw_impact=true
	check(saw_impact,"landing creates sword impact animation")
	boss._clear_hazards()
	boss.hp=12.0
	boss._start_ritual()
	for i in range(220):
		if boss.state != "ritual_entry": break
		boss.state_time += 1.0/60.0
		boss._ritual_entry_tick(1.0/60.0)
	var old_step:=0
	var seen: Dictionary={}
	var waves:=0
	var bolts:=0
	var all_heights:=true
	var no_overlap:=true
	for i in range(1800):
		boss.state_time+=1.0/60.0
		boss._update_effects(1.0/60.0)
		boss._update_special(1.0/60.0)
		var before: int=boss.projectiles.size()
		boss._ritual_tick()
		if boss.ritual_step!=old_step and boss.ritual_step<=boss.RITUAL_WAVES:
			waves+=1
			pass
			for col in boss.pillars:
				if col.age==0.0:
					seen[int(col.pos.x)]=true
					all_heights=all_heights and is_equal_approx(col.height,boss.ground_y-boss.arena_ceiling_y)
		bolts+=maxi(0,boss.projectiles.size()-before)
		old_step=boss.ritual_step
		var dangerous:=0
		for col in boss.pillars:
			if col.age>=col.warning and col.age<col.warning+col.active: dangerous+=1
		no_overlap=no_overlap and dangerous<=5
		if boss.ultimate_finished: break
	check(waves==8 and seen.size()==10,"eight waves cover all ten lanes")
	check(bolts==4,"four projectiles telegraphed")
	check(all_heights,"all ritual pillars reach ceiling")
	check(no_overlap,"alternating active waves never seal every lane simultaneously")
	check(boss.ultimate_finished and boss.special.is_empty() and boss.pillars.is_empty() and boss.projectiles.is_empty(),"ritual cleans up")
	var rect: Rect2=boss._final_blast_rect(1.0)
	check(is_equal_approx(rect.position.x,60.0) and is_equal_approx(rect.end.x,580.0),"60 unit corner refuges")
	check(rect.position.y==boss.arena_ceiling_y and rect.end.y==boss.ground_y,"blast covers full height")
	player.global_position=Vector2(22,304)
	check(not rect.intersects(boss._player_rect()),"left corner safe")
	player.global_position=Vector2(618,304)
	check(not rect.intersects(boss._player_rect()),"right corner safe")
	player.global_position=Vector2(320,65)
	check(rect.intersects(boss._player_rect()),"jumping cannot avoid blast")
	check(boss.STAFF_ATLAS.get_width()==192*12 and boss.RUIN_ATLAS.get_width()==96*10 and boss.SWORD_ATLAS.get_width()==36*8,"animated effects loaded")
	print("RESULT LICH V10 passed=",passed," failures=",failed)
	get_tree().quit(failed)
