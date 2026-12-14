extends Node2D
const NAMES = ["Crescente espectral", "Corte duplo de ametista", "Rastro do vazio", "Lâmina rúnica", "Espadas de cristal", "Ruptura do abismo", "Lâminas do selo", "Espadas espectrais", "Onda crescente", "Onda de cristais", "Onda do vazio", "Onda rúnica"]
const DEEP = Color("452078")
const MID = Color("7935cd")
const VIOLET = Color("a76bff")
const LIGHT = Color("ead7ff")
var boss
var player: Player
var index := 0
var elapsed := 0.0
var caption: Label
var ready_lab := false
var auto_capture := false
var captured := false
var capture_count := 0
var active_seen := false
var replay_time := 0.0
var ready_at := 0.0
func _ready() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 95
	add_child(canvas)
	caption = Label.new()
	caption.position = Vector2(8, 241)
	caption.size = Vector2(464, 25)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", preload("res://general/fonts/alagard.ttf"))
	caption.add_theme_font_size_override("font_size", 10)
	caption.add_theme_color_override("font_color", Color("f0d0a2"))
	caption.add_theme_color_override("font_outline_color", Color("190e22"))
	caption.add_theme_constant_override("outline_size", 3)
	canvas.add_child(caption)
	auto_capture = "--capture-fx" in OS.get_cmdline_user_args()
	call_deferred("initialize")
func initialize() -> void:
	for i in range(90):
		player = get_tree().get_first_node_in_group("Player") as Player
		if is_instance_valid(player): break
		await get_tree().process_frame
	if not is_instance_valid(player):
		push_error("FX lab: missing original player")
		get_tree().quit(1)
		return
	boss = get_parent().get_node_or_null("Guardiao")
	if not is_instance_valid(boss):
		push_error("FX lab: use a fresh session without Morph Roll unlocked")
		get_tree().quit(1)
		return
	player.progression_test_mode = true
	get_parent().get_node("RoomBanner").hide()
	# Do not allow test-room saves or exits to alter the campaign.
	get_parent().get_node("SavePoint").queue_free()
	get_parent().get_node("DoorLeft").queue_free()
	get_parent().get_node("Rolamento").queue_free()
	ready_lab = true
	show_variant(0)
func _input(event: InputEvent) -> void:
	if not ready_lab or not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_F10: show_variant(index+1)
		KEY_F11: show_variant(index-1)
		KEY_R: show_variant(index)
		KEY_F5, KEY_F7: pass
		_: return
	get_viewport().set_input_as_handled()
func show_variant(i: int) -> void:
	index = posmod(i, NAMES.size())
	elapsed = 0.0
	captured = false
	active_seen = false
	boss.set_physics_process(false)
	boss.global_position = Vector2(530,261)
	boss.velocity = Vector2.ZERO
	boss.health = boss.max_health
	boss.engaged = true
	boss.rupture_left = 0.0
	boss.shots.clear()
	boss.retreat_time = 0.0
	boss.mode = "idle"
	boss._face(-1.0)
	boss._play("idle")
	player.global_position = Vector2(450 if index < 4 else 370,261)
	player.velocity = Vector2.ZERO
	player.hp = player.max_hp
	player.respawn_grace_remaining = 100.0
	var cam := player.get_node("Camera2D") as Camera2D
	cam.reset_smoothing()
	caption.text = "%02d / 12  •  %s\nF10 próximo  •  F11 anterior  •  R repetir" % [index+1,NAMES[index]]
func _physics_process(delta: float) -> void:
	if not ready_lab: return
	elapsed += delta
	if elapsed >= 0.55 and not boss.is_physics_processing() and not active_seen:
		boss.set_physics_process(true)
		var diff: Vector2 = player.global_position - boss.global_position
		boss._face(signf(diff.x))
		boss._begin_attack("attack2" if index < 4 else "rupture" if index < 8 else "attack", diff, player.global_position)
		active_seen = true
	if active_seen and not captured:
		var active: bool = (boss.mode == "attack" and boss.fired and boss.timer > boss.animation_length*0.12) if index < 4 else (boss.rupture_left > 0.10 and boss.rupture_left < 0.18) if index < 8 else (not boss.shots.is_empty() and float(boss.shots[0].life) < 1.0)
		if active:
			captured = true
			if auto_capture: call_deferred("capture")
	if elapsed > 3.4 and not auto_capture:
		show_variant(index)
	queue_redraw()
