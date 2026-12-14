extends StaticBody2D
@export var height: float = 262.0
@export var engage_x: float = 260.0
var closed := false
var shape_node: CollisionShape2D
func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	z_index = 6
	shape_node = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, height)
	shape_node.shape = rect
	shape_node.position = Vector2(0,-height/2.0)
	shape_node.disabled = true
	add_child(shape_node)
func _physics_process(_delta: float) -> void:
	var boss = get_parent().get_node_or_null("Guardiao")
	var player = get_tree().get_first_node_in_group("Player")
	var next: bool = is_instance_valid(boss) and not boss.is_dead and is_instance_valid(player) and player.hp > 0.0 and (closed or player.global_position.x >= engage_x)
	if next != closed:
		closed = next
		shape_node.set_deferred("disabled", not closed)
	if closed or next != closed: queue_redraw()
	else: queue_redraw()
func _draw() -> void:
	if not closed: return
	for i in range(4):
		draw_rect(Rect2(-3-i*2,-height,6+i*4,height),Color(1,0.35,0.08,0.05))
	draw_line(Vector2(0,-height),Vector2.ZERO,Color(1,0.55,0.16,0.95),2)
	for i in range(int(height/16)):
		var y := -height + fposmod(i*16.0-Time.get_ticks_msec()*0.025,height)
		draw_circle(Vector2(sin(y*0.15)*3,y),1.3,Color(1,0.7,0.27))
