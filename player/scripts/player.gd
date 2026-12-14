class_name Player extends CharacterBody2D

signal ability_acquired(ability_name: String)


#region /// on ready variables
@onready var sprite: Sprite2D = $Sprite2D
@onready var attack_sprite: Sprite2D = %AttackSprite2D
@onready var collision_stand: CollisionShape2D = $CollisionStand
@onready var collision_crouch: CollisionShape2D = $CollisionCrouch
@onready var one_way_platform_shape_cast: ShapeCast2D = $OneWayPlatformShapeCast
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var attack_area: AttackArea = %AttackArea
@onready var stun_state: PlayerStateStun = %Stun
@onready var heal_state: PlayerState = %Heal
@onready var damage_cooldown: Timer = $DamageCooldown
@onready var death_state: PlayerStateDeath = %Death
@onready var dash_state: PlayerState = %Dash
@onready var ability_visuals: PlayerAbilityVisuals = $AbilityVisuals
@onready var morph_state: PlayerStateMorphRoll = %MorphRoll
@onready var collision_morph: CollisionShape2D = $CollisionMorph
#endregion



#region /// export variables
@export var move_speed : float = 150
@export var max_fall_velocity : float = 600.0
@export var invulnerability_duration: float = 0.8
@export var hurt_sound: AudioStream
var is_invulnerable: bool = false
var respawn_grace_remaining: float = 0.0
@export var blink_interval: float = 0.1

var blink_timer: float = 0.0
var blink_dimmed: bool = false
@export_file("*.tscn") var game_over_scene: String

var game_over_instance: CanvasLayer = null
var test_room_retry_pending := false
@export_category("Ability Debug")

@export var unlock_all_abilities_for_testing: bool = false
@export var test_upgraded_dash: bool = false
#endregion

#region /// State Machine Variables
var states : Array[ PlayerState ]
var current_state : PlayerState :
	get : return states.front()
var previous_state : PlayerState :
	get : return states[ 1 ]
#endregion

#region /// player stats
var hp : float = 10
var max_hp : float = 10
const HP_LEVELS := [10.0, 15.0, 20.0, 25.0]
const DAMAGE_LEVELS := [0.60, 0.80, 1.00, 1.15]
const ATTACK_LEVELS := [0.48, 0.42, 0.38, 0.34]
const HEAL_LEVELS := [5.0, 7.0, 9.0, 10.0]
const FLASK_LEVELS := [1, 2, 3]
const MAX_UPGRADE_LEVELS := {"health": 3, "damage": 3, "speed": 3, "healing": 3, "flasks": 2}
var upgrade_levels: Dictionary = {"health": 0, "damage": 0, "speed": 0, "healing": 0, "flasks": 0}
var attack_duration: float = 0.48
var progression_test_mode := false
signal progression_changed
@export_category("Cura / Frasco de Cinzas")
var max_heal_charges: int = 1
var heal_amount: float = 5.0
@export_range(0.25, 2.0, 0.05) var heal_cast_time: float = 0.85
var heal_charges: int = 1
const hits_per_heal: int = 10
var essence_hits: int = 0
var essence_refill_serial: int = 0
var essence_hit_serial: int = 0
var heal_progress: float = 0.0
var heal_casting: bool = false
var heal_flash: float = 0.0
var dash : bool = false
var dash_upgrade: bool = false
var dash_invulnerable: bool = false
var double_jump : bool = false
var double_jump_upgrade: bool = false
var morph_roll : bool = false
var morph_active: bool = false
var air_jump_used: bool = false
var air_dash_used: bool = false
var dash_cooldown_remaining: float = 0.0
var was_on_floor: bool = false
var floor_initialized: bool = false
#endregion

#region /// standard variables
var direction : Vector2 = Vector2.ZERO
var gravity : float  = 980
var gravity_multiplier : float = 1.0
# Each cinematic owns its lock; no global pause and no loss of gravity.
var boss_transition_locks: Dictionary = {}

