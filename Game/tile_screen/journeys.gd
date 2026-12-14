extends Control
signal exit_panel
signal launch(index,empty)
const FONT=preload("res://general/fonts/alagard.ttf")
const FIRE=preload("res://levels/aurora_3.png")
const GOLD=Color("eac183")
const ASH=Color("c8b39f")
const PALE=Color("fff1d7")
const EDGE=Color("9b7047")
const INK=Color("140f10f5")
const BUSES=["Master","Music","SFX","UI"]
const NAMES=["Geral","Música","Efeitos","Interface"]
var mode:=0
var sel:=0
var focus:=0
var clock:=0.
var rows:=[]
var notice:=""
var amount:=[]
var locked:=false

func open(which):
	mode=which
	sel=SaveManager.current_slot
	focus=sel if mode==0 else 0
	notice=""
	clock=0
	refresh()
	show()
	locked=true
	modulate.a=0
	await create_tween().tween_property(self,"modulate:a",1.,.26).finished
	locked=false

func refresh():
	rows.clear()
	amount.clear()
	for i in range(SaveManager.SLOTS.size()):
		rows.append(SaveManager.inspect_slot(i))
		amount.append(0.)

func _process(dt):
	if not visible:return
	clock+=dt
	for i in range(rows.size()):
		amount[i]=move_toward(amount[i],float(i==sel),dt*6)
	queue_redraw()

func slot(i:int)->Rect2:
	match SaveManager.layout_id:
		6:return Rect2(22+i%2*221,39+i/2*92,215,86)
		8:return Rect2(144,36+47*i,327,43)
		_:return Rect2(46,36+47*i,388,43)
func box(i:int)->Rect2:
	match mode:
		0:
			if i<4:return slot(i)
			if i==7:return Rect2(174,231,132,24)
			return Rect2(24+(i-4)*147,231,139,24)
		1:return Rect2(115,61+i*28,250,22)
		2:return Rect2(165,234,150,26)
		_:return Rect2(116+i*131,155,117,26)

func active()->Array:
	match mode:
		0:
			if focus<4: return [0,1,2,3,7]
			if rows[sel].bad: return [5,6]
			if rows[sel].data.is_empty(): return [4,5]
			return [4,5,6]
		1:return [0,1,2,3,5]
		2:return [0]
		_:return [0,1]

func point(i):
	if i==focus:return
	focus=i
	if mode==0 and i<4:
		sel=i
		notice=""
	AudioManager.play_ui(AudioManager.ui_hover)

func cancel():
	if mode==3 or (mode==0 and focus>=4 and focus!=7):
		mode=0
		focus=sel
	else:
		locked=true
		exit_panel.emit()

func accept():
	AudioManager.play_ui(AudioManager.ui_confirm)
	if mode==3:
		if focus==1:
			notice="Jornada excluída." if SaveManager.erase_slot(sel) else "Não foi possível excluir."
			refresh()
		cancel()
	elif mode==0:
		match focus:
			4:
				locked=true
				launch.emit(sel,rows[sel].data.is_empty())
			5,7:
				cancel()
			6:
				mode=3
				focus=0
			_:
				focus=5 if rows[sel].bad else 4
	else:
		cancel()

