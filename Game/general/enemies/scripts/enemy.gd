
class_name Enemy extends CharacterBody2D


#region /// Export Variables

@export_category("Enemy Stats")

@export var max_health: float = 3.0
@export var attack_damage: float = 2.0

@export_category("Movement")

@export var patrol_speed: float = 25.0
@export var chase_speed: float = 50.0
@export var gravity: float = 980.0
@export var max_fall_velocity: float = 600.0
@export var direction_deadzone: float = 5.0
@export var target_height_tolerance: float = 24.0

@export_category("Attack")

@export var attack_range: float = 32.0
@export var attack_cooldown: float = 1.2
@export var jump_attack_speed: float = 115.0
@export var jump_attack_force: float = 150.0

@export_category("Damage Reaction")

@export var knockback_speed: float = 95.0
@export var knockback_force: float = 75.0


@export_category("Visual and Audio")

@export var sprite_faces_right: bool = true

@export var hit_sound: AudioStream
@export var death_sound: AudioStream


#endregion


#region /// Onready Variables

@onready var sprite: Sprite2D = $Sprite2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

@onready var damage_area: DamageArea = $DamageArea
@onready var attack_area: AttackArea = $AttackArea
@onready var detection_area: Area2D = $DetectionArea

@onready var ground_check: RayCast2D = $GroundCheck
@onready var wall_check: RayCast2D = $WallCheck

@onready var idle_state: EnemyState = $States/Idle
@onready var patrol_state: EnemyState = $States/Patrol
@onready var chase_state: EnemyState = $States/Chase
@onready var attack_state: EnemyState = $States/Attack
@onready var stun_state: EnemyState = $States/Stun
@onready var death_state: EnemyState = $States/Death

#endregion


#region /// Runtime Variables

var health: float = 0.0
var facing: float = 1.0

var target: Player
var current_state: EnemyState

var is_dead: bool = false
var attack_cooldown_timer: float = 0.0
var knockback_direction: float = 0.0

#endregion


# =====================================
# INITIALIZATION
# =====================================

func _ready() -> void:
	health = max_health

	attack_area.damage = attack_damage
	attack_area.set_deferred("monitoring", false)

	damage_area.damage_taken.connect(_on_damage_taken)

	initialize_states()

	set_facing(1.0)

	change_state(idle_state)


# =====================================
# PHYSICS
# =====================================

func _physics_process(delta: float) -> void:
	var scene := get_tree().current_scene
	if not is_dead and scene != null:
		var bounds := scene.get_node_or_null("LevelBounds")
		if bounds != null and global_position.y > float(bounds.get("height")) + 70.0:
			die()
			return

	if current_state == null:
		return

	# Atualiza o alvo
	if not is_dead:
		update_target()

	# Atualiza o cooldown de ataque
	attack_cooldown_timer = maxf(
		attack_cooldown_timer - delta,
		0.0
	)

	# Aplica gravidade
	velocity.y += gravity * delta

	velocity.y = minf(
		velocity.y,
		max_fall_velocity
	)

	# Executa o estado atual
	current_state.physics_update(delta)

	if is_queued_for_deletion():
		return

	move_and_slide()


# =====================================
# STATE MACHINE
# =====================================

func initialize_states() -> void:

	for child in $States.get_children():

		if child is EnemyState:

			var state: EnemyState = child as EnemyState

			state.enemy = self


func change_state(
	new_state: EnemyState,
	restart: bool = false
) -> void:

	if new_state == null:
		return

	if current_state == new_state and not restart:
		return

	if current_state != null:
		current_state.exit()

	current_state = new_state

	current_state.enter()


# =====================================
# PLAYER DETECTION
# =====================================


func update_target() -> void:

	target = null

	for body in detection_area.get_overlapping_bodies():

		if body is Player:

			var player_body: Player = body as Player

			# Ignora o jogador se estiver morto
			if player_body.hp <= 0.0:
				continue

			# Calcula a diferenca de altura
			var distance_y: float = absf(
				player_body.global_position.y
				- global_position.y
			)

			# Ignora jogadores muito acima ou abaixo
			if distance_y > target_height_tolerance:
				continue

			# Jogador valido para perseguicao
			target = player_body

			break



func has_target() -> bool:

	if not is_instance_valid(target):
		return false

	return target.hp > 0.0


func target_in_attack_range() -> bool:

	if not has_target():
		return false

	var distance_x: float = absf(
		target.global_position.x - global_position.x
	)

	var distance_y: float = absf(
		target.global_position.y - global_position.y
	)

	return (
	distance_x <= attack_range
	and distance_y <= target_height_tolerance
)



func face_target() -> void:

	if not has_target():
		return

	var distance_x: float = (
		target.global_position.x - global_position.x
	)

	# Evita inverter a direcao constantemente
	if absf(distance_x) <= direction_deadzone:
		return

	var new_direction: float = signf(distance_x)

	set_facing(new_direction)



# =====================================
# DIRECTION AND MOVEMENT
# =====================================

func set_facing(new_direction: float) -> void:

	if is_zero_approx(new_direction):
		return

	facing = signf(new_direction)

	# Inverte o sprite
	if sprite_faces_right:
		sprite.flip_h = facing < 0.0
	else:
		sprite.flip_h = facing > 0.0

	# Inverte o sensor de chao
	ground_check.position.x = (
		absf(ground_check.position.x) * facing
	)

	# Inverte o sensor de parede
	wall_check.target_position.x = (
		absf(wall_check.target_position.x) * facing
	)

	wall_check.target_position.y = 0.0


func can_walk() -> bool:

	ground_check.force_raycast_update()
	wall_check.force_raycast_update()

	# Existe uma parede na frente
	if wall_check.is_colliding():
		return false

	# Existe um precipicio na frente
	if is_on_floor() and not ground_check.is_colliding():
		return false

	return true


# =====================================
# ANIMATIONS
# =====================================

func play_animation(animation_name: String) -> void:

	if not animation_player.has_animation(animation_name):
		return

	animation_player.play(animation_name)


# =====================================
# DAMAGE SYSTEM
# =====================================


func _on_damage_taken(hit: AttackArea) -> void:

	if is_dead:
		return

	if hit.damage <= 0.0:
		return

	var essence_old_health := health
	# Reduz a vida do inimigo
	health = maxf(
		health - hit.damage,
		0.0
	)

	hit.confirm_enemy_damage(self, essence_old_health - health)
	# Verifica se o golpe foi fatal
	if health <= 0.0:
		die()
		return

	# Reproduz o som de dano
	if hit_sound != null:
		AudioManager.play_world(
			hit_sound,
			global_position
		)

	# Calcula a direcao do empurrao
	knockback_direction = signf(
		global_position.x - hit.global_position.x
	)

	if is_zero_approx(knockback_direction):
		knockback_direction = -facing

	# Entra no estado de dano
	change_state(stun_state, true)


func die() -> void:

	if is_dead:
		return

	is_dead = true
	health = 0.0

	attack_area.set_deferred("monitoring", false)

	damage_area.set_deferred("monitorable", false)

	change_state(death_state)


func target_on_similar_height() -> bool:

	if not has_target():
		return false

	var distance_y: float = absf(
		target.global_position.y - global_position.y
	)

	return distance_y <= target_height_tolerance
