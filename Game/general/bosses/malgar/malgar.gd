extends "res://general/bosses/boss_base.gd"

const FIRE_WAVE_SCENE = preload(
	"res://general/bosses/malgar/projectiles/fire_wave.tscn"
)

const FIRE_EXPLOSION_SCENE = preload(
	"res://general/bosses/malgar/effects/fireExplosion/fire_explosion.tscn"
)

const PHASE_TWO_SWORD_TEXTURES = {
	&"idle": [
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/idle/idle_06.png"),
	],
	&"walk": [
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_06.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_07.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_08.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_09.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_10.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_11.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/walk/walk_12.png"),
	],
	&"attack": [
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_06.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_07.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_08.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_09.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_10.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_11.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_12.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_13.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_14.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/attack/attack_15.png"),
	],
	&"hurt": [
		preload("res://general/bosses/malgar/sprites/phase_two/hurt/hurt_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/hurt/hurt_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/hurt/hurt_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/hurt/hurt_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/hurt/hurt_05.png"),
	],
}

const INFERNAL_VISUAL_TEXTURES = {
	&"infernal_prepare": [
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_06.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_07.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/charge_08.png"),
	],
	&"infernal_dash": [
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/dash_06.png"),
	],
	&"infernal_recovery": [
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_01.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_02.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_03.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_04.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_05.png"),
		preload("res://general/bosses/malgar/sprites/phase_two/infernal/recovery_06.png"),
	],
}

const INFERNAL_SLASH_TEXTURES = [
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_01.png"),
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_02.png"),
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_03.png"),
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_04.png"),
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_05.png"),
	preload("res://general/bosses/malgar/effects/infernal_slash/slash_06.png"),
]

const FIRE_TRAIL_TEXTURES = [
	preload("res://general/bosses/malgar/effects/sword_trail/trail_01.png"),
	preload("res://general/bosses/malgar/effects/sword_trail/trail_02.png"),
	preload("res://general/bosses/malgar/effects/sword_trail/trail_03.png"),
	preload("res://general/bosses/malgar/effects/sword_trail/trail_04.png"),
	preload("res://general/bosses/malgar/effects/sword_trail/trail_05.png"),
	preload("res://general/bosses/malgar/effects/sword_trail/trail_06.png"),
]

const FIRE_TRAIL_POLYGONS = [
	[
		[Vector2(-107.72, -7.87), Vector2(-114.46, -4.79), Vector2(-134.03, -20.62), Vector2(-114.07, -26.04)],
		[Vector2(-114.07, -26.04), Vector2(-134.03, -20.62), Vector2(-145.56, -40.01), Vector2(-117.66, -43.27)],
		[Vector2(-117.66, -43.27), Vector2(-145.56, -40.01), Vector2(-149.59, -60.99), Vector2(-116.99, -60.12)],
		[Vector2(-116.99, -60.12), Vector2(-149.59, -60.99), Vector2(-145.87, -82.18), Vector2(-112.21, -76.37)],
		[Vector2(-112.21, -76.37), Vector2(-145.87, -82.18), Vector2(-134.56, -102.19), Vector2(-103.51, -91.77)],
		[Vector2(-103.51, -91.77), Vector2(-134.56, -102.19), Vector2(-116.41, -119.76), Vector2(-91.04, -106.08)],
		[Vector2(-91.04, -106.08), Vector2(-116.41, -119.76), Vector2(-92.63, -133.76), Vector2(-74.87, -119.04)],
		[Vector2(-74.87, -119.04), Vector2(-92.63, -133.76), Vector2(-64.78, -143.27), Vector2(-55.14, -130.43)],
		[Vector2(-55.14, -130.43), Vector2(-64.78, -143.27), Vector2(-34.42, -146.56), Vector2(-32.39, -141.29)],
	],
	[
		[Vector2(-109.35, -8.93), Vector2(-115.45, -6.24), Vector2(-133.18, -21.03), Vector2(-115.31, -25.86)],
		[Vector2(-115.31, -25.86), Vector2(-133.18, -21.03), Vector2(-143.88, -38.87), Vector2(-118.97, -42.01)],
		[Vector2(-118.97, -42.01), Vector2(-143.88, -38.87), Vector2(-148.16, -58.12), Vector2(-118.95, -57.9)],
		[Vector2(-118.95, -57.9), Vector2(-148.16, -58.12), Vector2(-145.77, -77.66), Vector2(-115.34, -73.34)],
		[Vector2(-115.34, -73.34), Vector2(-145.77, -77.66), Vector2(-136.82, -96.38), Vector2(-108.26, -88.16)],
		[Vector2(-108.26, -88.16), Vector2(-136.82, -96.38), Vector2(-121.81, -113.24), Vector2(-97.8, -102.15)],
		[Vector2(-97.8, -102.15), Vector2(-121.81, -113.24), Vector2(-101.62, -127.28), Vector2(-84.03, -115.12)],
		[Vector2(-84.03, -115.12), Vector2(-101.62, -127.28), Vector2(-77.41, -137.71), Vector2(-67.02, -126.88)],
		[Vector2(-67.02, -126.88), Vector2(-77.41, -137.71), Vector2(-50.11, -142.93), Vector2(-47.46, -138.39)],
	],
	[
		[Vector2(-110.95, -10.0), Vector2(-116.4, -7.7), Vector2(-132.33, -21.44), Vector2(-116.54, -25.69)],
		[Vector2(-116.54, -25.69), Vector2(-132.33, -21.44), Vector2(-142.19, -37.76), Vector2(-120.26, -40.73)],
		[Vector2(-120.26, -40.73), Vector2(-142.19, -37.76), Vector2(-146.6, -55.31), Vector2(-120.82, -55.6)],
		[Vector2(-120.82, -55.6), Vector2(-146.6, -55.31), Vector2(-145.37, -73.19), Vector2(-118.28, -70.17)],
		[Vector2(-118.28, -70.17), Vector2(-145.37, -73.19), Vector2(-138.53, -90.55), Vector2(-112.71, -84.3)],
		[Vector2(-112.71, -84.3), Vector2(-138.53, -90.55), Vector2(-126.41, -106.53), Vector2(-104.18, -97.82)],
		[Vector2(-104.18, -97.82), Vector2(-126.41, -106.53), Vector2(-109.63, -120.36), Vector2(-92.72, -110.59)],
		[Vector2(-92.72, -110.59), Vector2(-109.63, -120.36), Vector2(-89.01, -131.34), Vector2(-78.39, -122.47)],
		[Vector2(-78.39, -122.47), Vector2(-89.01, -131.34), Vector2(-65.0, -138.09), Vector2(-61.96, -134.29)],
	],
	[
		[Vector2(-112.54, -11.1), Vector2(-117.31, -9.16), Vector2(-131.48, -21.85), Vector2(-117.78, -25.52)],
		[Vector2(-117.78, -25.52), Vector2(-131.48, -21.85), Vector2(-140.48, -36.68), Vector2(-121.52, -39.42)],
		[Vector2(-121.52, -39.42), Vector2(-140.48, -36.68), Vector2(-144.93, -52.55), Vector2(-122.59, -53.24)],
		[Vector2(-122.59, -53.24), Vector2(-144.93, -52.55), Vector2(-144.66, -68.79), Vector2(-121.02, -66.86)],
		[Vector2(-121.02, -66.86), Vector2(-144.66, -68.79), Vector2(-139.68, -84.72), Vector2(-116.85, -80.19)],
		[Vector2(-116.85, -80.19), Vector2(-139.68, -84.72), Vector2(-130.19, -99.68), Vector2(-110.13, -93.1)],
		[Vector2(-110.13, -93.1), Vector2(-130.19, -99.68), Vector2(-116.6, -113.05), Vector2(-100.86, -105.48)],
		[Vector2(-100.86, -105.48), Vector2(-116.6, -113.05), Vector2(-99.47, -124.24), Vector2(-89.1, -117.23)],
		[Vector2(-89.1, -117.23), Vector2(-99.47, -124.24), Vector2(-78.87, -132.11), Vector2(-75.66, -129.05)],
	],
	[
	],
	[
	],
]

enum State {
	IDLE,
	WALK,
	ATTACK,
	RECOVERY,
	HURT,
	EXPLOSION,
	COMBO_GAP,
	PRESSURE,
	SPACE_FOR_WAVE,
	PHASE_TRANSITION,
	INFERNAL_WINDUP,
	INFERNAL_DASH
}

enum AttackType {
	SLASH,
	FIRE_WAVE,
	FIRE_EXPLOSION,
	DOUBLE_SLASH,
	INFERNAL_DASH
}

# ==========================================
# MOVIMENTACAO
# ==========================================

@export_category("Movement")
@export var walk_speed: float = 100.0
@export var phase_two_walk_speed: float = 115.0
@export var gravity: float = 980.0

@export var walk_animation_speed: float = 1.10
@export var phase_two_walk_animation_speed: float = 1.25

# ==========================================
# INTELIGENCIA ARTIFICIAL
# ==========================================

@export_category("Combat Balance V3")
# Perfil Balanceado aplica os valores recomendados em runtime, inclusive
# quando a cena possui overrides antigos. Personalizado respeita o Inspector.
@export_enum("Personalizado", "Balanceado") var ai_balance_profile: int = 1
@export var ai_decision_debug: bool = false
@export_range(0.0, 3.0, 0.05) var ai_special_interval: float = 1.20
@export_range(0.0, 12.0, 0.5) var ai_variation: float = 4.0
@export var ai_avoid_ledges: bool = true
# Mantido para compatibilidade com cenas antigas; nao limita mais o contato.
@export var ai_contact_only_moving: bool = false

@export_category("Combat AI")
@export var pressure_duration: float = 0.45
@export var phase_two_pressure_duration: float = 0.35

@export var pressure_stop_distance: float = 44.0

@export var tactical_retreat_speed: float = 85.0
@export var tactical_retreat_duration: float = 0.50
@export var tactical_retreat_cooldown: float = 2.50

@export var ranged_preference_distance: float = 150.0
@export var max_chase_before_wave: float = 1.0

# ==========================================
# VELOCIDADE DOS ATAQUES
# ==========================================

@export_category("Attack Timing")
@export var attack_speed: float = 1.18
@export var phase_two_attack_speed: float = 1.30

@export var minimum_slash_windup: float = 0.55
@export var phase_two_minimum_windup: float = 0.50
@export var minimum_wave_windup: float = 0.60

@export var attack_tail_multiplier: float = 1.25

# ==========================================
# CORTE PESADO
# ==========================================

