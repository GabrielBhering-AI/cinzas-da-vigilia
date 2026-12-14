extends Node2D
@export var switch_id: String = ""
@export var lever_name: String = "Alavanca"
@export var activation_text: String = "Voce ouviu uma porta se abrindo ao longe."
@onready var area: Area2D = $Area2D
@onready var prompt: Label = $Prompt
var active := false
var message_time := 0.0

func _ready() -> void:
	activation_text = {
		"hub_shrine":"Santuário Velado aberto no Bosque.",
		"crypt_heal":"Cripta do Vigia aberta nas Raízes.",
		"atalho_eclipse_17":"Atalho para o Baluarte aberto.",
		"atalho_eclipse_18":"Atalho para o Santuário da Forja aberto.",
		"atalho_eclipse_19":"Atalho para o Abismo da Vigília aberto.",
		"laser_eclipse_visto":"Caminho para o Arsenal aberto no Desfiladeiro."
	}.get(switch_id,activation_text)
	active = _is_active()
	prompt.hide()
	prompt.add_theme_constant_override("outline_size",3)
	prompt.add_theme_color_override("font_outline_color",Color("161018"))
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
	pass # The prompt already includes the interaction key.

func _on_exited(_body: Node2D) -> void:
	Messages.input_hint_changed.emit("")

func _on_interacted(player: Player) -> void:
	if active or player.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	if absf(player.global_position.x - global_position.x) > 28.0 or absf(player.global_position.y - global_position.y) > 38.0:
		return
	_set_active(true)
	SaveManager.persist_progress()
	Messages.input_hint_changed.emit("")
	prompt.show()
	prompt.text = activation_text
	message_time = 2.2
	if has_node("AudioStreamPlayer2D"):
		$AudioStreamPlayer2D.play()

func _process(delta: float) -> void:
	if prompt.visible:
		var screen_x := get_global_transform_with_canvas().origin.x
		prompt.position.x = clampf(-105,6-screen_x,264-screen_x)
	if message_time > 0.0:
		message_time = maxf(0.0, message_time - delta)
		if message_time <= 0.0:
			prompt.text = lever_name
	var p := get_tree().get_first_node_in_group("Player") as Player
	if is_instance_valid(p) and message_time <= 0.0:
		var near := absf(p.global_position.x - global_position.x) < 28.0 and absf(p.global_position.y - global_position.y) < 38.0
		prompt.visible = near
		prompt.text = (Preferences.display_text("[E] ") if near and not active else "") + ("Ativada" if active else lever_name)
	queue_redraw()

func _draw() -> void:
	var texture := preload("res://levels/01_terras_abandonadas/art/v72/lever_on.png") if active else preload("res://levels/01_terras_abandonadas/art/v72/lever_off.png")
	draw_texture(texture, Vector2(-16,-40))
