extends "res://general/bosses/boss_base.gd"
## Fase 1 do combate final. Nao concede habilidade nem modifica o save.

signal death_animation_finished

enum State { IDLE, WALK, CLAW, RECOVERY, HURT, DEAD, TAKEOFF, HOVER, DIVE, LAND }

@export_category("Dragon Movement")
@export var move_speed: float = 65.0
@export var gravity: float = 980.0
@export var arena_left: float = 90.0
@export var arena_right: float = 550.0
@export_category("Claw Attack")
@export var claw_damage: float = 3.0
@export var claw_range: float = 128.0
@export var claw_vertical_range: float = 100.0
@export var claw_animation_speed: float = 0.85
@export_range(0.0, 2.0, 0.05) var claw_hold_duration: float = 0.30
@export var claw_first_frame: int = 7
@export var claw_last_frame: int = 9
@export var recovery_duration: float = 0.9
@export_category("Predatory Dive")
@export var dive_enabled: bool = true
@export var dive_initial_delay: float = 4.5
@export var dive_cooldown: float = 7.0
@export var flight_height: float = 144.0
@export var takeoff_duration: float = 1.10
@export var takeoff_windup: float = 0.22
@export var hover_duration: float = 0.70
@export var dive_duration: float = 0.72
@export var dive_damage: float = 4.0
@export var landing_recovery: float = 1.25
@export var wave_damage: float = 3.0
@export var wave_speed: float = 205.0
@export var wave_delay: float = 0.12
@export var wave_duration: float = 0.75
@export var debug_force_dive: bool = false
@export_category("Contact and Hit")
@export var contact_interval: float = 0.22
@export var hurt_animation_speed: float = 2.5
@export var hurt_cooldown: float = 2.5

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var claw_area: AttackArea = $ClawAttackArea
@onready var claw_shape: CollisionShape2D = $ClawAttackArea/CollisionShape2D
@onready var contact_area: AttackArea = $ContactAttackArea
@onready var contact_shape: CollisionShape2D = $ContactAttackArea/CollisionShape2D

var state: State = State.IDLE
var facing: float = -1.0
var recovery_left: float = 0.0
var hurt_left: float = 0.0
var contact_left: float = 0.0
var claw_has_hit: bool = false
var _head_shape: CollisionShape2D
var _claw_offset: float = 0.0
var _death_finished: bool = false
var dive_left: float = 0.0
var flight_elapsed: float = 0.0
var flight_start: Vector2
var flight_end: Vector2
var dive_goal: Vector2
var dive_has_hit: bool = false
var wave_elapsed: float = -1.0
var wave_origin: Vector2
var dive_area: AttackArea
var wave_area: AttackArea
var wave_shape: RectangleShape2D = RectangleShape2D.new()
var _ground_y: float
var _previous_root := Vector2.ZERO
const FLIGHT_TEXTURE = preload("res://general/bosses/final_boss/shadow_demon_dragon/sprites/flight_v3.png")
const DIVE_TEXTURE = preload("res://general/bosses/final_boss/shadow_demon_dragon/sprites/dive_v3.png")
const TAKEOFF_TEXTURE = preload("res://general/bosses/final_boss/shadow_demon_dragon/sprites/takeoff_v3.png")
const LAND_TEXTURE = preload("res://general/bosses/final_boss/shadow_demon_dragon/sprites/land_v3.png")
const IMPACT_TEXTURE = preload("res://general/bosses/final_boss/shadow_demon_dragon/sprites/arcane_impact_v3.png")

func _ready() -> void:
	# A base cria a hurtbox principal e o HUD, sem alterar os outros bosses.
	reward_ability = ""
	super._ready()
	_claw_offset = absf(claw_shape.position.x)
	# A cabeca tambem recebe golpes aereos; asas e ponta da cauda nao.
	_head_shape = CollisionShape2D.new()
	_head_shape.name = "HeadHurtbox"
	var head := RectangleShape2D.new()
	head.size = Vector2(46.0, 39.0)
	_head_shape.shape = head
	damage_area.add_child(_head_shape)
	claw_area.damage = claw_damage
	contact_area.damage = contact_attack_damage
	_configure_claw_telegraph()
	_configure_flight_frames()
	_ground_y = home.y
	dive_area = _new_manual_attack("DiveAttack", dive_damage)
	wave_area = _new_manual_attack("ShockwaveAttack", wave_damage)
	wave_shape.size = Vector2(32.0, 20.0)
	sprite.animation_finished.connect(_on_animation_finished)
	reset_pattern()

