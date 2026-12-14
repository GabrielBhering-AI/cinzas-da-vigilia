extends Node2D

# Same orbiting energy and rising motes as the title screen, scaled to the orb.
var elapsed: float = 0.0
@onready var light: PointLight2D = get_parent().get_node("PointLight2D")
var original_energy: float = 1.0

func _ready() -> void:
	original_energy = light.energy
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	var memory_pulse := 0.0
	if Memories.remembrance_origin == get_parent() and Memories.remembrance_delay <= 0.0:
		memory_pulse = 0.5 + 0.5*sin(elapsed*3.2)
	light.energy = original_energy * (0.92 + 0.16 * sin(elapsed * 2.6) + 0.65*memory_pulse)
	queue_redraw()

func _draw() -> void:
	var center := Vector2(0.0, -28.0)
	var pulse: float = 0.5 + 0.5 * sin(elapsed * 2.6)
	for j in range(5):
		var radius: float = 20.0 + float(j) * 3.7
		draw_circle(center, radius, Color(0.93, 0.08, 1.0, (0.035 + pulse * 0.025) * (1.0 - float(j) / 5.0)))
	for j in range(3):
		var angle: float = elapsed * (1.7 + float(j) * 0.18) + float(j) * TAU / 3.0
		var radius: float = 17.5 + float(j) * 1.6
		draw_arc(center, radius, angle, angle + 0.85, 24, Color(0.98, 0.38, 1.0, 0.75), 1.2, true)
	for i in range(22):
		var f: float = float(i)
		var life: float = fposmod(elapsed * (0.28 + fmod(f, 5.0) * 0.045) + f * 0.618, 1.0)
		var fade: float = sin(life * PI)
		var p := center + Vector2(sin(f * 2.4 + life * 5.0) * (9.5 + life * 17.0), 8.0 - life * 63.0)
		draw_circle(p, 2.5, Color(0.8, 0.05, 1.0, fade * 0.19))
		draw_circle(p, 0.8 + fmod(f, 3.0) * 0.4, Color(1.0, 0.52, 1.0, fade * 0.9))

	# Additional crimson motes flow from this shrine toward the knight.
	if Memories.remembrance_origin == get_parent() and Memories.remembrance_delay <= 0.0 and is_instance_valid(Memories.remembrance_player):
		var id: int = Memories.remembrance_id
		var age: float = float(Memories.REMEMBRANCES[id][3])-Memories.remembrance_time
		for ring in range(2):
			var phase := fposmod(age*0.7+float(ring)*0.5,1.0)
			draw_arc(center,17.0+phase*26.0,0,TAU,40,Color(0.92,0.24,0.30,(1.0-phase)*0.55),1.0,true)
		var target: Vector2 = to_local(Memories.remembrance_player.global_position)-Vector2(0,18)
		for i in range(24):
			var u := fposmod(elapsed*0.48+float(i)*0.173,1.0)
			var a := sin(u*PI)*0.9
			var spot := center.lerp(target,u)+Vector2(sin(u*TAU+float(i))*8,cos(u*PI+float(i))*5)*sin(u*PI)
			draw_circle(spot,3.2,Color(0.85,0.17,0.24,a*0.24),true,-1,true)
			draw_circle(spot,1.05,Color(0.96,0.39,0.37,a),true,-1,true)
