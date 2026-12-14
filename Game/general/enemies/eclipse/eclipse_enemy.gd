extends Slime
@export_enum("wizard", "demon", "bat") var kind := "bat"
@export var guardian := false
@export var guardian_fx_enabled := true
const GUARDIAN_FX := preload("res://general/enemies/eclipse/guardian_fx.gd")
@export var patrol_min_x := -1.0
@export var patrol_max_x := -1.0
const KEY := "guardian:morph_eclipse"
const F := {"wizard":preload("res://general/enemies/eclipse/wizard/frames.tres"),"demon":preload("res://general/enemies/eclipse/demon/frames.tres"),"bat":preload("res://general/enemies/eclipse/bat/frames.tres")}
const FONT := preload("res://general/fonts/alagard.ttf")
var art: AnimatedSprite2D
var home := Vector2.ZERO
var mode := "idle"
var timer := 0.0
var clock := 0.0
var attack_count := 0
var last_special := ""
var special_streak := 0
var melee_streak := 0
var fired := false
var aim := Vector2.RIGHT
var shots: Array[Dictionary] = []
var engaged := false
var hurt_lock := 0.0
var flash_left := 0.0
var animation_length := 0.0
var attack_kind := "attack"
var retreat_time := 0.0
var retreat_dir := 1.0
var cast_point := Vector2.ZERO
var rupture_left := 0.0
var rupture_time := 0.22
var rupture_hit := false
var flight_side := 1.0
func _ready() -> void:
	if kind == "demon":
		max_health *= 1.30
		attack_damage += 0.5
	health = max_health
	home = global_position
	var existing_player := get_tree().get_first_node_in_group("Player") as Player
	if guardian and (bool(SaveManager.persistent_data.get(KEY,false)) or bool(SaveManager.save_data.get("morph_roll",false)) or (is_instance_valid(existing_player) and existing_player.has_ability("morph_roll"))):
		SaveManager.persistent_data[KEY] = true
		queue_free()
		return
	animation_player.stop()
	sprite.hide()
	$SlimeVisual.process_mode = Node.PROCESS_MODE_DISABLED
	attack_area.set_deferred("monitoring",false)
	$ContactArea.set_deferred("monitoring",true)
	$ContactArea.contact_damage = attack_damage
	damage_area.damage_taken.connect(_on_damage_taken)
	art = AnimatedSprite2D.new()
	art.sprite_frames = F[kind]
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(art)
	var body := Vector2(20,18)
	match kind:
		"wizard":
			art.scale = Vector2.ONE * 0.94
			art.offset = Vector2(0,-42)
			body = Vector2(31,48)
		"demon":
			art.scale = Vector2.ONE * 0.63
			art.offset = Vector2(0,-8)
			body = Vector2(31,32)
		"bat":
			art.scale = Vector2.ONE * 1.1
			body = Vector2(25,17)
	if kind != "wizard":
		global_position.y -= 42.0 if kind == "bat" else 52.0
		home = global_position
	var at := Vector2(0,-body.y/2.0) if kind == "wizard" else Vector2.ZERO
	_resize($CollisionShape2D,body,at)
	_resize($DamageArea/CollisionShape2D,body + Vector2(5,5),at)
	_resize($ContactArea/CollisionShape2D,body,at)
	_face(-1)
	_play("idle")
	if guardian and guardian_fx_enabled:
		var fx := GUARDIAN_FX.new()
		fx.name = "GuardianFX"
		add_child(fx)
func _resize(n: CollisionShape2D, extent: Vector2, at: Vector2) -> void:
	var r := RectangleShape2D.new()
	r.size = extent
	n.shape = r
	n.position = at
func _face(dir: float) -> void:
	if absf(dir) > 0.01:
		set_facing(dir)
		art.flip_h = facing < 0.0
func _play(a: String) -> void:
	var rate := 1.0
	if guardian: rate = 1.28
	elif kind == "demon": rate = 1.18
	if art.animation != a or not art.is_playing(): art.play(a, rate)
