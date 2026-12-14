extends Node2D
## Subtle organic filaments and embers accompanying the original tentacle atlas.
## No horizontal wave, shock rings, fullscreen fill or collision changes.
var bounds := Vector2.ONE
var age := 0.0
var expansion := 0.38
var is_crimson := false

func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 4
	hide()

func present(world: Rect2, elapsed: float, expand_seconds: float, red: bool) -> void:
	if world.size.x <= 0.0 or world.size.y <= 0.0:
		hide()
		return
	global_position = world.position
	bounds = world.size
	age = elapsed
	expansion = expand_seconds
	is_crimson = red
	show()
	queue_redraw()

func _draw() -> void:
	var spread: float = smoothstep(0.0, expansion, age)
	var half := bounds.x * 0.5 * spread
	if half < 2.0: return
	var center := bounds.x * 0.5
	var fade: float = 1.0 - smoothstep(0.48, 1.35, age)
	var pale := Color(1.0, 0.76, 0.59) if is_crimson else Color(0.98, 0.96, 1.0)
	var glow := Color(0.92, 0.06, 0.18) if is_crimson else Color(0.66, 0.65, 0.95)
	# Delicate upward-curving offshoots, tapering toward their free tips.
	for j in range(17 if is_crimson else 13):
		var seed := fposmod(float(j) * 0.6180339 + 0.17, 1.0)
		var side := -1.0 if j % 2 == 0 else 1.0
		var delay := seed * 0.16
		var grow: float = smoothstep(delay, delay + 0.33, age)
		if grow <= 0.0: continue
		var anchor := center + side * half * (0.12 + 0.84 * seed)
		var height := bounds.y * (0.30 + 0.60 * fposmod(float(j)*0.371, 1.0)) * grow
		var points := PackedVector2Array()
		for k in range(23):
			var u := float(k) / 22.0
			var sway := sin(u * 5.4 + seed * 5.0 - age * 5.7) * u * (9.0 + 12.0 * seed)
			var x := clampf(anchor + side * u * u * 12.0 + sway, center-half+1.0, center+half-1.0)
			points.append(Vector2(x, bounds.y - 2.0 - height * u))
		for k in range(1, points.size()):
			var u := float(k) / float(points.size()-1)
			var alpha := fade * (1.0 - u * 0.70) * grow
			draw_line(points[k-1], points[k], Color(glow, alpha*0.30), 1.0 + (1.0-u)*3.0, true)
			draw_line(points[k-1], points[k], Color(pale, alpha*0.48), 0.7 + (1.0-u)*0.8, true)
	# Sparse motes rise along the tendrils and disappear with the original texture.
	for j in range(82 if is_crimson else 58):
		var seed := fposmod(float(j) * 0.75487766, 1.0)
		var born := fposmod(float(j) * 0.273, 1.0) * 0.56
		var t := age - born
		if t <= 0.0: continue
		var side := -1.0 if j % 2 == 0 else 1.0
		var x := center + side * half * (0.05 + seed * 0.91) + sin(float(j) + t*4.0)*5.0
		var y := bounds.y - 3.0 - t * bounds.y * (0.36 + seed * 0.68)
		if y < 1.0 or absf(x-center) >= half-1.0: continue
		var alpha: float = fade * smoothstep(0.0, 0.07, t) * (1.0-smoothstep(0.22,0.78,t)) * (0.3+0.55*seed)
		var p := Vector2(x,y)
		draw_line(p+Vector2(0,2.0+seed*4.0), p, Color(glow,alpha*0.55), 1.4, true)
		draw_rect(Rect2(p,Vector2.ONE*(1.0+float(j%3)*0.35)),Color(pale,alpha))
