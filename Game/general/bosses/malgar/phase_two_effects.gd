extends Node2D

const MalgarScript = preload("res://general/bosses/malgar/malgar.gd")

@export_category("General")
@export var effects_enabled: bool = true

@export_category("Phase Two Appearance")
@export var phase_two_tint: Color = Color(1.13, 0.88, 0.73, 1.0)

@export_category("Transformation Burst")
@export var explosion_animation: StringName = &"explosion"
@export var charge_enabled: bool = true
@export var charge_sparks: int = 38
@export var charge_radius: float = 100.0
@export var explosion_scale_factor: float = 1.0
@export_range(0.0, 0.35, 0.01) var impact_peak_delay: float = 0.18
@export var ground_warning_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var ground_warning_opacity: float = 0.65

@export_category("Camera Shake")
@export var transformation_strength: float = 10.0
@export var transformation_duration: float = 0.65

@export_category("Cinematic Lighting")
@export var cinematic_lighting: bool = true
@export_range(0.0, 0.85, 0.05) var darkness: float = 0.58
@export_range(0.0, 0.8, 0.05) var flash_strength: float = 0.38
@export var spotlight_radius: float = 0.25

@export_category("Visual Position")
@export var effect_position: Vector2 = Vector2(0, -37)

@onready var boss: MalgarScript = get_parent() as MalgarScript

@onready var explosion: AnimatedSprite2D = get_node_or_null("TransformationExplosion") as AnimatedSprite2D

var impact_played: bool = false
var impact_shake_played: bool = false
var warning_strength: float = 0.0
var sprite: AnimatedSprite2D
var original_modulate: Color = Color.WHITE
var tint_applied: bool = false

var lighting_layer: CanvasLayer
var lighting_rect: ColorRect
var lighting_material: ShaderMaterial
var flash_rect: ColorRect
var draw_charge: float = 0.0
var effect_time: float = 0.0


func _ready() -> void:
	if boss == null:
		push_error("PhaseTwoEffects precisa ser filho do Malgar.")
		set_process(false)
		return

	z_index = 1
	sprite = boss.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if is_instance_valid(sprite):
		original_modulate = sprite.modulate

	if is_instance_valid(explosion):
		explosion.stop()
		explosion.hide()
		explosion.animation_finished.connect(_on_explosion_finished)
	else:
		push_warning("PhaseTwoEffects: TransformationExplosion nao encontrado.")

	_create_lighting()


func _process(_delta: float) -> void:
	if not is_instance_valid(boss):
		return
	if not effects_enabled or SaveManager.is_loading or SceneManager.is_transitioning:
		_reset_effects()
		return
	if boss.is_dead or not boss.active or not is_instance_valid(boss.target):
		_reset_effects()
		return
	if boss.target.hp <= 0.0:
		_reset_effects()
		return

	if boss.state == MalgarScript.State.PHASE_TRANSITION:
		_update_transformation()
	elif boss.phase_two_completed:
		_start_phase_two()
		_clear_cinematic()
	else:
		_reset_effects()


# ==========================================
# CINEMATICA
# ==========================================