func is_boss_transition_locked() -> bool:
	for owner_id in boss_transition_locks.keys():
		if not is_instance_id_valid(owner_id):
			boss_transition_locks.erase(owner_id)
	return not boss_transition_locks.is_empty()

func set_boss_transition_lock(owner: Node, locked: bool, look_x: float = INF) -> void:
	if not is_instance_valid(owner): return
	var was_locked := is_boss_transition_locked()
	var owner_id := owner.get_instance_id()
	if not locked:
		boss_transition_locks.erase(owner_id)
		return
	if hp <= 0.0 or states.is_empty(): return
	boss_transition_locks[owner_id] = true
	if not was_locked:
		if morph_active:
			set_morph_form(false)
		change_state(%Idle if is_on_floor() else %Fall)
		velocity.x = 0.0
		direction = Vector2.ZERO
		attack_area.set_activate(false)
	if look_x != INF and absf(look_x-global_position.x)>1.0:
		var side := signf(look_x-global_position.x)
		sprite.flip_h = side < 0.0
		attack_sprite.flip_h = sprite.flip_h
		attack_sprite.position.x = 24.0 * side
		attack_area.flip(side)

#endregion




func _ready() -> void:
	if get_tree().get_first_node_in_group("Player") != self:
		queue_free()
		return

	heal_charges = max_heal_charges
	essence_hits = 0
	apply_progression(upgrade_levels, true)
	initialize_states()

	call_deferred("reparent", get_tree().root)

	Messages.player_healed.connect(_on_player_healed)
	damage_cooldown.timeout.connect(_on_damage_cooldown_timeout)
	pass





func _unhandled_input(event: InputEvent) -> void:
	if is_boss_transition_locked(): return

	if current_state == death_state:
		return

	# TESTE TEMPORARIO DE DANO - TECLA K
	if event is InputEventKey:

		if OS.is_debug_build() and progression_test_mode and event.keycode == KEY_K and event.pressed and not event.echo:

			take_damage(5.0)

	if current_state == stun_state:
		return

	if current_state == death_state:
		return

	# Cura e um compromisso: sem ataques ou movimento durante o canal.
	if current_state == heal_state:
		return
	if event.is_action_pressed("heal") and not event.is_echo():
		if can_start_heal():
			change_state(heal_state)
		return

	# Bloqueia comandos durante habilidades
	if current_state == dash_state:
		return

	# =====================================
	# MORPH ROLL
	# =====================================

	# Quando transformado, somente o estado
	# MorphRoll controla os comandos
	if current_state == morph_state:

		change_state(
			current_state.handle_input(event)
		)

		return

	# Inicia a transformacao
	if event.is_action_pressed("morph_roll"):

		if can_morph_roll():

			change_state(morph_state)

			return

	# =====================================
	# DASH
	# =====================================

	if event.is_action_pressed("dash"):

		if can_dash():

			if current_state == %Attack:

				var attack_state: PlayerStateAttack = (
					current_state as PlayerStateAttack
				)

				attack_state.dash_buffered = true

				return

			update_direction()

			change_state(dash_state)

			return

	# =====================================
	# GROUND SLAM REMOVIDO
	# =====================================
	# O antigo impacto no chao deixou de fazer parte do kit do jogador.

	# Pulo com altura variavel
	if event.is_action_released("jump") and velocity.y < 0:

		velocity.y *= 0.5

	# Interacao
	if event.is_action_pressed("action"):

		Messages.player_interacted.emit(self)

	# Maquina de estados
	change_state(
		current_state.handle_input(event)
	)





func _process(_delta: float) -> void:
	if heal_flash > 0.0:
		heal_flash = maxf(0.0, heal_flash - _delta)
		queue_redraw()

	# Durante a morte, atualiza somente o Death State
	if current_state == death_state:
		change_state(current_state.process(_delta))
		return

	if is_boss_transition_locked():
		update_invulnerability_blink(_delta)
		return

	# Funcionamento normal do jogador
	update_direction()
	change_state(current_state.process(_delta))

	# Efeito visual de invulnerabilidade
	update_invulnerability_blink(_delta)




