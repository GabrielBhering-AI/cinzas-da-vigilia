extends Control
## Particulas de brasa e cinzas + ornamentos desenhados sem texturas.

@export_range(0, 130, 1) var ember_count: int = 58
@export_range(0, 100, 1) var ash_count: int = 30
@export var show_ornamental_frame: bool = true
@export var show_corner_flames: bool = true
@export var show_center_glow: bool = true
@export var show_trails: bool = true
@export_range(0.0, 2.0, 0.05) var ember_brightness: float = 1.15
@export_range(0.2, 2.0, 0.05) var particle_speed: float = 1.0

var particles: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var elapsed: float = 0.0
var last_size: Vector2 = Vector2.ZERO



func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rng.randomize()



func _process(delta: float) -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	if size != last_size:
		last_size = size
		_reset_particles()

	elapsed += delta
	for i in range(particles.size()):
		var p: Dictionary = particles[i]
		var position_2d: Vector2 = p["pos"]
		var speed: float = float(p["speed"])
		var drift: float = float(p["drift"])
		var phase: float = float(p["phase"])

		position_2d.x += (drift + sin(elapsed * 0.9 + phase) * 4.5) * delta * particle_speed
		position_2d.y -= speed * delta * particle_speed

		if position_2d.y < -10.0 or position_2d.x < -15.0 or position_2d.x > size.x + 15.0:
			p = _new_particle(bool(p["hot"]), true)
		else:
			p["pos"] = position_2d

		particles[i] = p
	queue_redraw()


func _reset_particles() -> void:
	particles.clear()
	for i in range(ember_count):
		particles.append(_new_particle(true, false))
	for i in range(ash_count):
		particles.append(_new_particle(false, false))


func _new_particle(hot: bool, at_bottom: bool) -> Dictionary:
	var y: float = rng.randf_range(0.0, size.y)
	if at_bottom:
		y = size.y + rng.randf_range(1.0, 15.0)
	return {
		"hot": hot,
		"pos": Vector2(rng.randf_range(0.0, size.x), y),
		"speed": rng.randf_range(12.0, 42.0) if hot else rng.randf_range(3.0, 10.0),
		"drift": rng.randf_range(-6.0, 6.0),
		"radius": rng.randf_range(0.35, 1.15) if hot else rng.randf_range(0.35, 1.0),
		"alpha": rng.randf_range(0.28, 0.83) if hot else rng.randf_range(0.06, 0.27),
		"phase": rng.randf_range(0.0, TAU),
		"trail": rng.randf_range(0.7, 3.5)
	}


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	if show_center_glow:
		_draw_halo()
	# As chamas agora sao desenhadas pelo shader ForgeGlow.
	for p in particles:
		var pos: Vector2 = p["pos"]
		var radius: float = float(p["radius"])
		var alpha: float = float(p["alpha"])
		var flicker: float = 0.68 + 0.32 * sin(elapsed * 3.0 + float(p["phase"]))
		if bool(p["hot"]):
			var light: float = clampf(alpha * flicker * ember_brightness, 0.0, 1.0)
			if show_trails:
				var tail := Vector2(-float(p["drift"]) * 0.09, float(p["trail"]))
				draw_line(pos, pos + tail, Color(1.0, 0.28, 0.035, light * 0.42), maxf(0.45, radius * 0.75), true)
			for ring in range(4, 0, -1):
				draw_circle(pos, radius * float(ring) * 1.4, Color(1.0, 0.25, 0.025, light * 0.045))
			draw_circle(pos, radius, Color(1.0, 0.58, 0.13, light))
			draw_circle(pos, radius * 0.45, Color(1.0, 0.89, 0.52, light))
		else:
			draw_circle(pos, radius, Color(0.65, 0.49, 0.43, alpha))
	if show_ornamental_frame:
		_draw_border()


func _draw_halo() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.39)
	var flicker: float = 0.83 + 0.17 * sin(elapsed * 1.3)
	for n in range(12):
		var radius: float = 35.0 + float(12 - n) * 13.0
		draw_circle(center, radius, Color(0.8, 0.19, 0.035, 0.0045 * flicker))


func _draw_border() -> void:
	var margin: float = 8.0
	var w: float = size.x
	var h: float = size.y
	var length: float = minf(27.0, w * 0.065)
	var pulse: float = 0.42 + 0.19 * sin(elapsed * 1.35)
	var bronze := Color(0.97, 0.49, 0.19, pulse)
	# Filetes finos, moldura completa com cantos mais quentes.
	draw_rect(Rect2(Vector2(margin, margin), Vector2(w-2.0*margin, h-2.0*margin)), Color(0.72, 0.22, 0.06, 0.16), false, 0.8)
	draw_rect(Rect2(Vector2(margin+2.0, margin+2.0), Vector2(w-2.0*margin-4.0, h-2.0*margin-4.0)), Color(0.9, 0.38, 0.10, 0.09), false, 0.6)
	for x in [margin, w - margin]:
		var sign_x: float = 1.0 if x < w * 0.5 else -1.0
		for y in [margin, h - margin]:
			var sign_y: float = 1.0 if y < h * 0.5 else -1.0
			draw_line(Vector2(x, y), Vector2(x + sign_x * length, y), bronze, 1.15)
			draw_line(Vector2(x, y), Vector2(x, y + sign_y * length), bronze, 1.15)
			draw_circle(Vector2(x, y), 1.35, Color(1.0, 0.68, 0.35, pulse))
			draw_circle(Vector2(x, y), 3.6, Color(1.0, 0.20, 0.03, pulse * 0.12))

	for y in [margin, h - margin]:
		draw_line(Vector2(w * 0.5 - 17.0, y), Vector2(w * 0.5 - 5.0, y), bronze, 1.0)
		draw_line(Vector2(w * 0.5 + 5.0, y), Vector2(w * 0.5 + 17.0, y), bronze, 1.0)
		draw_circle(Vector2(w * 0.5, y), 2.0, bronze)
