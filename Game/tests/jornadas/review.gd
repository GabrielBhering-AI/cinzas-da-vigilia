extends CanvasLayer
const CATEGORIES = ["Salas","Herói","Chefes","Memórias","Diagnóstico"]
const SKILLS = ["dash","double_jump","morph_roll","dash_upgrade"]
const FLAGS = ["guardian:nightborne","guardian:archdemon","guardian:morph_eclipse","guardian:malgar_eclipse","guardian:ultima_vigilia"]
const FONT = preload("res://general/fonts/alagard.ttf")
var panel=ColorRect.new()
var search=LineEdit.new()
var list=ItemList.new()
var info=Label.new()
var badge=Label.new()
var callbacks=[]
var tab=0
var busy=false
var stage=0
var labels=["Investida","Salto duplo","Rolamento","Investida sombria"]

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=105
	panel.color=Color("100f16fa")
	panel.size=Vector2(480,270)
	add_child(panel)
	for i in range(CATEGORIES.size()):
		var b=Button.new()
		b.text=CATEGORIES[i]
		b.pressed.connect(refresh.bind(i))
		add_control(b,8+93*i,24,90,23)
	add_control(search,9,51,462,22)
	search.placeholder_text="Pesquisar sala, santuário ou comando"
	search.text_changed.connect(func(_value):refresh(tab))
	add_control(list,9,76,462,147)
	list.item_activated.connect(execute)
	add_control(info,10,233,464,36)
	info.clip_text=true
	info.add_theme_font_size_override("font_size",10)
	add_child(badge)
	badge.position=Vector2(328,3)
	badge.add_theme_font_override("font",FONT)
	badge.add_theme_font_size_override("font_size",11)
	badge.add_theme_color_override("font_color",Color("ffcf70"))
	panel.hide()
	toggle()