@export_category("Heavy Slash")
@export var slash_damage: float = 3.0
@export var slash_range: float = 76.0
@export var slash_vertical_range: float = 55.0

@export var slash_recovery: float = 0.30
@export var phase_two_slash_recovery: float = 0.24

@export var hit_start_frame: int = 9
@export var hit_end_frame: int = 11

@export var hitbox_offset: float = 55.0

# ==========================================
# ONDA DE FOGO
# ==========================================

@export_category("Phase Two Sword Trail")
@export var fire_trail_enabled: bool = true
@export var fire_trail_damage: float = 2.0
@export_range(8.0, 30.0, 1.0) var fire_trail_fps: float = 15.0
@export_range(0.5, 1.5, 0.05) var fire_trail_scale: float = 1.0

@export_category("Fire Wave")
@export var wave_damage: float = 2.0
@export var wave_speed: float = 175.0
@export var wave_distance: float = 260.0

@export var wave_attack_range: float = 240.0
@export var wave_min_range: float = 70.0
@export var wave_spawn_offset: float = 36.0

@export var wave_recovery: float = 0.38
@export var wave_cooldown: float = 2.70

@export_flags_2d_physics var wave_world_mask: int = 3

# ==========================================
# EXPLOSAO
# ==========================================

@export_category("Fire Explosion")
@export var explosion_damage: float = 4.0
@export var explosion_range: float = 96.0

@export var explosion_windup: float = 1.10
@export var explosion_active_duration: float = 0.40
@export var explosion_fade_duration: float = 0.28

@export var explosion_recovery: float = 0.78
@export var explosion_cooldown: float = 7.20

@export_range(0.0, 1.0, 0.05)
var explosion_phase_threshold: float = 0.50

# ==========================================
# COMBO DUPLO
# ==========================================

@export_category("Phase Transition")
@export_range(1.0, 12.0, 0.1) var phase_transition_duration: float = 3.57
@export_range(0.1, 10.0, 0.05) var phase_transition_burst_time: float = 2.65
# Propriedade legada: nao cria mais uma janela sem contato na transformacao.
@export_range(0.0, 2.0, 0.05) var phase_transition_touch_grace: float = 0.0

@export_category("Transformation Damage")
@export var phase_burst_damage: float = 4.0
@export_range(40.0, 220.0, 1.0) var phase_burst_radius: float = 135.0
@export var phase_burst_offset: Vector2 = Vector2(0, -37)
@export_range(0.0, 0.3, 0.01) var phase_burst_damage_delay: float = 0.10
@export_range(0.15, 0.6, 0.01) var phase_burst_damage_end: float = 0.48

@export_category("Double Slash")
@export var combo_enabled: bool = true

@export var combo_range: float = 110.0
@export var combo_approach_range: float = 150.0
@export var combo_debug: bool = false
# Temporario: prioriza o combo sempre que estiver pronto, sem ignorar a distancia.
@export var combo_test_mode: bool = false

@export var combo_first_damage: float = 2.0
@export var combo_second_damage: float = 3.0

@export var combo_first_speed: float = 1.20
@export var combo_second_speed: float = 1.38

@export var combo_minimum_windup: float = 0.50

@export var combo_gap: float = 0.22
@export var combo_recovery: float = 0.48
@export var combo_cooldown: float = 5.20

@export var combo_lunge_speed: float = 65.0
@export var combo_lunge_duration: float = 0.16

# ==========================================
# DANO POR CONTATO
# ==========================================

@export_category("Infernal Dash")
@export var infernal_dash_enabled: bool = true
@export var infernal_dash_test_mode: bool = false
@export var infernal_dash_debug: bool = false
@export_range(0.3, 2.0, 0.05) var infernal_windup: float = 1.10
@export_range(100.0, 700.0, 10.0) var infernal_speed: float = 320.0
@export_range(50.0, 400.0, 5.0) var infernal_max_distance: float = 240.0
@export var infernal_min_range: float = 95.0
@export var infernal_max_range: float = 265.0
@export var infernal_stop_distance: float = 26.0
@export var infernal_dash_damage: float = 3.0
@export var infernal_final_damage: float = 4.0
@export var infernal_final_speed: float = 1.05
@export var infernal_recovery: float = 1.10
@export var infernal_cooldown: float = 8.0
@export var infernal_initial_delay: float = 3.0
@export var infernal_afterimages: bool = false
@export var infernal_warning_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var infernal_warning_opacity: float = 0.9
@export var infernal_warning_sound: AudioStream = preload("res://general/bosses/malgar/audio/05_acumulo_energia_1100ms.wav")

@export_category("Contact Damage")
@export var touch_damage: float = 1.0

@export var touch_area_width: float = 30.0
@export var touch_area_height: float = 64.0

@export var touch_damage_interval: float = 0.90

# ==========================================
# RESISTENCIA A INTERRUPCOES
# ==========================================

@export_category("Hurt Resistance")
@export var hurt_cooldown: float = 1.15
@export var hurt_animation_speed: float = 1.40
@export var hurt_recovery: float = 0.10

# ==========================================
# REFERENCIAS
# ==========================================

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

@onready var attack_area: AttackArea = $AttackArea

@onready var attack_shape: CollisionShape2D = (
	$AttackArea/CollisionShape2D
)

# ==========================================
# VARIAVEIS INTERNAS
# ==========================================

var state: State = State.IDLE

# A segunda fase so libera a IA depois da cinematica.
var phase_one_sprite_frames: SpriteFrames
var phase_two_sprite_frames: SpriteFrames

var phase_two_completed: bool = false
var phase_transition_pending: bool = false
var phase_transition_elapsed: float = 0.0
var phase_burst_attack: AttackArea
var phase_burst_shape: CircleShape2D
var phase_burst_has_hit: bool = false

# Historico de escolhas, independente dos frames de cada ataque.
var ai_attack_serial: int = 0
var ai_last_used: Dictionary = {}
var ai_repeat_count: int = 0
var ai_special_lock_left: float = 0.0
var ai_retreat_requested: bool = false

var current_attack: AttackType = AttackType.SLASH
var last_attack: AttackType = AttackType.FIRE_WAVE

var next_basic_attack: AttackType = AttackType.SLASH
var next_special_attack: AttackType = AttackType.FIRE_EXPLOSION

var facing: float = -1.0

var recovery_left: float = 0.0
var pressure_left: float = 0.0
var pursuit_elapsed: float = 0.0

var retreat_left: float = 0.0
var retreat_direction: float = 0.0
var retreat_cooldown_left: float = 0.0

var wave_cooldown_left: float = 0.0
var explosion_cooldown_left: float = 0.0
var combo_cooldown_left: float = 0.0
var hurt_cooldown_left: float = 0.0
var touch_cooldown_left: float = 0.0

var combo_attempts: int = 0
var combo_debug_left: float = 0.0
var combo_step: int = 0
var combo_gap_left: float = 0.0
var combo_lunge_left: float = 0.0

var wave_spawned: bool = false
var tail_accelerated: bool = false

var fire_trail_visual: Sprite2D
var fire_trail_attack: AttackArea
var fire_trail_shapes: Array = []
var fire_trail_mirrored_shapes: Array = []
var fire_trail_spawned: bool = false
var fire_trail_elapsed: float = -1.0
var fire_trail_origin: Vector2 = Vector2.ZERO
var fire_trail_facing: float = -1.0
var fire_trail_infernal: bool = false

var infernal_cooldown_left: float = 0.0
var infernal_windup_left: float = 0.0
var infernal_direction: float = -1.0
var infernal_distance_left: float = 0.0
var infernal_step_start: Vector2 = Vector2.ZERO
var infernal_step_pending: bool = false
var infernal_has_hit: bool = false
var infernal_attack_area: AttackArea
var infernal_shape: RectangleShape2D
var infernal_ghosts: Array[Sprite2D] = []
var infernal_ghost_timer: float = 0.0
var infernal_warning: Line2D
var infernal_warning_core: Line2D
var infernal_charge_player: AudioStreamPlayer2D

var sword_live: bool = false
var sword_has_hit: bool = false

var active_waves: Array[Node2D] = []
var active_explosion

var touch_attack_area: AttackArea
var touch_collision_shape: CollisionShape2D


# ==========================================
# INICIALIZACAO
# ==========================================

func _ready() -> void:
	_apply_ai_balance_profile()
	# Slightly faster attacks only; preserve health, damage and recovery windows.
	attack_speed *= 1.13
	phase_two_attack_speed *= 1.13
	minimum_slash_windup /= 1.13
	phase_two_minimum_windup /= 1.13
	minimum_wave_windup /= 1.13
	combo_first_speed *= 1.13
	combo_second_speed *= 1.13
	combo_minimum_windup /= 1.13
	infernal_windup /= 1.13
	infernal_speed *= 1.10
	infernal_final_speed *= 1.13
	explosion_windup /= 1.10
	super._ready()

	attack_area.damage = slash_damage

	_disconnect_default_attack_handler(attack_area)

	attack_area.area_entered.connect(
		_on_sword_hit
	)

	sprite.frame_changed.connect(
		_on_frame_changed
	)

	sprite.animation_finished.connect(
		_on_animation_finished
	)

	_create_touch_attack_area()
	_create_phase_burst_attack()
	_create_fire_trail()
	_create_infernal_attack()
	_prepare_phase_two_sprite_frames()

	# Mostra os valores efetivos da instancia, inclusive overrides do Inspector.
	if combo_debug or combo_test_mode:
		print("Malgar [combo v2]: enabled=", combo_enabled,
			" range=", combo_range, " approach=", combo_approach_range,
			" test=", combo_test_mode, " cooldown=", combo_cooldown)
	_set_facing(-1.0)
	_play_idle()


# ==========================================
# APARENCIA DA ESPADA NA FASE 2
# ==========================================