func _physics_process(_delta: float) -> void:
	if not SaveManager.is_loading and not SceneManager.is_transitioning:
		respawn_grace_remaining = maxf(0.0, respawn_grace_remaining - _delta)

	if current_state == death_state:
		return

	if is_boss_transition_locked():
		# A player caught in the air lands normally, with no horizontal input.
		velocity.x = 0.0
		velocity.y = minf(velocity.y + gravity * _delta, max_fall_velocity)
		_move_with_shadow_lasers()
		if is_on_floor():
			air_jump_used = false
			air_dash_used = false
			change_state(%Idle)
		elif current_state != %Fall:
			change_state(%Fall)
		was_on_floor = is_on_floor()
		floor_initialized = true
		return

	# Verifica a forma do jogador ao receber dano
	if current_state == stun_state:

		if stun_state.resolve_morph_hit():

			return

	# Atualiza o cooldown do Dash
	dash_cooldown_remaining = maxf(
		dash_cooldown_remaining - _delta,
		0.0
	)

	# Restante do codigo continua igual

	# Aplica a gravidade
	velocity.y += (
		gravity * _delta * gravity_multiplier
	)

	# Define o limite de velocidade vertical
	var fall_limit: float = max_fall_velocity


	velocity.y = clampf(
		velocity.y,
		-10000.0,
		fall_limit
	)

	_move_with_shadow_lasers()

	# Recupera as habilidades aereas
	if is_on_floor():

		air_jump_used = false
		air_dash_used = false

	# Detecta quando o jogador aterrissa
	if floor_initialized:

		if not was_on_floor and is_on_floor():

			AudioManager.play_world(AudioManager.land, global_position)

	# Atualiza o estado do chao
	was_on_floor = is_on_floor()
	floor_initialized = true

	# Atualiza a maquina de estados
	change_state(
		current_state.physics_process(_delta)
	)






func _move_with_shadow_lasers() -> void:
	var lasers := get_tree().get_nodes_in_group("ShadowLaser")
	for laser in lasers:
		laser.before_motion(self)
	move_and_slide()
	for laser in lasers:
		laser.after_motion(self)


func initialize_states() -> void:
	states = []
	
	for c in $States.get_children():
		if c is PlayerState:
			states.append( c )
			c.player = self
		pass
	
	if states.size() == 0:
		return
	
	for state in states:
		state.init()
	
	change_state( current_state )
	current_state.enter()
	$Label.text = current_state.name
	pass




func change_state(new_state: PlayerState) -> void:

	if new_state == null:
		return

	# Se recebeu dano enquanto transformado,
	# retorna ao MorphRoll depois do Stun
	if current_state == stun_state and morph_active:

		if new_state != death_state and new_state != stun_state:

			new_state = morph_state

	if new_state == current_state:
		return

	if current_state:

		current_state.exit()

	states.push_front(new_state)

	current_state.enter()

	states.resize(3)

	$Label.text = current_state.name

func update_direction() -> void:
	if is_boss_transition_locked():
		direction = Vector2.ZERO
		return

	if current_state == dash_state:
		return

	if morph_active:
		return

	# Restante do codigo permanece igual

	# Restante da funcao permanece igual

	var prev_direction: Vector2 = direction

	var x_axis = Input.get_axis("left", "right")
	var y_axis = Input.get_axis("up", "down")

	direction = Vector2(x_axis, y_axis)

	if prev_direction.x != direction.x:

		attack_area.flip(direction.x)

		if direction.x < 0:

			sprite.flip_h = true
			attack_sprite.flip_h = true
			attack_sprite.position.x = -24

		elif direction.x > 0:

			sprite.flip_h = false
			attack_sprite.flip_h = false
			attack_sprite.position.x = 24




# Chamado somente depois de um inimigo confirmar perda real de vida.
func gain_heal_essence() -> bool:
	if hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return false
	if heal_charges >= max_heal_charges:
		essence_hits = 0
		return false
	essence_hits += 1
	essence_hit_serial += 1
	if essence_hits >= maxi(1, hits_per_heal):
		essence_hits = 0
		heal_charges = mini(max_heal_charges, heal_charges + 1)
		essence_refill_serial += 1
	return true

