extends Control
const FONT=preload("res://general/fonts/alagard.ttf")
var mask:=63
var count:=3
var stage:=0
var opts:=[]
var checks:=[]
var busy:=false

func _ready():
	SaveManager.laboratory=true
	SaveManager.has_active_checkpoint=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var bg=ColorRect.new()
	bg.color=Color("140e16")
	bg.size=Vector2(480,270)
	add_child(bg)
	for i in range(4):
		var opt=OptionButton.new()
		for j in range([5,8,7,5][i]):
			opt.add_item(["Abertura ","Jornadas ","Dados ","Efeito "][i]+(["Vazios","1 arquivo","2 arquivos","3 arquivos","4 arquivos","Inválido","Manter"][j] if i==2 else str(j+1)))
		style(opt,15+114*i,42,109)
		opts.append(opt)
		opt.select([1,3,3,1][i])
	for i in range(6):
		var check=CheckBox.new()
		check.text=str(i+1)
		check.button_pressed=true
		style(check,58+61*i,96,58)
		checks.append(check)
	for i in range(8):
		var b=Button.new()
		b.text=["Título","Jornadas","Encerramento","Homenagem","Efeito","Créditos","Resumo","Pós-jogo"][i]
		style(b,15+114*(i%4),143+36*(i/4),109)
		b.pressed.connect(go.bind(i))
	for row in [["LABORATÓRIO   •   DADOS DE TESTE",10],["Lembranças   •   escolha os lugares da homenagem",72],["F6 para reiniciar  ·  Dados substitui somente os arquivos do laboratório",219]]:
		var title=Label.new()
		title.text=row[0]
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		style(title,0,row[1],480)
		title.add_theme_color_override("font_color",Color("f7cf88"))

func style(b,x,y,w):
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",12)
	b.position=Vector2(x,y)
	b.size=Vector2(w,25)
	add_child(b)

func populate(n:int,bits:int):
	assert(SaveManager.laboratory)
	if not SaveManager.laboratory:return
	var m=SaveManager
	m.has_active_checkpoint=false
	for i in range(4):
		m.erase_slot(i)
		if i>=n:continue
		m.select_slot(i)
		m.prepare_new_game(m.LAST_ALTAR if i>=2 else m.DEFAULT_LEVEL)
		m.journey_seconds=1745+i*3381
		if i>=2:
			m.save_data.x=164
			m.save_data.y=260
			for key in ["nightborne","archdemon","morph_eclipse","malgar_eclipse","ultima_vigilia"]:m.persistent_data["guardian:"+key]=true
			for a in ["dash","morph_roll","double_jump","dash_upgrade"]:m.save_data[a]=true
		if i==1:m.save_data.dash=true
		for j in range(6):
			if (bits if i==2 else [1,10,0,63][i])&(1<<j):m.persistent_data[Memories.remembrance_key(j)]=true
		for j in range(3+i*3):m.persistent_data[Memories.key_for(j)]=true
		for room in WorldMap.rooms.keys().slice(0,5+10*i):m.discovered_areas.append(room)
		m.write_save_data()
	if n==5:
		var file=FileAccess.open(m.slot_path(3),FileAccess.WRITE)
		file.store_string("inválido")
		file.close()
	m.select_slot(0)

func go(i):
	if busy:return
	busy=true
	mask=0
	for j in range(6):
		if checks[j].button_pressed:mask|=1<<j
	var m=SaveManager
	m.opening=opts[0].selected+1
	m.layout_id=opts[1].selected+1
	m.light_id=opts[3].selected+1
	count=opts[2].selected
	if count!=6:populate(count,mask)
	var tree=get_tree()
	if i<=1:
		m.seen_title=i==1
		if i==1:tree.scene_changed.connect(open_slots.bind(tree),CONNECT_ONE_SHOT)
		tree.change_scene_to_file("res://tile_screen/title_screen.tscn")
		return
	if count!=6:populate(3,mask)
	m.select_slot(2)
	if not m.has_valid_save():
		busy=false
		return
	if i==7:
		await m.load_game()
		return
	m.save_data=m.read_save_data()
	m.journey_seconds=m.save_data.get("journey_seconds",0.)
	m.persistent_data=m.save_data.persistent_data
	m.discovered_areas=m.save_data.discovered_areas
	if i==2:
		hide()
		await Memories.play_intro(true)
		await SceneManager.transition_scene("res://levels/epilogue.tscn","",Vector2.ZERO,"up")
		return
	if i>=4:
		var stage_id=i
		tree.scene_changed.connect(func():
			var scene=tree.current_scene
			scene.x=174
			scene.elapsed=13.0 if stage_id==4 else scene.CREDITS_START
			if stage_id==6:scene.credit_time=55
		,CONNECT_ONE_SHOT)
	tree.change_scene_to_file("res://levels/epilogue.tscn")

static func open_slots(tree):
	await tree.create_timer(1.).timeout
	tree.current_scene._choose(0)


