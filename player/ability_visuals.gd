class_name PlayerAbilityVisuals extends Node2D

@onready var sprite: Sprite2D = $"../Sprite2D"

# =====================================
# RENDERING
# =====================================

@export_category("Rendering")

@export var effect_z_index: int = 2

# =====================================
# BASIC DASH
# =====================================

@export_category("Dash")

@export var afterimage_color: Color = Color(
	1.0, 0.72, 0.42, 0.45
)

@export var afterimage_duration: float = 0.22
@export var afterimage_interval: float = 0.035

# =====================================
# UPGRADED DASH
# =====================================

@export_category("Upgraded Dash")

@export var upgraded_shadow_color: Color = Color(
	0.03, 0.03, 0.03, 0.72
)

@export var upgraded_shadow_duration: float = 0.26
@export var upgraded_shadow_interval: float = 0.014

@export var upgraded_shadow_scale: Vector2 = Vector2(
	1.10, 1.06
)

@export var upgraded_streak_color: Color = Color(
	0.02, 0.02, 0.02, 0.68
)

@export var upgraded_streak_duration: float = 0.16
@export var upgraded_streak_interval: float = 0.028
@export var upgraded_streak_length: float = 38.0

@export var upgraded_ember_color_a: Color = Color(
	1.0, 0.52, 0.12, 0.95
)

@export var upgraded_ember_color_b: Color = Color(
	1.0, 0.78, 0.30, 0.95
)

@export var upgraded_ember_color_c: Color = Color(
	0.90, 0.16, 0.05, 0.90
)

@export var upgraded_ember_glow_color: Color = Color(
	1.0, 0.92, 0.72, 0.9
)

@export var upgraded_ember_interval: float = 0.014
@export var upgraded_ember_trail_amount: int = 10
@export var upgraded_ember_burst_amount: int = 34

@export var upgraded_smoke_color: Color = Color(
	0.08, 0.08, 0.08, 0.34
)

@export var upgraded_smoke_interval: float = 0.040
@export var upgraded_smoke_amount: int = 2

@export var upgraded_pulse_color: Color = Color(
	0.12, 0.12, 0.12, 0.90
)

@export var upgraded_pulse_radius: float = 18.0
@export var upgraded_pulse_duration: float = 0.20

# =====================================
# DOUBLE JUMP
# =====================================

@export_category("Double Jump")

@export var jump_effect_color: Color = Color(
	1.0, 0.78, 0.48, 0.85
)

@export var jump_effect_duration: float = 0.28

@export var jump_effect_size: Vector2 = Vector2(
	12.0, 4.0
)

@export var spark_amount: int = 8

# =====================================
# GROUND SLAM
# =====================================

@export_category("Ground Slam")

@export var slam_particle_amount: int = 18

@export var slam_effect_color: Color = Color(
	1.0, 0.65, 0.32, 0.9
)

@export var slam_trail_interval: float = 0.04
@export var slam_line_duration: float = 0.16
@export var slam_line_amount: int = 3

@export var slam_wave_radius: float = 48.0
@export var slam_wave_duration: float = 0.30

@export var slam_wave_color: Color = Color(
	1.0, 0.80, 0.50, 0.85
)

# =====================================
# RUNTIME
# =====================================

@export_category("Upgraded Ground Slam")
@export var forge_impact_radius: float = 75.0
@export var forge_ember_amount: int = 64
@export var forge_debris_amount: int = 18
@export var forge_trail_amount: int = 12
@export var forge_trail_interval: float = 0.035
@export var forge_shake_strength: float = 4.0
@export var forge_shake_duration: float = 0.22

var forge_trail_timer: float = 0.0
var forge_shake_tween: Tween
var forge_camera: Camera2D
var forge_camera_offset: Vector2 = Vector2.ZERO

var afterimage_timer: float = 0.0
var slam_trail_timer: float = 0.0

var upgraded_dash_active: bool = false
var upgraded_dash_direction: float = 1.0
var upgraded_shadow_timer: float = 0.0
var upgraded_ember_timer: float = 0.0
var upgraded_streak_timer: float = 0.0
var upgraded_smoke_timer: float = 0.0

var effect_material: CanvasItemMaterial

func _ready() -> void:

	effect_material = CanvasItemMaterial.new()
	effect_material.light_mode = (
		CanvasItemMaterial.LIGHT_MODE_UNSHADED
	)
	effect_material.blend_mode = (
		CanvasItemMaterial.BLEND_MODE_MIX
	)
	SceneManager.load_scene_started.connect(stop_forge_shake)

# =====================================
# HELPERS
# =====================================

func get_effect_origin() -> Vector2:
	return sprite.global_position + Vector2(0.0, -5.0)

func choose_ember_color() -> Color:

	var roll: float = randf()

	if roll < 0.15:
		return upgraded_ember_glow_color
	elif roll < 0.45:
		return upgraded_ember_color_b
	elif roll < 0.72:
		return upgraded_ember_color_a

	return upgraded_ember_color_c

func configure_effect(effect: CanvasItem) -> void:

	effect.material = effect_material
	effect.z_as_relative = false
	effect.z_index = effect_z_index
	effect.top_level = true

