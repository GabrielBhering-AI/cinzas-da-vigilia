extends Breakable
@export_enum("urn", "urn2", "barricade", "coffin") var prop_kind: String = "urn"
const ART := "res://levels/01_terras_abandonadas/art/v67/"
func _ready() -> void:
	super._ready()
	var s := $Sprite2D as Sprite2D
	s.texture = load(ART + prop_kind + ".png") as Texture2D
	s.region_enabled = false
	var h: float = 32.0 if prop_kind.begins_with("urn") else 37.0
	var factor: float = h / s.texture.get_height()
	s.scale = Vector2.ONE * factor
	s.position = Vector2(0, -h * 0.5)
	var w: float = s.texture.get_width() * factor * 0.76
	for shape_node in [$DamageArea/CollisionShape2D, $StaticBody2D/CollisionShape2D]:
		var r := RectangleShape2D.new()
		r.size = Vector2(w, h * 0.88)
		shape_node.shape = r
		shape_node.position = Vector2(0, -h * 0.44)


func break_object() -> void:
	if is_broken: return
	is_broken = true
	if hit_tween and hit_tween.is_running(): hit_tween.kill()
	if break_sound != null: AudioManager.play_world(break_sound, global_position)
	damage_area.set_deferred("monitorable", false)
	collision_shape.set_deferred("disabled", true)
	if solid_collision != null: solid_collision.set_deferred("disabled", true)
	var s := $Sprite2D as Sprite2D
	var debris: String = "wood_debris" if prop_kind == "barricade" else ("coffin_debris" if prop_kind == "coffin" else "shards")
	s.texture = load(ART + debris + ".png") as Texture2D
	var width: float = 49.0 if prop_kind == "coffin" else 35.0
	var factor: float = width / s.texture.get_width()
	s.scale = Vector2.ONE * factor
	s.position = Vector2(0, -s.texture.get_height() * factor * 0.5)
	s.modulate = Color.WHITE
	var fade := create_tween()
	fade.tween_interval(0.85)
	fade.tween_property(s, "modulate:a", 0.0, 0.8)
	fade.tween_callback(queue_free)
