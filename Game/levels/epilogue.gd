extends Control
## The last walk uses the same movement and interaction bindings as the campaign.
const FONT := preload("res://general/fonts/alagard.ttf")
const HERO := preload("res://player/sprites/hero_v29.png")
const HALL := preload("res://environment/salao_trono_carmesim/arte/arquitetura_blood.png")
const FLOOR_ART := preload("res://environment/salao_trono_carmesim/arte/piso_blood.png")
const GOLD := Color("ffdb91")
const IVORY := Color("fff0d4")
const SHRINE := 240.0
const FLOOR_Y := 228.0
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
var flame := ColorRect.new()
var fire := ShaderMaterial.new()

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
	story.append("A chama pulsava no ritmo do meu coração.")
	story.append("Por um instante, senti o peso da coroa.")
	if complete:
		story.append("E ouvi seis vozes repetirem meu juramento.")
		story.append("Desta vez, pude me despedir.")
	else:
		story.append("Senti o ferro ceder sob os dedos.")
	story.append("Deixei que a chama seguisse seu caminho.")
	story.append("Pelas frestas do salão, entrou a manhã.")
	fire.shader = preload("res://levels/eternal_fire.gdshader")
	flame.material = fire
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame.size = Vector2(178,190)
	flame.position = Vector2(SHRINE-89,40)
	add_child(flame)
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
	if leaving or SceneManager.is_transitioning or Memories.mode != "" or event.is_echo(): return
	if not (event.is_action_pressed("action") or event.is_action_pressed("ui_accept")): return
	get_viewport().set_input_as_handled()
	if finished:
		_return_to_title()
	elif elapsed < 0 and absf(x-SHRINE) < 80:
		walking = false
		elapsed = 0.0
		facing = 1
		AudioManager.play_ui(Memories.DISCOVERY_SOUND)
	elif elapsed >= 0 and fmod(elapsed,4.5)>0.45:
		elapsed = (floorf(elapsed/4.5)+1.0)*4.5

func _process(delta: float) -> void:
	if SceneManager.is_transitioning or leaving: return
	clock += delta
	fire.set_shader_parameter("age",clock)
	fire.set_shader_parameter("freedom",_release())
	flame.position.y = 40.0-24.0*_release()+sin(clock*1.7)*2.0
	if Memories.mode != "":
		queue_redraw()
		return
	if elapsed < 0:
		var direction := Input.get_axis("left","right")
		if direction == 0: direction = Input.get_axis("ui_left","ui_right")
		walking = absf(direction)>0.05 and (direction<0 and x>24 or direction>0 and x<SHRINE-62)
		if walking:
			facing = 1 if direction>0 else -1
			x = clampf(x+direction*delta*86.0,24,SHRINE-62)
	elif not finished:
		elapsed += delta
		x = move_toward(x,SHRINE-62,32.0*delta)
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

func _release() -> float:
	var start := (story.size()-2)*4.5
	return smoothstep(start-1.2,start+3.5,elapsed)

func _draw() -> void:
	var light := _release()
	var tint := Color("b2a3b0").lerp(Color("ffdb9c"),light)
	draw_texture_rect(HALL,Rect2(0,0,480,FLOOR_Y),false,tint)
	draw_texture_rect(FLOOR_ART,Rect2(0,FLOOR_Y,480,42),false,tint)
	draw_rect(Rect2(0,0,480,270),Color(0.045,0.018,0.065,0.35-light*0.18))
	for i in range(12):
		var left := float(i*51-60)+sin(clock*0.33+i)*6
		var beam := PackedVector2Array([Vector2(left,0),Vector2(left+10,0),Vector2(left-35,228),Vector2(left-83,228)])
		draw_colored_polygon(beam,Color(1,0.84,0.44,light*0.1))
	var origin := Vector2(SHRINE,155-24*light)
	var gold := Color("ff3d19").lerp(Color("ffdd72"),light)
	for i in range(16):
		draw_circle(origin,112-i*6,Color(gold,0.014+0.008*light))
		draw_rect(Rect2(240-i*4,228+i*2,i*8,2),Color(gold,(1.0-i/16.0)*0.46))
	for i in range(110):
		var phase := fposmod(i*0.618+clock*(0.12+0.013*(i%7)),1.0)
		var drift := sin(i*17.0+phase*3.0+clock*0.4)
		var width := (15.0+phase*66.0)*(1.0+light*2.2)
		var at := Vector2(240+drift*width,220-phase*234)
		draw_line(at,at+Vector2(drift,2+i%3),Color(gold,sin(phase*PI)*0.87),1)
	for side in [-1,1]:
		var previous := Vector2(240+side*30,155)
		for j in range(20):
			var t := j/19.0
			var drop := smoothstep(0.0,0.74,light)*pow(1.0-t,2.0)
			var at := Vector2(240+side*(30+t*124+drop*30),155+t*73+sin(t*PI)*19+drop*86)
			var angle: float = (at-previous).angle() if j>0 else side*0.8
			previous = at
			var opacity := 1.0-smoothstep(0.05,0.8,light)
			draw_set_transform(at,angle,Vector2(1.0,0.48 if j%2 else 1.0))
			var link := PackedVector2Array()
			for k in range(17):
				var a := k*TAU/16
				link.append(Vector2(6.6*cos(a),3.3*sin(a)))
			draw_polyline(link,Color("180e1c",opacity),3.0,true)
			draw_polyline(link,Color("aa7260",opacity),1.25,true)
			draw_line(Vector2(-3,-3),Vector2(3,-3),Color("ffe5ad",opacity*0.8),0.9)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if light>0:
			for i in range(55):
				var phase := fposmod(i*0.618+clock*0.16,1.0)
				var at := Vector2(240+side*(26+phase*170),155-90*phase+sin(phase*5)*25+sin(i*87.1)*phase*48)
				draw_line(at,at+Vector2(side*3,-2),Color(1,0.86,0.47,light*sin(PI*phase)),1.2)
	if complete and elapsed >= 7:
		var alpha := smoothstep(7,10,elapsed)*(1.0-smoothstep(16,20,elapsed))
		for at in [40,86,133,347,394,440]:
			_knight(at,0,1 if at<SHRINE else -1,Color(1.0,0.88,0.65,alpha*0.72))
	_knight(x,12+int(clock*10)%8 if walking else 0,facing,Color.WHITE)
	draw_rect(Rect2(0,231,480,39),Color(NIGHT,0.68))
	if finished:
		draw_rect(Rect2(0,0,480,82),Color(NIGHT,0.51))
		_caption("A VIGÍLIA TERMINOU",22,11,GOLD)
		_caption("Os nomes da Ordem" if complete else "A primeira aurora",50,23,IVORY)
		_caption("Lembranças  %d / 6      •      Atalhos secretos  %d / 2" % [memories,shortcuts],71,12,GOLD)
		if not saved: _caption("Não foi possível registrar a vitória.",105,12,IVORY)
	elif elapsed < 0:
		_caption("EPÍLOGO",29,12,GOLD)
		_caption("O último juramento",55,22,IVORY)
		_caption("[E]  Libertar a chama" if absf(x-SHRINE)<44 else "A / D    •    Aproxime-se da chama",248,13,GOLD)
	else:
		var index := mini(story.size()-1,int(elapsed/4.5))
		var t := fmod(elapsed,4.5)
		var alpha := smoothstep(0,0.55,t)*(1.0-smoothstep(4,4.5,t))
		_caption(story[index],34,15,Color(IVORY,alpha))
		_caption("E    •    Avançar",248,11,GOLD)
