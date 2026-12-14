extends Control

var elapsed: float = 0.0

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	for i in range(42):
		var seed_value: float = float(i)
		var x: float = fposmod(seed_value * 0.61803399 + sin(elapsed * 0.38 + seed_value * 2.1) * 0.025, 1.0)
		var y: float = 1.0 - fposmod(seed_value * 0.271828 + elapsed * (0.022 + fposmod(seed_value, 5.0) * 0.005), 1.0)
		var fade: float = sin(y * PI) * (0.45 + 0.25 * sin(elapsed * 2.0 + seed_value))
		var p: Vector2 = Vector2(x, y) * size
		var r: float = 0.35 + fposmod(seed_value, 3.0) * 0.23
		draw_circle(p, r * 2.6, Color(1.0, 0.24, 0.025, fade * 0.12))
		draw_rect(Rect2(p, Vector2(r, r * 1.5)), Color(1.0, 0.65, 0.24, fade))
