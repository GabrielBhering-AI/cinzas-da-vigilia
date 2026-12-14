extends "res://levels/props/test_dummy/test_dummy.gd"
## Only in the isolated progression lab: a repeatable, non-lethal training target.
func _on_damage_taken(attack_area: AttackArea) -> void:
	super._on_damage_taken(attack_area)
	var p := attack_area.get_parent() as Player
	if is_instance_valid(p) and p.progression_test_mode:
		attack_area.confirm_enemy_damage(self, attack_area.damage)