func _prepare_phase_two_sprite_frames() -> void:
	phase_one_sprite_frames = sprite.sprite_frames
	if phase_one_sprite_frames == null:
		push_warning("Malgar: SpriteFrames original ausente.")
		return

	# Confere a estrutura antes de trocar qualquer textura.
	for animation_name in PHASE_TWO_SWORD_TEXTURES:
		var textures: Array = PHASE_TWO_SWORD_TEXTURES[animation_name]
		if not phase_one_sprite_frames.has_animation(animation_name):
			push_warning("Malgar: animacao ausente: %s" % animation_name)
			return
		if phase_one_sprite_frames.get_frame_count(animation_name) != textures.size():
			push_warning("Malgar: numero de frames diferente em %s. Mantendo arte original." % animation_name)
			return

	var new_frames := phase_one_sprite_frames.duplicate() as SpriteFrames
	if new_frames == null:
		return

	# Preserva FPS, loop, nome, ordem e duracao individual dos frames.
	# A cinematica e a morte permanecem como no recurso original.
	for animation_name in PHASE_TWO_SWORD_TEXTURES:
		var textures: Array = PHASE_TWO_SWORD_TEXTURES[animation_name]
		for i in range(textures.size()):
			var texture: Texture2D = textures[i]
			var duration: float = phase_one_sprite_frames.get_frame_duration(animation_name, i)
			new_frames.set_frame(animation_name, i, texture, duration)

	# Animacoes exclusivas, usando a mesma resolucao e ancora do boss.
	for anim in INFERNAL_VISUAL_TEXTURES:
		if new_frames.has_animation(anim):
			new_frames.remove_animation(anim)
		new_frames.add_animation(anim)
		new_frames.set_animation_loop(anim, anim == &"infernal_dash")
		new_frames.set_animation_speed(anim, 12.0 if anim == &"infernal_dash" else 10.0)
		for texture in INFERNAL_VISUAL_TEXTURES[anim]:
			new_frames.add_frame(anim, texture)

	phase_two_sprite_frames = new_frames


func _set_phase_two_sprite_art(enabled: bool) -> void:
	var wanted: SpriteFrames = phase_two_sprite_frames if enabled else phase_one_sprite_frames
	if wanted == null or sprite.sprite_frames == wanted:
		return

	# Chamado apenas na saida da cinematica ou no reset, nunca durante ataques.
	# O chamador reinicia idle imediatamente depois.
	sprite.stop()
	sprite.sprite_frames = wanted


# ==========================================
# LOOP PRINCIPAL
# ==========================================

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	var combat_active := update_boss(delta)

	if is_queued_for_deletion():
		_clear_infernal()
		_clear_fire_trail()
		_clear_waves()
		_clear_explosion()
		_disable_touch_damage()
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		_clear_infernal()
		_clear_fire_trail()

		if state != State.IDLE or phase_transition_pending:
			reset_pattern()

		_disable_touch_damage()
		_clear_waves()
		_clear_explosion()

		return

	# O intervalo corporal continua contando inclusive durante a transformacao.
	touch_cooldown_left = maxf(0.0, touch_cooldown_left - delta)
	_apply_gravity(delta)

	if not combat_active:
		_clear_infernal()
		_clear_fire_trail()

		if state != State.IDLE:
			reset_pattern()

		velocity.x = 0.0

		move_and_slide()
		_update_touch_damage()
		return

	# Inicia fora do callback de colisao, antes de qualquer novo ataque.
	if not phase_two_completed and _phase_threshold_reached():
		if state != State.PHASE_TRANSITION:
			_begin_phase_transition()

	if state == State.PHASE_TRANSITION:
		_update_phase_transition(delta)
		move_and_slide()
		_update_phase_burst_damage()
		_update_touch_damage()
		return

	_update_cooldowns(delta)

	match state:

		State.IDLE, State.WALK:
			_update_movement(delta)

		State.ATTACK:
			_update_attack_movement(delta)

		State.RECOVERY:
			_update_recovery(delta)

		State.HURT:
			velocity.x = 0.0

		State.EXPLOSION:
			_update_explosion(delta)

		State.COMBO_GAP:
			_update_combo_gap(delta)

		State.PRESSURE:
			_update_pressure(delta)

		State.SPACE_FOR_WAVE:
			_update_wave_spacing(delta)

		State.INFERNAL_WINDUP:
			_update_infernal_windup(delta)

		State.INFERNAL_DASH:
			_update_infernal_dash(delta)

	move_and_slide()

	var dash_step_this_tick: bool = infernal_step_pending
	if dash_step_this_tick:
		_finish_infernal_step()
	_update_infernal_ghosts(delta)


	if sword_live and not sword_has_hit:

		for area in attack_area.get_overlapping_areas():

			_on_sword_hit(area)

			if sword_has_hit:
				break

	_update_fire_trail(delta)

	# A investida usa seu proprio dano corporal, nunca o contato passivo
	# no mesmo passo. Todos os outros estados permitem contato.
	if state == State.INFERNAL_DASH:
		if not dash_step_this_tick:
			_check_infernal_hit(global_position, global_position, false)
	elif not dash_step_this_tick:
		_update_touch_damage()


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0

	velocity.y += gravity * delta


func _update_cooldowns(delta: float) -> void:
	ai_special_lock_left = maxf(0.0, ai_special_lock_left - delta)
	infernal_cooldown_left = maxf(0.0, infernal_cooldown_left - delta)
	wave_cooldown_left = maxf(
		0.0, wave_cooldown_left - delta
	)

	explosion_cooldown_left = maxf(
		0.0, explosion_cooldown_left - delta
	)

	combo_cooldown_left = maxf(
		0.0, combo_cooldown_left - delta
	)

	hurt_cooldown_left = maxf(
		0.0, hurt_cooldown_left - delta
	)

	retreat_cooldown_left = maxf(
		0.0, retreat_cooldown_left - delta
	)



# ==========================================
# FASES DO BOSS
# ==========================================

func _is_second_phase() -> bool:
	return phase_two_completed


func _phase_threshold_reached() -> bool:
	return explosion_phase_threshold > 0.0 and hp <= max_hp * explosion_phase_threshold


func get_phase_transition_duration() -> float:
	return maxf(1.0, phase_transition_duration)


func get_phase_burst_time() -> float:
	return clampf(phase_transition_burst_time, 0.1, get_phase_transition_duration() - 0.5)


func _begin_phase_transition() -> void:
	_clear_infernal()
	state = State.PHASE_TRANSITION
	phase_transition_pending = false
	phase_transition_elapsed = 0.0
	phase_burst_has_hit = false
	if is_instance_valid(phase_burst_attack):
		phase_burst_attack.activation_id += 1
		phase_burst_attack.damage = phase_burst_damage
	velocity.x = 0.0
	flash_time = 0.0
	sprite.self_modulate = Color.WHITE

	_clear_fire_trail()
	# Nenhum ataque anterior pode continuar durante a cena.
	_disable_attack()
	_disable_touch_damage()
	_clear_waves()
	_clear_explosion()
	wave_spawned = false
	sword_has_hit = false
	combo_step = 0
	combo_lunge_left = 0.0
	combo_gap_left = 0.0

	# A guarda em _on_damage_taken tambem protege antes do deferred.
	damage_area.set_deferred("monitorable", false)

	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("phase_transition"):
		if sprite.sprite_frames.get_frame_count("phase_transition") > 0:
			sprite.stop()
			sprite.animation = &"phase_transition"
			sprite.set_frame_and_progress(0, 0.0)
			return

	push_warning("Malgar: animacao phase_transition ausente ou vazia.")
	_play_idle()


func _update_phase_transition(delta: float) -> void:
	velocity.x = 0.0
	phase_transition_elapsed = minf(phase_transition_elapsed + delta, get_phase_transition_duration())

	var duration: float = get_phase_transition_duration()
	var impact_time: float = get_phase_burst_time()
	var settle_time: float = minf(duration, impact_time + 0.80)

	# Os frames originais sao usados como poses, sem reproduzir a morte inteira.
	if sprite.animation == &"phase_transition":
		var count: int = sprite.sprite_frames.get_frame_count("phase_transition")
		if count > 0:
			var windup_last: int = mini(6, count - 1)
			var frame_index: int
			if phase_transition_elapsed < impact_time:
				var progress: float = clampf(phase_transition_elapsed / impact_time, 0.0, 1.0)
				frame_index = mini(windup_last, int(pow(progress, 1.15) * float(windup_last + 1)))
			else:
				var reveal: float = clampf((phase_transition_elapsed - impact_time) / maxf(0.05, minf(0.45, settle_time - impact_time)), 0.0, 1.0)
				frame_index = mini(count - 1, windup_last + int(reveal * float(count - windup_last)))
			if sprite.frame != frame_index:
				sprite.set_frame_and_progress(frame_index, 0.0)

	if phase_transition_elapsed >= settle_time and sprite.animation == &"phase_transition":
		_set_phase_two_sprite_art(true)
		_play_idle()

	if phase_transition_elapsed >= duration:
		_finish_phase_transition()


# A hitbox cresce com os frames da VFX2, em coordenadas do mundo.
# A consulta ocorre na fisica; a area auxiliar apenas carrega o dano.
func _create_phase_burst_attack() -> void:
	phase_burst_attack = AttackArea.new()
	phase_burst_attack.name = "PhaseBurstAttack"
	phase_burst_attack.damage = phase_burst_damage
	phase_burst_attack.collision_layer = 0
	phase_burst_attack.collision_mask = 0
	phase_burst_attack.monitoring = false
	phase_burst_attack.monitorable = false
	phase_burst_attack.position = phase_burst_offset
	phase_burst_shape = CircleShape2D.new()
	# Shape desativada: nao ha sinais de colisao nem dano duplicado.
	var shape_node := CollisionShape2D.new()
	shape_node.shape = phase_burst_shape
	shape_node.disabled = true
	phase_burst_attack.add_child(shape_node)
	add_child(phase_burst_attack)
	_disconnect_default_attack_handler(phase_burst_attack)
	phase_burst_attack.hide()


func _update_phase_burst_damage() -> void:
	if state != State.PHASE_TRANSITION or phase_burst_has_hit:
		return
	if phase_burst_damage <= 0.0 or not is_instance_valid(phase_burst_attack):
		return
	if not is_instance_valid(target) or target.hp <= 0.0:
		return
	if SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var elapsed: float = phase_transition_elapsed - get_phase_burst_time()
	var start: float = phase_burst_damage_delay
	var end: float = maxf(start + 0.02, phase_burst_damage_end)
	if elapsed < start or elapsed > end:
		return
	# Atinge o alcance maximo quando as chamas principais se expandem.
	var expansion: float = clampf((elapsed - start) / maxf(0.02, end - start - 0.10), 0.0, 1.0)
	phase_burst_shape.radius = maxf(1.0, phase_burst_radius * lerpf(0.50, 1.0, expansion))
	phase_burst_attack.position = phase_burst_offset
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = phase_burst_shape
	query.transform = Transform2D(0.0, phase_burst_attack.global_position)
	query.collision_mask = attack_area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var player_damage_area := result.get("collider") as DamageArea
		if player_damage_area == null:
			continue
		if not target.is_ancestor_of(player_damage_area):
			continue
		# Consome uma unica tentativa por transformacao, como o corte.
		# DamageArea continua responsavel pela invulnerabilidade do jogador.
		phase_burst_has_hit = true
		phase_burst_attack.damage = phase_burst_damage
		touch_cooldown_left = maxf(touch_cooldown_left, 0.30)
		player_damage_area.take_damage(phase_burst_attack)
		break


