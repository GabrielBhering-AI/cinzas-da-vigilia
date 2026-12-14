extends "res://general/bosses/boss_base.gd"
## Fase 1: atlas aprimorado de 256 x 256, IA adaptativa e avisos sincronizados.
signal death_animation_finished
signal attack_started(attack: StringName)
signal impact_occurred(strength: float)

enum State { REST, TAKEOFF, FLY, DIVE_START, DIVE, DIVE_END, IMPACT, PROJECTILE, EXPLOSION, TELEPORT_OUT, TELEPORT_IN, LAND, DEAD, PHASE_CHANGE }
@export_category("Arena / movimento")
@export var arena_left := 90.0
@export var arena_right := 550.0
@export var flight_height := 120.0
@export var fly_speed := 170.0
@export var visual_scale := 1.35
@export var rest_time := 0.72
@export_category("Combate")
@export var dive_damage := 3.0
@export var impact_damage := 3.0
@export var projectile_damage := 2.0
@export var explosion_damage := 4.0
@export var projectile_speed := 255.0
@export var enrage_threshold := 0.5
@export var enrage_speed := 1.35

@export_range(0.0, 1.0) var armor_damage_multiplier := 0.50
@export var slam_recovery_multiplier := 1.35
@export var first_phase_wave_height := 110.0
@export var arena_ceiling_y := 0.0
@export var first_phase_wave_speed := 245.0
@export var wave_speed := 380.0
@export var explosion_radius := 105.0

@export_category("Impacto / aviso")
@export_range(0.8, 2.0, 0.05) var impact_warning_time := 1.15
@export_range(0.8, 2.0, 0.05) var enraged_impact_warning_time := 1.00
@export_range(0.20, 0.70, 0.05) var wave_release_delay := 0.38
@export_range(0.20, 0.70, 0.05) var enraged_wave_release_delay := 0.34

@export_category("IA adaptativa")
@export_range(0.0, 1.0, 0.05) var adaptation_strength := 0.80
@export var prediction_limit := 38.0
@export var impact_cooldown := 7.0
@export var teleport_cooldown := 5.0

const DISC = preload("res://general/bosses/final_boss/crawller/assets/Projectil/Projectile.png")
const FLOATS = preload("res://general/bosses/final_boss/crawller/assets/Floats.png")
const IMPACT_FX = preload("res://general/bosses/final_boss/crawller/assets/GroundImpactEffect.png")
const CRAWLLER_AUDIO = preload("res://general/bosses/final_boss/crawller/crawller_audio.gd")
const CRAWLLER_MUSIC = preload("res://general/bosses/final_boss/crawller/crawller_music.gd")
@export_category("Audio / Crawller")
@export var crawller_audio_enabled := true
@export var use_alternate_slam_charge := true
var combat_audio: CRAWLLER_AUDIO
var audio_intro_played := false
@export var crawller_music_enabled := true
@export_range(-12.0, 18.0, 0.5) var crawller_music_mix_db := 12.0
var battle_music: CRAWLLER_MUSIC
const ATTACKS: Array[StringName] = [&"dive", &"projectile", &"impact", &"teleport", &"explosion"]
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var state: State = State.REST
var elapsed := 0.0
var duration := 1.0
var ground_y := 304.0
var start_pos := Vector2.ZERO
var goal := Vector2.ZERO
var facing := -1.0
# Memoria curta da luta, sem ler teclas ou prever o futuro.
var attack_order: Array[StringName] = [] # bolsa de ataques ainda nao usados no ciclo
var ai_clock := 0.0
var last_used: Dictionary = {}
var recent_attacks: Array[StringName] = []
var observed_velocity := Vector2.ZERO
var moving_ratio := 0.0
var airborne_ratio := 0.0
var close_ratio := 0.0
var edge_ratio := 0.0
var aggression := 0.0
var flight_goal_x := 0.0
var reposition_clock := 0.0
var flight_side := 1.0
var aim_point := Vector2.ZERO
var aim_locked := false
var second_aim_locked := false
var impact_contact_time := 0.0
var impact_wave_time := 0.0
var impact_height_locked := 110.0
var impact_wave_speed_locked := 245.0
var impact_rate := 1.0
var wave_released := false
var last_attack: StringName = &""
var pending_attack: StringName = &"dive"
var combo_dive_used := false
var hit_done := false
var fired := 0
var projectiles: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var impact_age := -1.0
var impact_origin := Vector2.ZERO
var death_sent := false
var hurt_shape: CollisionShape2D
var sword_hurt_shape: CollisionShape2D
const PHASE_FX = preload("res://general/bosses/final_boss/phase_fx/phase_fx.gd")
var phase_fx: PHASE_FX
var phase_changed_visual := false
var phase_time := 0.0
var phase_origin := Vector2.ZERO
var phase_landed := false
var phase_opening_impact := false
# Body/feet anchors in the 256px cells, ignoring separate magic and weapon trails.
const POSE_FEET := {
	"idle": [256,256,256,256,256,256,256,256],
	"takeoff": [256,256,256,256,256,212],
	"fly": [212,212,212,212,212,212,212,212],
	"dive_start": [212,212,206,196,206],
	"dive": [208,198,198,204,216,200,210,194,188,204,200,192,208,208,208,208,208,208],
	"dive_end": [206,198,196,178,212,212,196,212],
	"impact": [212,212,212,212,212,212,214,216,232,256,256,256,256,256,256,256,256,256,256,256,256,256,256],
	"projectile": [212,212,212,212,214,216,212,212,212,212,212,212,212,212,212,212,212,212,212,212,212],
	"explosion": [212,212,212,212,212,212,212,212,212,212,212,212,212,212,212,212,212,212,212],
	"teleport_out": [212,212,212,212,212,212,212,212,212,212,212,212,212,212,212],
	"teleport_in": [212,212,212,212,212,212,212,212,212,212,212,212]
}

