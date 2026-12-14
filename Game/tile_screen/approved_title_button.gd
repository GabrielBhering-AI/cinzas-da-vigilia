
extends Button

# ==========================================
# CINZAS DA VIGILIA - TITLE BUTTON
# ==========================================

@export_group("Aparencia")

@export var menu_font: Font = preload(
	"res://general/fonts/alagard.ttf"
)

@export var button_width: float = 150.0
@export var button_height: float = 25.0


@export_group("Animacao")

@export_range(1.0, 1.1, 0.005)
var hover_scale: float = 1.02

@export_range(0.05, 0.5, 0.01)
var animation_speed: float = 0.16


# ==========================================
# CORES
# ==========================================

const TEXT_NORMAL: Color = Color("#EAD6BD")
const TEXT_HOVER: Color = Color("#FFE0AC")
const TEXT_DISABLED: Color = Color("#796B62")

const GOLD_NORMAL: Color = Color("#8E5A35")
const GOLD_HOVER: Color = Color("#F5B56B")
const GOLD_PRESSED: Color = Color("#FFCF83")

const BG_NORMAL: Color = Color("#17100E")
const BG_HOVER: Color = Color("#2C1912")
const BG_PRESSED: Color = Color("#100B09")
const BG_DISABLED: Color = Color("#100D0C")


# ==========================================
# VARIAVEIS
# ==========================================

var visual_tween: Tween
var glow_amount: float = 0.0
var ember_time: float = 0.0


# ==========================================
# INICIALIZACAO
# ==========================================

func _ready() -> void:
	flat = false
	focus_mode = Control.FOCUS_ALL

	custom_minimum_size = Vector2(
		button_width,
		button_height
	)

	alignment = HORIZONTAL_ALIGNMENT_CENTER

	_setup_theme()

	resized.connect(_update_pivot)
	_update_pivot()

	# Destaque com mouse
	mouse_entered.connect(_on_highlight_entered)
	mouse_exited.connect(_on_highlight_exited)

	# Destaque com teclado e controle
	focus_entered.connect(_on_highlight_entered)
	focus_exited.connect(_on_highlight_exited)

	# Animacao de clique
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)


# ==========================================
# ESTILO DOS BOTOES
# ==========================================

func _setup_theme() -> void:

	# Fonte medieval
	if menu_font != null:
		add_theme_font_override("font", menu_font)

	add_theme_font_size_override("font_size", 11)

	# Cores das letras
	add_theme_color_override(
		"font_color", TEXT_NORMAL
	)

	add_theme_color_override(
		"font_hover_color", TEXT_HOVER
	)

	add_theme_color_override(
		"font_focus_color", TEXT_HOVER
	)

	add_theme_color_override(
		"font_pressed_color", Color.WHITE
	)

	add_theme_color_override(
		"font_hover_pressed_color", Color.WHITE
	)

	add_theme_color_override(
		"font_disabled_color", TEXT_DISABLED
	)

	# Contorno das letras
	add_theme_color_override(
		"font_outline_color",
		Color("#110907")
	)

	add_theme_constant_override(
		"outline_size", 2
	)

	# Aparencia normal
	var normal_style: StyleBoxFlat = _create_style(
		BG_NORMAL,
		GOLD_NORMAL,
		1,
		2
	)

	# Aparencia ao passar o mouse
	var hover_style: StyleBoxFlat = _create_style(
		BG_HOVER,
		GOLD_HOVER,
		2,
		5
	)

	# Aparencia pressionada
	var pressed_style: StyleBoxFlat = _create_style(
		BG_PRESSED,
		GOLD_PRESSED,
		2,
		2
	)

	# Aparencia desativada
	var disabled_style: StyleBoxFlat = _create_style(
		BG_DISABLED,
		Color("#45352C"),
		1,
		0
	)

	# Destaque de foco
	var focus_style: StyleBoxFlat = StyleBoxFlat.new()

	focus_style.draw_center = false
	focus_style.border_color = GOLD_HOVER
	focus_style.set_border_width_all(1)
	focus_style.set_corner_radius_all(2)
	focus_style.set_expand_margin_all(2.0)

	# Aplica os estilos
	add_theme_stylebox_override(
		"normal", normal_style
	)

	add_theme_stylebox_override(
		"hover", hover_style
	)

	add_theme_stylebox_override(
		"pressed", pressed_style
	)

	add_theme_stylebox_override(
		"hover_pressed", pressed_style
	)

	add_theme_stylebox_override(
		"disabled", disabled_style
	)

	add_theme_stylebox_override(
		"focus", focus_style
	)


# ==========================================
# CRIAR STYLEBOX
# ==========================================

func _create_style(
	background: Color,
	border: Color,
	border_width: int,
	shadow: int
) -> StyleBoxFlat:

	var style: StyleBoxFlat = StyleBoxFlat.new()

	style.bg_color = background
	style.border_color = border

	style.set_border_width_all(border_width)
	style.set_corner_radius_all(2)

	# Espacamento interno
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 2.0
	style.content_margin_bottom = 2.0


	# Sombra
	style.shadow_color = Color("#451A0D80")
	style.shadow_size = shadow
	style.shadow_offset = Vector2(0, 2)

	return style


# ==========================================
# PONTO CENTRAL DA ANIMACAO
# ==========================================

func _update_pivot() -> void:
	pivot_offset = size / 2.0
	queue_redraw()


# ==========================================
# HOVER E FOCO
# ==========================================

