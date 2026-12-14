extends "res://levels/01_terras_abandonadas/region_room.gd"

var clock := 0.0
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	var center: Vector2 = $Shortcut.position + Vector2(0,-94)
	var light := Color("fbd685") if $Shortcut.switch_id=="ecos" else Color("88f4e6")
	var open: bool = $Shortcut.active
	for r in [23,28,40]:
		draw_arc(center,r,0,TAU,48,Color(light,0.38 if open else 0.13),1.0,true)
	for i in range(12):
		var dir := Vector2.from_angle(TAU*i/12+clock*0.12)
		draw_line(center+dir*30, center+dir*(44 if i%3==0 else 35), Color(light,0.55),1)
	for i in range(36):
		var x := fposmod(i*145+sin(clock+i)*12,$LevelBounds.width)
		var y: float = $Shortcut.position.y - fposmod(i*71 + clock*(7+i%7),200)
		var a := sin(i+clock)*0.18+0.28
		draw_rect(Rect2(x,y,1,2),Color(light,a))
	var shard := PackedVector2Array([center+Vector2(0,-17),center+Vector2(7,0),center+Vector2(0,17),center+Vector2(-7,0)])
	draw_colored_polygon(shard,Color(light,0.75 if open else 0.22))
	if open:
		for side in [-1,1]:
			for i in range(9):
				draw_circle(center + Vector2(side*(51+i*12),sin(clock*2.0+i*0.6)*3),1.2,Color(light,0.85))