func clear_effects() -> void:
	stop_forge_shake()
	forge_trail_timer = 0.0

	afterimage_timer = 0.0
	slam_trail_timer = 0.0

	upgraded_dash_active = false
	upgraded_shadow_timer = 0.0
	upgraded_ember_timer = 0.0
	upgraded_streak_timer = 0.0
	upgraded_smoke_timer = 0.0

	for child in get_children():
		child.queue_free()

# =====================================
# BASIC DASH
# =====================================

func dash_start() -> void:

	afterimage_timer = 0.0
	create_afterimage()

func dash_update(delta: float) -> void:

	afterimage_timer += delta

	if afterimage_timer >= afterimage_interval:

		afterimage_timer = 0.0
		create_afterimage()

func create_afterimage() -> void:

	var ghost := Sprite2D.new()

	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.region_enabled = sprite.region_enabled
	ghost.region_rect = sprite.region_rect
	ghost.frame = sprite.frame

	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = afterimage_color

	configure_effect(ghost)
	add_child(ghost)

	ghost.global_transform = sprite.global_transform

	var tween := ghost.create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		ghost,
		"modulate:a",
		0.0,
		afterimage_duration
	)

	tween.tween_property(
		ghost,
		"scale",
		Vector2(1.06, 1.03),
		afterimage_duration
	)

	tween.chain().tween_callback(ghost.queue_free)

# =====================================
# UPGRADED DASH
# =====================================

func upgraded_dash_start(direction: float) -> void:

	upgraded_dash_active = true
	upgraded_dash_direction = direction

	upgraded_shadow_timer = 0.0
	upgraded_ember_timer = 0.0
	upgraded_streak_timer = 0.0
	upgraded_smoke_timer = 0.0

	create_shadow_afterimage(direction, true)
	create_shadow_streak(direction, true)
	create_upgraded_dash_burst(direction, upgraded_ember_burst_amount)
	create_upgraded_dash_pulse()
	create_upgraded_smoke_cloud(direction, 3)

func upgraded_dash_update(
	delta: float,
	direction: float
) -> void:

	if not upgraded_dash_active:
		return

	upgraded_dash_direction = direction

	upgraded_shadow_timer += delta
	upgraded_ember_timer += delta
	upgraded_streak_timer += delta
	upgraded_smoke_timer += delta

	if upgraded_shadow_timer >= upgraded_shadow_interval:

		upgraded_shadow_timer = 0.0
		create_shadow_afterimage(direction, false)

	if upgraded_streak_timer >= upgraded_streak_interval:

		upgraded_streak_timer = 0.0
		create_shadow_streak(direction, false)

	if upgraded_ember_timer >= upgraded_ember_interval:

		upgraded_ember_timer = 0.0
		create_upgraded_ember_trail(direction)

	if upgraded_smoke_timer >= upgraded_smoke_interval:

		upgraded_smoke_timer = 0.0
		create_upgraded_smoke_cloud(direction, upgraded_smoke_amount)

func upgraded_dash_end() -> void:

	if not upgraded_dash_active:
		return

	upgraded_dash_active = false

	create_upgraded_dash_burst(
		upgraded_dash_direction,
		int(upgraded_ember_burst_amount * 0.7)
	)

	create_upgraded_dash_pulse()
	create_upgraded_smoke_cloud(upgraded_dash_direction, 4)

func create_shadow_afterimage(
	direction: float,
	is_initial: bool
) -> void:

	var ghost := Sprite2D.new()

	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.region_enabled = sprite.region_enabled
	ghost.region_rect = sprite.region_rect
	ghost.frame = sprite.frame

	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = upgraded_shadow_color

	configure_effect(ghost)
	add_child(ghost)

	ghost.global_transform = sprite.global_transform
	ghost.global_position += Vector2(
		-direction * randf_range(4.0, 10.0),
		randf_range(-2.0, 2.0)
	)

	var target_scale: Vector2 = upgraded_shadow_scale

	if is_initial:
		target_scale += Vector2(0.10, 0.06)

	ghost.scale = Vector2.ONE

	var tween := ghost.create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		ghost,
		"global_position",
		ghost.global_position + Vector2(
			-direction * randf_range(12.0, 22.0),
			randf_range(-3.0, 3.0)
		),
		upgraded_shadow_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		ghost,
		"scale",
		target_scale,
		upgraded_shadow_duration
	)

	tween.tween_property(
		ghost,
		"modulate:a",
		0.0,
		upgraded_shadow_duration
	)

	tween.chain().tween_callback(ghost.queue_free)

