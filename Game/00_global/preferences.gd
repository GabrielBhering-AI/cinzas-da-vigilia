extends CanvasLayer

signal dismissed
const FONT=preload("res://general/fonts/alagard.ttf")
const FILE="user://preferencias.cfg"
const TABS=["Áudio","Vídeo","Controles","Acessibilidade"]
const BUSES=["Master","Music","SFX","Ambience","UI"]
const ACTIONS=["left","right","up","down","jump","attack","dash","morph_roll","heal","action","map","inventory","journal","pause"]
const LABELS=[
	["Geral","Música","Efeitos","Ambiente","Interface"],
	["Exibição","Resolução da janela","Sincronização vertical","Limite de FPS"],
	["Esquerda","Direita","Cima","Agachar","Salto","Ataque","Habilidade 1","Habilidade 2","Cura","Interação","Mapa","Inventário","Diário","Pausa"],
	["Tremor da câmera","Flashes reduzidos","Velocidade do texto","Texto ampliado"]
]
const WINDOWS=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1440,810),Vector2i(1600,900),Vector2i(1920,1080)]
const LIMITS=[0,30,60,90,120,144,165,240]
const DEFAULTS=[1,2,1,0,4,0,1,0]
const GOLD=Color("ffd68c")
const INK=Color("181116")
var values=DEFAULTS.duplicate()
var original={}
var custom={}
var hint_cache={}
var page=0
var index=0
var capturing=false
var warning=""
var pending=[]
var timeout=0.
var board=Control.new()
var preview_active=false
var shake:float:
	get:return values[4]*.25
var flash:float:
	get:return .34 if values[5] else 1.
var duration:float:
	get:return [1.38,1.,.84][values[6]]

