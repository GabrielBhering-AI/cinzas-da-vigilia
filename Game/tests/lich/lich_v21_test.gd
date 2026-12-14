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
	await get_tree().create_timer(0.5).timeout
	var boss=level.get_node("LichKing")
	var player: Player=get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	boss.active=true
	boss.target=player
	# Isolated combat tests pause the intro before its normal unlock.
	boss._lock_player(false)
	player.global_position=Vector2(100,304)
	boss.global_position=Vector2(420,304)
	for pair in [[80.0,1],[60.01,1],[60.0,2],[40.01,2],[40.0,3],[20.0,3],[1.0,3]]:
		boss.hp=pair[0]
		check(boss.combat_stage==pair[1],"stage boundary HP="+str(pair[0]))
	check(boss.stage_ticks.is_empty() and boss.ultimate_threshold==0.25,"HUD hides milestones; thresholds preserved")
	boss.hp=80.0
	boss.facing=-1.0
	boss.aim=Vector2(100,275)
	boss._fire_bolts()
	check(boss.projectiles.size()==1 and not boss.projectiles[0].has("ritual_path"),"stage I retains original straight bolt")
	boss._clear_hazards()
	var seen: Dictionary={}
	boss.hp=60.0
	boss._enter_stage(2)
	boss._lock_player(false) # isolated attack checks, not the transition itself
	for side in [-1,1]:
		for n in range(3):
			player.global_position=Vector2(20.0 if side<0 else 620.0,304)
			boss._clear_hazards()
			boss._fire_bolts()
			check(boss.projectiles.size()==2,"stage II staggered pair")
			var p: Dictionary=boss.projectiles[0]
			var q: Dictionary=boss.projectiles[1]
			seen[p.ritual_path]=true
			seen[q.ritual_path]=true
			check(absf(p.pos.x-player.global_position.x)>500.0 and absf(q.age-p.age-(-1.0))<0.001,"stage II far origin and stagger")
			var initial: Vector2=p.pos
			var path: Vector2=boss._ritual_bolt_position(p,0.8)
			boss._update_effects(0.4)
			check(p.pos==initial and p.age<0.0,"stage II harmless stationary tell")
			player.global_position.x=p.origin_x+p.side*60.0
			check(boss._ritual_bolt_position(p,0.8)==path,"stage II locked path")
			boss._update_effects(0.3)
			boss._update_effects(1.0)
			check(boss.projectiles.is_empty(),"stage II cancels both close shots")
	check(seen.size()==3 and seen.has("swoop") and seen.has("rise") and seen.has("surge"),"all three intermediate profiles used")
	boss.hp=40.0
	boss._enter_stage(3)
	boss._lock_player(false) # isolated attack checks, not the transition itself
	seen.clear()
	for side in [-1,1]:
		for n in range(3):
			player.global_position=Vector2(20.0 if side<0 else 620.0,304)
			boss._clear_hazards()
			boss._spawn_ruin()
			check(boss.special.size()==2 and boss.projectiles.is_empty(),"stage III keeps two ruin blades")
			var p: Dictionary=boss.special[0]
			var q: Dictionary=boss.special[1]
			seen[p.ritual_path]=true
			seen[q.ritual_path]=true
			check(p.kind=="ruin" and absf(p.pos.x-player.global_position.x)>500.0 and absf(q.delay-p.delay-1.0)<0.001,"stage III far origin and stagger")
			var initial: Vector2=p.pos
			var path: Vector2=boss._ritual_bolt_position(p,0.8)
			boss._update_special(0.4)
			check(p.pos==initial,"stage III harmless stationary tell")
			player.global_position.x=p.origin_x+p.side*60.0
			check(boss._ritual_bolt_position(p,0.8)==path,"stage III locked path")
			boss._update_special(0.3)
			boss._update_special(1.0)
			check(boss.special.is_empty(),"stage III cancels both close blades")
	check(seen.size()==3 and seen.has("feint") and seen.has("intercept") and seen.has("arc"),"all three advanced profiles used")
	# Confirm the ordinary attack paths actually use the damage system, not just visuals.
	for stage in [2,3]:
		for side in [-1,1]:
			boss._clear_hazards()
			boss.hp=60.0 if stage==2 else 40.0
			boss.phase_bolt_cycle=2 # surge first, straight at standing height
			boss.phase_ruin_cycle=0 # feint first, ends at standing height
			player.global_position=Vector2(26.0 if side<0 else 614.0,304)
			player.hp=20.0
			player.is_invulnerable=false
			player.dash_invulnerable=false
			player.slam_invulnerable=false
			player.damage_cooldown.stop()
			if stage==2: boss._fire_bolts()
			else: boss._spawn_ruin()
			for tick in range(230):
				if stage==2: boss._update_effects(1.0/60.0)
				else: boss._update_special(1.0/60.0)
				if player.hp<20.0: break
			check(player.hp==(17.0 if stage==2 else 16.0),"ordinary attack deals original damage stage="+str(stage)+" side="+str(side))
			boss._clear_hazards()
			check(not boss._phase_projectile_pending(),"no pending hazards after clear")
	# Exact threshold and lethal hit cannot skip the ritual.
	boss._clear_hazards()
	boss.hp=20.1
	boss._rest(0.2)
	player.global_position=Vector2(100,304)
	player.attack_area.damage=1000.0
	player.attack_area.activation_id+=1
	boss._on_damage_taken(player.attack_area)
	check(boss.hp==20.0 and not boss.is_dead,"lethal hit stops at 25 percent")
	boss._physics_process(1.0/60.0)
	check(boss.state=="ritual_entry" and boss.ultimate_started and boss._intangible(),"25 percent triggers mandatory ritual")
	boss.reset_pattern()
	check(not boss.ultimate_started and boss.phase_bolt_cycle==0 and boss.phase_ruin_cycle==0,"reset restores projectile cycles and ritual")
	print("RESULT V21 passed=",passed," failures=",failed)
	get_tree().quit(failed)