func _finish_phase_transition() -> void:
	infernal_cooldown_left = maxf(0.0, infernal_initial_delay)
	# Cada fase possui seu proprio historico, sem carregar prioridades antigas.
	_reset_ai_history()
	next_special_attack = AttackType.DOUBLE_SLASH
	combo_attempts = 0
	combo_cooldown_left = 0.0
	combo_debug_left = 0.0
	phase_two_completed = true
	if combo_debug or combo_test_mode:
		print("Malgar [combo v2]: fase 2 iniciada; primeiro combo prioritario")
	phase_transition_pending = false
	_set_phase_two_sprite_art(true)
	damage_area.set_deferred("monitorable", true)
	_begin_recovery(0.12)



func _get_walk_speed() -> float:
	if _is_second_phase():
		return phase_two_walk_speed

	return walk_speed


func _get_attack_speed() -> float:
	if _is_second_phase():
		return phase_two_attack_speed

	return attack_speed


func _get_slash_recovery() -> float:
	if _is_second_phase():
		return phase_two_slash_recovery

	return slash_recovery


func _get_pressure_duration() -> float:
	if _is_second_phase():
		return phase_two_pressure_duration

	return pressure_duration


func _get_minimum_windup() -> float:
	if _is_second_phase():
		return phase_two_minimum_windup

	return minimum_slash_windup


# ==========================================
# DECISAO PRINCIPAL DA IA
# ==========================================

# O perfil nao altera dano, alcance visual, hitboxes, audio, sprites,
# HP, transformacao ou a animacao refinada da investida.
func _apply_ai_balance_profile() -> void:
	if ai_balance_profile != 1:
		return
	walk_speed = 105.0
	phase_two_walk_speed = 130.0
	pressure_duration = 0.50
	phase_two_pressure_duration = 0.30
	attack_speed = 1.18
	phase_two_attack_speed = 1.34
	minimum_slash_windup = 0.60
	phase_two_minimum_windup = 0.52
	minimum_wave_windup = 0.65
	slash_recovery = 0.45
	phase_two_slash_recovery = 0.34
	wave_recovery = 0.45
	wave_cooldown = 3.20
	explosion_recovery = 0.85
	explosion_cooldown = 7.50
	combo_range = 110.0
	combo_cooldown = 5.80
	combo_recovery = 0.65
	combo_gap = 0.24
	infernal_cooldown = 8.50
	if ai_decision_debug:
		print("Malgar [IA V3]: perfil Balanceado aplicado")


func _reset_ai_history() -> void:
	ai_attack_serial = 0
	ai_last_used.clear()
	ai_repeat_count = 0
	ai_special_lock_left = 0.0
	ai_retreat_requested = false


func _ai_is_special(attack_type: AttackType) -> bool:
	return attack_type == AttackType.DOUBLE_SLASH or attack_type == AttackType.FIRE_EXPLOSION or attack_type == AttackType.INFERNAL_DASH


func _ai_attack_score(attack_type: AttackType, base_score: float) -> float:
	var score: float = base_score
	# O tempo sem usar um ataque aumenta sua prioridade, mas nunca ignora alcance.
	var age: int = ai_attack_serial - int(ai_last_used.get(attack_type, -4))
	score += float(clampi(age, 0, 5)) * 7.0
	if ai_attack_serial > 0 and attack_type == last_attack:
		score -= 30.0 + float(ai_repeat_count) * 8.0
	if ai_attack_serial > 0 and _ai_is_special(last_attack) and _ai_is_special(attack_type):
		score -= 32.0
	return score + randf_range(-ai_variation, ai_variation)


func _ai_commit_attack(attack_type: AttackType, distance_x: float) -> void:
	if ai_attack_serial > 0 and attack_type == last_attack:
		ai_repeat_count += 1
	else:
		ai_repeat_count = 1
	ai_attack_serial += 1
	ai_last_used[attack_type] = ai_attack_serial
	ai_retreat_requested = false
	if ai_decision_debug:
		print("Malgar [IA V3]: fase=", 2 if _is_second_phase() else 1,
			" ataque=", AttackType.keys()[attack_type], " dx=", snappedf(distance_x, 0.1),
			" repeticoes=", ai_repeat_count)
	match attack_type:
		AttackType.DOUBLE_SLASH:
			_start_combo()
		AttackType.FIRE_EXPLOSION:
			_start_explosion()
		AttackType.INFERNAL_DASH:
			_start_infernal_dash(distance_x)
		_:
			_start_attack(attack_type)


func _update_movement(delta: float) -> void:
	if not is_instance_valid(target):
		velocity.x = 0.0
		state = State.IDLE
		_play_idle()
		return

	pursuit_elapsed += delta
	var difference: Vector2 = target.global_position - global_position
	var distance_x: float = absf(difference.x)
	var distance_y: float = absf(difference.y)
	if distance_x > 3.0:
		_set_facing(signf(difference.x))

	var grounded: bool = is_on_floor()
	var vertical_ok: bool = distance_y <= slash_vertical_range
	var clear_path: bool = grounded and vertical_ok and _has_clear_path()
	var can_attack: bool = grounded and vertical_ok and clear_path
	var phase_two: bool = _is_second_phase()
	var specials_ready: bool = ai_special_lock_left <= 0.0

	var can_use_slash: bool = can_attack and distance_x <= slash_range
	# A onda percorre o chao: nao desperdice o golpe contra um salto alto.
	var can_use_wave: bool = can_attack and distance_y <= 38.0 and wave_cooldown_left <= 0.0 and distance_x >= wave_min_range and distance_x <= wave_attack_range
	var can_use_explosion: bool = can_attack and phase_two and specials_ready and explosion_cooldown_left <= 0.0 and distance_x <= explosion_range
	var effective_combo_range: float = maxf(combo_range, slash_range)
	var combo_ready: bool = phase_two and combo_enabled and specials_ready and combo_cooldown_left <= 0.0
	var can_use_combo: bool = can_attack and combo_ready and distance_x <= effective_combo_range
	var can_use_infernal: bool = can_attack and phase_two and specials_ready and infernal_dash_enabled and infernal_cooldown_left <= 0.0 and distance_x >= infernal_min_range and distance_x <= infernal_max_range and sprite.sprite_frames.has_animation(&"infernal_dash") and sprite.sprite_frames.has_animation(&"infernal_prepare")
	if can_use_infernal and ai_avoid_ledges:
		can_use_infernal = _ai_ground_ahead(facing, maxf(0.0, distance_x - infernal_stop_distance))

	# Modos de teste continuam disponiveis, respeitando a seguranca do ataque.
	if combo_test_mode and can_use_combo:
		_ai_commit_attack(AttackType.DOUBLE_SLASH, distance_x)
		return
	if infernal_dash_test_mode and not combo_test_mode and can_use_infernal:
		_ai_commit_attack(AttackType.INFERNAL_DASH, distance_x)
		return
	if combo_test_mode and can_attack and combo_ready and distance_x > effective_combo_range and distance_x <= maxf(combo_approach_range, effective_combo_range):
		_move_towards_player(pressure_stop_distance)
		return

	# Mantem diagnostico do combo sem inundar a saida a cada frame.
	if phase_two and (combo_debug or combo_test_mode):
		combo_debug_left = maxf(0.0, combo_debug_left - delta)
		if combo_debug_left <= 0.0:
			combo_debug_left = 1.0
			print("Malgar [IA V3]: combo elegivel=", can_use_combo, " dx=", snappedf(distance_x, 0.1),
				" chao=", grounded, " caminho=", clear_path, " recarga=", snappedf(combo_cooldown_left, 0.1))

	# Recuo curto e intencional: so quando o jogador pressiona de perto,
	# a onda esta pronta, e o boss ja repetiu o corte basico.
	if can_use_slash and not can_use_combo and not can_use_explosion and distance_y <= 38.0 and distance_x < wave_min_range and wave_cooldown_left <= 0.0 and retreat_cooldown_left <= 0.0 and ai_repeat_count >= 2 and last_attack == AttackType.SLASH and not ai_retreat_requested:
		if _ai_ground_ahead(-facing, minf(tactical_retreat_speed * tactical_retreat_duration, maxf(0.0, wave_min_range + 5.0 - distance_x))):
			ai_retreat_requested = true
			_begin_wave_spacing()
			return

	# Candidatos elegiveis: pesos de distancia + historico + variacao limitada.
	var candidates: Array[AttackType] = []
	var scores: Array[float] = []
	if can_use_slash:
		candidates.append(AttackType.SLASH)
		scores.append(_ai_attack_score(AttackType.SLASH, lerpf(76.0, 54.0, clampf(distance_x / maxf(1.0, slash_range), 0.0, 1.0))))
	if can_use_wave:
		candidates.append(AttackType.FIRE_WAVE)
		var wave_weight: float = lerpf(51.0, 79.0, clampf((distance_x - wave_min_range) / maxf(1.0, wave_attack_range - wave_min_range), 0.0, 1.0))
		if ai_retreat_requested:
			wave_weight += 30.0
		scores.append(_ai_attack_score(AttackType.FIRE_WAVE, wave_weight))
	if can_use_explosion:
		candidates.append(AttackType.FIRE_EXPLOSION)
		scores.append(_ai_attack_score(AttackType.FIRE_EXPLOSION, lerpf(83.0, 60.0, clampf(distance_x / maxf(1.0, explosion_range), 0.0, 1.0))))
	if can_use_combo:
		candidates.append(AttackType.DOUBLE_SLASH)
		scores.append(_ai_attack_score(AttackType.DOUBLE_SLASH, 74.0 + (18.0 if combo_attempts == 0 else 0.0)))
	if can_use_infernal:
		candidates.append(AttackType.INFERNAL_DASH)
		var dash_weight: float = lerpf(65.0, 87.0, clampf((distance_x - infernal_min_range) / maxf(1.0, infernal_max_range - infernal_min_range), 0.0, 1.0))
		scores.append(_ai_attack_score(AttackType.INFERNAL_DASH, dash_weight))

	if not candidates.is_empty():
		var best_index: int = 0
		for i in range(1, candidates.size()):
			if scores[i] > scores[best_index]:
				best_index = i
		_ai_commit_attack(candidates[best_index], distance_x)
		return

	# Sem ataque adequado: caminha, nao tenta atingir atraves de paredes.
	_move_towards_player(pressure_stop_distance)


