extends Node2D
## Original flame animation, separated from the first region's brazier.
const FLAME_ATLAS = preload("res://levels/02_dominio_do_eclipse/art/chama_original_5frames.png")
@export var fire_color := Color(1.0, 0.36, 0.10)
@export var strength := 1.0
var age := 0.0
func _ready() -> void:
	var flame := AnimatedSprite2D.new()
	flame.name = "ChamaOriginal"
	flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var frames := SpriteFrames.new()
	frames.set_animation_speed(&"default", 12.0)
	frames.set_animation_loop(&"default", true)
	for i in range(5):
		var frame_texture := AtlasTexture.new()
		frame_texture.atlas = FLAME_ATLAS
		frame_texture.region = Rect2(i * 32, 0, 32, 34)
		frames.add_frame(&"default", frame_texture)
	flame.sprite_frames = frames
	flame.centered = false
	flame.position = Vector2(-16, -33)
	flame.z_index = 1
	add_child(flame)
	flame.play(&"default")
	flame.frame = int(absf(global_position.x)) % 5
func _process(delta: float) -> void:
	age += delta
	queue_redraw()
func _draw() -> void:
	var flicker := 0.85 + sin(age * 7.0) * 0.10 + sin(age * 13.1) * 0.04
	for i in range(7, 0, -1):
		var c := Color(1.0, 0.38, 0.12, 0.022 * strength * flicker)
		draw_circle(Vector2(0, -12), float(i) * 5.0, c)
	# A few discreet embers above the actual flame, never replacing its sprite.
	for i in range(5):
		var f := fposmod(age * (0.28 + float(i % 3) * 0.04) + float(i) * 0.213, 1.0)
		var p := Vector2(sin(float(i) * 2.6 + f * 4.0) * 8.0, -17.0 - f * 32.0)
		var c := Color(1.0, 0.57, 0.18, sin(f * PI) * 0.50)
		draw_rect(Rect2(p.round(), Vector2.ONE), c)
