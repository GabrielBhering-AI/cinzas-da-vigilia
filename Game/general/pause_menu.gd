
extends CanvasLayer

# =====================================
# REFERENCIAS
# =====================================

@onready var menu_buttons: VBoxContainer = $Overlay/CenterContainer/VBoxContainer

@onready var options_panel: VBoxContainer = $Overlay/CenterContainer/OptionsPanel

@onready var continue_button: Button = $Overlay/CenterContainer/VBoxContainer/ContinueButton

@onready var options_button: Button = $Overlay/CenterContainer/VBoxContainer/OptionsButton

@onready var quit_button: Button = $Overlay/CenterContainer/VBoxContainer/QuitButton

@onready var back_button: Button = $Overlay/CenterContainer/OptionsPanel/BackButton

@onready var overlay: Control = $Overlay

@export_file("*.tscn") var title_scene: String


@onready var selector_bar: ColorRect = $Overlay/SelectorBar

var selector_tween: Tween

var changing_panel: bool = false


# =====================================
# SLIDERS
# =====================================

@onready var master_slider: HSlider = $Overlay/CenterContainer/OptionsPanel/MasterSlider

@onready var music_slider: HSlider = $Overlay/CenterContainer/OptionsPanel/MusicSlider

@onready var sfx_slider: HSlider = $Overlay/CenterContainer/OptionsPanel/SFXSlider

@onready var ui_slider: HSlider = $Overlay/CenterContainer/OptionsPanel/UISlider

@onready var ambience_slider: HSlider = $Overlay/CenterContainer/OptionsPanel/AmbienceSlider


# =====================================
# INICIALIZACAO
# =====================================


func _ready() -> void:
	selector_bar.color=Color("00000000")
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("cursor_pause_menu")

	# Estiliza os sliders
	_style_slider_grabbers()

	# Configuracao inicial
	visible = false
	menu_buttons.visible = true
	options_panel.visible = false

	# Conexao dos botoes
	continue_button.pressed.connect(resume_game)
	options_button.pressed.connect(open_options)
	back_button.pressed.connect(close_options)

	# Sair para o menu sera configurado depois
	quit_button.disabled = false
	quit_button.pressed.connect(_on_quit_to_menu_pressed)


	# Controles de volume
	master_slider.value_changed.connect(
		_on_master_changed
	)

	music_slider.value_changed.connect(
		_on_music_changed
	)

	sfx_slider.value_changed.connect(
		_on_sfx_changed
	)

	ui_slider.value_changed.connect(
		_on_ui_changed
	)

	ambience_slider.value_changed.connect(
		_on_ambience_changed
	)

	# Configuracao da barra dourada
	selector_bar.visible = false
	selector_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# A barra acompanha o mouse e o foco
	for button in [continue_button, options_button, quit_button]:
		button.mouse_entered.connect(
			_highlight_button.bind(button)
		)

		button.focus_entered.connect(
			_highlight_button.bind(button)
		)



func _input(event: InputEvent) -> void:
	if Preferences.visible:return
	if Memories.mode != "" or WorldMap.owns_pause or PlayerStatus.opened:
		return
	if event.is_action_pressed("pause") and not event.is_echo():
		# Upgrade overlays own the pause until they are explicitly dismissed.
		var upgrade_ui := get_tree().get_first_node_in_group("StatUpgradeUI") as StatUpgradeUI
		if upgrade_ui != null and upgrade_ui.owns_pause:
			get_viewport().set_input_as_handled()
			return

		get_viewport().set_input_as_handled()

		# Impede interrupcoes durante a transicao
		if changing_panel:
			return

		if get_tree().paused:
			if options_panel.visible:
				close_options()
			else:
				resume_game()
		else:
			pause_game()



func pause_game() -> void:
	menu_buttons.visible = true
	options_panel.visible = false

	visible = true
	overlay.modulate.a = 0.0

	get_tree().paused = true

	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	tween.tween_property(
		overlay,
		"modulate:a",
		1.0,
		0.18
	)

	continue_button.grab_focus()
	selector_bar.visible = true
	selector_bar.modulate.a = 1.0
	call_deferred("_highlight_button", continue_button)



func resume_game() -> void:
	AudioManager.play_ui(AudioManager.ui_confirm)

	get_tree().paused = false
	visible = false

	continue_button.release_focus()


# =====================================
# ABRIR OPCOES
# =====================================


func open_options() -> void:
	if changing_panel or Preferences.visible:return
	selector_bar.hide()
	menu_buttons.hide()
	Preferences.open()
	await Preferences.dismissed
	menu_buttons.show()
	selector_bar.show()
	options_button.grab_focus()
	_highlight_button(options_button)