func get_essence_ratio() -> float:
	if heal_charges >= max_heal_charges:
		return 0.0
	return clampf(float(essence_hits) / float(maxi(1, hits_per_heal)), 0.0, 1.0)

func can_start_heal() -> bool:
	return hp > 0.0 and hp < max_hp and heal_charges > 0 and is_on_floor() and not morph_active and not SaveManager.is_loading and not SceneManager.is_transitioning and (current_state == %Idle or current_state == %Run)

func complete_heal() -> bool:
	if not heal_casting or heal_charges <= 0 or hp <= 0.0 or hp >= max_hp or heal_progress < 1.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return false
	heal_charges -= 1
	hp = minf(max_hp, hp + heal_amount)
	heal_casting = false
	heal_flash = 0.55
	queue_redraw()
	return true

func cancel_heal() -> void:
	if current_state == heal_state:
		change_state(%Idle if is_on_floor() else %Fall)
	heal_casting = false
	heal_progress = 0.0
	queue_redraw()

func refill_heals() -> void:
	cancel_heal()
	heal_charges = max_heal_charges
	essence_hits = 0

func restore_health_and_heals() -> void:
	# Nao ressuscita o jogador nem altera as habilidades.
	if hp <= 0.0 or current_state == death_state:
		return
	refill_heals()
	hp = max_hp
	heal_flash = 0.55
	queue_redraw()

func _draw() -> void:
	# Draw the floor seal and rear half of the energy ribbon behind the hero.
	if heal_casting:
		var t := heal_progress
		var a := smoothstep(0.17, 0.42, t) * (1.0 - smoothstep(0.86, 1.0, t) * 0.7)
		var frame := mini(39, int(t * 40.0))
		draw_texture_rect_region(preload("res://player/sprites/v29_fx/sigil.png"), Rect2(-39.6, -48, 79.2, 68.4), Rect2(frame * 132, 0, 132, 114), Color(1, 0.78, 0.46, a * 0.8))
		var ribbon_frame := mini(23, int(t * 24.0))
		draw_texture_rect_region(preload("res://player/sprites/v29_fx/ribbon_back.png"), Rect2(-43.2, -90, 86.4, 108), Rect2(ribbon_frame * 144, 0, 144, 180))
	elif heal_flash > 0.0:
		var t := 1.0 - heal_flash / 0.55
		var frame := mini(20, 12 + int(t * 9.0))
		draw_texture_rect_region(preload("res://player/sprites/v29_fx/heal.png"), Rect2(-32, -86, 64, 96), Rect2(frame * 64, 0, 64, 96), Color(1, 0.8, 0.48, (1.0-t) * 0.85))

func _on_player_healed(amount: float) -> void:
	# Nao permite recuperar vida depois de morrer
	if current_state == death_state:
		return

	if hp <= 0.0:
		return

	# Recupera a vida normalmente
	hp = clampf(hp + amount, 0.0, max_hp)




func take_damage(
	amount: float,
	source_position: Vector2 = Vector2.ZERO
) -> bool:

	if OS.has_feature("editor") and SaveManager.laboratory and has_meta("lab_safe"): return false
	# Impede dano invalido ou repetido
	if amount <= 0.0:
		return false

	if SaveManager.is_loading or SceneManager.is_transitioning or respawn_grace_remaining > 0.0:
		return false
	if hp <= 0.0 or is_boss_transition_locked() or is_invulnerable or dash_invulnerable:
		return false

	
	# Reduz a vida
	hp = clampf(hp - amount, 0.0, max_hp)

	# Se o dano for fatal, inicia a morte
	if hp <= 0.0:
		die()
		return true

	# Som normal quando recebe dano
	if hurt_sound != null:
		AudioManager.play_world(
			hurt_sound,
			global_position
		)

	# Ativa a invulnerabilidade
	is_invulnerable = true
	damage_cooldown.start(invulnerability_duration)

	
	# Reinicia o efeito de piscar
	blink_timer = 0.0
	blink_dimmed = false
	sprite.self_modulate.a = 1.0


	# Define a direcao do empurrao
	var push_direction: float = 0.0

	if source_position != Vector2.ZERO:
		push_direction = signf(
			global_position.x - source_position.x
		)

	if is_zero_approx(push_direction) and source_position != Vector2.ZERO:
		push_direction = 1.0 if sprite.flip_h else -1.0

	stun_state.knockback_direction = push_direction

	# Entra no estado de atordoamento
	change_state(stun_state)

	return true




