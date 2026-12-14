extends StaticBody2D
## The seal physically blocks the shrine until its sentinel is defeated.
@export var guardian_path: NodePath
@export var ability: String = "dash"
@export var seal_height: float = 240.0
var clock: float = 0.0
var opened: bool = false

func _ready() -> void:
	z_index = 5
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20, seal_height)
	$CollisionShape2D.shape = rect
	$CollisionShape2D.position = Vector2(0, -seal_height * 0.5)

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
	draw_gate(self, seal_height, float(Time.get_ticks_msec()) * 0.001)

func draw_gate(canvas: CanvasItem, height: float, clock: float) -> void:
	for i in range(5):
		var spread := float(i) * 3.0
		canvas.draw_rect(Rect2(-3.0-spread, -height, 6.0+spread*2.0, height), Color(1.0, 0.32, 0.055, 0.045))
	canvas.draw_line(Vector2(0, -height), Vector2.ZERO, Color(1.0, 0.47, 0.12, 0.95), 2.0)
	var count := maxi(1, int(height / 14.0))
	for i in range(count):
		var y := -height + 2.0 + fposmod(float(i) * height / float(count) - clock * 20.0, maxf(height - 4.0, 1.0))
		canvas.draw_circle(Vector2(sin(clock * 3.0 + i) * 4.0, y), 1.5, Color(1.0, 0.72, 0.30, 0.85))
