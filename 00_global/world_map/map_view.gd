extends Control
const GOTHIC = preload("res://general/fonts/alagard.ttf")
const PLAYER_HEAD = preload("res://00_global/world_map/player_head_16x18.png")
const LOCK_ICON = preload("res://00_global/world_map/map_lock_16.png")
const GOLD = Color("eac183")
const DIM = Color("a99ba4")
const PAPER = Color("eee0c9")
const LOCK = Color("e3a04e")
const AREA = Rect2(15, 54, 450, 161)
const BASE = Vector2(480, 270)
var manager: CanvasLayer
var region: int = 1
var zoom: float = 1.0
var pan := Vector2.ZERO
var selected: String = ""
var clock: float = 0.0
var dragging: bool = false
var drag_start := Vector2.ZERO
var drag_pan := Vector2.ZERO
var moved: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _region_visible(target: int) -> bool:
	return target == 1 or manager.has_known_region(target) or (manager.rooms.has(manager.current_path) and int(manager.rooms[manager.current_path].region) == target)

func _can_switch_regions() -> bool:
	return _region_visible(2)

func reset_view() -> void:
	region = int(manager.rooms[manager.current_path].region)
	zoom = 1.0
	pan = Vector2.ZERO
	_focus_current()
	selected = manager.current_path
	dragging = false
	queue_redraw()

func tick(delta: float) -> void:
	clock += delta
	var direction := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if direction != Vector2.ZERO:
		pan -= direction.normalized() * delta * 120.0
		_limit_pan()
	queue_redraw()

# Region 2 descends at the Baluarte, with optional rooms around the main route.
func _layout_center() -> Vector2:
	return Vector2(651.0, 110.0) if region == 2 else Vector2(436.52, 196.0)

func _minimum_zoom() -> float:
	return 0.30 if region == 2 else 0.44

func _limit_pan() -> void:
	var half_width: float = 675.0 if region == 2 else 486.0
	var half_height: float = 104.0 if region == 2 else 169.0
	var extent := Vector2(maxf(0.0, half_width * zoom - AREA.size.x / 2.0 + 8.0), maxf(0.0, half_height * zoom - AREA.size.y / 2.0 + 10.0))
	pan = pan.clamp(-extent, extent)

func _focus_current() -> void:
	if manager.rooms.has(manager.current_path):
		var room: Dictionary = manager.rooms[manager.current_path]
		if int(room.region) == region:
			var xy: Array = room.xy
			pan = (_layout_center() - Vector2(float(xy[0]), float(xy[1]))) * zoom
	_limit_pan()

func _map_point(room: Dictionary) -> Vector2:
	var xy: Array = room.xy
	return AREA.get_center() + (Vector2(float(xy[0]), float(xy[1])) - _layout_center()) * zoom + pan

# The same projection is used for the player and all sanctuary markers.
func _world_x(rect: Rect2, room: Dictionary, x: float) -> float:
	var fraction := clampf(x / maxf(1.0, float(room.width)), 0.0, 1.0)
	return lerpf(rect.position.x + 3.0 * zoom, rect.end.x - 3.0 * zoom, fraction)

func _track_point(rect: Rect2, room: Dictionary, x: float) -> Vector2:
	return Vector2(_world_x(rect, room, x), rect.get_center().y + 3.0 * zoom)

func _player_point(rect: Rect2, room: Dictionary, player: Player) -> Vector2:
	if not is_instance_valid(player):
		return _track_point(rect, room, float(room.width) * 0.5)
	# Snap only while inside the sanctuary's interaction footprint.
	for item in room.icons:
		if item.type == "save" and item.has("x"):
			if absf(player.global_position.x - float(item.x)) <= 23.0 and absf(player.global_position.y - float(item.y)) <= 52.0:
				return _track_point(rect, room, float(item.x))
	return _track_point(rect, room, player.global_position.x)

