extends Node
var passed := 0
var failed := 0
func check(value: bool, msg: String) -> void:
	if value:
		passed += 1
		print("PASS ",msg)
	else:
		failed += 1
		push_error("FAIL "+msg)
func frames(n: int) -> void:
	for i in range(n): await get_tree().physics_frame
func capture(name_value: String) -> void:
	if DisplayServer.get_name()=="headless" or not "capture" in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/v42_"+name_value+".png")
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var level = load("res://final_boss_test.tscn").instantiate()
	add_child(level)
	await frames(45)
	var p: Player = get_tree().get_first_node_in_group("Player")
	var c = level.get_node("Crawller")
	p.global_position=Vector2(90,304)
	c.set_physics_process(false)
	c.reset_pattern()
	c.active=true
	c.target=p
	c.hp=32.0
	c.health_bar.value=c.hp
	c._physics_process(1.0/60.0)
	check(c.state==c.State.PHASE_CHANGE,"Crawller threshold triggers actual transition")
	check(c.phase_fx.items.size()>10,"approved Ruptura layers loaded")
	check(p.is_boss_transition_locked(),"Crawller locks player during transformation")
	var lock_x:=p.global_position.x
	Input.action_press("right")
	await frames(12)
	Input.action_release("right")
	check(absf(p.global_position.x-lock_x)<0.1,"movement blocked during transformation")
	var previous: Vector2=c.global_position
	var maximum_step:=0.0
	var saw_air:=false
	var landed:=false
	for i in range(360):
		c._physics_process(1.0/60.0)
		maximum_step=maxf(maximum_step,previous.distance_to(c.global_position))
		previous=c.global_position
		if c.global_position.y<c.ground_y-50: saw_air=true
		if saw_air and absf(c.global_position.y-c.ground_y)<.01: landed=true
		if i == 165: await capture("craw_ruptura")
		if c.state!=c.State.PHASE_CHANGE: break
	check(saw_air and landed and maximum_step<3.0,"continuous takeoff and landing, max step="+str(maximum_step))
	check(not p.is_boss_transition_locked(),"Crawller unlocks player after transformation")
	await capture("craw_phase2")
	check(c.phase_changed_visual and c.state==c.State.REST and c.sprite.animation==&"idle","Crawller finishes transformed in grounded idle")
	check(c.phase_fx.finish_material.get_shader_parameter("strength")>=.99,"dark wings and marks persist")
	c._physics_process(1.0/60.0)
	check(c.state!=c.State.PHASE_CHANGE,"Crawller transformation is one-time")
	var opener: Array[StringName] = []
	c.attack_started.connect(func(a): opener.append(a))
	for i in range(360):
		c._physics_process(1.0/60.0)
		if not opener.is_empty(): break
	check(opener.size()==1 and opener[0]==&"impact" and c.impact_height_locked>=c.ground_y-c.arena_ceiling_y,"phase 2 starts with full height impact wave")
	check(not c.phase_opening_impact,"forced opener consumed once")
	p.hp=7
	p.heal_charges=2
	p.essence_hits=3
	c._die()
	# Real death animation and controller, no fake completion event.
	for i in range(240):
		await get_tree().physics_frame
		if level.calm_pending: break
	check(level.calm_pending and not level.has_node("LichKing"),"real death ends into calm, no Lich")
	check(p.hp==7 and p.heal_charges==2,"no refill on death")
	var old_x:=p.global_position.x
	Input.action_press("move_right") if InputMap.has_action("move_right") else Input.action_press("right") if InputMap.has_action("right") else Input.action_press("ui_right")
	await frames(24)
	for key in ["move_right","right","ui_right"]:
		if InputMap.has_action(key): Input.action_release(key)
	check(not level.has_node("LichKing") and p.hp==7 and p.heal_charges==2,"calm does not heal or spawn early")
	check(absf(p.global_position.x-old_x)>10.0,"real player can move during calm")
	print("CALM movement x ",old_x," -> ",p.global_position.x)
	var observed_shake:=false
	var observed_lock:=false
	var observed_shake_movement:=false
	var observed_soft_shake:=false
	var legacy_circle_visible:=false
	var previous_offset:=Vector2.ZERO
	for i in range(700):
		await get_tree().physics_frame
		if level.shake_left>0 and level.shake_strength>=10.0:
			observed_shake=true
			if is_instance_valid(level.shake_camera):
				var offset: Vector2=level.shake_camera.offset
				if offset.distance_to(previous_offset)>0.5: observed_shake_movement=true
				previous_offset=offset
			if p.is_boss_transition_locked(): observed_lock=true
		if level.throne_active and level.throne_clock>=6.3 and level.shake_left>0.0 and level.shake_strength<=2.2: observed_soft_shake=true
		if level.arena.violet_rune.visible or level.arena.blood_rune.visible: legacy_circle_visible=true
		if level.has_node("LichKing"): break
	check(observed_shake and observed_shake_movement,"awakening camera offset actually oscillates")
	check(observed_lock,"awakening locks player after false calm")
	check(observed_soft_shake and level.shake_strength>0.0 and level.shake_strength<=2.2,"weaker shake continues at Lich materialization")
	check(not legacy_circle_visible,"old ritual circles stay hidden during awakening")
	check(level.has_node("LichKing"),"Lich appears after calm and arena transition")
	if not level.has_node("LichKing"):
		get_tree().quit(1); return
	var l=level.get_node("LichKing")
	l.set_physics_process(false)
	p.set_physics_process(false)
	p.set_process(false)
	await capture("lich_entrance")
	var entrance_shake_movement:=false
	var last_offset: Vector2=level.shake_camera.offset if is_instance_valid(level.shake_camera) else Vector2.ZERO
	for i in range(30):
		await get_tree().physics_frame
		if is_instance_valid(level.shake_camera) and level.shake_camera.offset.distance_to(last_offset)>0.1:
			entrance_shake_movement=true
			last_offset=level.shake_camera.offset
	check(entrance_shake_movement and level.shake_left>0.0,"camera continues oscillating during materialization")
	# Advance the controller clock independently of the manually stepped boss.
	for i in range(180):
		if not level.throne_active: break
		await get_tree().physics_frame
	check(not level.throne_active and level.throne_fx.items.is_empty(),"entrance effects clean up before further transitions")
	check(level.shake_left==0.0 and not is_instance_valid(level.shake_camera),"entrance shake ends and camera is restored")
	check(p.hp==p.max_hp and p.heal_charges==p.max_heal_charges and p.essence_hits==0,"HP and all flasks restored exactly at spawn")
	check(l.stage_ticks.is_empty(),"continuous HUD with hidden stage thresholds")
	check(l.visual_phase==1 and l.soul_fx.items.is_empty(),"Lich enters with original appearance")
	l.target=p
	l.active=true
	l.hp=60
	l.health_bar.value=l.hp
	l._rest(.1)
	p.global_position=Vector2(35,304)
	l._physics_process(1.0/60.0)
	check(l.state=="phase_change" and l.announced_stage==2 and l.anim=="Summon","threshold 60 starts phase 2 transition")
	check(p.is_boss_transition_locked(),"Lich phase 2 locks controls")
	for i in range(300):
		l._physics_process(1.0/60.0)
		if l.state!="phase_change": break
	check(not p.is_boss_transition_locked(),"Lich phase 2 releases controls")
	await capture("lich_phase2")
	check(l.visual_phase==2 and l.soul_fx.items.is_empty(),"phase 2 carmine and no souls")
	check(l.phase_fx.finish_material.get_shader_parameter("design")==4,"approved phase 2 shader")
	l.hp=40
	l.health_bar.value=l.hp
	l._physics_process(1.0/60.0)
	check(l.state=="phase_change" and l.announced_stage==3 and l.anim=="Cast","threshold 40 starts phase 3")
	for i in range(300):
		l._physics_process(1.0/60.0)
		if l.state!="phase_change": break
	l._physics_process(0.1)
	await capture("lich_phase3")
	check(l.visual_phase==3 and l.soul_fx.items.size()==2,"phase 3 persistent front/back souls, no crown")
	check(l.phase_fx.finish_material.get_shader_parameter("design")==6,"approved phase 3 shader")
	l.hp=20
	l.health_bar.value=l.hp
	l._physics_process(1.0/60.0)
	check(l.state=="ritual_entry" and l.ultimate_started,"mandatory ultimate at 20HP")
	p.global_position=l.global_position
	p.is_invulnerable=false
	p.dash_invulnerable=false
	p.hp=20
	check(not l._apply_contact_damage(),"initial repulsion remains damage-free")
	# Advance the actual state logic through the entry (not simulated timeline replacement).
	var early_eclipse:=false
	for i in range(240):
		if l.phase_fx.items.any(func(item):return item.spec.n=="crimson_eclipse"): early_eclipse=true
		l._physics_process(1.0/60.0)
		if l.state=="ritual_eclipse": break
	check(not early_eclipse and absf(l.global_position.x-(l.combat_wall_left+l.combat_wall_right)*0.5)<0.01,"eclipse only loaded after arrival at center")
	check(not p.is_boss_transition_locked(),"controls restored before damaging eclipse")
	check(l.state=="ritual_eclipse","actual entry reaches Eclipse of Souls before waves")
	p.global_position=l.global_position
	p.is_invulnerable=false
	p.dash_invulnerable=false
	p.hp=20
	check(l._apply_contact_damage() and p.hp<20 and l._intangible(),"contact damages player while boss is shielded")
	p.global_position=Vector2(180,304)
	p.hp=20
	p.is_invulnerable=false
	p.damage_cooldown.stop()
	var small_seen:=false
	var large_seen:=false
	var overlap:=false
	var early_damage:=false
	for i in range(ceili(l.ECLIPSE_DURATION*60.0)+5):
		l._physics_process(1.0/60.0)
		var small: bool = l.phase_fx.items.any(func(item):return item.spec.n=="crimson_eclipse" and float(item.spec.s[0])==2.0 and item.sprite.visible)
		var large: bool = l.phase_fx.items.any(func(item):return item.spec.n=="crimson_eclipse" and float(item.spec.s[0])==2.8 and item.sprite.visible)
		if small and not large: small_seen=true
		if large and small_seen: large_seen=true
		if small and large: overlap=true
		if l.state=="ritual_eclipse" and l.state_time < l.ECLIPSE_BLAST_TIME and l.eclipse_hit: early_damage=true
		if i == 85: await capture("small_eclipse")
		if i == 280: await capture("large_eclipse")
		if l.state=="ritual": break
	print("ECLIPSE TRACE small=",small_seen," large=",large_seen," overlap=",overlap," early_damage=",early_damage)
	check(small_seen and large_seen and not overlap and not early_damage,"opening eclipses separate in order, damage only at release")
	check(l.eclipse_hit and p.hp==15 and l.state=="ritual" and l.ritual_event==0,"initial eclipse deals 5 before first wave")
	p.dash_invulnerable=true
	p.global_position=Vector2(22,304)
	var early_blast:=false
	var premature_fx:=false
	var final_eclipse_seen:=false
	for i in range(2500):
		l._physics_process(1.0/60.0)
		if l.ritual_event<l.RITUAL_EVENTS.size() and l.special.any(func(h):return h.kind=="final_blast"): early_blast=true
		if l.ritual_step<=l.RITUAL_WAVES and l.phase_fx.items.any(func(item):return item.spec.n=="crimson_eclipse" and item.sprite.visible): premature_fx=true
		if l.ritual_event==48 and l.phase_fx.items.any(func(item):return item.spec.n=="crimson_eclipse" and item.sprite.visible): final_eclipse_seen=true
		if i == 2110: await capture("final_eclipse")
		if i == 2160: await capture("final_blast")
		if l.ultimate_finished: break
	check(not early_blast and l.ritual_event==48 and l.ritual_step==11,"all 48 scheduled events and 10 column waves before final blast")
	check(l.ultimate_finished and l.state=="exhausted" and not l._intangible(),"ultimate ends in vulnerable exhaustion")
	check(not premature_fx and final_eclipse_seen,"final eclipse appears only after all waves")
	var exhausted_frames: Array[int] = []
	var max_lean := 0.0
	for i in range(120):
		l._physics_process(1.0/60.0)
		if not l.frame_index in exhausted_frames: exhausted_frames.append(l.frame_index)
		max_lean=maxf(max_lean,absf(l.pose_lean))
		if i==65: await capture("exhaustion")
	check(l.state=="exhausted" and l.anim=="Hurt" and exhausted_frames.size()>=2 and max_lean>0.08,"exhaustion has dedicated slumped breathing pose")
	for i in range(70):
		l._physics_process(1.0/60.0)
		if l.state!="exhausted": break
	check(l.state=="rest","exhaustion ends after original three seconds")
	check(l.phase_fx.finish_material.get_shader_parameter("design")==9,"final form persists")
	check(l.soul_fx.items.size()==2,"post-ultimate souls persist")
	p.dash_invulnerable=false
	p.is_invulnerable=false
	p.hp=20
	p.global_position=Vector2(22,304)
	check(not l._damage_rect(l._final_blast_rect(1.0),5),"corner stays safe")
	p.global_position=Vector2(180,304)
	check(l._damage_rect(l._final_blast_rect(1.0),5) and p.hp==15,"blast uses existing 5 damage rule")
	l._die()
	check(l.soul_fx.items.is_empty() and l.phase_fx.items.is_empty(),"persistent effects cleared on death")
	print("RESULT V43 passed=",passed," failures=",failed)
	get_tree().quit(failed)
