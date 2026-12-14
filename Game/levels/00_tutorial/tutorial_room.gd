extends "res://levels/01_terras_abandonadas/region_room.gd"
## A tutorial without forced pauses: walk between stations, practise, return freely.
const GOLD := Color("d8b781")
const FONT := preload("res://general/fonts/alagard.ttf")
const STATIONS := [
	{"x": 0.0, "title": "01  |  OS PRIMEIROS PASSOS", "keys": "A / D  MOVER     S  AGACHAR", "body": "Avance pela trilha. E permite ler vestígios de memória. Ao zerar sua vida, você morre."},
	{"x": 219.0, "title": "02  |  TRAVESSIA", "keys": "ESPAÇO / Z  SALTAR     S + SALTO  DESCER", "body": "Salte sobre a plataforma. Agache e salte para descer por plataformas atravessáveis."},
	{"x": 493.0, "title": "03  |  A LÂMINA", "keys": "X / BOTÃO ESQUERDO  ATACAR", "body": "Treine no boneco e quebre a caixa. Ataque novamente para encadear golpes; você também ataca no ar."},
	{"x": 757.0, "title": "04  |  COMBATE E ESQUIVA", "keys": "ATAQUE, RECUO E SALTO", "body": "Leia o movimento dos inimigos, ataque nas aberturas e não encoste neles. Pratique na criatura gelatinosa."},
	{"x": 1031.0, "title": "05  |  FRASCO DE CINZAS", "keys": "F  CURAR (NO CHÃO)", "body": "Comece com 1 frasco: cura 5 de vida. F exige ficar parado por um instante; receber dano cancela. Com frasco vazio, 10 acertos em inimigos recuperam uma carga."},
	{"x": 1295.0, "title": "06  |  SANTUÁRIO", "keys": "E  INTERAGIR / SALVAR     ESC  PAUSA", "body": "Interaja com o altar para salvar, restaurar vida e frascos. Ao morrer, volte ao último altar; sem ele, ao início."},
	{"x": 1450.0, "title": "07  |  ALÉM DA VIGÍLIA", "keys": "M  MAPA     I  INVENTÁRIO     J  MEMÓRIAS", "body": "Explore caminhos e procure segredos. M revela as salas visitadas; I mostra suas melhorias; J abre as memórias. Retorne às passagens bloqueadas mais tarde."}
]
var guide: Panel
var guide_title: Label
var guide_keys: Label
var guide_body: Label
var active_station := -1

func _ready() -> void:
	super._ready()
	_build_guide()

func _build_guide() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var frame := Control.new()
	layer.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide = Panel.new()
	frame.add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	guide.offset_left = 18
	guide.offset_right = -18
	guide.offset_top = -85
	guide.offset_bottom = -9
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.07, 0.08, 0.94)
	style.border_color = Color(GOLD, 0.68)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.shadow_color = Color(0,0,0,0.5)
	style.shadow_size = 3
	guide.add_theme_stylebox_override("panel", style)
	guide_title = _guide_label(4, 17, 13, GOLD, true)
	guide_keys = _guide_label(19, 14, 10, Color("f7e8c6"))
	guide_body = _guide_label(34, 40, 10, Color("d2d7d0"))
	guide_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_show_station(0)

func _guide_label(top: float, height: float, font_size: int, tint: Color, gothic: bool = false) -> Label:
	var label := Label.new()
	guide.add_child(label)
	label.anchor_right = 1.0
	label.offset_left = 10.0
	label.offset_right = -10.0
	label.offset_top = top
	label.offset_bottom = top + height
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT if gothic else ThemeDB.fallback_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label

func _show_station(index: int) -> void:
	if active_station == index: return
	active_station = index
	var entry: Dictionary = STATIONS[index]
	guide_title.text = entry["title"]
	guide_keys.text = entry["keys"]
	guide_body.text = entry["body"]

func _process(_delta: float) -> void:
	var p := get_tree().get_first_node_in_group("Player") as Player
	if not is_instance_valid(p):
		guide.hide()
		return
	guide.visible = p.hp > 0.0 and not SceneManager.is_transitioning and not SaveManager.is_loading and not (Memories.remembrance_id >= 0 and Memories.remembrance_delay <= 0.0)
	if not guide.visible: return
	var index := 0
	for i in range(STATIONS.size()):
		if p.global_position.x >= float(STATIONS[i]["x"]): index = i
	_show_station(index)