func _room_rect(room: Dictionary) -> Rect2:
	var dimensions := _display_dimensions(room)
	return Rect2(_map_point(room) - dimensions / 2.0, dimensions)

func _logical(point: Vector2) -> Vector2:
	return point * BASE / size


func _short_room_label(room: Dictionary) -> String:
	if int(room.region) == 2 and str(room.path).ends_with("/09_malgar.tscn"): return "Malgar"
	var title := str(room.get("title", ""))
	if title.is_empty():
		var base := str(room.path).get_file().get_basename()
		return base.split("_")[0].capitalize()
	var words := title.split(" ", false)
	var filtered: Array[String] = []
	for w in words:
		var lw := w.to_lower()
		if lw in ["o", "a", "os", "as", "do", "da", "dos", "das", "de"]:
			continue
		filtered.append(w)
	if filtered.is_empty():
		filtered = words
	return filtered[0]

func _draw_sparkles() -> void:
	for i in range(18):
		var seed := float(i) * 17.13
		var x := 24.0 + fmod(seed * 19.3 + clock * (4.0 + fmod(seed, 3.0)), 430.0)
		var y := 64.0 + fmod(seed * 11.7 + sin(clock * 0.8 + seed) * 9.0 + clock * (1.6 + fmod(seed, 2.0)), 142.0)
		var alpha := 0.10 + 0.10 * (0.5 + 0.5 * sin(clock * 1.8 + seed))
		var c := Color(0.93, 0.80, 0.62, alpha)
		draw_circle(Vector2(x,y), 0.45 + 0.25 * (0.5 + 0.5 * sin(clock * 2.3 + seed)), c)


func _atlas_joint(p: Vector2, color: Color) -> void:
	if not AREA.grow(-3).has_point(p):
		return
	draw_circle(p, 1.9 * zoom, Color(0.06, 0.05, 0.09, 0.55))
	draw_circle(p, 1.25 * zoom, color)
	draw_circle(p, 0.55 * zoom, Color(color.r + (1.0 - color.r) * 0.25, color.g + (1.0 - color.g) * 0.25, color.b + (1.0 - color.b) * 0.25, color.a))

func _label_font_size(text_value: String, width_px: float, base_size: int = 7) -> int:
	var size := base_size
	var estimated := float(text_value.length()) * float(size) * 0.47
	while size > 5 and estimated > width_px - 5.0:
		size -= 1
		estimated = float(text_value.length()) * float(size) * 0.47
	return size

func _display_dimensions(room: Dictionary) -> Vector2:
	var dimensions := Vector2(float(room.map_width), float(room.get("map_height", 22.0))) * zoom
	if region == 1:
		var label := _short_room_label(room)
		var desired_width := (float(label.length()) * 4.8 + 10.0) * zoom
		if label.begins_with("Refúgio"):
			desired_width += 6.0 * zoom
		dimensions.x = maxf(dimensions.x, desired_width)
	return dimensions

func _set_region(value: int) -> void:
	if not _region_visible(value):
		return
	region = value
	pan = Vector2.ZERO
	zoom = 1.0 if int(manager.rooms[manager.current_path].region) == region else _minimum_zoom()
	_focus_current()
	selected = manager.current_path if int(manager.rooms[manager.current_path].region) == region else ""
	queue_redraw()

func _change_zoom(amount: float, anchor: Vector2) -> void:
	var previous := zoom
	zoom = clampf(zoom * amount, _minimum_zoom(), 2.8)
	pan = anchor - AREA.get_center() - (anchor - AREA.get_center() - pan) * zoom / previous
	_limit_pan()

