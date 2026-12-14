extends Node
## Diretor visual do Game Over - CINZAS DA VIGILIA.
## Nao controla checkpoint, retry, salvamento ou troca de cenas.

@export var hover_sound: AudioStream
@export var intro_sound: AudioStream
@export_range(0.5, 2.0, 0.05) var animation_speed: float = 1.0
@export var animated_title: bool = true
@export var animate_hover: bool = true
@export var ambience_sound: AudioStream
@export_range(-40.0, 0.0, 1.0) var ambience_volume_db: float = -24.0
@export_range(0.1, 1.2, 0.05) var exit_duration: float = 0.45
@export var animate_metal: bool = true
@export var title_gradient: bool = true

const FORGE_SHADER = preload("res://downloads/game_over_forge_glow.gdshader")
const VIGNETTE_SHADER = preload("res://downloads/game_over_vignette.gdshader")
const BUTTON_SHADER = preload("res://downloads/game_over_forged_button.gdshader")
const TITLE_SHADER = preload("res://downloads/game_over_title_heat.gdshader")

@onready var overlay: ColorRect = $"../Overlay"
@onready var vignette: ColorRect = $"../Overlay/Vignette"
@onready var embers: Control = $"../Overlay/Embers"
@onready var center: CenterContainer = $"../Overlay/CenterContainer"
@onready var box_menu: VBoxContainer = $"../Overlay/CenterContainer/VBoxContainer"
@onready var title_label: Label = $"../Overlay/CenterContainer/VBoxContainer/TitleLabel"
@onready var subtitle_label: Label = $"../Overlay/CenterContainer/VBoxContainer/SubtitleLabel"
@onready var retry_button: Button = $"../Overlay/CenterContainer/VBoxContainer/RetryButton"
@onready var menu_button: Button = $"../Overlay/CenterContainer/VBoxContainer/MenuButton"

var forge_glow: ColorRect
var ornament: Label
var top_line: ColorRect
var middle_line: ColorRect
var bottom_line: ColorRect
var footer: Label
var started: bool = false
var intro_finished: bool = false
var idle_time: float = 0.0
var current_tweens: Dictionary = {}
var menu_font: Font
var button_materials: Dictionary = {}
var title_material: ShaderMaterial
var ambience_player: AudioStreamPlayer
var exiting: bool = false
var curtain: ColorRect


# Chamado pelo _ready() do game_over_menu.gd, UMA vez.
func start() -> void:
	if started:
		return
	started = true
	retry_button.disabled = true
	menu_button.disabled = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_setup")


func _setup() -> void:
	menu_font = load("res://general/fonts/alagard.ttf") as Font
	if menu_font == null:
		push_warning("Fonte Alagard nao encontrada; usando a fonte padrao.")

	forge_glow = get_node_or_null("../Overlay/ForgeGlow") as ColorRect

	# Preserva os nomes e os caminhos do menu atual.
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	embers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	embers.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Atribui materiais novos; nao depende dos recursos salvos no Inspector.
	overlay.material = null
	overlay.use_parent_material = false
	overlay.color = Color("#080303F0")
	overlay.modulate = Color.WHITE
	overlay.self_modulate = Color.WHITE
	if embers is ColorRect:
		(embers as ColorRect).color = Color.TRANSPARENT
	embers.material = null
	embers.use_parent_material = false
	embers.self_modulate = Color.WHITE

	if forge_glow == null:
		forge_glow = ColorRect.new()
		forge_glow.name = "ForgeGlow"
		overlay.add_child(forge_glow)
		overlay.move_child(forge_glow, 0)
	_install_shader(forge_glow, FORGE_SHADER)
	_install_shader(vignette, VIGNETTE_SHADER)
	(forge_glow.material as ShaderMaterial).set_shader_parameter("show_flames", bool(embers.get("show_corner_flames")))

	box_menu.custom_minimum_size.x = 270.0
	box_menu.add_theme_constant_override("separation", 6)

	_style_text()
	_style_button(retry_button)
	_style_button(menu_button)
	_create_ornaments()
	_connect_hover(retry_button)
	_connect_hover(menu_button)

	if intro_sound != null:
		AudioManager.play_ui(intro_sound)

	_setup_ambience()
	_intro()


func _install_shader(rect: ColorRect, shader: Shader) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	rect.use_parent_material = false
	rect.color = Color.WHITE
	rect.self_modulate = Color.WHITE
	rect.show()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _style_text() -> void:
	title_label.text = "A VIGÍLIA TERMINOU"
	subtitle_label.text = "As brasas ainda podem renascer..."

	for item in [title_label, subtitle_label]:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if menu_font != null:
			item.add_theme_font_override("font", menu_font)

	title_label.add_theme_font_size_override("font_size", 25)
	title_label.add_theme_color_override("font_color", Color("#FFD19A"))
	title_label.add_theme_color_override("font_outline_color", Color("#240800"))
	title_label.add_theme_constant_override("outline_size", 3)

	subtitle_label.add_theme_font_size_override("font_size", 12)
	subtitle_label.add_theme_color_override("font_color", Color("#D5A384"))
	subtitle_label.add_theme_color_override("font_outline_color", Color("#1B0804"))
	subtitle_label.add_theme_constant_override("outline_size", 1)
	if title_gradient:
		title_material = ShaderMaterial.new()
		title_material.shader = TITLE_SHADER
		title_label.material = title_material
		title_label.resized.connect(_update_title_size)
		_update_title_size()


