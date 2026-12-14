extends Control
var player: Player

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(player):
		return
	var font := ThemeDB.fallback_font
	var width := float(player.max_heal_charges * 14 + 32)
	draw_rect(Rect2(-2, -1, width, 19), Color(0.07, 0.05, 0.10, 0.86))
	draw_rect(Rect2(-2, -1, width, 19), Color(0.49, 0.36, 0.23, 0.9), false, 1.0)
	for i in range(player.max_heal_charges):
		var x := float(i * 14 + 1)
		var filled := i < player.heal_charges
		var gold := Color("efba64") if filled else Color("49404d")
		draw_rect(Rect2(x + 3, 1, 5, 3), Color("917451") if filled else Color("4c4651"))
		draw_colored_polygon(PackedVector2Array([Vector2(x+3,4),Vector2(x+8,4),Vector2(x+10,7),Vector2(x+10,13),Vector2(x+8,15),Vector2(x+3,15),Vector2(x+1,13),Vector2(x+1,7)]), gold)
		draw_rect(Rect2(x+3,7,5,6), Color("ffdf91") if filled else Color("29232f"))
	var label := "F %d" % player.heal_charges
	draw_string(font, Vector2(player.max_heal_charges * 14 + 2, 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("eadac0"))
	if player.heal_casting:
		draw_rect(Rect2(0, 20, width-4, 3), Color("3c2d33"))
		draw_rect(Rect2(0, 20, (width-4) * player.heal_progress, 3), Color("efba64"))