func _on_damage_cooldown_timeout() -> void:
	is_invulnerable = false

	blink_timer = 0.0
	blink_dimmed = false

	sprite.self_modulate.a = 1.0



func update_invulnerability_blink(delta: float) -> void:
	if not is_invulnerable:
		return

	blink_timer += delta

	if blink_timer >= blink_interval:
		blink_timer = 0.0
		blink_dimmed = not blink_dimmed

		if blink_dimmed:
			sprite.self_modulate.a = 0.35
		else:
			sprite.self_modulate.a = 1.0


func die() -> void:
	# Impede executar a morte novamente
	if current_state == death_state:
		return

	attack_area.set_deferred("monitoring",false)
	# Zera a vida
	hp = 0.0

	# Interrompe a invulnerabilidade
	is_invulnerable = false
	damage_cooldown.stop()

	# Encerra o efeito de piscar
	blink_timer = 0.0
	blink_dimmed = false
	sprite.self_modulate.a = 1.0

	# Entra no estado de morte
	change_state(death_state)


func show_game_over(allow_room_retry: bool = true) -> void:
	if is_instance_valid(game_over_instance) or test_room_retry_pending:
		return
	# Temporary arena retry. The Player persists outside the current scene.
	# Reload the entire room instead of partially restoring a dead boss.
	var room := get_tree().current_scene
	if allow_room_retry and is_instance_valid(room) and room.has_method("allows_test_room_retry"):
		if bool(room.call("allows_test_room_retry")) and not room.scene_file_path.is_empty():
			test_room_retry_pending = true
			_retry_test_room.call_deferred(room.scene_file_path)
			return

	if game_over_scene.is_empty():
		push_error("Configure Game Over Scene no Inspector.")
		return

	var packed_scene: PackedScene = load(game_over_scene) as PackedScene

	if packed_scene == null:
		push_error("Nao foi possivel carregar a cena de Game Over.")
		return

	game_over_instance = packed_scene.instantiate() as CanvasLayer

	get_tree().root.add_child(game_over_instance)


func _retry_test_room(room_path: String) -> void:
	# SceneManager persists across scene changes, with the existing fade.
	# No checkpoint is loaded, written or modified.
	var success: bool = await SceneManager.transition_scene(
		room_path, "", Vector2.ZERO, "up", Callable(self, "_restore_test_room_player")
	)
	test_room_retry_pending = false
	if not success:
		show_game_over(false)

func _restore_test_room_player() -> bool:
	var room := get_tree().current_scene
	if not is_instance_valid(room):
		return false
	var spawn := room.find_child("PlayerSpawn", true, false) as Node2D
	if not is_instance_valid(spawn):
		return false
	reset_after_death()
	global_position = spawn.global_position
	velocity = Vector2.ZERO
	# The room has been recreated while Player (and its Camera2D) persisted.
	# Re-select the arena camera before SceneManager reveals the new room.
	if room.has_method("restore_arena_camera"):
		room.call("restore_arena_camera")
	return true