func _update_title_size() -> void:
	if title_material != null:
		title_material.set_shader_parameter("label_height", maxf(title_label.size.y, 1.0))



func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(270.0, 42.0)

	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("#F4CDA1"))
	button.add_theme_color_override("font_hover_color", Color("#FFE9B9"))
	button.add_theme_color_override("font_focus_color", Color("#FFE9B9"))
	button.add_theme_color_override("font_pressed_color", Color("#FFF0C8"))

	if menu_font != null:
		button.add_theme_font_override("font", menu_font)

	button.add_theme_stylebox_override("normal", _style(Color("#1A0C0B"), Color("#9A4D24"), 1, 2))
	button.add_theme_stylebox_override("hover", _style(Color("#35160E"), Color("#FF8B2B"), 2, 5))
	button.add_theme_stylebox_override("pressed", _style(Color("#4D1B0C"), Color("#FFD18D"), 2, 2))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("#F6A04C"), 1, 0))
	button.add_theme_stylebox_override("disabled", _style(Color("#180E0D"), Color("#49352F"), 1, 0))
	button.add_theme_color_override("font_disabled_color", Color("#F4CDA1"))

	# Cria a superficie metalica atras do texto
	var surface := ColorRect.new()

	surface.name = "ForgedSurface"
	surface.show_behind_parent = true
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE

	button.add_child(surface)

	# Aplica o shader metalico
	_install_shader(surface, BUTTON_SHADER)

	var mat: ShaderMaterial = surface.material as ShaderMaterial

	# Inicializa o brilho do metal
	if mat != null:
		mat.set_shader_parameter("heat", 0.18)
		button_materials[button] = mat

		# Remove o fundo padrao para exibir o shader
		var transparent := StyleBoxEmpty.new()
		transparent.set_content_margin_all(7.0)

		for state_name in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			button.add_theme_stylebox_override(state_name, transparent)

		button.resized.connect(_update_button_size.bind(button))
		_update_button_size(button)
	else:
		# Mantem o estilo original caso o material falhe
		surface.queue_free()



func _update_button_size(button: Button) -> void:
	var mat: ShaderMaterial = button_materials.get(button) as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("rect_size", button.size)