# Verifica a continuidade do piso antes de recuar, avancar ou investir.
# A verificacao usa a mesma mascara de mundo dos ataques. Se a origem
# nao encontra o piso atual, preserva o comportamento do mapa existente.
func _ai_ground_ahead(direction: float, distance: float) -> bool:
	if not ai_avoid_ledges or not is_on_floor() or wave_world_mask == 0 or distance <= 0.0:
		return true
	if not _ai_ground_at(global_position.x):
		return true
	var steps: int = maxi(1, ceili(distance / 16.0))
	for i in range(1, steps + 1):
		var x: float = global_position.x + direction * distance * float(i) / float(steps)
		if not _ai_ground_at(x):
			return false
	return true


func _ai_ground_at(x: float) -> bool:
	var query := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 16.0), Vector2(x, global_position.y + 28.0), wave_world_mask)
	var excluded: Array[RID] = [get_rid()]
	if is_instance_valid(target):
		excluded.append(target.get_rid())
	query.exclude = excluded
	var result: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return false
	var normal: Vector2 = result.get("normal", Vector2.ZERO)
	return normal.y < -0.35


# ==========================================
# VERIFICACAO DE PAREDES
# ==========================================

func _has_clear_path() -> bool:
	if wave_world_mask == 0:
		return true

	if not is_instance_valid(target):
		return false

	var ray_start := global_position + Vector2(
		0.0, -24.0
	)

	var ray_end := target.global_position + Vector2(
		0.0, -24.0
	)

	if ray_start.distance_to(ray_end) <= 1.0:
		return true

	var query := PhysicsRayQueryParameters2D.create(
		ray_start,
		ray_end,
		wave_world_mask
	)

	query.exclude = [
		get_rid(),
		target.get_rid()
	]

	var result := (
		get_world_2d()
		.direct_space_state
		.intersect_ray(query)
	)

	return result.is_empty()


# ==========================================
# MOVIMENTACAO E ANIMACOES
# ==========================================

func _move_towards_player(
	stop_distance: float
) -> void:

	if not is_instance_valid(target):
		velocity.x = 0.0
		_play_idle()
		return

	var difference_x: float = (
		target.global_position.x - global_position.x
	)

	if absf(difference_x) <= stop_distance:

		velocity.x = 0.0
		_play_idle()

		return

	var move_direction: float = signf(difference_x)

	_set_facing(move_direction)
	if not _ai_ground_ahead(move_direction, maxf(12.0, _get_walk_speed() * 0.12)):
		velocity.x = 0.0
		_play_idle()
		return

	velocity.x = move_direction * _get_walk_speed()

	if state == State.IDLE or state == State.WALK:
		state = State.WALK

	_play_walk()


func _set_facing(direction: float) -> void:
	if direction == 0.0:
		return

	facing = signf(direction)

	sprite.flip_h = facing > 0.0

	attack_shape.position.x = (
		hitbox_offset * facing
	)


func _play_idle() -> void:
	sprite.speed_scale = 1.0

	sprite.play("idle")


func _play_walk() -> void:
	if _is_second_phase():

		sprite.speed_scale = (
			phase_two_walk_animation_speed
		)

	else:

		sprite.speed_scale = walk_animation_speed

	sprite.play("walk")


# ==========================================
# PRESSAO ENTRE ATAQUES
# ==========================================

func _begin_pressure() -> void:
	state = State.PRESSURE

	pressure_left = _get_pressure_duration()

	velocity.x = 0.0


func _update_pressure(delta: float) -> void:
	pressure_left = maxf(
		0.0, pressure_left - delta
	)

	pursuit_elapsed += delta

	# Volta a perseguir o jogador
	# em vez de iniciar outro golpe
	# imediatamente.
	_move_towards_player(pressure_stop_distance)

	if pressure_left <= 0.0:

		state = State.IDLE


# ==========================================
# RECUO TATICO PARA ONDA DE FOGO
# ==========================================

func _begin_wave_spacing() -> void:
	if not is_instance_valid(target):
		state = State.IDLE
		return

	var difference_x: float = (
		target.global_position.x - global_position.x
	)

	var target_direction: float = signf(difference_x)

	if target_direction == 0.0:
		target_direction = facing

	retreat_direction = -target_direction

	state = State.SPACE_FOR_WAVE

	retreat_left = tactical_retreat_duration

	retreat_cooldown_left = (
		tactical_retreat_cooldown
	)

	_set_facing(retreat_direction)

	_play_walk()


func _update_wave_spacing(delta: float) -> void:
	if not is_instance_valid(target):

		_finish_wave_spacing()
		return

	retreat_left = maxf(
		0.0, retreat_left - delta
	)

	var distance_x: float = absf(
		target.global_position.x - global_position.x
	)

	var blocked: bool = false

	if is_on_wall():

		blocked = (
			get_wall_normal().x
			* retreat_direction < 0.0
		)

	# Encerra o recuo assim que
	# existe espaco suficiente.
	if (
		distance_x >= wave_min_range + 5.0
		or retreat_left <= 0.0
		or blocked
		or not _ai_ground_ahead(retreat_direction, 12.0)
	):

		_finish_wave_spacing()
		return

	velocity.x = (
		retreat_direction
		* tactical_retreat_speed
	)

	_play_walk()


func _finish_wave_spacing() -> void:
	velocity.x = 0.0

	state = State.IDLE

	if is_instance_valid(target):

		var direction: float = signf(
			target.global_position.x - global_position.x
		)

		_set_facing(direction)

	_play_idle()


# ==========================================
# PREPARACAO DOS ATAQUES
# ==========================================

func _start_attack(attack_type: AttackType) -> void:
	state = State.ATTACK

	current_attack = attack_type
	last_attack = attack_type

	velocity.x = 0.0

	pursuit_elapsed = 0.0

	wave_spawned = false
	sword_has_hit = false
	tail_accelerated = false

	_disable_attack()

	var minimum_windup: float = _get_minimum_windup()

	if attack_type == AttackType.SLASH:

		# Depois da espada, prioriza fogo.
		next_basic_attack = AttackType.FIRE_WAVE

	elif attack_type == AttackType.FIRE_WAVE:

		# Depois do fogo, prioriza espada.
		next_basic_attack = AttackType.SLASH

		wave_cooldown_left = wave_cooldown

		minimum_windup = minimum_wave_windup

	_play_attack_animation(
		_get_attack_speed(),
		minimum_windup
	)


# ==========================================
# CONTROLE DA VELOCIDADE DA ANIMACAO
# ==========================================

func _play_attack_animation(
	requested_speed: float,
	minimum_windup: float
) -> void:

	_clear_fire_trail()
	fire_trail_spawned = false
	var safe_speed: float = requested_speed

	var frames: SpriteFrames = sprite.sprite_frames

	var animation_fps: float = (
		frames.get_animation_speed("attack")
	)

	var total_windup: float = 0.0

	var frame_count: int = (
		frames.get_frame_count("attack")
	)

	var end_frame: int = clampi(
		hit_start_frame,
		0,
		frame_count
	)

	# Calcula a duracao real dos frames
	# anteriores ao golpe.
	for i in range(end_frame):

		total_windup += (
			frames.get_frame_duration("attack", i)
			/ maxf(animation_fps, 0.01)
		)

	# Impede que a preparacao do golpe
	# fique rapida demais.
	if total_windup > 0.0:

		var maximum_safe_speed: float = (
			total_windup
			/ maxf(minimum_windup, 0.01)
		)

		safe_speed = minf(
			requested_speed,
			maximum_safe_speed
		)

	sprite.stop()

	sprite.speed_scale = maxf(
		safe_speed, 0.01
	)

	sprite.play("attack")


# ==========================================
# MOVIMENTO DURANTE O ATAQUE
# ==========================================

func _update_attack_movement(delta: float) -> void:
	velocity.x = 0.0

	# Somente o segundo golpe do combo
	# possui um pequeno avanco.
	if current_attack != AttackType.DOUBLE_SLASH:
		return

	if combo_step != 2:
		return

	if combo_lunge_left <= 0.0:
		return

	combo_lunge_left = maxf(
		0.0, combo_lunge_left - delta
	)

	if sprite.frame >= hit_start_frame:
		return

	if not is_instance_valid(target):
		return

	var distance_in_front: float = (
		target.global_position.x - global_position.x
	) * facing

	# Nao avanca contra um jogador
	# que ja conseguiu desviar.
	if distance_in_front <= pressure_stop_distance:
		return

	if _ai_ground_ahead(facing, maxf(12.0, combo_lunge_speed * delta)):
		velocity.x = facing * combo_lunge_speed


# ==========================================
# SINCRONIZACAO DOS ATAQUES
# ==========================================

func _on_frame_changed() -> void:
	if is_dead or phase_transition_pending:
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		return

	if state != State.ATTACK:
		return

	if sprite.animation != "attack":
		return

	var current_frame: int = sprite.frame

	match current_attack:

		AttackType.SLASH:

			_update_sword_hitbox(
				current_frame,
				slash_damage
			)

		AttackType.FIRE_WAVE:

			_disable_attack()

			if current_frame >= hit_start_frame:

				if not wave_spawned:

					wave_spawned = true

					_spawn_fire_wave()

		AttackType.DOUBLE_SLASH:

			var combo_damage: float = combo_first_damage

			if combo_step == 2:
				combo_damage = combo_second_damage

			_update_sword_hitbox(
				current_frame,
				combo_damage
			)

		AttackType.INFERNAL_DASH:
			_update_sword_hitbox(current_frame, infernal_final_damage)

	# Acelera somente os frames posteriores
	# ao golpe, reduzindo o tempo parado
	# sem prejudicar a esquiva.
	if current_frame > hit_end_frame:

		if not tail_accelerated:

			tail_accelerated = true

			sprite.speed_scale = minf(
				sprite.speed_scale
				* attack_tail_multiplier,
				1.75
			)


# ==========================================
# HITBOX DA ESPADA
# ==========================================

func _update_sword_hitbox(
	current_frame: int,
	attack_damage: float
) -> void:

	var hit_active: bool = (
		current_frame >= hit_start_frame
		and current_frame <= hit_end_frame
	)

	if hit_active and phase_two_completed and fire_trail_enabled and not fire_trail_spawned:
		_spawn_fire_trail()

	if hit_active and not sword_has_hit:

		if not sword_live:

			sword_live = true

			attack_area.damage = attack_damage

			attack_area.set_activate(true)

	else:

		_disable_attack()