func reset_after_death() -> void:
	boss_transition_locks.clear()
	dash_invulnerable = false
	# Restaura a vida e os frascos
	hp = max_hp
	heal_charges = max_heal_charges
	essence_hits = 0
	heal_casting = false
	heal_progress = 0.0
	heal_flash = 0.0
	queue_redraw()

	# Cancela a invulnerabilidade antiga
	is_invulnerable = false
	damage_cooldown.stop()
	blink_timer = 0.0
	blink_dimmed = false

	# Restaura os sprites
	sprite.visible = true
	sprite.modulate = Color.WHITE
	sprite.self_modulate = Color.WHITE
	sprite.rotation = 0.0

	attack_sprite.modulate = Color.WHITE

	# Interrompe a animacao de morte
	animation_player.stop()

	# Cancela o movimento
	velocity = Vector2.ZERO
	direction = Vector2.ZERO
	was_on_floor = false
	floor_initialized = false
	air_jump_used = false
	air_dash_used = false
	dash_cooldown_remaining = 0.0

	# Garante que nao exista ataque ativo
	attack_area.set_deferred("monitoring", false)
	
	ability_visuals.clear_effects()

# Restaura a forma humana ao renascer
	set_morph_form(false)

	change_state(%Idle)

func can_use_ability(ability_name: String) -> bool:

	if ability_name == "ground_slam" or ability_name == "ground_slam_upgrade":
		return false

	if unlock_all_abilities_for_testing and ability_name in ["dash", "double_jump", "morph_roll"]:
		return true

	return has_ability(ability_name)


func has_upgraded_dash() -> bool:
	# O teste do aprimoramento e independente do teste das habilidades basicas.
	return dash_upgrade or test_upgraded_dash


func has_upgraded_double_jump() -> bool:
	return false


func can_double_jump() -> bool:

	if not can_use_ability("double_jump"):
		return false

	if air_jump_used:
		return false

	if is_on_floor():
		return false

	if hp <= 0.0:
		return false

	return true


func can_dash() -> bool:

	# Verifica se a habilidade foi desbloqueada
	if not can_use_ability("dash"):
		return false

	# Verifica se o jogador esta vivo
	if hp <= 0.0:
		return false

	# Verifica o cooldown
	if dash_cooldown_remaining > 0.0:
		return false

	# Impede mais de um Dash no ar
	if not is_on_floor() and air_dash_used:
		return false

	# Evita cancelar o salto antes de sair do chao
	if is_on_floor() and velocity.y < 0.0:
		return false

	# Permite cancelar ataques aereos com o Dash
	if current_state == %Attack:
		return true

	# Estados normais que permitem o Dash
	if current_state in [
		%Idle,
		%Run,
		%Jump,
		%Fall,
		%DoubleJump
	]:
		return true

	return false


func can_ground_slam() -> bool:
	return false


func can_morph_roll() -> bool:

	# Verifica se a habilidade foi desbloqueada
	if not can_use_ability("morph_roll"):
		return false

	# Impede utilizar depois de morrer
	if hp <= 0.0:
		return false

	if morph_active:
		return false

	# Somente permite iniciar no chao
	if not is_on_floor():
		return false

	# Estados que permitem a transformacao
	if current_state in [
		%Idle,
		%Run
	]:

		return true

	return false


func set_morph_form(active: bool) -> void:

	morph_active = active

	if active:

		# Desativa as colisoes humanas
		collision_stand.set_deferred(
			"disabled",
			true
		)

		collision_crouch.set_deferred(
			"disabled",
			true
		)

		# Ativa a colisao da esfera
		collision_morph.set_deferred(
			"disabled",
			false
		)

	else:

		# Desativa a colisao da esfera
		collision_morph.set_deferred(
			"disabled",
			true
		)

		collision_crouch.set_deferred(
			"disabled",
			true
		)

		# Restaura a colisao normal
		collision_stand.set_deferred(
			"disabled",
			false
		)


