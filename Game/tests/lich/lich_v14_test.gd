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
func capture(boss: Node, label: String) -> void:
	boss.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless" and OS.has_environment("V14_CAPTURE"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_environment("V14_CAPTURE")+"/"+label+".png")
func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.5).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	player.set_physics_process(false)
	player.set_process(false)
	boss.target=player
	boss.active=true
	boss.hud.show()
	boss.global_position=Vector2(460,304)
	player.global_position=Vector2(210,304)
	boss.hp=26.0
	boss._enter_stage(3)
	check(boss.FINAL_PATTERNS.has("CondemnedHand") and not boss.PATTERNS.has("CondemnedHand"),"hand exclusive to stage 3")
	boss._begin_attack("CondemnedHand")
	boss.frame_index=6
	boss._frame_event()
	check(boss.special.size()==1 and boss.special[0].kind=="hand","hand spawned on original summon event")
	var h: Dictionary=boss.special[0]
	player.global_position.x=h.pos.x+float(h.dir)*85.0
	player.hp=20.0
	player.is_invulnerable=false
	boss._update_special(0.70)
	check(player.hp==20.0,"hand warning harmless")
	await capture(boss,"hand_warning")
	boss._update_special(0.18)
	check(player.hp==16.0,"hand deals four damage during active frame")
	await capture(boss,"hand_attack")
	boss._update_special(0.80)
	check(boss.special.is_empty(),"hand expires")
	boss._spawn_swords()
	check(boss.special.size()==12,"twelve swords in regular stage 3 attack")
	await capture(boss,"swords")
	boss.special.clear()
	boss._spawn_eclipse()
	boss.special[0].age=2.15
	await capture(boss,"eclipse")
	boss.special.clear()
	boss.state="ritual"
	boss.state_time=2.0
	boss.global_position=Vector2(320,304)
	player.global_position=Vector2(65,304)
	check(boss._intangible(),"ritual remains invulnerable")
	check(is_instance_valid(boss.get_node_or_null("RitualShieldFX")),"foreground shield node exists")
	boss._ritual_tick()
	for col in boss.pillars: col.age=1.05
	await capture(boss,"shield_columns")
	boss.state="exhausted"
	check(not boss._intangible(),"vulnerability returns after ritual")
	check(boss.V14_HAND.get_width()==1280 and boss.V14_GRAVITY.get_width()==3072 and boss.V14_PILLAR.get_width()==1536,"new animation atlases loaded")
	print("RESULT LICH V14 passed=",passed," failures=",failed)
	get_tree().quit(failed)
