class_name StatUpgradeUI extends CanvasLayer

const NAMES := {"health": "VITALIDADE", "damage": "AFIAÇÃO", "speed": "AGILIDADE", "healing": "ESSÊNCIA", "flasks": "FRASCO"}
const COLORS := {"health": Color("d56369"), "damage": Color("d8ae72"), "speed": Color("a9c9e0"), "healing": Color("8fbda0"), "flasks": Color("e5aa58")}
const DESCRIPTIONS := {
	"health": ["Vida máxima 10", "Vida máxima 15", "Vida máxima 20", "Vida máxima 25"],
	"damage": ["Dano 0.60", "Dano 0.80", "Dano 1.00", "Dano 1.15"],
	"speed": ["Ataque 0.48s", "Ataque 0.42s", "Ataque 0.38s", "Ataque 0.34s"],
	"healing": ["Cura 5", "Cura 7", "Cura 9", "Cura 10"],
	"flasks": ["1 frasco", "2 frascos", "3 frascos"]
}

var root: Control
var backdrop: ColorRect
var panel: Panel
var title_label: Label
var desc_label: Label
var continue_label: Label
var kind := "health"
var level := 0
var elapsed := 0.0
var reveal := 0.0
var can_close := false
var owns_pause := false
var previous_pause := false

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
	backdrop.color = Color(0,0,0,0.72)
	panel = Panel.new()
	root.add_child(panel)
	panel.size = Vector2(420, 190)
	panel.pivot_offset = panel.size * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color("10191c")
	style.border_color = Color("cfa96b")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.shadow_color = Color(0,0,0,0.7)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", style)
	title_label = _make_label(Rect2(24, 24, 372, 36), 20, Color("f2dcb8"))
	desc_label = _make_label(Rect2(36, 76, 348, 52), 12, Color("d8d1c3"))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	continue_label = _make_label(Rect2(34, 144, 352, 18), 10, Color("cfa96b"))
	continue_label.text = "Continuando..."
	root.resized.connect(_layout)
	_layout()

func _make_label(rect: Rect2, size: int, color: Color) -> Label:
	var l := Label.new()
	panel.add_child(l)
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", ThemeDB.fallback_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0,0,0,0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _layout() -> void:
	if panel == null or root == null:
		return
	var fit := minf((root.size.x - 24.0) / 420.0, (root.size.y - 24.0) / 190.0)
	fit = maxf(0.2, fit)
	panel.scale = Vector2.ONE * fit * lerpf(0.92, 1.0, reveal)
	panel.position = (root.size - panel.size) * 0.5

func show_upgrade(upgrade_kind: String, new_level: int) -> void:
	kind = upgrade_kind
	level = new_level
	elapsed = 0.0
	reveal = 0.0
	can_close = false
	root.show()
	title_label.text = NAMES.get(kind, "MELHORIA") + " APRIMORADA"
	var arr: Array = DESCRIPTIONS.get(kind, ["Melhoria adquirida"])
	var desc: String = str(arr[clampi(new_level, 0, arr.size() - 1)])
	desc_label.text = "Novo nível: " + desc + "\nSua melhoria foi aplicada permanentemente."
	continue_label.text = "Continuando..."
	_pause_tree()
	_layout()

func _pause_tree() -> void:
	if owns_pause:
		return
	previous_pause = get_tree().paused
	get_tree().paused = true
	owns_pause = true

func _resume_tree() -> void:
	if not owns_pause:
		return
	get_tree().paused = previous_pause
	owns_pause = false

func _process(delta: float) -> void:
	if root == null or not root.visible:
		return
	elapsed += delta
	reveal = minf(1.0, elapsed / 0.18)
	_layout()
	if elapsed > 0.45:
		can_close = true
		continue_label.text = "Pressione E, X ou ESPAÇO para continuar"
	if can_close and (Input.is_action_just_pressed("action") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
		_close()

func _close() -> void:
	_resume_tree()
	root.hide()