func _process(_delta: float) -> void:
	# Interpola apenas o visual entre ticks da fisica. Hitboxes continuam na posicao real.
	if not is_dead and (_is_flying() or state == State.LAND):
		var rendered := _previous_root.lerp(global_position, Engine.get_physics_interpolation_fraction())
		sprite.position = to_local(rendered)
	else:
		sprite.position = Vector2.ZERO

func _physics_process(delta: float) -> void:
	_previous_root = global_position
	if is_dead or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var combat_active := update_boss(delta)
	if is_queued_for_deletion():
		return
	contact_left = maxf(0.0, contact_left - delta)
	if combat_active:
		dive_left = maxf(0.0, dive_left - delta)
	# Ondas permanecem somente enquanto o combate estiver ativo.
	if wave_elapsed >= 0.0:
		wave_elapsed += delta
		if wave_elapsed >= wave_duration + wave_delay or not combat_active:
			wave_elapsed = -1.0
		queue_redraw()
	hurt_left = maxf(0.0, hurt_left - delta)
	if _is_flying():
		velocity = Vector2.ZERO
	elif not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0
	velocity.x = 0.0
	if combat_active and is_instance_valid(target):
		match state:
			State.IDLE, State.WALK:
				_update_pursuit()
			State.CLAW, State.HURT:
				pass
			State.TAKEOFF, State.HOVER, State.DIVE:
				_update_flight(delta)
			State.LAND:
				recovery_left -= delta
				if recovery_left <= 0.0:
					_set_idle()
			State.RECOVERY:
				recovery_left -= delta
				if recovery_left <= 0.0:
					_set_idle()
	if not _is_flying():
		move_and_slide()
	# Mantem o sprite dentro do salao, sem mudar as colisoes da arena.
	position.x = clampf(position.x, arena_left, arena_right)
	if combat_active and is_instance_valid(target) and target.hp > 0.0:
		_update_combat_damage()

func _update_pursuit() -> void:
	var dx := target.global_position.x - global_position.x
	var dy := target.global_position.y - global_position.y
	# Rasante somente entre golpes; nunca interrompe a garra aprovada.
	if dive_enabled and is_on_floor() and (debug_force_dive or dive_left <= 0.0):
		_begin_dive()
		return
	# Evita tremor quando o jogador passa exatamente pelo centro do corpo.
	if absf(dx) > 8.0:
		_set_facing(signf(dx))
	if absf(dx) <= claw_range and absf(dy) <= claw_vertical_range and absf(dx) >= 20.0:
		_begin_claw()
	elif absf(dx) > 24.0:
		state = State.WALK
		velocity.x = facing * move_speed
		_play(&"walk")
	else:
		_set_idle()

func _set_facing(direction: float) -> void:
	if is_zero_approx(direction):
		return
	facing = signf(direction)
	sprite.flip_h = facing < 0.0
	claw_shape.position.x = _claw_offset * facing
	if is_instance_valid(_head_shape):
		_head_shape.position = Vector2(31.0 * facing, -98.0)

func _play(animation_name: StringName, speed: float = 1.0) -> void:
	sprite.speed_scale = speed
	if sprite.animation != animation_name or not sprite.is_playing():
		sprite.play(animation_name)

func _set_idle() -> void:
	state = State.IDLE
	velocity.x = 0.0
	_play(&"idle")

func _configure_claw_telegraph() -> void:
	# Copia local: nao altera o recurso original nem as outras animacoes.
	var frames := sprite.sprite_frames.duplicate() as SpriteFrames
	var hold_frame := claw_first_frame - 1
	if hold_frame >= 0 and hold_frame < frames.get_frame_count(&"attack"):
		var duration := frames.get_frame_duration(&"attack", hold_frame)
		var extra := claw_hold_duration * frames.get_animation_speed(&"attack") * claw_animation_speed
		frames.set_frame(&"attack", hold_frame, frames.get_frame_texture(&"attack", hold_frame), duration + extra)
	sprite.sprite_frames = frames

