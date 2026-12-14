extends Node
## Regression checks for the new end-of-fight flow. Run this scene with F6.
var failed := 0
var victories := 0

func check(ok: bool, message: String) -> void:
	if ok:
		print("PASS: ", message)
	else:
		failed += 1
		push_error("FAIL: " + message)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.5).timeout
	var boss = level.get_node("LichKing")
	var player := get_tree().get_first_node_in_group("Player") as Player
	boss.set_physics_process(false)
	player.set_process(false)
	player.set_physics_process(false)
	boss.target = player
	boss.active = true
	boss._lock_player(false)
	boss.defeated.connect(func(): victories += 1)
	var second: float = boss.max_hp * boss.STAGE_2_THRESHOLD
	var third: float = boss.max_hp * boss.STAGE_3_THRESHOLD
	for pair in [[80.0,1],[second+0.01,1],[second,2],[third+0.01,2],[third,3],[0.01,3]]:
		boss.hp = pair[0]
		check(boss.combat_stage == pair[1], "phase boundary HP=" + str(pair[0]))
	boss.announced_stage = 3
	boss.hp = 1.0
	boss._rest(0.2)
	player.attack_area.damage = 1000.0
	player.attack_area.activation_id += 1
	boss._on_damage_taken(player.attack_area)
	check(boss.hp == 0.0 and not boss.is_dead and victories == 0, "lethal blow is not a victory")
	boss._physics_process(1.0/60.0)
	check(boss.state == "false_victory" and boss._intangible(), "false victory starts")
	boss.state_time = boss.FALSE_VICTORY_DURATION
	boss._physics_process(1.0/60.0)
	check(boss.state == "ritual_entry" and boss.ultimate_started and not boss.hud.visible and boss.hp == 0.0, "ritual starts with zero HP and no HUD")
	boss._lock_player(false)
	var danger: Rect2 = boss._final_blast_rect(1.0)
	player.global_position = Vector2(boss.combat_wall_left + 15.0, boss.ground_y)
	check(not boss._fatal_vigil_blast(danger) and player.hp > 0.0, "safe corner survives")
	player.global_position = Vector2(danger.get_center().x, boss.ground_y)
	player.is_invulnerable = true
	player.dash_invulnerable = true
	player.slam_invulnerable = true
	check(boss._fatal_vigil_blast(danger) and player.hp == 0.0, "red blast kills even through invulnerability")
	boss._physics_process(1.0/60.0)
	check(not boss.ultimate_started and boss.hp == boss.max_hp and victories == 0, "player death resets fight without victory")
	player.reset_after_death()
	boss.active = true
	boss._start_ritual()
	boss._lock_player(false)
	boss.state = "ritual"
	boss.ritual_step = boss.RITUAL_WAVES
	boss.ritual_event = boss.RITUAL_EVENTS.size()
	boss.state_time = boss.RITUAL_REPOSITION_START
	boss._ritual_tick()
	check(boss.ritual_reposition_started and boss.special.is_empty() and not player.is_boss_transition_locked(), "free movement window without hazards")
	boss.state_time = boss.RITUAL_BLAST_START - 0.01
	boss._ritual_tick()
	check(boss.special.is_empty(), "eclipse does not start before 1.5 second window ends")
	boss.state_time = boss.RITUAL_BLAST_START
	boss._ritual_tick()
	check(boss.special.size() == 1 and boss.special[0].kind == "final_blast", "last eclipse begins after window")
	player.global_position = Vector2(boss.combat_wall_right - 15.0, boss.ground_y)
	boss._update_special(boss.BLAST_CHARGE + boss.BLAST_EXPAND)
	check(player.hp > 0.0, "surviving in right corner")
	boss.state_time = boss.RITUAL_DURATION
	boss._ritual_tick()
	check(boss.state == "exhausted" and boss._intangible() and victories == 0, "exhaustion before true death")
	boss.state_time = 3.0
	boss._physics_process(1.0/60.0)
	check(boss.is_dead and victories == 1 and not boss.hud.visible, "automatic death and victory after exhaustion")
	print("V53.2 regression failures: ", failed)
	get_tree().quit(failed)
