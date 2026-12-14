class_name AbilityPickup extends Area2D

@export_category("Ability Settings")
@export_enum("double_jump", "dash", "morph_roll", "dash_upgrade", "double_jump_upgrade")
var ability_name: String = "double_jump"
@export var required_guardian: String = ""

@export_category("Visual Settings")
@export var float_amplitude: float = 2.5
@export var float_speed: float = 1.5
@export var aura_radius: float = 17.0
@export var aura_rotation_speed: float = 0.6
@export var aura_color: Color = Color(0.1, 0.9, 0.8)
@export var orbit_particle_amount: int = 8
@export var icon_animation_fps: float = 5.0

@export_category("Dash Sombrio")
@export var upgrade_aura_color: Color = Color("ff873b")
@export var upgrade_extra_embers: int = 12

@export_category("Salto Duplo Aprimorado")
@export var forge_aura_color: Color = Color("ff632b")
@export var forge_extra_embers: int = 18

@export_category("Acquire Effects")
@export var acquire_duration: float = 0.65
@export var burst_particle_amount: int = 24
@export var burst_radius: float = 45.0

@export_category("Audio")
@export var acquire_sound: AudioStream

@onready var sprite: Sprite2D = $Sprite2D

var collected: bool = false
var elapsed_time: float = 0.0
var acquire_time: float = 0.0
var sprite_base_position: Vector2
var sprite_base_scale: Vector2
var sprite_base_color: Color
var first_frame: int = 0
var icon_animation_time: float = 0.0
var gold_color: Color = Color(1.0, 0.72, 0.35)
var active_aura_color: Color


# A mesma paleta e usada no coletavel e na interface.
static func make_shadow_icon_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
varying vec4 vertex_tint;
void vertex() {
	vertex_tint = COLOR;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float energy = max(tex.g, tex.b);
	vec3 dark = vec3(0.035, 0.025, 0.025);
	vec3 ember = vec3(0.96, 0.26, 0.045);
	vec3 gold = vec3(1.0, 0.83, 0.40);
	vec3 result = mix(dark, ember, smoothstep(0.35, 0.95, energy));
	result = mix(result, gold, smoothstep(0.28, 0.88, tex.r));
	COLOR = vec4(result, tex.a) * vertex_tint;
}
"""
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	return shader_material


# Paleta da forja: ferro escuro, laranja incandescente e ouro.
static func make_forge_icon_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
varying vec4 vertex_tint;
void vertex() {
	vertex_tint = COLOR;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float energy = max(tex.g, tex.b);
	vec3 iron = vec3(0.075, 0.025, 0.015);
	vec3 fire = vec3(1.0, 0.23, 0.035);
	vec3 gold = vec3(1.0, 0.80, 0.30);
	vec3 result = mix(iron, fire, smoothstep(0.12, 0.65, energy));
	result = mix(result, gold, smoothstep(0.65, 1.0, energy));
	result = mix(result, vec3(1.0, 0.96, 0.78), smoothstep(0.55, 0.95, tex.r) * 0.85);
	COLOR = vec4(result, tex.a) * vertex_tint;
}
"""
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	return shader_material


func _ready() -> void:
	sprite_base_position = sprite.position
	sprite_base_scale = sprite.scale
	sprite_base_color = sprite.self_modulate
	active_aura_color = aura_color
	setup_ability_icon()
	match ability_name:
		"dash_upgrade":
			active_aura_color = upgrade_aura_color
			sprite.material = make_shadow_icon_material()
		"double_jump_upgrade":
			active_aura_color = forge_aura_color
			sprite.material = make_forge_icon_material()
	var effect_material := CanvasItemMaterial.new()
	effect_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = effect_material
	body_entered.connect(_on_body_entered)
	check_already_unlocked()
	_update_guardian_visibility()


func _update_guardian_visibility() -> bool:
	if required_guardian.is_empty(): return true
	var ready := bool(SaveManager.persistent_data.get("guardian:" + required_guardian, false))
	visible = ready
	return ready