func _begin_claw() -> void:
	state = State.CLAW
	velocity.x = 0.0
	claw_has_hit = false
	claw_area.damage = claw_damage
	claw_area.activation_id += 1
	sprite.stop()
	sprite.speed_scale = claw_animation_speed
	sprite.play(&"attack")
	# A direcao fica travada ate o fim do golpe.

func _on_animation_finished() -> void:
	if state == State.CLAW and sprite.animation == &"attack":
		state = State.RECOVERY
		recovery_left = recovery_duration
		_play(&"idle")
	elif state == State.LAND and sprite.animation == &"land":
		_play(&"idle")
	elif state == State.HURT and sprite.animation == &"hit":
		_set_idle()

func _update_combat_damage() -> void:
	# Rasante e onda compartilham uma unica ativacao de dano.
	if state == State.DIVE:
		var dive_target := _find_player_damage(contact_shape)
		if dive_target != null and not dive_has_hit:
			dive_has_hit = _apply_hit(dive_target, dive_area)
			if dive_has_hit:
				contact_left = maxf(contact_left, contact_interval)
		return
	if wave_elapsed >= wave_delay:
		for dir in [-1.0, 1.0]:
			var wave_x := wave_origin.x + float(dir) * (18.0 + wave_speed * (wave_elapsed - wave_delay))
			if wave_x < arena_left - 65.0 or wave_x > arena_right + 65.0:
				continue
			var wave_target := _query_player_damage(wave_shape, Transform2D(0.0, Vector2(wave_x, wave_origin.y - 10.0)))
			if wave_target != null:
				if not dive_has_hit:
					dive_has_hit = _apply_hit(wave_target, wave_area)
					if dive_has_hit:
						contact_left = maxf(contact_left, contact_interval)
				return
	# Consulta fisica manual: sem depender de novos sinais area_entered.
	# A garra tem prioridade sobre o contato no mesmo tick.
	if state == State.CLAW and sprite.frame >= claw_first_frame and sprite.frame <= claw_last_frame:
		var claw_target := _find_player_damage(claw_shape)
		if claw_target != null:
			if not claw_has_hit:
				claw_has_hit = _apply_hit(claw_target, claw_area)
				if claw_has_hit:
					contact_left = maxf(contact_left, contact_interval)
			# Nao soma dano corporal ao golpe na mesma janela.
			return
	if contact_left > 0.0 or contact_attack_damage <= 0.0:
		return
	var touch_target := _find_player_damage(contact_shape)
	if touch_target == null:
		return
	contact_area.damage = contact_attack_damage
	contact_area.activation_id += 1
	contact_left = maxf(0.1, contact_interval)
	_apply_hit(touch_target, contact_area)

func _find_player_damage(shape_node: CollisionShape2D) -> DamageArea:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return null
	return _query_player_damage(shape_node.shape, shape_node.global_transform)

func _query_player_damage(shape: Shape2D, transform_value: Transform2D) -> DamageArea:
	if not is_instance_valid(target) or target.hp <= 0.0:
		return null
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = transform_value
	query.collision_mask = 1 << 8
	query.collide_with_bodies = false
	query.collide_with_areas = true
	for result in get_world_2d().direct_space_state.intersect_shape(query, 16):
		var area := result.get("collider") as DamageArea
		if area != null and area.monitorable and target.is_ancestor_of(area):
			return area
	return null

func _apply_hit(area: DamageArea, attack: AttackArea) -> bool:
	if target.hp <= 0.0 or target.is_invulnerable or target.dash_invulnerable or target.slam_invulnerable:
		return false
	var old_hp := target.hp
	area.take_damage(attack)
	return target.hp < old_hp

func _on_damage_taken(hit: AttackArea) -> void:
	var old_hp := hp
	super._on_damage_taken(hit)
	if is_dead or hp >= old_hp:
		return
	# Nao permite stunlock nem cancela garras ja iniciadas.
	if hurt_left <= 0.0 and (state == State.IDLE or state == State.WALK):
		hurt_left = hurt_cooldown
		state = State.HURT
		velocity.x = 0.0
		sprite.stop()
		_play(&"hit", hurt_animation_speed)

