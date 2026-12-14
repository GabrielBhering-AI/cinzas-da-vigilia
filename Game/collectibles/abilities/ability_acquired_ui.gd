class_name AbilityAcquiredUI extends CanvasLayer

signal interface_closed

@export_category("Assets")
@export var icon_sheet: Texture2D
@export var ui_font: Font

@export_category("Animation")
@export var icon_animation_fps: float = 5.0
@export var fade_in_duration: float = 0.4
@export var fade_out_duration: float = 0.25
@export var close_delay: float = 0.65
@export var continue_action: String = "action"

@export_category("Colors")
@export_range(0.0, 1.0) var backdrop_alpha: float = 0.82
@export var panel_color: Color = Color("10191c")
@export var accent_gold: Color = Color("cfa96b")
@export var accent_cyan: Color = Color("48ddc8")
@export var upgrade_accent: Color = Color("ff873b")
@export var forge_accent: Color = Color("ff632b")
@export var text_main: Color = Color("f2dcb8")
@export var text_soft: Color = Color("d8d1c3")

# Layout em pixels logicos, ajustado ao viewport automaticamente.
const DESIGN_SIZE := Vector2(420.0, 240.0)
const FRAME_SIZE: int = 64
const FRAMES_PER_ICON: int = 5
const ICON_CENTER := Vector2(210.0, 70.0)

const ABILITIES := {
	"dash": {
		"row": 0, "title": "INVESTIDA",
		"description": "Avance rapidamente e atravesse distâncias antes impossíveis, no chão ou no ar.",
		"action": "dash", "usage": "No chão ou no ar"
	},
	"dash_upgrade": {
		"row": 0, "title": "INVESTIDA SOMBRIA",
		"description": "Atravesse inimigos e barreiras de luz carmesim durante a investida sombria.",
		"action": "dash", "usage": "Use a Investida Sombria para atravessar os raios."
	},
	"double_jump": {
		"row": 1, "title": "SALTO DUPLO",
		"description": "Realize um segundo salto enquanto estiver no ar e alcance lugares antes inacessíveis.",
		"action": "jump", "usage": "Enquanto estiver no ar"
	},
	"double_jump_upgrade": {
		"row": 1, "title": "SALTO DUPLO APRIMORADO",
		"description": "Aumenta a altura do segundo salto, permitindo alcançar plataformas mais elevadas.",
		"action": "jump", "usage": "Enquanto estiver no ar"
	},
	"morph_roll": {
		"row": 3, "title": "ROLAMENTO",
		"description": "Transforme-se em uma esfera para atravessar passagens estreitas e explorar caminhos ocultos.",
		"action": "morph_roll", "usage": "Transformar ou retornar"
	}
}

var root_control: Control
var backdrop: ColorRect
var popup: Panel
var ornaments: Control
var header_label: Label
var ability_title: Label
var description_label: Label
var key_hint_label: Label
var continue_label: Label
var icon: TextureRect
var icon_atlas: AtlasTexture
var content_nodes: Array[Control] = []
var pending_abilities: Array[String] = []
var active: bool = false
var closing: bool = false
var can_close: bool = false
var owns_pause: bool = false
var previous_pause: bool = false
var elapsed_time: float = 0.0
var reveal: float = 0.0
var current_row: int = 0
var current_frame: int = -1
var motion_tween: Tween
var current_is_upgrade: bool = false
var current_is_forge: bool = false
var current_accent: Color
var shadow_icon_material: ShaderMaterial
var forge_icon_material: ShaderMaterial


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("AbilityAcquiredUI")
	current_accent = accent_cyan
	shadow_icon_material = AbilityPickup.make_shadow_icon_material()
	forge_icon_material = AbilityPickup.make_forge_icon_material()
	build_interface()
	root_control.hide()
	root_control.resized.connect(layout_popup)
	layout_popup()
	if icon_sheet == null:
		push_warning("AbilityAcquiredUI: atribua a spritesheet no Inspetor.")
	elif icon_sheet.get_size() != Vector2(320.0, 320.0):
		push_warning("AbilityAcquiredUI: a textura esperada possui 320 x 320 pixels.")