func create_shadow_streak(
	direction: float,
	is_initial: bool
) -> void:

	var streak := Polygon2D.new()

	var length: float = upgraded_streak_length
	if is_initial:
		length += 10.0

	var height: float = 8.0 if is_initial else 6.0
	var back_sign: float = -direction

	streak.polygon = PackedVector2Array([
		Vector2(0.0, -height),
		Vector2(back_sign * length * 0.35, -height * 1.2),
		Vector2(back_sign * length, 0.0),
		Vector2(back_sign * length * 0.35, height * 1.2),
		Vector2(0.0, height)
	])

	streak.color = upgraded_streak_color

	configure_effect(streak)
	add_child(streak)

	streak.global_position = get_effect_origin()

	var tween := streak.create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		streak,
		"global_position",
		streak.global_position + Vector2(
			-direction * randf_range(8.0, 16.0),
			0.0
		),
		upgraded_streak_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		streak,
		"scale",
		Vector2(1.18, 1.0),
		upgraded_streak_duration
	)

	tween.tween_property(
		streak,
		"modulate:a",
		0.0,
		upgraded_streak_duration
	)

	tween.chain().tween_callback(streak.queue_free)

func create_upgraded_dash_pulse() -> void:

	var ring := Line2D.new()

	ring.width = 2.0
	ring.default_color = upgraded_pulse_color
	ring.closed = true
	ring.antialiased = false

	for i in range(28):

		var angle: float = float(i) / 28.0 * TAU
		var point := Vector2(
			cos(angle) * upgraded_pulse_radius,
			sin(angle) * (upgraded_pulse_radius * 0.45)
		)
		ring.add_point(point)

	configure_effect(ring)
	add_child(ring)

	ring.global_position = get_effect_origin()
	ring.scale = Vector2(0.35, 0.35)

	var tween := ring.create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		ring,
		"scale",
		Vector2(1.4, 1.15),
		upgraded_pulse_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		ring,
		"modulate:a",
		0.0,
		upgraded_pulse_duration
	)

	tween.tween_property(
		ring,
		"width",
		0.5,
		upgraded_pulse_duration
	)

	tween.chain().tween_callback(ring.queue_free)

func create_upgraded_ember_trail(
	direction: float
) -> void:

	for i in range(upgraded_ember_trail_amount):

		var ember := Polygon2D.new()

		var size: float = randf_range(0.9, 2.7)

		ember.polygon = PackedVector2Array([
			Vector2(0.0, -size),
			Vector2(size * 0.7, 0.0),
			Vector2(0.0, size),
			Vector2(-size * 0.7, 0.0)
		])

		ember.color = choose_ember_color()

		configure_effect(ember)
		add_child(ember)

		var origin := get_effect_origin()
		origin += Vector2(
			-direction * randf_range(0.0, 10.0),
			randf_range(-7.0, 7.0)
		)

		ember.global_position = origin
		ember.rotation = randf_range(0.0, TAU)

		var destination := ember.global_position + Vector2(
			-direction * randf_range(12.0, 34.0),
			randf_range(-16.0, 18.0)
		)

		# uma leve subida deixa a brasa mais viva
		destination += Vector2(
			randf_range(-4.0, 4.0),
			randf_range(-16.0, -2.0)
		)

		var duration: float = randf_range(0.18, 0.36)

		var tween := ember.create_tween()
		tween.set_parallel(true)

		tween.tween_property(
			ember,
			"global_position",
			destination,
			duration
		).set_trans(
			Tween.TRANS_QUAD
		).set_ease(
			Tween.EASE_OUT
		)

		tween.tween_property(
			ember,
			"modulate:a",
			0.0,
			duration
		)

		tween.tween_property(
			ember,
			"scale",
			Vector2(0.15, 0.15),
			duration
		)

		tween.chain().tween_callback(ember.queue_free)

func create_upgraded_dash_burst(
	direction: float,
	amount: int
) -> void:

	for i in range(amount):

		var ember := Polygon2D.new()

		var size: float = randf_range(1.0, 3.2)

		ember.polygon = PackedVector2Array([
			Vector2(0.0, -size),
			Vector2(size * 0.8, 0.0),
			Vector2(0.0, size),
			Vector2(-size * 0.8, 0.0)
		])

		ember.color = choose_ember_color()

		configure_effect(ember)
		add_child(ember)

		ember.global_position = get_effect_origin() + Vector2(
			randf_range(-6.0, 6.0),
			randf_range(-10.0, 8.0)
		)

		ember.rotation = randf_range(0.0, TAU)

		var destination := ember.global_position + Vector2(
			randf_range(-24.0, 24.0) - direction * randf_range(10.0, 24.0),
			randf_range(-24.0, 18.0)
		)

		var duration: float = randf_range(0.20, 0.42)

		var tween := ember.create_tween()
		tween.set_parallel(true)

		tween.tween_property(
			ember,
			"global_position",
			destination,
			duration
		).set_trans(
			Tween.TRANS_QUAD
		).set_ease(
			Tween.EASE_OUT
		)

		tween.tween_property(
			ember,
			"modulate:a",
			0.0,
			duration
		)

		tween.tween_property(
			ember,
			"scale",
			Vector2(0.1, 0.1),
			duration
		)

		tween.chain().tween_callback(ember.queue_free)