func capture() -> void:
	await RenderingServer.frame_post_draw
	var path := "/mnt/data/Morph_FX_Capturas/%02d.png" % (index+1)
	var img := get_viewport().get_texture().get_image()
	var error := img.save_png(path)
	print("FX CAPTURE ",index+1," ",NAMES[index]," attack=",boss.attack_kind," result=",error)
	capture_count += 1
	if capture_count >= NAMES.size():
		get_tree().quit(0)
	else:
		show_variant(index+1)
func alpha(c: Color, a: float) -> Color:
	return Color(c.r,c.g,c.b,clampf(a,0.0,1.0))
func poly(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),color)
func glow(at: Vector2, size: float, strength: float) -> void:
	for i in range(4,0,-1):
		draw_circle(at,size * float(i)/4.0,alpha(MID,0.045*strength))
func spark(at: Vector2, r: float, c: Color) -> void:
	poly([at+Vector2(0,-r*1.5),at+Vector2(r,0),at+Vector2(0,r*1.5),at+Vector2(-r,0)],c)
func ring(at: Vector2, rx: float, ry: float, a: float, turn: float=0.0) -> void:
	var pts := PackedVector2Array()
	for j in range(33):
		var angle := TAU*float(j)/32.0
		pts.append(at + Vector2(cos(angle)*rx,sin(angle)*ry))
	draw_polyline(pts,alpha(VIOLET,a),1.0)
	for j in range(8):
		var angle := TAU*float(j)/8.0+turn
		spark(at+Vector2(cos(angle)*rx,sin(angle)*ry),1.6,alpha(LIGHT,a))
func trail(at: Vector2, count: int, t: float, width: float, height: float, a: float) -> void:
	for j in range(count):
		var q := float(j)*2.399963
		var off := Vector2(sin(q)*width*(0.4+0.6*t),-absf(cos(q))*height*t)
		var fade := 1.0-fposmod(t+float(j)*0.073,1.0)
		spark(at+off,1.0+float(j%3)*0.45,alpha(LIGHT,a*fade))
func crescent(at:Vector2, dir:float, r:float, thickness:float, angle:float, a:float) -> void:
	var pts := PackedVector2Array()
	for j in range(15):
		var theta := -1.25 + 2.5*float(j)/14.0 + angle
		pts.append(at+Vector2(dir*cos(theta)*r,sin(theta)*r))
	for j in range(14,-1,-1):
		var theta := -1.25 + 2.5*float(j)/14.0 + angle
		var rr := r-thickness*sin(PI*float(j)/14.0)
		pts.append(at+Vector2(dir*cos(theta)*rr,sin(theta)*rr))
	draw_colored_polygon(pts,alpha(DEEP,a))
	var outer := PackedVector2Array()
	for j in range(15): outer.append(pts[j])
	draw_polyline(outer,alpha(VIOLET,a),2.8)
	draw_polyline(outer,alpha(LIGHT,a),0.9)
func sword(at:Vector2, h:float, tilt:float, a:float, style:int) -> void:
	var tip := at+Vector2(tilt,-h)
	var neck := at+Vector2(tilt*0.72,-h*0.70)
	var handle := at+Vector2(tilt*0.89,-h*0.9)
	var w := 4.0 if style==0 else 5.0 if style==1 else 3.0
	# Blade emerges point-first; guard and grip are near the ground.
	var guard := at+Vector2(tilt*0.18,-h*0.18)
	poly([at+Vector2(-w,-2),guard+Vector2(-w,-1),tip,guard+Vector2(w,-1),at+Vector2(w,-2)],alpha(DEEP,a))
	poly([guard+Vector2(-w,-1),tip,guard+Vector2(0,-1)],alpha(MID,a))
	poly([tip,guard+Vector2(w,-1),guard+Vector2(0,-1)],alpha(VIOLET,a))
	draw_line(tip,guard,alpha(LIGHT,a),1.2)
	draw_line(guard+Vector2(-w-3,0),guard+Vector2(w+3,0),alpha(LIGHT,a),2.0)
	draw_line(guard,at,alpha(MID,a),2.5)
	if style == 2: spark(guard,3.0,alpha(LIGHT,a))
	if style == 3: draw_line(neck,handle,alpha(LIGHT,a),1.5)