func build_interface() -> void:
	root_control = Control.new()
	root_control.name = "GeneratedInterface"
	add_child(root_control)
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_STOP

	backdrop = ColorRect.new()
	root_control.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.025, 0.035, 0.045, backdrop_alpha)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP

	popup = Panel.new()
	root_control.add_child(popup)
	popup.size = DESIGN_SIZE
	popup.pivot_offset = DESIGN_SIZE * 0.5
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	style.border_color = accent_gold
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	popup.add_theme_stylebox_override("panel", style)

	# Camada decorativa atras dos textos e do simbolo.
	ornaments = Control.new()
	popup.add_child(ornaments)
	ornaments.size = DESIGN_SIZE
	ornaments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornaments.draw.connect(draw_ornaments)

	header_label = make_label("NOVA HABILIDADE ADQUIRIDA", Rect2(24, 12, 372, 18), 11, accent_gold)

	icon = TextureRect.new()
	popup.add_child(icon)
	icon.position = ICON_CENTER - Vector2(36, 36)
	icon.size = Vector2(72, 72)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_atlas = AtlasTexture.new()
	icon_atlas.atlas = icon_sheet
	icon_atlas.region = Rect2(0, 0, FRAME_SIZE, FRAME_SIZE)
	icon_atlas.filter_clip = true
	if icon_sheet != null:
		icon.texture = icon_atlas

	ability_title = make_label("", Rect2(20, 109, 380, 28), 22, text_main)
	description_label = make_label("", Rect2(42, 147, 336, 36), 12, text_soft)
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	key_hint_label = make_label("", Rect2(30, 184, 360, 31), 11, accent_cyan)
	key_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	continue_label = make_label("", Rect2(32, 217, 356, 16), 10, accent_gold)

	content_nodes = [header_label, icon, ability_title, description_label, key_hint_label, continue_label]


func make_label(value: String, rect: Rect2, font_size: int, font_color: Color) -> Label:
	var label := Label.new()
	popup.add_child(label)
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", font_color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_font_size_override("font_size", font_size)
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	return label


func layout_popup() -> void:
	if popup == null or root_control == null:
		return
	var available: Vector2 = root_control.size - Vector2(16, 12)
	var fit: float = maxf(0.05, minf(available.x / DESIGN_SIZE.x, available.y / DESIGN_SIZE.y))
	var reveal_scale: float = lerpf(0.96, 1.0, reveal)
	popup.scale = Vector2.ONE * fit * reveal_scale
	# O pivo central garante que a escala nao desloque o painel.
	popup.position = (root_control.size - DESIGN_SIZE) * 0.5 + Vector2(0, (1.0 - reveal) * 5.0 * fit)


# =====================================
# DECORACAO: MOLDURA, SIGILO E PARTICULAS
# =====================================