func _on_sword_hit(area: Area2D) -> void:
	# A investida e o corte final compartilham um unico acerto.
	if current_attack == AttackType.INFERNAL_DASH and infernal_has_hit:
		return
	if is_dead or phase_transition_pending or not sword_live or sword_has_hit:
		return

	if not active or state != State.ATTACK:
		return

	if SaveManager.is_loading or SceneManager.is_transitioning:
		return

	if not is_instance_valid(target):
		return

	if target.hp <= 0.0:
		return

	var player_damage_area := area as DamageArea

	if player_damage_area == null:
		return

	if not target.is_ancestor_of(player_damage_area):
		return

	sword_has_hit = true
	sword_live = false

	# Evita dano duplicado no mesmo golpe.
	attack_area.set_deferred("monitoring", false)

	attack_area.hide()

	if current_attack == AttackType.INFERNAL_DASH:
		infernal_has_hit = true
		touch_cooldown_left = maxf(touch_cooldown_left, touch_damage_interval)
	else:
		touch_cooldown_left = maxf(touch_cooldown_left, 0.30)

	player_damage_area.take_damage(attack_area)


func _disable_attack() -> void:
	sword_live = false

	if not is_instance_valid(attack_area):
		return

	if attack_area.monitoring:
		attack_area.set_activate(false)

	attack_area.hide()


# ==========================================
# RASTRO FLAMEJANTE DA ESPADA — FASE 2
# ==========================================

func _create_fire_trail() -> void:
	fire_trail_visual = Sprite2D.new()
	fire_trail_visual.name = "FireSwordTrail"
	fire_trail_visual.top_level = true
	fire_trail_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fire_trail_visual.z_index = 2
	add_child(fire_trail_visual)
	fire_trail_visual.hide()

	# AttackArea auxiliar: somente transporta o dano para DamageArea.
	# As consultas de colisao usam os poligonos da parte visivel das chamas.
	fire_trail_attack = AttackArea.new()
	fire_trail_attack.name = "FireTrailAttack"
	fire_trail_attack.collision_layer = 0
	fire_trail_attack.collision_mask = 0
	fire_trail_attack.monitoring = false
	fire_trail_attack.monitorable = false
	var disabled_shape := CollisionShape2D.new()
	disabled_shape.shape = CircleShape2D.new()
	disabled_shape.disabled = true
	fire_trail_attack.add_child(disabled_shape)
	add_child(fire_trail_attack)
	_disconnect_default_attack_handler(fire_trail_attack)
	fire_trail_attack.hide()

	for frame_polygons in FIRE_TRAIL_POLYGONS:
		var shapes: Array[ConvexPolygonShape2D] = []
		var mirrored_shapes: Array[ConvexPolygonShape2D] = []
		for polygon in frame_polygons:
			var shape := ConvexPolygonShape2D.new()
			shape.points = PackedVector2Array(polygon)
			shapes.append(shape)
			var mirrored := ConvexPolygonShape2D.new()
			var points := PackedVector2Array()
			for point in polygon:
				points.append(Vector2(-point.x, point.y))
			points.reverse()
			mirrored.points = points
			mirrored_shapes.append(mirrored)
		fire_trail_shapes.append(shapes)
		fire_trail_mirrored_shapes.append(mirrored_shapes)


func _spawn_fire_trail() -> void:
	fire_trail_spawned = true
	if not is_instance_valid(fire_trail_visual):
		return
	fire_trail_elapsed = 0.0
	fire_trail_origin = global_position
	fire_trail_facing = facing
	fire_trail_visual.global_position = fire_trail_origin
	fire_trail_visual.flip_h = facing > 0.0
	fire_trail_visual.scale = Vector2.ONE * fire_trail_scale
	fire_trail_infernal = current_attack == AttackType.INFERNAL_DASH
	fire_trail_visual.texture = INFERNAL_SLASH_TEXTURES[0] if fire_trail_infernal else FIRE_TRAIL_TEXTURES[0]
	fire_trail_visual.show()
	fire_trail_attack.activation_id += 1
	fire_trail_attack.damage = fire_trail_damage


func _update_fire_trail(delta: float) -> void:
	if fire_trail_elapsed < 0.0:
		return
	if not fire_trail_enabled or not phase_two_completed or is_dead or not active:
		_clear_fire_trail()
		return
	var fps: float = maxf(1.0, fire_trail_fps)
	var frame_index: int = int(fire_trail_elapsed * fps)
	if frame_index >= FIRE_TRAIL_TEXTURES.size():
		_clear_fire_trail()
		return
	fire_trail_visual.texture = INFERNAL_SLASH_TEXTURES[frame_index] if fire_trail_infernal else FIRE_TRAIL_TEXTURES[frame_index]
	if not sword_has_hit and fire_trail_damage > 0.0 and is_instance_valid(target) and target.hp > 0.0:
		_check_fire_trail_hit(frame_index)
	fire_trail_elapsed += delta


func _check_fire_trail_hit(frame_index: int) -> void:
	# O rastro continua visivel, mas nao soma dano ao contato da investida.
	if fire_trail_infernal and infernal_has_hit:
		return
	if fire_trail_shapes[frame_index].is_empty():
		return
	var space := get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	query.collision_mask = attack_area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	# Se o jogador tambem estiver no alcance fisico da espada, prioriza o dano normal.
	if sword_live and attack_shape.shape != null:
		query.shape = attack_shape.shape
		query.transform = attack_shape.global_transform
		for result in space.intersect_shape(query, 32):
			var area := result.get("collider") as DamageArea
			if area != null:
				_on_sword_hit(area)
				if sword_has_hit:
					return
	# Poligonos espelhados explicitamente para evitar escala negativa na fisica.
	var shapes: Array = fire_trail_mirrored_shapes[frame_index] if fire_trail_facing > 0.0 else fire_trail_shapes[frame_index]
	query.transform = Transform2D(Vector2(fire_trail_scale, 0.0), Vector2(0.0, fire_trail_scale), fire_trail_origin)
	for shape in shapes:
		query.shape = shape
		for result in space.intersect_shape(query, 32):
			var area := result.get("collider") as DamageArea
			if area == null or not target.is_ancestor_of(area):
				continue
			# Um acerto por corte: a espada e o rastro compartilham a mesma trava.
			sword_has_hit = true
			sword_live = false
			attack_area.set_deferred("monitoring", false)
			attack_area.hide()
			if fire_trail_infernal:
				infernal_has_hit = true
				touch_cooldown_left = maxf(touch_cooldown_left, touch_damage_interval)
			else:
				touch_cooldown_left = maxf(touch_cooldown_left, 0.30)
			fire_trail_attack.damage = fire_trail_damage
			area.take_damage(fire_trail_attack)
			return


func _clear_fire_trail() -> void:
	fire_trail_elapsed = -1.0
	if is_instance_valid(fire_trail_visual):
		fire_trail_visual.hide()


func _disconnect_default_attack_handler(
	area: AttackArea
) -> void:

	var default_handler := Callable(
		area,
		"_on_body_entered"
	)

	if area.area_entered.is_connected(default_handler):

		area.area_entered.disconnect(
			default_handler
		)

	if area.body_entered.is_connected(default_handler):

		area.body_entered.disconnect(
			default_handler
		)


# ==========================================
# ONDA DE FOGO
# ==========================================

func _spawn_fire_wave() -> void:
	for i in range(active_waves.size() - 1, -1, -1):

		if not is_instance_valid(active_waves[i]):
			active_waves.remove_at(i)

	var wave = FIRE_WAVE_SCENE.instantiate()

	wave.direction = facing
	wave.speed = wave_speed
	wave.damage = wave_damage
	wave.max_distance = wave_distance

	wave.target_mask = attack_area.collision_mask

	wave.world_mask = wave_world_mask

	var spawn_position := global_position + Vector2(
		facing * wave_spawn_offset,
		0.0
	)

	get_parent().add_child(wave)

	wave.global_position = spawn_position

	active_waves.append(wave)


func _clear_waves() -> void:
	for wave in active_waves:

		if is_instance_valid(wave):

			if not wave.is_queued_for_deletion():

				wave.queue_free()

	active_waves.clear()


# ==========================================
# EXPLOSAO DE CHAMAS
# ==========================================

func _start_explosion() -> void:
	state = State.EXPLOSION

	current_attack = AttackType.FIRE_EXPLOSION

	last_attack = AttackType.FIRE_EXPLOSION

	next_special_attack = AttackType.DOUBLE_SLASH

	explosion_cooldown_left = explosion_cooldown

	pursuit_elapsed = 0.0

	velocity.x = 0.0

	_disable_attack()
	_clear_explosion()

	sprite.speed_scale = 0.70

	sprite.play("idle")

	var effect = FIRE_EXPLOSION_SCENE.instantiate()

	effect.target = target

	effect.damage = explosion_damage

	effect.target_mask = attack_area.collision_mask

	effect.windup = explosion_windup

	effect.active_duration = explosion_active_duration

	effect.fade_duration = explosion_fade_duration

	effect.facing = facing

	add_child(effect)

	effect.position = Vector2.ZERO

	active_explosion = effect


func _update_explosion(delta: float) -> void:
	velocity.x = 0.0

	if not is_instance_valid(active_explosion):

		_begin_recovery(explosion_recovery)
		return

	var finished: bool = active_explosion.advance(delta)

	if finished:

		_clear_explosion()

		_begin_recovery(explosion_recovery)


func _clear_explosion() -> void:
	if is_instance_valid(active_explosion):

		active_explosion.cancel()

		if not active_explosion.is_queued_for_deletion():

			active_explosion.queue_free()

	active_explosion = null


# ==========================================
# COMBO DUPLO DE ESPADA
# ==========================================

func _start_combo() -> void:
	combo_attempts += 1
	if combo_debug or combo_test_mode:
		print("Malgar: COMBO - corte 1 (#", combo_attempts, ")")
	state = State.ATTACK

	current_attack = AttackType.DOUBLE_SLASH

	last_attack = AttackType.DOUBLE_SLASH

	next_special_attack = AttackType.FIRE_EXPLOSION

	combo_cooldown_left = combo_cooldown

	pursuit_elapsed = 0.0

	combo_step = 1
	combo_lunge_left = 0.0

	sword_has_hit = false
	tail_accelerated = false

	velocity.x = 0.0

	_disable_attack()

	_play_attack_animation(
		combo_first_speed,
		combo_minimum_windup
	)


func _begin_combo_gap() -> void:
	state = State.COMBO_GAP

	combo_gap_left = combo_gap

	velocity.x = 0.0

	_disable_attack()

	_play_idle()


func _update_combo_gap(delta: float) -> void:
	velocity.x = 0.0

	combo_gap_left = maxf(
		0.0, combo_gap_left - delta
	)

	if combo_gap_left <= 0.0:

		_start_second_slash()


