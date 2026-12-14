
extends Control

@export_file("*.tscn") var first_level: String

@export_group("Animacao do Menu")

@export var logo_intro_animation: StringName = &""

@export_range(0.0, 8.0, 0.05)
var menu_intro_delay: float = 0.35

@onready var title_animation_player: AnimationPlayer = (
	$AnimationPlayer
)

@onready var new_game_button: Button = $Menu/NewGame
@onready var continue_button: Button = $Menu/Continue
@onready var exit_button: Button = $Menu/Exit

@onready var menu_panel: Control = $Menu

var menu_intro_started: bool = false
var title_transitioning: bool = false

var menu_tween: Tween
var slot_button := Button.new()
var confirm_until := 0

func _cancel_confirmation() -> void:
	confirm_until = 0
	new_game_button.text = "NOVO JOGO"

func _process(_delta: float) -> void:
	if confirm_until > 0 and Time.get_ticks_msec() > confirm_until:
		_cancel_confirmation()
	slot_button.visible = menu_panel.visible
	slot_button.modulate.a = menu_panel.modulate.a

func _input(event: InputEvent) -> void:
	if title_transitioning or not menu_intro_started: return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_cycle_slot(-1 if event.is_action_pressed("ui_left") else 1)
		get_viewport().set_input_as_handled()

func _cycle_slot(step: int = 1) -> void:
	if title_transitioning: return
	_cancel_confirmation()
	SaveManager.select_slot(SaveManager.current_slot + step)
	update_continue_button()
	_play_menu_click()


var menu_original_position: Vector2


func _ready() -> void:

	menu_original_position = menu_panel.position
	$Background.modulate.a = 0.0
	create_tween().tween_property($Background, "modulate:a", 1.0, 0.8)
	menu_panel.hide()

	# Acoes dos botoes
	new_game_button.pressed.connect(
		_on_new_game_pressed
	)

	continue_button.pressed.connect(
		_on_continue_pressed
	)

	exit_button.pressed.connect(
		_on_exit_pressed
	)

	# Sons de clique
	new_game_button.button_down.connect(
		_play_menu_click
	)

	continue_button.button_down.connect(
		_play_menu_click
	)

	exit_button.button_down.connect(
		_play_menu_click
	)

	SaveManager.has_active_checkpoint = false
	slot_button.name = "SaveSlot"
	slot_button.position = Vector2(116,230)
	slot_button.size = Vector2(248,23)
	slot_button.add_theme_font_override("font", preload("res://general/fonts/alagard.ttf"))
	slot_button.add_theme_font_size_override("font_size",12)
	slot_button.add_theme_color_override("font_color",Color("f3d49c"))
	slot_button.pressed.connect(_cycle_slot)
	add_child(slot_button)
	new_game_button.focus_exited.connect(_cancel_confirmation)
	# Verifica se o save realmente e valido
	update_continue_button()

	# Musica do menu
	AudioManager.play_music(
		AudioManager.music_menu
	)

	# Menu inicialmente invisivel
	menu_panel.modulate.a = 0.0

	# Aguarda a animacao da logo
	if logo_intro_animation != &"" \
	and title_animation_player.has_animation(
		logo_intro_animation
	):

		title_animation_player.animation_finished.connect(
			_on_logo_intro_finished
		)

	else:

		await get_tree().create_timer(
			menu_intro_delay
		).timeout

		if is_inside_tree() and not title_transitioning:

			_animate_menu_intro()


# =====================================
# CONTINUE BUTTON
# =====================================

func update_continue_button() -> void:

	var data: Dictionary = SaveManager.read_save_data()
	continue_button.disabled = data.is_empty()
	var status := "Vazio" if data.is_empty() else "Em jornada"
	if bool(data.get("persistent_data",{}).get("guardian:ultima_vigilia",false)):
		status = "Vigília concluída"
	slot_button.text = "<    Jornada %d    •    %s    >" % [SaveManager.current_slot+1,status]


# =====================================
# NEW GAME
# =====================================

