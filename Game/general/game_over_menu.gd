
extends CanvasLayer

@export_file("*.tscn") var title_scene: String
@export_file("*.tscn") var first_level_scene: String
@export var click_sound: AudioStream

@onready var overlay: ColorRect = $Overlay
@onready var center_container: CenterContainer = $Overlay/CenterContainer
@onready var menu_box: VBoxContainer = $Overlay/CenterContainer/VBoxContainer

@onready var title_label: Label = $Overlay/CenterContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $Overlay/CenterContainer/VBoxContainer/SubtitleLabel
@onready var retry_button: Button = $Overlay/CenterContainer/VBoxContainer/RetryButton
@onready var menu_button: Button = $Overlay/CenterContainer/VBoxContainer/MenuButton

var is_transitioning: bool = false




func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100

	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

	$VisualDirector.start()


func setup_visual() -> void:
	var font: Font = load(
		"res://general/fonts/alagard.ttf"
	) as Font

	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_container.set_anchors_preset(Control.PRESET_FULL_RECT)

	overlay.color = Color(0.045, 0.025, 0.025, 0.9)

	menu_box.custom_minimum_size.x = 260.0
	menu_box.add_theme_constant_override("separation", 10)


	title_label.text = "A VIGILIA TERMINOU"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override(
		"font_color",
		Color("#D5A277")
	)
	title_label.add_theme_font_size_override(
	"font_size",
	25
)

	subtitle_label.text = "As brasas ainda podem renascer..."
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label.add_theme_color_override(
		"font_color",
		Color("#A9968B")
	)
	subtitle_label.add_theme_font_size_override(
	"font_size",
	12
)

	retry_button.text = "TENTAR NOVAMENTE"
	menu_button.text = "VOLTAR AO TITULO"

	if font != null:
		title_label.add_theme_font_override("font", font)
		subtitle_label.add_theme_font_override("font", font)

	apply_button_style(retry_button, font)
	apply_button_style(menu_button, font)


func apply_button_style(
	button: Button,
	font: Font
) -> void:

	button.custom_minimum_size = Vector2(260, 38)

	if font != null:
		button.add_theme_font_override("font", font)

	button.add_theme_font_size_override("font_size", 13)

	button.add_theme_color_override(
		"font_color",
		Color("#D8B18B")
	)

	button.add_theme_color_override(
		"font_hover_color",
		Color("#FFE0AC")
	)

	button.add_theme_color_override(
		"font_focus_color",
		Color("#FFE0AC")
	)

	button.add_theme_stylebox_override(
		"normal",
		make_style(
			Color("#211719"),
			Color("#77503E")
		)
	)

	button.add_theme_stylebox_override(
		"hover",
		make_style(
			Color("#39241F"),
			Color("#CC8A52")
		)
	)

	button.add_theme_stylebox_override(
		"pressed",
		make_style(
			Color("#513025"),
			Color("#E0A16B")
		)
	)

	button.add_theme_stylebox_override(
		"focus",
		make_style(
			Color.TRANSPARENT,
			Color("#E0A16B")
		)
	)


func make_style(
	background_color: Color,
	border_color: Color
) -> StyleBoxFlat:

	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = background_color
	style.border_color = border_color

	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)

	return style


# =====================================
# ANIMACAO DE ENTRADA
# =====================================

func play_intro() -> void:
	overlay.color.a = 0.0
	menu_box.modulate.a = 0.0

	var tween: Tween = create_tween()

	tween.tween_property(
		overlay,
		"color:a",
		0.9,
		0.5
	)

	tween.parallel().tween_property(
		menu_box,
		"modulate:a",
		1.0,
		0.6
	).set_delay(0.15)


# =====================================
# TENTAR NOVAMENTE
# =====================================

func _on_retry_pressed() -> void:
	if is_transitioning:
		return

	# Verifica a configuracao antes de reiniciar
	if not SaveManager.has_active_checkpoint:
		if first_level_scene.is_empty():
			push_error("Configure First Level Scene!")
			return

	start_transition()
	await $VisualDirector.play_exit()

	var tree: SceneTree = get_tree()

	var player: Player = tree.get_first_node_in_group(
		"Player"
	) as Player

	# Restaura o jogador persistente
	if player != null:
		player.reset_after_death()

	# Reativa o jogo e esconde o menu
	tree.paused = false
	hide()

	if SaveManager.has_active_checkpoint:
		# Carrega o ultimo checkpoint salvo
		await SaveManager.load_game()

	else:
		# Reinicia a partida desde o comeco
		SaveManager.prepare_new_game(first_level_scene)

		await SceneManager.transition_scene(
			first_level_scene,
			"",
			Vector2.ZERO,
			"up"
		)

		# Posiciona o Player no inicio da primeira fase
		if is_instance_valid(player) and tree.current_scene != null:
			var spawn: Node2D = tree.current_scene.find_child(
				"PlayerSpawn",
				true,
				false
			) as Node2D

			if spawn != null:
				player.global_position = spawn.global_position
			else:
				push_warning("PlayerSpawn nao encontrado!")

			player.velocity = Vector2.ZERO

	# Encerra o Game Over
	queue_free()


# =====================================
# VOLTAR AO TITULO
# =====================================

func _on_menu_pressed() -> void:
	if is_transitioning:
		return

	if title_scene.is_empty():
		push_error("Configure Title Scene!")
		return

	start_transition()
	
	start_transition()

	# Transicao cinematografica de saida
	await $VisualDirector.play_exit()


	var tree: SceneTree = get_tree()
	tree.paused = false

	# Remove o Player persistente ao voltar ao titulo
	var player: Node = tree.get_first_node_in_group("Player")

	if player != null:
		player.queue_free()
		await tree.process_frame

	hide()

	var error: Error = tree.change_scene_to_file(
		title_scene
	)

	if error != OK:
		push_error("Nao foi possivel abrir o menu principal!")
		return

	queue_free()


# =====================================
# CONTROLE DOS BOTOES
# =====================================

func start_transition() -> void:
	is_transitioning = true

	retry_button.disabled = true
	menu_button.disabled = true

	if click_sound != null:
		AudioManager.play_ui(click_sound)