func draw_ornaments() -> void:
	var gold_dim := Color(accent_gold, 0.28)
	var cyan_dim := Color(current_accent, 0.28)
	ornaments.draw_rect(Rect2(5, 5, 410, 230), gold_dim, false, 1.0)
	# Detalhes nos quatro cantos da moldura.
	for corner in [Vector2(8, 8), Vector2(412, 8), Vector2(8, 232), Vector2(412, 232)]:
		var inward := Vector2(1.0 if corner.x < 210.0 else -1.0, 1.0 if corner.y < 120.0 else -1.0)
		ornaments.draw_line(corner, corner + Vector2(15.0 * inward.x, 0), accent_gold, 1.0)
		ornaments.draw_line(corner, corner + Vector2(0, 15.0 * inward.y), accent_gold, 1.0)
		draw_diamond(corner, 2.5, accent_gold)

	# Pequenos ornamentos junto ao cabecalho.
	draw_diamond(Vector2(64, 21), 2.0, accent_gold)
	draw_diamond(Vector2(356, 21), 2.0, accent_gold)

	if current_is_forge:
		draw_forge_ornaments()
	elif current_is_upgrade:
		draw_shadow_ornaments()

	# Aura suave, desenhada em camadas, sem depender do glow global.
	var pulse: float = 1.0 + sin(elapsed_time * 2.0) * 0.035
	for i in range(10):
		var radius: float = (49.0 - i * 2.8) * pulse
		ornaments.draw_circle(ICON_CENTER, radius, Color(current_accent, 0.014))
	ornaments.draw_arc(ICON_CENTER, 34.0, 0.0, TAU, 64, gold_dim, 1.0, true)
	ornaments.draw_arc(ICON_CENTER, 29.0, 0.0, TAU, 64, cyan_dim, 1.0, true)
	for i in range(2):
		var angle: float = elapsed_time * 0.55 + i * PI
		ornaments.draw_arc(ICON_CENTER, 37.0, angle, angle + 1.45, 32, Color(current_accent, 0.8), 1.0, true)
		var reverse_angle: float = -elapsed_time * 0.30 + i * PI
		ornaments.draw_arc(ICON_CENTER, 40.0, reverse_angle, reverse_angle + 0.65, 24, Color(accent_gold, 0.75), 1.0, true)
	for i in range(4):
		var angle: float = float(i) * PI * 0.5
		var point: Vector2 = ICON_CENTER + Vector2.from_angle(angle) * 35.0
		draw_diamond(point, 3.0, accent_gold)
	for i in range(12):
		var angle: float = float(i) * TAU / 12.0 + elapsed_time * 0.35
		var radius: float = 39.0 + sin(elapsed_time * 1.4 + i) * 5.0
		var point: Vector2 = (ICON_CENTER + Vector2.from_angle(angle) * radius).round()
		var particle_color: Color = accent_gold if i % 3 == 0 else current_accent
		particle_color.a = 0.25 + (sin(elapsed_time * 2.5 + i) + 1.0) * 0.32
		ornaments.draw_rect(Rect2(point, Vector2.ONE * (2.0 if i % 3 == 0 else 1.0)), particle_color)

	# Separador dourado e moldura discreta para os comandos.
	ornaments.draw_line(Vector2(62, 141), Vector2(200, 141), gold_dim, 1.0)
	ornaments.draw_line(Vector2(220, 141), Vector2(358, 141), gold_dim, 1.0)
	draw_diamond(Vector2(210, 141), 3.0, accent_gold)
	ornaments.draw_rect(Rect2(38, 188, 344, 23), Color(current_accent, 0.045))
	ornaments.draw_rect(Rect2(38, 188, 344, 23), cyan_dim, false, 1.0)


func draw_shadow_ornaments() -> void:
	# Silhueta escura no centro, atras do icone e dos aneis.
	for i in range(7):
		ornaments.draw_circle(ICON_CENTER, 39.0 - float(i) * 3.2, Color(0.015, 0.008, 0.008, 0.19))
	for i in range(3):
		var angle: float = -elapsed_time * 0.9 + float(i) * TAU / 3.0
		ornaments.draw_arc(ICON_CENTER, 25.0, angle, angle + 1.4, 28, Color(0.025, 0.012, 0.01, 0.95), 5.0, true)
		ornaments.draw_arc(ICON_CENTER, 27.0, angle + 0.15, angle + 1.1, 28, Color(upgrade_accent, 0.7), 1.0, true)
	for i in range(20):
		var progress: float = fposmod(elapsed_time * (0.33 + float(i % 4) * 0.06) + float(i) * 0.618, 1.0)
		var x: float = sin(float(i) * 2.4 + progress * 2.5) * 36.0
		var y: float = lerpf(30.0, -40.0, progress)
		var point: Vector2 = (ICON_CENTER + Vector2(x, y)).round()
		var ember: Color = accent_gold if i % 3 == 0 else upgrade_accent
		ember.a = sin(progress * PI) * 0.95
		ornaments.draw_rect(Rect2(point, Vector2(1.0, 3.0 if i % 3 == 0 else 1.0)), ember)


