extends Control
## The last walk uses the same movement and interaction bindings as the campaign.
const FONT := preload("res://general/fonts/alagard.ttf")
const HERO := preload("res://player/sprites/hero_v29.png")
const STONE := preload("res://00_global/lore/memorial_v3/20.png")
const SWORD := preload("res://00_global/lore/memorial_v3/11.png")
const WOODS := preload("res://levels/01_terras_abandonadas/art/v71/01_vila_trees2.png")
const GOLD := Color("ffdb91")
const IVORY := Color("fff0d4")
const SHRINE := 324.0
const FLOOR_Y := 215.0
const NIGHT := Color("151225")
var x := 64.0
var facing := 1
var walking := false
var clock := 0.0
var elapsed := -1.0
var finished := false
var complete := false
var saved := false
var leaving := false
var memories := 0
var shortcuts := 0
var story: Array[String] = []
var back := Button.new()
var rubble := PackedVector2Array()

func _ready() -> void:
	var p := get_tree().get_first_node_in_group("Player")
	if is_instance_valid(p): p.queue_free()
	Messages.input_hint_changed.emit("")
	Memories.clear_remembrance()
	AudioManager.play_music(preload("res://audio/music/forest_01.ogg"))
	memories = Memories.remembrance_count()
	complete = memories == Memories.REMEMBRANCES.size()
	saved = bool(SaveManager.read_save_data().get("persistent_data",{}).get("guardian:ultima_vigilia",false))
	for key in ["ecos","cinzas"]:
		if SaveManager.persistent_data.get("switch:"+key,false): shortcuts += 1
	story.append("A última brasa ainda ardia na palma da minha mão.")
	story.append("Por um instante, tive medo de abrir os dedos.")
	if complete:
		story.append("Então ouvi meus irmãos. Desta vez, lembro cada voz.")
		story.append("“Você jurou proteger quem vivia sob a luz.”")
	else:
		story.append("Na vila, alguém abriu uma janela.")
	story.append("Soltei a brasa. Ao longe, um sino chamou os vivos.")
	story.append("Pela primeira vez em séculos, o reino amanheceu.")
	var rng := RandomNumberGenerator.new()
	rng.seed = 760
	for i in range(135): rubble.append(Vector2(rng.randi_range(0,479),rng.randi_range(1,15)))
	back.text = "Voltar ao menu"
	back.position = Vector2(161,231)
	back.size = Vector2(158,26)
	back.add_theme_font_override("font",FONT)
	back.add_theme_font_size_override("font_size",13)
	back.add_theme_color_override("font_color",IVORY)
	for kind in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("201723") if kind == "normal" else Color("3c2630")
		box.border_color = GOLD if kind != "normal" else Color("936448")
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		back.add_theme_stylebox_override(kind,box)
	back.hide()
	back.pressed.connect(_return_to_title)
	add_child(back)

func _return_to_title() -> void:
	if leaving: return
	leaving = true
	await SceneManager.transition_scene("res://tile_screen/title_screen.tscn","",Vector2.ZERO,"up")

func _input(event: InputEvent) -> void:
	if leaving or SceneManager.is_transitioning or event.is_echo(): return
	if not (event.is_action_pressed("action") or event.is_action_pressed("ui_accept")): return
	get_viewport().set_input_as_handled()
	if finished:
		_return_to_title()
	elif elapsed < 0 and absf(x-SHRINE) < 44:
		walking = false
		elapsed = 0.0
		facing = 1
		AudioManager.play_ui(Memories.DISCOVERY_SOUND)
	elif elapsed >= 0 and fmod(elapsed,4.5)>0.45:
		elapsed = (floorf(elapsed/4.5)+1.0)*4.5

func _process(delta: float) -> void:
	if SceneManager.is_transitioning or leaving: return
	clock += delta
	if elapsed < 0:
		var direction := Input.get_axis("left","right")
		if direction == 0: direction = Input.get_axis("ui_left","ui_right")
		walking = absf(direction)>0.05
		if walking:
			facing = 1 if direction>0 else -1
			x = clampf(x+direction*delta*86.0,24,SHRINE-24)
	elif not finished:
		elapsed += delta
		x = move_toward(x,SHRINE-34,32.0*delta)
		if elapsed >= story.size()*4.5:
			finished = true
			back.show()
			back.grab_focus()
	queue_redraw()

func _caption(line: String, y: int, px: int, tint: Color) -> void:
	var pos := Vector2(0,y)
	draw_string_outline(FONT,pos,line,HORIZONTAL_ALIGNMENT_CENTER,480,px,3,Color(NIGHT,tint.a*0.92))
	draw_string(FONT,pos,line,HORIZONTAL_ALIGNMENT_CENTER,480,px,tint)

