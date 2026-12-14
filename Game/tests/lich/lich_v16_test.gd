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
	var columns := 0
	var air := 0
	var bolts := 0
	var rains := 0
	for event in boss.RITUAL_EVENTS:
		match event[1]:
			"columns": columns+=1
			"air_bolt": air+=1
			"bolt": bolts+=1
			"swords": rains+=1
	check(columns==8 and air==4 and bolts==10 and rains==2,"8 column waves, 4 elevated bolts, 10 pause bolts, 2 rains")
	for x in [12.0,26.0,80.0,320.0,560.0,614.0,628.0]:
		player.global_position=Vector2(x,304)
		boss.projectiles.clear()
		boss._spawn_ritual_bolt(true)
		var b: Dictionary=boss.projectiles[0]
		check(absf(b.pos.x-x)>=boss.RITUAL_BOLT_CLEARANCE and b.pos.y+9.0<player.global_position.y-56.0,"elevated bolt safe origin and ground clearance x="+str(x))
		player.global_position.x=b.pos.x+signf(b.vel.x)*80.0
		boss._update_effects(0.66)
		check(boss.projectiles.is_empty(),"elevated shot cancels if approached x="+str(x))
	for idx in [boss.RITUAL_EVENTS.size()-2,boss.RITUAL_EVENTS.size()-1]:
		boss.special.clear()
		boss.ritual_event=idx
		boss.ritual_step=0
		boss.state_time=boss.RITUAL_EVENTS[idx][0]
		boss._ritual_tick()
		var xs: Array[float]=[]
		for h in boss.special: xs.append(h.pos.x)
		check(xs.size()==14 and xs.min()==18.0 and xs.max()==622.0,"rain reaches both edges index="+str(idx))
		check(xs[0]==(18.0 if idx==boss.RITUAL_EVENTS.size()-2 else 622.0),"alternating initial sword side")
		for j in range(180): boss._update_special(1.0/60.0)
		var pending := 0
		for h in boss.special:
			if h.kind=="sword": pending+=1
		check(pending==0,"all 14 blades land in three seconds")
	# Exercise the full actual damage code with a controlled route and ordinary
	# movement speed, ballistic jump (no invulnerability or damage bypass).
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
		var overlaps:=0
		var jumps:=0
		for frame in range(1830):
			var t:=float(frame+1)*dt
			var goal: float=26.0 if side<0 else 614.0
			# Step into the adjacent lane at each rune warning. Stay grounded
			# during the columns; use the gaps between falling blades later.
			for block in [1.0,10.0]:
				if t>=block and t<block+4.46:
					var wave:=clampi(floori((t-block)/1.12),0,3)
					goal=(96.0 if wave%2==0 else 32.0) if side<0 else (608.0 if wave%2==0 else 544.0)
			if t>=19.0 and t<25.6: goal=41.0 if side<0 else 599.0
			x=move_toward(x,goal,player.move_speed*dt)
			if y>=303.99 and ((t>5.5 and t<10.2) or (t>14.5 and t<19.0)):
				for b in boss.projectiles:
					var dist: float=(x-b.pos.x)*signf(b.vel.x)
					if b.age>=0.0 and b.pos.y>240.0 and dist>0.0 and dist<=120.0:
						vy=-450.0
						jumps+=1
						break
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
				overlaps+=1
				break
			if boss.ultimate_finished: break
		check(overlaps==0 and boss.ultimate_finished and jumps>0,"controlled no-damage route side="+str(side)+" jumps="+str(jumps))
	print("RESULT V16 passed=",passed," failures=",failed)
	get_tree().quit(failed)