func can_stand_up() -> bool:
	# Os corredores do Eclipse oferecem altura de salto, mas exigem a esfera.
	# A checagem usa a forma real do teto, sem depender do dano ou do input.
	if morph_active:
		for roof in get_tree().get_nodes_in_group("MorphTunnel"):
			var shape_node := roof.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if not is_instance_valid(shape_node) or not shape_node.shape is RectangleShape2D:
				continue
			var half_size: Vector2 = (shape_node.shape as RectangleShape2D).size * 0.5
			var local_feet := shape_node.to_local(global_position)
			if absf(local_feet.x) < half_size.x + 12.0 and local_feet.y >= half_size.y - 2.0 and local_feet.y <= half_size.y + 62.0:
				return false

	var query := PhysicsShapeQueryParameters2D.new()

	# Utiliza a forma da colisao normal
	query.shape = collision_stand.shape

	# Utiliza a posicao real da colisao normal
	query.transform = collision_stand.global_transform

	# Detecta as mesmas camadas fisicas do Player
	query.collision_mask = collision_mask

	# Ignora o proprio Player
	query.exclude = [get_rid()]

	query.collide_with_bodies = true
	query.collide_with_areas = false

	# Verifica se a colisao normal cabe no local
	var results := (
		get_world_2d().direct_space_state.intersect_shape(
			query,
			1
		)
	)

	return results.is_empty()

func has_ability(ability_name: String) -> bool:

	match ability_name:

		"double_jump":
			return double_jump
		"double_jump_upgrade":
			return double_jump_upgrade

		"dash":
			return dash

		"dash_upgrade":
			return dash_upgrade

		"ground_slam":
			return false

		"ground_slam_upgrade":
			return false

		"morph_roll":
			return morph_roll

	return false

func unlock_ability(ability_name: String) -> bool:

	# Impede adquirir uma habilidade repetida
	if has_ability(ability_name):
		return false

	match ability_name:

		"double_jump":
			double_jump = true
		"double_jump_upgrade":
			return false

		"dash":
			dash = true

		"dash_upgrade":
			if not dash:
				return false
			dash_upgrade = true

		"ground_slam", "ground_slam_upgrade":
			return false

		"morph_roll":
			morph_roll = true

		_:
			return false

	# Emite o sinal de aquisicao
	ability_acquired.emit(ability_name)

	print("Habilidade adquirida: ", ability_name)

	return true


# V60: indices independentes (0 = inicial). Somente esta funcao deriva atributos.
func apply_progression(levels: Dictionary, refill: bool = false) -> void:
	var normalized: Dictionary = {}
	for key in MAX_UPGRADE_LEVELS:
		normalized[key] = clampi(int(levels.get(key, 0)), 0, int(MAX_UPGRADE_LEVELS[key]))
	upgrade_levels = normalized
	max_hp = HP_LEVELS[int(upgrade_levels["health"])]
	attack_area.damage = DAMAGE_LEVELS[int(upgrade_levels["damage"])]
	attack_duration = ATTACK_LEVELS[int(upgrade_levels["speed"])]
	heal_amount = HEAL_LEVELS[int(upgrade_levels["healing"])]
	max_heal_charges = FLASK_LEVELS[int(upgrade_levels["flasks"])]
	hp = max_hp if refill else clampf(hp, 0.0, max_hp)
	heal_charges = max_heal_charges if refill else clampi(heal_charges, 0, max_heal_charges)
	if refill or heal_charges == max_heal_charges:
		essence_hits = 0
	else:
		essence_hits = clampi(essence_hits, 0, hits_per_heal - 1)
	progression_changed.emit()

func can_upgrade_stat(kind: String) -> bool:
	return MAX_UPGRADE_LEVELS.has(kind) and int(upgrade_levels.get(kind, 0)) < int(MAX_UPGRADE_LEVELS[kind])

func upgrade_stat(kind: String) -> bool:
	if hp <= 0.0 or not can_upgrade_stat(kind):
		return false
	var old_max := max_hp
	var old_capacity := max_heal_charges
	var levels := upgrade_levels.duplicate()
	levels[kind] = int(levels[kind]) + 1
	apply_progression(levels)
	# A melhoria concede apenas a capacidade adicional, sem recarga gratuita total.
	if kind == "health":
		hp = minf(max_hp, hp + max_hp - old_max)
	if kind == "flasks":
		heal_charges = mini(max_heal_charges, heal_charges + max_heal_charges - old_capacity)
		if heal_charges == max_heal_charges:
			essence_hits = 0
	return true
