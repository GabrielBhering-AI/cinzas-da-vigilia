extends Control
## Marcadores em segundos de O Último Juramento.
const FONT := preload("res://general/fonts/alagard.ttf")
const HERO := preload("res://player/sprites/hero_v29_hq2x.png")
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
const STONE := preload("res://00_global/lore/memorial_v3/05.png")
const FLAMES := [
	preload("res://levels/aurora_0.png"), preload("res://levels/aurora_1.png"),
	preload("res://levels/aurora_2.png"), preload("res://levels/aurora_3.png")
]
const GRAVES := [132,348,80,400,28,452]
var CREDITS_START := 28.0
var ids := []
var strength := 0.0
var ending := 0
var played := 0
const WORDS = [["Não me recordo de vocês...", "Mas que esta chama jamais esqueça seu sacrifício."], ["Ainda existem lembranças que não consegui recuperar.", "Mas aqueles de quem me recordo jamais serão esquecidos novamente."], ["Perdoem-me pela demora, meus irmãos.", "Nosso juramento foi cumprido.", "Agora, vocês podem descansar."]]
const LAST = ["O PASSADO PERMANECE EM CINZAS.","NEM TODAS AS CINZAS FORAM ESQUECIDAS.","A VIGÍLIA TERMINOU."]
var SCROLL_SPEED := 21.0
const TOUCH := 5.78
const WALK := 1.85
const ARRIVE := 5.23
var music_time := 0.
var summary_age := 0.
var started := false
var marker := 0
var marks := []
const CREDITS := [
	["CINZAS DA VIGÍLIA", 21],
	["2026", 14],
	["CRIAÇÃO E DIREÇÃO", 12],
	["Gabriel Oliveira Bhering", 16],
	["GAME DESIGN E NARRATIVA", 12],
	["Gabriel Oliveira Bhering", 16],
	["PROGRAMAÇÃO E DESENVOLVIMENTO", 12],
	["Gabriel Oliveira Bhering", 16],
	["DIREÇÃO ARTÍSTICA E SONORA", 12],
	["Gabriel Oliveira Bhering", 16],
	["BASE TÉCNICA E RECURSOS ORIGINAIS", 12],
	["Michael Games (Michael Malaska)", 16],
	["Metroidvania Forge", 16],
	["ARTE ORIGINAL DOS CHEFES", 12],
	["Nihros — oliveiramiro2", 16],
	["Malgar — chierit", 16],
	["Rei Nethram — artistworld", 16],
	["ARTE DE INIMIGOS E GUARDIÕES", 12],
	["CreativeKind · KiyoZ · Ansimuz", 16],
	["LuizMelo · Mattz Art · MonoPixelArt", 16],
	["EFEITOS VISUAIS", 12],
	["Frakassets · Willosuna · NogitsuneGurl", 16],
	["Versaforge · Frostwindz · Mira Forge", 16],
	["Pimen · mrgolddevk4 · PVFX Foundry — Pixel VFX Studio", 16],
	["TIPOGRAFIA", 12],
	["Alagard — Hewett Tsoi (Pix3M)", 16],
	["DIREÇÃO E EDIÇÃO MUSICAL", 12],
	["Gabriel Oliveira Bhering", 16],
	["GERAÇÃO DE TRILHA SONORA", 12],
	["Stable Audio 3 — Stability AI", 16],
	["GERAÇÃO DE EFEITOS SONOROS", 12],
	["ElevenLabs Sound Effects", 16],
	["elevenlabs.io", 16],
	["ASSISTÊNCIA DE INTELIGÊNCIA ARTIFICIAL", 12],
	["ChatGPT e Codex — OpenAI", 16],
	["MOTOR DE JOGO", 12],
	["Godot Engine — Licença MIT", 16],
	["PROJETO ACADÊMICO", 12],
	["Universidade Federal de Ouro Preto", 16],
	["Design e Desenvolvimento de Jogos", 16],
	["2026", 16],
	["A todos que mantêm viva a chama da criação.", 14],
	["Obrigado por jogar.", 19]
]
var back := Button.new()
var hall_light := ShaderMaterial.new()
var credit_time := 0.0
var credits_height := 0.0
var halo := GradientTexture2D.new()