func handle_event(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: _set_region(1)
			KEY_2:
				if _region_visible(2): _set_region(2)
			KEY_TAB:
				if _can_switch_regions(): _set_region(3 - region)
			KEY_HOME: reset_view()
			KEY_EQUAL, KEY_KP_ADD: _change_zoom(1.18, AREA.get_center())
			KEY_MINUS, KEY_KP_SUBTRACT: _change_zoom(1.0 / 1.18, AREA.get_center())
	if event is InputEventMouseButton:
		var p := _logical(event.position)
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and AREA.has_point(p): _change_zoom(1.18, p)
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and AREA.has_point(p): _change_zoom(1.0 / 1.18, p)
			if event.button_index == MOUSE_BUTTON_LEFT:
				if Rect2(16, 29, 141, 20).has_point(p): _set_region(1)
				elif Rect2(161, 29, 141, 20).has_point(p) and _region_visible(2): _set_region(2)
				elif Rect2(29, 10, 80, 16).has_point(p): manager.show_status()
				elif Rect2(111,10,72,16).has_point(p): manager.show_memories()
				elif Rect2(427, 10, 25, 16).has_point(p): manager._close(true)
				elif Rect2(345, 29, 41, 20).has_point(p): reset_view()
				elif Rect2(389, 29, 22, 20).has_point(p): _change_zoom(1.0/1.18, AREA.get_center())
				elif Rect2(414, 29, 22, 20).has_point(p): _change_zoom(1.18, AREA.get_center())
				elif AREA.has_point(p):
					dragging = true
					moved = false
					drag_start = p
					drag_pan = pan
		elif event.button_index == MOUSE_BUTTON_LEFT and dragging:
			dragging = false
			if not moved:
				for key in manager.known:
					var room: Dictionary = manager.rooms[key]
					if int(room.region) == region and _room_rect(room).has_point(p):
						selected = key
						break
	if event is InputEventMouseMotion and dragging:
		var distance := _logical(event.position) - drag_start
		if distance.length() > 2.0: moved = true
		if moved:
			pan = drag_pan + distance
			_limit_pan()
	queue_redraw()

func _label(value: String, rect: Rect2, color: Color = PAPER, font_size: int = 9, font: Font = GOTHIC, alignment: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(font, Vector2(rect.position.x, rect.position.y + (rect.size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0), value, alignment, rect.size.x, font_size, color)

func _button(rect: Rect2, value: String, active: bool = false) -> void:
	draw_rect(rect, Color("49212a") if active else Color("201b23"))
	draw_rect(rect, GOLD if active else Color("9b7047"), false, 0.75)
	_label(value, rect, GOLD if active else PAPER, 9)

func _diamond(p: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r), p+Vector2(r,0), p+Vector2(0,r), p+Vector2(-r,0)]), color)

func _symbol(kind: String, p: Vector2, r: float, active: bool = true) -> void:
	var color := Color("d7ae74") if active else Color("7a7379")
	match kind:
		"save":
			draw_circle(p, r * (1.5 + sin(clock*3.0)*0.15), Color(0.69,0.25,0.86,0.15))
			draw_circle(p, r*0.78, Color("dc80f0"))
			draw_circle(p-Vector2(r*0.15,r*0.22),r*0.23,Color("fff0ff"))
		"boss":
			var ring := Color("d55d6f") if active else Color("71827f")
			var fill := Color("5b202d") if active else Color("263333")
			draw_circle(p, r * 1.08, fill)
			draw_circle(p, r * 1.08, ring, false, 1.0)
			# tiny skull emblem
			draw_circle(p + Vector2(0, -r * 0.06), r * 0.48, Color("f0d3cf") if active else Color("b9c8c2"))
			draw_circle(p + Vector2(-r * 0.18, -r * 0.1), r * 0.08, fill)
			draw_circle(p + Vector2(r * 0.18, -r * 0.1), r * 0.08, fill)
			draw_line(p + Vector2(-r * 0.20, r * 0.26), p + Vector2(r * 0.20, r * 0.26), fill, 0.8)
			draw_line(p + Vector2(-r * 0.45, -r * 0.45), p + Vector2(-r * 0.18, -r * 0.82), ring, 0.9)
			draw_line(p + Vector2(r * 0.45, -r * 0.45), p + Vector2(r * 0.18, -r * 0.82), ring, 0.9)
		"upgrade", "ability":
			_diamond(p,r,color)
			draw_line(p+Vector2(0,-r+1),p+Vector2(0,r-1),Color("4b3333"),0.7)
		"lock":
			var lock_size := Vector2(r * 3.0, r * 3.0)
			draw_texture_rect(LOCK_ICON, Rect2(p - lock_size * 0.5, lock_size), false)
		"player":
			draw_circle(p, r * 2.0, Color(1, 0.76, 0.36, 0.10 + 0.04 * sin(clock * 4.0)))
			var head_size := Vector2(r * 2.66, r * 3.0)
			draw_texture_rect(PLAYER_HEAD, Rect2(p - head_size * 0.5, head_size), false)