func create_upgraded_smoke_cloud(
	direction: float,
	amount: int
) -> void:

	for i in range(amount):

		var smoke := Polygon2D.new()

		var size: float = randf_range(3.0, 6.5)

		smoke.polygon = PackedVector2Array([
			Vector2(-size, -size * 0.7),
			Vector2(size, -size * 0.7),
			Vector2(size * 1.1, size * 0.7),
			Vector2(-size * 1.1, size * 0.7)
		])

		smoke.color = upgraded_smoke_color

		configure_effect(smoke)
		add_child(smoke)

		smoke.global_position = get_effect_origin() + Vector2(
			-direction * randf_range(2.0, 12.0),
			randf_range(-6.0, 6.0)
		)

		smoke.rotation = randf_range(0.0, TAU)

		var destination := smoke.global_position + Vector2(
			-direction * randf_range(6.0, 18.0),
			randf_range(-10.0, 6.0)
		)

		var duration: float = randf_range(0.18, 0.30)

		var tween := smoke.create_tween()
		tween.set_parallel(true)

		tween.tween_property(
			smoke,
			"global_position",
			destination,
			duration
		)

		tween.tween_property(
			smoke,
			"scale",
			Vector2(randf_range(1.4, 1.8), randf_range(1.2, 1.6)),
			duration
		)

		tween.tween_property(
			smoke,
			"modulate:a",
			0.0,
			duration
		)

		tween.chain().tween_callback(smoke.queue_free)

# =====================================
# DOUBLE JUMP
# =====================================

func double_jump_effect() -> void:
	# Stationary release at the exact point of the second impulse. Never follows the player.
	var origin := global_position + Vector2(0,2)
	v29_spawn(V29_SIGIL,40,Vector2(66,80),origin,0.43,Vector2(0.39,0.36),1.0,Color(1,0.83,0.52,0.80),0)
	v29_spawn(V29_JUMP_BACK,24,Vector2(72,100),origin,0.39,Vector2(0.53,0.53),1.0,Color.WHITE,0)
	v29_spawn(V29_JUMP_FRONT,24,Vector2(72,100),origin,0.39,Vector2(0.53,0.53),1.0,Color.WHITE,2)
	v29_spawn(V29_PURIFY,16,Vector2(30,76),origin + Vector2(0,9),0.38,Vector2(0.58,0.52),1.0,Color(1,0.78,0.52,0.8),0)

func create_jump_ring() -> void:

	var ring := Line2D.new()

	ring.width = 1.5
	ring.default_color = jump_effect_color
	ring.closed = true
	ring.antialiased = false

	for i in range(24):

		var angle: float = (
			float(i) / 24.0 * TAU
		)

		var point := Vector2(
			cos(angle) * jump_effect_size.x,
			sin(angle) * jump_effect_size.y
		)

		ring.add_point(point)

	configure_effect(ring)
	add_child(ring)

	ring.global_position = (
		global_position + Vector2(0.0, -3.0)
	)

	ring.scale = Vector2(0.65, 0.65)

	var tween := ring.create_tween()

	tween.set_parallel(true)

	tween.tween_property(
		ring,
		"scale",
		Vector2(2.2, 1.6),
		jump_effect_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		ring,
		"modulate:a",
		0.0,
		jump_effect_duration
	)

	tween.chain().tween_callback(
		ring.queue_free
	)

func create_jump_sparks() -> void:

	for i in range(spark_amount):

		var spark := Polygon2D.new()

		var size: float = randf_range(1.0, 2.5)

		spark.polygon = PackedVector2Array([
			Vector2(-size, -size),
			Vector2(size, -size),
			Vector2(size, size),
			Vector2(-size, size)
		])

		spark.color = jump_effect_color

		configure_effect(spark)
		add_child(spark)

		spark.global_position = (
			global_position
			+ Vector2(randf_range(-8.0, 8.0), -3.0)
		)

		spark.rotation = randf_range(0.0, TAU)

		var destination: Vector2 = (
			spark.global_position
			+ Vector2(
				randf_range(-28.0, 28.0),
				randf_range(8.0, 28.0)
			)
		)

		var duration: float = randf_range(
			0.18, 0.35
		)

		var tween := spark.create_tween()

		tween.set_parallel(true)

		tween.tween_property(
			spark,
			"global_position",
			destination,
			duration
		)

		tween.tween_property(
			spark,
			"modulate:a",
			0.0,
			duration
		)

		tween.tween_property(
			spark,
			"scale",
			Vector2(0.1, 0.1),
			duration
		)

		tween.chain().tween_callback(
			spark.queue_free
		)

# =====================================
# GROUND SLAM
# =====================================

func ground_slam_effect() -> void:

	create_slam_impact_wave()

	for i in range(slam_particle_amount):

		var particle := Polygon2D.new()

		var size: float = randf_range(
			0.8, 2.0
		)

		particle.polygon = PackedVector2Array([
			Vector2(-size, -size),
			Vector2(size, -size),
			Vector2(size, size),
			Vector2(-size, size)
		])

		particle.color = slam_effect_color

		configure_effect(particle)
		add_child(particle)

		particle.global_position = (
			global_position
			+ Vector2(randf_range(-8.0, 8.0), -2.0)
		)

		particle.rotation = randf_range(
			0.0, TAU
		)

		var destination: Vector2 = (
			particle.global_position
			+ Vector2(
				randf_range(-38.0, 38.0),
				randf_range(-22.0, -4.0)
			)
		)

		var duration: float = randf_range(
			0.18, 0.35
		)

		var tween := particle.create_tween()

		tween.set_parallel(true)

		tween.tween_property(
			particle,
			"global_position",
			destination,
			duration
		).set_trans(
			Tween.TRANS_QUAD
		).set_ease(
			Tween.EASE_OUT
		)

		tween.tween_property(
			particle,
			"modulate:a",
			0.0,
			duration
		)

		tween.tween_property(
			particle,
			"scale",
			Vector2(0.1, 0.1),
			duration
		)

		tween.chain().tween_callback(
			particle.queue_free
		)