func _align_pose() -> void:
	if is_dead: return
	var anchors: Array = POSE_FEET.get(String(sprite.animation), [])
	if sprite.frame >= anchors.size(): return
	sprite.offset.y = -128.0 + 256.0-float(anchors[sprite.frame])

func _lock_player(value: bool) -> void:
	if is_instance_valid(target): target.set_boss_transition_lock(self,value,global_position.x)

func _exit_tree() -> void:
	_lock_player(false)

var enraged: bool:
	get: return hp <= max_hp * enrage_threshold

func _ready() -> void:
	reward_ability = ""
	super._ready()
	ground_y = home.y
	hurt_shape = damage_area.get_child(0) as CollisionShape2D
	damage_area.add_to_group("FinalBossSwordTarget")
	sword_hurt_shape = CollisionShape2D.new()
	var sword_body := RectangleShape2D.new()
	sword_body.size = Vector2(76, 101)
	sword_hurt_shape.shape = sword_body
	damage_area.add_child(sword_hurt_shape)
	sprite.scale = Vector2.ONE * visual_scale * 0.5
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("963caa")
	fill.border_color = Color("e2a0f5")
	fill.set_border_width_all(1)
	health_bar.add_theme_stylebox_override("fill", fill)
	phase_fx = PHASE_FX.new()
	add_child(phase_fx)
	phase_fx.bind_skin(sprite)
	phase_fx.floor_y = ground_y
	sprite.frame_changed.connect(_align_pose)
	combat_audio = CRAWLLER_AUDIO.new()
	combat_audio.name = "CrawllerAudio"
	add_child(combat_audio)
	battle_music = CRAWLLER_MUSIC.new()
	battle_music.name = "CrawllerMusic"
	battle_music.mix_offset_db = crawller_music_mix_db
	add_child(battle_music)
	reset_pattern()

func _enter(next: State, anim: StringName, seconds: float = -1.0) -> void:
	state = next
	elapsed = 0.0
	start_pos = global_position
	hit_done = false
	fired = 0
	var rate := enrage_speed if enraged else 1.0
	var length := float(sprite.sprite_frames.get_frame_count(anim)) / sprite.sprite_frames.get_animation_speed(anim)
	duration = maxf(0.05, (length if seconds < 0.0 else seconds) / rate)
	sprite.stop()
	sprite.speed_scale = rate if sprite.sprite_frames.get_animation_loop(anim) else length / duration
	sprite.play(anim)
	_align_pose()
	_update_hurtbox()
	_audio_state(next)

func _face(x: float) -> void:
	if absf(x - global_position.x) > 8.0:
		facing = signf(x - global_position.x)
		sprite.flip_h = facing < 0.0

func _clamp_x(x: float) -> float:
	return clampf(x, arena_left, arena_right)

func _flight_height() -> float:
	# Sem salto duplo, o boss continua ao alcance do salto normal.
	return flight_height if is_instance_valid(target) and target.can_use_ability("double_jump") else minf(flight_height, 75.0)

func _guarded() -> bool:
	return state != State.REST and state != State.LAND and state != State.DIVE_END and not (state == State.IMPACT and elapsed >= impact_wave_time + 0.12)

func _rest() -> void:
	global_position.y = ground_y
	_enter(State.REST, &"idle", rest_time)