# Coordinates in region 1 are a scaled projection of the actual scene portals.
func _atlas_point(p: Array) -> Vector2:
	return AREA.get_center() + (Vector2(float(p[0]), float(p[1])) - _layout_center()) * zoom + pan

func _clip_segment(a: Vector2, b: Vector2) -> PackedVector2Array:
	var bounds := AREA.grow(-1.5)
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for axis in range(2):
		if absf(d[axis]) < 0.0001:
			if a[axis] < bounds.position[axis] or a[axis] > bounds.end[axis]: return PackedVector2Array()
			continue
		var u := (bounds.position[axis] - a[axis]) / d[axis]
		var v := (bounds.end[axis] - a[axis]) / d[axis]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
		if t0 > t1: return PackedVector2Array()
	return PackedVector2Array([a + d * t0, a + d * t1])

func _atlas_line(a: Vector2, b: Vector2, color: Color, dashed: bool = false, width: float = 1.0) -> void:
	var clipped := _clip_segment(a, b)
	if clipped.size() != 2 or clipped[0].distance_squared_to(clipped[1]) < 0.001: return
	if region == 2:
		var w := clampf(width * zoom, 0.6, 1.5)
		if dashed:
			draw_dashed_line(clipped[0], clipped[1], color, w, maxf(1.8, 3.0*zoom))
		else:
			draw_line(clipped[0], clipped[1], Color("3e2628"), w + 0.8, true)
			draw_line(clipped[0], clipped[1], color, w, true)
		return
	var shadow := Color(0.04, 0.03, 0.08, minf(1.0, color.a + 0.40))
	var glow := Color(color.r, color.g, color.b, color.a * 0.26)
	var hi := Color(minf(1.0, color.r + 0.20), minf(1.0, color.g + 0.18), minf(1.0, color.b + 0.18), color.a * 0.70)
	if dashed:
		draw_dashed_line(clipped[0], clipped[1], shadow, width + 1.8, 2.8)
		draw_dashed_line(clipped[0], clipped[1], color, width + 0.55, 2.8)
		draw_dashed_line(clipped[0], clipped[1], hi, maxf(0.55, width - 0.05), 2.8)
	else:
		draw_line(clipped[0], clipped[1], glow, width + 2.2, true)
		draw_line(clipped[0], clipped[1], shadow, width + 1.7, true)
		draw_line(clipped[0], clipped[1], color, width + 0.55, true)
		draw_line(clipped[0], clipped[1], hi, maxf(0.55, width - 0.05), true)

func _atlas_lock(p: Vector2) -> void:
	var r := clampf(2.8 * zoom, 1.65, 3.0)
	if not AREA.grow(-r * 1.6 - 1.0).has_point(p): return
	# An opaque backing separates the padlock from the connecting line.
	draw_circle(p, r * 1.52, Color("100e16"))
	_symbol("lock", p, r)