func slam_fall_start() -> void:

	slam_trail_timer = 0.0

	create_afterimage()
	create_slam_speed_lines()

func slam_fall_update(delta: float) -> void:

	slam_trail_timer += delta

	if slam_trail_timer >= slam_trail_interval:

		slam_trail_timer = 0.0

		create_afterimage()
		create_slam_speed_lines()

func create_slam_speed_lines() -> void:

	for i in range(slam_line_amount):

		var line := Line2D.new()

		var line_length: float = randf_range(
			10.0, 24.0
		)

		line.width = randf_range(0.8, 1.5)

		line.default_color = Color(
			1.0, 0.78, 0.48, 0.55
		)

		line.add_point(Vector2.ZERO)

		line.add_point(
			Vector2(0.0, -line_length)
		)

		configure_effect(line)
		add_child(line)

		var side: float = (
			-1.0 if randf() < 0.5 else 1.0
		)

		line.global_position = (
			global_position
			+ Vector2(
				randf_range(9.0, 17.0) * side,
				randf_range(-20.0, -3.0)
			)
		)

		var tween := line.create_tween()

		tween.set_parallel(true)

		tween.tween_property(
			line,
			"global_position",
			line.global_position + Vector2(0.0, -18.0),
			slam_line_duration
		)

		tween.tween_property(
			line,
			"modulate:a",
			0.0,
			slam_line_duration
		)

		tween.chain().tween_callback(
			line.queue_free
		)

func create_slam_impact_wave() -> void:

	var wave := Line2D.new()

	wave.width = 2.0
	wave.default_color = slam_wave_color
	wave.closed = true
	wave.antialiased = false

	for i in range(32):

		var angle: float = (
			float(i) / 32.0 * TAU
		)

		var point := Vector2(
			cos(angle) * slam_wave_radius,
			sin(angle) * 5.0
		)

		wave.add_point(point)

	configure_effect(wave)
	add_child(wave)

	wave.global_position = (
		global_position + Vector2(0.0, -2.0)
	)

	wave.scale = Vector2(0.15, 0.5)

	var tween := wave.create_tween()

	tween.set_parallel(true)

	tween.tween_property(
		wave,
		"scale",
		Vector2.ONE,
		slam_wave_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		wave,
		"width",
		0.3,
		slam_wave_duration
	)

	tween.tween_property(
		wave,
		"modulate:a",
		0.0,
		slam_wave_duration
	)

	tween.chain().tween_callback(
		wave.queue_free
	)

# =====================================
# IMPACTO DA FORJA — efeitos exclusivos
# =====================================

func upgraded_slam_prepare() -> void:
	var fx := ForgeSlamFX.new()
	fx.setup(0, 23.0, 22, 0, 0.24)
	attach_forge_effect(fx, global_position + Vector2(0, -18))


func upgraded_slam_fall_start() -> void:
	forge_trail_timer = 0.0
	create_forge_fall_trail()


func upgraded_slam_fall_update(delta: float) -> void:
	forge_trail_timer += delta
	if forge_trail_timer >= maxf(forge_trail_interval, 0.01):
		forge_trail_timer = 0.0
		create_forge_fall_trail()


func create_forge_fall_trail() -> void:
	# Silhueta real do sprite, sem modificar a textura original.
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.region_enabled = sprite.region_enabled
	ghost.region_rect = sprite.region_rect
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.025, 0.025, 0.025, 0.82)
	configure_effect(ghost)
	add_child(ghost)
	ghost.global_transform = sprite.global_transform
	ghost.global_position.y -= 7.0
	var tween := ghost.create_tween().set_parallel(true)
	tween.tween_property(ghost, "global_position", ghost.global_position + Vector2(0, -17), 0.24)
	tween.tween_property(ghost, "scale", ghost.scale * Vector2(1.06, 1.18), 0.24)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.24)
	tween.chain().tween_callback(ghost.queue_free)

	var fx := ForgeSlamFX.new()
	fx.setup(1, 24.0, forge_trail_amount, 0, 0.33)
	attach_forge_effect(fx, global_position + Vector2(0, -15))


func upgraded_ground_slam_effect(radius: float = -1.0) -> void:
	var fx := ForgeSlamFX.new()
	var actual_radius: float = forge_impact_radius if radius <= 0.0 else radius
	fx.setup(2, actual_radius, forge_ember_amount, forge_debris_amount, 0.78)
	attach_forge_effect(fx, global_position + Vector2(0, -2))
	start_forge_shake()