func reset_pattern() -> void:
	_audio_reset()
	_lock_player(false)
	phase_changed_visual = false
	phase_opening_impact = false
	phase_time = 0.0
	phase_landed = false
	if is_instance_valid(phase_fx):
		phase_fx.clear()
		phase_fx.skin(0,0.0,0.0)
	sprite.offset.y = -128.0
	projectiles.clear()
	waves.clear()
	impact_age = -1.0
	attack_order.assign(ATTACKS)
	ai_clock = 0.0
	last_used.clear()
	recent_attacks.clear()
	observed_velocity = Vector2.ZERO
	moving_ratio = 0.0
	airborne_ratio = 0.0
	close_ratio = 0.0
	edge_ratio = 0.0
	aggression = 0.0
	wave_released = false
	aim_locked = false
	second_aim_locked = false
	impact_height_locked = first_phase_wave_height
	impact_wave_speed_locked = first_phase_wave_speed
	last_attack = &""
	pending_attack = &"dive"
	combo_dive_used = false
	global_position = home
	facing = -1.0
	sprite.flip_h = true
	_rest()
	queue_redraw()

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if SaveManager.is_loading or SceneManager.is_transitioning:
		if is_instance_valid(combat_audio): combat_audio.stop_all()
		if is_instance_valid(battle_music): battle_music.reset_music(false)
		return
	if not update_boss(delta):
		if is_instance_valid(combat_audio): combat_audio.stop_all()
		if is_instance_valid(battle_music): battle_music.reset_music()
		return
	if is_instance_valid(battle_music):
		if not crawller_music_enabled:
			battle_music.reset_music()
		elif state != State.PHASE_CHANGE and not phase_changed_visual:
			battle_music.play_stage(1)
	if not audio_intro_played:
		audio_intro_played = true
		_audio_cue(&"intro_roar")
	# Do not interrupt an active attack in mid-flight. At the next grounded rest,
	# play the complete transformation once before selecting a new attack.
	if state == State.REST and enraged and not phase_changed_visual:
		_start_phase_change()
	if state == State.PHASE_CHANGE:
		_tick_phase_change(delta)
		return
	if phase_changed_visual:
		phase_fx.skin(1,1.0,ai_clock)
	elapsed += delta
	_observe_player(delta)
	var t := clampf(elapsed / duration, 0.0, 1.0)
	_update_effects(delta)
	match state:
		State.REST:
			_face(target.global_position.x)
			if t >= 1.0:
				var choice := _choose_attack()
				if choice == &"":
					return
				combo_dive_used = false
				pending_attack = choice
				_prepare_flight(pending_attack)
				_enter(State.TAKEOFF, &"takeoff")
		State.TAKEOFF:
			global_position = start_pos.lerp(goal, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				reposition_clock = 0.0
				_enter(State.FLY, &"fly", 0.50)
		State.FLY:
			_face(target.global_position.x)
			# Reavalia o destino em intervalos, evitando tremor e rastreio perfeito.
			reposition_clock -= delta
			if reposition_clock <= 0.0:
				reposition_clock = 0.20
				var predicted := _predicted_x(0.12)
				var spacing := _attack_spacing(pending_attack)
				flight_side = _safe_side(predicted, flight_side, spacing)
				flight_goal_x = _clamp_x(predicted + flight_side * spacing)
			global_position.x = move_toward(global_position.x, flight_goal_x, fly_speed * delta)
			global_position.y = move_toward(global_position.y, ground_y - _flight_height() + sin(elapsed * 8.0) * 4.0, fly_speed * delta)
			if t >= 1.0 and waves.is_empty():
				# Pode voar enquanto a onda viaja, mas nao inicia outra agressao.
				_begin_attack(pending_attack)
		State.DIVE_START:
			if t >= 1.0:
				_enter(State.DIVE, &"dive", 0.64)
		State.DIVE:
			global_position = start_pos.lerp(goal, smoothstep(0.0, 1.0, t))
			if not hit_done and t > 0.12:
				hit_done = _damage_in_rect(global_position + Vector2(facing * 7.0, -62), Vector2(94, 94), dive_damage)
			if t >= 1.0:
				_enter(State.DIVE_END, &"dive_end")
		State.DIVE_END:
			global_position.y = lerpf(start_pos.y, ground_y, smoothstep(0.0, 1.0, t))
			if t >= 1.0:
				if enraged and not combo_dive_used:
					combo_dive_used = true
					pending_attack = &"dive"
					var side := -1.0 if global_position.x >= target.global_position.x else 1.0
					flight_side = _safe_side(target.global_position.x, side, 108.0)
					flight_goal_x = _clamp_x(target.global_position.x + flight_side * 108.0)
					goal = Vector2(flight_goal_x, ground_y - _flight_height())
					_enter(State.TAKEOFF, &"takeoff")
				else:
					_land_after_attack()
		State.LAND:
			global_position.y = lerpf(start_pos.y, ground_y, smoothstep(0.0, 1.0, t))
			# Reverse the takeoff poses, arriving at the exact idle pose.
			var land_frames := sprite.sprite_frames.get_frame_count(&"takeoff")
			var land_frame := (1.0 - t) * float(land_frames - 1)
			sprite.set_frame_and_progress(clampi(ceili(land_frame), 0, land_frames - 1), 0.0)
			if t >= 1.0:
				_audio_cue(&"land")
				_rest()
		State.IMPACT:
			_update_impact_attack()
		State.PROJECTILE:
			# Mira travada antes do disparo, nunca corrige o projetil em voo.
			if t >= 6.0 / 21.0 and not aim_locked:
				aim_point = _predicted_aim(0.16)
				aim_locked = true
			if t >= 10.0 / 21.0 and fired == 0:
				fired = 1
				_fire_volley(0, aim_point)
			if enraged and t >= 13.0 / 21.0 and not second_aim_locked:
				aim_point = _predicted_aim(0.12)
				second_aim_locked = true
				_audio_cue(&"bolt_second_tell", duration * 3.0 / 21.0)
			if enraged and t >= 16.0 / 21.0 and fired == 1:
				fired = 2
				_fire_volley(3, aim_point)
			if t >= 1.0:
				_land_after_attack()
		State.EXPLOSION:
			global_position.y = lerpf(start_pos.y, ground_y, smoothstep(0.0, 1.0, clampf(t / 0.40, 0.0, 1.0)))
			global_position.x = lerpf(start_pos.x, goal.x, smoothstep(0.0, 1.0, clampf(t / 0.34, 0.0, 1.0)))
			if t >= 11.0 / 19.0 and t <= 14.0 / 19.0 and not hit_done:
				hit_done = _damage_in_circle(global_position + Vector2(0, -70), explosion_radius, explosion_damage)
			if t >= 11.0 / 19.0 and fired == 0:
				fired = 1
				_audio_cue(&"explosion_burst")
				impact_occurred.emit(2.0)
			if t >= 1.0:
				_land_after_attack()
		State.TELEPORT_OUT:
			if t >= 1.0:
				global_position = goal
				_face(target.global_position.x)
				_enter(State.TELEPORT_IN, &"teleport_in")
		State.TELEPORT_IN:
			if t >= 1.0:
				# O teleporte reposiciona e prepara uma rajada, sem dano invisivel.
				_start_projectile()
	_update_hurtbox()
	if _apply_contact_damage():
		_audio_cue(&"contact", 0.0, target.global_position)
	_audio_update_loops()
	queue_redraw()

func _start_phase_change() -> void:
	_lock_player(true)
	state = State.PHASE_CHANGE
	if crawller_music_enabled and is_instance_valid(battle_music): battle_music.begin_rupture()
	if is_instance_valid(combat_audio): combat_audio.stop_all()
	_audio_cue(&"enrage")
	phase_changed_visual = true
	phase_time = 0.0
	phase_landed = false
	phase_origin = global_position
	projectiles.clear()
	waves.clear()
	impact_age = -1.0
	phase_fx.origin = phase_origin
	phase_fx.load_group(1)
	damage_area.set_deferred("monitorable",false)
	queue_redraw()

func _phase_pose(name_value: StringName, progress: float) -> void:
	if sprite.animation != name_value: sprite.play(name_value)
	sprite.pause()
	var count := sprite.sprite_frames.get_frame_count(name_value)
	sprite.set_frame_and_progress(clampi(int(clampf(progress,0.0,1.0)*count),0,count-1),0.0)

func _tick_phase_change(delta: float) -> void:
	var previous_time := phase_time
	phase_time += delta
	var t := phase_time
	_audio_phase_events(previous_time, t)
	var height: float = 66.0*smoothstep(.6,1.55,t)*(1.0-smoothstep(3.3,4.4,t))
	global_position = phase_origin + Vector2(0,-height)
	if t < .6:
		if not sprite.is_playing(): sprite.play(&"idle")
	elif t < 1.55: _phase_pose(&"takeoff",(t-.6)/.95)
	elif t < 3.3: _phase_pose(&"fly",fposmod((t-1.55)*1.5,1.0))
	elif t < 4.05: _phase_pose(&"fly",fposmod((t-3.3)*1.333,1.0))
	elif t < 4.4: _phase_pose(&"takeoff",1.0-(t-4.05)/.35)
	else:
		if not phase_landed:
			phase_landed = true
			_audio_cue(&"rupture_land", 1.55)
			impact_occurred.emit(5.5)
			sprite.speed_scale = 1.0
			sprite.play(&"idle")
	_align_pose()
	phase_fx.skin(1,smoothstep(1.4,3.05,t),t)
	phase_fx.tick(t,global_position)
	if t >= 5.95:
		phase_fx.clear()
		sprite.offset.y = -128.0
		phase_opening_impact = true
		_rest()
		_audio_update_loops()
		_lock_player(false)
	queue_redraw()

func _observe_player(delta: float) -> void:
	ai_clock += delta
	var blend := 1.0 - exp(-delta * 2.0)
	observed_velocity = observed_velocity.lerp(target.velocity, blend)
	moving_ratio = lerpf(moving_ratio, clampf(absf(target.velocity.x) / 150.0, 0.0, 1.0), blend)
	airborne_ratio = lerpf(airborne_ratio, 0.0 if target.is_on_floor() else 1.0, blend)
	close_ratio = lerpf(close_ratio, 1.0 if global_position.distance_to(target.global_position) < 100.0 else 0.0, blend)
	var edge_distance := minf(target.global_position.x - arena_left, arena_right - target.global_position.x)
	edge_ratio = lerpf(edge_ratio, 1.0 if edge_distance < 55.0 else 0.0, blend)
	aggression = move_toward(aggression, 0.0, delta * 0.23)

func _attack_score(attack: StringName) -> float:
	var distance := absf(target.global_position.x - global_position.x)
	var near := 1.0 - clampf(distance / 180.0, 0.0, 1.0)
	var far := clampf(distance / 250.0, 0.0, 1.0)
	var score := 1.0
	match attack:
		&"dive": score += adaptation_strength * (moving_ratio * 1.1 + airborne_ratio * 0.9 + far * 0.7)
		&"projectile": score += adaptation_strength * (far * 1.8 + airborne_ratio * 0.7)
		&"impact": score += adaptation_strength * ((1.0 - moving_ratio) * 1.4 + (1.0 - airborne_ratio) * 0.7 - edge_ratio * 0.8)
		&"teleport": score += adaptation_strength * (edge_ratio * 2.0 + aggression * 1.0 + far * 0.4)
		&"explosion": score += adaptation_strength * (near * 1.6 + close_ratio * 1.0 + aggression * 1.3)
	# A memoria reduz repeticoes e evita duas rajadas seguidas (teleporte inclui uma).
	if attack in recent_attacks:
		score *= 0.45
	if (attack == &"projectile" and last_attack == &"teleport") or (attack == &"teleport" and last_attack == &"projectile"):
		score *= 0.25
	if enraged and (attack == &"dive" or attack == &"teleport"):
		score *= 1.15
	return maxf(0.05, score)

func _choose_attack() -> StringName:
	if phase_opening_impact:
		# One-time phase opener. The transformation cleared all previous hazards.
		if not waves.is_empty() or not projectiles.is_empty(): return &""
		phase_opening_impact = false
		return _record_attack(&"impact")
	if attack_order.is_empty():
		attack_order.assign(ATTACKS)
	var eligible: Array[StringName] = []
	for attack in attack_order:
		if attack == last_attack:
			continue
		var since: float = ai_clock - float(last_used.get(attack, -100.0))
		if attack == &"impact" and (since < impact_cooldown or not waves.is_empty() or not projectiles.is_empty()):
			continue
		if attack == &"teleport" and since < teleport_cooldown:
			continue
		eligible.append(attack)
	# Se a bolsa termina com um golpe bloqueado, intercala um ataque sem
	# perigos persistentes. Assim a onda/teleporte voltam a ficar disponiveis.
	if eligible.is_empty():
		for attack in [&"dive", &"explosion"]:
			if attack != last_attack:
				eligible.append(attack)
	if eligible.is_empty():
		return &""
	var total := 0.0
	for attack in eligible:
		total += _attack_score(attack)
	var roll := randf() * total
	var selected: StringName = eligible.back()
	for attack in eligible:
		roll -= _attack_score(attack)
		if roll <= 0.0:
			selected = attack
			break
	return _record_attack(selected)

func _record_attack(selected: StringName) -> StringName:
	attack_order.erase(selected)
	last_attack = selected
	last_used[selected] = ai_clock
	recent_attacks.append(selected)
	if recent_attacks.size() > 2:
		recent_attacks.pop_front()
	return selected

func _predicted_x(seconds: float) -> float:
	return _clamp_x(target.global_position.x + clampf(observed_velocity.x * seconds, -prediction_limit, prediction_limit))

func _predicted_aim(seconds: float) -> Vector2:
	return Vector2(_predicted_x(seconds), clampf(target.global_position.y - 28.0 + clampf(observed_velocity.y * seconds, -24.0, 24.0), 0.0, ground_y - 8.0))

func _attack_spacing(attack: StringName) -> float:
	match attack:
		&"projectile", &"teleport": return 125.0
		&"explosion": return 72.0
		&"impact": return 90.0
		_: return 108.0

func _safe_side(x: float, preferred: float, spacing: float) -> float:
	if x + preferred * spacing < arena_left or x + preferred * spacing > arena_right:
		return -preferred
	return preferred

func _prepare_flight(attack: StringName) -> void:
	var x := _predicted_x(0.12)
	var spacing := _attack_spacing(attack)
	var side := -1.0 if global_position.x < x else 1.0
	# Flanqueia ocasionalmente, mais quando o jogador insiste em ficar perto.
	if randf() < 0.22 + aggression * 0.25:
		side = -side
	flight_side = _safe_side(x, side, spacing)
	flight_goal_x = _clamp_x(x + flight_side * spacing)
	goal = Vector2(flight_goal_x, ground_y - _flight_height())

func _start_projectile() -> void:
	aim_locked = false
	second_aim_locked = false
	aim_point = _predicted_aim(0.0)
	_enter(State.PROJECTILE, &"projectile")

func _begin_attack(attack: StringName) -> void:
	if crawller_music_enabled and phase_changed_visual and is_instance_valid(battle_music):
		battle_music.play_stage(2)
	attack_started.emit(attack)
	_face(target.global_position.x)
	match attack:
		&"dive":
			goal = Vector2(_predicted_x(0.20), ground_y)
			_enter(State.DIVE_START, &"dive_start", 0.58)
		&"impact":
			# O alvo e a altura da onda ficam fixos desde o aviso.
			goal = Vector2(_predicted_x(0.12), ground_y)
			_enter(State.IMPACT, &"impact")
			impact_rate = enrage_speed if enraged else 1.0
			impact_contact_time = enraged_impact_warning_time if enraged else impact_warning_time
			var charge_cue: StringName = &"slam_charge"
			if enraged: charge_cue = &"slam_charge_phase2_alt01" if use_alternate_slam_charge else &"slam_charge_phase2"
			_audio_cue(charge_cue, impact_contact_time)
			impact_wave_time = impact_contact_time + (enraged_wave_release_delay if enraged else wave_release_delay)
			impact_height_locked = _wave_height()
			impact_wave_speed_locked = wave_speed if enraged else first_phase_wave_speed
			wave_released = false
			duration = maxf(impact_wave_time + 0.45, impact_contact_time + 13.0 / (14.0 * impact_rate))
			# Controla os frames pela fisica: aviso longo, impacto no frame 10,
			# resto da animacao em velocidade original (ou enfurecida).
			sprite.pause()
			sprite.set_frame_and_progress(0, 0.0)
		&"projectile":
			_start_projectile()
		&"explosion":
			goal = Vector2(_clamp_x(target.global_position.x), ground_y)
			_enter(State.EXPLOSION, &"explosion")
		&"teleport":
			var side := 1.0 if global_position.x < target.global_position.x else -1.0
			side = _safe_side(target.global_position.x, side, 115.0)
			goal = Vector2(_clamp_x(target.global_position.x + side * 115.0), ground_y - 25.0)
			_enter(State.TELEPORT_OUT, &"teleport_out")

func _update_impact_attack() -> void:
	var frame_time: float
	if elapsed < impact_contact_time:
		frame_time = elapsed / impact_contact_time * 10.0
	else:
		frame_time = 10.0 + (elapsed - impact_contact_time) * 14.0 * impact_rate
	var frame_index := mini(22, int(frame_time))
	sprite.set_frame_and_progress(frame_index, fmod(frame_time, 1.0))
	global_position = start_pos.lerp(goal, smoothstep(0.0, 1.0, clampf((frame_time - 6.5) / 3.5, 0.0, 1.0)))
	if elapsed >= impact_contact_time and fired == 0:
		fired = 1
		_impact()
	if elapsed >= impact_contact_time and elapsed <= impact_contact_time + 0.20 and not hit_done:
		hit_done = _damage_in_rect(goal + Vector2(0, -40), Vector2(132, 85), impact_damage)
	if elapsed >= impact_wave_time and not wave_released:
		wave_released = true
		_release_waves(impact_height_locked, impact_wave_speed_locked)
	if elapsed >= duration:
		_rest()

func _land_after_attack() -> void:
	# Do not switch to the grounded silhouette while still in the air.
	var distance := absf(ground_y - global_position.y)
	_enter(State.LAND, &"takeoff")
	duration = clampf(distance / 170.0, 0.38, 0.85)
	sprite.pause()
	sprite.set_frame_and_progress(sprite.sprite_frames.get_frame_count(&"takeoff") - 1, 0.0)

func _update_hurtbox() -> void:
	if not is_instance_valid(hurt_shape):
		return
	var airborne := state != State.REST and state != State.LAND and not (state == State.IMPACT and elapsed >= impact_contact_time)
	var center := -76.0 if airborne else -52.0
	if state == State.LAND:
		center = lerpf(-76.0, -52.0, clampf(elapsed / duration, 0.0, 1.0))
	if state == State.EXPLOSION:
		center = -70.0
	hurt_shape.position = Vector2(4.0 * facing, center)
	if is_instance_valid(sword_hurt_shape): sword_hurt_shape.position = Vector2(4.0*facing, center-3.0)
	var intangible := state == State.TELEPORT_OUT or state == State.TELEPORT_IN or state == State.PHASE_CHANGE or is_dead
	if damage_area.monitorable == intangible:
		damage_area.set_deferred("monitorable", not intangible)

func _on_damage_taken(hit: AttackArea) -> void:
	if state in [State.TELEPORT_OUT, State.TELEPORT_IN, State.PHASE_CHANGE]:
		return
	# Respeita o protocolo de ativacao do BossBase, sem alterar o AttackArea do jogador.
	if is_dead or hit == null or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	if not is_instance_valid(target) or target.hp <= 0.0:
		return
	var source_id := hit.get_instance_id()
	if hit_sources.get(source_id, -1) == hit.activation_id:
		return
	hit_sources[source_id] = hit.activation_id
	aggression = minf(1.0, aggression + 0.22)
	active = true
	hud.show()
	var multiplier := armor_damage_multiplier if _guarded() else 1.0
	var essence_old_hp := hp
	hp = maxf(0.0, hp - maxf(0.0, hit.damage) * multiplier)
	if is_zero_approx(hp): hp = 0.0
	hit.confirm_enemy_damage(self, essence_old_hp - hp)
	health_bar.value = hp
	flash_time = 0.10
	# V51: sem efeito sonoro adicional ao receber dano.
	if hp <= 0.0:
		_die()

# Contact damage uses the existing central body hurtbox, not transparent wings.
# Attack hitboxes are evaluated first, so an active attack keeps its intended damage.
func _apply_contact_damage() -> bool:
	if is_dead or not active or state == State.DEAD or state == State.TELEPORT_OUT or state == State.TELEPORT_IN or state == State.PHASE_CHANGE:
		return false
	if SaveManager.is_loading or SceneManager.is_transitioning or not is_instance_valid(hurt_shape):
		return false
	var shape := hurt_shape.shape as RectangleShape2D
	if shape == null:
		return false
	return _damage_in_rect(hurt_shape.global_position, shape.size, contact_attack_damage)

func _player_rect() -> Rect2:
	var center := target.global_position + Vector2(0.5, -28)
	return Rect2(center - Vector2(9.5, 28), Vector2(19, 56))

func _damage_in_rect(center: Vector2, size_value: Vector2, value: float) -> bool:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return false
	if Rect2(center - size_value * 0.5, size_value).intersects(_player_rect()):
		return target.take_damage(value, center)
	return false

func _damage_in_circle(center: Vector2, radius: float, value: float) -> bool:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return false
	var rect := _player_rect()
	var closest := center.clamp(rect.position, rect.end)
	if center.distance_squared_to(closest) <= radius * radius:
		return target.take_damage(value, center)
	return false

func _fire_volley(count_override: int = 0, locked_aim: Vector2 = Vector2.INF) -> void:
	var origin := global_position + Vector2(facing * 22.0, -70.0)
	var destination := target.global_position + Vector2(0, -28) if locked_aim == Vector2.INF else locked_aim
	var direction := (destination - origin).normalized()
	if direction.is_zero_approx():
		direction = Vector2(facing, 0)
	_audio_cue(&"bolt_fire", 0.0, origin)
	var count := count_override if count_override > 0 else (5 if enraged else 3)
	for i in range(count):
		var angle := (float(i) - float(count - 1) * 0.5) * 0.20
		projectiles.append({"pos": origin, "vel": direction.rotated(angle) * projectile_speed, "age": 0.0})

func _impact() -> void:
	impact_origin = goal
	impact_age = 0.0
	_audio_cue(&"slam_impact", 0.0, goal)
	impact_occurred.emit(4.0)

func _release_waves(height: float, speed: float = -1.0) -> void:
	_audio_cue(&"wave_release_phase2" if enraged else &"wave_release", 0.0, goal)
	var travel_speed := speed if speed > 0.0 else (wave_speed if enraged else first_phase_wave_speed)
	for direction in [-1.0, 1.0]:
		waves.append({"pos": goal + Vector2(float(direction) * 30.0, -height * 0.5), "dir": float(direction), "age": 0.0, "height": height, "speed": travel_speed})

func _wave_height() -> float:
	return maxf(first_phase_wave_height, ground_y - arena_ceiling_y) if enraged else first_phase_wave_height

func _update_effects(delta: float) -> void:
	if impact_age >= 0.0:
		impact_age += delta
		if impact_age >= 0.55:
			impact_age = -1.0
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		p.pos += p.vel * delta
		p.age += delta
		# Preserve the original short-circuit order; expiry at a border is silent.
		if p.age > 3.0 or p.pos.x < 0 or p.pos.x > 640 or p.pos.y < 0:
			projectiles.remove_at(i)
		elif p.pos.y > ground_y:
			_audio_cue(&"bolt_hit", 0.0, Vector2(p.pos.x, ground_y), 0.96)
			projectiles.remove_at(i)
		elif _damage_in_circle(p.pos, 11.0, projectile_damage):
			_audio_cue(&"bolt_hit", 0.0, p.pos)
			projectiles.remove_at(i)
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		w.pos.x += w.dir * float(w.get("speed", wave_speed)) * delta
		w.age += delta
		if w.age > 3.0 or w.pos.x < 0 or w.pos.x > 640 or _damage_in_rect(w.pos, Vector2(40, w.height), impact_damage):
			waves.remove_at(i)

func _draw() -> void:
	if is_dead:
		return
	if state == State.DIVE_START:
		var at := to_local(Vector2(goal.x, ground_y - 2))
		draw_line(at - Vector2(47, 0), at + Vector2(47, 0), Color(0.95, 0.36, 1, 0.75), 2.0)
	if state == State.IMPACT and not wave_released:
		var at := to_local(Vector2(goal.x, ground_y - 2))
		var pre := elapsed < impact_contact_time
		var progress := clampf(elapsed / impact_contact_time if pre else (elapsed - impact_contact_time) / (impact_wave_time - impact_contact_time), 0.0, 1.0)
		var pulse := 0.55 + 0.30 * sin(elapsed * 19.0)
		if pre:
			draw_rect(Rect2(at - Vector2(66, 8), Vector2(132, 8)), Color(0.72, 0.20, 0.95, 0.18))
			draw_line(at - Vector2(66, 0), at + Vector2(66, 0), Color(0.95, 0.36, 1, 0.85), 2.0)
			draw_line(at - Vector2(66, 6), at + Vector2(-66 + 132 * progress, -6), Color(0.95, 0.73, 1, 0.85), 2.0)
		# A faixa e as setas mostram altura e direcao ANTES de qualquer onda causar dano.
		var top := to_local(Vector2(0, ground_y - impact_height_locked))
		draw_rect(Rect2(top, Vector2(640, impact_height_locked)), Color(0.75, 0.22, 0.95, 0.08 if pre else 0.15))
		draw_dashed_line(top, top + Vector2(640, 0), Color(0.9, 0.5, 1.0, 0.62 if pre else 0.92), 1.0, 8.0)
		# Charge circle at the impact origin, fading before damage moves outward.
		var ring_radius := lerpf(10.0, 64.0, progress)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.18))
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 48, Color(0.86, 0.43, 1.0, pulse), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		for direction in [-1.0, 1.0]:
			for i in range(3):
				var x: float = direction * (38.0 + i * 19.0 + progress * 10.0)
				var point := at + Vector2(x, -impact_height_locked * 0.5)
				var col := Color(0.94, 0.55, 1.0, pulse if pre else 0.95)
				draw_polyline(PackedVector2Array([point + Vector2(-direction * 6.0, -6), point, point + Vector2(-direction * 6.0, 6)]), col, 2.0, true)

	if state == State.EXPLOSION and elapsed / duration < 11.0 / 19.0:
		draw_arc(Vector2(0, -70), explosion_radius, 0, TAU, 56, Color(0.9, 0.4, 1.0, 0.45), 1.5, true)
	if _guarded() and state != State.TELEPORT_OUT and state != State.TELEPORT_IN:
		var center := Vector2(0, hurt_shape.position.y) if is_instance_valid(hurt_shape) else Vector2(0, -65)
		draw_arc(center, 42.0, -0.9, 0.9, 20, Color(0.76, 0.40, 1.0, 0.38), 1.0, true)
		draw_arc(center, 42.0, PI - 0.9, PI + 0.9, 20, Color(0.76, 0.40, 1.0, 0.38), 1.0, true)
	if state == State.TELEPORT_OUT:
		draw_circle(to_local(Vector2(goal.x, ground_y - 3)), 6.0, Color(0.9, 0.4, 1.0, 0.7))
	for p in projectiles:
		draw_set_transform(to_local(p.pos), p.vel.angle())
		draw_texture_rect(DISC, Rect2(-20, -6, 40, 12), false)
		draw_set_transform(Vector2.ZERO)
	for w in waves:
		var at := to_local(w.pos)
		var h: float = w.height
		if h > 0.0:
			# Frente de energia visivel nas ondas baixas E altas.
			var spine := PackedVector2Array()
			var outer := PackedVector2Array()
			for k in range(19):
				var f := float(k) / 18.0
				var xx: float = w.dir * (10.0 - 20.0 * pow(f - 0.5, 2.0) + sin(f * 11.0 + w.age * 12.0) * 3.0)
				var point := at + Vector2(xx, (f - 0.5) * h)
				spine.append(point)
				outer.append(point + Vector2(-w.dir * (18.0 + 8.0 * sin(f * PI)), 0.0))
			var ribbon: PackedVector2Array = spine.duplicate()
			outer.reverse()
			ribbon.append_array(outer)
			draw_colored_polygon(ribbon, Color(0.56, 0.13, 0.85, 0.32))
			draw_polyline(spine, Color(0.56, 0.16, 0.95, 0.40), 9.0, true)
			draw_polyline(spine, Color(0.88, 0.52, 1.0, 0.90), 3.0, true)
			draw_polyline(spine, Color(0.96, 0.82, 1.0, 0.90), 1.0, true)
			for k in range(9):
				var f := float(k) / 9.0
				var particle: Vector2 = at + Vector2(-float(w.dir) * (8.0 + fmod(float(k * 17) + float(w.age) * 45.0, 25.0)), (f - 0.5) * h)
				draw_rect(Rect2(particle, Vector2(2, 2)), Color(0.94, 0.57, 1.0, 0.8))
			# Ground-level leading edge also readable against the purple floor.
			var foot := at + Vector2(0, h * 0.5 - 2.0)
			draw_line(foot - Vector2(19, 0), foot + Vector2(19, 0), Color(0.8, 0.35, 1.0, 0.75), 3.0)
			draw_line(foot - Vector2(12, 0), foot + Vector2(12, 0), Color(1.0, 0.88, 1.0, 0.95), 1.0)
		# Mantem o efeito original no pe da onda sem distorcer a textura.
		draw_texture_rect(FLOATS, Rect2(at + Vector2(-23, h * 0.5 - 16), Vector2(46, 16)), false)
	if impact_age >= 0.0:
		var a := 1.0 - impact_age / 0.55
		draw_texture_rect(IMPACT_FX, Rect2(to_local(impact_origin) - Vector2(52, 115), Vector2(104, 115)), false, Color(1, 1, 1, a * 0.65))

