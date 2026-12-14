class_name StatUpgradeUI extends CanvasLayer

const NAMES := {"health": "VITALIDADE", "damage": "AFIAÇÃO", "speed": "AGILIDADE", "healing": "ESSÊNCIA", "flasks": "FRASCO"}
const COLORS := {"health": Color("d56369"), "damage": Color("d8ae72"), "speed": Color("a9c9e0"), "healing": Color("8fbda0"), "flasks": Color("e5aa58")}
const VALUES := {"health": ["10", "15", "20", "25"], "damage": ["0.60", "0.80", "1.00", "1.15"], "speed": ["0.48 s", "0.42 s", "0.38 s", "0.34 s"], "healing": ["5", "7", "9", "10"], "flasks": ["1", "2", "3"]}
const DESCRIPTIONS := {"health": "Aumenta sua vida máxima.", "damage": "Seus golpes causam mais dano.", "speed": "Reduz o intervalo entre seus ataques.", "healing": "Cada frasco restaura mais vida.", "flasks": "Aumenta a capacidade de frascos de cinzas."}
const DESIGN := Vector2(420, 228)
const GOLD := Color("cfa96b")
const FONT := preload("res://general/fonts/alagard.ttf")
var root: Control
var backdrop: ColorRect
var panel: Panel
var ornaments: Control
var title_label: Label
var desc_label: Label
var old_label: Label
var new_label: Label
var continue_label: Label
var kind := "health"
var level := 0
var elapsed := 0.0
var reveal := 0.0
var can_close := false
var owns_pause := false
var previous_pause := false
var pending: Array[Dictionary] = []

func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("StatUpgradeUI")
	_build()
	root.hide()

func _build() -> void:
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop = ColorRect.new()
	root.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.025, 0.025, 0.035, 0.86)
	panel = Panel.new()
	root.add_child(panel)
	panel.size = DESIGN
	panel.pivot_offset = DESIGN * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color("141317")
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.shadow_color = Color(0,0,0,0.8)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", style)
	ornaments = Control.new()
	panel.add_child(ornaments)
	ornaments.size = DESIGN
	ornaments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ornaments.draw.connect(_draw_ornaments)
	var header := _make_label(Rect2(20, 9, 380, 18), 12, GOLD, true)
	header.text = "APRIMORAMENTO PERMANENTE"
	title_label = _make_label(Rect2(20, 94, 380, 26), 23, Color("f2dcb8"), true)
	var old_caption := _make_label(Rect2(77, 124, 116, 15), 10, Color("9a9191"))
	old_caption.text = "ANTERIOR"
	var new_caption := _make_label(Rect2(227, 124, 116, 15), 10, GOLD)
	new_caption.text = "ATUAL"
	old_label = _make_label(Rect2(77, 138, 116, 25), 20, Color("a59b99"), true)
	new_label = _make_label(Rect2(227, 138, 116, 25), 22, Color.WHITE, true)
	var arrow := _make_label(Rect2(192, 139, 36, 23), 17, GOLD)
	arrow.text = "→"
	desc_label = _make_label(Rect2(22, 180, 376, 17), 11, Color("d8d1c3"))
	continue_label = _make_label(Rect2(20, 203, 380, 15), 10, GOLD)
	root.resized.connect(_layout)
	_layout()

func _make_label(rect: Rect2, font_size: int, color: Color, gothic: bool = false) -> Label:
	var l := Label.new()
	panel.add_child(l)
	l.position = rect.position
	l.size = rect.size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT if gothic else ThemeDB.fallback_font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _layout() -> void:
	if panel == null or root == null: return
	var fit := maxf(0.2, minf((root.size.x - 22.0) / DESIGN.x, (root.size.y - 22.0) / DESIGN.y))
	panel.scale = Vector2.ONE * fit * lerpf(0.94, 1.0, reveal)
	panel.position = (root.size - DESIGN) * 0.5

func show_upgrade(upgrade_kind: String, new_level: int) -> void:
	if root.visible:
		pending.append({"kind": upgrade_kind, "level": new_level})
		return
	kind = upgrade_kind
	level = new_level
	elapsed = 0.0
	reveal = 0.0
	can_close = false
	root.show()
	title_label.text = NAMES.get(kind, "MELHORIA")
	var arr: Array = VALUES.get(kind, ["—"])
	old_label.text = str(arr[clampi(level - 1, 0, arr.size() - 1)])
	new_label.text = str(arr[clampi(level, 0, arr.size() - 1)])
	new_label.add_theme_color_override("font_color", COLORS.get(kind, GOLD))
	desc_label.text = DESCRIPTIONS.get(kind, "Melhoria adquirida.")
	continue_label.text = "A FORJA O RECONHECE"
	_pause_tree()
	_layout()

