extends CanvasLayer
@export var hp_animation_speed: float = 25.0
@onready var player: Player = get_parent() as Player
var heal_hud: Control
func _ready() -> void:
	if player == null:
		return
	heal_hud = preload("res://00_global/player_hud/heal_hud.gd").new()
	heal_hud.player = player
	$Control.add_child(heal_hud)
	heal_hud.position = Vector2(4, 3)
	heal_hud.scale = Vector2(0.58, 0.58)
	heal_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heal_hud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
