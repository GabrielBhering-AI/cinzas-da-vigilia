extends StaticBody2D
@export var switch_id: String = ""
@export var label: String = "Porta selada"
@export var gate_width: float = 24.0
@export var gate_height: float = 120.0
var opened := false
var clock := 0.0

func _ready() -> void:
	_update_shape()
	if _is_open():
		_open_instant()

func _is_open() -> bool:
	return bool(SaveManager.persistent_data.get("switch:" + switch_id, false))

func _update_shape() -> void:
	if $CollisionShape2D.shape is RectangleShape2D:
		var shape := ($CollisionShape2D.shape as RectangleShape2D).duplicate() as RectangleShape2D
		shape.size = Vector2(gate_width, gate_height)
		$CollisionShape2D.shape = shape
		$CollisionShape2D.position.y = -gate_height * 0.5

func _open_instant() -> void:
	opened = true
	$CollisionShape2D.set_deferred("disabled", true)
	visible = false

func _process(delta: float) -> void:
	clock += delta
	if opened:
		return
	if _is_open():
		opened = true
		$CollisionShape2D.set_deferred("disabled", true)
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.55)
		t.tween_callback(queue_free)
	queue_redraw()

func _draw() -> void:
	if opened:
		return
	for i in range(4):
		draw_rect(Rect2(-gate_width*0.5 - i*2.0, -gate_height, gate_width + i*4.0, gate_height), Color(0.25, 0.55, 0.48, 0.05))
	draw_rect(Rect2(-gate_width*0.5, -gate_height, gate_width, gate_height), Color(0.08, 0.22, 0.20, 0.42))
	draw_line(Vector2(0, -gate_height), Vector2(0, 0), Color(0.55, 0.95, 0.84, 0.95), 2.0)
	for i in range(6):
		var y = -gate_height + 12 + i * ((gate_height - 24)/5.0)
		var x = sin(clock * 2.2 + i) * 6.0
		draw_circle(Vector2(x, y), 2.0, Color(0.82, 1.0, 0.90, 0.8))