func attach_forge_effect(fx: ForgeSlamFX, origin: Vector2) -> void:
	configure_effect(fx)
	add_child(fx)
	fx.global_position = origin


func start_forge_shake() -> void:
	stop_forge_shake()
	if forge_shake_strength <= 0.0 or forge_shake_duration <= 0.0:
		return
	forge_camera = get_viewport().get_camera_2d()
	if not is_instance_valid(forge_camera):
		return
	forge_camera_offset = forge_camera.offset
	forge_shake_tween = create_tween()
	forge_shake_tween.tween_method(update_forge_shake, 1.0, 0.0, forge_shake_duration)
	forge_shake_tween.tween_callback(finish_forge_shake)


func update_forge_shake(strength: float) -> void:
	if is_instance_valid(forge_camera):
		forge_camera.offset = forge_camera_offset + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * forge_shake_strength * strength


func stop_forge_shake() -> void:
	if forge_shake_tween != null and forge_shake_tween.is_valid():
		forge_shake_tween.kill()
	finish_forge_shake()


func finish_forge_shake() -> void:
	forge_shake_tween = null
	if is_instance_valid(forge_camera):
		forge_camera.offset = forge_camera_offset
	forge_camera = null


func _exit_tree() -> void:
	stop_forge_shake()


# Um unico CanvasItem por emissao: sem criar um no para cada brasa.
class ForgeSlamFX extends Node2D:
	var kind: int = 0
	var radius: float = 75.0
	var lifetime: float = 0.78
	var age: float = 0.0
	var embers: Array[Dictionary] = []
	var debris: Array[Dictionary] = []
	var flame_seeds: Array[float] = []
	var hot_colors: Array[Color] = [Color("ffefad"), Color("ffba52"), Color("ff7826"), Color("e94718")]

	func setup(mode: int, r: float, amount: int, stones: int, duration: float) -> void:
		kind = mode
		radius = r
		lifetime = duration
		for i in range(maxi(amount, 0)):
			var side: float = -1.0 if randf() < 0.5 else 1.0
			var start := Vector2(randf_range(-9.0, 9.0), randf_range(-8.0, 2.0))
			var speed := Vector2(side * randf_range(35.0, 140.0), randf_range(-170.0, -55.0))
			if kind == 0:
				var angle: float = randf_range(0.0, TAU)
				start = Vector2(cos(angle), sin(angle)) * randf_range(18.0, 31.0)
				speed = -start * randf_range(3.5, 5.0)
			elif kind == 1:
				speed = Vector2(randf_range(-48.0, 48.0), randf_range(-150.0, -55.0))
			else:
				start.x += side * randf_range(0.0, radius * 0.42)
			embers.append({"p": start, "v": speed, "size": randf_range(1.2, 3.0), "life": randf_range(duration * 0.58, duration), "color": hot_colors[i % hot_colors.size()], "phase": randf_range(0.0, TAU)})
		for i in range(maxi(stones, 0)):
			var side: float = -1.0 if i % 2 == 0 else 1.0
			debris.append({"p": Vector2(side * randf_range(4.0, radius * 0.4), -1), "v": Vector2(side * randf_range(45, 130), randf_range(-150, -75)), "size": randf_range(2.0, 4.8), "angle": randf_range(0, TAU), "spin": randf_range(-8, 8)})
		for i in range(12):
			flame_seeds.append(randf_range(0.65, 1.25))

	func _process(delta: float) -> void:
		age += delta
		if age >= lifetime:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(age / lifetime, 0.0, 1.0)
		match kind:
			0:
				forge_draw_charge(t)
			1:
				forge_draw_fall(t)
			2:
				forge_draw_impact(t)
		for particle in embers:
			forge_draw_ember(particle)
		if kind == 2:
			for stone in debris:
				forge_draw_stone(stone, t)

	func forge_draw_charge(t: float) -> void:
		var r: float = lerpf(radius, 6.0, t)
		var fade: float = 1.0 - t
		draw_arc(Vector2.ZERO, r, age * 12.0, age * 12.0 + PI * 1.45, 32, Color(1.0, 0.47, 0.12, fade), 1.4, false)
		draw_arc(Vector2.ZERO, r + 4.0, -age * 11.0, -age * 11.0 + PI, 24, Color(0.07, 0.04, 0.03, fade), 3.0, false)

	func forge_draw_fall(t: float) -> void:
		var fade: float = 1.0 - t
		var stretch: float = lerpf(0.8, 1.45, t)
		for i in range(5):
			var x: float = float(i - 2) * 6.0
			var h: float = (25.0 + flame_seeds[i] * 20.0) * stretch
			var sway: float = sin(age * 22.0 + i) * 5.0
			var base := Vector2(x, -t * 18.0)
			forge_draw_flame(base, sway, h, 7.0, fade * 0.8)

	func forge_draw_impact(t: float) -> void:
		# Fumaca atras das chamas e ondas.
		for i in range(10):
			var x: float = float(i - 4) * radius / 5.0 * minf(t * 4.0, 1.0)
			var center := Vector2(x, -5.0 - t * (18.0 + flame_seeds[i] * 15.0))
			var r: float = lerpf(5.0, 17.0, t) * flame_seeds[i]
			var a: float = sin(PI * minf(t * 1.25, 1.0)) * 0.46
			draw_circle(center.round(), r, Color(0.045, 0.035, 0.03, a))

		# Colunas irregulares, com nucleo quente e bordas de sombra.
		var fire_t: float = clampf(age / 0.40, 0.0, 1.0)
		if fire_t < 1.0:
			for i in range(12):
				var spread: float = float(i) / 11.0 * 2.0 - 1.0
				var delay: float = absf(spread) * 0.11
				var local_t: float = (age - delay) / 0.29
				if local_t < 0.0 or local_t >= 1.0:
					continue
				var envelope: float = sin(PI * local_t)
				var x: float = spread * radius * 0.91
				var h: float = (18.0 + 24.0 * (1.0 - absf(spread))) * flame_seeds[i] * envelope
				forge_draw_flame(Vector2(x, 0), spread * 12.0 + sin(age * 30.0 + i) * 4.0, h, 7.5 + 5.0 * envelope, 1.0 - local_t * 0.7)

		# Duas ondas com tempos diferentes, limitadas ao raio de impacto.
		forge_draw_wave(age / 0.29, radius, 2.5, Color("ffb65c"))
		forge_draw_wave((age - 0.085) / 0.36, radius, 1.5, Color("e75a24"))
		var flash: float = maxf(0.0, 1.0 - age / 0.105)
		if flash > 0.0:
			forge_draw_ellipse(Vector2(0, -2), Vector2(radius * 0.62, 9.0), Color(1.0, 0.36, 0.05, flash * 0.3))
			forge_draw_ellipse(Vector2(0, -2), Vector2(radius * 0.4, 3.0), Color(1.0, 0.89, 0.55, flash * 0.88))

	func forge_draw_wave(t: float, extent: float, width: float, color: Color) -> void:
		if t < 0.0 or t >= 1.0:
			return
		var e: float = 1.0 - pow(1.0 - t, 3.0)
		var points := PackedVector2Array()
		for i in range(41):
			var a: float = float(i) / 40.0 * TAU
			points.append(Vector2(cos(a) * extent * lerpf(0.12, 1.0, e), sin(a) * lerpf(2.0, 8.0, e)).round())
		color.a *= 1.0 - t
		draw_polyline(points, color, maxf(0.7, width * (1.0 - t)), false)

	func forge_draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		for i in range(32):
			var a: float = float(i) / 32.0 * TAU
			points.append(center + Vector2(cos(a), sin(a)) * radii)
		draw_colored_polygon(points, color)

	func forge_draw_flame(base: Vector2, lean: float, h: float, w: float, alpha: float) -> void:
		if h <= 0.5 or alpha <= 0.0:
			return
		# Faixas organicas de sombra, laranja e nucleo dourado.
		var outer := PackedVector2Array([base + Vector2(-w, 0), base + Vector2(lean * 0.45 - w * 0.78, -h * 0.45), base + Vector2(lean * 0.75 - w * 0.32, -h * 0.74), base + Vector2(lean, -h), base + Vector2(lean * 0.75 + w * 0.32, -h * 0.74), base + Vector2(lean * 0.45 + w * 0.78, -h * 0.45), base + Vector2(w, 0)])
		draw_colored_polygon(outer, Color(0.025, 0.02, 0.02, alpha * 0.95))
		var inner := PackedVector2Array([base + Vector2(-w * 0.62, 0), base + Vector2(lean * 0.3 - w * 0.48, -h * 0.30), base + Vector2(lean * 0.82, -h * 0.82), base + Vector2(lean * 0.3 + w * 0.53, -h * 0.30), base + Vector2(w * 0.7, 0)])
		draw_colored_polygon(inner, Color(1.0, 0.29, 0.055, alpha * 0.92))
		var core := PackedVector2Array([base + Vector2(-w * 0.31, 0), base + Vector2(lean * 0.35, -h * 0.53), base + Vector2(w * 0.36, 0)])
		draw_colored_polygon(core, Color(1.0, 0.80, 0.32, alpha))

	func forge_draw_ember(p: Dictionary) -> void:
		var life: float = float(p["life"])
		if age >= life:
			return
		var t: float = age / life
		var v: Vector2 = p["v"]
		var pos: Vector2 = p["p"]
		var gravity: float = 160.0 if kind == 2 else 0.0
		pos += v * age + Vector2(0, gravity * age * age * 0.5)
		if kind == 2 and pos.y > 1.0:
			return
		pos = pos.round()
		var size: float = maxf(0.6, float(p["size"]) * (1.0 - t * 0.7))
		var c: Color = p["color"]
		c.a = (1.0 - t) * (0.83 + 0.17 * sin(age * 39.0 + float(p["phase"])))
		draw_circle(pos, size * 1.9, Color(c.r, c.g * 0.65, 0.06, c.a * 0.19))
		var tail: Vector2 = -v.normalized() * size * 3.2 * (1.0 - t)
		draw_line(pos, pos + tail, Color(c.r, c.g, c.b, c.a * 0.75), maxf(1.0, size), false)
		draw_rect(Rect2(pos - Vector2.ONE * size * 0.5, Vector2.ONE * size), c)
		draw_rect(Rect2(pos, Vector2.ONE), Color(1.0, 0.95, 0.75, c.a))

	func forge_draw_stone(p: Dictionary, t: float) -> void:
		var v: Vector2 = p["v"]
		var pos: Vector2 = p["p"]
		pos += v * age + Vector2(0, 350.0 * age * age * 0.5)
		if pos.y > 0.0:
			return
		var size: float = float(p["size"])
		var angle: float = float(p["angle"]) + float(p["spin"]) * age
		var vertices := PackedVector2Array()
		for point: Vector2 in [Vector2(-1, -0.6), Vector2(0.1, -1), Vector2(1, -0.3), Vector2(0.6, 0.9), Vector2(-0.8, 0.7)]:
			vertices.append(pos.round() + point.rotated(angle) * size)
		draw_colored_polygon(vertices, Color(0.25, 0.23, 0.21, 1.0 - t))
		draw_line(vertices[0], vertices[1], Color(1.0, 0.48, 0.16, (1.0 - t) * 0.85), 1.0, false)