func _knight(at: float,frame: int,side: int,tint: Color) -> void:
	draw_set_transform(Vector2(roundf(at),FLOOR_Y-39),0,Vector2(side,1))
	var src := Rect2((frame%16)*80,floori(frame/16.0)*80,80,80)
	draw_texture_rect_region(HERO,Rect2(-40,-40,80,80),src,tint)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _horizon(dawn: float) -> void:
	var forest := preload("res://levels/01_terras_abandonadas/art/01_vila_bg.png")
	draw_texture_rect_region(forest,Rect2(0,0,480,216),Rect2(200,0,480,198),Color("8b8197").lerp(Color("ffdeab"),dawn))
	draw_rect(Rect2(0,0,480,216),Color(0.09,0.04,0.16,0.26*(1.0-dawn)))
	for band in range(24):
		draw_rect(Rect2(0,band*9,480,9),Color(1.0,0.62,0.31,dawn*0.22*(1.0-band/24.0)))

func _draw() -> void:
	var dawn := smoothstep(0,story.size()*4.5-4,elapsed)
	_horizon(dawn)
	draw_texture_rect_region(preload("res://levels/01_terras_abandonadas/art/01_vila_terrain.png"),Rect2(0,FLOOR_Y,480,58),Rect2(180,240,480,58))
	for i in range(42):
		var pos := Vector2(fposmod(31*i+clock*6,480),FLOOR_Y-fposmod(75*i+clock*(8+i%9),170))
		draw_rect(Rect2(pos,Vector2(1,2)),Color(GOLD,0.45+0.32*sin(clock*2+i)))
	draw_texture(STONE,Vector2(SHRINE-32,FLOOR_Y-55))
	draw_texture(SWORD,Vector2(142,FLOOR_Y-55))
	_knight(x,12+int(clock*10)%8 if walking else 0,facing,Color.WHITE)
	if complete and elapsed >= 7:
		var alpha := smoothstep(7,10,elapsed)*(1.0-smoothstep(16,20,elapsed))
		for at in [51,92,134,206,389,435]:
			_knight(at,0,1 if at<SHRINE else -1,Color(0.68,0.91,1.0,alpha*0.63))
	var release_time := (story.size()-2)*4.5
	var offering := smoothstep(release_time,release_time+2.8,elapsed)
	var light := Vector2(x+facing*14,FLOOR_Y-30).lerp(Vector2(SHRINE,161),offering)
	var height := 18.0+offering*14.0
	for i in range(9):
		draw_circle(light-Vector2(0,9),48-i*5,Color(1,0.55,0.12,0.038))
	for i in range(3):
		var h := height*(1.0-i*0.24)
		var radius := h*0.34
		var sway := sin(clock*6+i)*h*0.18
		var tongue := PackedVector2Array([light+Vector2(-radius,0),light+Vector2(-radius,-h*0.46),light+Vector2(sway,-h),light+Vector2(radius*0.35,-h*0.55),light+Vector2(radius,-h*0.65),light+Vector2(radius,0),light+Vector2(0,3)])
		draw_colored_polygon(tongue,[Color("f36737"),Color("ffc14f"),Color("fff3bb")][i])
	for i in range(10):
		var rise := fposmod(clock*17+i*9,48)
		draw_circle(light+Vector2(sin(clock+i+rise*0.09)*8,-rise),1,Color(1,0.8,0.45,1.0-rise/48.0))
	if finished:
		draw_rect(Rect2(0,0,480,82),Color(NIGHT,0.51))
		_caption("EPÍLOGO    •    CINZAS DA VIGÍLIA",22,11,GOLD)
		_caption("Os nomes da Ordem" if complete else "A primeira aurora",50,23,IVORY)
		_caption("Lembranças  %d / 6      •      Atalhos secretos  %d / 2" % [memories,shortcuts],71,12,GOLD)
		if not saved: _caption("Não foi possível registrar a vitória.",105,12,IVORY)
	elif elapsed < 0:
		_caption("EPÍLOGO",29,12,GOLD)
		_caption("O último juramento",55,22,IVORY)
		_caption("[E]  Devolver a brasa" if absf(x-SHRINE)<44 else "A / D    •    Caminhe até o memorial",248,13,GOLD)
	else:
		var index := mini(story.size()-1,int(elapsed/4.5))
		var t := fmod(elapsed,4.5)
		var alpha := smoothstep(0,0.55,t)*(1.0-smoothstep(4,4.5,t))
		_caption(story[index],48,15,Color(IVORY,alpha))
		_caption("E    •    Avançar",248,11,GOLD)
