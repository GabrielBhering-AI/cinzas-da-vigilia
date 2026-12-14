@icon("res://general/icons/save_point.svg")
class_name SavePoint extends Node2D

@onready var animation_player: AnimationPlayer = $Node2D/AnimationPlayer
@onready var area_2d: Area2D = $Area2D


func _ready() -> void:
	area_2d.body_entered.connect(_on_player_entered)
	area_2d.body_exited.connect(_on_player_exited)


func _on_player_entered(_n: Node2D) -> void:
	Messages.player_interacted.connect(_on_player_interacted)
	Messages.input_hint_changed.emit("interact")


func _on_player_exited(_n: Node2D) -> void:
	Messages.player_interacted.disconnect(_on_player_interacted)
	Messages.input_hint_changed.emit("")


func _on_player_interacted(_player: Player) -> void:

	# Recupera a vida primeiro
	Messages.player_healed.emit(999)
	_player.refill_heals()

	# Register the memory before saving, so the first activation persists atomically.
	Memories.recover_at_sanctuary(self, _player)

	# Salva o jogador ja recuperado
	SaveManager.save_game()

	# Executa a animacao
	animation_player.play("game_saved")
	animation_player.seek(0)
