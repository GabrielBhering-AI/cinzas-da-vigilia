extends Node2D
@export var room_width: int = 960
@export var room_height: int = 320
var clock: float = 0.0
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func _draw() -> void:
	for i in range(56):
		var x := fposmod(float(i * 137) + sin(clock*0.31 + i)*11.0, float(room_width))
		var y := float(room_height) - fposmod(float(i * 53) + clock * (4.0 + float(i % 5)), float(room_height))
		var a := 0.12 + 0.27 * (sin(clock*0.9 + i)*0.5+0.5)
		draw_rect(Rect2(Vector2(x,y).floor(),Vector2.ONE),Color(0.83,0.76,0.52,a))