func _process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	if collected:
		update_acquire_effect(delta)
		queue_redraw()
		return
	check_already_unlocked()
	if is_queued_for_deletion():
		return
	if not _update_guardian_visibility(): return
	# Reavalia a coleta se a habilidade basica for adquirida
	# enquanto o jogador ainda estiver dentro da area.
	if monitoring and not SaveManager.is_loading and not SceneManager.is_transitioning:
		for body in get_overlapping_bodies():
			_on_body_entered(body)
			if collected or is_queued_for_deletion():
				return
	elapsed_time += delta
	update_float()
	update_icon_animation(delta)
	queue_redraw()


# =====================================
# ANIMACAO E FLUTUACAO
# =====================================

func setup_ability_icon() -> void:
	match ability_name:
		"dash", "dash_upgrade":
			first_frame = 0
		"double_jump":
			first_frame = 5
		"double_jump_upgrade":
			first_frame = 5
		"morph_roll":
			first_frame = 15
	sprite.frame = first_frame
	icon_animation_time = 0.0


func update_icon_animation(delta: float) -> void:
	icon_animation_time += delta
	var frame_index: int = int(icon_animation_time * maxf(icon_animation_fps, 0.0)) % 5
	sprite.frame = first_frame + frame_index


func update_float() -> void:
	sprite.position.y = sprite_base_position.y + sin(elapsed_time * float_speed) * float_amplitude


func _draw() -> void:
	if sprite == null or is_queued_for_deletion():
		return
	if collected:
		draw_acquire_effect()
	else:
		if ability_name == "dash_upgrade":
			draw_shadow_aura()
		elif ability_name == "double_jump_upgrade":
			draw_forge_aura()
		draw_idle_aura()
		draw_orbit_particles()


func draw_idle_aura() -> void:
	var center: Vector2 = sprite.position
	var pulse: float = 1.0 + sin(elapsed_time * 2.5) * 0.08
	var radius: float = aura_radius * pulse
	for i in range(8):
		var glow_radius: float = radius * (1.4 - float(i) * 0.12)
		var glow_color: Color = active_aura_color
		glow_color.a = 0.018
		draw_circle(center, glow_radius, glow_color)
	var angle: float = elapsed_time * aura_rotation_speed
	var ring_color: Color = active_aura_color
	ring_color.a = 0.45
	draw_arc(center, radius, angle, angle + PI * 0.65, 24, ring_color, 1.0, false)
	draw_arc(center, radius, angle + PI, angle + PI * 1.65, 24, ring_color, 1.0, false)
	var inner_color: Color = active_aura_color
	inner_color.a = 0.12
	draw_arc(center, radius * 0.78, 0.0, TAU, 48, inner_color, 1.0, false)


func draw_orbit_particles() -> void:
	var center: Vector2 = sprite.position
	for i in range(orbit_particle_amount):
		var angle: float = TAU * float(i) / float(orbit_particle_amount)
		angle += elapsed_time * 0.65
		var radius: float = aura_radius + sin(elapsed_time * 1.5 + i) * 5.0
		var offset := Vector2(cos(angle) * radius, sin(angle) * radius * 0.8)
		var particle_position: Vector2 = (center + offset).round()
		var particle_color: Color = gold_color if i % 3 == 0 else active_aura_color
		particle_color.a = 0.35 + (sin(elapsed_time * 3.0 + i) + 1.0) * 0.3
		var particle_size: float = 2.0 if i % 3 == 0 else 1.0
		draw_rect(Rect2(particle_position, Vector2.ONE * particle_size), particle_color)


