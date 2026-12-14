extends "res://general/bosses/boss_base.gd"
## Lich King - phase II. Animation timing/boxes from artistworld's asset.
signal attack_started(pattern: StringName)
signal impact_occurred(strength: float)
signal death_animation_finished

const DATA = preload("res://general/bosses/final_boss/lich_king/lich_data.gd")
const PATTERNS: Array[String] = ["StaffSweep", "Cast", "Summon", "TeleportOut"]
@export_category("Arena")
@export var arena_left := 90.0
@export var arena_right := 550.0
@export var visual_scale := 1.0
@export var move_speed := 85.0
@export var rest_time := 0.66
@export_category("Combat")
@export var sweep_damage := 4.0
@export var bolt_damage := 3.0
@export var pillar_damage := 4.0
@export var bolt_speed := 300.0
@export var pillar_warning := 1.0
@export var sweep_warning := 0.35
@export var enrage_threshold := 0.45
@export var armor_multiplier := 0.75
@export var slam_bonus := 1.25
@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $Shadow
var hurt_shape: CollisionShape2D
var anim := "Idle"
var elapsed := 0.0
var frame_index := 0
var frame_elapsed := 0.0
var finished := false
var facing := -1.0
var ground_y := 304.0
var state := "intro"
var clock := 0.0
var state_time := 0.0
var last_pattern := ""
var cooldowns: Dictionary = {}
var recent: Array[String] = []
var bag: Array[String] = []
var observed_velocity := Vector2.ZERO
var airborne := 0.0
var aggression := 0.0
var stationary := 0.0
var aim := Vector2.ZERO
var summon_positions: Array[float] = []
var teleport_x := 0.0
var projectiles: Array[Dictionary] = []
var pillars: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var sweep_hit := false
var rage_announced := false
var pending := ""
var combo_used := false
var move_goal := 0.0
var hurt_pending := false
var intro_remaining := 0.0
var enraged: bool:
	get: return hp <= max_hp * enrage_threshold

func _ready() -> void:
	reward_ability = ""
	super._ready()
	ground_y = home.y
	hurt_shape = damage_area.get_child(0) as CollisionShape2D
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("9e273d")
	fill.border_color = Color("f6a2a0")
	fill.set_border_width_all(1)
	health_bar.add_theme_stylebox_override("fill", fill)
	reset_pattern()

func reset_pattern() -> void:
	global_position = home
	facing = -1.0
	clock = 0.0
	cooldowns.clear()
	recent.clear()
	bag.assign(PATTERNS)
	last_pattern = ""
	projectiles.clear()
	pillars.clear()
	impacts.clear()
	summon_positions.clear()
	observed_velocity = Vector2.ZERO
	stationary = 0.0
	airborne = 0.0
	aggression = 0.0
	rage_announced = false
	hurt_pending = false
	pending = ""
	combo_used = false
	state = "intro"
	state_time = 0.0
	_play("TeleportIn")
	queue_redraw()

func _play(name_value: String) -> void:
	anim = name_value
	elapsed = 0.0
	frame_elapsed = 0.0
	frame_index = 0
	finished = false
	_sync_frame()

func _sync_frame() -> void:
	var info: Dictionary = DATA.ANIMS[anim]
	var cell := Vector2(info.cell[0], info.cell[1])
	var pivot := Vector2(info.pivot[0], info.pivot[1])
	for s in [sprite, shadow]:
		s.texture = DATA.BODY[anim] if s == sprite else DATA.SHADOW[anim]
		s.region_rect = Rect2(Vector2(cell.x * frame_index, 0), cell)
		s.flip_h = facing < 0.0
		s.scale = Vector2.ONE * visual_scale
		s.offset = Vector2((cell.x * 0.5 - pivot.x) * facing, cell.y * 0.5 - pivot.y)
	_update_hurtbox()

func _frame_duration() -> float:
	return float(DATA.ANIMS[anim].ms[frame_index]) / 1000.0