func _ready():
	layer=110
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(board)
	board.size=Vector2(480,270)
	board.mouse_filter=Control.MOUSE_FILTER_STOP
	board.draw.connect(paint)
	hide()
	for pair in [["map",KEY_M],["inventory",KEY_I],["journal",KEY_J]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			add_key(pair[0],pair[1])
	for action in ACTIONS:original[action]=InputMap.action_get_events(action)
	var cfg=ConfigFile.new()
	if cfg.load(FILE)==OK:
		var stored=cfg.get_value("geral","opcoes",[])
		if stored is Array and stored.size()==DEFAULTS.size():
			for i in range(stored.size()):
				if stored[i] is int and stored[i]>=0 and stored[i]<[3,5,2,8,5,2,3,2][i]:values[i]=stored[i]
		# Restore bindings as a group so swapped defaults survive reopening.
		var requested={}
		for action in ACTIONS:
			var code=cfg.get_value("teclas",action,0)
			if code is int and code>0 and code!=KEY_ESCAPE:
				requested[action]=code
				InputMap.action_erase_events(action)
		for action in requested:
			if conflict(action,requested[action])!="":
				for key in requested:
					InputMap.action_erase_events(key)
					for old in original[key]:InputMap.action_add_event(key,old)
				custom.clear()
				break
			bind_key(action,requested[action])
		apply_video()
	Input.joy_connection_changed.connect(device_changed)

func device_changed(_id,connected):
	if visible and not connected:
		capturing=false
		warning="Controle desconectado. Use o teclado ou o mouse."
		board.queue_redraw()

func store():
	if SaveManager.laboratory:return
	var cfg=ConfigFile.new()
	cfg.set_value("geral","opcoes",pending if preview_active else values)
	for action in custom:cfg.set_value("teclas",action,custom[action])
	if cfg.save(FILE)!=OK:warning="Falha ao guardar preferências."

func apply_video():
	if DisplayServer.get_name()=="headless":return
	var window=get_window()
	window.mode=Window.MODE_WINDOWED
	window.borderless=values[0]==2
	window.size=WINDOWS[values[1]].min(DisplayServer.screen_get_usable_rect(window.current_screen).size)
	window.move_to_center()
	if values[0]==1:window.mode=Window.MODE_FULLSCREEN
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values[2] else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=LIMITS[values[3]]

func resolve_video(keep):
	if not keep:
		values=pending.duplicate()
		apply_video()
	preview_active=false
	pending=[]
	store()
	board.queue_redraw()

func _process(delta):
	if preview_active:
		timeout-=delta
		if timeout<=0:resolve_video(false)
		board.queue_redraw()

func add_key(action,code):
	var key=InputEventKey.new()
	key.physical_keycode=code
	InputMap.action_add_event(action,key)

func bind_key(action,code):
	InputMap.action_erase_events(action)
	for event in original[action]:
		if not event is InputEventKey:InputMap.action_add_event(action,event)
	add_key(action,code)
	if action=="pause" and code!=KEY_ESCAPE:add_key(action,KEY_ESCAPE)
	custom[action]=code
	hint_cache.clear()

const Book=preload("res://00_global/abilities.gd")
func action_label(i):
	var p=get_tree().get_first_node_in_group("Player")
	if p and i in [6,7]:
		var id="dash" if i==6 else "morph_roll"
		if p.has_ability(id):return Book.DATA[id].title
	return LABELS[2][i]

func conflict(action,code):
	if code in [KEY_ESCAPE,KEY_F10,KEY_F9,KEY_R,KEY_H,KEY_ENTER,KEY_BACKSPACE,KEY_DELETE,KEY_TAB,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return "Tecla reservada"
	for other in ACTIONS:
		if other==action:continue
		for event in InputMap.action_get_events(other):
			if event is InputEventKey and code in [event.physical_keycode,event.keycode]:return "Em uso por "+action_label(ACTIONS.find(other))
	return ""

func key_name(action):
	var names=[]
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key=event.physical_keycode if event.physical_keycode else event.keycode
			names.append("Espaço" if key==KEY_SPACE else OS.get_keycode_string(key))
	return " / ".join(names)

func display_text(text):
	if custom.is_empty() or text=="ATAQUE, RECUO E SALTO":return text
	if hint_cache.has(text):return hint_cache[text]
	var result=text
	var keys=["A","D","W","S","ESPAÇO / Z","X","SHIFT / C","Q","F","E","M","I","J","ESC"]
	for i in range(ACTIONS.size()):
		if not custom.has(ACTIONS[i]):continue
		var regex=RegEx.new()
		regex.compile("\\b"+keys[i]+"\\b")
		result=regex.sub(result,"§"+str(i)+"§",true)
	for i in range(ACTIONS.size()):
		if result.contains("§"+str(i)+"§"):result=result.replace("§"+str(i)+"§",key_name(ACTIONS[i]))
	hint_cache[text]=result
	return result

var style_id=2
var drag=-1
var hover=-1
func sliding(i):
	return page==0 or (page==3 and i==0)
func slide(x):
	var t=clampf((x-207.)/151.,0.,1.)
	if page==0:AudioManager.set_bus_volume(BUSES[drag],snappedf(t,.01))
	else:values[4]=roundi(4*t)
	board.queue_redraw()
func open():
	drag=-1
	hover=-1
	page=0
	index=0
	capturing=false
	warning=""
	show()
	board.queue_redraw()

func exit_menu():
	hide()
	dismissed.emit()

func change_tab(direction):
	page=posmod(page+direction,4)
	index=0
	warning=""

func reset_page():
	if page==2:
		for action in ACTIONS:
			InputMap.action_erase_events(action)
			for ev in original[action]:InputMap.action_add_event(action,ev)
		custom.clear()
		hint_cache.clear()
	elif page==0:
		for bus in BUSES:AudioManager.set_bus_volume(bus,1.)
	elif page==1:
		pending=values.duplicate()
		for j in range(4):values[j]=DEFAULTS[j]
		preview_active=true
		timeout=15
		apply_video()
	else:
		for j in range(4,8):values[j]=DEFAULTS[j]
	store()

func change(step):
	warning=""
	var count=LABELS[page].size()
	if index==count:
		reset_page()
	elif index>count:
		exit_menu()
	elif page==0:
		var bus=BUSES[index]
		AudioManager.set_bus_volume(bus,clampf(AudioManager.get_bus_volume(bus)+step*.05,0,1))
	elif page==2:
		capturing=true
	elif page==1:
		pending=values.duplicate()
		values[index]=posmod(values[index]+step,[3,5,2,8][index])
		preview_active=index<2
		timeout=15
		apply_video()
	else:
		values[4+index]=posmod(values[4+index]+step,[5,2,3,2][index])
	store()

func rect(i):
	var count=LABELS[page].size()
	if i>=count:return Rect2(56+(i-count)*195,232,173,24)
	if page==2:return Rect2(21+222*(i/7),64+21*(i%7),216,20)
	return Rect2(57,67+28*i,366,25)

func _input(event):
	if not visible:return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index==1 and not event.pressed:
		if drag>=0:
			slide(event.position.x)
			drag=-1
			store()
		return
	if drag>=0:
		if event is InputEventMouseMotion:slide(event.position.x)
		elif event.is_action_pressed("ui_cancel"):
			drag=-1
			store()
		return
	if event is InputEventMouseMotion:
		hover=-1
		for i in range(LABELS[page].size()+2):
			if rect(i).has_point(event.position):hover=i
		board.queue_redraw()
		return
	if event.is_echo():return
	if OS.has_feature("editor") and event is InputEventKey and event.pressed and event.keycode==KEY_F7 and not capturing:
		style_id=posmod(style_id+1,5)
		board.queue_redraw()
		return
	if event is InputEventJoypadButton and event.pressed:
		var pad={JOY_BUTTON_DPAD_UP:"ui_up",JOY_BUTTON_DPAD_DOWN:"ui_down",JOY_BUTTON_DPAD_LEFT:"ui_left",JOY_BUTTON_DPAD_RIGHT:"ui_right"}
		if pad.has(event.button_index):
			var mapped=InputEventAction.new()
			mapped.action=pad[event.button_index]
			mapped.pressed=true
			event=mapped
	board.queue_redraw()
	var click=event is InputEventMouseButton and event.pressed and event.button_index==1
	var confirm=event.is_action_pressed("ui_accept") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_A)
	var cancel=event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B)
	if preview_active:
		if confirm or cancel:resolve_video(confirm)
		elif click and Rect2(100,148,280,32).has_point(event.position):resolve_video(event.position.x<240)
		return
	if capturing:
		if cancel or (click and rect(15).has_point(event.position)):
			capturing=false
			warning=""
		elif event is InputEventKey and event.pressed:
			var code=event.physical_keycode if event.physical_keycode else event.keycode
			warning=conflict(ACTIONS[index],code)
			if warning=="":
				bind_key(ACTIONS[index],code)
				capturing=false
				store()
		return
	var count=LABELS[page].size()
	if cancel:
		exit_menu()
	elif click:
		if event.position.y>=32 and event.position.y<59 and event.position.x>=20 and event.position.x<460:
			change_tab(int((event.position.x-20)/110)-page)
			return
		for j in range(count+2):
			if rect(j).has_point(event.position):
				index=j
				if j>=count or page==2:change(1)
				elif sliding(j):
					if event.position.x>=198 and event.position.x<=367:
						drag=j
						slide(event.position.x)
				elif event.position.x>=210 and event.position.x<=241:change(-1)
				elif event.position.x>=391 and event.position.x<=422:change(1)
				return
	elif confirm:change(1)
	elif event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_page_down"):change_tab(1)
	elif event.is_action_pressed("ui_page_up"):change_tab(-1)
	elif event.is_action_pressed("ui_up"):index=posmod(index-1,count+2)
	elif event.is_action_pressed("ui_down"):index=posmod(index+1,count+2)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step=1 if event.is_action_pressed("ui_right") else -1
		if index>=count or page==2:change_tab(step)
		else:change(step)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_RIGHT_SHOULDER:change_tab(1)
		if event.button_index==JOY_BUTTON_LEFT_SHOULDER:change_tab(-1)

