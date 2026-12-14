extends Control

const CLOTH: Texture2D = preload("res://tile_screen/title_cloth_frames.png")
const FRAME_SIZE := Vector2(880.0, 225.0)
const DESIGN_SIZE := Vector2(1672.0, 941.0)
var elapsed: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / DESIGN_SIZE)
	var frame: int = int(elapsed * 14.0) % 32
	var source := Rect2(Vector2(float(frame % 4), floorf(float(frame) / 4.0)) * FRAME_SIZE, FRAME_SIZE)
	draw_texture_rect_region(CLOTH, Rect2(Vector2(390.0, 195.0), FRAME_SIZE), source)
	_draw_runes()
	_draw_altar()

func _draw_runes() -> void:
	var center := Vector2(838.0, 251.0)
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 2.0)
	# Confine moving light to the visible upper and lower arcs, behind the lettering.
	for side in range(2):
		var start: float = -2.65 if side == 0 else 0.64
		var finish: float = -0.49 if side == 0 else 2.50
		var radius: float = 193.0
		draw_arc(center, radius, start, finish, 64, Color(1.0, 0.025, 0.035, 0.07 + pulse * 0.12), 13.0, true)
		draw_arc(center, radius, start, finish, 64, Color(1.0, 0.12, 0.09, 0.12 + pulse * 0.20), 2.5, true)
		for i in range(3):
			var progress: float = fposmod(elapsed * 0.22 + float(i) / 3.0 + float(side) * 0.3, 1.0)
			var angle: float = lerpf(start, finish, progress)
			var fade: float = sin(progress * PI)
			var p: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
			var tail_start: float = maxf(start, angle - 0.13)
			draw_arc(center, radius, tail_start, angle, 12, Color(1.0, 0.13, 0.08, fade * 0.7), 4.0, true)
			draw_circle(p, 8.0, Color(1.0, 0.06, 0.03, fade * 0.15))
			draw_circle(p, 3.0, Color(1.0, 0.66, 0.44, fade))

func _draw_altar() -> void:
	var center := Vector2(1450.0, 726.0)
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 2.6)
	for j in range(5):
		var radius: float = 49.0 + float(j) * 9.0
		draw_circle(center, radius, Color(0.93, 0.08, 1.0, (0.035 + pulse * 0.025) * (1.0 - float(j) / 5.0)))
	for j in range(3):
		var angle: float = elapsed * (1.7 + float(j) * 0.18) + float(j) * TAU / 3.0
		var radius: float = 43.0 + float(j) * 4.0
		draw_arc(center, radius, angle, angle + 0.85, 20, Color(0.98, 0.38, 1.0, 0.75), 3.0, true)
	for i in range(22):
		var f: float = float(i)
		var life: float = fposmod(elapsed * (0.28 + fmod(f, 5.0) * 0.045) + f * 0.618, 1.0)
		var fade: float = sin(life * PI)
		var p := center + Vector2(sin(f * 2.4 + life * 5.0) * (23.0 + life * 42.0), 20.0 - life * 155.0)
		draw_circle(p, 6.0, Color(0.8, 0.05, 1.0, fade * 0.19))
		draw_circle(p, 2.0 + fmod(f, 3.0), Color(1.0, 0.52, 1.0, fade * 0.9))
