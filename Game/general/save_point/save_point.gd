@icon("res://general/icons/save_point.svg")
class_name SavePoint extends Node2D

@onready var animation_player: AnimationPlayer = $Node2D/AnimationPlayer
@onready var area_2d: Area2D = $Area2D


func _ready() -> void:
	add_to_group("score_altar")
	area_2d.body_entered.connect(_on_player_entered)
	area_2d.body_exited.connect(_on_player_exited)


func _on_player_entered(_n: Node2D) -> void:
	if not _n is Player: return
	if Messages.player_interacted.is_connected(_on_player_interacted): return
	Messages.player_interacted.connect(_on_player_interacted)
	Messages.input_hint_changed.emit("interact")


func _on_player_exited(_n: Node2D) -> void:
	if not _n is Player: return
	if not Messages.player_interacted.is_connected(_on_player_interacted): return
	Messages.player_interacted.disconnect(_on_player_interacted)
	Messages.input_hint_changed.emit("")


func _on_player_interacted(_player: Player) -> void:

	if _player.hp<=0 or not area_2d.overlaps_body(_player) or SceneManager.is_transitioning: return
	if animation_player.is_playing() and animation_player.current_animation=="game_saved":return
	if AudioManager.cue in [1,2] and not AudioManager.cinematic:
		AudioManager.sanctum=true
		AudioManager.score(3)
	# Recupera a vida primeiro
	Messages.player_healed.emit(999)
	_player.refill_heals()

	# Register the memory before saving, so the first activation persists atomically.
	Memories.recover_at_sanctuary(self, _player)

	Messages.input_hint_changed.emit("")
	if not SaveManager.save_game(self):
		failure = 3.0
		queue_redraw()
		return
	failure = 0.0
	animation_player.play("game_saved")
	animation_player.seek(0)
	queue_redraw()

var elapsed := 0.0
var glimmer := false
var failure := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	var ready_now := Memories.has_sanctuary_memory(SceneManager.get_current_scene_path())
	if ready_now or glimmer or failure > 0:
		failure = maxf(0.0,failure-delta)
		glimmer = ready_now
		queue_redraw()

func _draw() -> void:
	if failure > 0:
		draw_string(preload("res://general/fonts/alagard.ttf"),Vector2(-85,-64),"Falha ao salvar. Tente de novo.",HORIZONTAL_ALIGNMENT_CENTER,170,11,Color("ffbc91"))
	if not glimmer: return
	var center := Vector2(0,-68 + 3*sin(elapsed*2))
	for i in range(6):
		var a := elapsed + TAU*i/6
		var pos := center + Vector2(cos(a)*12,sin(a)*5)
		draw_circle(pos,3,Color(1.0,0.77,0.27,0.14))
		draw_circle(pos,1.1,Color("ffdb81"))
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-6),center+Vector2(3,0),center+Vector2(0,6),center-Vector2(3,0)]),Color("fff1ba"))
