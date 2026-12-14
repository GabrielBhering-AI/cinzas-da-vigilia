extends Control
const FONT := preload("res://general/fonts/alagard.ttf")
const HERO := preload("res://player/sprites/hero_v29.png")
const ICONS := preload("res://general/sprites/abilities_vigilia_animadas.png")
var shadow_icon: Texture2D
const GOLD := Color("eac183")
const PAPER := Color("eee0c9")
const DIM := Color("9d899a")
const BORDER := Color("9b7047")
const BASE := Vector2(480,270)
const Book=preload("res://00_global/abilities.gd")
var cursor=0
var detail=false
const PROFILE=[
	["Sem nome, desperta","entre as cinzas."],
	["Um calor familiar guia","seus primeiros passos."],
	["Recorda uma promessa","feita de joelhos."],
	["Carrega o pesar dos","irmãos que perdeu."],
	["Recusou a ordem do rei.","Guardou sua palavra."],
	["Caiu em batalha. As","cinzas o devolveram."],
	["Luta por quem vivia","sob a luz da chama."]]
var player: Player
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow_icon = load("res://00_global/status/shadow_dash.png") as Texture2D
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)
func _process(_delta: float) -> void:
	if visible: queue_redraw()
func _text(value: String, rect: Rect2, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var y := rect.position.y+(rect.size.y-FONT.get_height(font_size))*0.5+FONT.get_ascent(font_size)
	draw_string(FONT,Vector2(rect.position.x,y),value,align,rect.size.x,font_size,color)
func _frame(rect: Rect2, color: Color = BORDER) -> void:
	draw_rect(rect,Color("49212a") if rect.position.y==43 and color==GOLD else Color("1c1419"))
	draw_rect(rect,color,false,0.8)
	draw_rect(rect.grow(-2),Color(color.r,color.g,color.b,0.35),false,0.5)
func _draw() -> void:
	if not is_instance_valid(player): return
	draw_set_transform(Vector2.ZERO,0,size/BASE)
	draw_rect(Rect2(Vector2.ZERO,BASE),Color("120e13"))
	preload("res://00_global/medieval.gd").frame(self)
	preload("res://00_global/medieval.gd").title(self,Vector2(240,25),108,66)
	_text("INVENTÁRIO DA VIGÍLIA",Rect2(12,16,456,18),16,GOLD,HORIZONTAL_ALIGNMENT_CENTER)

	_frame(Rect2(15,43,190,24),GOLD)
	_frame(Rect2(211,43,124,24))
	_text("INVENTÁRIO",Rect2(15,43,190,24),11,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_text("M  ·  MAPA",Rect2(211,43,124,24),10,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_frame(Rect2(341,43,124,24))
	_text("J  ·  MEMÓRIAS",Rect2(341,43,124,24),10,PAPER,HORIZONTAL_ALIGNMENT_CENTER)
	_frame(Rect2(15,73,190,73))
	draw_texture_rect_region(HERO,Rect2(30,80,28,56),Rect2(23,23,28,56),Color.WHITE)
	_text("Vigília",Rect2(77,78,120,15),12,GOLD)
	var known := 0
	for key in WorldMap.rooms:
		if key in SaveManager.discovered_areas or key==WorldMap.current_path: known+=1
	_text("Mundo: %d%%" % roundi(100.0*known/maxf(1,WorldMap.rooms.size())),Rect2(77,95,120,12),9,PAPER)
	var amount=clampi(Memories.remembrance_count(),0,6)
	var lines=PROFILE[amount]
	if amount>0 and not Memories.remembrance_found(amount-1):
		lines=["Reúne, fragmento a","fragmento, seu passado."]
	for n in range(2):_text(lines[n],Rect2(71,111+n*13,130,13),9,PAPER)
	_frame(Rect2(15,151,190,90))
	_text("MELHORIAS",Rect2(21,153,178,13),10,GOLD)
	var stats := [["health","Vitalidade"],["damage","Afiação"],["speed","Agilidade"],["healing","Cura"],["flasks","Frascos"]]
	for i in range(stats.size()):
		var key: String=stats[i][0]
		var count := int(player.upgrade_levels.get(key,0))
		var maximum := int(Player.MAX_UPGRADE_LEVELS[key])
		var y := 167.0+i*14.0
		_upgrade_icon(key,Vector2(29,y+6.5))
		var effects := ["%d" % player.max_hp, "%.2f" % player.attack_area.damage, "%.2f s" % player.attack_duration, "+%d" % player.heal_amount, "%d" % player.max_heal_charges]
		_text(stats[i][1],Rect2(40,y,55,13),9,PAPER)
		_text(str(effects[i]).replace(".",","),Rect2(88,y,32,13),9,PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
		_text("%d/%d"%[count,maximum],Rect2(127,y,24,13),9,GOLD)
		for j in range(maximum):
			var p := Vector2(151+j*12,y+6.5)
			var points := PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,0),p+Vector2(0,4),p+Vector2(-4,0)])
			if j<count: draw_colored_polygon(points,GOLD)
			else:
				points.append(points[0]);draw_polyline(points,DIM,0.8,true)
	_frame(Rect2(211,73,254,168))
	_text("HABILIDADES",Rect2(220,75,234,13),11,GOLD)
	for i in range(4):
		var id=Book.IDS[i]
		var entry=[id,Book.DATA[id].title,Book.hint(id),[0,5,15,0][i]]
		var acquired := player.has_ability(str(entry[0]))
		var y := 93.0+i*35.0
		_frame(Rect2(219,y,238,31),GOLD if acquired else Color("55434f"))
		if acquired and cursor==i:draw_rect(Rect2(220,y+1,236,29),Color("49212a"))
		if acquired:
			var idx := int(entry[3])
			var src := Rect2((idx%5)*64,floori(float(idx)/5.0)*64,64,64)
			if entry[0]=="dash_upgrade":
				draw_texture_rect(shadow_icon,Rect2(219,y-0.5,32,32),false)
			else:
				draw_texture_rect_region(ICONS,Rect2(219,y-0.5,32,32),src,Color.WHITE)
		else: _text("?",Rect2(222,y+2,26,27),19,DIM,HORIZONTAL_ALIGNMENT_CENTER)
		_text(str(entry[1]) if acquired else "Habilidade desconhecida",Rect2(253,y+2,199,12),10,GOLD if acquired else DIM)
		_text(str(entry[2]) if acquired else "???",Rect2(253,y+15,199,12),8,PAPER if acquired else DIM)
	_text("Setas  Selecionar   •   Enter  Ler   •   I / Esc  Voltar   •   M  Mapa   •   J  Memórias",Rect2(15,242,450,14),10,DIM,HORIZONTAL_ALIGNMENT_CENTER)
	if detail and player.has_ability(Book.IDS[cursor]):
		var id=Book.IDS[cursor]
		var data=Book.DATA[id]
		draw_rect(Rect2(0,0,480,270),Color("07050adc"))
		var area=Rect2(32,27,416,216)
		draw_rect(area,Color("120e13"))
		preload("res://00_global/medieval.gd").frame(self,area)
		preload("res://00_global/medieval.gd").title(self,Vector2(240,54),122,48)
		_text(data.title,Rect2(115,40,250,28),18,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		_paragraph(data.story,73,Color("d5bd9d"))
		draw_line(Vector2(80,126),Vector2(400,126),BORDER)
		_paragraph(data.use,133,PAPER)
		_text(Book.hint(id),Rect2(44,178,392,22),11,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		_text("Esc   •   Voltar ao inventário",Rect2(44,208,392,17),10,DIM,HORIZONTAL_ALIGNMENT_CENTER)
func _paragraph(value:String,y:int,color:Color):
	var line=""
	for word in value.split(" "):
		var test=line+" "+word if line else word
		if FONT.get_string_size(test,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>355:
			_text(line,Rect2(55,y,370,15),11,color,HORIZONTAL_ALIGNMENT_CENTER)
			y+=15
			line=word
		else:line=test
	_text(line,Rect2(55,y,370,15),11,color,HORIZONTAL_ALIGNMENT_CENTER)

func _upgrade_icon(key: String, p: Vector2) -> void:
	var tint: Color = {"health":Color("d56369"),"damage":Color("d8ae72"),"speed":Color("a9c9e0"),"healing":Color("8fbda0"),"flasks":Color("e5aa58")}.get(key,GOLD)
	var diamond := PackedVector2Array([p+Vector2(0,-6),p+Vector2(5,0),p+Vector2(0,6),p+Vector2(-5,0)])
	draw_colored_polygon(diamond,tint.darkened(0.55))
	diamond.append(diamond[0]); draw_polyline(diamond,tint,0.75,true)
	match key:
		"health":
			draw_line(p+Vector2(-2.5,0),p+Vector2(2.5,0),PAPER,1.2)
			draw_line(p+Vector2(0,-2.5),p+Vector2(0,2.5),PAPER,1.2)
		"damage":
			draw_line(p+Vector2(-2,3),p+Vector2(2,-3),PAPER,1.2)
			draw_line(p+Vector2(-3,0),p+Vector2(0,3),PAPER,1.0)
		"speed":
			for x in [-2.5,0.5]: draw_polyline(PackedVector2Array([p+Vector2(x,-2),p+Vector2(x+2,0),p+Vector2(x,2)]),PAPER,0.9,true)
		"healing": draw_circle(p,2.0,PAPER)
		"flasks":
			draw_rect(Rect2(p+Vector2(-1,-3),Vector2(2,2)),PAPER)
			draw_circle(p+Vector2(0,1),2.1,PAPER)
