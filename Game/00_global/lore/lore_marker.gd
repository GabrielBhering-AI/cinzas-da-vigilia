extends Node2D
signal placement_ready
var manager: Node
@export var memory_id: int = -1
@export var prepositioned := false
var grounded := false
var clock := 0.0
var prompt: Node2D
const MARKERS = [
	preload("res://00_global/lore/memorial_v3/01.png"),
	preload("res://00_global/lore/memorial_v3/02.png"),
	preload("res://00_global/lore/memorial_v3/03.png"),
	preload("res://00_global/lore/memorial_v3/04.png"),
	preload("res://00_global/lore/memorial_v3/05.png"),
	preload("res://00_global/lore/memorial_v3/06.png"),
	preload("res://00_global/lore/memorial_v3/07.png"),
	preload("res://00_global/lore/memorial_v3/08.png"),
	preload("res://00_global/lore/memorial_v3/09.png"),
	preload("res://00_global/lore/memorial_v3/10.png"),
	preload("res://00_global/lore/memorial_v3/11.png"),
	preload("res://00_global/lore/memorial_v3/12.png"),
	preload("res://00_global/lore/memorial_v3/13.png"),
	preload("res://00_global/lore/memorial_v3/14.png"),
	preload("res://00_global/lore/memorial_v3/15.png"),
	preload("res://00_global/lore/memorial_v3/16.png"),
	preload("res://00_global/lore/memorial_v3/17.png"),
	preload("res://00_global/lore/memorial_v3/18.png"),
	preload("res://00_global/lore/memorial_v3/19.png"),
	preload("res://00_global/lore/memorial_v3/20.png"),
	preload("res://00_global/lore/memorial_v4/21.png"),
	preload("res://00_global/lore/memorial_v4/22.png"),
	preload("res://00_global/lore/memorial_v4/23.png"),
	preload("res://00_global/lore/memorial_v4/24.png"),
	preload("res://00_global/lore/memorial_v4/25.png"),
	preload("res://00_global/lore/memorial_v4/26.png"),
	preload("res://00_global/lore/memorial_v4/27.png"),
	preload("res://00_global/lore/memorial_v4/28.png"),
	preload("res://00_global/lore/memorial_v4/29.png"),
	preload("res://00_global/lore/memorial_v4/30.png"),
	preload("res://00_global/lore/memorial_v4/31.png"),
	preload("res://00_global/lore/memorial_v4/32.png"),
	preload("res://00_global/lore/memorial_v4/33.png"),
	preload("res://00_global/lore/memorial_v4/34.png"),
	preload("res://00_global/lore/memorial_v4/35.png"),
	preload("res://00_global/lore/memorial_v4/36.png"),
	preload("res://00_global/lore/memorial_v4/37.png"),
	preload("res://00_global/lore/memorial_v4/38.png"),
	preload("res://00_global/lore/memorial_v4/39.png"),
	preload("res://00_global/lore/memorial_v4/40.png"),
	preload("res://00_global/lore/memorial_5.png"),
	preload("res://00_global/lore/memorial_estela_rachada.png")
]
const FONT = preload("res://general/fonts/alagard.ttf")

func _ready() -> void:
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	prompt = Node2D.new()
	prompt.z_index = 8
	prompt.z_as_relative = false
	add_child(prompt)
	prompt.draw.connect(_draw_prompt)
	if prepositioned:
		manager = Memories
		grounded = true
		queue_redraw()
		placement_ready.emit()
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree(): return
	var q := PhysicsRayQueryParameters2D.create(global_position - Vector2(0,12), global_position + Vector2(0,64), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = hit.position.y
		grounded = true
		queue_redraw()
	else:
		# Do not show an inscription floating over a pit.
		hide()
	placement_ready.emit()

func near_player() -> bool:
	if not grounded or not is_visible_in_tree(): return false
	var p := get_tree().get_first_node_in_group("Player") as Player
	return is_instance_valid(p) and p.hp > 0 and absf(p.global_position.x-global_position.x) <= 35 and absf(p.global_position.y-global_position.y) <= 36

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
	prompt.queue_redraw()

func _draw() -> void:
	if not grounded: return
	var known: bool = manager.found(memory_id)
	var glow := Color("c39968") if known else Color("cf554a")
	var style: int = clampi(manager.marker_style, 1, MARKERS.size())
	var tex: Texture2D = MARKERS[style-1]
	var height: float = 42.0 if style == 41 else float(tex.get_height())
	var width: float = height*float(tex.get_width())/float(tex.get_height())
	# Native pixel scale, with the bottom exactly on the collision surface.
	draw_texture_rect(tex, Rect2(-floorf(width/2),-height,width,height),false)
	if style == 41:
		var p := Vector2(0,-height*0.55)
		for i in range(3,0,-1):
			draw_circle(p,float(i)*1.6,Color(glow,0.045),true,-1,true)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-3),p+Vector2(2,0),p+Vector2(0,3),p+Vector2(-2,0)]),Color(glow,0.85))
		for i in range(5):
			var a := fposmod(clock*0.26+i*0.21,1.0)
			var spot := Vector2(sin(clock*0.8+i*2.1)*width*0.36,-height*0.58-a*height*0.65)
			draw_circle(spot,0.65,Color(glow,sin(a*PI)*0.8),true,-1,true)
		return
	# The approved estela uses the original cross, with a soft light only while unread.
	if style == 42:
		var center := Vector2(0,-height+23.0)
		if not known:
			for i in range(4,0,-1):
				draw_circle(center,float(i)*2.1,Color("d86a51",0.025+0.012*sin(clock*1.5)),true,-1,true)
		else:
			# Muted copper overlay on the engraved cross, preserving the original sprite.
			draw_line(Vector2(0,-height+17),Vector2(0,-height+30),Color("7e6d62"),1.0)
			draw_line(Vector2(-5,-height+21),Vector2(5,-height+21),Color("7e6d62"),1.0)
	if known: return
	# Small ambient embers, only above the stone; never a large symbol over the artwork.
	for i in range(4):
		var a: float = fposmod(clock * 0.24 + i * 0.27, 1.0)
		var spot := Vector2(sin(clock*0.8 + i*2.1)*minf(width*0.24,9.0),-height-2.0-a*11.0)
		draw_circle(spot,0.5,Color(glow,sin(a*PI)*0.68),true,-1,true)
func _draw_prompt() -> void:
	if not grounded or not near_player() or get_tree().paused: return
	var known: bool = manager.found(memory_id)
	var style: int = clampi(manager.marker_style, 1, MARKERS.size())
	var height: float = 42.0 if style == 41 else float(MARKERS[style-1].get_height())
	var msg := str(Preferences.display_text("E  •  ")) + ("Reler memória" if known else "Ler vestígio")
	var w := FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	var y := -maxf(height+19.0,58.0)
	var bounds := Rect2(-w/2-5,y-2,w+10,14)
	prompt.draw_rect(bounds,Color(0.04,0.03,0.04,0.92))
	prompt.draw_rect(bounds,Color("74545e"),false,0.6)
	prompt.draw_string(FONT,Vector2(-w/2,y+8),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e6d6be"))
