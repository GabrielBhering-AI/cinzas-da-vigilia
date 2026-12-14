extends Control
var manager: Node
var remembrance_only := false
const TITLE = preload("res://general/fonts/alagard.ttf")
const CREAM = Color("e0d6c6")
const GOLD = Color("c7a779")
const RED = Color("be5c50")
const MUTED = Color("978b89")
const EDGE = Color("4f393a")
var clock := 0.0
var soft_glow: ImageTexture

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d := Vector2(x-31.5,y-31.5).length()/31.5
			image.set_pixel(x,y,Color(1,1,1,pow(maxf(0.0,1.0-d*d),4.0)))
	soft_glow = ImageTexture.create_from_image(image)

func _process(delta: float) -> void:
	if visible:
		clock += delta
		queue_redraw()

func center_text(value: String, y: float, font_size: int, color: Color, font: Font = TITLE) -> void:
	var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(font,Vector2((480-w)/2,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func wrap_text(value: String, bounds: Rect2, font_size: int, color: Color, centered: bool = false, fit: bool = false) -> void:
	var font: Font = ThemeDB.fallback_font
	var lines: Array[String] = []
	var line := ""
	for word in value.split(" "):
		var candidate := word if line.is_empty() else line + " " + word
		if font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > bounds.size.x and not line.is_empty():
			lines.append(line)
			line = word
		else: line = candidate
	if not line.is_empty(): lines.append(line)
	var leading := float(font_size + 5)
	if fit and lines.size()*leading > bounds.size.y and font_size > 10:
		wrap_text(value,bounds,font_size-1,color,centered,true)
		return
	var y := bounds.position.y + font_size
	if centered: y = bounds.get_center().y - (lines.size()-1)*leading/2 + font_size*0.32
	for text in lines:
		var x := bounds.position.x
		if centered: x = bounds.get_center().x - font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x/2
		draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
		y += leading

func ornament(y: float) -> void:
	draw_line(Vector2(110,y),Vector2(231,y),EDGE,1)
	draw_line(Vector2(249,y),Vector2(370,y),EDGE,1)
	draw_colored_polygon(PackedVector2Array([Vector2(240,y-4),Vector2(244,y),Vector2(240,y+4),Vector2(236,y)]),RED)

func _draw() -> void:
	if manager == null or size.x <= 0 or size.y <= 0: return
	draw_set_transform(Vector2.ZERO,0,size/Vector2(480,270))
	if remembrance_only:
		if manager.remembrance_id >= 0: draw_remembrance()
		return
	match manager.mode:
		"intro": draw_intro()
		"intro_in", "intro_wait", "intro_fade":
			if manager.ending_active: draw_last_ashes()
			else: draw_rect(Rect2(0,0,480,270),Color("09080b"))
		"reading": draw_reading()
		"journal": draw_journal()
		"":
			if manager.toast_time > 0.0 and manager.toast_id >= 0: draw_discovery()

func draw_last_ashes() -> void:
	var clock: float = manager.ash_time
	var heat: float = manager.heat
	draw_rect(Rect2(0,0,480,270),Color("09090b").lerp(Color("20090e"),heat))
	for i in range(15):
		draw_circle(Vector2(240,286),255-i*15,Color(1,0.13,0.015,0.013*heat))
	for i in range(185):
		var speed := 6.0+float(i*13%21)
		var y := 280.0-fposmod(i*131.0+clock*speed,300.0)
		var x := fposmod(i*197.0+clock*4+sin(i+clock*0.77)*16,500.0)-10.0
		var glow := 0.6+0.4*sin(i*13+clock*2)
		var ash := Color("423f40").lerp(Color("bab5af"),glow)
		var ember := Color("dc1835").lerp(Color("ff9b25"),glow)
		var tint := ash.lerp(ember,heat)
		var pos := Vector2(x,y)
		var visibility := 0.23 if absf(y-130)<43 and absf(x-240)<178 else 0.86
		if i%3==0: draw_circle(pos,3.4,Color(ember,heat*visibility*0.15))
		draw_line(pos,pos+Vector2(sin(i+clock)*1.6,1+i%3),Color(tint,visibility*(0.5+0.5*glow)),1.4 if i%5==0 else 1.0)

func draw_intro() -> void:
	if manager.ending_active:
		draw_last_ashes()
	else:
		draw_rect(Rect2(0,0,480,270),Color("09080b"))
		draw_ash(manager.particle_style)
	var a := clampf(manager.elapsed/0.65,0,1) * clampf((manager.page_length()-manager.elapsed)/0.65,0,1)
	var color := RED if manager.page in [2,7] else CREAM
	if manager.ending_active: color = Color("d4ceca").lerp(Color("ffdda5"),manager.heat)
	wrap_text(str(manager.narration[manager.page]),Rect2(62,74,356,112),17 if Preferences.values[7] else 15,Color(color,a),true,true)
	if manager.ending_active: draw_string(TITLE,Vector2(22,250),Preferences.display_text("E  •  AVANÇAR"),HORIZONTAL_ALIGNMENT_LEFT,-1,10,GOLD)
	if manager.skip_hint_time > 0.0:
		var opacity := clampf(manager.skip_hint_time*2.0,0.0,1.0)
		var text_color := Color(GOLD,opacity)
		draw_string(TITLE,Vector2(356,250),"SEGURE ESC  •  PULAR",HORIZONTAL_ALIGNMENT_LEFT,-1,10,text_color)
		var center := Vector2(344,246)
		draw_arc(center,6,0,TAU,32,Color(EDGE,opacity),1.3,true)
		if manager.skip_progress > 0:
			draw_arc(center,6,-PI/2,-PI/2+TAU*manager.skip_progress/manager.SKIP_HOLD,32,text_color,1.6,true)

func draw_ash(style: int) -> void:
	if style >= 16:
		draw_balanced_ash(clampi(style-16,0,9))
		return
	if style >= 6:
		draw_quiet_ash(clampi(style-6,0,9))
		return
	# Stable independent positions, five actual animated presets. Subpixel antialiasing, no rectangles.
	var count: int = [105, 68, 92, 125, 96][style-1]
	for i in range(count):
		var seed := float(i+1)
		var rx := fposmod(sin(seed*127.1)*43758.5453,1.0)
		var ry := fposmod(sin(seed*311.7)*13935.123,1.0)
		var rz := fposmod(sin(seed*74.7)*29748.45,1.0)
		var speed := 2.5+rz*10.0
		var drift := sin(clock*0.5+seed*2.3)*(2.5+rz*7.0)
		var x := fposmod(rx*480+drift+clock*(2.0+rz*4.0),480)
		var y := fposmod(ry*270-clock*speed,270)
		var bright := rz > 0.76
		var radius := 0.35+rz*0.8
		var alpha := (0.18+rz*0.57)*(0.67+0.33*sin(clock*1.4+seed))
		var c := Color("ba5b45") if bright else Color("918079")
		var trail := Vector2.ZERO
		match style:
			1: # cool drifting ash, scattered tiny embers
				c = Color("d57e4e") if bright else Color("a29992")
				radius *= 0.8
			2: # rising golden sparks and fine tapering trails
				c = Color("ffc17a") if bright else Color("a44e32")
				trail = Vector2(-1.0,-2.5)*rz if bright else Vector2.ZERO
				alpha *= 1.1
			3: # layered crimson embers, varying depth
				c = Color("ef7656") if bright else Color("914144")
				radius *= 1.15
				trail = Vector2(-2,4)*rz if bright else Vector2.ZERO
			4: # falling flakes, colder atmosphere
				y = fposmod(ry*270+clock*speed*0.75,270)
				c = Color("e9a778") if bright else Color("a59b9c")
				trail = Vector2(-0.6,-2.2)*rz
				alpha *= 0.78
			5: # two curved currents, copper and crimson
				y = fposmod(ry*270-clock*speed*0.55+sin(x*0.019+clock*0.45)*22.0,270)
				c = Color("f8a359") if bright else Color("b34139")
				trail = Vector2(-3,1.4)*rz if bright else Vector2.ZERO
		var pos := Vector2(x,y)
		if bright:
			for ring in range(3,0,-1):
				draw_circle(pos,radius+ring*0.8,Color(c,alpha*0.045),true,-1,true)
		if trail != Vector2.ZERO:
			draw_line(pos+trail,pos,Color(c,alpha*0.45),maxf(0.4,radius*0.8),true)
		draw_circle(pos,radius,Color(c,clampf(alpha,0.0,1.0)),true,-1,true)
		if bright:
			draw_circle(pos,radius*0.42,Color(Color("ffe0b6"),alpha),true,-1,true)

# Ten restrained variants, using the original intro's coordinate system.
# Counts, directions and palettes are independent; no baked screenshots or video.
func draw_quiet_ash(style: int) -> void:
	var counts := [35,52,42,32,48,37,45,54,40,56]
	var warm := ["d88b52","cb7950","ed9e58","bb5549","d59b69","db8a50","bc704b","d88358","e5a065","d98757"]
	var cool := ["8b817b","b0a59b","8d7770","79565d","ada29a","807671","9c8a80","9f9185","827876","aaa096"]
	var warm_color := Color(warm[style])
	var cool_color := Color(cool[style])
	var t := clock
	# Very low intensity diffuse light, only at the edge, never an ornamental frame.
	if style in [3,5,6,8,9]:
		var shade := Color("652521") if style==3 else Color("783b23")
		var a := 0.09 if style==5 else 0.045
		for j in range(3):
			var x := 75.0 + j*165.0 + sin(t*0.17+j)*18.0
			var y := 284.0 + cos(t*0.22+j)*12.0
			draw_texture_rect(soft_glow,Rect2(x-145,y-95,290,190),false,Color(shade,a))
	for i in range(counts[style]):
		var seed := float(i+1)
		var rx := fposmod(sin(seed*127.1)*43758.5453,1.0)
		var ry := fposmod(sin(seed*311.7)*13935.123,1.0)
		var rz := fposmod(sin(seed*74.7)*29748.45,1.0)
		var rw := fposmod(sin(seed*93.17)*21883.51,1.0)
		var ember: bool = rw > [0.53,0.77,0.35,0.56,0.65,0.50,0.57,0.70,0.44,0.55][style]
		var velocity := Vector2(1.0+rz*2.2,-(2.0+rz*4.5))
		var phase := seed*2.13
		var drift := Vector2(sin(t*0.42+phase)*3.2,cos(t*0.37+phase)*2.0)
		var pos := Vector2(rx*480,ry*270)
		match style:
			0: # quiet upward embers
				velocity *= 0.68
			1: # pale ash falling, a few warm embers rising
				velocity = Vector2(0.9+rz*2.2,-3.2 if ember else 2.0+rz*3.6)
			2: # sparse warm breeze, short tapered sparks
				velocity = Vector2(4.0+rz*5.0,-2.2-rz*2.5)
			3: # crimson dust and muted bottom haze
				velocity *= 0.52
			4: # two layers, quiet ash foreground
				velocity *= 0.45 if rz < 0.5 else 1.1
				if not ember: velocity.y *= -0.55
			5: # warmth rising from the lower edge
				pos.y = 130.0 + ry*140.0
				velocity = Vector2(1.2+rz*2.0,-3.0-rz*2.0)
			6: # soft horizontal drift
				velocity = Vector2(2.8+rz*3.4,0.8*sin(phase))
				drift.y *= 2.1
			7: # mixed descending ash and rising sparks
				velocity = Vector2(-1.8+rz*2.4,-5.0 if ember else 2.5+rz*3.0)
			8: # copper sparks concentrated at edges
				pos.x = rx*160 if i%2==0 else 320+rx*160
				velocity = Vector2(-0.7 if i%2==0 else 0.7,-2.0-rz*3.5)
			9: # combination of drifting ash, small embers and faint warmth
				velocity = Vector2(1.4+rz*3.5,-2.0-rz*4.0 if ember else 1.4+rz*2.8)
				drift.x *= 1.45
		pos += t*velocity+drift
		pos = Vector2(fposmod(pos.x+10,500)-10,fposmod(pos.y+10,290)-10)
		var edge := smoothstep(0.0,16.0,pos.x)*smoothstep(480.0,464.0,pos.x)*smoothstep(0.0,12.0,pos.y)*smoothstep(270.0,258.0,pos.y)
		var center := 1.0-0.48*exp(-pow((pos.y-135.0)/35.0,2.0))*exp(-pow((pos.x-240.0)/165.0,2.0))
		var alpha := edge*center*(0.3+0.7*rz)*(0.77+0.23*sin(t*0.9+phase))
		var radius := (0.28+rz*0.37) if ember else (0.27+rz*0.26)
		if ember:
			alpha *= 0.82
			if style in [0,3,6]: alpha *= 0.76
			var halo := radius*5.0
			draw_texture_rect(soft_glow,Rect2(pos-Vector2.ONE*halo,Vector2.ONE*halo*2),false,Color(warm_color,alpha*0.24))
			if style in [2,8,9] and rz>0.78:
				draw_line(pos-velocity.normalized()*1.9,pos,Color(warm_color,alpha*0.47),0.42,true)
			draw_circle(pos,radius,Color(warm_color,alpha),true,-1,true)
			if rz>0.83: draw_circle(pos,radius*0.4,Color("f6c08c",alpha*0.75),true,-1,true)
		else:
			alpha *= 0.50
			if style in [1,4,7,9] and rz>0.58:
				var angle := phase+t*0.36
				var d := Vector2(cos(angle),sin(angle))*radius*1.5
				draw_line(pos-d,pos+d,Color(cool_color,alpha),0.45,true)
			else: draw_circle(pos,radius,Color(cool_color,alpha),true,-1,true)

func draw_balanced_ash(style: int) -> void:
	var counts := [90,108,84,105,118,96,100,112,92,120]
	var warm := ["ee9a5e","df9964","f4ac60","de6354","e68a5f","f0a461","e58d54","ec985d","e58049","ed975e"]
	var cool := ["8b817b","b0a59b","8d7770","79565d","ada29a","807671","9c8a80","9f9185","827876","aaa096"]
	var warm_color := Color(warm[style])
	var cool_color := Color(cool[style])
	var t := clock
	# Very low intensity diffuse light, only at the edge, never an ornamental frame.
	if style in [0,2,3,5,6,8,9]:
		var shade := Color("882b32") if style==3 else Color("963f27")
		var a: float = [0.09,0.08,0.10,0.19,0.10,0.24,0.12,0.14,0.20,0.17][style]
		for j in range(3):
			var x := 75.0 + j*165.0 + sin(t*0.17+j)*18.0
			var y := 284.0 + cos(t*0.22+j)*12.0
			draw_texture_rect(soft_glow,Rect2(x-145,y-95,290,190),false,Color(shade,a))
	for i in range(counts[style]):
		var seed := float(i+1)
		var rx := fposmod(sin(seed*127.1)*43758.5453,1.0)
		var ry := fposmod(sin(seed*311.7)*13935.123,1.0)
		var rz := fposmod(sin(seed*74.7)*29748.45,1.0)
		var rw := fposmod(sin(seed*93.17)*21883.51,1.0)
		var ember: bool = rw > [0.38,0.71,0.28,0.40,0.52,0.35,0.45,0.50,0.31,0.43][style]
		var velocity := Vector2(1.0+rz*2.2,-(2.0+rz*4.5))
		var phase := seed*2.13
		var drift := Vector2(sin(t*0.42+phase)*3.2,cos(t*0.37+phase)*2.0)
		var pos := Vector2(rx*480,ry*270)
		match style:
			0: # quiet upward embers
				velocity *= 0.68
			1: # pale ash falling, a few warm embers rising
				velocity = Vector2(0.9+rz*2.2,-3.2 if ember else 2.0+rz*3.6)
			2: # sparse warm breeze, short tapered sparks
				velocity = Vector2(4.0+rz*5.0,-2.2-rz*2.5)
			3: # crimson dust and muted bottom haze
				velocity *= 0.52
			4: # two layers, quiet ash foreground
				velocity *= 0.45 if rz < 0.5 else 1.1
				if not ember: velocity.y *= -0.55
			5: # warmth rising from the lower edge
				pos.y = 65.0 + ry*205.0
				velocity = Vector2(1.2+rz*2.0,-3.0-rz*2.0)
			6: # soft horizontal drift
				velocity = Vector2(2.8+rz*3.4,0.8*sin(phase))
				drift.y *= 2.1
			7: # mixed descending ash and rising sparks
				velocity = Vector2(-1.8+rz*2.4,-5.0 if ember else 2.5+rz*3.0)
			8: # copper sparks concentrated at edges
				pos.x = rx*160 if i%2==0 else 320+rx*160
				velocity = Vector2(-0.7 if i%2==0 else 0.7,-2.0-rz*3.5)
			9: # combination of drifting ash, small embers and faint warmth
				velocity = Vector2(1.4+rz*3.5,-2.0-rz*4.0 if ember else 1.4+rz*2.8)
				drift.x *= 1.45
		pos += t*velocity*1.35+drift*1.2
		pos = Vector2(fposmod(pos.x+10,500)-10,fposmod(pos.y+10,290)-10)
		var edge := smoothstep(0.0,16.0,pos.x)*(1.0-smoothstep(464.0,480.0,pos.x))*smoothstep(0.0,12.0,pos.y)*(1.0-smoothstep(258.0,270.0,pos.y))
		var center := 1.0-0.58*exp(-pow((pos.y-135.0)/35.0,2.0))*exp(-pow((pos.x-240.0)/165.0,2.0))
		var alpha := edge*center*(0.46+0.54*rz)*(0.81+0.19*sin(t*0.9+phase))
		var radius := (0.44+rz*0.57) if ember else (0.36+rz*0.39)
		if ember:
			alpha *= 0.93
			if style in [0,3,6]: alpha *= 0.90
			var halo := radius*5.0
			draw_texture_rect(soft_glow,Rect2(pos-Vector2.ONE*halo,Vector2.ONE*halo*2),false,Color(warm_color,alpha*0.42))
			if style in [2,8,9] and rz>0.67:
				draw_line(pos-velocity.normalized()*(1.6+rz*1.7),pos,Color(warm_color,alpha*0.47),0.55,true)
			draw_circle(pos,radius,Color(warm_color,alpha),true,-1,true)
			if rz>0.72: draw_circle(pos,radius*0.4,Color(Color("f6b687") if style == 4 else Color("f6c08c"),alpha*0.75),true,-1,true)
		else:
			alpha *= 0.70
			if style in [1,4,7,9] and rz>0.58:
				var angle := phase+t*0.36
				var d := Vector2(cos(angle),sin(angle))*radius*1.5
				draw_line(pos-d,pos+d,Color(cool_color,alpha),0.55,true)
			else: draw_circle(pos,radius,Color(cool_color,alpha),true,-1,true)

func draw_reading() -> void:
	draw_rect(Rect2(0,0,480,270),Color(0.025,0.02,0.03,0.87))
	draw_rect(Rect2(53,30,374,207),Color("151216"))
	draw_rect(Rect2(53,30,374,207),EDGE,false,1)
	draw_rect(Rect2(57,34,366,199),Color("2d2427"),false,1)
	center_text("FRAGMENTO DA VIGÍLIA",56,11,RED)
	center_text(str(manager.ENTRIES[manager.selected][3]),84,19,GOLD)
	ornament(98)
	wrap_text(str(manager.ENTRIES[manager.selected][4]),Rect2(78,105,324,92),13,CREAM,true,true)
	center_text("Memórias recuperadas  %02d / 14" % manager.found_count(),204,10,MUTED)
	center_text(Preferences.display_text("E / ENTER  •  CONTINUAR"),226,12,GOLD)

func draw_journal() -> void:
	draw_rect(Rect2(0,0,480,270),Color("120e13"))
	preload("res://00_global/medieval.gd").frame(self,Rect2(5,4,470,262))
	preload("res://00_global/medieval.gd").title(self,Vector2(264,23),84,8)
	draw_rect(Rect2(29,14,83,19),preload("res://00_global/medieval.gd").EDGE,false,1)
	draw_rect(Rect2(115,14,52,19),preload("res://00_global/medieval.gd").EDGE,false,1)
	draw_string(TITLE,Vector2(33,27),"I · INVENTÁRIO",HORIZONTAL_ALIGNMENT_LEFT,-1,10,GOLD)
	draw_string(TITLE,Vector2(120,27),"M · MAPA",HORIZONTAL_ALIGNMENT_LEFT,-1,10,GOLD)
	draw_string(TITLE,Vector2(177,28),"MEMÓRIAS DA VIGÍLIA",HORIZONTAL_ALIGNMENT_CENTER,174,14,GOLD)
	var personal: bool = manager.journal_category == 1
	var count: int = manager.remembrance_count() if personal else manager.found_count()
	var total := 6 if personal else 14
	draw_string(TITLE,Vector2(377,27),"%02d / %02d" % [count,total],HORIZONTAL_ALIGNMENT_LEFT,-1,13,CREAM)
	draw_rect(Rect2(377,31,72,2),preload("res://00_global/medieval.gd").EDGE)
	draw_rect(Rect2(377,31,72*count/float(total),2),GOLD)
	# Two top-level tabs. The vestiges form a single scrollable list; the region is metadata, not another tab.
	for r in range(2):
		var x := 22+r*218
		var active: bool = manager.journal_category == r
		var bounds := Rect2(x,39,216,22)
		draw_rect(bounds,Color("49212a") if active else Color("161318"))
		draw_rect(bounds,preload("res://00_global/medieval.gd").EDGE,false,0.7)
		if active: draw_rect(Rect2(x,59,216,2),GOLD)
		var label := "VESTÍGIOS" if r==0 else "LEMBRANÇAS"
		var width := TITLE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		draw_string(TITLE,Vector2(x+(216-width)/2,54),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,GOLD if active else MUTED)
	var first: int = manager.journal_scroll if not personal else 0
	var list_label := "PASSADO DO CAVALEIRO" if personal else "REGISTROS %02d–%02d" % [first+1,first+7]
	draw_string(TITLE,Vector2(25,71),list_label,HORIZONTAL_ALIGNMENT_LEFT,-1,9,MUTED)
	if not personal:
		draw_string(ThemeDB.fallback_font,Vector2(210,71),"▲",HORIZONTAL_ALIGNMENT_LEFT,-1,9,GOLD if first>0 else preload("res://00_global/medieval.gd").EDGE)
		draw_string(ThemeDB.fallback_font,Vector2(222,71),"▼",HORIZONTAL_ALIGNMENT_LEFT,-1,9,GOLD if first<7 else preload("res://00_global/medieval.gd").EDGE)
		draw_rect(Rect2(234,76,2,152),preload("res://00_global/medieval.gd").EDGE)
		draw_rect(Rect2(234,76+76*first/7.0,2,76),GOLD)
	draw_line(Vector2(239,66),Vector2(239,231),preload("res://00_global/medieval.gd").EDGE,1)
	for i in range(6 if personal else 7):
		var id: int = first+i
		var y := 76+i*22
		var known: bool = manager.remembrance_found(id) if personal else manager.found(id)
		var name: String = str(manager.REMEMBRANCES[id][1]) if personal else str(manager.ENTRIES[id][3])
		if manager.selected==id:
			draw_rect(Rect2(22,y,210,20),Color("49212a"))
			draw_rect(Rect2(22,y,2,20),GOLD)
		draw_string(TITLE,Vector2(29,y+14),"%02d" % (id+1),HORIZONTAL_ALIGNMENT_LEFT,-1,11,GOLD if known else MUTED)
		draw_string(TITLE,Vector2(50,y+14),name if known else "????????????",HORIZONTAL_ALIGNMENT_LEFT,-1,13,CREAM if known else MUTED.darkened(0.25))
	var selected_id: int = manager.selected
	var unlocked: bool = manager.remembrance_found(selected_id) if personal else manager.found(selected_id)
	if unlocked:
		var name: String = str(manager.REMEMBRANCES[selected_id][1]) if personal else str(manager.ENTRIES[selected_id][3])
		var body: String = str(manager.REMEMBRANCES[selected_id][2]) if personal else str(manager.ENTRIES[selected_id][4])
		wrap_text(name,Rect2(251,74,204,30),15,GOLD,true,true)
		draw_line(Vector2(251,108),Vector2(454,108),preload("res://00_global/medieval.gd").EDGE,1)
		wrap_text(body,Rect2(251,113,204,115),12,CREAM,false,true)
	else:
		wrap_text("Memória desconhecida",Rect2(251,82,204,44),14,GOLD,true)
		var hint := "Desperte a lembrança em um santuário durante a jornada." if personal else "Encontre o vestígio correspondente durante sua jornada."
		if personal:
			var clues := [
				"No bosque, procure o refúgio onde os ecos descansam.",
				"Uma alavanca entre as ruínas revela o santuário velado.",
				"Há um lume no alto da torre onde a Ordem se dividiu.",
				"Procure a luz junto às correntes do viaduto.",
				"Depois de Malgar, procure a ferida aberta no reino.",
				"Antes do trono, procure o último santuário."
			]
			hint = clues[selected_id]
		wrap_text(hint,Rect2(258,118,190,86),12,MUTED,true)
	draw_line(Vector2(22,236),Vector2(458,236),preload("res://00_global/medieval.gd").EDGE,1)
	draw_string(TITLE,Vector2(33,251),"SETAS / RODA  •  NAVEGAR    TAB  •  ABA",HORIZONTAL_ALIGNMENT_LEFT,-1,10,MUTED)
	draw_string(TITLE,Vector2(364,251),"J / ESC · VOLTAR",HORIZONTAL_ALIGNMENT_LEFT,-1,11,GOLD)

func draw_remembrance() -> void:
	var id: int = manager.remembrance_id
	var duration: float = manager.REMEMBRANCES[id][3]
	var a := clampf(minf((duration-manager.remembrance_time)*3.5,manager.remembrance_time*1.4),0.0,1.0)
	# No panel or freeze: a soft bottom gradient keeps the game visible.
	draw_rect(Rect2(0,0,480,270),Color(0.02,0.01,0.025,0.16*a))
	for y in range(85):
		var opacity := pow(float(y)/84.0,1.25)*0.88*a
		draw_rect(Rect2(0,185+y,480,1.01),Color(0.035,0.023,0.035,opacity))
	var pulse := (0.5+0.5*sin(clock*2.5))*a
	draw_line(Vector2(100,202),Vector2(187,202),Color(EDGE,a),1)
	draw_line(Vector2(293,202),Vector2(380,202),Color(EDGE,a),1)
	for i in range(18):
		var phase := fposmod(clock*0.32+float(i)*0.137,1.0)
		var p := Vector2(30+fposmod(float(i)*71.13,420),265-phase*60)
		draw_circle(p,0.55+0.4*pulse,Color(0.85,0.24,0.28,sin(phase*PI)*a*0.65),true,-1,true)
	center_text("LEMBRANÇA RECUPERADA",209,10,Color(GOLD,a))
	wrap_text(str(manager.REMEMBRANCES[id][2]),Rect2(42,215,396,48),12,Color(CREAM,a),true,true)

func draw_discovery() -> void:
	var a := clampf(minf((3.8-manager.toast_time)*4.0,manager.toast_time*2.0),0,1)
	var bounds := Rect2(122,36,236,49)
	draw_rect(bounds,Color(0.055,0.045,0.055,0.90*a))
	draw_rect(bounds,Color(EDGE,a),false,0.8)
	center_text("NOVA MEMÓRIA RECUPERADA",49,10,Color(MUTED,a))
	center_text(str(manager.ENTRIES[manager.toast_id][3]),64,14,Color(GOLD,a))
	center_text("J  •  MEMÓRIAS DA VIGÍLIA",78,9,Color(CREAM,a))