func _die() -> void:
	_lock_player(false)
	if is_dead:
		return
	state = State.DEAD
	if is_instance_valid(battle_music): battle_music.finish_battle()
	if is_instance_valid(combat_audio): combat_audio.stop_all()
	if is_instance_valid(phase_fx): phase_fx.clear()
	sprite.offset.y = -128.0
	projectiles.clear()
	waves.clear()
	impact_age = -1.0
	queue_redraw()
	super._die()

func _finish_death() -> void:
	# Sem recompensa de habilidade: o controlador inicia o ritual apenas ao fim.
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"death")
	_audio_cue(&"death", 1.20)
	await sprite.animation_finished
	if is_instance_valid(combat_audio): combat_audio.stop_all()
	if death_sent:
		return
	death_sent = true
	sprite.hide()
	death_animation_finished.emit()


# Audio-only hooks. They never change timers, damage, movement or attack selection.
func _audio_reset() -> void:
	audio_intro_played = false
	if is_instance_valid(battle_music): battle_music.reset_music()
	if is_instance_valid(combat_audio): combat_audio.stop_all()

func _audio_cue(key: StringName, fit_seconds: float = 0.0, world_pos: Vector2 = Vector2.INF, pitch: float = 1.0) -> void:
	if not crawller_audio_enabled or not is_instance_valid(combat_audio): return
	combat_audio.play_cue(key, global_position + Vector2(0,-55) if world_pos == Vector2.INF else world_pos, fit_seconds, pitch)

