extends StaticBody2D
@export var barrier_height: float = 262.0
var closed := false
var finished := false
var timer := 0.0
var shape_node: CollisionShape2D
func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	shape_node = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, barrier_height)
	shape_node.shape = rect
	shape_node.position = Vector2(0, -barrier_height * 0.5)
	shape_node.disabled = true
	add_child(shape_node)
	z_index = 5
func _physics_process(delta: float) -> void:
	if finished: return
	var boss := get_parent().get_node_or_null("EnemyGuardian") as Enemy
	if not is_instance_valid(boss) or boss.is_dead:
		finished = true
		closed = false
		shape_node.set_deferred("disabled", true)
		queue_redraw()
		return
	var p := get_tree().get_first_node_in_group("Player") as Player
	if closed and is_instance_valid(p) and p.hp <= 0.0:
		closed = false
		shape_node.set_deferred("disabled", true)
		queue_redraw()
	if not closed and is_instance_valid(p) and p.hp > 0.0 and p.global_position.x > global_position.x + 28.0 and not SceneManager.is_transitioning and not SaveManager.is_loading:
		closed = true
		shape_node.set_deferred("disabled", false)
	if closed:
		timer += delta
		queue_redraw()
func _draw() -> void:
	if not closed: return
	draw_gate(self, barrier_height, float(Time.get_ticks_msec()) * 0.001)

func draw_gate(canvas: CanvasItem, height: float, clock: float) -> void:
	for i in range(5):
		var spread := float(i) * 3.0
		canvas.draw_rect(Rect2(-3.0-spread, -height, 6.0+spread*2.0, height), Color(1.0, 0.32, 0.055, 0.045))
	canvas.draw_line(Vector2(0, -height), Vector2.ZERO, Color(1.0, 0.47, 0.12, 0.95), 2.0)
	var count := maxi(1, int(height / 14.0))
	for i in range(count):
		var y := -height + 2.0 + fposmod(float(i) * height / float(count) - clock * 20.0, maxf(height - 4.0, 1.0))
		canvas.draw_circle(Vector2(sin(clock * 3.0 + i) * 4.0, y), 1.5, Color(1.0, 0.72, 0.30, 0.85))
