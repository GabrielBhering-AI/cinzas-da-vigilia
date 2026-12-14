
extends Control

var gold: Color = Color("#c49765")
var cream: Color = Color("#f2e8da")
var muted: Color = Color("#b5a89a")

@onready var main_menu: VBoxContainer = $CenterContainer/VBoxContainer
@onready var options_panel: VBoxContainer = $CenterContainer/OptionsPanel


func _ready() -> void:
	main_menu.add_theme_constant_override("separation", 7)
	options_panel.add_theme_constant_override("separation", 3)

	apply_styles(main_menu)
	apply_styles(options_panel)


func apply_styles(container: VBoxContainer) -> void:
	for child in container.get_children():
		if child is Button:
			style_button(child)

		elif child is HSlider:
			style_slider(child)

		elif child is Label:
			style_label(child)


# ===================================
# BOTOES
# ===================================

func style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(205, 28)

	button.add_theme_font_size_override("font_size", 15)

	button.add_theme_color_override(
		"font_color", cream
	)

	button.add_theme_color_override(
		"font_hover_color", gold
	)

	button.add_theme_color_override(
		"font_focus_color", gold
	)

	button.add_theme_color_override(
		"font_pressed_color", Color.WHITE
	)

	button.add_theme_color_override(
		"font_disabled_color", muted.darkened(0.4)
	)

	# Aparencia normal: fundo transparente
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color.TRANSPARENT

	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4

	# Aparencia quando o mouse passa
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat

	hover.bg_color = Color(0.25, 0.16, 0.09, 0.4)
	hover.border_width_left = 2
	hover.border_color = gold

	# Aparencia ao pressionar
	var pressed: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.35, 0.2, 0.1, 0.55)

	# Destaque para navegacao por teclado
	var focus: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus.border_width_left = 2
	focus.border_color = gold

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_stylebox_override("disabled", normal)


# ===================================
# TEXTOS
# ===================================

func style_label(label: Label) -> void:
	if label.name == "OptionsTitle" or label.name == "MenuTitle":
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		label.add_theme_color_override(
			"font_color", gold
		)

		label.add_theme_font_size_override(
			"font_size", 16
		)
	else:
		label.add_theme_color_override(
			"font_color", cream
		)

		label.add_theme_font_size_override(
			"font_size", 11
		)


# ===================================
# SLIDERS
# ===================================

func style_slider(slider: HSlider) -> void:
	var track: StyleBoxFlat = StyleBoxFlat.new()

	track.bg_color = Color("#393331")
	track.content_margin_top = 3
	track.content_margin_bottom = 3

	track.set_corner_radius_all(2)

	var filled: StyleBoxFlat = track.duplicate() as StyleBoxFlat
	filled.bg_color = gold

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
