extends Slime

func _ready() -> void:
	super._ready()
	var detect_shape := CircleShape2D.new()
	detect_shape.radius = 180.0
	$DetectionArea/CollisionShape2D.shape = detect_shape
	target_height_tolerance = 48.0
	attack_range = 63.0
	attack_cooldown = 0.78
	jump_attack_speed = 156.0
	jump_attack_force = 236.0
	chase_speed = maxf(chase_speed, 62.0)
	patrol_speed = maxf(patrol_speed, 26.0)
	$ContactArea.contact_damage = attack_damage
	$States/Attack.preparation_duration = 0.13
