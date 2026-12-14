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
var gate_amount: float = 0.0

func _ready() -> void:
	Messages.player_interacted.connect(_on_interacted)
	prompt.text = destination_label
	prompt.hide()
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 9)
	gate_amount = 1.0 if _switch_locked() else 0.0
	queue_redraw()

func _near(p: Player) -> bool:
	return absf(p.global_position.x - global_position.x) < 33.0 and absf(p.global_position.y - global_position.y) < 40.0

func _switch_locked() -> bool:
	return not required_switch.is_empty() and not bool(SaveManager.persistent_data.get("switch:" + required_switch, false))

func _locked(p: Player) -> bool:
	if not required_ability.is_empty() and not p.has_ability(required_ability):
		return true
	return _switch_locked()

func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	var previous_gate := gate_amount
	gate_amount = move_toward(gate_amount, 1.0 if _switch_locked() else 0.0, delta * 1.6)
	if not is_equal_approx(previous_gate, gate_amount): queue_redraw()
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p):
		prompt.hide()
		return
	if message_time > 0.0:
		return
	prompt.visible = _near(p)
	if prompt.visible:
		prompt.text = "Bloqueada." if _locked(p) else "[E] " + destination_label

func _on_interacted(p: Player) -> void:
	if busy or not is_instance_valid(p) or p.hp <= 0.0 or not _near(p) or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if _locked(p):
		prompt.show()
		prompt.text = "Bloqueada."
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

func _draw() -> void:
	var doorway := preload("res://levels/01_terras_abandonadas/art/v72/stone_door.png")
	if not has_node("DoorArt"):
		draw_texture(doorway, Vector2(-48, -96))
	if gate_amount <= 0.001: return
	var texture := preload("res://levels/01_terras_abandonadas/art/v72/gate.png")
	var height := 84.0 * gate_amount
	# The lower edge rises into the masonry frame, instead of shrinking in place.
	draw_texture_rect_region(texture, Rect2(-28,-84,56,height), Rect2(0,96.0 * (1.0-gate_amount),64,96.0*gate_amount))
