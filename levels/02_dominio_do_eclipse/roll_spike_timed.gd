extends "res://levels/02_dominio_do_eclipse/aqueduct_spikes.gd"
## Draw the emerging tips and update the damage shape in the same physics tick.
@export var period: float = 2.4
@export var phase_offset: float = 0.0
@export var ceiling: bool = false
@export var retract_distance: float = 15.0
var clock: float = 0.0
var extension: float = 0.0
@onready var hit_shape: CollisionShape2D = $CollisionShape2D
@onready var art: Sprite2D = $Art
func _ready() -> void:
	hit_shape.shape = hit_shape.shape.duplicate()
	art.region_enabled = true
	_update_trap(0.0)
func _physics_process(delta: float) -> void:
	_update_trap(delta)
	if extension >= 3.0:
		# Query the current damage rectangle, not the previous frame's Area2D overlap.
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = hit_shape.shape
		query.transform = hit_shape.global_transform
		query.collision_mask = collision_mask
		query.collide_with_bodies = true
		for result in get_world_2d().direct_space_state.intersect_shape(query, 8):
			var body = result.collider
			if body is Player:
				body.take_damage(damage, global_position)
func _update_trap(delta: float) -> void:
	clock += delta
	var q := fposmod(clock / maxf(period, 0.1) + phase_offset, 1.0)
	var amount := smoothstep(0.08, 0.22, q) * (1.0 - smoothstep(0.64, 0.79, q))
	var scale_y := maxf(0.01, absf(art.scale.y))
	var pixels := clampf(roundf(minf(retract_distance, 12.0 * scale_y) * amount / scale_y), 0.0, 12.0)
	extension = pixels * scale_y
	art.visible = pixels > 0.0
	art.region_rect = Rect2(0, 0, 16, maxf(1.0, pixels))
	art.position = Vector2(-8.0 * absf(art.scale.x), 0.0 if ceiling else -extension)
	var active_height := maxf(1.0, extension - 1.0)
	var rect := hit_shape.shape as RectangleShape2D
	rect.size = Vector2(16.0, active_height)
	hit_shape.position.y = active_height * (0.5 if ceiling else -0.5)
	hit_shape.set_deferred("disabled", extension < 3.0)