func _start_second_slash() -> void:
	if combo_debug or combo_test_mode:
		print("Malgar: COMBO - corte 2")
	state = State.ATTACK

	combo_step = 2

	combo_lunge_left = combo_lunge_duration

	sword_has_hit = false
	tail_accelerated = false

	_disable_attack()

	# Mantem a direcao do primeiro corte.
	_play_attack_animation(
		combo_second_speed,
		combo_minimum_windup
	)


# ==========================================
# FINALIZACAO DAS ANIMACOES
# ==========================================

func _on_animation_finished() -> void:
	if is_dead or phase_transition_pending or state == State.PHASE_TRANSITION:
		return

	if sprite.animation == "attack":

		if state != State.ATTACK:
			return

		_disable_attack()

		match current_attack:

			AttackType.SLASH:

				_begin_recovery(
					_get_slash_recovery()
				)

			AttackType.FIRE_WAVE:

				_begin_recovery(
					wave_recovery
				)

			AttackType.INFERNAL_DASH:
				touch_cooldown_left = maxf(touch_cooldown_left, 0.30)
				_begin_recovery(maxf(0.1, infernal_recovery))

			AttackType.DOUBLE_SLASH:

				if combo_step == 1:

					_begin_combo_gap()

				else:

					combo_step = 0
					combo_lunge_left = 0.0

					_begin_recovery(
						combo_recovery
					)

	elif sprite.animation == "hurt":

		if state == State.HURT:

			_begin_recovery(
				hurt_recovery
			)


# ==========================================
# RECUPERACAO
# ==========================================

func _begin_recovery(duration: float) -> void:
	_hide_infernal_warning()
	if _is_second_phase() and _ai_is_special(current_attack):
		# Intervalo compartilhado comeca apos o golpe, nao durante sua animacao.
		ai_special_lock_left = maxf(ai_special_lock_left, duration + ai_special_interval)
	state = State.RECOVERY

	recovery_left = duration

	velocity.x = 0.0

	_disable_attack()

	if current_attack == AttackType.INFERNAL_DASH and phase_two_completed and sprite.sprite_frames.has_animation(&"infernal_recovery"):
		sprite.stop()
		sprite.speed_scale = 0.6 / maxf(0.1, duration)
		sprite.play(&"infernal_recovery")
	else:
		_play_idle()


func _update_recovery(delta: float) -> void:
	velocity.x = 0.0

	recovery_left = maxf(
		0.0, recovery_left - delta
	)

	if recovery_left <= 0.0:

		# Em vez de atacar imediatamente,
		# volta a pressionar o jogador.
		_begin_pressure()


# ==========================================
# RECEBIMENTO DE DANO
# ==========================================

func _on_damage_taken(hit: AttackArea) -> void:
	if phase_transition_pending or state == State.PHASE_TRANSITION:
		return

	var previous_hp: float = hp

	super._on_damage_taken(hit)

	if is_dead:
		return

	if hp >= previous_hp:
		return

	if not phase_two_completed and _phase_threshold_reached():
		# Preserva a metade da vida para a fase 2 mesmo com um golpe muito forte.
		# A transicao ja impedia a morte, mas nao o dano excedente nao letal.
		hp = maxf(hp, max_hp * explosion_phase_threshold)
		if is_instance_valid(health_bar):
			health_bar.value = hp
		# Bloqueia novos hits imediatamente, inclusive no mesmo tick.
		phase_transition_pending = true
		sword_live = false
		attack_area.set_deferred("monitoring", false)
		return

	if hurt_cooldown_left > 0.0:
		return

	# O boss continua recebendo dano,
	# mas nao interrompe os ataques
	# constantemente.
	if (
		state == State.IDLE
		or state == State.WALK
		or state == State.PRESSURE
		or state == State.SPACE_FOR_WAVE
	):

		hurt_cooldown_left = hurt_cooldown

		state = State.HURT

		velocity.x = 0.0

		sprite.stop()

		sprite.speed_scale = hurt_animation_speed

		sprite.play("hurt")


# ==========================================
# DANO POR CONTATO
# ==========================================

func _create_touch_attack_area() -> void:
	touch_attack_area = AttackArea.new()

	touch_attack_area.name = "TouchAttackArea"

	touch_attack_area.damage = touch_damage

	touch_attack_area.collision_layer = 0

	touch_attack_area.collision_mask = (
		attack_area.collision_mask
	)

	touch_attack_area.monitoring = false

	touch_attack_area.monitorable = false

	var shape_node := CollisionShape2D.new()

	var shape := RectangleShape2D.new()

	# A area precisa alcancar a borda
	# da colisao fisica do corpo.
	var final_width: float = maxf(
		touch_area_width,
		body_width + 6.0
	)

	var final_height: float = maxf(
		touch_area_height,
		body_height
	)

	shape.size = Vector2(
		final_width,
		final_height
	)

	shape_node.shape = shape

	shape_node.position = Vector2(
		0.0,
		-body_height * 0.5
	)

	touch_collision_shape = shape_node
	touch_attack_area.add_child(shape_node)

	add_child(touch_attack_area)

	_disconnect_default_attack_handler(
		touch_attack_area
	)


func _update_touch_damage() -> void:
	if not is_instance_valid(touch_attack_area) or not is_instance_valid(touch_collision_shape):
		return
	if touch_damage <= 0.0 or is_dead or is_queued_for_deletion():
		return
	if SaveManager.is_loading or SceneManager.is_transitioning:
		return
	if not is_instance_valid(target) or target.hp <= 0.0:
		return
	if touch_cooldown_left > 0.0:
		return
	# Consulta direta: funciona mesmo com a Area2D sem monitoramento,
	# sem esperar sinais de entrada ou perder contato em mudancas de estado.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = touch_collision_shape.shape
	query.transform = touch_collision_shape.global_transform
	query.collision_mask = touch_attack_area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var area := result.get("collider") as DamageArea
		if area == null or not area.monitorable or not target.is_ancestor_of(area):
			continue
		_apply_body_contact_hit(area)
		return
	# Se os corpos fisicos impedirem a sobreposicao das hurtboxes,
	# a colisao de movimento confirma o contato sem ampliar a hitbox.
	for i in range(get_slide_collision_count()):
		if get_slide_collision(i).get_collider() != target:
			continue
		for child in target.find_children("*", "Area2D", true, false):
			var area := child as DamageArea
			if area == null or not area.monitorable:
				continue
			if (area.collision_layer & touch_attack_area.collision_mask) == 0:
				continue
			_apply_body_contact_hit(area)
			return


func _apply_body_contact_hit(area: DamageArea) -> void:
	touch_attack_area.damage = touch_damage
	touch_attack_area.activation_id += 1
	touch_cooldown_left = maxf(touch_damage_interval, 0.10)
	area.take_damage(touch_attack_area)


func _disable_touch_damage() -> void:
	if not is_instance_valid(touch_attack_area):
		return

	touch_attack_area.set_deferred(
		"monitoring",
		false
	)

	touch_attack_area.hide()


# ==========================================
# RESET DO COMBATE
# ==========================================

func reset_pattern() -> void:
	_reset_ai_history()
	_clear_infernal()
	infernal_cooldown_left = 0.0
	infernal_has_hit = false
	_clear_fire_trail()
	fire_trail_spawned = false
	state = State.IDLE
	phase_two_completed = false
	phase_transition_pending = false
	phase_transition_elapsed = 0.0
	phase_burst_has_hit = false
	if is_instance_valid(damage_area) and not is_dead:
		damage_area.set_deferred("monitorable", true)

	current_attack = AttackType.SLASH

	last_attack = AttackType.FIRE_WAVE

	next_basic_attack = AttackType.SLASH

	next_special_attack = AttackType.FIRE_EXPLOSION

	recovery_left = 0.0
	pressure_left = 0.0
	pursuit_elapsed = 0.0

	retreat_left = 0.0
	retreat_direction = 0.0
	retreat_cooldown_left = 0.0

	wave_cooldown_left = 0.0
	explosion_cooldown_left = 0.0
	combo_cooldown_left = 0.0
	hurt_cooldown_left = 0.0
	touch_cooldown_left = 0.0

	combo_attempts = 0
	combo_debug_left = 0.0
	combo_step = 0
	combo_gap_left = 0.0
	combo_lunge_left = 0.0

	wave_spawned = false
	tail_accelerated = false

	sword_has_hit = false

	velocity = Vector2.ZERO

	_disable_attack()
	_disable_touch_damage()

	_clear_waves()
	_clear_explosion()

	_set_facing(-1.0)

	sprite.stop()
	_set_phase_two_sprite_art(false)

	_play_idle()


# ==========================================
# MORTE
# ==========================================

func _die() -> void:
	if is_dead:
		return

	# Um golpe excepcionalmente forte nao pula a segunda fase.
	# A base chama _die() ao chegar a zero, antes de devolver o controle.
	if not phase_two_completed and explosion_phase_threshold > 0.0:
		hp = minf(max_hp, maxf(0.01, max_hp * explosion_phase_threshold))
		health_bar.value = hp
		phase_transition_pending = true
		sword_live = false
		attack_area.set_deferred("monitoring", false)
		return

	sword_live = false

	attack_area.set_deferred(
		"monitoring",
		false
	)

	attack_area.hide()

	_disable_touch_damage()

	_clear_infernal()
	_clear_fire_trail()
	_clear_waves()
	_clear_explosion()

	sprite.speed_scale = 1.0

	super._die()


# ==========================================
# INVESTIDA INFERNAL — EXCLUSIVA DA FASE 2
# ==========================================

func _create_infernal_attack() -> void:
	# Mesmo sistema de dano da explosao e do rastro: consulta na fisica,
	# AttackArea sem sinais apenas transporta o dano para DamageArea.
	infernal_attack_area = AttackArea.new()
	infernal_attack_area.name = "InfernalDashAttack"
	infernal_attack_area.collision_layer = 0
	infernal_attack_area.collision_mask = 0
	infernal_attack_area.monitoring = false
	infernal_attack_area.monitorable = false
	infernal_shape = RectangleShape2D.new()
	var disabled_shape := CollisionShape2D.new()
	disabled_shape.shape = infernal_shape
	disabled_shape.disabled = true
	infernal_attack_area.add_child(disabled_shape)
	add_child(infernal_attack_area)
	_disconnect_default_attack_handler(infernal_attack_area)
	infernal_attack_area.hide()
	_create_infernal_warning()