func _advance_animation(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	frame_elapsed += delta
	while frame_elapsed >= _frame_duration() and not finished:
		frame_elapsed -= _frame_duration()
		var info: Dictionary = DATA.ANIMS[anim]
		if frame_index + 1 >= int(info.frames):
			if info.loop:
				frame_index = 0
			else:
				finished = true
				break
		else:
			frame_index += 1
		_sync_frame()
		_frame_event()

func _frame_event() -> void:
	if state != "attack":
		return
	if anim == "Cast" and frame_index == 6:
		_fire_bolts()
	if anim == "StaffSweep" and frame_index == 5:
		impact_occurred.emit(2.0)
	if anim == "Summon" and frame_index == 6:
		# Affects the already telegraphed, locked positions. The real circle FX plays at the staff event.
		for x in summon_positions:
			pillars.append({"pos": Vector2(x, ground_y), "age": 0.0, "hit": false})

func _intangible() -> bool:
	return is_dead or state == "intro" or anim == "TeleportOut" or anim == "TeleportIn"

func _update_hurtbox() -> void:
	if not is_instance_valid(hurt_shape):
		return
	var boxes = DATA.ANIMS[anim].hurtbox
	var box = null if boxes == null else boxes[frame_index]
	var tangible: bool = not _intangible() and box != null
	damage_area.set_deferred("monitorable", tangible)
	if not tangible:
		return
	var rect := _world_box(box)
	var shape := hurt_shape.shape as RectangleShape2D
	shape.set_deferred("size", rect.size)
	hurt_shape.set_deferred("position", rect.get_center() - global_position)

func _world_box(box: Array) -> Rect2:
	var p := Vector2(float(box[0]) - 96.0, float(box[1]) - 164.0)
	var size_value := Vector2(box[2], box[3]) * visual_scale
	p *= visual_scale
	if facing < 0:
		p.x = -p.x - size_value.x
	return Rect2(global_position + p, size_value)

func _face(x: float) -> void:
	if absf(x - global_position.x) > 8.0:
		var next := signf(x - global_position.x)
		if next != facing:
			facing = next
			_sync_frame()

func _physics_process(delta: float) -> void:
	if is_dead or not update_boss(delta):
		return
	clock += delta
	state_time += delta
	_observe(delta)
	_advance_animation(delta)
	_update_effects(delta)
	match state:
		"intro":
			if finished:
				if anim == "TeleportIn":
					_play("Taunt")
				else:
					_rest(0.9)
		"rest":
			_face(target.global_position.x)
			if state_time >= intro_remaining:
				if enraged and not rage_announced:
					rage_announced = true
					state = "rage"
					_play("Taunt")
				elif hurt_pending:
					hurt_pending = false
					state = "hurt"
					_play("Hurt")
				elif pillars.is_empty() and projectiles.size() <= 2:
					_select_and_position()
		"windup":
			if state_time >= sweep_warning:
				_begin_attack("StaffSweep")
		"move":
			_face(target.global_position.x)
			global_position.x = move_toward(global_position.x, move_goal, move_speed * (1.22 if enraged else 1.0) * delta)
			if absf(global_position.x - move_goal) < 5.0 or state_time >= 1.05:
				# A close-range sweep is chosen only if the player remains within a plausible reach.
				if pending == "StaffSweep" and absf(target.global_position.x - global_position.x) > 142.0:
					_begin_attack("Cast")
				else:
					_prepare_attack(pending)
		"attack":
			if anim == "StaffSweep" and not sweep_hit:
				var boxes: Dictionary = DATA.ANIMS.StaffSweep.hitbox
				if boxes.has(str(frame_index + 1)):
					sweep_hit = _damage_rect(_world_box(boxes[str(frame_index + 1)]), sweep_damage)
			if finished:
				if anim == "TeleportOut":
					global_position.x = teleport_x
					_face(target.global_position.x)
					_play("TeleportIn")
				elif anim == "TeleportIn":
					_rest(0.52)
				elif anim == "Cast" and enraged and not combo_used and projectiles.is_empty() and absf(target.global_position.x - global_position.x) < 105.0 and clock >= float(cooldowns.get("StaffSweep", 0.0)):
					combo_used = true
					_prepare_attack("StaffSweep")
				else:
					_rest(rest_time * (0.82 if enraged else 1.0))
		"rage", "hurt":
			if finished:
				_rest(0.45)
	_apply_contact_damage()
	queue_redraw()

func _rest(seconds: float) -> void:
	state = "rest"
	state_time = 0.0
	intro_remaining = seconds
	_play("Idle")

func _observe(delta: float) -> void:
	var alpha := 1.0 - exp(-delta * 2.2)
	observed_velocity = observed_velocity.lerp(target.velocity, alpha)
	stationary = lerpf(stationary, 1.0 if absf(target.velocity.x) < 25.0 else 0.0, alpha)
	airborne = lerpf(airborne, 0.0 if target.is_on_floor() else 1.0, alpha)
	aggression = maxf(0.0, aggression - delta * 0.12)

func _predict_x(seconds: float) -> float:
	return clampf(target.global_position.x + clampf(observed_velocity.x * seconds, -48.0, 48.0), arena_left, arena_right)

func _safe_x(x: float) -> float:
	return clampf(x, arena_left, arena_right)

func _choose_attack() -> String:
	var dist := absf(target.global_position.x - global_position.x)
	var edge := minf(target.global_position.x - arena_left, arena_right - target.global_position.x) < 45.0
	var weights := {"StaffSweep": 0.8 + 3.4 * clampf(1.0 - dist / 150.0, 0.0, 1.0) + aggression, "Cast": 0.9 + 2.5 * clampf(dist / 250.0, 0.0, 1.0) + airborne, "Summon": 1.0 + stationary * 2.0 + (1.0 if edge else 0.0), "TeleportOut": 0.75 + aggression * 1.6 + (1.4 if edge else 0.0)}
	var choices: Array[String] = []
	for name_value in PATTERNS:
		if name_value != last_pattern and clock >= float(cooldowns.get(name_value, 0.0)):
			choices.append(name_value)
	if choices.is_empty():
		return ""
	var total := 0.0
	for name_value in choices:
		var w: float = weights[name_value] * (1.45 if bag.has(name_value) else 0.65)
		if recent.count(name_value) >= 2:
			w *= 0.45
		weights[name_value] = w
		total += w
	var roll := randf() * total
	for name_value in choices:
		roll -= float(weights[name_value])
		if roll <= 0.0:
			return name_value
	return choices.back()

func _select_and_position() -> void:
	combo_used = false
	pending = _choose_attack()
	if pending.is_empty():
		return
	if pending == "TeleportOut" or pending == "Summon":
		_prepare_attack(pending)
		return
	var preferred := 73.0 if pending == "StaffSweep" else 180.0
	var x := _predict_x(0.12)
	var side := signf(global_position.x - x)
	if side == 0.0:
		side = -facing
	if absf(_safe_x(x + side * preferred) - x) < preferred * 0.65:
		side = -side
	move_goal = _safe_x(x + side * preferred)
	if absf(global_position.x - move_goal) < 12.0:
		_prepare_attack(pending)
	else:
		state = "move"
		state_time = 0.0
		_play("Float")

func _prepare_attack(name_value: String) -> void:
	if name_value == "StaffSweep":
		_face(_predict_x(0.10))
		state = "windup"
		state_time = 0.0
		_play("Idle")
	else:
		_begin_attack(name_value)

func _begin_attack(name_value: String) -> void:
	state = "attack"
	state_time = 0.0
	sweep_hit = false
	# The sweep direction stays fixed after the warning.
	if name_value != "StaffSweep":
		_face(_predict_x(0.12))
	last_pattern = name_value
	recent.append(name_value)
	if recent.size() > 4:
		recent.pop_front()
	bag.erase(name_value)
	if bag.is_empty():
		bag.assign(PATTERNS)
	cooldowns[name_value] = clock + (5.5 if name_value == "Summon" else (4.5 if name_value == "TeleportOut" else 1.8))
	aim = Vector2(_predict_x(0.18), target.global_position.y - 29.0 + clampf(observed_velocity.y * 0.10, -22.0, 22.0))
	summon_positions.clear()
	if name_value == "Summon":
		var x := _predict_x(0.18)
		summon_positions.append(x)
		if enraged:
			# A second column is separated from the first; gaps always remain.
			var side := -1.0 if x > (arena_left + arena_right) * 0.5 else 1.0
			summon_positions.append(_safe_x(x + side * 100.0))
	if name_value == "TeleportOut":
		var x := target.global_position.x
		var preferred := -signf(global_position.x - x)
		if preferred == 0.0:
			preferred = 1.0
		teleport_x = _safe_x(x + preferred * 125.0)
		if absf(teleport_x - x) < 100.0:
			teleport_x = _safe_x(x - preferred * 125.0)
	_play(name_value)
	attack_started.emit(StringName(name_value))

func _player_rect() -> Rect2:
	return Rect2(target.global_position + Vector2(-9, -56), Vector2(19, 56))

func _damage_rect(rect: Rect2, damage: float) -> bool:
	if is_instance_valid(target) and target.hp > 0.0 and rect.intersects(_player_rect()):
		return target.take_damage(damage, rect.get_center())
	return false

func _apply_contact_damage() -> bool:
	if not active or _intangible() or not is_instance_valid(target):
		return false
	# Only torso, not staff, cape or transparent pixels.
	return _damage_rect(Rect2(global_position + Vector2(-24, -109) * visual_scale, Vector2(48, 101) * visual_scale), contact_attack_damage)

func _fire_bolts() -> void:
	var origin := global_position + Vector2(92.0 * facing, -89.0) * visual_scale
	var direction := (aim - origin).normalized()
	if direction.x * facing < 0.0 or direction.is_zero_approx():
		direction = Vector2(facing, 0.15).normalized()
	var angles := [-0.17, 0.0, 0.17] if enraged else [0.0]
	for angle in angles:
		projectiles.append({"pos": origin, "vel": direction.rotated(angle) * bolt_speed, "age": 0.0})

func _update_effects(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p.age += delta
		p.pos += p.vel * delta
		if _damage_rect(Rect2(p.pos - Vector2(11, 9), Vector2(22, 18)), bolt_damage) or p.pos.y >= ground_y:
			impacts.append({"pos": p.pos, "age": 0.0})
			projectiles.remove_at(i)
		elif p.age > 2.5 or p.pos.x < 10.0 or p.pos.x > 630.0 or p.pos.y < 4.0:
			projectiles.remove_at(i)
	for i in range(pillars.size() - 1, -1, -1):
		var p: Dictionary = pillars[i]
		p.age += delta
		if p.age >= pillar_warning and p.age - delta < pillar_warning:
			impact_occurred.emit(3.0)
		if p.age >= pillar_warning and p.age < pillar_warning + 0.55 and not p.hit:
			p.hit = _damage_rect(Rect2(p.pos - Vector2(23, 134), Vector2(46, 134)), pillar_damage)
		if p.age >= pillar_warning + 0.75:
			pillars.remove_at(i)
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].age += delta
		if impacts[i].age >= 0.46:
			impacts.remove_at(i)

func _fx(name_value: String, point: Vector2, age: float, angle: float = 0.0) -> void:
	var info: Dictionary = DATA.FX[name_value]
	var total := 0.0
	for ms in info.ms:
		total += float(ms) / 1000.0
	var t := fposmod(age, total) if info.loop else minf(age, total - 0.001)
	var index := 0
	for ms in info.ms:
		if t < float(ms) / 1000.0:
			break
		t -= float(ms) / 1000.0
		index += 1
	index = mini(index, int(info.frames) - 1)
	var cell := Vector2(info.cell[0], info.cell[1])
	var pivot := Vector2(info.pivot[0], info.pivot[1])
	draw_set_transform(to_local(point), angle)
	draw_texture_rect_region(DATA.EFFECT[name_value], Rect2(-pivot, cell), Rect2(Vector2(index * cell.x, 0), cell))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if is_dead:
		return
	var crimson := Color(1.0, 0.25, 0.35, 0.8)
	if state == "attack" and anim == "Cast" and frame_index < 6:
		var origin := Vector2(92 * facing, -89) * visual_scale
		var ray := to_local(aim) - origin
		if ray.x * facing < 0.0:
			ray = Vector2(facing * 160.0, 24.0)
		draw_dashed_line(origin, origin + ray, Color(1, 0.42, 0.43, 0.48), 1.2, 7.0)
	if state == "windup" or (state == "attack" and anim == "StaffSweep" and frame_index < 4):
		var rect := _world_box(DATA.ANIMS.StaffSweep.hitbox["6"])
		draw_rect(Rect2(to_local(rect.position), rect.size), Color(1, 0.18, 0.30, 0.10))
		draw_line(to_local(Vector2(rect.position.x, ground_y - 2)), to_local(Vector2(rect.end.x, ground_y - 2)), crimson, 2.0)
	if state == "attack" and anim == "TeleportOut":
		draw_line(to_local(Vector2(teleport_x - 18, ground_y - 3)), to_local(Vector2(teleport_x + 18, ground_y - 3)), crimson, 2.0)
	if state == "attack" and anim == "Summon" and frame_index < 6:
		for x in summon_positions:
			var at := to_local(Vector2(x, ground_y))
			draw_rect(Rect2(at - Vector2(23, 134), Vector2(46, 134)), Color(1, 0.12, 0.22, 0.08))
			draw_line(at - Vector2(23, 2), at + Vector2(23, -2), crimson, 2.0)
	for p in projectiles:
		_fx("SoulBolt", p.pos, p.age, p.vel.angle())
	for p in impacts:
		_fx("SoulBolt_Impact", p.pos, p.age)
	for p in pillars:
		var at := to_local(p.pos)
		# Hold a readable rune while the warning is active and the column erupts.
		_fx("SummonCircle", p.pos, minf(p.age, 0.52))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
		draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 36, Color(1.0, 0.32, 0.37, 0.85), 1.5, false)
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, Color(0.95, 0.15, 0.24, 0.65), 1.0, false)
		draw_set_transform(Vector2.ZERO)
		if p.age < pillar_warning:
			draw_rect(Rect2(at - Vector2(23, 134), Vector2(46, 134)), Color(1, 0.16, 0.25, 0.12 + 0.10 * sin(p.age * 14.0)))
			draw_line(at - Vector2(23, 4), at + Vector2(-23 + 46 * p.age / pillar_warning, -4), crimson, 3.0)
		else:
			var fade := clampf((pillar_warning + 0.75 - p.age) / 0.20, 0.0, 1.0)
			# Broken, layered spectral fire: silhouette matches the damaging rectangle.
			var left_edge := PackedVector2Array()
			var right_edge := PackedVector2Array()
			for j in range(34):
				var f := float(j) / 33.0
				var spread := (17.0 + 5.0 * sin(float(j) * 2.8 + p.age * 27.0)) * (1.0 - 0.35 * f)
				var center := sin(f * 18.0 + p.age * 17.0) * 4.0
				left_edge.append(at + Vector2(center - spread, -134.0 * f))
				right_edge.append(at + Vector2(center + spread, -134.0 * f))
			var silhouette := left_edge.duplicate()
			right_edge.reverse()
			silhouette.append_array(right_edge)
			draw_colored_polygon(silhouette, Color(0.85, 0.04, 0.20, 0.42 * fade))
			for strand in range(5):
				var core := PackedVector2Array()
				for j in range(28):
					var f := float(j) / 27.0
					var x := (float(strand) - 2.0) * 5.5 * (1.0 - f * 0.5) + sin(f * 23.0 + p.age * 30.0 + strand * 2.0) * 5.0
					core.append(at + Vector2(x, -134.0 * f))
				draw_polyline(core, Color(1.0, 0.23 + strand * 0.06, 0.32, 0.75 * fade), 3.0, false)
				if strand % 2 == 0:
					draw_polyline(core, Color(1.0, 0.75, 0.64, 0.85 * fade), 1.0, false)
			for j in range(32):
				var y := fposmod(float(j * 43) - p.age * 155.0, 134.0)
				var x := sin(float(j) * 14.71 + p.age * 9.0) * 21.0
				draw_rect(Rect2(at + Vector2(roundf(x), -roundf(y)), Vector2(2, 3)), Color(1.0, 0.48, 0.42, fade * 0.85))