func _input(e):
	if not visible or locked or e.is_echo():return
	if e is InputEventJoypadButton and e.pressed:
		var pad={JOY_BUTTON_A:"ui_accept",JOY_BUTTON_B:"ui_cancel",JOY_BUTTON_DPAD_UP:"ui_up",JOY_BUTTON_DPAD_DOWN:"ui_down",JOY_BUTTON_DPAD_LEFT:"ui_left",JOY_BUTTON_DPAD_RIGHT:"ui_right"}
		if not pad.has(e.button_index):return
		var mapped:=InputEventAction.new()
		mapped.action=pad[e.button_index]
		mapped.pressed=true
		e=mapped
	var choices:=active()
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		if mode==0 and focus>=4 and focus!=7 and e is InputEventMouseButton and e.pressed and e.button_index==1:
			for index in range(4):
				if slot(index).has_point(e.position):
					point(index)
					accept()
					get_viewport().set_input_as_handled()
					return
		for i in choices:
			if not box(i).has_point(e.position):continue
			point(i)
			if e is InputEventMouseButton and e.pressed and e.button_index==1:
				get_viewport().set_input_as_handled()
				if mode==1 and i<4:
					AudioManager.set_bus_volume(BUSES[i],clampf((e.position.x-215)/146,0,1))
				else:accept()
			return
		return
	var dx:=int(e.is_action_pressed("ui_right"))-int(e.is_action_pressed("ui_left"))
	var dy:=int(e.is_action_pressed("ui_down"))-int(e.is_action_pressed("ui_up"))
	if e.is_action_pressed("ui_cancel"):cancel()
	elif e.is_action_pressed("ui_accept") or e.is_action_pressed("action"):accept()
	elif dx!=0 and mode==1 and focus<4:
		var bus=BUSES[focus]
		AudioManager.set_bus_volume(bus,clampf(AudioManager.get_bus_volume(bus)+dx*.05,0,1))
	elif dx or dy:
		if mode==0 and SaveManager.layout_id==6 and focus<4 and dy and focus+dy*2 in range(4):point(focus+dy*2)
		else:point(choices[posmod(choices.find(focus)+dx+dy,choices.size())])
	elif mode==0 and e is InputEventKey and e.pressed and e.keycode==KEY_DELETE and 6 in choices:
		focus=6
		accept()
	else:return
	get_viewport().set_input_as_handled()

func label(value,x,y,w,px,color,align=HORIZONTAL_ALIGNMENT_CENTER):
	while px>9 and FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	if FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
		while value.length()>0 and FONT.get_string_size(value+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:value=value.left(-1)
		value+="…"
	draw_string(FONT,Vector2(x,y),value,align,w,px,color)
func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r]),c)
func rule(x,y,w):
	draw_line(Vector2(x,y),Vector2(x+w,y),EDGE)
	diamond(Vector2(x+w/2,y),3,GOLD)
func action(i,text):
	var r:=box(i)
	draw_rect(r,EDGE,false,1)
	if focus==i:
		draw_rect(r,Color("49212a"))
		draw_rect(r,EDGE,false,1)
	label(text,r.position.x,r.position.y+17,r.size.x,13,GOLD if focus==i else ASH)

func _draw():
	var style:=SaveManager.layout_id
	draw_rect(Rect2(0,0,480,270),Color(.035,.022,.033,.47 if style==8 and mode==0 else .81))
	if mode==3:
		draw_rect(Rect2(63,68,354,135),INK)
		preload("res://00_global/medieval.gd").frame(self,Rect2(63,68,354,135))
		label("EXCLUIR JORNADA %02d?"%(sel+1),0,99,480,18,GOLD)
		label("Todo o progresso desta jornada será perdido.",0,121,480,13,PALE)
		label("Esta ação não poderá ser desfeita.",0,138,480,12,ASH)
		action(0,"Cancelar")
		action(1,"Excluir")
		return
	if mode==1:
		draw_rect(Rect2(89,20,302,230),INK)
		label("Configurações",0,49,480,21,GOLD)
		for i in range(4):
			var y:=int(box(i).position.y)
			label(NAMES[i],118,y+16,90,13,GOLD if focus==i else ASH,HORIZONTAL_ALIGNMENT_LEFT)
			draw_rect(Rect2(215,y+10,146,2),EDGE)
			diamond(Vector2(215+146*AudioManager.get_bus_volume(BUSES[i]),y+11),5,GOLD if focus==i else ASH)
		action(5,"Voltar")
		return
	if mode==2:
		draw_rect(Rect2(72,0,336,270),INK)
		const ROLL=preload("res://levels/epilogue.gd").CREDITS
		var y:=31.0-fmod(maxf(0.,clock-1.5)*20.,ROLL.size()*24.+180.)
		for line in ROLL:
			if y>10 and y<222:
				var tint:Color=GOLD if line[1]==12 else PALE
				tint.a*=smoothstep(10.,28.,y)*smoothstep(222.,205.,y)
				label(line[0],80,roundi(y),320,16 if line[1]>=19 else (11 if line[1]==12 else 14),tint)
			y+=24.
		action(0,"Voltar")
		return
	var center:=307 if style==8 else 240
	preload("res://00_global/medieval.gd").frame(self)
	preload("res://00_global/medieval.gd").title(self,Vector2(center,23),93,73)
	label("Suas Jornadas",center-90,30,180,19,GOLD)
	for i in range(rows.size()):card(i,style)
	if focus<4 or focus==7:
		action(7,"Voltar")
	else:
		if not rows[sel].bad:
			action(4,"Iniciar jornada" if rows[sel].data.is_empty() else "Jogar")
		action(5,"Voltar")
		if 6 in active(): action(6,"Excluir jornada")
	if notice!="": label(notice,15,253,154,11,GOLD)