# Ornamentos exclusivos do Impacto da Forja.
func draw_forge_ornaments() -> void:
	for i in range(7):
		ornaments.draw_circle(ICON_CENTER, 38.0 - float(i) * 3.0, Color(0.04, 0.012, 0.004, 0.18))
	# Ondas horizontais na base do sigilo, alternadas no tempo.
	for i in range(3):
		var progress: float = fposmod(elapsed_time * 0.7 + float(i) / 3.0, 1.0)
		var radius: float = lerpf(8.0, 46.0, progress)
		var wave_center: Vector2 = ICON_CENTER + Vector2(0, 22)
		var points := PackedVector2Array()
		for j in range(49):
			var angle: float = float(j) * TAU / 48.0
			points.append(wave_center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.22))
		ornaments.draw_polyline(points, Color(forge_accent, (1.0 - progress) * 0.75), 1.5, true)
	# Brasas incandescentes em ascensao, atras do icone.
	for i in range(26):
		var progress: float = fposmod(elapsed_time * (0.36 + float(i % 4) * 0.08) + float(i) * 0.618, 1.0)
		var x: float = sin(float(i) * 2.4 + progress * 3.2) * 40.0
		var y: float = lerpf(33.0, -40.0, progress)
		var point: Vector2 = (ICON_CENTER + Vector2(x, y)).round()
		var alpha: float = sin(progress * PI) * 0.95
		var ember: Color = accent_gold if i % 3 == 0 else forge_accent
		ornaments.draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 5)), Color(forge_accent, alpha * 0.12))
		ornaments.draw_rect(Rect2(point, Vector2(1, 4 if i % 3 == 0 else 2)), Color(ember, alpha))
		if i % 3 == 0:
			ornaments.draw_rect(Rect2(point, Vector2.ONE), Color(1.0, 0.94, 0.68, alpha))


func draw_diamond(center: Vector2, radius: float, color: Color) -> void:
	ornaments.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0)
	]), color)


# =====================================
# ABERTURA E INFORMACOES
# =====================================

func show_ability(ability_name: String) -> void:
	if not ABILITIES.has(ability_name):
		push_warning("AbilityAcquiredUI: habilidade desconhecida: " + ability_name)
		return
	if active:
		pending_abilities.append(ability_name)
		return
	previous_pause = get_tree().paused
	owns_pause = true
	get_tree().paused = true
	open_ability(ability_name)


func display_ability(ability_name: String) -> void:
	show_ability(ability_name)