func _style(bg: Color, border_color: Color, border_width: int, shadow: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border_color
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(7.0)
	s.shadow_color = Color(0.9, 0.28, 0.05, 0.20) if shadow > 2 else Color(0, 0, 0, 0.36)
	s.shadow_size = shadow
	return s


func _create_ornaments() -> void:
	# Nao muda a hierarquia original de TitleLabel e botoes.
	ornament = _label("TopEmblem", "✦", 18, Color("#FF9A47"))
	box_menu.move_child(ornament, 0)
	top_line = _line("LineAboveTitle", 80.0, Color("#CB6931"))
	box_menu.move_child(top_line, 1)
	middle_line = _line("LineAboveButtons", 140.0, Color("#DE6D30"))
	box_menu.move_child(middle_line, 4)
	bottom_line = _line("LineBelowButtons", 110.0, Color("#AA4E28"))
	footer = _label("FooterMotto", "ATÉ A ÚLTIMA BRASA PODE RENASCER", 9, Color("#B77856"))


func _label(item_name: String, value: String, font_size: int, color: Color) -> Label:
	var item := Label.new()
	item.name = item_name
	item.text = value
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", Color("#160704"))
	item.add_theme_constant_override("outline_size", 1)
	if menu_font != null:
		item.add_theme_font_override("font", menu_font)
	box_menu.add_child(item)
	return item


func _line(item_name: String, line_width: float, color: Color) -> ColorRect:
	var item := ColorRect.new()
	item.name = item_name
	item.color = color
	item.custom_minimum_size = Vector2(line_width, 1.0)
	item.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_menu.add_child(item)
	return item


func _connect_hover(button: Button) -> void:
	button.mouse_entered.connect(_on_hover.bind(button))
	button.mouse_exited.connect(_on_leave.bind(button))
	button.focus_entered.connect(_on_hover.bind(button))
	button.focus_exited.connect(_on_leave.bind(button))
	# Tamanho real definido apos o primeiro layout.
	button.pivot_offset = button.size * 0.5


func _on_hover(button: Button) -> void:
	if exiting or not intro_finished or not animate_hover or button.disabled:
		return
	_tween_button(button, Vector2(1.035, 1.035))
	if hover_sound != null:
		AudioManager.play_ui(hover_sound)


func _on_leave(button: Button) -> void:
	if exiting or not animate_hover:
		return
	_tween_button(button, Vector2(1.025, 1.025) if button.has_focus() or button.is_hovered() else Vector2.ONE)


func _tween_button(button: Button, target: Vector2) -> void:
	var old: Tween = current_tweens.get(button) as Tween
	if old != null and old.is_running():
		old.kill()
	button.pivot_offset = button.size * 0.5
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	current_tweens[button] = tw
	tw.tween_property(button, "scale", target, 0.17 / animation_speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _intro() -> void:
	intro_finished = false
	overlay.color.a = 0.0
	if ambience_player != null:
		var sound_fade := create_tween()
		sound_fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		sound_fade.tween_property(ambience_player, "volume_db", ambience_volume_db, 1.4 / animation_speed)
	vignette.modulate.a = 0.0
	embers.modulate.a = 0.0
	if forge_glow != null:
		forge_glow.modulate.a = 0.0

	var items: Array[CanvasItem] = [ornament, top_line, title_label, subtitle_label, middle_line, retry_button, menu_button, bottom_line, footer]
	for item in items:
		item.modulate.a = 0.0

	box_menu.pivot_offset = box_menu.size * 0.5
	box_menu.scale = Vector2(0.96, 0.96)

	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(overlay, "color:a", 0.94, 0.55 / animation_speed)
	t.parallel().tween_property(vignette, "modulate:a", 1.0, 0.9 / animation_speed)
	t.parallel().tween_property(embers, "modulate:a", 1.0, 1.2 / animation_speed)
	t.parallel().tween_property(box_menu, "scale", Vector2.ONE, 0.7 / animation_speed).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if forge_glow != null:
		t.parallel().tween_property(forge_glow, "modulate:a", 1.0, 1.1 / animation_speed)

	for i in range(items.size()):
		var fade := create_tween()
		fade.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_interval((0.20 + float(i) * 0.095) / animation_speed)
		fade.tween_property(items[i], "modulate:a", 1.0, 0.24 / animation_speed)

	var finish := create_tween()
	finish.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	finish.tween_interval(1.4 / animation_speed)
	finish.tween_callback(_idle_start)


func _idle_start() -> void:
	if exiting:
		return
	intro_finished = true
	retry_button.disabled = false
	menu_button.disabled = false
	retry_button.grab_focus()


func _process(delta: float) -> void:
	if not intro_finished or exiting:
		return
	idle_time += delta
	if animated_title:
		var wave: float = (sin(idle_time * 1.55) + 1.0) * 0.5
		title_label.self_modulate = Color(1.0, 0.92 + wave * 0.08, 0.83 + wave * 0.17, 1.0)
		ornament.self_modulate.a = 0.62 + wave * 0.38
		middle_line.self_modulate.a = 0.42 + wave * 0.55
		footer.self_modulate.a = 0.76 + wave * 0.20
	for button in [retry_button, menu_button]:
		var mat: ShaderMaterial = button_materials.get(button) as ShaderMaterial
		if mat == null:
			continue
		var target: float = 0.18
		if button.is_hovered() or button.has_focus():
			target = 0.88
		if button.button_pressed:
			target = 1.0
		
		
		if animate_metal:
			var current_heat: Variant = mat.get_shader_parameter("heat")
			var old: float = 0.18

			if current_heat is float or current_heat is int:
				old = float(current_heat)

			mat.set_shader_parameter(
				"heat",
				lerpf(old, target, 1.0 - exp(-delta * 12.0))
			)
		else:
			mat.set_shader_parameter("heat", target)




# Som opcional do ambiente. Nao altera a musica da fase nem o death.wav.
func _setup_ambience() -> void:
	if ambience_sound == null:
		return
	ambience_player = AudioStreamPlayer.new()
	ambience_player.stream = ambience_sound
	ambience_player.volume_db = -60.0
	if AudioServer.get_bus_index("Ambience") >= 0:
		ambience_player.bus = "Ambience"
	add_child(ambience_player)
	ambience_player.finished.connect(_restart_ambience)
	ambience_player.play()


func _restart_ambience() -> void:
	if not exiting and ambience_player != null:
		ambience_player.play()


# Chame com await $VisualDirector.play_exit() antes de hide()/troca de cena.
# Nao chama SaveManager, nao despausa o jogo e nao remove o Player.
func play_exit() -> void:
	if exiting:
		return
	exiting = true
	intro_finished = false
	retry_button.disabled = true
	menu_button.disabled = true
	curtain = ColorRect.new()
	curtain.name = "ExitCurtain"
	curtain.color = Color.BLACK
	curtain.modulate.a = 0.0
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	curtain.z_index = 100
	overlay.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(curtain, "modulate:a", 1.0, exit_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if ambience_player != null:
		t.parallel().tween_property(ambience_player, "volume_db", -60.0, exit_duration)
	await t.finished
	if ambience_player != null:
		ambience_player.stop()


# Opcional: chame se uma tentativa de troca de cena falhar.
func cancel_exit() -> void:
	if is_instance_valid(curtain):
		curtain.queue_free()
		curtain = null
	exiting = false
	intro_finished = true
	retry_button.disabled = false
	menu_button.disabled = false
	if ambience_player != null:
		ambience_player.volume_db = ambience_volume_db
		if not ambience_player.playing:
			ambience_player.play()
	retry_button.grab_focus()