func _create_infernal_warning() -> void:
	# Duas linhas finas no piso. Aviso visual, sem colisao ou dano.
	infernal_warning = Line2D.new()
	infernal_warning.name = "InfernalWarning"
	infernal_warning.width = 3.0
	infernal_warning.default_color = Color(0.85, 0.19, 0.025, 1.0)
	infernal_warning.antialiased = false
	infernal_warning.z_index = sprite.z_index + 1
	add_child(infernal_warning)
	infernal_warning.hide()
	infernal_warning_core = Line2D.new()
	infernal_warning_core.name = "HotEdge"
	infernal_warning_core.width = 1.0
	infernal_warning_core.default_color = Color(1.0, 0.72, 0.24, 1.0)
	infernal_warning_core.antialiased = false
	infernal_warning.add_child(infernal_warning_core)
	infernal_charge_player = AudioStreamPlayer2D.new()
	infernal_charge_player.name = "InfernalChargeSound"
	infernal_charge_player.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	infernal_charge_player.max_distance = 1000.0
	add_child(infernal_charge_player)


func _show_infernal_warning() -> void:
	if infernal_warning_enabled and is_instance_valid(infernal_warning):
		var front: float = maxf(1.0, body_width * 0.5)
		var points := PackedVector2Array([
			Vector2(front * infernal_direction, -3.0),
			Vector2((infernal_distance_left + front) * infernal_direction, -3.0)
		])
		infernal_warning.points = points
		infernal_warning_core.points = points
		infernal_warning.modulate.a = infernal_warning_opacity * 0.45
		infernal_warning.show()
	if not is_instance_valid(infernal_charge_player) or infernal_warning_sound == null:
		return
	var audio_node := get_node_or_null("BossAudio")
	if audio_node != null and not bool(audio_node.get("effects_enabled")):
		return
	infernal_charge_player.volume_db = float(audio_node.get("effects_volume_db")) if audio_node != null else -3.0
	infernal_charge_player.stream = infernal_warning_sound
	infernal_charge_player.pitch_scale = clampf(infernal_warning_sound.get_length() / maxf(0.05, infernal_windup), 0.5, 2.0)
	infernal_charge_player.play()


func _hide_infernal_warning() -> void:
	if is_instance_valid(infernal_warning):
		infernal_warning.hide()
	if is_instance_valid(infernal_charge_player):
		infernal_charge_player.stop()


func _start_infernal_dash(distance_x: float) -> void:
	state = State.INFERNAL_WINDUP
	current_attack = AttackType.INFERNAL_DASH
	last_attack = AttackType.INFERNAL_DASH
	infernal_cooldown_left = maxf(0.1, infernal_cooldown)
	infernal_windup_left = maxf(0.05, infernal_windup)
	infernal_direction = facing
	# Mira a posicao inicial, nao segue o jogador durante o ataque.
	infernal_distance_left = clampf(distance_x - infernal_stop_distance, 20.0, maxf(20.0, infernal_max_distance))
	infernal_has_hit = false
	infernal_step_pending = false
	infernal_ghost_timer = 0.0
	infernal_attack_area.activation_id += 1
	infernal_attack_area.damage = infernal_dash_damage
	pursuit_elapsed = 0.0
	combo_step = 0
	combo_lunge_left = 0.0
	wave_spawned = false
	sword_has_hit = false
	velocity.x = 0.0
	_clear_fire_trail()
	_disable_attack()
	_disable_touch_damage()
	sprite.stop()
	sprite.animation = &"infernal_prepare"
	sprite.set_frame_and_progress(0, 0.0)
	_show_infernal_warning()
	if infernal_dash_debug or infernal_dash_test_mode:
		print("Malgar: INVESTIDA - preparacao")


func _update_infernal_windup(delta: float) -> void:
	velocity.x = 0.0
	infernal_windup_left = maxf(0.0, infernal_windup_left - delta)
	var progress: float = 1.0 - infernal_windup_left / maxf(0.05, infernal_windup)
	var count: int = sprite.sprite_frames.get_frame_count(&"infernal_prepare")
	if count > 0:
		# Ergue a arma nos primeiros 85%; deixa a ultima pose legivel antes do avanco.
		var lift_progress: float = clampf(progress / 0.85, 0.0, 1.0)
		sprite.set_frame_and_progress(clampi(int(lift_progress * count), 0, count - 1), 0.0)
	if is_instance_valid(infernal_warning) and infernal_warning.visible:
		infernal_warning.modulate.a = infernal_warning_opacity * lerpf(0.45, 1.0, progress)
	if infernal_windup_left > 0.0:
		return
	if not is_on_floor():
		_begin_recovery(maxf(0.1, infernal_recovery))
		return
	_hide_infernal_warning()
	state = State.INFERNAL_DASH
	sprite.speed_scale = 1.0
	sprite.play(&"infernal_dash")
	if infernal_dash_debug or infernal_dash_test_mode:
		print("Malgar: INVESTIDA - avanco")


func _update_infernal_dash(delta: float) -> void:
	if not _ai_ground_ahead(infernal_direction, minf(infernal_distance_left, 16.0)):
		_check_infernal_hit(global_position, global_position, false)
		_start_infernal_final_cut()
		return
	infernal_step_start = global_position
	infernal_step_pending = true
	velocity.x = infernal_direction * minf(maxf(1.0, infernal_speed), infernal_distance_left / maxf(delta, 0.0001))
	infernal_ghost_timer -= delta
	if infernal_afterimages and infernal_ghost_timer <= 0.0:
		infernal_ghost_timer = 0.075
		_spawn_infernal_ghost()


func _finish_infernal_step() -> void:
	infernal_step_pending = false
	var travelled: float = maxf(0.0, (global_position.x - infernal_step_start.x) * infernal_direction)
	infernal_distance_left = maxf(0.0, infernal_distance_left - travelled)
	_check_infernal_hit(infernal_step_start, global_position)
	if is_dead or not active or not is_instance_valid(target) or target.hp <= 0.0:
		return
	if not is_on_floor():
		_begin_recovery(maxf(0.1, infernal_recovery))
		return
	# move_and_slide respeita as paredes; se bloqueado, executa o corte.
	if infernal_distance_left <= 0.1 or is_on_wall() or travelled < 0.01:
		_start_infernal_final_cut()


func _check_infernal_hit(from_position: Vector2, to_position: Vector2, check_slide: bool = true) -> void:
	if infernal_has_hit or infernal_dash_damage <= 0.0:
		return
	if not is_instance_valid(target) or target.hp <= 0.0:
		return
	# Usa a mesma extensao da area de contato normal, com pequena
	# tolerancia para quando as colisões dos corpos impedem sobreposicao.
	# A varredura cobre todo o deslocamento deste frame de fisica.
	var body_contact_width: float = maxf(touch_area_width, body_width + 6.0)
	var body_contact_height: float = maxf(touch_area_height, body_height)
	var travel: Vector2 = to_position - from_position
	infernal_shape.size = Vector2(
		maxf(body_contact_width + 4.0 + absf(travel.x), 1.0),
		maxf(body_contact_height + absf(travel.y), 1.0)
	)
	var center: Vector2 = (from_position + to_position) * 0.5 + Vector2(0.0, -body_height * 0.5)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = infernal_shape
	query.transform = Transform2D(0.0, center)
	query.collision_mask = attack_area.collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var area := result.get("collider") as DamageArea
		if area == null or not target.is_ancestor_of(area):
			continue
		if not _has_clear_path():
			continue
		_apply_infernal_contact_hit(area)
		return
	# Se o corpo do jogador bloqueou o movimento, a hurtbox pode estar
	# ligeiramente afastada da borda fisica. Confirma o contato pelo slide.
	if not check_slide:
		return
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision.get_collider() != target:
			continue
		for child in target.find_children("*", "Area2D", true, false):
			var area := child as DamageArea
			if area == null or not area.monitorable:
				continue
			if (area.collision_layer & attack_area.collision_mask) == 0:
				continue
			_apply_infernal_contact_hit(area)
			return


func _apply_infernal_contact_hit(area: DamageArea) -> void:
	if infernal_has_hit:
		return
	# Trava antes do callback de dano para impedir acertos duplicados.
	infernal_has_hit = true
	sword_has_hit = true
	infernal_attack_area.damage = infernal_dash_damage
	# O dano do avanco substitui o dano corporal neste contato.
	touch_cooldown_left = maxf(touch_cooldown_left, touch_damage_interval)
	area.take_damage(infernal_attack_area)
	if infernal_dash_debug or infernal_dash_test_mode:
		print("Malgar: INVESTIDA - contato; corte final sem dano adicional")


func _start_infernal_final_cut() -> void:
	velocity.x = 0.0
	state = State.ATTACK
	current_attack = AttackType.INFERNAL_DASH
	# Se o avanco ja acertou, o corte e o rastro sao apenas visuais.
	sword_has_hit = infernal_has_hit
	tail_accelerated = false
	_disable_attack()
	# Continua da mesma pose erguida, sem voltar no tempo da animacao.
	# Mantem os eventos originais de dano, audio e rastro.
	_play_attack_animation(maxf(0.1, infernal_final_speed), 0.50)
	sprite.set_frame_and_progress(maxi(0, hit_start_frame - 1), 0.0)
	if infernal_dash_debug or infernal_dash_test_mode:
		print("Malgar: INVESTIDA - corte final")


func _spawn_infernal_ghost() -> void:
	if infernal_ghosts.size() >= 5:
		return
	var ghost := Sprite2D.new()
	ghost.name = "InfernalAfterimage"
	ghost.top_level = true
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.centered = sprite.centered
	ghost.offset = sprite.offset
	ghost.flip_h = sprite.flip_h
	ghost.flip_v = sprite.flip_v
	ghost.z_index = sprite.z_index - 1
	ghost.modulate = Color(1.0, 0.47, 0.16, 0.23)
	add_child(ghost)
	ghost.global_transform = sprite.global_transform
	infernal_ghosts.append(ghost)


func _update_infernal_ghosts(delta: float) -> void:
	for i in range(infernal_ghosts.size() - 1, -1, -1):
		var ghost: Sprite2D = infernal_ghosts[i]
		if not is_instance_valid(ghost):
			infernal_ghosts.remove_at(i)
			continue
		ghost.modulate.a = maxf(0.0, ghost.modulate.a - delta * 1.4)
		if ghost.modulate.a <= 0.0:
			ghost.queue_free()
			infernal_ghosts.remove_at(i)


func _clear_infernal() -> void:
	_hide_infernal_warning()
	infernal_step_pending = false
	infernal_windup_left = 0.0
	infernal_distance_left = 0.0
	infernal_ghost_timer = 0.0
	for ghost in infernal_ghosts:
		if is_instance_valid(ghost):
			ghost.hide()
			ghost.queue_free()
	infernal_ghosts.clear()