func open_ability(ability_name: String) -> void:
	active = true
	closing = false
	can_close = false
	elapsed_time = 0.0
	current_frame = -1
	var data: Dictionary = ABILITIES[ability_name]
	current_row = int(data["row"])
	current_is_forge = ability_name == "double_jump_upgrade"
	current_is_upgrade = ability_name in ["dash_upgrade", "double_jump_upgrade"]
	current_accent = accent_cyan
	icon.material = null
	if current_is_forge:
		current_accent = forge_accent
		icon.material = forge_icon_material
	elif current_is_upgrade:
		current_accent = upgrade_accent
		icon.material = shadow_icon_material
	header_label.text = "APRIMORAMENTO ADQUIRIDO" if current_is_upgrade else "NOVA HABILIDADE ADQUIRIDA"
	key_hint_label.add_theme_color_override("font_color", current_accent)
	ability_title.text = str(data["title"])
	description_label.text = str(data["description"])
	# Acentos nos textos exibidos; os nomes internos permanecem iguais.
	description_label.text = description_label.text.replace("distancias", "distâncias").replace("impossiveis", "impossíveis").replace("chao", "chão").replace("inacessíveis", "inacessíveis").replace("Desca", "Desça").replace("proximos", "próximos")
	var usage: String = str(data["usage"]).replace("chao", "chão")
	key_hint_label.text = "%s — %s" % [get_action_key_name(str(data["action"])), usage]
	if ability_name == "morph_roll":
		key_hint_label.text = "%s — Transformar / retornar  |  %s — Pular" % [get_action_key_name("morph_roll"), get_action_key_name("jump")]
	continue_label.text = "Pressione %s para continuar" % get_action_key_name(continue_action)
	update_icon_animation()
	for node in content_nodes:
		node.modulate.a = 0.0
	root_control.modulate.a = 0.0
	set_reveal(0.0)
	root_control.show()
	if motion_tween != null and motion_tween.is_valid():
		motion_tween.kill()
	motion_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	var duration: float = maxf(fade_in_duration, 0.01)
	motion_tween.tween_property(root_control, "modulate:a", 1.0, duration)
	motion_tween.tween_method(set_reveal, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for i in range(content_nodes.size() - 1):
		motion_tween.tween_property(content_nodes[i], "modulate:a", 1.0, 0.22).set_delay(float(i) * 0.055)
	motion_tween.tween_property(continue_label, "modulate:a", 1.0, 0.2).set_delay(maxf(close_delay, duration) - 0.2 if maxf(close_delay, duration) >= 0.2 else 0.0)


func set_reveal(value: float) -> void:
	reveal = value
	layout_popup()


func _process(delta: float) -> void:
	if not active:
		return
	elapsed_time += delta
	update_icon_animation()
	ornaments.queue_redraw()
	if not closing and elapsed_time >= maxf(close_delay, maxf(fade_in_duration, 0.5)):
		can_close = true
		continue_label.modulate.a = 0.78 + sin(elapsed_time * 3.0) * 0.22


func update_icon_animation() -> void:
	if icon_sheet == null:
		return
	var frame: int = int(elapsed_time * maxf(icon_animation_fps, 0.0)) % FRAMES_PER_ICON
	if frame == current_frame:
		return
	current_frame = frame
	icon_atlas.region = Rect2(frame * FRAME_SIZE, current_row * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE)


# =====================================
# ENTRADA E FECHAMENTO
# =====================================

func _input(event: InputEvent) -> void:
	if not active:
		return
	# Consome os comandos enquanto a janela estiver aberta.
	get_viewport().set_input_as_handled()
	if closing or not can_close:
		return
	if event.is_action_pressed(continue_action) or event.is_action_pressed("ui_accept"):
		close_interface()


func close_interface() -> void:
	if not active or closing or not can_close:
		return
	closing = true
	can_close = false
	if motion_tween != null and motion_tween.is_valid():
		motion_tween.kill()
	motion_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_parallel(true)
	var duration: float = maxf(fade_out_duration, 0.01)
	motion_tween.tween_property(root_control, "modulate:a", 0.0, duration)
	motion_tween.tween_method(set_reveal, reveal, 0.0, duration)
	await motion_tween.finished
	if not pending_abilities.is_empty():
		var next_ability: String = pending_abilities.pop_front()
		open_ability(next_ability)
		return
	root_control.hide()
	active = false
	closing = false
	owns_pause = false
	get_tree().paused = previous_pause
	interface_closed.emit()


func _exit_tree() -> void:
	if owns_pause and get_tree() != null:
		get_tree().paused = previous_pause


func get_action_key_name(action_name: String) -> String:
	var names := PackedStringArray()
	if InputMap.has_action(action_name):
		for event in InputMap.action_get_events(action_name):
			var name_text := ""
			if event is InputEventKey:
				var key_event := event as InputEventKey
				var key: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
				if key == KEY_SPACE:
					name_text = "ESPAÇO"
				elif key != 0:
					name_text = OS.get_keycode_string(key).to_upper()
			elif event is InputEventMouseButton:
				name_text = "BOTÃO %d" % event.button_index
			elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
				name_text = "CONTROLE %d" % event.button_index if event is InputEventJoypadButton else "EIXO %d" % event.axis
			if not name_text.is_empty() and not names.has(name_text):
				names.append(name_text)
	if not names.is_empty():
		return " / ".join(names)
	return "COMANDO NÃO CONFIGURADO"