func _draw_ornaments() -> void:
	var tint: Color = COLORS.get(kind, GOLD)
	var center := Vector2(210, 61)
	ornaments.draw_rect(Rect2(6, 6, 408, 216), Color(GOLD, 0.27), false, 1)
	for x in [14.0, 406.0]:
		for y in [14.0, 214.0]:
			var at := Vector2(x,y)
			ornaments.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-4),at+Vector2(4,0),at+Vector2(0,4),at+Vector2(-4,0)]), GOLD)
	for i in range(5):
		ornaments.draw_circle(center, 16.0 + i * 4.0, Color(tint, 0.035))
	ornaments.draw_arc(center, 28.0, elapsed * 0.6, elapsed * 0.6 + PI * 1.75, 48, Color(tint, 0.55), 1.0, true)
	ornaments.draw_arc(center, 33.0, -elapsed * 0.4, -elapsed * 0.4 + PI * 1.65, 48, Color(GOLD, 0.30), 1.0, true)
	var crystal := PackedVector2Array([center+Vector2(0,-23), center+Vector2(17,0), center+Vector2(0,23), center+Vector2(-17,0)])
	ornaments.draw_colored_polygon(crystal, tint.darkened(0.68))
	ornaments.draw_polyline(PackedVector2Array([crystal[0],crystal[1],crystal[2],crystal[3],crystal[0]]), tint, 1.6, true)
	var ink := Color("fff0d5")
	match kind:
		"health":
			ornaments.draw_line(center+Vector2(-8,0), center+Vector2(8,0), ink, 3)
			ornaments.draw_line(center+Vector2(0,-8), center+Vector2(0,8), ink, 3)
		"damage":
			ornaments.draw_line(center+Vector2(-7,8), center+Vector2(8,-9), ink, 3)
			ornaments.draw_line(center+Vector2(-9,0), center+Vector2(0,9), ink, 2)
		"speed":
			for x in [-7.0, 1.0]:
				ornaments.draw_polyline(PackedVector2Array([center+Vector2(x,-7),center+Vector2(x+6,0),center+Vector2(x,7)]), ink, 2, true)
		"healing":
			ornaments.draw_colored_polygon(PackedVector2Array([center+Vector2(0,-11),center+Vector2(8,2),center+Vector2(4,8),center+Vector2(-4,8),center+Vector2(-8,2)]), ink)
		"flasks":
			ornaments.draw_circle(center+Vector2(0,4), 8, ink)
			ornaments.draw_rect(Rect2(center+Vector2(-3,-10),Vector2(6,9)), ink)
	ornaments.draw_line(Vector2(35, 121), Vector2(385, 121), Color(GOLD,0.35), 1)
	ornaments.draw_rect(Rect2(77, 125, 116, 40), Color(GOLD,0.12), false, 1)
	ornaments.draw_rect(Rect2(227, 125, 116, 40), Color(tint,0.5), false, 1)
	var max_level := 2 if kind == "flasks" else 3
	for i in range(max_level):
		var at := Vector2(210 + (i - (max_level-1)*0.5)*15, 172)
		ornaments.draw_circle(at, 3.0, tint if i < level else Color("4a4145"))
	for i in range(12):
		var a := float(i)*TAU/12.0 + elapsed * 0.22
		var at := center + Vector2(cos(a),sin(a)) * (39.0 + 4.0*sin(elapsed*2.0+i))
		ornaments.draw_circle(at, 0.9, Color(tint, 0.5))

func _pause_tree() -> void:
	if owns_pause: return
	previous_pause = get_tree().paused
	get_tree().paused = true
	owns_pause = true

func _resume_tree() -> void:
	if not owns_pause: return
	get_tree().paused = previous_pause
	owns_pause = false

func _process(delta: float) -> void:
	if root == null or not root.visible: return
	elapsed += delta
	reveal = smoothstep(0.0, 0.35, elapsed)
	panel.modulate.a = reveal
	_layout()
	ornaments.queue_redraw()
	if elapsed >= 0.7:
		can_close = true
		continue_label.text = Preferences.display_text("[E]  CONTINUAR")

func _input(event: InputEvent) -> void:
	if root == null or not root.visible: return
	if event.is_action_pressed("action") or event.is_action_pressed("attack") or event.is_action_pressed("jump"):
		get_viewport().set_input_as_handled()
		if can_close and not event.is_echo(): _close()

func _close() -> void:
	root.hide()
	_resume_tree()
	if not pending.is_empty():
		var item: Dictionary = pending.pop_front()
		show_upgrade(str(item["kind"]), int(item["level"]))
