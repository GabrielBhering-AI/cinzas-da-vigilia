extends Node
@export var start_at_ultimate := false
func _ready() -> void:
	get_parent().lich_phase_ready.connect(_on_lich_ready)
func _on_lich_ready(_point: Vector2) -> void:
	var boss = get_parent().get_node_or_null("LichKing")
	if boss == null: return
	boss.hp = boss.max_hp * (boss.ultimate_threshold if start_at_ultimate else boss.STAGE_3_THRESHOLD)
	boss.health_bar.value = boss.hp
