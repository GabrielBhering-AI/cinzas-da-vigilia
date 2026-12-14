extends Node2D
# Laboratorio isolado: nenhum arquivo da campanha e modificado.
var camera: Camera2D
var player: Player
var elapsed: float = 0.0
func _ready() -> void:
	for attempt in range(90):
		player = get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(player):
			break
		await get_tree().process_frame
	if not is_instance_valid(player):
		return
	player.global_position = $PlayerSpawn.global_position
	player.velocity = Vector2.ZERO
	camera = player.get_node_or_null("Camera2D") as Camera2D
	if is_instance_valid(camera):
		camera.zoom = Vector2(0.75, 0.75)
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 960
		camera.limit_bottom = 360
		camera.enabled = true
		camera.make_current()
		camera.reset_smoothing()
func _physics_process(_delta: float) -> void:
	if is_instance_valid(player) and player.hp > 0.0 and player.global_position.y > 420.0:
		player.global_position = $PlayerSpawn.global_position
		player.velocity = Vector2.ZERO
func _process(delta: float) -> void:
	elapsed += delta
	if is_instance_valid(camera):
		var visible_width := get_viewport().get_visible_rect().size.x / camera.zoom.x
		var scroll := clampf(camera.get_screen_center_position().x - visible_width * 0.5, 0.0, maxf(0.0, 960.0 - visible_width))
		for layer in $BackgroundLayers.get_children():
			layer.position.x = scroll * (1.0 - float(layer.get_meta("factor", 0.5)))
	for light in $Lights.get_children():
		light.modulate.a = 0.55 + 0.07 * sin(elapsed * 3.0 + float(light.get_index()) * 1.8)
	queue_redraw()
func _draw() -> void:
	for i in range(38):
		var x := fposmod(float(i * 131 + 19) + elapsed * (2.0 + float(i % 4)), 960.0)
		var y := fposmod(float(i * 53) - elapsed * (3.0 + float(i % 3)), 360.0)
		draw_rect(Rect2(x, y, 0.65, 0.65), Color(0.95, 0.47, 0.26, 0.35))
func _exit_tree() -> void:
	if is_instance_valid(camera):
		camera.zoom = Vector2.ONE
