extends StaticBody2D
## The seal physically blocks the shrine until its sentinel is defeated.
@export var guardian_path: NodePath
@export var ability: String = "dash"
@export var seal_height: float = 240.0
var clock: float = 0.0
var opened: bool = false

func _process(delta: float) -> void:
	if opened:
		return
	clock += delta
	var p := get_tree().get_first_node_in_group("Player") as Player
	var guard := get_node_or_null(guardian_path) as Enemy
	if (is_instance_valid(p) and p.has_ability(ability)) or not is_instance_valid(guard) or guard.is_dead:
		opened = true
		$CollisionShape2D.set_deferred("disabled", true)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.65)
		tween.tween_callback(queue_free)
	queue_redraw()

func _draw() -> void:
	for i in range(4):
		var offset := float(i) * 4.0
		draw_rect(Rect2(-8.0-offset, -seal_height, 16.0+offset*2.0, seal_height), Color(0.3,0.86,0.72,0.055))
	draw_line(Vector2(0,-seal_height), Vector2.ZERO, Color(0.57,0.95,0.80,0.9), 2.0)
	for i in range(10):
		var y := -float(i)*seal_height/10.0 - 8.0
		var x := sin(clock*2.5 + i)*5.0
		draw_circle(Vector2(x,y), 2.0, Color(0.83,1.0,0.84,0.8))
