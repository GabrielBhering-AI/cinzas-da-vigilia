extends Node
var failures := 0
var passed := 0
func check(condition: bool, description: String) -> void:
	if condition:
		passed += 1
		print("PASS: ", description)
	else:
		failures += 1
		push_error("FAIL: " + description)
func _ready() -> void:
	call_deferred("run")
func run() -> void:
	var p := preload("res://player/player.tscn").instantiate() as Player
	add_child(p)
	await get_tree().process_frame
	p.set_physics_process(false)
	check(p.hp == 10 and p.max_hp == 10 and p.max_heal_charges == 1 and p.heal_charges == 1, "initial HP and flask")
	check(is_equal_approx(p.attack_area.damage,0.60) and is_equal_approx(p.attack_duration,0.48) and p.heal_amount == 5, "initial attack and heal")
	check(not p.has_node("States/GroundSlam") and not p.has_node("SlamAttackArea") and not p.can_use_ability("ground_slam"), "slam removed")
	p.hp = 7
	check(p.upgrade_stat("health") and p.hp == 12 and p.max_hp == 15, "health upgrade adds only capacity")
	check(is_equal_approx(p.attack_area.damage,0.60), "independent upgrades")
	p.heal_charges = 0
	for i in range(4):
		check(p.gain_heal_essence(), "accepted hit")
	check(p.heal_charges == 0 and p.essence_hits == 4, "four hits insufficient")
	p.gain_heal_essence()
	check(p.heal_charges == 1 and p.essence_hits == 0, "fifth hit restores flask")
	check(not p.gain_heal_essence(), "full capacity does not charge")
	for key in Player.MAX_UPGRADE_LEVELS:
		while p.can_upgrade_stat(key):
			p.upgrade_stat(key)
		check(not p.upgrade_stat(key), "cap: " + str(key))
	check(p.max_hp == 25 and p.heal_amount == 10 and p.max_heal_charges == 3, "max HP and cure")
	check(is_equal_approx(p.attack_area.damage,1.15) and is_equal_approx(p.attack_duration,0.34), "max sword")
	p.apply_progression({"health": 1,"damage":2,"speed":1,"healing":2,"flasks":1}, true)
	var serialized: Dictionary = JSON.parse_string(JSON.stringify(p.upgrade_levels))
	p.apply_progression({}, true)
	p.apply_progression(SaveManager.read_progression({"upgrade_levels":serialized}),true)
	check(p.max_hp == 15 and p.heal_amount == 9 and p.max_heal_charges == 2 and is_equal_approx(p.attack_area.damage,1.0) and is_equal_approx(p.attack_duration,0.42), "save roundtrip")
	check(SaveManager.read_progression({"max_hp":20,"max_heal_charges":6}) == {"health":2,"damage":0,"speed":0,"healing":0,"flasks":2}, "legacy save migration")
	p.apply_progression(Player.MAX_UPGRADE_LEVELS,true)
	p.hp = 7
	p.heal_casting = true
	p.heal_progress = 1
	check(p.complete_heal() and p.hp == 17 and p.heal_charges == 2, "max heal uses one charge")
	p.reset_after_death()
	check(p.hp == 25 and p.heal_charges == 3 and p.essence_hits == 0, "respawn preserves levels")
	print("V60: ", passed, " passed; ", failures, " failed")
	get_tree().quit(1 if failures > 0 else 0)
