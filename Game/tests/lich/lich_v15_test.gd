extends Node
var failed := 0
var passed := 0
func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ",label)
	else:
		failed += 1
		push_error("FAIL "+label)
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
	boss.hud.show()
	boss.hp=12.0
	boss.health_bar.value=12.0
	boss.global_position=Vector2(320,304)
	boss.state="ritual"
	boss.ultimate_started=true
	boss._play("Cast")
	for x in [20.0,80.0,150.0,320.0,490.0,560.0,620.0]:
		boss.projectiles.clear()
		player.global_position.x=x
		boss._spawn_ritual_bolt()
		check(boss.projectiles.size()==1 and absf(boss.projectiles[0].pos.x-x)>=150.0,"safe spawn at x="+str(x))
		var b: Dictionary=boss.projectiles[0]
		player.global_position.x=b.pos.x+signf(b.vel.x)*80.0
		boss._update_effects(0.66)
		check(boss.projectiles.is_empty(),"cancel approached origin x="+str(x))
	for group in range(4): boss._spawn_ritual_sword_group(group)
	check(boss.special.size()==14,"fourteen ritual swords in four groups")
	var xs: Array[float]=[]
	for h in boss.special: xs.append(h.pos.x)
	xs.sort()
	check(xs.front()<=18.0 and xs.back()>=622.0,"both edge lanes targeted")
	var max_gap := 0.0
	for i in range(1,xs.size()): max_gap=maxf(max_gap,xs[i]-xs[i-1])
	check(xs.size()==14 and max_gap<68.0,"arena coverage")
	for x in [12.0,628.0]:
		player.global_position=Vector2(x,304)
		player.hp=20.0
		player.is_invulnerable=false
		boss.special.clear()
		boss.special.append({"kind":"sword","pos":Vector2(18.0 if x<320.0 else 622.0,48),"age":0.0,"delay":0.75,"hit":false})
		for i in range(120): boss._update_special(1.0/60.0)
		check(player.hp<20.0,"stationary corner hit by sword x="+str(x))
	check(boss.V15_VIGIL.get_width()==6240 and boss.V15_VIGIL.get_height()==608,"24 frame blast texture")
	boss.special.clear()
	for x in [12.0,628.0,320.0]:
		player.global_position=Vector2(x,304)
		player.hp=20.0
		player.is_invulnerable=false
		var hit: bool=boss._damage_rect(boss._final_blast_rect(1.0),5.0)
		check(hit==(x==320.0),"blast safe corners and damaging center x="+str(x))
	player.global_position=Vector2(12,304)
	boss.state_time=24.1
	boss.special.clear()
	boss.special.append({"kind":"final_blast","pos":Vector2(320,258),"age":3.55,"hit":false})
	boss.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name()!="headless" and OS.has_environment("V15_CAPTURE"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("V15_CAPTURE"))
	print("RESULT V15 passed=",passed," failures=",failed)
	get_tree().quit(failed)