func _atlas_link(edge: Dictionary, locked: bool, revealed: bool) -> void:
	var route: Array = edge.get("route", [])
	if route.size() < 3: return
	var points := PackedVector2Array()
	for p in route: points.append(_atlas_point(p))
	var col := LOCK if locked else (Color("ba8672") if region == 2 else Color("c8a6b3"))
	var marker := points[1]
	if not revealed:
		# Do not reveal the other room: only its actual exit direction.
		var direction := (points[2] - points[1]).normalized()
		var length := minf(8.0 * zoom, points[1].distance_to(points[2]))
		var tip := points[1] + direction * length
		_atlas_line(points[1], tip, col, true, 1.35)
		_atlas_joint(points[1], col)
		if locked: _atlas_lock(tip)
		return
	var longest := -1.0
	# The first and last segments are inside the corresponding rooms.
	for i in range(1, points.size()-2):
		_atlas_line(points[i], points[i+1], col, locked, 1.45)
		_atlas_joint(points[i], col)
		_atlas_joint(points[i+1], col)
		var length := points[i].distance_to(points[i+1])
		if length > longest:
			longest = length
			marker = (points[i] + points[i+1]) * 0.5
	if locked: _atlas_lock(marker)

func _atlas_clean_outline(rect: Rect2, color: Color, width: float) -> void:
	var points := PackedVector2Array([rect.position, Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y),rect.position])
	for i in range(4):
		var segment := _clip_segment(points[i], points[i+1])
		if segment.size() == 2: draw_line(segment[0],segment[1],color,width,true)

func _atlas_room_outline(rect: Rect2, color: Color, width: float) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, a.y)
	var c := rect.end
	var d := Vector2(a.x, c.y)
	_atlas_line(a,b,color,false,width)
	_atlas_line(b,c,color,false,width)
	_atlas_line(c,d,color,false,width)
	_atlas_line(d,a,color,false,width)

func _atlas_portals(room: Dictionary) -> void:
	for edge in room.edges:
		if not manager.edge_visible(edge): continue
		var route: Array = edge.get("route", [])
		if route.size() < 2: continue
		var a := _atlas_point(route[0])
		var b := _atlas_point(route[1])
		var color := LOCK if manager.edge_locked(edge) else Color("9fd0cc")
		_atlas_line(a,b,Color(color.r, color.g, color.b, 0.72),false,0.8)
		if AREA.grow(-3).has_point(a):
			draw_circle(a, maxf(0.75, 1.35*zoom), Color(0.04,0.03,0.08,0.6))
			draw_circle(a, maxf(0.55, 1.0*zoom), color)

func _draw_link(a: Dictionary, b: Dictionary, locked: bool, revealed: bool) -> void:
	var p := _map_point(a)
	var q := _map_point(b)
	if not AREA.grow(-3).has_point(p): return
	var direction := (q-p).normalized()
	var start := p + direction * minf(float(a.map_width)*zoom/2.0, 11.0*zoom/maxf(absf(direction.y),0.01))
	if absf(direction.y) < 0.1: start = p + direction * float(a.map_width)*zoom/2.0
	if not revealed:
		var end := start + direction * 6.0 * zoom
		if AREA.has_point(end):
			draw_dashed_line(start,end,LOCK if locked else Color("8a7685"),1.2,2.0)
			if locked: _symbol("lock",end,2.4)
		return
	# Connections are schematic, not a literal floor plan.
	if not AREA.grow(-3).has_point(q): return
	var points := PackedVector2Array([p,q])
	if absf(p.y-q.y)>1 and absf(p.x-q.x)>1:
		var y := (p.y+q.y)/2.0
		points = PackedVector2Array([p,Vector2(p.x,y),Vector2(q.x,y),q])
	var col := LOCK if locked else Color("c8a6b3")
	if locked:
		var longest := 0.0
		var lock_at := (p+q)/2
		for i in range(points.size()-1):
			draw_dashed_line(points[i],points[i+1],col,1.2,3.0)
			var distance := points[i].distance_to(points[i+1])
			if distance>longest:
				longest=distance
				lock_at=(points[i]+points[i+1])/2
		_symbol("lock",lock_at,3.0)
	else:
		draw_polyline(points,col,1.3,true)

