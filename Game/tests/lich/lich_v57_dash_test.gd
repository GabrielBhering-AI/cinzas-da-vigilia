extends Node
## V57: current player side, retarget during tell, lock in flight and wall bounds.
var failures := 0
func check(ok: bool, message: String) -> void:
	if ok: print("PASS V57: ", message)
	else:
		failures += 1
		push_error("FAIL V57: " + message)

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var level = load("res://lich_king_test.tscn").instantiate()
	add_child(level)
	await get_tree().create_timer(0.35).timeout
	var boss = level.get_node("LichKing")
	var player: Player = get_tree().get_first_node_in_group("Player")
	boss.set_physics_process(false)
	player.set_physics_process(false)
	boss.target = player
	boss.active = true
	player.is_invulnerable = true
	boss.hp = 26.0
	boss._enter_stage(3)
	var left: float = boss._dash_left()
	var right: float = boss._dash_right()
	var mid: float = (left + right) * 0.5
	for spec in [[mid+80.0, mid+140.0, mid+140.0], [mid-80.0, mid-140.0, mid-140.0], [mid, mid-120.0, mid+120.0], [mid, mid+120.0, mid-120.0], [left, left-22.0, left-22.0], [right, right+22.0, right+22.0]]:
		boss.global_position.x = spec[0]
		player.global_position.x = spec[1]
		boss._begin_attack("SpectralDash")
		for i in range(90):
			if i == 42: player.global_position.x = spec[2]
			boss.state_time += 1.0/60.0
			boss._dash_tick(1.0/60.0)
			if boss.dash_launched: break
		check(boss.dash_launched, "charge launches")
		var goal: float = boss.dash_goal
		var direction: float = signf(goal-boss.dash_start)
		check((player.global_position.x-boss.dash_start)*direction >= 0.0 and direction == boss.facing, "aims at player at launch")
		player.global_position.x = left if direction > 0.0 else right
		var bounds := true
		for i in range(120):
			if boss.dash_flight >= boss.dash_duration: break
			boss.state_time += 1.0/60.0
			boss._dash_tick(1.0/60.0)
			bounds = bounds and boss.global_position.x >= left-0.01 and boss.global_position.x <= right+0.01
		check(boss.dash_goal == goal and boss.facing == direction and is_equal_approx(boss.global_position.x, goal), "locked direction until wall")
		check(bounds, "respects arena walls")
		boss._rest(0.7)
	boss.global_position.x = mid
	player.global_position.x = mid+120.0
	boss._begin_attack("SpectralDash")
	var launches := 0
	var was_launched := false
	for i in range(600):
		if boss.state != "spectral_dash": break
		boss.state_time += 1.0/60.0
		boss._dash_tick(1.0/60.0)
		if boss.dash_launched and not was_launched:
			launches += 1
			check((player.global_position.x-boss.dash_start)*boss.facing >= 0.0, "each charge retargets")
		was_launched = boss.dash_launched
	check(launches == 3 and boss.state == "rest", "three charges and original recovery")
	print("V57 dash failures: ", failures)
	get_tree().quit(failures)