func _on_highlight_entered() -> void:
	if disabled:
		return

	_animate_button(
		Vector2.ONE * hover_scale,
		1.0,
		animation_speed
	)


func _on_highlight_exited() -> void:
	if disabled:
		return

	# Mantem o destaque se ainda houver
	# mouse ou foco sobre o botao
	if is_hovered() or has_focus():
		return

	_animate_button(
		Vector2.ONE,
		0.0,
		animation_speed
	)


# ==========================================
# PRESSIONAR BOTAO
# ==========================================

func _on_button_down() -> void:
	if disabled:
		return

	_animate_button(
		Vector2.ONE * 0.985,
		1.0,
		0.07
	)


func _on_button_up() -> void:
	if disabled:
		return

	if is_hovered() or has_focus():
		_on_highlight_entered()
	else:
		_animate_button(
			Vector2.ONE,
			0.0,
			0.14
		)


# ==========================================
# ANIMACAO SUAVE
# ==========================================

func _animate_button(
	target_scale: Vector2,
	target_glow: float,
	duration: float
) -> void:

	if visual_tween and visual_tween.is_running():
		visual_tween.kill()

	visual_tween = create_tween()
	visual_tween.set_parallel(true)

	visual_tween.set_trans(Tween.TRANS_SINE)
	visual_tween.set_ease(Tween.EASE_OUT)

	# Aumenta ou diminui o botao
	visual_tween.tween_property(
		self,
		"scale",
		target_scale,
		duration
	)

	# Anima o brilho dos ornamentos
	visual_tween.tween_method(
		_set_glow,
		glow_amount,
		target_glow,
		duration
	)


func _set_glow(value: float) -> void:
	glow_amount = value
	queue_redraw()


# ==========================================
# ORNAMENTOS DE METAL FORJADO
# ==========================================

func _draw() -> void:
	if disabled:
		return

	var ornament_color: Color = GOLD_NORMAL.lerp(
		GOLD_HOVER,
		glow_amount
	)

	ornament_color.a = 0.55 + glow_amount * 0.45

	var center_y: float = size.y / 2.0

	var left_x: float = 9.0
	var right_x: float = size.x - 9.0
	var radius: float = 1.5 + glow_amount * 1.0


	# Losango esquerdo
	var left_points: PackedVector2Array = PackedVector2Array([
		Vector2(left_x, center_y - radius),
		Vector2(left_x + radius, center_y),
		Vector2(left_x, center_y + radius),
		Vector2(left_x - radius, center_y)
	])

	draw_colored_polygon(
		left_points,
		ornament_color
	)

	# Losango direito
	var right_points: PackedVector2Array = PackedVector2Array([
		Vector2(right_x, center_y - radius),
		Vector2(right_x + radius, center_y),
		Vector2(right_x, center_y + radius),
		Vector2(right_x - radius, center_y)
	])

	draw_colored_polygon(
		right_points,
		ornament_color
	)

	
	# ======================================
	# LINHAS DECORATIVAS
	# ======================================

	# Linha esquerda
	draw_line(
		Vector2(2, center_y),
		Vector2(5, center_y),
		ornament_color,
		1.0
	)

	# Linha direita
	draw_line(
		Vector2(size.x - 2, center_y),
		Vector2(size.x - 5, center_y),
		ornament_color,
		1.0
	)

	# Detalhe superior esquerdo
	draw_line(
		Vector2(4, 4),
		Vector2(15, 4),
		ornament_color,
		1.0
	)

	# Detalhe superior direito
	draw_line(
		Vector2(size.x - 4, 4),
		Vector2(size.x - 15, 4),
		ornament_color,
		1.0
	)

	# Desenha as brasas e o brilho
	_draw_ember_effects()



func _process(delta: float) -> void:
	if disabled or not is_visible_in_tree():
		return

	# Atualiza apenas os botoes destacados
	if glow_amount > 0.01:
		ember_time += delta

		# Redesenha as brasas e o brilho pulsante
		queue_redraw()




func _draw_ember_effects() -> void:
	if glow_amount <= 0.01:
		return

	# Brilho sutil na borda interna
	
	var edge_color: Color = Color("#FFAD58")

	edge_color.a = (
		0.22
		+ sin(ember_time * 4.0) * 0.10
	) * glow_amount


	draw_rect(
		Rect2(
			Vector2(2.0, 2.0),
			size - Vector2(4.0, 4.0)
		),
		edge_color,
		false,
		1.0
	)

	# Pequenas brasas nos dois lados
	for side in range(2):
		for i in range(5):
			var index: float = float(i)

			var travel: float = fposmod(
				ember_time * (10.0 + index * 2.0)
				+ index * 6.0,
				size.y + 10.0
			)

			var base_x: float = 12.0

			if side == 1:
				base_x = size.x - 12.0

			var drift: float = sin(
				ember_time * 2.0 + index * 2.3
			) * 3.0

			var particle_position: Vector2 = Vector2(
				base_x + drift,
				size.y - travel
			)

			var alpha: float = clampf(
				1.0 - travel / (size.y + 10.0),
				0.0,
				1.0
			)

			var ember_color: Color = Color("#FF9944")
			ember_color.a = alpha * glow_amount * 0.85

			var particle_size: float = 1.5

			if i % 2 == 0:
				particle_size = 2.0

			draw_rect(
				Rect2(
					particle_position,
					Vector2.ONE * particle_size
				),
				ember_color
			)