func _update_transformation() -> void:
	effect_time = boss.phase_transition_elapsed
	var impact_time: float = boss.get_phase_burst_time()
	var duration: float = boss.get_phase_transition_duration()
	var progress: float = clampf(effect_time / impact_time, 0.0, 1.0)
	var after_impact: float = effect_time - impact_time

	if after_impact < 0.0:
		draw_charge = smoothstep(0.0, 0.85, progress) if charge_enabled else 0.0
		# O calor cresce no proprio corpo antes de liberar a explosao.
		var heat: float = smoothstep(0.72, 1.0, progress)
		var warm_tint: Color = Color.WHITE.lerp(phase_two_tint, progress * 0.65)
		_set_tint(warm_tint.lerp(Color(1.65, 1.16, 0.68, 1.0), heat))
		warning_strength = smoothstep(0.28, 0.72, progress) if ground_warning_enabled and boss.phase_burst_damage > 0.0 else 0.0
	else:
		if not impact_played:
			impact_played = true
			_release_burst()
		draw_charge = 0.0
		warning_strength = 0.0
		# A luz sai do corpo e diminui quando o fogo se dissipa.
		var heat: float = 1.0 - smoothstep(0.03, 0.55, after_impact)
		_set_tint(phase_two_tint.lerp(Color(1.85, 1.32, 0.75, 1.0), heat))
		if not impact_shake_played and after_impact >= impact_peak_delay:
			impact_shake_played = true
			_play_impact_shake()

	var dim_in: float = smoothstep(0.0, 0.65, progress)
	var dim_out: float = 1.0 - smoothstep(impact_time, duration, effect_time)
	var flash: float = 0.0
	if after_impact >= 0.0:
		# Clarão cresce com os frames da explosao, nao antes das chamas.
		var peak: float = maxf(0.01, impact_peak_delay)
		var flash_in: float = smoothstep(0.0, peak, after_impact)
		var flash_out: float = 1.0 - smoothstep(peak, peak + 0.30, after_impact)
		flash = flash_strength * flash_in * flash_out
	_update_lighting(darkness * dim_in * dim_out, flash)
	queue_redraw()


func _release_burst() -> void:
	# Usa os frames VFX2 configurados no editor, sem particulas procedurais.
	if is_instance_valid(explosion):
		var frames: SpriteFrames = explosion.sprite_frames
		if frames != null and frames.has_animation(explosion_animation):
			if frames.get_frame_count(explosion_animation) > 0:
				# Desativa loop apenas na copia local do recurso, se necessario.
				if frames.get_animation_loop(explosion_animation):
					frames = frames.duplicate() as SpriteFrames
					frames.set_animation_loop(explosion_animation, false)
					explosion.sprite_frames = frames
				explosion.stop()
				# Os frames tem margens transparentes; esta escala acompanha o raio real.
				explosion.position = boss.phase_burst_offset
				explosion.scale = Vector2.ONE * (boss.phase_burst_radius / 42.0) * maxf(0.1, explosion_scale_factor)
				explosion.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				explosion.animation = explosion_animation
				explosion.speed_scale = 1.0
				explosion.set_frame_and_progress(0, 0.0)
				explosion.show()
				explosion.play(explosion_animation)
			else:
				push_warning("PhaseTwoEffects: animacao explosion vazia.")
		else:
			push_warning("PhaseTwoEffects: animacao explosion nao encontrada.")


func _play_impact_shake() -> void:
	var camera_shake := boss.get_node_or_null("BossCameraShake")
	if camera_shake != null and camera_shake.has_method("shake"):
		camera_shake.call("shake", transformation_strength, transformation_duration)


func _on_explosion_finished() -> void:
	if is_instance_valid(explosion):
		explosion.stop()
		explosion.hide()


func _start_phase_two() -> void:
	# Mantem somente a tonalidade da segunda fase, sem aura artificial.
	_set_tint(phase_two_tint)


func _set_tint(tint: Color) -> void:
	if is_instance_valid(sprite):
		sprite.modulate = original_modulate * tint
		tint_applied = true


# ==========================================
# BRASAS CONVERGENTES DA PREPARACAO
# ==========================================

