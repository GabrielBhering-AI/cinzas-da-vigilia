extends Node2D
@onready var enemy := get_parent() as Enemy
@onready var home: Vector2 = enemy.global_position
func _process(_delta: float) -> void:
	if is_instance_valid(enemy) and not enemy.is_dead and enemy.global_position.y > home.y + 160.0:
		enemy.global_position = home
		enemy.velocity = Vector2.ZERO
		if enemy.current_state != null:
			enemy.change_state(enemy.idle_state)
	queue_redraw()
func _draw() -> void:
	if not is_instance_valid(enemy) or enemy.is_dead:
		return
	var font := ThemeDB.fallback_font
	var caption := "Sentinela das Raízes"
	if get_tree().current_scene.scene_file_path.ends_with("08_torre.tscn"):
		caption = "Ídolo do Lamento"
	var width := font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
	draw_string(font,Vector2(-width*0.5,-107),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color(0.88,0.84,0.70))
	draw_rect(Rect2(-28,-102,56,4),Color(0.09,0.07,0.08))
	draw_rect(Rect2(-27,-101,54*clampf(enemy.health/enemy.max_health,0,1),2),Color(0.68,0.28,0.27))