func reset_pattern() -> void:
	_previous_root = global_position
	sprite.position = Vector2.ZERO
	state = State.IDLE
	recovery_left = 0.0
	hurt_left = 0.0
	contact_left = 0.0
	claw_has_hit = false
	dive_left = dive_initial_delay
	flight_elapsed = 0.0
	dive_has_hit = false
	wave_elapsed = -1.0
	queue_redraw()
	velocity = Vector2.ZERO
	_set_facing(-1.0)
	sprite.stop()
	_play(&"idle")

func _die() -> void:
	if is_dead:
		return
	state = State.DEAD
	sprite.position = Vector2.ZERO
	wave_elapsed = -1.0
	queue_redraw()
	claw_has_hit = true
	super._die()

func _finish_death() -> void:
	# Sobrescreve a finalizacao da base: nao entrega reward e nao libera fase 2 cedo.
	# Se morto no ar, cai antes da animacao de morte terrestre, sem dano.
	if global_position.y < _ground_y - 1.0:
		var fall := create_tween()
		fall.tween_property(self, "global_position:y", _ground_y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await fall.finished
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"death")
	await sprite.animation_finished
	if _death_finished:
		return
	_death_finished = true
	sprite.hide()
	death_animation_finished.emit()


# Recursos aereos com a mesma celula e ancora do sprite original.
func _configure_flight_frames() -> void:
	_add_air_animation(&"takeoff", TAKEOFF_TEXTURE, 12, 12.0, false)
	_add_air_animation(&"flight", FLIGHT_TEXTURE, 12, 15.0, true)
	_add_air_animation(&"dive", DIVE_TEXTURE, 12, 12.0, false)
	_add_air_animation(&"land", LAND_TEXTURE, 8, 16.0, false)

func _add_air_animation(anim: StringName, texture: Texture2D, count: int, fps: float, loop: bool) -> void:
	var frames := sprite.sprite_frames
	if frames.has_animation(anim):
		frames.remove_animation(anim)
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loop)
	for i in range(count):
		var tex := AtlasTexture.new()
		tex.atlas = texture
		tex.region = Rect2(float(i % 4) * 768.0, floorf(float(i) / 4.0) * 424.0, 768, 424)
		tex.filter_clip = true
		frames.add_frame(anim, tex)

func _new_manual_attack(node_name: String, value: float) -> AttackArea:
	var area := AttackArea.new()
	area.name = node_name
	area.damage = value
	area.collision_layer = 0
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = false
	add_child(area)
	return area

func _is_flying() -> bool:
	return state == State.TAKEOFF or state == State.HOVER or state == State.DIVE

func _begin_dive() -> void:
	state = State.TAKEOFF
	flight_elapsed = 0.0
	flight_start = global_position
	# Nunca cruza toda a arena durante a subida; conserva o lado atual.
	var away := -signf(target.global_position.x - global_position.x)
	if is_zero_approx(away):
		away = -facing
	var x := clampf(global_position.x + away * 104.0, arena_left + 15.0, arena_right - 15.0)
	flight_end = Vector2(x, maxf(_ground_y - flight_height, 150.0))
	_set_facing(signf(target.global_position.x - global_position.x))
	_previous_root = global_position
	velocity = Vector2.ZERO
	dive_has_hit = false
	dive_area.damage = dive_damage
	wave_area.damage = wave_damage
	dive_area.activation_id += 1
	wave_area.activation_id += 1
	sprite.stop()
	_play(&"takeoff", 1.0 / maxf(takeoff_duration, 0.1))

