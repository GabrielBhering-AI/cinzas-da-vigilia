
extends Area2D


@export var contact_damage: float = 2.0

@onready var enemy: Enemy = get_parent() as Enemy


func _ready() -> void:

	body_entered.connect(
		_on_body_entered,
		CONNECT_DEFERRED
	)


func _physics_process(_delta: float) -> void:

	if not monitoring or not is_instance_valid(enemy) or enemy.is_dead or SceneManager.is_transitioning or SaveManager.is_loading:
		return

	# Verifica jogadores dentro da area
	for body in get_overlapping_bodies():

		try_damage_player(body)


func _on_body_entered(body: Node2D) -> void:

	try_damage_player(body)


func try_damage_player(body: Node2D) -> void:

	# Inimigos mortos nao causam dano
	if not monitoring or not is_instance_valid(enemy) or enemy.is_dead or SceneManager.is_transitioning or SaveManager.is_loading:
		return

	# Verifica se o corpo e o Player
	if not (body is Player):
		return

	var player: Player = body as Player

	# Impede dano no jogador morto
	if player.hp <= 0.0:
		return

	# Respeita a invulnerabilidade temporaria
	if player.is_invulnerable:
		return

	# Aplica dano e knockback por contato
	player.take_damage(
		contact_damage,
		enemy.global_position
	)
