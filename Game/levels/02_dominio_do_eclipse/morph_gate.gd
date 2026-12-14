extends StaticBody2D
## A low aperture is traversable only in the actual morph state, never by crouching.
@onready var aperture: CollisionShape2D = $CollisionShape2D
func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("Player") as Player
	var allow := is_instance_valid(player) and player.has_ability("morph_roll") and player.morph_active
	if aperture.disabled != allow:
		aperture.set_deferred("disabled", allow)