func _on_damage_taken(hit: AttackArea) -> void:
	if _intangible() or hit == null or not is_instance_valid(target) or target.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var id := hit.get_instance_id()
	if hit_sources.get(id, -1) == hit.activation_id:
		return
	hit_sources[id] = hit.activation_id
	active = true
	hud.show()
	aggression = minf(1.0, aggression + 0.24)
	var vulnerable := state == "rest" or state == "hurt" or state == "move"
	var multiplier := 1.0 if vulnerable else armor_multiplier
	if vulnerable and hit == target.slam_attack_area:
		multiplier = slam_bonus
	hp = maxf(0.0, hp - maxf(hit.damage, 0.0) * multiplier)
	health_bar.value = hp
	flash_time = 0.10
	if hp <= 0.0:
		_die()
	elif vulnerable and hit == target.slam_attack_area:
		hurt_pending = true

func _die() -> void:
	if is_dead:
		return
	state = "dead"
	projectiles.clear()
	pillars.clear()
	impacts.clear()
	summon_positions.clear()
	queue_redraw()
	super._die()

func _finish_death() -> void:
	_play("Death")
	# BossBase disables physics; play each original frame using its own duration.
	while not finished and is_inside_tree():
		await get_tree().process_frame
		_advance_animation(get_process_delta_time())
	death_animation_finished.emit()
	# Keep the final remains in the arena; no damage, no reward ability.
