extends Node2D
var age: float = 0.0
func _process(delta: float) -> void:
    age += delta
    queue_redraw()
func _draw() -> void:
    for i in range(42):
        var f: float = fposmod(age * (0.075 + float(i % 5) * 0.012) + float(i) * 0.173, 1.0)
        var x: float = fposmod(float(i * 139) + sin(age * 0.6 + float(i)) * 16.0, 640.0)
        var y: float = 302.0 - f * 180.0
        var a: float = sin(f * PI) * 0.55
        draw_rect(Rect2(Vector2(roundf(x), roundf(y)), Vector2((2.0 if i % 3 == 0 else 1.0), 1.0)), Color(1, 1, 1, a))
