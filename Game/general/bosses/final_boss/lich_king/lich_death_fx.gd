extends Node2D
## V55: deterministic visual-only ashes, spectral threads and residual glow.
var age := 0.0
var mode := 0
var facing := 1.0
var intensity := 0.0
var dissolve_start := 4.6
var total_duration := 11.0

func _ready() -> void:
	z_index = 7
	hide()

func set_exhaustion(t: float, side: float, duration: float = 7.0) -> void:
	mode = 1
	age = t
	facing = side
	intensity = smoothstep(0.0, 1.2, t) * lerpf(1.0, 0.28, smoothstep(1.5, duration, t))
	show()
	queue_redraw()

func set_dissolve(t: float, side: float, start: float = 4.6, duration: float = 11.0) -> void:
	mode = 2
	dissolve_start = start
	total_duration = duration
	age = t
	facing = side
	intensity = lerpf(0.28, 1.0, smoothstep(dissolve_start - 1.0, dissolve_start + 0.8, t))
	show()
	queue_redraw()

func clear() -> void:
	mode = 0
	hide()
	queue_redraw()

func _draw() -> void:
	if mode == 0: return
	var center := Vector2(0.0, -48.0 if mode == 1 else -20.0)
	var fade: float = 1.0 - smoothstep(total_duration-2.0, total_duration, age) if mode == 2 else 1.0
	# Receding blood magic; do not flash the whole screen or obscure the player.
	var glow := (0.12 + 0.07*sin(age*6.0)) * intensity * fade
	for j in range(5):
		draw_circle(center, 12.0 + j*5.0, Color(0.48, 0.12, 0.24, glow*(1.0-float(j)/5.0)*0.32))
	var count := 32 if mode == 1 else 110
	for i in range(count):
		var r := fposmod(float(i)*0.61803399,1.0)
		var q := fposmod(float(i)*0.38196601 + 0.21,1.0)
		var delay := dissolve_start - 0.9 + (float(i%23)/23.0)*3.65
		var life := 1.8 + q*1.8
		var local := age-delay
		if mode == 1:
			local = fposmod(age+float(i)*0.139,life)
		elif local < 0.0 or local >= life:
			continue
		var p := clampf(local/life,0.0,1.0)
		var alpha := sin(p*PI)*fade*intensity
		var origin := Vector2((r-.5)*(68.0 if mode == 1 else 88.0),-8.0-q*(96.0 if mode == 1 else 36.0))
		var pos := origin + Vector2(sin(float(i)*2.7+local*2.0)*10.0 + facing*(q-.35)*p*38.0,-p*(35.0+q*70.0))
		var color := Color(0.86,0.43,0.48,alpha*0.85) if i%4 == 0 else Color(0.63,0.57,0.70,alpha*0.62)
		var size := 1.0 + float(i%3)*0.6
		draw_rect(Rect2(pos,Vector2.ONE*size), color)
		if i%5 == 0:
			draw_line(pos+Vector2(0,6.0+q*5.0),pos,Color(0.77,0.29,0.42,alpha*0.35),1.0,true)