func value(i):
	match page:
		0:return str(roundi(100*AudioManager.get_bus_volume(BUSES[i])))+"%"
		1:
			var size=WINDOWS[values[1]]
			return [["Janela","Tela cheia","Sem bordas"][values[0]],"%d × %d"%[size.x,size.y],"Sim" if values[2] else "Não","Livre" if values[3]==0 else str(LIMITS[values[3]])][i]
		2:return "Pressione..." if capturing and index==i else key_name(ACTIONS[i])
		_:return [str(values[4]*25)+"%","Sim" if values[5] else "Não",["Lenta","Normal","Rápida"][values[6]],"Sim" if values[7] else "Não"][i]

func label(text,x,y,width,size=13,color=Color("f4e4ca"),align=HORIZONTAL_ALIGNMENT_CENTER):
	board.draw_string(FONT,Vector2(x,y),text,align,width,size,color)

func paint():
	var gold=Color(["dfbd95","f4cb75","eac183","f5e5ce","ffc78b"][style_id])
	var edge=Color(["886654","a77c39","9b7047","625959","aa4145"][style_id])
	var hot=Color(["402628","47311b","49212a","322e31","721830"][style_id])
	board.draw_rect(Rect2(0,0,480,270),Color(["110e13ee","170f09f8","120e13f5","100f12fc","1c0b12f5"][style_id]))
	if style_id!=3:board.draw_rect(Rect2(8,6,464,258),edge,false,1)
	if style_id in [1,2]:
		board.draw_rect(Rect2(12,10,456,250),Color(edge,.45),false,1)
		for x in [12,468]:
			for y in [10,260]:
				var pos=Vector2(x,y)
				var dx=Vector2(1 if x==12 else -1,0)
				var dy=Vector2(0,1 if y==10 else -1)
				board.draw_polyline(PackedVector2Array([pos+dx*34,pos,pos+dy*27]),gold,1)
				if style_id==2:
					board.draw_polyline(PackedVector2Array([pos+dx*20,pos+(dx+dy)*6,pos+dy*20]),gold,1)
	if style_id in [1,2,4]:
		for sign_x in [-1,1]:
			board.draw_line(Vector2(240+sign_x*72,21),Vector2(240+sign_x*174,21),edge,1)
			var c=Vector2(240+sign_x*72,21)
			board.draw_colored_polygon(PackedVector2Array([c+Vector2(-5,0),c+Vector2(0,-3),c+Vector2(5,0),c+Vector2(0,3)]),gold)
	label("Configurações",0,27,480,18,gold)
	for i in range(4):
		var tx=20+110*i
		if page==i:
			if style_id!=3:board.draw_rect(Rect2(tx,35,110,22),hot)
			board.draw_rect(Rect2(tx+5,56,100,1),gold)
		label(TABS[i],tx,51,110,13,gold if page==i else Color("c6b6aa"))
	var count=LABELS[page].size()
	for i in range(count+2):
		var box=rect(i)
		var x=box.position.x
		var y=box.position.y
		var focus=index==i
		if focus or hover==i:
			board.draw_rect(box,hot if focus else Color(hot,.48))
		if focus or i>=count:
			if style_id!=3:board.draw_rect(box,gold if focus else edge,false,1)
			if focus:board.draw_rect(Rect2(x,y,3,box.size.y),gold)
		if i>=count:
			label("Restaurar padrões" if i==count else "Voltar",x,y+16,box.size.x,12,gold)
			continue
		var baseline=y+(14 if page==2 else 17)
		label(action_label(i) if page==2 else LABELS[page][i],x+9,baseline,157,(10 if i in [6,7] else 12) if page==2 else 13,Color("ffefd6") if focus else Color("e6d8c9"),HORIZONTAL_ALIGNMENT_LEFT)
		if sliding(i):
			var t=clampf(AudioManager.get_bus_volume(BUSES[i]) if page==0 else shake,0,1)
			var at=Vector2(207+151*t,y+12)
			board.draw_rect(Rect2(207,y+10,151,4),Color("54413b"))
			board.draw_rect(Rect2(207,y+10,151*t,4),gold if style_id!=4 else Color("e24b52"))
			board.draw_circle(at,6,INK)
			board.draw_circle(at,5,gold)
			board.draw_circle(at,3,hot)
			board.draw_circle(at,1.5,gold)
			label(value(i),365,baseline,49,13,gold,HORIZONTAL_ALIGNMENT_RIGHT)
		elif page==2:label(value(i),x+4,baseline,box.size.x-12,12,gold,HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			for side in [-1,1]:
				var c=Vector2(316+side*91,y+12)
				board.draw_polyline(PackedVector2Array([c+Vector2(-side*3,-5),c+Vector2(side*3,0),c+Vector2(-side*3,5)]),gold,2)
			label(value(i),243,baseline,146,13,gold)

	var hint="Tab   •   Categoria       Setas   •   Ajustar       Esc   •   Voltar"
	if page==2 and index in [4,6]:
		var p=get_tree().get_first_node_in_group("Player")
		if p and index==4 and p.has_ability("double_jump"):hint="No ar   •   "+Book.DATA.double_jump.title
		if p and index==6 and p.has_ability("dash_upgrade"):hint=Book.DATA.dash.title+"   •   "+Book.DATA.dash_upgrade.title
	if capturing:hint="Pressione uma tecla ou Esc para cancelar"
	label(warning if warning else hint,10,223,460,11,GOLD)
	if preview_active:
		board.draw_rect(Rect2(0,0,480,270),Color("090609dd"))
		board.draw_rect(Rect2(78,86,324,104),INK)
		board.draw_rect(Rect2(78,86,324,104),GOLD,false,1)
		label("Manter esta imagem?",0,115,480,18,GOLD)
		label("Reversão automática em %d s"%ceili(timeout),0,138,480)
		label("Enter   Manter",100,168,140,13,GOLD)
		label("Esc   Reverter",240,168,140,13)