func _ready() -> void:
	var p := get_tree().get_first_node_in_group("Player")
	if is_instance_valid(p): p.queue_free()
	Messages.input_hint_changed.emit("")
	Memories.clear_remembrance()
	AudioManager.cinematic=true
	ending = Memories.variant_id()
	for i in range(6):
		if Memories.remembrance_found(i): ids.append(i)
	memories = ids.size()
	strength = memories/6.0
	CREDITS_START = [28.35,28.75,29.15][ending]-TOUCH
	complete = memories == Memories.REMEMBRANCES.size()
	marks=[[WALK,"passos"],[ARRIVE,"parada"],[TOUCH,"chama"]]
	if memories:
		marks.append([TOUCH+.6,"lapides"])
		marks.append([TOUCH+4.3,"voo"])
		marks.append([TOUCH+6.95+1.12*(memories-1),"ultima_luz"])
	if complete:marks.append([TOUCH+13.65,"ouro"])
	marks.append([TOUCH+CREDITS_START-4,"frase"])
	marks.append([TOUCH+CREDITS_START,"creditos"])
	marks.append([78.65,"resumo"])
	saved = bool(SaveManager.read_save_data().get("persistent_data",{}).get("guardian:ultima_vigilia",false))
	for key in ["ecos","cinzas"]:
		if SaveManager.persistent_data.get("switch:"+key,false): shortcuts += 1
	hall_light.shader = preload("res://levels/aurora.gdshader")
	material = hall_light
	halo.gradient = Gradient.new()
	halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1.0,0.5)
	for row in CREDITS:
		credits_height += _spacing(row[1])
	SCROLL_SPEED=(credits_height+285)/(78.65-TOUCH-CREDITS_START)
	back.text = "Voltar ao menu"
	back.position = Vector2(161,229)
	back.size = Vector2(158,26)
	back.add_theme_font_override("font",FONT)
	back.add_theme_font_size_override("font_size",13)
	back.add_theme_color_override("font_color",IVORY)
	for kind in ["normal","hover","pressed","focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color("201723") if kind == "normal" else Color("49212a")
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
	if not finished or summary_age<0.65:
		if event is InputEventKey and event.alt_pressed and event.keycode==KEY_F4:return
		get_viewport().set_input_as_handled()
		return
	if not leaving and not event.is_echo() and (event.is_action_pressed("action") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_return_to_title()

func _process(delta: float) -> void:
	if SceneManager.is_transitioning or leaving:return
	if not started:
		started=true
		AudioManager.score(5,1.35,0.)
	var voice:=AudioManager.music_player
	var pos:=voice.get_playback_position()
	if voice.playing:
		music_time=maxf(music_time,pos+clampf(AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency(),-.15,.025))
	else:
		music_time+=delta
	while marker<marks.size() and music_time>=marks[marker][0]:
		print("CUE ",memories," ",marks[marker][1]," ",snappedf(pos,.001)," ",snappedf(music_time,.001))
		marker+=1
	clock=music_time
	walking=clock>=WALK and clock<ARRIVE
	x=lerpf(64.,SHRINE-66.,clampf((clock-WALK)/(ARRIVE-WALK),0.,1.))
	if elapsed<0 and clock>=TOUCH:AudioManager.play_ui(Memories.DISCOVERY_SOUND)
	elapsed=clock-TOUCH
	queue_redraw()
	var dawn:=daylight()
	if played < ids.size() and elapsed>=6.95+1.12*played:
		played+=1
		var bell := AudioStreamPlayer.new()
		bell.stream = Memories.DISCOVERY_SOUND
		bell.volume_db = -12 if complete and played==6 else -18
		bell.bus = &"SFX"
		bell.pitch_scale = 0.84+0.056*played
		add_child(bell)
		bell.finished.connect(bell.queue_free)
		bell.play()
	hall_light.set_shader_parameter("dawn",dawn)
	hall_light.set_shader_parameter("heat",(0.23+strength*0.63+0.05*sin(clock*5.4))*(1.0-strength*smoothstep(7,12.5,elapsed)))
	credit_time=maxf(0,elapsed-CREDITS_START)
	if clock>=78.65:
		if not finished:
			finished=true
			WorldMap.refresh_known()
		summary_age+=delta
		if summary_age>=0.65 and not back.visible:
			back.show()
			back.grab_focus()

func _caption(line: String, y: int, px: int, tint: Color) -> void:
	var pos := Vector2(0,y)
	draw_string_outline(FONT,pos,line,HORIZONTAL_ALIGNMENT_CENTER,480,px,3,Color(NIGHT,tint.a*0.92))
	draw_string(FONT,pos,line,HORIZONTAL_ALIGNMENT_CENTER,480,px,tint)

func _knight(at: float,frame: int,side: int,tint: Color) -> void:
	draw_set_transform(Vector2(roundf(at),FLOOR_Y-39),0,Vector2(side,1))
	var src := Rect2((frame%16)*80,floori(frame/16.0)*80,80,80)
	src = Rect2(src.position*2,src.size*2)
	draw_texture_rect_region(HERO,Rect2(-40,-40,80,80),src,tint)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func _fire(kind: int, at: Vector2, offset: float, scale_factor: float, opacity: float) -> void:
	if opacity <= 0 or scale_factor < 0.02: return
	var sheet: Texture2D = FLAMES[kind]
	var cell := sheet.get_width()/8
	var frame := floori(clock*16+offset*16)%64
	var source := Rect2((frame%8)*cell,(frame/8)*cell,cell,cell)
	var size := roundf(cell*scale_factor)
	var dest := Rect2(roundf(at.x-size/2),roundf(at.y-size),size,size)
	var radius := size*0.68
	var center := at-Vector2(0,size*0.29)
	draw_texture_rect(halo,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(1,0.64,0.09,0.27*opacity))
	draw_texture_rect_region(sheet,dest,source,Color(1,1,1,opacity))

func _tribute() -> void:
	# The outer tongues leave first. The last two embers come from the core.
	for k in range(ids.size()):
		var i:int = ids[k]
		var target := Vector2(GRAVES[i],180)
		var rise := smoothstep(0.6+0.45*k,2.6+0.45*k,elapsed)
		var pixels := floorf(53*rise)
		if pixels>0:
			draw_texture_rect_region(STONE,Rect2(target.x-21,228-pixels,42,pixels),Rect2(0,0,42,pixels))
	for side in [-1,1]:
		for j in range(2,0,-1):
			var shrink := smoothstep(4.6+(2-j)*2.1,7.0+(2-j)*2.1,elapsed)
			_fire(j,Vector2(240+side*13*j,224),side*j+3,(.42+.58*strength)*(1.0-shrink*0.78),strength*(1.0-shrink))
	var last := smoothstep(8.9,12.1,elapsed)
	_fire(0,Vector2(240,224),3,(.46+.54*strength)*(1.0-last*strength),1.0-last*strength)
	for k in range(ids.size()):
		var i:int = ids[k]
		var start := 4.3+k*1.12
		if elapsed<start: continue
		var flight := smoothstep(start,start+2.65,elapsed)
		var launch := Vector2(240,194-40*strength+5*k)
		var target := Vector2(GRAVES[i],180)
		var pos := launch.lerp(target,flight)
		pos.y -= (63+6*i)*sin(PI*flight)
		var glow := smoothstep(start,start+0.4,elapsed)
		for j in range(1,12):
			var part := maxf(0,flight-j*0.011)
			var spark := launch.lerp(target,part)
			spark.y -= (63+6*i)*sin(PI*part)
			draw_circle(spark,1.5,Color(1,0.73,0.15,(1.0-j/12.0)*glow*sin(PI*flight)))
		_fire(3,pos,i,1.0+0.28*sin(PI*flight),glow)
		var warmth := smoothstep(0.78,1,flight)
		draw_texture_rect(halo,Rect2(target-Vector2(31,22),Vector2(62,66)),false,Color(1,0.53,0.08,warmth*0.24))

func _spacing(px: int) -> float:
	return 21.0 if px==12 else (36.0 if px>=19 else 27.0)

func _credits() -> void:
	var fade := smoothstep(0,2.4,elapsed-CREDITS_START)
	var return_light := smoothstep(credits_height+225,credits_height+285,credit_time*SCROLL_SPEED)
	draw_rect(Rect2(0,0,480,270),Color(0.035,0.022,0.047,0.93*fade*(1.0-return_light)))
	var y := 294.0-credit_time*SCROLL_SPEED
	for row in CREDITS:
		var alpha := smoothstep(0,35,y)*(1.0-smoothstep(247,277,y))
		if alpha>0:
			_caption(row[0],roundi(y),row[1],Color(GOLD if row[1]==12 else IVORY,alpha))
		y += _spacing(row[1])
func _draw() -> void:
	draw_texture_rect(HALL,Rect2(0,0,480,228),false)
	draw_texture_rect(FLOOR_ART,Rect2(0,228,480,42),false)
	var dawn := daylight()
	for i in range(14):
		var x0 := i*39.0+10+sin(clock*0.4+i)*6
		var ray := PackedVector2Array([Vector2(x0,0),Vector2(x0+8,0),Vector2(x0-15,228),Vector2(x0-80,228)])
		draw_colored_polygon(ray,Color(1.0,0.74,0.34,dawn*(0.04+i%3*0.044)))
	for i in range(10+10*memories):
		var phase := fposmod(clock*(0.04+(i%11)*0.005)+i*0.618,1.0)
		var pos := Vector2(fposmod(i*173+sin(clock+i)*12+10,480),229-phase*230)
		draw_rect(Rect2(pos,Vector2(1,1+i%2)),Color(1,0.76,0.28,0.64*sin(phase*PI)))
	_tribute()
	if complete: special()
	var frame := 12+int(clock*10)%8 if walking else 0
	if elapsed>=2.6 and elapsed<CREDITS_START:
		frame = 20+clampi(int((elapsed-2.6)*7),0,3)
	_knight(x,frame,facing,Color.WHITE)
	if finished:
		_summary()
		draw_rect(Rect2(0,0,480,270),Color(NIGHT,1.-smoothstep(0.,.72,summary_age)))
	elif elapsed >= CREDITS_START:
		draw_rect(Rect2(0,0,480,270),NIGHT)
		_credits()
	elif elapsed>=0:
		var dark := smoothstep(CREDITS_START-5.4,CREDITS_START-4,elapsed)
		draw_rect(Rect2(0,0,480,270),Color(NIGHT,dark))
		if dark>=1:
			var t := CREDITS_START-elapsed
			_caption(LAST[ending],141,19 if complete else 15,Color(GOLD,smoothstep(0,.8,t)*smoothstep(0,.8,4-t)))
		else:
			var starts:Array = [[0,4],[0,6],[0,6.4,13.65]][ending]
			var ends:Array = [[4,9],[5.7,13.5],[5,11.9,17.95]][ending]
			for k in range(starts.size()):
				var alpha := smoothstep(0,.62,elapsed-starts[k])*smoothstep(0,.62,ends[k]-elapsed)
				if alpha>0: _caption(WORDS[ending][k],34,13 if ending==1 else 15,Color(IVORY,alpha))

func daylight() -> float:
	return (0.09+.65*strength)*smoothstep(1,12,elapsed)+(.26*smoothstep(13.6,16.4,elapsed) if complete else 0.0)

func special() -> void:
	var t := (elapsed-13.65)/2.95
	if t<=0 or t>=1: return
	var a := sin(PI*t)
	var style := SaveManager.light_id
	for at in GRAVES:
		draw_texture_rect(halo,Rect2(at-43,121,86,110),false,Color(1,.79,.31,.42*sin(PI*sqrt(t))))
	match style:
		1:
			draw_texture_rect(halo,Rect2(-50,15,580,305),false,Color(1,.76,.35,.35*a))
		2:
			for side in [-1,1]:
				draw_texture_rect(halo,Rect2(240+side*t*266-93,189,186,78),false,Color(1,.8,.33,.56*a))
		3:
			for j in range(112):
				var u := j/111.0
				draw_circle(Vector2(28+424*u,175+sin(u*PI*5)*9+sin(j+clock*4)*2),1,Color(GOLD,a*(.5+.49*sin(j+t*8))))
		4:
			for j in range(84):
				draw_rect(Rect2(GRAVES[j%6]+sin(j+clock)*11,170-t*(70+j*67%125),1,2),Color(GOLD,a))
		5:
			draw_rect(Rect2(0,0,480,270),Color(.99,.79,.43,a*.10))


func _count_flags(keys: Array) -> int:
	var count := 0
	for key in keys:
		if SaveManager.persistent_data.get(key,false): count += 1
	return count

var summary_color := Color("15111a")

func _summary() -> void:
	draw_rect(Rect2(0,0,480,270),summary_color)
	preload("res://00_global/medieval.gd").frame(self)
	preload("res://00_global/medieval.gd").title(self,Vector2(240,26),88,86)
	_caption("SUA JORNADA",33,20,GOLD)
	var seconds := int(SaveManager.journey_seconds)
	var duration := "%02d:%02d:%02d" % [seconds/3600,(seconds/60)%60,seconds%60]
	var timing := "Tempo de jornada   " + duration
	if SaveManager.partial_time:
		timing = "Tempo de jornada (parcial)   " + duration if seconds>0 else "Tempo indisponível nesta jornada antiga"
	_caption(timing,53,13,IVORY)
	var data: Dictionary = SaveManager.save_data
	var skills := 0
	for key in ["dash","double_jump","morph_roll","dash_upgrade"]:
		if data.get(key,false): skills += 1
	var upgrades := 0
	for level in data.get("upgrade_levels",{}).values(): upgrades += int(level)


	var guardians := _count_flags(["guardian:nightborne","guardian:archdemon","guardian:morph_eclipse","guardian:malgar_eclipse"])
	var rooms: int = WorldMap.known.size()
	var total: int = WorldMap.rooms.size()
	var rows := [
		["Chefes derrotados",guardians+2*int(SaveManager.persistent_data.get("guardian:ultima_vigilia",false)),6], ["Habilidades",skills,4],
		["Melhorias",upgrades,14], ["Salas exploradas",rooms,total],
		["Atalhos secretos",shortcuts,2], ["Vestígios",Memories.found_count(),14],
		["Lembranças",memories,6], ["Exploração do reino",roundi(100.0*rooms/maxi(1,total)),100]
	]
	draw_line(Vector2(25,64),Vector2(455,64),Color("9b7047"))
	draw_line(Vector2(240,73),Vector2(240,196),Color("9b7047"))
	for i in range(rows.size()):
		var row: Array = rows[i]
		var pos := Vector2(29+228*(i%2),91+31*(i/2))
		var done: bool = row[1]>=row[2]
		draw_string(FONT,pos,row[0],HORIZONTAL_ALIGNMENT_LEFT,145,13,IVORY)
		draw_string(FONT,pos+Vector2(143,0),("%d%%" % row[1]) if i==7 else "%d/%d" % [row[1],row[2]],HORIZONTAL_ALIGNMENT_RIGHT,50,13,GOLD if done else Color("c3a7aa"))
	draw_line(Vector2(25,200),Vector2(455,200),Color("9b7047"))
	var footer := "JURAMENTO CUMPRIDO" if complete else "O reino foi libertado"
	_caption(footer if saved else "Falha ao gravar a vitória",219,12,GOLD)