func _draw() -> void:
	if not ready_lab or not is_instance_valid(boss) or not active_seen: return
	var v := index % 4
	var face: float = boss.facing
	var feet: Vector2 = boss.global_position
	var p := clampf(1.0-boss.timer/maxf(boss.animation_length,0.01),0.0,1.0)
	if index < 4 and boss.mode == "attack":
		var at := feet+Vector2(face*22,-29)
		if not boss.fired:
			glow(at,12,0.7)
			trail(at,8,p,14,15,0.8)
			if v==3: ring(at,13,13,0.55,p*3.0)
		else:
			var a := clampf(boss.timer/(boss.animation_length*0.36),0.0,1.0)
			glow(at+Vector2(face*15,0),29,a)
			match v:
				0: crescent(at,face,39,11,-0.10,a)
				1:
					crescent(at,face,39,8,-0.28,a)
					crescent(at+Vector2(face*3,-4),face,30,7,0.4,a*0.8)
				2:
					for j in range(3): crescent(at+Vector2(-face*j*6,j*2),face,39-j*3,10,0.12,a*(1.0-j*0.23))
				3:
					ring(at+Vector2(face*12,0),24,24,a*0.85,p*2.0)
					crescent(at,face,37,8,0.02,a)
			trail(at+Vector2(face*27,10),14,1.0-a*0.6,25,40,a)
	elif index < 8:
		var at: Vector2 = boss.cast_point
		if boss.mode=="attack" and not boss.fired:
			var a := 0.45+0.4*p
			draw_rect(Rect2(at+Vector2(-26,-2),Vector2(52,2)),alpha(MID,a))
			ring(at,26,4,a,p)
			if v==2: ring(at,17,3,a,p*2)
			for j in range(5): spark(at+Vector2((j-2)*10,-4-p*6),1.4,alpha(VIOLET,a))
		elif boss.rupture_left>0.0:
			var q: float = 1.0-boss.rupture_left/boss.rupture_time
			var a := clampf(boss.rupture_left/boss.rupture_time*1.8,0.0,1.0)
			var rise := minf(1.0,q*4.5+0.2)
			glow(at+Vector2(0,-14),30,a)
			ring(at,26,5,a,q*2)
			for j in range(5):
				var x := (j-2)*10.0
				var h := (44.0-absf(x)*0.55)*rise
				var tilt := x*0.24 if v==1 else 0.0
				if v==3: tilt = -x*0.16
				sword(at+Vector2(x,0),h,tilt,a,v)
			if v==1:
				for j in range(4): draw_line(at+Vector2((j-1.5)*8,0),at+Vector2((j-1.5)*16,-7),alpha(VIOLET,a),1.5)
			if v==2: ring(at+Vector2(0,-15),23,9,a*0.7,q*4)
			if v==3:
				for j in range(3): crescent(at+Vector2((j-1)*13,-13),1.0,13,5,0.3,a*0.6)
			trail(at,25,q+0.2,31,49,a)
	else:
		if boss.mode=="attack" and not boss.fired:
			var at: Vector2 = boss.cast_point
			glow(at+Vector2(0,-9),19,p)
			ring(at,22,4,0.35+0.55*p,p*4)
			trail(at,12,p,20,25,0.8)
		for shot in boss.shots:
			if String(shot.get("kind","")) != "guardian_wave": continue
			var at:Vector2 = shot.pos
			var dir := signf(shot.vel.x)
			var a := minf(1.0,float(shot.life)*4.0)
			glow(at+Vector2(0,-14),24,a)
			match v:
				0:
					crescent(at+Vector2(-dir*10,-12),dir,25,10,0.14,a)
					crescent(at+Vector2(-dir*19,-9),dir,17,6,0.1,a*0.45)
				1:
					for j in range(4):
						var b := at+Vector2(-dir*j*9,0)
						var h := 35.0-j*6
						poly([b+Vector2(-6,0),b+Vector2(dir*4,-h),b+Vector2(8,0)],alpha(MID,a*(1-j*0.15)))
						draw_line(b+Vector2(dir*4,-h),b,alpha(LIGHT,a),1.2)
				2:
					poly([at+Vector2(dir*17,0),at+Vector2(dir*5,-30),at+Vector2(-dir*5,-20),at+Vector2(-dir*25,-3),at+Vector2(-dir*28,0)],alpha(DEEP,a))
					crescent(at+Vector2(-dir*8,-10),dir,24,7,0.2,a)
					for j in range(3): draw_line(at+Vector2(-dir*(12+j*6),-3-j*4),at+Vector2(-dir*(28+j*4),-1),alpha(VIOLET,a*0.6),2)
				3:
					ring(at+Vector2(0,-16),14,16,a,elapsed*4)
					crescent(at+Vector2(-dir*8,-12),dir,23,7,0.05,a)
					spark(at+Vector2(dir*8,-12),4,alpha(LIGHT,a))
			draw_line(at+Vector2(-dir*26,-1),at+Vector2(dir*19,-1),alpha(VIOLET,a),2.0)
			trail(at+Vector2(-dir*13,0),12,1.0-float(shot.life)/1.28,28,33,a)
