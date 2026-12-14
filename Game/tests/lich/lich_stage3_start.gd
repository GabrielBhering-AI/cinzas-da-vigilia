extends Node
@export var start_at_ultimate := false
func _ready() -> void:
	get_parent().lich_phase_ready.connect(_on_lich_ready)
func _on_lich_ready(_point: Vector2) -> void:
	var boss = get_parent().get_node_or_null("LichKing")
	if boss == null: return
	boss.hp = 0.0 if start_at_ultimate else boss.max_hp * boss.STAGE_3_THRESHOLD
	if start_at_ultimate:
		boss.announced_stage = 3
		boss.visual_phase = 3
		boss.rage_announced = true
	boss.health_bar.value = boss.hp