# Sombra em camadas e brasas em ascensao, apenas para o aprimoramento.
func draw_shadow_aura() -> void:
	var center: Vector2 = sprite.position
	for i in range(5):
		var radius: float = aura_radius * (0.94 - float(i) * 0.13)
		draw_circle(center, radius, Color(0.015, 0.008, 0.008, 0.16))
	for i in range(3):
		var angle: float = -elapsed_time * 0.9 + float(i) * TAU / 3.0
		var radius: float = aura_radius * 0.83 + sin(elapsed_time * 2.0 + i) * 1.2
		draw_arc(center, radius, angle, angle + 1.15, 24, Color(0.02, 0.01, 0.01, 0.8), 2.5, false)
		draw_arc(center, radius + 1.5, angle + 0.15, angle + 0.9, 24, Color(upgrade_aura_color, 0.75), 1.0, false)
	for i in range(upgrade_extra_embers):
		var progress: float = fposmod(elapsed_time * (0.40 + float(i % 3) * 0.1) + float(i) * 0.618, 1.0)
		var x: float = sin(float(i) * 2.4 + progress * 2.0) * aura_radius * 0.95
		var y: float = lerpf(aura_radius * 0.8, -aura_radius * 1.45, progress)
		var ember_pos: Vector2 = (center + Vector2(x, y)).round()
		var ember: Color = gold_color if i % 3 == 0 else upgrade_aura_color
		ember.a = sin(progress * PI) * 0.95
		draw_rect(Rect2(ember_pos, Vector2(1.0, 3.0 if i % 3 == 0 else 1.0)), ember)


# Brasas ascendentes e pequenas ondas de impacto sob o simbolo.
func draw_forge_aura() -> void:
	var center: Vector2 = sprite.position
	for i in range(5):
		var radius: float = aura_radius * (0.96 - float(i) * 0.13)
		draw_circle(center, radius, Color(0.025, 0.008, 0.004, 0.16))
	# Dois aneis achatados se expandem a partir da base do icone.
	for i in range(2):
		var progress: float = fposmod(elapsed_time * 0.85 + float(i) * 0.5, 1.0)
		var radius: float = aura_radius * lerpf(0.20, 1.15, progress)
		var wave_center: Vector2 = center + Vector2(0.0, aura_radius * 0.48)
		var points := PackedVector2Array()
		for j in range(33):
			var angle: float = float(j) * TAU / 32.0
			points.append(wave_center + Vector2(cos(angle) * radius, sin(angle) * radius * 0.24))
		draw_polyline(points, Color(forge_aura_color, (1.0 - progress) * 0.8), 1.0, false)
	# Brasas de tamanhos e velocidades diferentes, com nucleo claro.
	for i in range(forge_extra_embers):
		var progress: float = fposmod(elapsed_time * (0.45 + float(i % 4) * 0.11) + float(i) * 0.618, 1.0)
		var x: float = sin(float(i) * 2.4 + progress * 3.0) * aura_radius * 0.88
		var y: float = lerpf(aura_radius * 0.78, -aura_radius * 1.35, progress)
		var point: Vector2 = (center + Vector2(x, y)).round()
		var alpha: float = sin(progress * PI) * 0.95
		var ember: Color = gold_color if i % 3 == 0 else forge_aura_color
		draw_rect(Rect2(point - Vector2.ONE, Vector2(3, 4)), Color(forge_aura_color, alpha * 0.12))
		draw_rect(Rect2(point, Vector2(1, 3 if i % 3 == 0 else 2)), Color(ember, alpha))
		if i % 3 == 0:
			draw_rect(Rect2(point, Vector2.ONE), Color(1.0, 0.94, 0.68, alpha))


# =====================================
# COLETA E DESBLOQUEIO
# =====================================

func _on_body_entered(body: Node2D) -> void:
	if collected or is_queued_for_deletion():
		return
	if not _update_guardian_visibility(): return
	if not (body is Player):
		return
	var player: Player = body as Player
	if player.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	# Aprimoramentos exigem a aquisicao real da habilidade basica.
	if ability_name == "dash_upgrade" and not player.has_ability("dash"):
		return
	if ability_name == "double_jump_upgrade" and not player.has_ability("double_jump"):
		return
	collect_ability(player)


