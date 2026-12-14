extends AnimatableBody2D
@export var travel := Vector2(0, 64)
@export var period: float = 3.6
var origin: Vector2
var elapsed: float = 0.0
func _ready() -> void:
	origin = position
func _physics_process(delta: float) -> void:
	elapsed += delta
	position = origin + travel * (0.5 - 0.5 * cos(TAU * elapsed / maxf(period, 0.2)))