# V29 / original protagonist. Textured, animated effects with explicit pivots.
const V30_SHADOW_MIST = preload("res://player/sprites/v29_fx/shadow_mist.png")
const V30_SHADOW_FIRE = preload("res://player/sprites/v29_fx/shadow_fire.png")
const V30_SHADOW_BURST = preload("res://player/sprites/v29_fx/shadow_burst.png")
const V29_FIRE = preload("res://player/sprites/v29_fx/fire.png")
const V29_DUST = preload("res://player/sprites/v29_fx/dust.png")
const V29_MIST = preload("res://player/sprites/v29_fx/mist.png")
const V29_BURST = preload("res://player/sprites/v29_fx/burst.png")
const V29_SIGIL = preload("res://player/sprites/v29_fx/sigil.png")
const V29_PURIFY = preload("res://player/sprites/v29_fx/purify.png")
const V29_JUMP_BACK = preload("res://player/sprites/v29_fx/jump_back.png")
const V29_JUMP_FRONT = preload("res://player/sprites/v29_fx/jump_front.png")
const V29_RIBBON = preload("res://player/sprites/v29_fx/ribbon_front.png")
const V29_HD = preload("res://player/sprites/hero_v29_hq2x.png")
var v29_last_heal := false

func _process(_delta: float) -> void:
	var p := get_parent() as Player
	if not is_instance_valid(p):
		return
	if p.heal_casting or p.heal_flash > 0.0 or v29_last_heal:
		queue_redraw()
	v29_last_heal = p.heal_casting or p.heal_flash > 0.0

