extends Node2D
## Production FX: laboratory variants 01, 08 and 10. Visuals only.
const DEEP = Color("452078")
const MID = Color("7935cd")
const VIOLET = Color("a76bff")
const LIGHT = Color("ead7ff")
# Outer edge of the original attack2 atlas (250x250), measured on frames 4, 5, 6.
# Points follow the actual blade sweep; mirroring and scale come from AnimatedSprite2D.
const STAFF_EDGE = {
	4: [Vector2(188,48),Vector2(208,56),Vector2(221,64),Vector2(229,72),Vector2(235,80),Vector2(239,88),Vector2(241,96),Vector2(242,104),Vector2(242,112),Vector2(241,120),Vector2(239,128),Vector2(236,136),Vector2(225,144)],
	5: [Vector2(218,72),Vector2(223,80),Vector2(227,88),Vector2(230,96),Vector2(234,104),Vector2(235,112),Vector2(235,120),Vector2(234,128),Vector2(233,136),Vector2(230,144),Vector2(224,152),Vector2(218,160),Vector2(207,168),Vector2(190,173)],
	6: [Vector2(232,120),Vector2(230,128),Vector2(228,136),Vector2(226,144),Vector2(221,152),Vector2(214,160),Vector2(205,168),Vector2(191,176),Vector2(173,179),Vector2(158,175)]
}
var boss: Node2D
func _ready() -> void:
	boss = get_parent()
	z_index = 2
func _process(_delta: float) -> void:
	queue_redraw()
func _atlas_point(point: Vector2) -> Vector2:
	var art: AnimatedSprite2D = boss.art
	var local := point - Vector2(125,125)
	local += art.offset
	if art.flip_h: local.x = -local.x
	if art.flip_v: local.y = -local.y
	return to_local(art.to_global(local))
func _staff_fx(p: float) -> void:
	var frame: int = boss.art.frame
	if frame < 4:
		# Charge at the original weapon head, not the middle of the swing.
		var charge_points := [Vector2(156,76),Vector2(115,81),Vector2(111,76),Vector2(114,69)]
		var at := _atlas_point(charge_points[clampi(frame,0,3)])
		glow(at,12,0.7)
		trail(at,8,p,12,13,0.8)
		return
	if not STAFF_EDGE.has(frame): return
	var source: Array = STAFF_EDGE[frame]
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var a := 1.0 if frame < 6 else 0.72
	for i in range(source.size()):
		var pt: Vector2 = source[i]
		var direction := (pt-Vector2(145,106)).normalized()
		var thickness := maxf(0.8,11.0*sin(PI*float(i)/float(source.size()-1)))
		outer.append(_atlas_point(pt+direction*1.0))
		inner.append(_atlas_point(pt-direction*thickness))
	var band := outer.duplicate()
	for i in range(inner.size()-1,-1,-1): band.append(inner[i])
	draw_colored_polygon(band,alpha(DEEP,a))
	draw_polyline(outer,alpha(VIOLET,a),2.8)
	draw_polyline(outer,alpha(LIGHT,a),0.9)
	# Small fragments follow the real outer edge of the slash.
	for i in range(2,outer.size()-1,2):
		var offset := (outer[i]-_atlas_point(Vector2(145,106))).normalized()*3.0
		spark(outer[i]+offset,1.0+float(i%3)*0.4,alpha(LIGHT,a*0.72))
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
	if not is_instance_valid(boss) or boss.is_dead or not is_instance_valid(boss.art): return
	var p := clampf(1.0-boss.timer/maxf(boss.animation_length,0.01),0.0,1.0)
	if boss.mode == "attack" and boss.attack_kind == "attack2":
		_staff_fx(p)
	# Option 08: Espadas espectrais. Preserve the original fixed warning and damage timing.
	if boss.mode == "attack" and boss.attack_kind == "rupture" and not boss.fired:
		var at := to_local(boss.cast_point)
		var a := 0.45+0.4*p
		draw_rect(Rect2(at+Vector2(-26,-2),Vector2(52,2)),alpha(MID,a))
		ring(at,26,4,a,p)
		for j in range(5): spark(at+Vector2((j-2)*10,-4-p*6),1.4,alpha(VIOLET,a))
	if boss.rupture_left > 0.0:
		var at := to_local(boss.cast_point)
		var q: float = 1.0-boss.rupture_left/boss.rupture_time
		var a := clampf(boss.rupture_left/boss.rupture_time*1.8,0.0,1.0)
		var rise := minf(1.0,q*4.5+0.2)
		glow(at+Vector2(0,-14),30,a)
		ring(at,26,5,a,q*2)
		for j in range(5):
			var x := (j-2)*10.0
			var h := (44.0-absf(x)*0.55)*rise
			sword(at+Vector2(x,0),h,-x*0.16,a,3)
		for j in range(3): crescent(at+Vector2((j-1)*13,-13),1.0,13,5,0.3,a*0.6)
		trail(at,25,q+0.2,31,49,a)
	# Option 10: Onda de cristais. Draw from the actual traveling projectile position.
	if boss.mode == "attack" and boss.attack_kind == "attack" and not boss.fired:
		var at := to_local(boss.cast_point)
		glow(at+Vector2(0,-9),19,p)
		ring(at,22,4,0.35+0.55*p,p*4)
		trail(at,12,p,20,25,0.8)
	for shot in boss.shots:
		if String(shot.get("kind","")) != "guardian_wave": continue
		var at := to_local(shot.pos)
		var dir := signf(shot.vel.x)
		var a := minf(1.0,float(shot.life)*4.0)
		glow(at+Vector2(0,-14),24,a)
		for j in range(4):
			var b := at+Vector2(-dir*j*9,0)
			var h := 35.0-j*6
			poly([b+Vector2(-6,0),b+Vector2(dir*4,-h),b+Vector2(8,0)],alpha(MID,a*(1-j*0.15)))
			draw_line(b+Vector2(dir*4,-h),b,alpha(LIGHT,a),1.2)
		draw_line(at+Vector2(-dir*26,-1),at+Vector2(dir*19,-1),alpha(VIOLET,a),2.0)
		trail(at+Vector2(-dir*13,0),12,1.0-float(shot.life)/1.28,28,33,a)