func _audio_state(next: State) -> void:
	if not active or not crawller_audio_enabled or not is_instance_valid(combat_audio): return
	match next:
		State.TAKEOFF: _audio_cue(&"takeoff", duration)
		State.DIVE_START: _audio_cue(&"dive_charge", duration)
		State.DIVE: _audio_cue(&"dive_slash", duration)
		State.DIVE_END: _audio_cue(&"dive_end", duration)
		State.PROJECTILE: _audio_cue(&"bolt_charge", duration * 10.0 / 21.0)
		State.EXPLOSION: _audio_cue(&"explosion_charge", duration * 11.0 / 19.0)
		State.TELEPORT_OUT: _audio_cue(&"teleport_out", duration)
		State.TELEPORT_IN: _audio_cue(&"teleport_in", duration)
	_audio_update_loops()

func _audio_phase_events(previous: float, now: float) -> void:
	# Crossing checks handle frame-rate differences without retriggering.
	if previous < 0.60 and now >= 0.60: _audio_cue(&"rupture_lift")
	if previous < 0.95 and now >= 0.95: _audio_cue(&"rupture_thunder")
	if previous < 1.35 and now >= 1.35: _audio_cue(&"rupture_wings")
	if previous < 2.05 and now >= 2.05: _audio_cue(&"rupture_thunder", 0.0, Vector2.INF, 1.04)
	if previous < 2.60 and now >= 2.60: _audio_cue(&"rupture_burst")
	if previous < 3.30 and now >= 3.30: _audio_cue(&"rupture_descent")

