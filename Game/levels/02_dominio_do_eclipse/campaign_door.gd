extends "res://levels/01_terras_abandonadas/region_door.gd"
func _switch_locked() -> bool:
	if required_switch == "malgar_eclipse":
		return not bool(SaveManager.persistent_data.get("guardian:malgar_eclipse", false))
	return super._switch_locked()
