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
	var columns := 0
	var air := 0
	var ground := 0
	var bolts := 0
	var groups := 0
	for event in boss.RITUAL_EVENTS:
		match event[1]:
			"columns": columns+=1
			"air_bolt": air+=1
			"ground_bolt": ground+=1
			"bolt", "high_bolt": bolts+=1
			"swords": groups+=1
	check(columns==10 and air==2 and ground==8 and bolts==20 and groups==8,"10 column waves, 2 elevated and 8 low bolts, 20 pause bolts, 8 sword groups")
	for x in [12.0,26.0,80.0,320.0,560.0,614.0,628.0]:
		for mode in [0,1,2]:
			player.global_position=Vector2(x,304)
			boss.projectiles.clear()
			boss._spawn_ritual_bolt(mode==1,mode==2)
			var b: Dictionary=boss.projectiles[0]
			check(absf(b.pos.x-x)>=boss.RITUAL_BOLT_CLEARANCE and ((b.pos.x>320)==(x<320)),"safe origin mode="+str(mode)+" x="+str(x))
			player.global_position.x=b.pos.x+signf(b.vel.x)*80.0
			boss._update_effects(0.66)
			check(boss.projectiles.is_empty(),"shot cancels when approached")
	# Ground-height bolts must hurt a standing player, while elevated bolts
	# must threaten an airborne player without striking a grounded one.
	for side in [-1,1]:
		for air_only in [false,true]:
			for airborne in [false,true]:
				boss.projectiles.clear()
				player.global_position=Vector2(96.0 if side<0 else 544.0, 208.0 if airborne else 304.0)
				player.hp=20.0
				player.is_invulnerable=false
				player.dash_invulnerable=false
				player.slam_invulnerable=false
				boss._spawn_ritual_bolt(air_only,false)
				for tick in range(180): boss._update_effects(1.0/60.0)
				check((player.hp<20.0)==(air_only==airborne),"bolt height threatens intended player posture side="+str(side)+" air="+str(air_only)+" airborne="+str(airborne))
	# The lowered high volley is now dangerous at the apex of a normal jump.
	for side in [-1,1]:
		for jumping in [false,true]:
			boss.projectiles.clear()
			player.global_position=Vector2(96.0 if side<0 else 544.0,204.0 if jumping else 304.0)
			player.hp=20.0
			player.is_invulnerable=false
			player.dash_invulnerable=false
			player.slam_invulnerable=false
			boss._spawn_ritual_bolt(false,true)
			for tick in range(180): boss._update_effects(1.0/60.0)
			check((player.hp<20.0)==jumping,"high pause bolt threatens jump apex, not ground side="+str(side)+" jumping="+str(jumping))
	boss.projectiles.clear()
	for rain in range(2):
		var all_x: Array[float]=[]
		var total:=0
		for group in range(rain*4,rain*4+4):
			boss.special.clear()
			player.global_position=Vector2(280+group*13,304)
			boss._spawn_ritual_sword_group(group)
			var near:=false
			for h in boss.special:
				all_x.append(h.pos.x)
				near=near or absf(h.pos.x-player.global_position.x)<22.0
			check(near,"each group threatens current player position")
			var locked: Vector2=boss.special.back().pos
			player.global_position.x+=80.0
			boss._update_special(0.4)
			check(boss.special.back().pos==locked,"sword does not track after tell")
			total+=boss.special.size()
		check(total==14 and all_x.min()<=18.0 and all_x.max()>=622.0,"rain covers both edges with 14 swords")
	# Camping anywhere, including the corners, remains dangerous in each volley.
	for group in range(8):
		for spot in [12.0, 26.0, 41.0, 92.0, 320.0, 599.0, 614.0, 628.0]:
			boss.special.clear()
			player.global_position=Vector2(spot,304)
			player.hp=20.0
			player.is_invulnerable=false
			player.dash_invulnerable=false
			player.slam_invulnerable=false
			boss._spawn_ritual_sword_group(group)
			for tick in range(110): boss._update_special(1.0/60.0)
			check(player.hp<20.0,"stationary player threatened group="+str(group)+" x="+str(spot))
	boss.special.clear()
	for side in [-1,1]:
		player.global_position=Vector2(320,304)
		player.move_and_collide(Vector2(side*800,0))
		var x:=player.global_position.x
		check(not boss._final_blast_rect(1.0).intersects(boss._player_rect()),"actual wall collision leaves player safe x="+str(x))
		player.global_position.x+=-side*30.0
		check(boss._final_blast_rect(1.0).intersects(boss._player_rect()),"30 units away from wall is dangerous")
	check(boss._final_blast_rect(1.0).size.x==576.0,"blast covers 576 of 640 units")
	# Verify each runtime profile, not only the legacy straight helper.
	for side in [-1,1]:
		for profile in ["swoop","rise","surge","feint","intercept","arc"]:
			player.global_position=Vector2(26.0 if side<0 else 614.0,304)
			boss.projectiles.clear()
			boss._spawn_ritual_bolt(false,false,profile)
			var b: Dictionary=boss.projectiles[0]
			check(b.ritual_path==profile and absf(b.pos.x-player.global_position.x)>=150.0,"profile safe origin "+profile)
			var p0: Vector2=boss._ritual_bolt_position(b,0.0)
			var p1: Vector2=boss._ritual_bolt_position(b,0.4)
			var p2: Vector2=boss._ritual_bolt_position(b,0.8)
			check(signf(p1.x-p0.x)==side and signf(p2.x-p1.x)==side,"profile crosses inward "+profile)
			if profile=="surge":
				check(absf(p2.x-p1.x)>absf(p1.x-p0.x)+20.0,"surge accelerates")
			else:
				check(absf(p2.y-p0.y)>2.0,"profile changes height "+profile)
			var locked: Vector2=boss._ritual_bolt_position(b,1.2)
			player.global_position=Vector2(320,205)
			check(boss._ritual_bolt_position(b,1.2)==locked,"path remains locked after player moves "+profile)
			player.global_position.x=b.pos.x+signf(b.vel.x)*80.0
			boss._update_effects(0.66)
			check(boss.projectiles.is_empty(),"curved shot cancels near player "+profile)
	boss.projectiles.clear()
	# Exercise full damage routines with controlled motion and ballistic jumps.
	for side in [-1,1]:
		boss._clear_hazards()
		boss.state="ritual"
		boss.state_time=0.0
		boss.ritual_event=0
		boss.ritual_step=0
		boss.ultimate_finished=false
		boss.ultimate_started=true
		boss.global_position=Vector2(320,304)
		player.hp=20.0
		player.is_invulnerable=false
		player.dash_invulnerable=false
		player.slam_invulnerable=false
		var x: float=26.0 if side<0 else 614.0
		var y:=304.0
		var vy:=0.0
		var dt:=1.0/60.0
		var jumps:=0
		var sword_goal:=x
		var last_group:=-1
		for frame in range(2400):
			var t:=float(frame+1)*dt
			var goal: float=26.0 if side<0 else 614.0
			for block in [1.0,12.2]:
				if t>=block and t<block+5.29:
					var wave:=clampi(floori((t-block)/1.06),0,4)
					var parity := (wave + (5 if block>2.0 else 0))%2
					goal=(96.0 if parity==0 else 32.0) if side<0 else (608.0 if parity==0 else 544.0)
			if t>=24.5 and t<32.6:
				var group:=clampi(floori((t-24.5)/0.9+0.0001),0,7)
				if group!=last_group and boss.special.any(func(h): return h.get("ritual_group",-1)==group) and not boss.special.any(func(h): return h.kind=="sword" and h.get("ritual_group",-1)<group):
					last_group=group
					# Choose the closest reachable gap using visible locked sword positions.
					var best:=9999.0
					for candidate in range(12,629,2):
						var safe:=true
						for h in boss.special:
							if h.kind=="sword" and absf(h.pos.x-candidate)<23.0: safe=false
						if safe and absf(x-candidate)<best:
							best=absf(x-candidate)
							sword_goal=candidate
				goal=sword_goal
			if t>=32.6: goal=12.0 if side<0 else 628.0
			x=move_toward(x,goal,player.move_speed*dt)
			# Offline planned normal jumps; replay against real damage routines.
			if y>=303.99 and frame in ([164, 217, 295, 423, 528, 581, 646, 753, 825, 900, 953, 1090, 1203, 1261, 1315, 1368, 1454] if side<0 else [155, 226, 284, 423, 528, 581, 646, 746, 834, 892, 962, 1090, 1203, 1261, 1315, 1368, 1454]):
				vy=-450.0
				jumps+=1
			if y<304.0 or vy<0.0:
				vy+=980.0*(1.165 if vy>0.0 else 1.0)*dt
				y=minf(304.0,y+vy*dt)
				if y>=304.0: vy=0.0
			player.global_position=Vector2(x,y)
			boss.state_time=t
			boss._update_effects(dt)
			boss._update_special(dt)
			boss._ritual_tick()
			if player.hp<20.0:
				print("route hit side=",side," t=",t," x=",x," y=",y," hp=",player.hp)
				break
			if boss.ultimate_finished: break
		check(player.hp==20.0 and boss.ultimate_finished and jumps>0,"controlled no-damage route side="+str(side)+" jumps="+str(jumps))
	print("RESULT V20 passed=",passed," failures=",failed)
	get_tree().quit(failed)