func collect_ability(player: Player) -> void:
	if collected:
		return
	collected = true
	set_deferred("monitoring", false)
	if not player.unlock_ability(ability_name):
		queue_free()
		return
	SaveManager.persist_progress()
	if acquire_sound != null:
		AudioManager.play_world(acquire_sound, global_position)
	acquire_time = 0.0
	queue_redraw()


func update_acquire_effect(delta: float) -> void:
	acquire_time += delta
	var progress: float = clampf(acquire_time / maxf(acquire_duration, 0.01), 0.0, 1.0)
	if progress >= 1.0:
		show_acquired_interface()
		queue_free()
		return
	if progress < 0.20:
		var growth: float = progress / 0.20
		sprite.scale = sprite_base_scale * lerpf(1.0, 1.6, growth)
	else:
		var fade: float = (progress - 0.20) / 0.80
		var frame_index: int = mini(int(fade * 5.0), 4)
		sprite.frame = 20 + frame_index
		sprite.scale = sprite_base_scale
		var fade_color: Color = sprite_base_color
		fade_color.a *= 1.0 - fade
		sprite.self_modulate = fade_color


func draw_acquire_effect() -> void:
	var progress: float = clampf(acquire_time / maxf(acquire_duration, 0.01), 0.0, 1.0)
	var center: Vector2 = sprite.position
	var expansion: float = 1.0 - pow(1.0 - progress, 3.0)
	var wave_radius: float = lerpf(8.0, burst_radius, expansion)
	var wave_color: Color = active_aura_color
	wave_color.a = (1.0 - progress) * 0.85
	draw_arc(center, wave_radius, 0.0, TAU, 64, wave_color, 1.5, false)
	var second_color: Color = gold_color
	second_color.a = (1.0 - progress) * 0.4
	draw_arc(center, wave_radius * 0.75, 0.0, TAU, 48, second_color, 1.0, false)
	if progress < 0.20:
		var flash_color := Color(1.0, 0.76, 0.38) if ability_name in ["dash_upgrade", "double_jump_upgrade"] else Color(0.85, 1.0, 0.95)
		flash_color.a = (1.0 - progress / 0.20) * 0.35
		draw_circle(center, 12.0 + progress * 45.0, flash_color)
	for i in range(burst_particle_amount):
		var angle: float = i * 2.39996
		var distance: float = burst_radius * (0.5 + float(i % 7) * 0.1) * expansion
		var offset := Vector2(cos(angle), sin(angle)) * distance
		offset.y -= progress * 12.0
		var particle_position: Vector2 = (center + offset).round()
		var particle_color: Color = active_aura_color
		if i % 4 == 0:
			particle_color = gold_color
		elif i % 3 == 0:
			particle_color = Color.WHITE
		particle_color.a = 1.0 - progress
		var particle_size: float = lerpf(2.5, 0.5, progress)
		draw_rect(Rect2(particle_position, Vector2.ONE * particle_size), particle_color)


func check_already_unlocked() -> void:
	if SaveManager.is_loading:
		return
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null:
		return
	if player.has_ability(ability_name):
		collected = true
		set_deferred("monitoring", false)
		queue_free()


# =====================================
# INTERFACE DE AQUISICAO
# =====================================

func show_acquired_interface() -> void:
	var player := get_tree().get_first_node_in_group("Player") as Player
	if player == null or player.hp <= 0.0:
		return
	# A interface e filha do Player e permanece entre salas.
	var ability_ui: Node = player.get_node_or_null("AbilityAcquiredUI")
	if ability_ui == null:
		ability_ui = get_tree().get_first_node_in_group("AbilityAcquiredUI")
	if ability_ui == null or not ability_ui.has_method("show_ability"):
		push_warning("AbilityPickup: interface de aquisicao nao encontrada.")
		return
	# Abre somente depois do efeito, sem pausar a explosao.
	ability_ui.call_deferred("show_ability", ability_name)
