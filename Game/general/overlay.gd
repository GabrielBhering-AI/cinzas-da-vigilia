
extends Control

var gold: Color = Color("#eac183")
var cream: Color = Color("#f2e8da")
var muted: Color = Color("#b5a89a")

@onready var main_menu: VBoxContainer = $CenterContainer/VBoxContainer
@onready var options_panel: VBoxContainer = $CenterContainer/OptionsPanel


func _ready() -> void:
	main_menu.add_theme_constant_override("separation", 7)
	options_panel.add_theme_constant_override("separation", 3)

	var backing=Control.new()
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(backing)
	move_child(backing,2)
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backing.draw.connect(func():
		var area=Rect2(83,24,314,222)
		backing.draw_rect(area,Color("120e13f5"))
		preload("res://00_global/medieval.gd").frame(backing,area)
		preload("res://00_global/medieval.gd").title(backing,Vector2(240,59),102,28)
	)
	main_menu.get_node("ContinueButton").text="CONTINUAR"
	main_menu.add_theme_constant_override("separation",10)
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
	normal.bg_color = Color("1c1419")
	normal.set_border_width_all(1)
	normal.border_color=Color("9b7047")

	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4

	# Aparencia quando o mouse passa
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat

	hover.bg_color = Color("49212a")
	hover.border_width_left = 2
	hover.border_color = gold

	# Aparencia ao pressionar
	var pressed: StyleBoxFlat = hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.35, 0.2, 0.1, 0.55)

	# Destaque para navegacao por teclado
	var focus: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	focus.bg_color=Color("49212a")
	focus.border_width_left = 3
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