func _update_flight(delta: float) -> void:
	flight_elapsed += delta
	match state:
		State.TAKEOFF:
			# Antecipacao antes de perder contato com o piso. Deslocamento horizontal
			# e vertical tem curvas separadas, formando arco em vez de reta.
			var windup := clampf(takeoff_windup, 0.0, takeoff_duration * 0.45)
			var t := clampf((flight_elapsed - windup) / maxf(takeoff_duration - windup, 0.1), 0.0, 1.0)
			var lift := smoothstep(0.0, 1.0, t)
			var drift := smoothstep(0.0, 1.0, t * t)
			global_position = Vector2(lerpf(flight_start.x, flight_end.x, drift), lerpf(flight_start.y, flight_end.y, lift))
			if t >= 1.0:
				state = State.HOVER
				flight_elapsed = 0.0
				dive_goal = Vector2(clampf(target.global_position.x, arena_left, arena_right), _ground_y)
				_set_facing(signf(dive_goal.x - global_position.x))
				_play(&"flight")
		State.HOVER:
			var t := clampf(flight_elapsed / maxf(hover_duration, 0.1), 0.0, 1.0)
			# Ondulacao pequena, com velocidade zero nas transicoes.
			global_position = flight_end + Vector2(0.0, -6.0 * pow(sin(t * PI), 2.0))
			if flight_elapsed >= hover_duration:
				flight_start = global_position
				flight_elapsed = 0.0
				state = State.DIVE
				sprite.stop()
				_play(&"dive", 1.0 / maxf(dive_duration, 0.1))
		State.DIVE:
			var t := clampf(flight_elapsed / maxf(dive_duration, 0.1), 0.0, 1.0)
			# Avanca primeiro e acelera a descida; alvo nunca segue o jogador.
			global_position = Vector2(lerpf(flight_start.x, dive_goal.x, smoothstep(0.0, 1.0, t)), lerpf(flight_start.y, dive_goal.y, pow(t, 1.65)))
			if t >= 1.0:
				var victim := _find_player_damage(contact_shape)
				if victim != null and not dive_has_hit:
					dive_has_hit = _apply_hit(victim, dive_area)
					if dive_has_hit:
						contact_left = maxf(contact_left, contact_interval)
				_land_dive()
	queue_redraw()

func _land_dive() -> void:
	state = State.LAND
	velocity = Vector2.ZERO
	recovery_left = maxf(landing_recovery, wave_duration + wave_delay + 0.1)
	# A recarga comeca depois do impacto, nunca em pleno voo.
	dive_left = dive_cooldown
	wave_origin = global_position
	wave_elapsed = 0.0
	sprite.stop()
	_play(&"land")
	queue_redraw()

func _draw() -> void:
	# Marca discreta no piso: nao altera cor do boss nem causa dano.
	if state == State.DIVE:
		var t := clampf(flight_elapsed / maxf(dive_duration, 0.1), 0.0, 1.0)
		var c := to_local(dive_goal)
		draw_line(c + Vector2(-24, -1), c + Vector2(24, -1), Color(0.63, 0.29, 0.92, 0.22 + 0.32 * t), 2.0, true)
	if wave_elapsed < 0.0:
		return
	# Impacto inicial com explosao arcana, somente visual; as duas ondas tem hitbox propria.
	var impact_frame := clampi(int(wave_elapsed * 24.0), 0, 17)
	_draw_arcane(to_local(wave_origin), impact_frame, Vector2(100, 70), 0.85)
	if wave_elapsed < wave_delay:
		return
	var elapsed := wave_elapsed - wave_delay
	for dir in [-1.0, 1.0]:
		var d := float(dir)
		var wx := wave_origin.x + d * (18.0 + wave_speed * elapsed)
		if wx < arena_left - 65.0 or wx > arena_right + 65.0:
			continue
		var c := to_local(Vector2(wx, wave_origin.y))
		# Restos de energia e fumaca surgem atras da crista; nao causam dano.
		for i in range(3, 0, -1):
			var age := float(i) * 0.075
			if elapsed < age:
				continue
			var trail := c - Vector2(d * wave_speed * age, 0)
			_draw_arcane(trail, clampi(5 + i * 3 + int(elapsed * 3), 0, 17), Vector2(42, 24), 0.45 - 0.09 * i)
		# Crista animada: escala calibrada para a faixa perigosa de 32 x 20.
		var sequence: Array[int] = [1, 2, 3, 2]
		var f := sequence[int(elapsed * 18.0) % sequence.size()]
		_draw_arcane(c, f, Vector2(46, 34), 1.0)
		draw_line(c + Vector2(-16, -1), c + Vector2(16, -1), Color(0.82, 0.46, 1.0, 0.65), 1.5, true)

func _draw_arcane(c: Vector2, frame_index: int, size_value: Vector2, alpha: float) -> void:
	# A celula tem linha do solo em y=122 de 136.
	var rect := Rect2(c - Vector2(size_value.x * 0.5, size_value.y * 122.0 / 136.0), size_value)
	draw_texture_rect_region(IMPACT_TEXTURE, rect, Rect2(frame_index * 128, 0, 128, 136), Color(1, 1, 1, alpha), false, true)