func _on_new_game_pressed() -> void:

	if title_transitioning:
		return

	if SaveManager.has_valid_save() and confirm_until == 0:
		confirm_until = Time.get_ticks_msec()+4500
		new_game_button.text = "SUBSTITUIR?"
		return
	if not SceneManager.is_valid_scene(first_level):

		push_warning(
			"Selecione uma primeira fase valida no Inspector!"
		)

		return

	title_transitioning = true

	await _animate_menu_exit()

	await Memories.play_intro()

	# O SaveManager permanece na arvore
	# mesmo depois da TitleScreen desaparecer
	var success: bool = await (
		SaveManager.start_new_game(first_level)
	)

	# Se a transicao falhar, restaura o menu
	if not success and is_inside_tree():

		Memories.dismiss_intro()
		restore_menu()


# =====================================
# CONTINUE
# =====================================

func _on_continue_pressed() -> void:

	if title_transitioning:
		return

	# Impede iniciar uma transicao invalida
	if not SaveManager.has_valid_save():

		update_continue_button()

		push_warning(
			"Nao existe um salvamento valido."
		)

		return

	title_transitioning = true

	await _animate_menu_exit()

	var success: bool = await SaveManager.load_game()

	if not success and is_inside_tree():

		restore_menu()


# =====================================
# EXIT
# =====================================

func _on_exit_pressed() -> void:

	if title_transitioning:
		return

	title_transitioning = true

	await _animate_menu_exit()

	# Allow the mixer to finish processing audio before closing from the title.
	AudioManager.stop_music()
	for child in AudioManager.get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer2D:
			child.stop()
	await get_tree().create_timer(0.12).timeout
	get_tree().quit()


# =====================================
# MENU HOVER
# =====================================

func _on_new_game_mouse_entered() -> void:

	_on_menu_button_hovered()


func _on_continue_mouse_entered() -> void:

	_on_menu_button_hovered()


func _on_exit_mouse_entered() -> void:

	_on_menu_button_hovered()


func _on_menu_button_hovered() -> void:

	AudioManager.play_ui(
		AudioManager.ui_hover
	)


# =====================================
# MENU INTRO
# =====================================

func _animate_menu_intro() -> void:

	if title_transitioning or menu_intro_started:
		return

	menu_intro_started = true

	menu_panel.show()
	menu_original_position = menu_panel.position
	new_game_button.grab_focus()

	menu_panel.position = (
		menu_original_position + Vector2(0, 10)
	)

	if menu_tween and menu_tween.is_running():

		menu_tween.kill()

	menu_tween = create_tween()

	menu_tween.set_parallel(true)

	menu_tween.set_trans(Tween.TRANS_SINE)
	menu_tween.set_ease(Tween.EASE_OUT)

	menu_tween.tween_property(
		menu_panel,
		"modulate:a",
		1.0,
		0.45
	)

	menu_tween.tween_property(
		menu_panel,
		"position",
		menu_original_position,
		0.45
	)


# =====================================
# MENU EXIT
# =====================================

func _animate_menu_exit() -> void:

	if menu_tween and menu_tween.is_running():

		menu_tween.kill()

	menu_tween = create_tween()

	menu_tween.set_parallel(true)

	menu_tween.set_trans(Tween.TRANS_SINE)
	menu_tween.set_ease(Tween.EASE_IN)

	menu_tween.tween_property(
		menu_panel,
		"modulate:a",
		0.0,
		0.22
	)

	menu_tween.tween_property(
		menu_panel,
		"position",
		menu_panel.position + Vector2(0, -8),
		0.22
	)

	await menu_tween.finished


# =====================================
# RESTORE MENU
# =====================================

func restore_menu() -> void:

	title_transitioning = false

	menu_panel.position = menu_original_position

	menu_panel.modulate.a = 1.0

	update_continue_button()

	new_game_button.grab_focus()


# =====================================
# AUDIO
# =====================================

func _play_menu_click() -> void:

	AudioManager.play_ui(
		AudioManager.ui_confirm
	)


# =====================================
# LOGO INTRO
# =====================================

func _on_logo_intro_finished(
	anim_name: StringName
) -> void:

	if anim_name != logo_intro_animation:
		return

	if title_animation_player.animation_finished.is_connected(
		_on_logo_intro_finished
	):

		title_animation_player.animation_finished.disconnect(
			_on_logo_intro_finished
		)

	_animate_menu_intro()
