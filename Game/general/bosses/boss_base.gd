extends CharacterBody2D
## Base reutilizavel para todos os bosses.

signal defeated

@export var boss_name: String = "CHEFE"
@export_enum("Minichefe", "Malgar", "Nihros", "Nethram") var presentation_kind: int = 0
const BOSS_PRESENTATION = preload("res://general/bosses/boss_presentation.gd")
@export var max_hp: float = 24.0
@export var contact_attack_damage: float = 2.0
@export var activation_distance: float = 180.0
@export var reward_ability: String = "double_jump"
@export var reward_scene: PackedScene
@export var ui_font: Font
@export var hurt_sound: AudioStream
@export var death_sound: AudioStream

@export_category("Boss Body")
@export var body_width: float = 50.0
@export var body_height: float = 74.0

@export_category("Boss HUD")
@export var hud_width: float = 220.0
@export var hud_top_margin: float = 10.0
@export var hud_bar_height: float = 7.0

@onready var visual = get_node_or_null("AnimatedSprite2D")
@onready var reward_point: Marker2D = $RewardPoint

var hp: float = 24.0
var active: bool = false
var is_dead: bool = false

var target: Player
var home: Vector2

var damage_area: DamageArea
var hud: CanvasLayer
var health_bar: ProgressBar

var flash_time: float = 0.0
var hit_sources: Dictionary = {}


func _ready() -> void:
	home = global_position
	hp = max_hp

	# Compatibilidade com bosses que usam Sprite2D.
	if visual == null:
		visual = get_node_or_null("Sprite2D")

	if visual == null:
		push_error("Boss: nenhum sprite encontrado.")

	# Preserva a colisao configurada no editor.
	var body_collision := get_node_or_null(
		"CollisionShape2D"
	) as CollisionShape2D

	if body_collision != null:
		if body_collision.shape == null:
			var body_shape := RectangleShape2D.new()

			body_shape.size = Vector2(
				body_width,
				body_height
			)

			body_collision.shape = body_shape

			body_collision.position = Vector2(
				0.0,
				-body_height * 0.5
			)

	# Area que recebe os ataques do jogador.
	damage_area = DamageArea.new()
	damage_area.name = "DamageArea"

	damage_area.collision_layer = 1 << 5
	damage_area.collision_mask = 0
	damage_area.monitoring = false
	damage_area.monitorable = true

	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()

	shape.size = Vector2(
		body_width + 4.0,
		body_height
	)

	shape_node.shape = shape

	shape_node.position = Vector2(
		0.0,
		-body_height * 0.5
	)

	damage_area.add_child(shape_node)
	add_child(damage_area)

	damage_area.damage_taken.connect(_on_damage_taken)

	_build_hud()


func update_boss(delta: float) -> bool:
	if is_dead:
		return false

	if SaveManager.is_loading or SceneManager.is_transitioning:
		return false

	if not is_instance_valid(target):
		target = get_tree().get_first_node_in_group(
			"Player"
		) as Player

	if not is_instance_valid(target):
		return false

	# Remove bosses ja concluidos no save.
	if not reward_ability.is_empty():
		if target.has_ability(reward_ability):
			queue_free()
			return false

	# Reinicia o combate caso o jogador morra.
	if target.hp <= 0.0:
		if active:
			active = false
			hp = max_hp

			health_bar.value = hp
			hud.hide()

			global_position = home
			velocity = Vector2.ZERO

			hit_sources.clear()
			flash_time = 0.0

			if is_instance_valid(visual):
				visual.self_modulate = Color.WHITE

			reset_pattern()

		return false

	# Ativacao por proximidade.
	if not active:
		var distance := global_position.distance_to(
			target.global_position
		)

		if distance <= activation_distance:
			active = true
			hud.show()

	# Efeito visual ao receber dano.
	if flash_time > 0.0:
		flash_time = maxf(
			0.0,
			flash_time - delta
		)

		if is_instance_valid(visual):
			if flash_time > 0.0:
				visual.self_modulate = Color(
					1.7, 0.7, 0.5
				)
			else:
				visual.self_modulate = Color.WHITE

	# Limpa referencias de ataques destruidos.
	for source_id in hit_sources.keys():
		if not is_instance_id_valid(source_id):
			hit_sources.erase(source_id)

	return active


func reset_pattern() -> void:
	pass


func _on_damage_taken(hit: AttackArea) -> void:
	if is_dead or hit == null:
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		return

	if not is_instance_valid(target):
		return

	if target.hp <= 0.0:
		return

	var source_id: int = hit.get_instance_id()

	# Impede que uma mesma ativacao cause dano duplicado.
	if hit_sources.get(source_id, -1) == hit.activation_id:
		return

	hit_sources[source_id] = hit.activation_id

	active = true
	hud.show()

	var essence_old_hp := hp
	hp = maxf(
		0.0,
		hp - maxf(0.0, hit.damage)
	)
	if is_zero_approx(hp): hp = 0.0
	hit.confirm_enemy_damage(self, essence_old_hp - hp)

	health_bar.value = hp
	flash_time = 0.10

	if hurt_sound != null:
		AudioManager.play_world(
			hurt_sound,
			global_position
		)

	if hp <= 0.0:
		_die()