func close_options() -> void:
	if changing_panel:
		return

	AudioManager.play_ui(AudioManager.ui_confirm)

	await _fade_panels(options_panel, menu_buttons)

	selector_bar.visible = true

	options_button.grab_focus()
	_highlight_button(options_button)


func update_sliders() -> void:
	master_slider.set_value_no_signal(
		AudioManager.get_bus_volume(&"Master")
	)

	music_slider.set_value_no_signal(
		AudioManager.get_bus_volume(&"Music")
	)

	sfx_slider.set_value_no_signal(
		AudioManager.get_bus_volume(&"SFX")
	)

	ui_slider.set_value_no_signal(
		AudioManager.get_bus_volume(&"UI")
	)

	ambience_slider.set_value_no_signal(
		AudioManager.get_bus_volume(&"Ambience")
	)


# =====================================
# ALTERAR VOLUMES
# =====================================

func _on_master_changed(value: float) -> void:
	AudioManager.set_bus_volume(&"Master", value)


func _on_music_changed(value: float) -> void:
	AudioManager.set_bus_volume(&"Music", value)


func _on_sfx_changed(value: float) -> void:
	AudioManager.set_bus_volume(&"SFX", value)


func _on_ui_changed(value: float) -> void:
	AudioManager.set_bus_volume(&"UI", value)


func _on_ambience_changed(value: float) -> void:
	AudioManager.set_bus_volume(&"Ambience", value)


func _highlight_button(button: Button) -> void:
	if not selector_bar.visible or not menu_buttons.visible:
		return

	if selector_tween and selector_tween.is_running():
		selector_tween.kill()

	var button_rect: Rect2 = button.get_global_rect()

	var target_global: Vector2 = Vector2(
		button_rect.position.x - 18.0,
		button_rect.get_center().y
	)

	var target_local: Vector2 = (
		overlay.get_global_transform().affine_inverse()
		* target_global
	)

	target_local.y -= selector_bar.size.y / 2.0

	selector_tween = create_tween()
	selector_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	selector_tween.set_trans(Tween.TRANS_SINE)
	selector_tween.set_ease(Tween.EASE_OUT)

	selector_tween.tween_property(
		selector_bar,
		"position",
		target_local,
		0.12
	)


func _style_slider_grabbers() -> void:
	var image: Image = Image.create(
		20, 20, false, Image.FORMAT_RGBA8
	)

	image.fill(Color.TRANSPARENT)

	for y in range(20):
		for x in range(20):
			var distance: float = Vector2(
				x - 9.5,
				y - 9.5
			).length_squared()

			if distance <= 81.0:
				if distance >= 56.0:
					image.set_pixel(
						x, y, Color("#98633b")
					)
				else:
					image.set_pixel(
						x, y, Color("#ffda92")
					)

	var texture: ImageTexture = ImageTexture.create_from_image(image)

	for slider in [
		master_slider,
		music_slider,
		sfx_slider,
		ui_slider,
		ambience_slider
	]:
		slider.add_theme_icon_override("grabber", texture)
		slider.add_theme_icon_override("grabber_highlight", texture)
		slider.add_theme_icon_override("grabber_disabled", texture)


func _fade_panels(
	hide_panel: Control,
	show_panel: Control
) -> void:

	changing_panel = true

	# Desaparece o painel atual
	var fade_out: Tween = create_tween()
	fade_out.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	fade_out.tween_property(
		hide_panel,
		"modulate:a",
		0.0,
		0.12
	)

	await fade_out.finished

	hide_panel.visible = false
	hide_panel.modulate.a = 1.0

	# Aparece o novo painel
	show_panel.modulate.a = 0.0
	show_panel.visible = true

	var fade_in: Tween = create_tween()
	fade_in.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	fade_in.tween_property(
		show_panel,
		"modulate:a",
		1.0,
		0.18
	)

	await fade_in.finished

	changing_panel = false



func _on_quit_to_menu_pressed() -> void:
	SaveManager.store_time()
	# Verifica se a cena do titulo foi configurada
	if title_scene.is_empty():
		push_error("Configure Title Scene no Inspector.")
		return

	if not ResourceLoader.exists(title_scene):
		push_error("Cena do titulo nao encontrada.")
		return

	# Som do botao
	AudioManager.play_ui(AudioManager.ui_confirm)

	# Pequeno intervalo para ouvir o clique
	await get_tree().create_timer(0.15).timeout

	# Retoma o processamento do jogo
	get_tree().paused = false

	# Oculta o menu
	visible = false

	# Inicia a troca de cena
	var error: Error = get_tree().change_scene_to_file(title_scene)

	if error != OK:
		push_error("Erro ao retornar ao menu principal.")
		visible = true
		get_tree().paused = true
		return

	# Remove o Player persistente
	var persistent_player: Node = get_tree().get_first_node_in_group("Player")

	if persistent_player != null:
		persistent_player.queue_free()

