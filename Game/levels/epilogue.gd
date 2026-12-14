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
	var high := Color("14132d").lerp(Color("504464"),dawn)
	var low := Color("813954").lerp(Color("ffce80"),dawn)
	for i in range(55):
		draw_rect(Rect2(0,i*4,480,4),high.lerp(low,smoothstep(0,45,i)))
	var sun := Vector2(270,174-dawn*79)
	for i in range(12):
		draw_circle(sun,94-i*6,Color(1.0,0.65,0.25,0.042*dawn))
	draw_circle(sun,20,Color("ffedba").lerp(Color("fff8d9"),dawn))
	for i in range(24):
		var cx := fposmod(i*83+clock*(1.5+i%4),650.0)-120.0
		var cy := 40+(i*37)%110
		draw_rect(Rect2(cx,cy,34+(i*63)%91,1+i%3),Color(1.0,0.77,0.59,0.09))
	for layer in range(3):
		var ridge := PackedVector2Array([Vector2(0,220)])
		for i in range(61):
			var height := 132+layer*24+sin(i*0.31+layer*2.2)*11+sin(i*0.73)*4+sin(i*1.3+layer)*3
			ridge.append(Vector2(i*8,roundf(height)))
		ridge.append(Vector2(480,220))
		draw_colored_polygon(ridge,Color("5d3650").lerp(Color("211932"),layer*0.37))
		if layer == 0:
			for j in range(9):
				var bx := 109+j*7
				var by := 119-(j*17)%23
				var stone := Color("4a2b45")
				draw_rect(Rect2(bx,by,8,47),stone)
				draw_colored_polygon(PackedVector2Array([Vector2(bx-2,by),Vector2(bx+4,by-12),Vector2(bx+10,by)]),stone)
				draw_rect(Rect2(bx+3,by+4,2,4),Color(GOLD,dawn))
	draw_texture_rect_region(WOODS,Rect2(0,0,90,219),Rect2(340,50,267,650),Color("9d809e"))
	draw_texture_rect_region(WOODS,Rect2(396,0,84,219),Rect2(720,0,250,650),Color("9d809e"))
	for i in range(7):
		var pos := Vector2(105+fposmod(clock*13+i*17,245),80+sin(clock+i)*6+i*3)
		var flap := 2*sin(clock*5+i)-1
		draw_polyline(PackedVector2Array([pos+Vector2(-4,flap),pos,pos+Vector2(4,flap)]),Color(NIGHT,dawn),1)

func _draw() -> void:
	var dawn := smoothstep(0,story.size()*4.5-4,elapsed)
	_horizon(dawn)
	draw_rect(Rect2(0,FLOOR_Y,480,60),NIGHT)
	draw_rect(Rect2(0,FLOOR_Y,480,2),Color("986359"))
	for pt in rubble:
		draw_rect(Rect2(pt+Vector2(0,FLOOR_Y),Vector2(5,2)),Color("493148"))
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
	var light := Vector2(SHRINE,145) if elapsed<0 else Vector2(SHRINE,145).lerp(Vector2(270,95),dawn)
	for i in range(10):
		draw_circle(light,25-i*2,Color(1.0,0.54,0.15,0.05*(1.0-dawn)))
	draw_circle(light,3+0.65*sin(clock*5),Color(GOLD,1.0-dawn))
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
