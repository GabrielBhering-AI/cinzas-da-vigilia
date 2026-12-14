extends Node2D
## Interaction avoids immediately returning through the entry portal.
@export var destination: String = ""
@export var arrival_marker: String = "PlayerSpawn"
@export var required_ability: String = ""
@export var required_switch: String = ""
@export var destination_label: String = ""
@export var blocked_label: String = ""
@export var boundary: bool = false
@export var fade_direction: String = "right"
@onready var prompt: Label = $Prompt
var busy: bool = false
var message_time: float = 0.0

func _ready() -> void:
	Messages.player_interacted.connect(_on_interacted)
	prompt.text = destination_label
	prompt.hide()
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 9)

func _near(p: Player) -> bool:
	return absf(p.global_position.x - global_position.x) < 33.0 and absf(p.global_position.y - global_position.y) < 40.0

func _locked(p: Player) -> bool:
	if not required_ability.is_empty() and not p.has_ability(required_ability):
		return true
	return not required_switch.is_empty() and not bool(SaveManager.persistent_data.get("switch:" + required_switch, false))

func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p):
		prompt.hide()
		return
	if message_time > 0.0:
		return
	prompt.visible = _near(p)
	if prompt.visible:
		prompt.text = "[E] " + destination_label
		if _locked(p):
			prompt.text += "\n" + blocked_label

func _on_interacted(p: Player) -> void:
	if busy or not is_instance_valid(p) or p.hp <= 0.0 or not _near(p) or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if _locked(p):
		prompt.show()
		prompt.text = blocked_label
		message_time = 2.0
		return
	if boundary:
		prompt.show()
		prompt.text = "Fim da primeira região\nProfundezas em construção"
		message_time = 5.0
		return
	busy = true
	SceneManager.transition_scene(destination, arrival_marker, Vector2.ZERO, fade_direction)
	busy = false