func _draw() -> void:
	if manager == null or manager.rooms.is_empty() or size.x < 1 or size.y < 1: return
	draw_set_transform(Vector2.ZERO,0.0,size/BASE)
	draw_rect(Rect2(Vector2.ZERO,BASE),Color("120e13"))
	# Restrained antique-paper texture, with deterministic lines and corner accents.
	for i in range(0,480,6):
		draw_line(Vector2(i,0),Vector2(i,270),Color(0.65,0.4,0.37,0.025),0.5)
	preload("res://00_global/medieval.gd").frame(self,Rect2(3,2,474,266))
	preload("res://00_global/medieval.gd").title(self,Vector2(297,18),98,20)
	_label("CARTOGRAFIA DA VIGÍLIA",Rect2(170,9,254,18),GOLD,14)
	_button(Rect2(111,10,72,16),"J · Memórias")
	_button(Rect2(29,10,80,16),"I · Inventário")
	_button(Rect2(427,10,25,16),"X")
	_button(Rect2(16,29,141,20),"1  Terras Abandonadas",region==1)
	if _region_visible(2):
		_button(Rect2(161,29,141,20),"2  Domínio do Eclipse",region==2)
	_button(Rect2(345,29,41,20),"Local")
	_button(Rect2(389,29,22,20),"-")
	_button(Rect2(414,29,22,20),"+")
	_label(str(roundi(zoom*100.0))+"%",Rect2(438,29,29,20),DIM,8)
	draw_rect(AREA,Color("100e16"))
	draw_rect(AREA,Color("926943"),false,0.8)
	for x in range(24,460,12):
		for y in range(61,211,12):
			draw_circle(Vector2(x,y),0.35,Color("322935"))
	_draw_sparkles()
	var done: Dictionary = {}
	var count := 0
	var total := 0
	for key in manager.rooms:
		var room: Dictionary = manager.rooms[key]
		if int(room.region) != region: continue
		total += 1
		if not manager.known.has(key): continue
		count += 1
		for edge in room.edges:
			if not manager.edge_visible(edge): continue
			var other: Dictionary = manager.rooms[edge.to]
			if int(other.region) != region:
				_atlas_link(edge, manager.edge_locked(edge), false)
				continue
			var k := str(key)+"|"+str(edge.to)
			var reverse := str(edge.to)+"|"+str(key)
			if done.has(reverse): continue
			done[k] = true
			var locked: bool = manager.edge_locked(edge)
			for back in other.edges:
				if back.to == key and manager.known.has(edge.to): locked = locked or manager.edge_locked(back)
			_atlas_link(edge,locked,manager.known.has(edge.to))
	for key in manager.known:
		var room: Dictionary = manager.rooms[key]
		if int(room.region) != region: continue
		var rect := _room_rect(room)
		if not AREA.grow(-2).intersects(rect): continue
		var current: bool = key == manager.current_path
		var color := Color("25484c") if region==1 else Color("572a3b")
		var outline := Color("679b9b") if region==1 else Color("b16c76")
		var clipped := rect.intersection(AREA.grow(-1.5))
		draw_rect(clipped,color)
		var edge_color := GOLD if current or key == selected else outline
		if region == 1:
			_atlas_room_outline(rect.grow(-1.5*zoom),color.lightened(0.09),0.5)
			_atlas_room_outline(rect, edge_color, 1.45 if current else 0.8)
		else:
			# Fine, zoom-aware borders keep the full-region view readable.
			_atlas_clean_outline(rect, edge_color, clampf(zoom * 1.25, 0.65, 1.7) if current else clampf(zoom * 0.8, 0.45, 1.1))
			if zoom >= 0.65:
				_atlas_clean_outline(rect.grow(-1.6*zoom), color.lightened(0.12), 0.5)
		if current and AREA.grow(-4).encloses(rect):
			draw_rect(rect.grow(2.2 + 0.4 * sin(clock * 3.0)), Color(GOLD.r, GOLD.g, GOLD.b, 0.08 + 0.04 * sin(clock * 3.0)), false, 0.9)
		_atlas_portals(room)
		var symbols: Array = []
		var saves: Array[Vector2] = []
		for item in room.icons:
			if item.type == "save":
				var save_pos := _track_point(rect, room, float(item.get("x", float(room.width) * 0.5)))
				saves.append(save_pos)
				if AREA.grow(-5*zoom).has_point(save_pos): _symbol("save", save_pos, 2.9 * zoom)
				continue
			if item.type in ["upgrade","ability"] and not manager.icon_active(item): continue
			symbols.append(item)
		var label_rect := Rect2(rect.position.x + 2.0 * zoom, rect.position.y + 1.0 * zoom, rect.size.x - 4.0 * zoom, 8.0 * zoom)
		var short_name := _short_room_label(room)
		if region == 1 and AREA.grow(-2).intersects(label_rect):
			_label(short_name, label_rect, PAPER, _label_font_size(short_name, label_rect.size.x, maxi(6, roundi(6.5 * zoom))))
		elif region == 2 and AREA.grow(-2).encloses(label_rect):
			var font_px := maxi(3, roundi(7.5 * zoom))
			while font_px > 3 and GOTHIC.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x > label_rect.size.x:
				font_px -= 1
			# At the overview use a room number if the complete word cannot fit; zoom reveals its name.
			if GOTHIC.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x > label_rect.size.x:
				short_name = str(room.path).get_file().get_basename().split("_")[0]
			_label(short_name, label_rect, PAPER, font_px)
		for i in range(mini(4,symbols.size())):
			var columns := mini(4, symbols.size())
			var icon_pos := rect.get_center()+Vector2((float(i)-(columns-1)*0.5)*7.2*zoom, 4.5*zoom)
			if current and region == 1: icon_pos.y += 4.0 * zoom
			if region == 2: icon_pos.y = rect.get_center().y + 2.5 * zoom
			if AREA.grow(-5*zoom).has_point(icon_pos): _symbol(str(symbols[i].type),icon_pos,2.8*zoom,manager.icon_active(symbols[i]))
		if current:
			var player := get_tree().get_first_node_in_group("Player") as Player
			var marker := _player_point(rect, room, player)
			if not AREA.grow(-7*zoom).has_point(marker): continue
			if saves.has(marker):
				draw_arc(marker, 4.9 * zoom, 0.0, TAU, 32, GOLD, maxf(0.7, zoom), true)
				_symbol("player", marker, 2.35 * zoom)
			else:
				_symbol("player",marker,3.0*zoom)
	# Paint map border and details. Room names and items never appear until visited.
	if count==0: _label("Região ainda não descoberta",AREA,DIM,15)
	var title_text := "Selecione uma sala descoberta"
	if manager.known.has(selected): title_text = str(manager.rooms[selected].title) + ("  •  Você está aqui" if selected==manager.current_path else "")
	_label(title_text,Rect2(16,217,448,14),GOLD,12)
	var pct := roundi(100.0*manager.known.size()/maxi(manager.rooms.size(),1))
	_label("Exploração: %d/%d  •  Mundo: %d%%" % [count,total,pct],Rect2(16,232,448,11),PAPER,9)
	var labels := [["player","Você"],["save","Santuário"],["boss","Chefe"],["upgrade","Melhoria"],["lock","Bloqueio"]]
	for i in range(labels.size()):
		var x := 35.0 + i*88.0
		_symbol(labels[i][0],Vector2(x,247),3.4)
		_label(labels[i][1],Rect2(x+7,241,79,12),DIM,8,GOTHIC,HORIZONTAL_ALIGNMENT_LEFT)
	var help_text := "M / Esc fechar   •   WASD mover   •   Scroll zoom   •   Clique na sala"
	if _can_switch_regions(): help_text += "   •   Tab região"
	_label(help_text,Rect2(16,252,448,10),DIM,8)
