extends Control
## Apresentações 05 / 05 / 08, exclusivamente para os chefes principais.
const FONT = preload("res://general/fonts/alagard.ttf")
const GOLD = Color("d6b487")
const IVORY = Color("e8d7bd")
const RED = Color("b94c4d")
const DARK = Color("141016")
var boss: Node
var boss_name := ""
var subtitle := ""
var elapsed := 0.0
var seen := false
var victory := false
var victory_text := "CHEFE DERROTADO"

static func show_victory(room: Node, full_name: String, message: String = "CHEFE DERROTADO") -> void:
	if not is_instance_valid(room) or not room.is_inside_tree(): return
	var layer := CanvasLayer.new()
	layer.name = "ApresentacaoVitoria"
	layer.layer = 18
	room.add_child(layer)
	var view := new()
	view.victory = true
	view.boss_name = full_name
	view.victory_text = message
	layer.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if victory:
		elapsed += delta
		if elapsed >= 3.6:
			get_parent().queue_free()
			return
	elif is_instance_valid(boss):
		if not boss.active and not boss.is_dead:
			seen = false
			elapsed = 0.0
		if not boss.hud.visible: return
		# A revelação do rei só começa após a materialização e a pose originais.
		if boss.presentation_kind == 3 and not seen and boss.state == "intro": return
		if not seen:
			seen = true
			elapsed = 0.0
		elapsed += delta
	queue_redraw()

func tint(c: Color, a: float) -> Color:
	return Color(c, clampf(a, 0.0, 1.0))

func text_at(s: String, pos: Vector2, fs: int, color: Color, max_width: float = 450.0) -> void:
	while fs > 8 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > max_width:
		fs -= 1
	var x := pos.x - FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x / 2.0
	draw_string(FONT, Vector2(x+1,pos.y+1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint(Color.BLACK,color.a*0.9))
	draw_string(FONT, Vector2(x,pos.y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,color)

func diamond(p: Vector2,r: float,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),c)

func rule(y: float,w: float,a: float,col: Color) -> void:
	var x := size.x/2.0
	draw_line(Vector2(x-w/2,y),Vector2(x-9,y),tint(col,a),1.0)
	draw_line(Vector2(x+9,y),Vector2(x+w/2,y),tint(col,a),1.0)
	diamond(Vector2(x,y),3.0,tint(col,a))

func draw_health() -> void:
	# Topo, centralizado; o HUD do protagonista ocupa os primeiros 111 px.
	var w := minf(210.0,size.x-246.0)
	w = maxf(w,100.0)
	var x := (size.x-w)/2.0
	var y := 24.0
	var h := 9.0
	var a := smoothstep(0.0,0.3,elapsed)
	var progress := smoothstep(0.1,1.4,elapsed)
	draw_rect(Rect2(x-2,y-2,w+4,h+4),tint(DARK,a*0.84))
	draw_rect(Rect2(x-2,y-2,w+4,h+4),tint(GOLD,a*0.55),false,1.0)
	diamond(Vector2(x-5,y+h/2),4,tint(GOLD,a))
	diamond(Vector2(x+w+5,y+h/2),4,tint(GOLD,a))
	var fill := clampf(boss.hp/maxf(boss.max_hp,1.0),0.0,1.0)*progress
	draw_rect(Rect2(x,y,w*fill,h),tint(Color("8e2939"),a))
	if fill>0.01: draw_line(Vector2(x,y),Vector2(x+w*fill,y),tint(Color("e17c64"),a*0.85),1.0)
	# Nome e título juntos, em uma linha, ajustados ao espaço disponível.
	text_at(boss_name,Vector2(size.x/2.0,y-5),11,tint(GOLD,a),size.x-238.0)

func _draw() -> void:
	var x := size.x/2.0
	var y := size.y*0.46
	if victory:
		var a := smoothstep(0.0,0.45,elapsed)*(1.0-smoothstep(2.95,3.6,elapsed))
		var yy := y-14.0
		draw_rect(Rect2(0,yy-24,size.x,68),tint(DARK,a*0.22))
		text_at(victory_text,Vector2(x,yy+9),20,tint(IVORY,a))
		text_at(boss_name,Vector2(x,yy+23),11,tint(GOLD,a),size.x-30)
		rule(yy+31,lerpf(16,175,smoothstep(0,0.85,elapsed)),a,RED)
		return
	if not is_instance_valid(boss) or not seen or not boss.hud.visible: return
	draw_health()
	if elapsed >= 3.5: return
	var a := smoothstep(0.0,0.45,elapsed)*(1.0-smoothstep(2.85,3.5,elapsed))
	var yy := y-8+lerpf(7,0,smoothstep(0,0.65,elapsed))
	draw_rect(Rect2(0,yy-37,size.x,74),tint(DARK,a*0.43))
	draw_arc(Vector2(x,yy-8),35,0,TAU,64,tint(RED,a*0.48),1.0,true)
	var short_name := boss_name.get_slice(",",0)
	text_at(short_name.to_upper(),Vector2(x,yy-2),25,tint(IVORY,a))
	text_at(subtitle,Vector2(x,yy+12),11,tint(RED,a))
	rule(yy+21,lerpf(20,190,smoothstep(0.05,0.9,elapsed)),a,GOLD)