func _die() -> void:
	if is_dead:
		return

	is_dead = true
	active = false

	velocity = Vector2.ZERO

	set_physics_process(false)

	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	damage_area.set_deferred("monitorable", false)

	hud.hide()

	if is_instance_valid(visual):
		visual.self_modulate = Color.WHITE

	if death_sound != null:
		AudioManager.play_world(
			death_sound,
			global_position
		)

	if presentation_kind == 1:
		BOSS_PRESENTATION.show_victory(get_tree().current_scene, boss_name)
	defeated.emit()

	call_deferred("_finish_death")


func _finish_death() -> void:
	# Bosses com animacao de morte.
	if visual is AnimatedSprite2D:
		var animated := visual as AnimatedSprite2D

		if animated.sprite_frames != null:
			if animated.sprite_frames.has_animation("death"):
				if animated.sprite_frames.get_frame_count("death") > 0:
					animated.speed_scale = 1.0
					animated.stop()
					animated.play("death")

					await animated.animation_finished

					_spawn_reward()
					queue_free()
					return

	# Compatibilidade com bosses sem animacao de morte.
	_spawn_reward()

	if not is_instance_valid(visual):
		queue_free()
		return

	var tween := create_tween().set_parallel(true)

	tween.tween_property(
		visual,
		"rotation",
		-0.20,
		0.42
	)

	tween.tween_property(
		visual,
		"modulate:a",
		0.0,
		0.65
	)

	await tween.finished

	queue_free()


func _spawn_reward() -> void:
	if reward_ability.is_empty():
		return

	if reward_scene == null:
		push_error(
			"Boss: atribua AbilityPickup.tscn em Reward Scene."
		)
		return

	var pickup := reward_scene.instantiate() as AbilityPickup

	if pickup == null:
		push_error(
			"Boss: Reward Scene precisa ser AbilityPickup."
		)
		return

	pickup.ability_name = reward_ability

	var reward_parent: Node = get_parent()
	var spawn_pos: Vector2 = reward_point.global_position

	reward_parent.add_child(pickup)

	if not pickup.is_queued_for_deletion():
		pickup.global_position = spawn_pos


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 15

	add_child(hud)

	var root := Control.new()
	hud.add_child(root)

	root.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := VBoxContainer.new()
	root.add_child(panel)

	panel.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_TOP
	)

	panel.offset_left = -hud_width * 0.5
	panel.offset_right = hud_width * 0.5
	panel.offset_top = hud_top_margin
	panel.offset_bottom = hud_top_margin + 30.0

	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	panel.add_theme_constant_override(
		"separation",
		4
	)

	var label := Label.new()

	label.text = "Rei Nethram" if presentation_kind == 3 else boss_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	label.add_theme_font_size_override(
		"font_size",
		10
	)

	label.add_theme_color_override(
		"font_color",
		Color("e9c78f")
	)

	label.add_theme_color_override(
		"font_shadow_color",
		Color.BLACK
	)

	label.add_theme_constant_override(
		"shadow_offset_x",
		1
	)

	label.add_theme_constant_override(
		"shadow_offset_y",
		1
	)

	if ui_font != null:
		label.add_theme_font_override(
			"font",
			ui_font
		)

	panel.add_child(label)

	health_bar = ProgressBar.new()

	health_bar.show_percentage = false
	health_bar.max_value = max_hp
	health_bar.value = hp

	health_bar.custom_minimum_size = Vector2(
		0,
		hud_bar_height
	)

	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := StyleBoxFlat.new()

	bg.bg_color = Color("201918")
	bg.border_color = Color("a48a62")
	bg.set_border_width_all(1)

	var fill := StyleBoxFlat.new()

	fill.bg_color = Color("a83827")
	fill.border_color = Color("e87d42")
	fill.set_border_width_all(1)

	health_bar.add_theme_stylebox_override(
		"background",
		bg
	)

	health_bar.add_theme_stylebox_override(
		"fill",
		fill
	)

	panel.add_child(health_bar)

	if presentation_kind != 0:
		# Mantém a barra original como referência de HP dos scripts de combate.
		# Apenas sua representação é substituída, sem alterar o cálculo de dano.
		root.hide()
		var presentation := BOSS_PRESENTATION.new()
		presentation.name = "ApresentacaoChefe"
		presentation.boss = self
		presentation.boss_name = boss_name
		presentation.subtitle = boss_name.get_slice(",",1).strip_edges()
		hud.add_child(presentation)
		presentation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	hud.hide()
