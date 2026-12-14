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
var eclipse_gate: Sprite2D

func _ready() -> void:
	Messages.player_interacted.connect(_on_interacted)
	prompt.text = destination_label
	prompt.hide()
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_outline_color",Color("161018"))
	prompt.add_theme_constant_override("outline_size",3)
	gate_amount = 1.0 if _switch_locked() else 0.0
	if get_parent().scene_file_path.contains("/02_dominio_do_eclipse/") and (required_switch.begins_with("atalho_") or required_switch == "laser_eclipse_visto"):
		eclipse_gate = Sprite2D.new()
		eclipse_gate.texture = preload("res://levels/01_terras_abandonadas/art/v72/gate.png")
		eclipse_gate.centered = false
		eclipse_gate.position = Vector2(-28,-84)
		eclipse_gate.scale = Vector2(56.0/64.0,84.0/96.0)
		eclipse_gate.region_enabled = true
		eclipse_gate.z_index = 1
		add_child(eclipse_gate)
		_update_eclipse_gate()
	queue_redraw()

func _near(p: Player) -> bool:
	return absf(p.global_position.x - global_position.x) < 33.0 and absf(p.global_position.y - global_position.y) < 40.0

func _switch_locked() -> bool:
	if required_switch == "morph_tunnel_seen":
		var p := get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(p) and p.has_ability("morph_roll"): return false
	return not required_switch.is_empty() and not bool(SaveManager.persistent_data.get("switch:" + required_switch, false))

func _locked(p: Player) -> bool:
	if not required_ability.is_empty() and not p.has_ability(required_ability):
		return true
	return _switch_locked()

func _blocked_message() -> String:
	if _switch_locked():
		match required_switch:
			"hub_shrine": return "Procure a alavanca nas Ruínas da Sentinela."
			"crypt_heal": return "Procure a alavanca no Jardim Esquecido."
			"atalho_eclipse_17": return "Abra pelo Reservatório Esquecido."
			"atalho_eclipse_18": return "Abra pelo Arsenal do Carrasco."
			"atalho_eclipse_19": return "Abra pelo Ossuário Profundo."
			"malgar_eclipse": return "Derrote Malgar na Forja do Rei Demônio."
			"morph_tunnel_seen","laser_eclipse_visto": return blocked_label
			_: return "Acione a alavanca desta passagem."
	match required_ability:
		"dash": return "Você precisa da Investida."
		"double_jump": return "Você precisa do Salto Duplo."
		"morph_roll": return "Obtenha a Forma Esférica na Câmara do Selo."
		"dash_upgrade": return "Recolha a Investida Sombria na arena de Malgar."
	return "Busque outra entrada."

func _update_eclipse_gate() -> void:
	if is_instance_valid(eclipse_gate):
		eclipse_gate.visible = gate_amount > 0.001
		eclipse_gate.region_rect = Rect2(0,96.0*(1.0-gate_amount),64,96.0*gate_amount)

func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	var previous_gate := gate_amount
	gate_amount = move_toward(gate_amount, 1.0 if _switch_locked() else 0.0, delta * 1.6)
	if not is_equal_approx(previous_gate, gate_amount):
		_update_eclipse_gate()
		queue_redraw()
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p):
		prompt.hide()
		return
	var screen := get_global_transform_with_canvas().origin
	prompt.position.x = clampf(-prompt.size.x*0.5,6-screen.x,474-screen.x-prompt.size.x)
	prompt.position.y = maxf(-94.0,8.0-screen.y)
	if message_time > 0.0:
		return
	prompt.visible = _near(p)
	if prompt.visible:
		prompt.text = _blocked_message() if _locked(p) else Preferences.display_text("[E] ") + destination_label

func _on_interacted(p: Player) -> void:
	if busy or not is_instance_valid(p) or p.hp <= 0.0 or not _near(p) or SceneManager.is_transitioning or SaveManager.is_loading:
		return
	if _locked(p):
		prompt.show()
		prompt.text = _blocked_message()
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
	if is_instance_valid(eclipse_gate): return
	if scene_file_path.contains("/02_dominio_do_eclipse/") and not (required_switch.begins_with("atalho_") or required_switch == "laser_eclipse_visto"): return
	if get_tree().current_scene != null and get_tree().current_scene.scene_file_path.contains("/02_dominio_do_eclipse/") and not (required_switch.begins_with("atalho_") or required_switch == "laser_eclipse_visto"): return
	var texture := preload("res://levels/01_terras_abandonadas/art/v72/gate.png")
	var height := 84.0 * gate_amount
	# The lower edge rises into the masonry frame, instead of shrinking in place.
	draw_texture_rect_region(texture, Rect2(-28,-84,56,height), Rect2(0,96.0 * (1.0-gate_amount),64,96.0*gate_amount))