func _clear(a: Vector2,b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a,b,3,[get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()
func _physics_process(delta: float) -> void:
	if is_dead or not is_instance_valid(art) or SaveManager.is_loading or SceneManager.is_transitioning: return
	clock += delta
	timer -= delta
	hurt_lock = maxf(0,hurt_lock-delta)
	flash_left = maxf(0.0,flash_left-delta)
	art.self_modulate = Color(1.0,0.29,0.29,1.0) if flash_left>0.0 else Color.WHITE
	target = get_tree().get_first_node_in_group("Player") as Player
	var valid := is_instance_valid(target) and target.hp > 0.0
	var p := target.global_position + Vector2(0,-22) if valid else home
	var center := global_position + (Vector2(0,-28) if kind == "wizard" else Vector2.ZERO)
	var diff := p-center
	var near := valid and diff.length() < (340.0 if guardian else (230.0 if kind == "demon" else 155.0)) and _clear(center,p)
	if guardian and valid and target.global_position.x < 250.0 and not engaged: near = false
	if near: engaged = true
	if guardian and not valid: engaged = false
	if guardian and engaged and valid:
		near = true
	if rupture_left > 0.0:
		rupture_left = maxf(0.0, rupture_left - delta)
		if valid and not rupture_hit and absf(target.global_position.x - cast_point.x) < 26.0 and absf(target.global_position.y - cast_point.y) < 48.0:
			rupture_hit = true
			target.take_damage(attack_damage + 1.0, cast_point)
	if kind == "wizard": velocity.y = minf(velocity.y+gravity*delta,max_fall_velocity)
	else: velocity.y = 0
	match mode:
		"idle":
			velocity.x = 0.0
			if near:
				_face(signf(diff.x))
				if guardian:
					# Roll once per attack opportunity, not every physics frame.
					var choice := ""
					if timer <= 0.0:
						choice = _guardian_attack_choice(diff, _clear(center,p))
					if timer <= 0.0 and not choice.is_empty():
						_begin_attack(choice, diff, target.global_position)
					else:
						velocity.x = signf(diff.x) * (115.0 if health < max_health * 0.5 else 94.0)
						_play("move")
				elif kind == "demon":
					# Maintain a changing attack angle, rather than camping at the spawn.
					var desired := p + Vector2(flight_side * 76.0, -46.0 + sin(clock * 3.0) * 18.0)
					velocity = (desired - global_position).limit_length(104.0)
					_play("move")
					if timer <= 0.0 and diff.length() < 160.0:
						_begin_attack("attack", diff, p)
				elif timer <= 0.0 and (kind != "bat" or diff.length() < 85.0):
					_begin_attack("attack2" if kind == "wizard" and diff.length() < 64.0 else "attack",diff,p)
				elif kind == "bat":
					velocity = (p + Vector2(0,-12) - global_position).limit_length(84.0)
					_play("move")
				else: _play("idle")
			elif kind != "wizard":
				var desired := home+Vector2(sin(clock*0.8)*28.0,sin(clock*2.0)*7.0)
				velocity = (desired-global_position).limit_length(42.0)
				_play("idle")
		"attack":
			velocity.x = 0.0
			if kind == "demon":
				velocity = Vector2(flight_side * 32.0, sin(clock * 4.0) * 22.0)
			if not fired and timer <= animation_length * 0.36:
				fired = true
				if kind == "bat":
					if valid and diff.length() < 35.0 and _clear(center,p): target.take_damage(attack_damage,global_position)
				elif kind == "wizard" and attack_kind == "attack2":
					if valid and absf(diff.x) < 82.0 and absf(diff.y) < 45.0 and diff.x * facing >= -12.0 and _clear(center,p):
						target.take_damage(attack_damage + 0.5, global_position)
				elif guardian:
					if attack_kind == "rupture":
						# Restore the original ground blades at the fixed warning point.
						rupture_left = rupture_time
						rupture_hit = false
					else:
						shots.append({"pos": cast_point, "vel": Vector2(facing * 176.0, 0.0), "life": 1.28, "kind": "guardian_wave"})
				else:
					shots.append({"pos":center+aim*18,"vel":aim*(174.0 if kind == "demon" else 112.0),"life":2.4})
			if guardian and attack_kind == "attack2" and not fired and timer <= animation_length * 0.64:
				velocity.x = facing * 105.0
			if fired and kind == "bat": velocity = aim*116.0
			if timer <= 0.0:
				mode = "recover"
				timer = (0.43 if health < max_health * 0.5 else 0.58) if guardian else (0.40 if kind == "demon" else 0.95)
				_play("idle")
				if guardian and valid and absf(diff.x) < 50.0 and attack_count % 3 == 0:
					retreat_time = 0.20
					retreat_dir = -facing
				if kind == "demon":
					flight_side = -flight_side
		"recover", "hurt":
			velocity.x = 0.0
			if guardian and mode == "recover" and retreat_time > 0.0:
				retreat_time -= delta
				velocity.x = retreat_dir * 90.0
				_play("move")
			elif kind == "demon" and mode == "recover" and valid:
				var desired := p + Vector2(flight_side * 85.0,-55.0 + sin(clock*4.0)*20.0)
				velocity = (desired-global_position).limit_length(112.0)
				_face(signf(diff.x))
				_play("move")
			if timer <= 0.0:
				mode = "idle"
				_play("idle")
	if kind == "wizard":
		if patrol_min_x>=0.0 and velocity.x<0.0: velocity.x=maxf(velocity.x,(patrol_min_x-global_position.x)/maxf(delta,0.001))
		if patrol_max_x>=0.0 and velocity.x>0.0: velocity.x=minf(velocity.x,(patrol_max_x-global_position.x)/maxf(delta,0.001))
	else:
		var leash := 255.0 if kind == "demon" else 200.0
		if global_position.distance_to(home) > leash:
			var outward := (global_position-home).normalized()
			if velocity.dot(outward) > 0.0:
				velocity -= outward * velocity.dot(outward)
			velocity += (home-global_position).normalized()*55.0
	move_and_slide()
	if _fell_into_void(): die(); return
	for i in range(shots.size()-1,-1,-1):
		var shot := shots[i]
		var old: Vector2 = shot.pos
		var dest: Vector2 = old + shot.vel * delta
		shot.life -= delta
		var shot_kind := String(shot.get("kind", "projectile"))
		# Cast above the floor for ground waves, so the ground itself cannot swallow them.
		var ray_offset := Vector2(0, -8) if shot_kind == "guardian_wave" else Vector2.ZERO
		if shot.life <= 0.0 or not _clear(old + ray_offset, dest + ray_offset):
			shots.remove_at(i)
			continue
		if valid:
			if shot_kind == "guardian_wave":
				var feet := target.global_position
				if absf(feet.x - dest.x) < 20.0 and absf((feet.y - 8.0) - dest.y) < 38.0:
					target.take_damage(attack_damage + 0.5, old)
					shots.remove_at(i)
					continue
			elif Geometry2D.get_closest_point_to_segment(p, old, dest).distance_to(p) < 15.0:
				target.take_damage(attack_damage, old)
				shots.remove_at(i)
				continue
		shot.pos = dest
	queue_redraw()
func _guardian_attack_choice(diff: Vector2, clear_path: bool) -> String:
	var melee := absf(diff.x) <= 78.0 and absf(diff.y) <= 48.0
	var can_cast := clear_path and diff.length() < 260.0 and (absf(diff.x) < 180.0 or melee)
	if not can_cast:
		return "attack2" if melee else ""
	# Melee remains available, but cannot monopolize the fight at close range.
	if melee and melee_streak < 2 and randf() < 0.50:
		return "attack2"
	# Equal chances for the two specials; allow repeats, but avoid long streaks.
	if special_streak >= 2:
		return "rupture" if last_special == "attack" else "attack"
	return "attack" if randf() < 0.5 else "rupture"

func _begin_attack(a: String, diff: Vector2, at: Vector2) -> void:
	mode = "attack"
	attack_count += 1
	fired = false
	aim = diff.normalized()
	attack_kind = a
	cast_point = at
	var anim := a
	if guardian:
		if a == "attack2":
			melee_streak += 1
		else:
			melee_streak = 0
			if last_special == a:
				special_streak += 1
			else:
				last_special = a
				special_streak = 1
			anim = "attack"
			if a == "rupture":
				cast_point = Vector2(clampf(at.x, patrol_min_x, patrol_max_x), global_position.y)
			else:
				cast_point = Vector2(clampf(global_position.x + facing * 34.0, patrol_min_x, patrol_max_x), global_position.y)
	var rate := (1.50 if health < max_health * 0.5 else 1.30) if guardian else (1.22 if kind == "demon" else 1.0)
	# Preserve the previously approved casting and recovery timings for both specials.
	if guardian and a != "attack2":
		var cast_duration := 0.94 if health < max_health * 0.5 else 1.02
		rate = float(art.sprite_frames.get_frame_count(anim)) / (art.sprite_frames.get_animation_speed(anim) * cast_duration)
	art.play(anim, rate)
	art.set_frame_and_progress(0,0)
	animation_length = float(art.sprite_frames.get_frame_count(anim)) / (art.sprite_frames.get_animation_speed(anim) * rate)
	timer = animation_length

func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hurt_lock>0.0 or hit.damage<=0: return
	var old := health
	health=maxf(0,health-hit.damage)
	hit.confirm_enemy_damage(self,old-health)
	hurt_lock=0.12
	flash_left=0.15
	art.self_modulate = Color(1.0,0.29,0.29,1.0)
	if health<=0: die(); return
	if not guardian or mode not in ["attack", "recover"]:
		mode="hurt"; timer=0.23; _play("hurt")
func die() -> void:
	if is_dead: return
	is_dead=true; health=0; shots.clear(); rupture_left=0.0; queue_redraw()
	if guardian:
		SaveManager.persistent_data[KEY]=true
		SaveManager.persist_progress()
	damage_area.set_deferred("monitorable",false)
	$ContactArea.set_deferred("monitoring",false)
	if is_instance_valid(art): art.self_modulate=Color.WHITE
	$CollisionShape2D.set_deferred("disabled",true)
	if is_instance_valid(art):
		art.play("death")
		await art.animation_finished
	queue_free()
func _draw() -> void:
	if is_dead: return
	for s in shots:
		var at := to_local(s.pos)
		var shot_kind := String(s.get("kind", "projectile"))
		if shot_kind == "guardian_wave":
			if guardian and guardian_fx_enabled: continue
			var wave_color := Color(0.92, 0.45, 0.88, 0.92)
			draw_arc(at + Vector2(0, -8), 20.0, PI, TAU, 14, Color(1.0, 0.83, 0.95, 0.95), 2.0)
			draw_line(at + Vector2(-16, 0), at + Vector2(16, 0), wave_color, 3.0)
			draw_line(at + Vector2(-8, -5), at + Vector2(0, -13), wave_color, 2.0)
			draw_line(at + Vector2(0, -13), at + Vector2(8, -5), wave_color, 2.0)
		else:
			draw_circle(at,9,Color(0.9,0.15,0.55,0.22))
			draw_circle(at,5,Color("d45ca0"))
			draw_circle(at,2,Color("ffd7c7"))
	if guardian and not guardian_fx_enabled and mode == "attack" and attack_kind in ["attack", "rupture"] and not fired:
		var at := to_local(cast_point)
		var pulse := 0.42 + 0.25 * sin(clock * 20.0)
		draw_line(at+Vector2(-26,-1),at+Vector2(26,-1),Color(0.9,0.32,0.65,pulse),3.0)
		draw_arc(at+Vector2(0,-3),20.0,PI,TAU,18,Color(0.95,0.50,0.78,pulse),1.5)
	if guardian and not guardian_fx_enabled and rupture_left > 0.0:
		var at := to_local(cast_point)
		var fade := rupture_left / rupture_time
		for i in range(5):
			var x := float(i-2)*10.0
			var h := (44.0-absf(x)*0.55) * (0.6+0.4*fade)
			draw_colored_polygon(PackedVector2Array([at+Vector2(x-8,0),at+Vector2(x,-h),at+Vector2(x+8,0)]),Color(0.84,0.24,0.60,fade))
			draw_line(at+Vector2(x,0),at+Vector2(x,-h),Color(1.0,0.78,0.85,fade),2.0)
	if guardian and engaged:
		draw_rect(Rect2(-47,-103,94,5),Color("24151c"))
		draw_rect(Rect2(-46,-102,92*health/max_health,3),Color("bf455b"))
		draw_string(FONT,Vector2(-70,-109),"Carcereiro dos Condenados",HORIZONTAL_ALIGNMENT_CENTER,140,9,Color("f1c889"))

func _fell_into_void() -> bool:
	var scene := get_tree().current_scene
	if scene != null:
		var bounds := scene.get_node_or_null("LevelBounds")
		if bounds != null:
			return global_position.y > float(bounds.get("height")) + 70.0
	return global_position.y > home.y + 240.0