func add_control(node,x,y,w,h):
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	node.add_theme_font_override("font",FONT)
	node.add_theme_font_size_override("font_size",12)
	panel.add_child(node)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F10 or (panel.visible and event.keycode==KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			toggle()

func toggle():
	if busy or SceneManager.is_transitioning or Memories.mode!="":return
	if not panel.visible and get_tree().paused:return
	panel.visible=not panel.visible
	get_tree().paused=panel.visible
	if panel.visible:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		refresh(tab)
		list.grab_focus()

func add(text,callback):
	if search.text!="" and text.findn(search.text)<0:return
	list.add_item(text)
	list.set_item_tooltip_enabled(list.item_count-1,false)
	callbacks.append(callback)

func hero():
	return get_tree().get_first_node_in_group("Player")

func refresh(index):
	if tab!=index:search.clear()
	tab=index
	list.clear()
	callbacks.clear()
	var p=hero()
	var flags=SaveManager.persistent_data
	match tab:
		0:
			add("Reiniciar sala",visit.bind(SceneManager.get_current_scene_path(),0))
			for path in WorldMap.rooms:
				var data=WorldMap.rooms[path]
				var altar=altar_position(path)
				add(("Santuário   ·   " if altar!=Vector2.ZERO else "")+data.title+"    "+path.get_file(),visit.bind(path,0))
		1:
			if not p:return
			add("Restaurar vida e frascos",refill)
			add("Invencibilidade de teste   "+str(p.has_meta("lab_safe")),shield)
			for j in range(4):
				add(labels[j]+"   "+str(p.get(SKILLS[j])),p.set.bind(SKILLS[j],not p.get(SKILLS[j])))
			for key in p.upgrade_levels:
				add("Melhoria   "+key+"   "+str(p.upgrade_levels[key]),upgrade.bind(key))
			for i in range(5):add("Progressão   ·   "+["Início","Após a Investida","Após o salto duplo","Após o Carcereiro","Após Malgar"][i],progress.bind(i))
		2:
			for i in range(9):
				add(["Vigia da Penumbra","Arauto do Lamento","Carcereiro dos Condenados","Malgar","Nihros","Nethram I","Nethram II","Nethram III","Última Vigília"][i],battle.bind(i))
			for key in FLAGS:add(key+"   "+str(flags.get(key,false)),flip.bind(key))
		3:
			add("Assistir ao encerramento",ending)
			add("Créditos",credits)
			add("Simular vitória   "+str(flags.get(FLAGS[4],false)),flip.bind(FLAGS[4]))
			for j in range(6):
				var key=Memories.remembrance_key(j)
				add(str(Memories.REMEMBRANCES[j][1])+"   "+str(flags.get(key,false)),flip.bind(key))
			for key in ["passage:ecos","switch:ecos","passage:cinzas","switch:cinzas"]:
				add(key+"   "+str(flags.get(key,false)),flip.bind(key))
			for j in range(14):
				var key=Memories.key_for(j)
				add("Vestígio %02d   "%(j+1)+str(flags.get(key,false)),flip.bind(key))
			for count in [1,10,19,29,38]:add("Explorar até "+str(count)+" salas",explore.bind(count))
		4:
			add("Exibir colisões e áreas de dano   "+str(get_tree().debug_collisions_hint),collisions)
			add("Inspecionar salvamento no console",dump_save)
			add("Salvar progresso de teste",SaveManager.persist_progress)
			add("Música   "+str(AudioManager.music_player.stream),dump_save)
			for node in get_tree().current_scene.get_children():
				if node is CharacterBody2D or node.name.contains("Gate"):add(str(node.name)+"   "+str(node.position)+"   "+str(node.get("mode")),dump_save)
	if list.item_count:list.select(0)

func execute(i):
	if i>=callbacks.size() or busy:return
	callbacks[i].call()
	if panel.visible:refresh(tab)

func _process(_delta):
	badge.text="TESTE   ·   F10    "+str(Engine.get_frames_per_second())+" FPS"
	if stage>=2 and not busy:
		var arena=get_tree().current_scene
		var king=arena.get_node_or_null("LichKing") if arena else null
		if king and king.state=="rest":
			if stage==4:
				king._begin_false_victory()
				king._start_ritual()
			else:
				king.hp=king.max_hp*(.64 if stage==2 else .31)
			stage=0
	if not panel.visible:return
	var p=hero()
	info.text=SceneManager.get_current_scene_path().get_file()+"    "+SaveManager.get_file_name()
	if p:info.text+="\n"+str(p.global_position)+"    "+str(p.current_state.name)+"    HP "+str(p.hp)+"    Nós "+str(get_tree().get_node_count())

func dump_save():
	print(SaveManager.read_save_data())
func refill():
	hero().hp=hero().max_hp
	hero().refill_heals()
func shield():
	if hero().has_meta("lab_safe"):hero().remove_meta("lab_safe")
	else:hero().set_meta("lab_safe",true)
func upgrade(key):
	var levels=hero().upgrade_levels.duplicate()
	levels[key]=(int(levels[key])+1)%(3 if key=="flasks" else 4)
	hero().apply_progression(levels,true)
func progress(count):
	for i in range(4):hero().set(SKILLS[[0,1,2,3][i]],i<count)
func flip(key):
	SaveManager.persistent_data[key]=not SaveManager.persistent_data.get(key,false)
func explore(count):
	SaveManager.discovered_areas=WorldMap.rooms.keys().slice(0,count)
	SaveManager.save_data.discovered_areas=SaveManager.discovered_areas
	WorldMap.refresh_known()
func collisions():
	get_tree().debug_collisions_hint=not get_tree().debug_collisions_hint
	for n in get_tree().current_scene.find_children("*","CollisionShape2D",true,false):n.queue_redraw()
func altar_position(path):
	var scene=load(path).get_state()
	for i in range(scene.get_node_count()):
		var instance=scene.get_node_instance(i)
		if instance and instance.resource_path.ends_with("save_point.tscn"):
			for k in range(scene.get_node_property_count(i)):
				if scene.get_node_property_name(i,k)=="position":return scene.get_node_property_value(i,k)
	return Vector2.ZERO
func visit(path,phase):
	toggle()
	busy=true
	stage=phase
	await SceneManager.transition_scene(path,"PlayerSpawn",Vector2.ZERO,"up")
	var altar=altar_position(path)
	if altar!=Vector2.ZERO and hero():hero().global_position=altar-Vector2(0,3)
	busy=false
func battle(i):
	var id=["05_santuario","08_torre","22_guardiao_morph","09_malgar","17_trono"][mini(4,i)]
	SaveManager.persistent_data.erase(FLAGS[mini(4,i)])
	for path in WorldMap.rooms:
		if path.ends_with("/"+id+".tscn"):
			await visit(path,maxi(0,i-4))
			return
func ending():
	toggle()
	SaveManager.record_victory()
	await Memories.play_intro(true)
	await SceneManager.transition_scene("res://levels/epilogue.tscn","",Vector2.ZERO,"up")
func credits():
	toggle()
	await SceneManager.transition_scene("res://levels/epilogue.tscn","",Vector2.ZERO,"up")
	get_tree().current_scene.elapsed=get_tree().current_scene.CREDITS_START

