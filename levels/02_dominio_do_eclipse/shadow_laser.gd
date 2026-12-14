extends StaticBody2D
## Physical wall, solid during regular damage i-frames, regular dash and morph.
@export var floor_y: float = 262.0
@export var beam_top: float = 0.0
@export var damage: float = 2.0
var clock := 0.0
var was_phasing := false
var entry_side := -1.0
var tracked: Player
const CLEARANCE := 18.0
func _ready() -> void:
	add_to_group("ShadowLaser")
	collision_layer = 1
	collision_mask = 0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8.0, 1000.0)
	var c := CollisionShape2D.new()
	c.shape = shape
	c.position = Vector2(0, 200)
	add_child(c)
func _process(delta: float) -> void:
	clock += delta
	queue_redraw()
func _is_shadow_dash(p: Player) -> bool:
	return p.has_upgraded_dash() and p.has_ability("dash") and p.current_state == p.dash_state and p.dash_invulnerable
func before_motion(p: Player) -> void:
	if tracked != p:
		tracked = p
		was_phasing = false
		entry_side = -1.0 if p.global_position.x < global_position.x else 1.0
	var dx := p.global_position.x - global_position.x
	var phasing := _is_shadow_dash(p)
	if phasing and not was_phasing:
		entry_side = -1.0 if dx < 0.0 else 1.0
		p.add_collision_exception_with(self)
	elif not phasing and was_phasing:
		p.remove_collision_exception_with(self)
		# An incomplete dash cannot leave the player inside a solid beam or push them through it.
		if absf(dx) < CLEARANCE:
			p.global_position.x = global_position.x + entry_side * CLEARANCE
			p.velocity.x = 0.0
	was_phasing = phasing
func after_motion(p: Player) -> void:
	if was_phasing or _is_shadow_dash(p) or p.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning: return
	for i in range(p.get_slide_collision_count()):
		if p.get_slide_collision(i).get_collider() == self:
			p.take_damage(damage, Vector2(global_position.x, p.global_position.y))
			return
func _exit_tree() -> void:
	if is_instance_valid(tracked): tracked.remove_collision_exception_with(self)
func _draw() -> void:
	var a := Vector2(0, beam_top)
	var b := Vector2(0, floor_y)
	var pulse := 0.82 + 0.18 * sin(clock * 8.0)
	for i in range(5, 0, -1):
		draw_line(a,b,Color(0.95,0.13,0.25,0.065*pulse),float(i)*4.0)
	draw_line(a,b,Color(0.75,0.06,0.18,0.95),8.0)
	draw_line(a,b,Color(1.0,0.39,0.25,pulse),4.0)
	draw_line(a,b,Color(1.0,0.9,0.64,pulse),1.5)
	for at in [a,b]:
		draw_rect(Rect2(at-Vector2(11,4),Vector2(22,8)),Color("482a38"))
		draw_rect(Rect2(at-Vector2(8,2),Vector2(16,4)),Color("b07b55"))
		draw_circle(at,3.0,Color("ffcb78"))
	for i in range(12):
		var f := fposmod(float(i)/12.0-clock*0.48,1.0)
		var point := Vector2(sin(float(i)*2.1+clock*5.0)*6.0,lerpf(beam_top,floor_y,f))
		draw_rect(Rect2(point,Vector2(1,3)),Color(1,0.48,0.26,0.6))
