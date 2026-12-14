extends "res://levels/01_terras_abandonadas/region_door.gd"

@export var passage := ""
@export_enum("Seal", "Return", "Inner") var side := 0
var revealed := false
var clock := 0.0
var burst := 0.0

func _ready() -> void:
	super._ready()
	revealed = side == 2 or bool(SaveManager.persistent_data.get(("passage:" if side == 0 else "switch:") + passage, false))
	if side == 1 and not revealed: hide()
	prompt.add_theme_font_override("font",preload("res://general/fonts/alagard.ttf"))
	prompt.add_theme_font_size_override("font_size",12)
	queue_redraw()

func _process(delta: float) -> void:
	if not visible: return
	clock += delta
	burst = maxf(0.0,burst-delta)
	super._process(delta)
	if not revealed:
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p) and p.hp > 0 and not SceneManager.is_transitioning:
			var d := global_position - p.global_position
			prompt.visible = absf(d.x) < 50 and absf(d.y) < 42
			prompt.text = Preferences.display_text("[X] Romper o selo")
			if absf(d.x) <= 54 and absf(d.y) <= 34 and p.attack_area.monitoring and (absf(d.x) < 12 or p.sprite.flip_h == (d.x < 0)):
				revealed = true
				SaveManager.persistent_data["passage:"+passage] = true
				SaveManager.persist_progress()
				burst = 0.85
				AudioManager.play_world(preload("res://audio/audios/door_switch.wav"),global_position)
	queue_redraw()

func _on_interacted(p: Player) -> void:
	if visible and revealed:
		super._on_interacted(p)

func _draw() -> void:
	if not visible: return
	var gold := Color("ffcf76") if passage == "ecos" else Color("8cf6f0")
	if revealed:
		super._draw()
		# Stylized cracks and a small constellation survive on the arch.
		for i in range(7):
			var center := Vector2(cos(i*PI/6.0)*32,-48-sin(i*PI/6.0)*32)
			draw_circle(center,3,Color(gold,0.12))
			draw_circle(center,1,Color(gold,0.8+0.2*sin(clock*2+i)))
		if burst > 0:
			for i in range(24):
				var age := (1.0-burst/0.85)
				var pos := Vector2(0,-38)+Vector2.from_angle(i*2.4)*age*(26+i*2)+Vector2(0,42*age*age)
				draw_rect(Rect2(pos,Vector2(2,3)),Color(gold,burst))
		return
	var crack := PackedVector2Array([Vector2(-7,-64),Vector2(1,-48),Vector2(-4,-37),Vector2(6,-31),Vector2(0,-21),Vector2(9,-6)])
	draw_polyline(crack,Color("16131e"),5)
	draw_polyline(crack,Color(gold,0.65+0.3*sin(clock*3)),1.4)
	draw_polyline(PackedVector2Array([Vector2(-16,-30),Vector2(-11,-38),crack[2],Vector2(12,-53)]),Color(gold,0.6),1)
	for i in range(8):
		var pos := Vector2(15*sin(i*7+clock),-12-fposmod(i*23+clock*13,59))
		draw_circle(pos,3,Color(gold,0.1))
		draw_circle(pos,1,Color(gold,0.75))