func card(i,style):
	var r:=slot(i)
	var item=rows[i]
	var data:Dictionary=item.data
	var empty:=data.is_empty()
	var hot:float=amount[i]
	var edge:Color=(Color("9b7047") if item.won else Color("715047")).lerp(GOLD,hot)
	if style==3:edge=Color("736e70").lerp(PALE,hot)
	draw_rect(r,Color("110d12d9" if style==8 else "150f12ef").lerp(Color("49212afa"),hot))
	if style!=1:
		draw_rect(r,edge,false,1)
	else:draw_line(r.position+Vector2.DOWN*42,r.end,edge)
	if style==3 or style==5:
		draw_rect(r.grow(-3),Color(edge,.4),false,1)
		for corner in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
			diamond(corner,4 if style==5 else 2,edge)
	var x:=r.position.x
	var y:=r.position.y
	var pos:=Vector2(x+23,y+22)
	if style==2:
		draw_rect(Rect2(pos.x-7,pos.y-6,14,16),edge,false,2)
		draw_arc(pos-Vector2(0,6),6,PI,TAU,12,edge,2)
		draw_rect(Rect2(pos.x-10,pos.y+10,20,2),edge)
		diamond(pos,4,GOLD if not empty else EDGE)
	elif style!=1:
		var cell:=FIRE.get_width()/8
		var frame:=0 if empty else int(clock*14+i*9)%64
		draw_texture_rect_region(FIRE,Rect2(pos-Vector2(19,22),Vector2(38,38)),Rect2(frame%8*cell,frame/8*cell,cell,cell),Color(.39,.35,.39,.75) if empty else (GOLD if item.won else Color.WHITE))
	var l:=x+(13 if style==1 else 43)
	var end:=r.end.x-12
	var grid:bool=style==6
	var ink:=GOLD if item.won or hot>.5 else PALE
	label("Jornada %02d"%(i+1),l,y+17,86,14,ink,HORIZONTAL_ALIGNMENT_LEFT)
	if empty:
		label("Arquivo ilegível" if item.bad else "Jornada vazia",l,y+34,127,11,ASH,HORIZONTAL_ALIGNMENT_LEFT)
		label("Sem cópia válida" if item.bad else "Iniciar uma nova jornada",l,y+(66 if grid else 26),end-l,12,ASH,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var room:Dictionary=WorldMap.rooms.get(data.scene_path,{})
	var region:="Domínio do Eclipse" if room.get("region",1)==2 else "Terras Abandonadas"
	var a:=x+10 if grid else l+99
	var dy:=33 if grid else 0
	var mid:=end-a-(69 if grid else 81)
	label(region,a,y+17+dy,mid,12,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	label(room.get("title","Limiar"),a,y+33+dy,mid+(34 if grid else (-51 if style==7 else 0)),11,ASH,HORIZONTAL_ALIGNMENT_LEFT)
	label("JORNADA CONCLUÍDA" if item.won else ("Recuperada" if item.recovered else "Em jornada"),l,y+33,96,10,ink if item.won else ASH,HORIZONTAL_ALIGNMENT_LEFT)
	label(SaveManager.duration(data),end-(68 if grid else 81),y+17+dy,68 if grid else 81,12,PALE,HORIZONTAL_ALIGNMENT_RIGHT)
	label(("%d/6   ·   "%item.count if style in [4,7] else "")+str(item.percent)+"%",end-75,y+33+dy,75,11,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	if style==7 and not grid:
		label("Lembranças",end-128,y+33,53,10,ASH,HORIZONTAL_ALIGNMENT_RIGHT)
	if style==7 or style==5:
		draw_rect(Rect2(a,y+37,end-a,1),EDGE)
		draw_rect(Rect2(a,y+37,(end-a)*item.percent/100.,1),GOLD)


