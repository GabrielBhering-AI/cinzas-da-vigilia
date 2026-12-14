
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

	continue_button.disabled = (
		not SaveManager.has_valid_save()
	)


# =====================================
# NEW GAME
# =====================================

func _on_new_game_pressed() -> void:

	if title_transitioning:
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
