extends Node
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
	if ok:
		passed += 1
		print("PASS ", label)
	else:
		failed += 1
		push_error("FAIL "+label)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.7).timeout
	var p: Player = get_tree().get_first_node_in_group("Player")
	var boss = level.get_node("LichKing")
	boss.set_physics_process(false)
	boss.target = p
	boss.state = "rest"
	boss.anim = "Idle"
	p.set_physics_process(false)
	p.set_process(false)
	check(p.max_heal_charges==6 and p.heal_charges==6 and p.essence_hits==0, "starts six full, orb empty")
	var attack := p.attack_area
	attack.set_activate(false)
	boss._on_damage_taken(attack)
	check(p.essence_hits==0 and p.heal_charges==6, "full capacity rejects valid hit")
	p.hp=10
	p.heal_casting=true
	p.heal_progress=1
	check(p.complete_heal() and p.hp==15 and p.heal_charges==5, "healing spends one flask and heals original five HP")
	attack.set_activate(false)
	boss._on_damage_taken(attack)
	check(p.essence_hits==1,"accepted sword hit adds essence")
	boss._on_damage_taken(attack)
	check(p.essence_hits==1,"duplicate hit does not add essence")
	boss.state="ritual"
	attack.set_activate(false)
	var old_hp: float = boss.hp
	boss._on_damage_taken(attack)
	check(p.essence_hits==1 and boss.hp==old_hp,"shield does not add essence")
	boss.state="rest"
	var old_damage := attack.damage
	attack.damage=0
	attack.set_activate(false)
	boss._on_damage_taken(attack)
	check(p.essence_hits==1,"zero damage does not add essence")
	attack.damage=old_damage
	for i in range(8):
		attack.set_activate(false)
		boss._on_damage_taken(attack)
	check(p.essence_hits==9 and p.heal_charges==5, "nine hits do not fill flask")
	attack.set_activate(false)
	boss._on_damage_taken(attack)
	check(p.essence_hits==0 and p.heal_charges==6, "tenth hit transfers exactly one full flask")
	for i in range(3):
		attack.set_activate(false)
		boss._on_damage_taken(attack)
	check(p.essence_hits==0 and p.heal_charges==6, "no seventh flask or hidden essence")
	p.heal_charges=4
	for i in range(13):
		attack.set_activate(false)
		boss._on_damage_taken(attack)
	check(p.heal_charges==5 and p.essence_hits==3,"continues collecting if another flask is empty")
	SaveManager.save_data={"hp":12,"max_hp":20,"heal_charges":4,"max_heal_charges":6,"essence_hits":7,"x":100,"y":304}
	await SaveManager.setup_player()
	check(p.heal_charges==4 and p.essence_hits==7 and p.max_heal_charges==6,"save restore partial charge")
	SaveManager.save_data["heal_charges"]=6
	await SaveManager.setup_player()
	check(p.essence_hits==0,"save with all flasks clears partial essence")
	p.heal_charges=3
	p.essence_hits=7
	p.refill_heals()
	check(p.heal_charges==6 and p.essence_hits==0,"checkpoint refill clears essence")
	p.heal_charges=3
	p.essence_hits=4
	p.reset_after_death()
	check(p.heal_charges==6 and p.essence_hits==0,"respawn refill clears essence")
	p.heal_charges=2
	p.essence_hits=6
	p.restore_health_and_heals()
	check(p.heal_charges==6 and p.essence_hits==0 and p.hp==p.max_hp,"boss transition refill")
	# Normal enemies also use the accepted-damage protocol through DamageArea.
	var slime = load("res://general/enemies/slime/slime.tscn").instantiate()
	level.add_child(slime)
	slime.global_position = Vector2(250, 304)
	slime.set_physics_process(false)
	p.heal_charges = 3
	p.essence_hits = 0
	attack.set_activate(false)
	slime.damage_area.take_damage(attack)
	check(p.essence_hits == 1 and slime.health < slime.max_health, "normal enemy accepts sword essence through DamageArea signal")
	var slam := p.slam_attack_area
	slam.set_activate(false)
	slime.damage_area.take_damage(slam)
	check(p.essence_hits == 2, "slam actual damage adds one essence, including fatal hit")
	slam.set_activate(false)
	slime.damage_area.take_damage(slam)
	check(p.essence_hits == 2, "dead enemy cannot generate essence")
	slime.queue_free()
	# Visual screenshot with actual HUD and 3 filled slots.
	p.heal_charges=3
	p.essence_hits=6
	p.hp=15
	await get_tree().create_timer(1.5).timeout
	if DisplayServer.get_name() != "headless" and "--capture-hud" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://Cinzas_da_Vigilia_HUD_V22.png")
	check(is_instance_valid(p.get_node("PlayerHud").heal_hud),"new HUD is active")
	print("RESULT V22 passed=",passed," failures=",failed)
	get_tree().quit(0 if failed==0 else 1)
