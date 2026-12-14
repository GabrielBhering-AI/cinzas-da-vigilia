extends Node2D
@export var switch_id: String = ""
@export var lever_name: String = "Alavanca"
@export var activation_text: String = "Voce ouviu uma porta se abrindo ao longe."
@onready var area: Area2D = $Area2D
@onready var prompt: Label = $Prompt
var active := false
var message_time := 0.0

func _ready() -> void:
	active = _is_active()
	prompt.hide()
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	area.body_entered.connect(_on_entered)
	area.body_exited.connect(_on_exited)
	Messages.player_interacted.connect(_on_interacted)
	queue_redraw()

func _is_active() -> bool:
	return bool(SaveManager.persistent_data.get("switch:" + switch_id, false))

func _set_active(value: bool) -> void:
	SaveManager.persistent_data["switch:" + switch_id] = value
	active = value
	queue_redraw()

func _on_entered(_body: Node2D) -> void:
	Messages.input_hint_changed.emit("interact")

func _on_exited(_body: Node2D) -> void:
	Messages.input_hint_changed.emit("")

func _on_interacted(player: Player) -> void:
	if active or player.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	if absf(player.global_position.x - global_position.x) > 28.0 or absf(player.global_position.y - global_position.y) > 38.0:
		return
	_set_active(true)
	prompt.show()
	prompt.text = activation_text
	message_time = 2.2
	if has_node("AudioStreamPlayer2D"):
		$AudioStreamPlayer2D.play()

func _process(delta: float) -> void:
	if message_time > 0.0:
		message_time = maxf(0.0, message_time - delta)
		if message_time <= 0.0:
			prompt.text = lever_name
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and message_time <= 0.0:
		var near := absf(p.global_position.x - global_position.x) < 28.0 and absf(p.global_position.y - global_position.y) < 38.0
		prompt.visible = near
		prompt.text = ("[E] " if near and not active else "") + ("Ativada" if active else lever_name)
	queue_redraw()

func _draw() -> void:
	var base := Color(0.18, 0.16, 0.16, 1)
	var accent := Color(0.82, 0.67, 0.28, 1) if active else Color(0.48, 0.46, 0.42, 1)
	draw_rect(Rect2(-10, -6, 20, 12), base)
	draw_rect(Rect2(-2, -28, 4, 24), accent)
	var tip = PackedVector2Array([Vector2(-7,-28), Vector2(7,-28), Vector2(0,-38)])
	draw_colored_polygon(tip, accent)
	if active:
		for i in range(4):
			draw_circle(Vector2(0, -34), 10 + i * 4, Color(0.9, 0.75, 0.35, 0.05))
