extends Area2D
@export var damage: float = 2.0
@export var brambles: bool = false
const SPIKES := preload("res://levels/01_terras_abandonadas/art/v67/spikes.png")
const BRAMBLE := preload("res://levels/01_terras_abandonadas/art/v67/bramble.png")
func _ready() -> void:
	var tex := BRAMBLE if brambles else SPIKES
	var w: float = 37.0 if brambles else 32.0
	var s := $Sprite2D as Sprite2D
	s.texture = tex
	s.scale = Vector2.ONE * w / tex.get_width()
	var h: float = tex.get_height() * s.scale.y
	s.position.y = -h * 0.5
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w * 0.85, h * 0.66)
	$CollisionShape2D.shape = rect
	$CollisionShape2D.position.y = -h * 0.40
func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is Player:
			body.take_damage(damage, global_position)
