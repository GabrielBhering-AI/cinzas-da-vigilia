extends "res://levels/02_dominio_do_eclipse/campaign_room.gd"
const KEY := "guardian:malgar_eclipse"
func _ready() -> void:
	super._ready()
	if bool(SaveManager.persistent_data.get(KEY, false)):
		$Malgar.queue_free()
		SaveManager.persistent_data["switch:malgar_eclipse"] = true
	else:
		$Malgar.defeated.connect(_on_malgar_defeated)
func _on_malgar_defeated() -> void:
	SaveManager.persistent_data[KEY] = true
	SaveManager.persistent_data["switch:malgar_eclipse"] = true