func _audio_update_loops() -> void:
	if not is_instance_valid(combat_audio): return
	if not crawller_audio_enabled or not active or is_dead or state == State.PHASE_CHANGE:
		combat_audio.stop_all()
		return
	var boss_pos := global_position + Vector2(0,-55)
	combat_audio.set_loop(&"body", &"idle_breath" if state == State.REST else (&"flight_loop" if state == State.FLY else &""), boss_pos)
	# V47: the continuous electrical crackle is intentionally disabled.
	combat_audio.stop_loop(&"corruption")
	# One nearest projectile voice, avoiding 3–5 simultaneous copies per volley.
	var listen_pos := target.global_position if is_instance_valid(target) else global_position
	var nearest := Vector2.INF
	var nearest_dist: float = INF
	for projectile in projectiles:
		var pos: Vector2 = projectile.pos
		var dist := pos.distance_squared_to(listen_pos)
		if dist < nearest_dist:
			nearest = pos
			nearest_dist = dist
	combat_audio.set_loop(&"bolt", &"bolt_travel" if nearest != Vector2.INF else &"", nearest if nearest != Vector2.INF else boss_pos)
	# One voice per moving wave, direction-specific; remove it with the wave.
	for direction in [-1.0, 1.0]:
		var slot: StringName = &"wave_left" if direction < 0.0 else &"wave_right"
		var cue: StringName = &""
		var wave_pos := boss_pos
		for wave in waves:
			if float(wave.dir) == direction:
				cue = &"wave_full_travel" if float(wave.height) > first_phase_wave_height + 0.1 else &"wave_travel"
				wave_pos = wave.pos
				break
		combat_audio.set_loop(slot, cue, wave_pos)
