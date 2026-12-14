extends "res://levels/02_dominio_do_eclipse/campaign_room.gd"
const KEY := "guardian:malgar_eclipse"
const REWARD := preload("res://collectibles/abilities/ability_pickup.tscn")
var reward_spawned := false
func _ready() -> void:
	super._ready()
	if bool(SaveManager.persistent_data.get(KEY, false)):
		$Malgar.queue_free()
		SaveManager.persistent_data["switch:malgar_eclipse"] = true
		call_deferred("_spawn_shadow_reward")
	else:
		$Malgar.defeated.connect(_on_malgar_defeated)
func _on_malgar_defeated() -> void:
	SaveManager.persistent_data[KEY] = true
	SaveManager.persistent_data["switch:malgar_eclipse"] = true
	SaveManager.persist_progress()
	# The boss no longer owns the pickup; the room restores it if death occurs before collection.
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree(): _spawn_shadow_reward()
func _spawn_shadow_reward() -> void:
	if reward_spawned: return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and p.has_ability("dash_upgrade"): return
	var reward := REWARD.instantiate() as AbilityPickup
	reward.ability_name = "dash_upgrade"
	reward.name = "RecompensaDashSombrio"
	add_child(reward)
	reward.position = Vector2(674, 237)
	reward_spawned = true