func _draw() -> void:
	var p := get_parent() as Player
	if not is_instance_valid(p) or not p.heal_casting:
		return
	var t := p.heal_progress
	var f := mini(23, int(t * 24.0))
	draw_texture_rect_region(V29_RIBBON,Rect2(-43.2,-90,86.4,108),Rect2(f*144,0,144,180))
	# Fine rising sparks supplement the ribbon, not a progress indicator.
	var a := smoothstep(0.30,0.50,t) * (1.0-smoothstep(0.82,1.0,t))
	for i in range(15):
		var u := fposmod(t * 1.62 + float(i)*0.173,1.0)
		var pos := Vector2(sin(float(i)*2.399 + t*8.0)*(22.0-u*8.0), -4.0-u*58.0)
		var opacity := a*sin(u*PI)
		draw_rect(Rect2(pos,Vector2(0.8,1.6)),Color(1,0.84,0.40,opacity))

func v29_spawn(tex: Texture2D, count: int, pivot: Vector2, origin: Vector2, duration: float, scale_value: Vector2, facing: float, tint: Color, layer: int) -> void:
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.hframes = count
	fx.centered = false
	fx.offset = -pivot
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	fx.modulate = tint
	configure_effect(fx)
	fx.z_index = layer
	add_child(fx)
	fx.global_position = origin
	fx.scale = Vector2(scale_value.x * facing, scale_value.y)
	var tween := fx.create_tween()
	tween.set_parallel(true)
	tween.tween_method(func(f: float): fx.frame = mini(count-1,int(f)),0.0,float(count),duration)
	tween.tween_property(fx,"modulate:a",0.0,duration * 0.38).set_delay(duration * 0.62)
	tween.chain().tween_callback(fx.queue_free)

func v29_ghost(shadow: bool) -> void:
	var ghost := Sprite2D.new()
	ghost.texture = V29_HD
	ghost.hframes = 16
	ghost.vframes = 5
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.12,0.13,0.15,0.63) if shadow else Color(1.0,0.52,0.26,0.27)
	configure_effect(ghost)
	ghost.z_index = 0
	add_child(ghost)
	ghost.global_transform = sprite.global_transform
	ghost.scale *= 0.5
	var tween := ghost.create_tween()
	tween.tween_property(ghost,"modulate:a",0.0,0.23 if shadow else 0.15)
	tween.tween_callback(ghost.queue_free)
