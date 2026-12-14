extends "res://general/enemies/eclipse/eclipse_enemy.gd"
func _ready() -> void:
	guardian_fx_enabled = false
	super._ready()
func _guardian_attack_choice(_diff: Vector2, _clear_path: bool) -> String:
	return ""
func _draw() -> void:
	if is_dead or not engaged: return
	draw_rect(Rect2(-47,-103,94,5),Color("24151c"))
	draw_rect(Rect2(-46,-102,92*health/max_health,3),Color("bf455b"))
	draw_string(FONT,Vector2(-50,-109),"Guardião do Selo",HORIZONTAL_ALIGNMENT_CENTER,100,9,Color("f1c889"))
# Visual-only preview: the player cannot kill the subject of the demonstration.
func _on_damage_taken(_hit: AttackArea) -> void:
	pass