func _draw() -> void:
	# Faixa de aviso baixa e discreta, sem anel artificial.
	if warning_strength > 0.0:
		var radius: float = boss.phase_burst_radius
		var center: Vector2 = boss.phase_burst_offset
		var half_width: float = sqrt(maxf(0.0, radius * radius - center.y * center.y))
		var left: float = center.x - half_width
		var right: float = center.x + half_width
		var alpha: float = warning_strength * ground_warning_opacity
		var pulse: float = 0.82 + 0.18 * sin(effect_time * 9.0)
		draw_rect(Rect2(Vector2(left, -3.0), Vector2(maxf(1.0, right - left), 3.0)), Color(0.85, 0.18, 0.03, alpha * 0.24))
		for i in range(2):
			var x: float = left if i == 0 else right - 3.0
			draw_rect(Rect2(Vector2(x, -8.0), Vector2(3.0, 8.0)), Color(1.0, 0.43, 0.08, alpha * pulse))
	if draw_charge > 0.0:
		for i in range(maxi(1, charge_sparks)):
			var seed_value: float = float(i) * 0.61803398875
			var travel: float = fposmod(seed_value + effect_time * (0.55 + float(i % 4) * 0.09), 1.0)
			var angle: float = float(i) * 2.399963 + effect_time * 0.45
			var radius: float = lerpf(maxf(20.0, charge_radius), 9.0, travel)
			var direction := Vector2(cos(angle), sin(angle))
			var point: Vector2 = (effect_position + direction * radius).round()
			var tail: Vector2 = (point + direction * (3.0 + 8.0 * travel)).round()
			var opacity: float = draw_charge * sin(travel * PI)
			var size: float = 2.0 if i % 4 == 0 else 1.0
			draw_line(tail, point, Color(1.0, 0.28, 0.04, opacity * 0.65), 1.0)
			draw_rect(Rect2(point, Vector2(size, size)), Color(1.0, 0.82, 0.30, opacity))


# ==========================================
# ESCURECIMENTO E CLARAO
# ==========================================

func _create_lighting() -> void:
	lighting_layer = CanvasLayer.new()
	lighting_layer.name = "CinematicLighting"
	lighting_layer.layer = 14
	add_child(lighting_layer)

	lighting_rect = ColorRect.new()
	lighting_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lighting_layer.add_child(lighting_rect)
	lighting_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform vec2 focus_uv = vec2(0.5, 0.5);
uniform float aspect = 1.0;
uniform float radius = 0.25;
uniform float darkness = 0.0;
void fragment() {
    vec2 distance_uv = (UV - focus_uv) * vec2(aspect, 1.0);
    float vignette = smoothstep(radius * 0.35, radius, length(distance_uv));
    COLOR = vec4(0.025, 0.012, 0.018, darkness * vignette);
}
"""
	lighting_material = ShaderMaterial.new()
	lighting_material.shader = shader
	lighting_rect.material = lighting_material

	flash_rect = ColorRect.new()
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1.0, 0.53, 0.17, 0.0)
	lighting_layer.add_child(flash_rect)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lighting_rect.hide()
	flash_rect.hide()


func _update_lighting(dim: float, flash: float) -> void:
	if not cinematic_lighting:
		lighting_rect.hide()
		flash_rect.hide()
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var screen_position: Vector2 = get_global_transform_with_canvas() * effect_position
	lighting_material.set_shader_parameter("focus_uv", screen_position / viewport_size)
	lighting_material.set_shader_parameter("aspect", viewport_size.x / viewport_size.y)
	lighting_material.set_shader_parameter("radius", maxf(0.01, spotlight_radius))
	lighting_material.set_shader_parameter("darkness", dim)
	lighting_rect.visible = dim > 0.001
	flash_rect.color = Color(1.0, 0.53, 0.17, flash*Preferences.flash)
	flash_rect.visible = flash > 0.001


# ==========================================
# RESET DOS EFEITOS
# ==========================================

func _clear_cinematic() -> void:
	var needs_redraw: bool = draw_charge > 0.0 or warning_strength > 0.0
	draw_charge = 0.0
	warning_strength = 0.0
	if is_instance_valid(lighting_rect):
		lighting_rect.hide()
	if is_instance_valid(flash_rect):
		flash_rect.hide()
	if needs_redraw:
		queue_redraw()


func _reset_effects() -> void:
	impact_played = false
	impact_shake_played = false
	if is_instance_valid(explosion):
		explosion.stop()
		explosion.hide()
	if tint_applied and is_instance_valid(sprite):
		sprite.modulate = original_modulate
		tint_applied = false
	_clear_cinematic()
