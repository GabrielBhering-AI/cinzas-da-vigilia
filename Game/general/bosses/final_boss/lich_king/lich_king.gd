extends "res://general/bosses/boss_base.gd"
## Lich King - phase II. Animation timing/boxes from artistworld's asset.
signal attack_started(pattern: StringName)
signal impact_occurred(strength: float)
signal death_animation_finished
# Separate the false defeat from the real victory (also useful for V54 music).
signal false_victory_started

const V14_SHIELD = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/shield.png")
const V14_STAFF = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/staff.png")
const V14_BLOOD = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/blood.png")
const V14_BOLT = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/bolt.png")
const V14_PILLAR = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/pillar.png")
const V14_RUNE = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/rune.png")
const V14_RIFT = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/rift.png")
const V14_PORTAL = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/portal.png")
const V14_GRAVITY = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/gravity.png")
const V14_IMPLOSION = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/implosion.png")
const V14_WAVE = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/wave.png")
const V14_HAND = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/hand.png")
const V14_SLASH = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/slash.png")
const V14_BLAST = preload("res://general/bosses/final_boss/lich_king/assets/v14_fx/blast.png")
const VIGIL_TENTACLE_SHADER = preload("res://general/bosses/final_boss/lich_king/vigil_blast.gdshader")
const VIGIL_BLAST_FX = preload("res://general/bosses/final_boss/lich_king/vigil_blast_fx.gd")
var vigil_blast_fx: VIGIL_BLAST_FX
var vigil_cues: Dictionary = {}
const LICH_AUDIO = preload("res://general/bosses/final_boss/lich_king/lich_audio.gd")
@export var combat_audio_gain_db := 0.0
var combat_audio: LICH_AUDIO
const LICH_MUSIC = preload("res://general/bosses/final_boss/lich_king/lich_music.gd")
const LICH_DEATH_FX = preload("res://general/bosses/final_boss/lich_king/lich_death_fx.gd")
const LICH_DEATH_SHADER = preload("res://general/bosses/final_boss/lich_king/lich_death_dissolve.gdshader")
@export var lich_music_enabled := true
var battle_music: LICH_MUSIC
var death_fx: LICH_DEATH_FX
var death_material: ShaderMaterial
var death_music_started := false

func _sfx(key: StringName, world_pos: Vector2, fit_seconds: float = 0.0) -> void:
	if is_instance_valid(combat_audio):
		combat_audio.play_cue(key, world_pos, fit_seconds)

const DATA = preload("res://general/bosses/final_boss/lich_king/lich_data.gd")
const PATTERNS: Array[String] = ["StaffSweep", "Cast", "Summon", "TeleportOut"]
const FINAL_PATTERNS: Array[String] = ["StaffSweep", "SwordRain", "Eclipse", "RuinSlash", "Legion", "SpectralDash", "CondemnedHand"]
const NEW_ANIMS := {"SwordRain": "Summon", "Eclipse": "Cast", "RuinSlash": "StaffSweep", "Legion": "Summon", "SpectralDash": "Float", "CondemnedHand": "Summon"}
const STAGE_2_THRESHOLD := 2.0 / 3.0
const STAGE_3_THRESHOLD := 1.0 / 3.0
const ultimate_threshold := 0.0
const FALSE_VICTORY_DURATION := 5.5
const EXHAUSTION_DURATION := 7.0
const DEATH_ANIMATION_DURATION := 11.0
const DEATH_DISSOLVE_START := 4.6
const DEATH_DISSOLVE_END := 10.5
var phase_bolt_cycle := 0
var phase_ruin_cycle := 0
var combat_stage: int:
	get:
		if hp <= max_hp * STAGE_3_THRESHOLD: return 3
		if hp <= max_hp * STAGE_2_THRESHOLD: return 2
		return 1
var announced_stage := 1
var ultimate_started := false
var ultimate_finished := false
var ritual_step := 0
var ritual_reposition_started := false
var ritual_overlay: ColorRect
var ritual_entry_from := Vector2.ZERO
var ritual_push_from := 0.0
var ritual_push_goal := 0.0
var ritual_event := 0
const ENTRY_CHARGE := 0.55
const ENTRY_PUSH := 0.85
const ENTRY_GLIDE := 1.30
const ENTRY_SETTLE := 0.35
const ENTRY_DURATION := ENTRY_CHARGE + ENTRY_PUSH + ENTRY_GLIDE + ENTRY_SETTLE
const V15_VIGIL = preload("res://general/bosses/final_boss/lich_king/assets/v15_fx/vigil.png")
const RITUAL_BOLT_WARN := 0.65
const RITUAL_BOLT_CLEARANCE := 150.0
const RITUAL_EVENTS := [[0.6, "ground_bolt"], [1.0, "columns"], [1.66, "ground_bolt"], [2.06, "columns"], [2.72, "ground_bolt"], [3.12, "columns"], [3.78, "air_bolt"], [4.18, "columns"], [4.84, "ground_bolt"], [5.24, "columns"], [6.12, "high_bolt"], [6.6, "bolt"], [7.08, "high_bolt"], [7.56, "bolt"], [8.04, "high_bolt"], [8.52, "bolt"], [9.0, "high_bolt"], [9.48, "bolt"], [9.96, "high_bolt"], [10.44, "bolt"], [11.8, "ground_bolt"], [12.2, "columns"], [12.86, "ground_bolt"], [13.26, "columns"], [13.92, "ground_bolt"], [14.32, "columns"], [14.98, "air_bolt"], [15.38, "columns"], [16.04, "ground_bolt"], [16.44, "columns"], [17.32, "high_bolt"], [17.95, "bolt"], [18.28, "high_bolt"], [18.76, "bolt"], [19.24, "high_bolt"], [19.72, "bolt"], [20.2, "high_bolt"], [20.68, "bolt"], [21.16, "high_bolt"], [21.64, "bolt"], [24.5, "swords", 0], [25.4, "swords", 1], [26.3, "swords", 2], [27.2, "swords", 3], [28.1, "swords", 4], [29.0, "swords", 5], [29.9, "swords", 6], [30.8, "swords", 7]]
const ECLIPSE_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v13_fx/eclipse_atlas.png")
var special: Array[Dictionary] = []
var current_pattern := ""
var special_followup_used := false
var dash_count := 0
var dash_goal := 0.0
var dash_hit := false
var dash_launched := false
var dash_origin := 0.0
var dash_wait := 0.90
var dash_flight := 0.0
var dash_start := 0.0
var dash_duration := 0.0
var dash_pause := 0.0
var pose_lean := 0.0
var pose_stretch := Vector2.ONE
var pose_lift := 0.0
const RITUAL_WAVES := 10
const RITUAL_INTERVAL := 1.06
const RITUAL_WARNING := 0.72
const RITUAL_ACTIVE := 0.32
const RITUAL_REPOSITION_START := 32.6
const RITUAL_REPOSITION_DURATION := 3.0
const RITUAL_BLAST_START := RITUAL_REPOSITION_START + RITUAL_REPOSITION_DURATION
const BLAST_CHARGE := 3.0
const RITUAL_DURATION := RITUAL_BLAST_START + BLAST_CHARGE + 1.7
const BLAST_EXPAND := 0.38
const CORNER_SAFE := 42.0
const DASH_WALL_MARGIN := 48.0
const PILLAR_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v11_fx/pillar_atlas.png")
const STAFF_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v10_fx/staff_atlas.png")
const RUIN_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v10_fx/ruin_atlas.png")
const SWORD_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v10_fx/sword_atlas.png")
const IMPACT_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v10_fx/impact_atlas.png")
const STORM_ATLAS = preload("res://general/bosses/final_boss/lich_king/assets/v10_fx/storm_atlas.png")
var combat_wall_left := 0.0
var combat_wall_right := 640.0
const SWORD_FX = preload("res://general/bosses/final_boss/lich_king/assets/v9_fx/sword.png")
const SLASH_FX = preload("res://general/bosses/final_boss/lich_king/assets/v9_fx/slash.png")
var stage_ticks: Array[ColorRect] = []
const PHASE_FX = preload("res://general/bosses/final_boss/phase_fx/phase_fx.gd")
var phase_fx: PHASE_FX
var soul_fx: PHASE_FX
var phase_visual_time := 0.0
var phase_visual_from := Vector2.ZERO
var souls_started_at := 0.0
var visual_phase := 1
var eclipse_hit := false
const ECLIPSE_DURATION := 8.0
const ECLIPSE_BLAST_TIME := 5.55
const ECLIPSE_FX_START := 5.2
const FINAL_FX_START := 43.35
@export var intro_animation_rate := 0.75

func _lock_player(value: bool) -> void:
	if is_instance_valid(target): target.set_boss_transition_lock(self,value,global_position.x)

func _exit_tree() -> void:
	_lock_player(false)
	if is_instance_valid(battle_music): battle_music.reset_music(false)


@export_category("Arena")
@export var arena_left := 90.0
@export var arena_right := 550.0
@export var visual_scale := 1.0
@export var move_speed := 195.0
@export var pursuit_speed := 255.0
@export var recovery_speed := 145.0
@export var recovery_hold := 0.14
@export var rest_time := 0.34
@export var sweep_lunge_speed := 210.0
@export var magic_glide_speed := 105.0
@export var arena_ceiling_y := 0.0
@export_category("Combat")
@export var sweep_damage := 4.0
@export var bolt_damage := 3.0
@export var pillar_damage := 4.0
@export var bolt_speed := 340.0
@export var pillar_warning := 1.0
@export var sweep_warning := 0.22
@export var enrage_threshold := 0.75
@export var armor_multiplier := 0.75
@export var slam_bonus := 1.25
@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $Shadow
var hurt_shape: CollisionShape2D
var anim := "Idle"
var elapsed := 0.0
var frame_index := 0
var frame_elapsed := 0.0
var finished := false
var facing := -1.0
var ground_y := 304.0
var state := "intro"
var clock := 0.0
var state_time := 0.0
var last_pattern := ""
var cooldowns: Dictionary = {}
var recent: Array[String] = []
var bag: Array[String] = []
var observed_velocity := Vector2.ZERO
var airborne := 0.0
var aggression := 0.0
var stationary := 0.0
var aim := Vector2.ZERO
var summon_positions: Array[float] = []
var teleport_x := 0.0
var projectiles: Array[Dictionary] = []
var pillars: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var sweep_hit := false
var rage_announced := false
var pending := ""
var combo_used := false
var move_goal := 0.0
var hurt_pending := false
var intro_remaining := 0.0
var glide_speed := 0.0
var recovery_goal := 0.0
var attack_goal := 0.0
var recovery_direction := 1.0
var summon_height := 134.0
var reentry_combo := false
var combo_cooldown := 0.0
var afterimages: Array[Dictionary] = []
var trail_timer := 0.0
var teleport_bursts: Array[Dictionary] = []
var sweep_flashes: Array[Dictionary] = []
var enraged: bool:
	get: return combat_stage >= 2

func _ready() -> void:
	reward_ability = ""
	super._ready()
	ground_y = home.y
	var ceiling := get_parent().get_node_or_null("FinalBossArena/Collision/Ceiling/CollisionShape2D") as CollisionShape2D
	if ceiling != null and ceiling.shape is RectangleShape2D:
		arena_ceiling_y = ceiling.global_position.y + (ceiling.shape as RectangleShape2D).size.y * 0.5 * absf(ceiling.global_scale.y)
	var wall_l := get_parent().get_node_or_null("FinalBossArena/Collision/LeftWall/CollisionShape2D") as CollisionShape2D
	var wall_r := get_parent().get_node_or_null("FinalBossArena/Collision/RightWall/CollisionShape2D") as CollisionShape2D
	if wall_l != null and wall_l.shape is RectangleShape2D:
		combat_wall_left = wall_l.global_position.x + (wall_l.shape as RectangleShape2D).size.x * 0.5 * absf(wall_l.global_scale.x)
	if wall_r != null and wall_r.shape is RectangleShape2D:
		combat_wall_right = wall_r.global_position.x - (wall_r.shape as RectangleShape2D).size.x * 0.5 * absf(wall_r.global_scale.x)
	hurt_shape = damage_area.get_child(0) as CollisionShape2D
	damage_area.add_to_group("FinalBossSwordTarget")
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("9e273d")
	fill.border_color = Color("f6a2a0")
	fill.set_border_width_all(1)
	health_bar.add_theme_stylebox_override("fill", fill)
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 3
	add_child(overlay_layer)
	ritual_overlay = ColorRect.new()
	overlay_layer.add_child(ritual_overlay)
	ritual_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ritual_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ritual_overlay.color = Color(0.04, 0.0, 0.02, 0.0)
	var shield := Node2D.new()
	shield.name = "RitualShieldFX"
	shield.z_index = 5
	add_child(shield)
	shield.draw.connect(_draw_ritual_shield.bind(shield))
	phase_fx = PHASE_FX.new()
	add_child(phase_fx)
	phase_fx.bind_skin(sprite)
	phase_fx.center = Vector2((combat_wall_left+combat_wall_right)*.5,ground_y)
	phase_fx.floor_y = ground_y
	soul_fx = PHASE_FX.new()
	add_child(soul_fx)
	soul_fx.floor_y = ground_y
	combat_audio = LICH_AUDIO.new()
	combat_audio.name = "CombatAudio"
	combat_audio.volume_offset_db = combat_audio_gain_db
	add_child(combat_audio)
	battle_music = LICH_MUSIC.new()
	battle_music.name = "LichMusic"
	add_child(battle_music)
	death_fx = LICH_DEATH_FX.new()
	death_fx.name = "LichDeathFX"
	add_child(death_fx)
	death_material = ShaderMaterial.new()
	death_material.shader = LICH_DEATH_SHADER
	vigil_blast_fx = VIGIL_BLAST_FX.new()
	vigil_blast_fx.name = "VigilBlastFX"
	add_child(vigil_blast_fx)
	reset_pattern()

func reset_pattern() -> void:
	if is_instance_valid(battle_music): battle_music.reset_music()
	if is_instance_valid(death_fx): death_fx.clear()
	death_music_started = false
	if is_instance_valid(sprite) and is_instance_valid(phase_fx):
		sprite.material = phase_fx.finish_material
		sprite.modulate = Color.WHITE
		sprite.self_modulate = Color.WHITE
		sprite.rotation = 0.0
		sprite.position.y = 0.0
		shadow.modulate.a = 0.48
	vigil_cues.clear()
	if is_instance_valid(vigil_blast_fx): vigil_blast_fx.hide()
	if is_instance_valid(combat_audio): combat_audio.vigil_mix = false
	if is_instance_valid(combat_audio): combat_audio.stop_all()
	_lock_player(false)
	if is_instance_valid(phase_fx):
		phase_fx.clear()
		phase_fx.skin(0,0,0)
	if is_instance_valid(soul_fx): soul_fx.clear()
	visual_phase = 1
	phase_visual_time = 0.0
	eclipse_hit = false
	global_position = home
	facing = -1.0
	clock = 0.0
	cooldowns.clear()
	recent.clear()
	bag.assign(PATTERNS)
	last_pattern = ""
	projectiles.clear()
	pillars.clear()
	impacts.clear()
	summon_positions.clear()
	observed_velocity = Vector2.ZERO
	stationary = 0.0
	airborne = 0.0
	aggression = 0.0
	rage_announced = false
	hurt_pending = false
	pending = ""
	combo_used = false
	glide_speed = 0.0
	recovery_goal = home.x
	attack_goal = home.x
	recovery_direction = 1.0
	summon_height = 134.0
	reentry_combo = false
	combo_cooldown = 0.0
	afterimages.clear()
	teleport_bursts.clear()
	sweep_flashes.clear()
	trail_timer = 0.0
	announced_stage = 1
	phase_bolt_cycle = 0
	phase_ruin_cycle = 0
	ultimate_started = false
	ultimate_finished = false
	ritual_reposition_started = false
	ritual_step = 0
	ritual_event = 0
	special.clear()
	current_pattern = ""
	dash_count = 0
	dash_pause = 0.0
	pose_lean = 0.0
	pose_stretch = Vector2.ONE
	pose_lift = 0.0
	if is_instance_valid(ritual_overlay): ritual_overlay.color.a = 0.0
	state = "intro"
	state_time = 0.0
	_play("TeleportIn")
	queue_redraw()

func _play(name_value: String) -> void:
	anim = name_value
	elapsed = 0.0
	frame_elapsed = 0.0
	frame_index = 0
	finished = false
	_sync_frame()

func _sync_frame() -> void:
	var info: Dictionary = DATA.ANIMS[anim]
	var cell := Vector2(info.cell[0], info.cell[1])
	var pivot := Vector2(info.pivot[0], info.pivot[1])
	for s in [sprite, shadow]:
		s.texture = DATA.BODY[anim] if s == sprite else DATA.SHADOW[anim]
		s.region_rect = Rect2(Vector2(cell.x * frame_index, 0), cell)
		s.flip_h = facing < 0.0
		s.scale = Vector2.ONE * visual_scale
		s.offset = Vector2((cell.x * 0.5 - pivot.x) * facing, cell.y * 0.5 - pivot.y)
	_update_hurtbox()

func _frame_duration() -> float:
	return float(DATA.ANIMS[anim].ms[frame_index]) / 1000.0

func _advance_animation(delta: float) -> void:
	if finished:
		return
	elapsed += delta
	frame_elapsed += delta
	while frame_elapsed >= _frame_duration() and not finished:
		frame_elapsed -= _frame_duration()
		var info: Dictionary = DATA.ANIMS[anim]
		if frame_index + 1 >= int(info.frames):
			if info.loop:
				frame_index = 0
			else:
				finished = true
				break
		else:
			frame_index += 1
		_sync_frame()
		_frame_event()

func _frame_event() -> void:
	if state != "attack":
		return
	if anim == "Cast" and frame_index == 6:
		if current_pattern == "Eclipse": _spawn_eclipse()
		else: _fire_bolts()
	if anim == "StaffSweep" and frame_index == 5:
		if current_pattern == "StaffSweep": _sfx(&"staff_sweep", global_position)
		impact_occurred.emit(2.0)
		sweep_flashes.append({"pos": global_position, "facing": facing, "age": 0.0})
		if current_pattern == "RuinSlash": _spawn_ruin()
	if anim == "Summon" and frame_index == 6:
		if current_pattern == "SwordRain":
			_spawn_swords()
			return
		if current_pattern == "CondemnedHand":
			_spawn_hand()
			return
		if current_pattern == "Legion":
			_spawn_legion()
			return
		# Affects the already telegraphed, locked positions. The real circle FX plays at the staff event.
		if not summon_positions.is_empty():
			_sfx(&"column_warn", Vector2(summon_positions[0], ground_y), pillar_warning)
		for x in summon_positions:
			pillars.append({"pos": Vector2(x, ground_y), "age": 0.0, "hit": false, "height": summon_height})

func _intangible() -> bool:
	return is_dead or hp <= 0.0 or state in ["intro", "false_victory", "ritual", "ritual_entry", "ritual_eclipse", "phase_change", "exhausted"] or anim == "TeleportOut" or anim == "TeleportIn"

func _update_hurtbox() -> void:
	if not is_instance_valid(hurt_shape):
		return
	var boxes = DATA.ANIMS[anim].hurtbox
	var box = null if boxes == null else boxes[frame_index]
	var tangible: bool = not _intangible() and box != null
	damage_area.set_deferred("monitorable", tangible)
	if not tangible:
		return
	var rect := _world_box(box).grow(3.0)
	var shape := hurt_shape.shape as RectangleShape2D
	shape.set_deferred("size", rect.size)
	hurt_shape.set_deferred("position", rect.get_center() - global_position)

func _world_box(box: Array) -> Rect2:
	var p := Vector2(float(box[0]) - 96.0, float(box[1]) - 164.0)
	var size_value := Vector2(box[2], box[3]) * visual_scale
	p *= visual_scale
	if facing < 0:
		p.x = -p.x - size_value.x
	return Rect2(global_position + p, size_value)

func _face(x: float) -> void:
	if absf(x - global_position.x) > 8.0:
		var next := signf(x - global_position.x)
		if next != facing:
			facing = next
			_sync_frame()

func _physics_process(delta: float) -> void:
	if is_dead: return
	if not update_boss(delta):
		if is_instance_valid(battle_music) and (SceneManager.is_transitioning or SaveManager.is_loading):
			battle_music.reset_music(false)
		return
	if lich_music_enabled and is_instance_valid(battle_music) and battle_music.last_event == "idle" and hp > 0.0 and not ultimate_started:
		battle_music.start_stage(announced_stage)
	clock += delta
	state_time += delta
	_observe(delta)
	# Phase transitions preempt old patterns and clear their hazards.
	if state not in ["intro", "false_victory", "ritual", "ritual_entry", "ritual_eclipse", "phase_change", "exhausted"]:
		if hp <= 0.0 and not ultimate_started:
			_begin_false_victory()
		elif combat_stage > announced_stage:
			_enter_stage(combat_stage)
	# Only accelerate the follow-through, never the pre-hit warning or the active sweep frames.
	var rate := intro_animation_rate if state == "intro" else 1.0
	if state == "attack" and ((anim == "StaffSweep" and frame_index >= 7) or (anim == "Cast" and frame_index >= 7) or (anim == "Summon" and frame_index >= 7)):
		rate = lerpf(1.0, 1.5 if enraged else 1.3, clampf((frame_index - 7.0) / 4.0, 0.0, 1.0))
	# Move before advancing to keep the active frame and the attack origin synchronized.
	if state == "attack":
		_attack_motion(delta)
	if state in ["false_victory", "exhausted"]:
		_tick_exhausted_pose()
	elif state != "windup" and not (state == "spectral_dash" and not dash_launched and frame_index >= 2):
		_advance_animation(delta * rate)
	_update_effects(delta)
	_update_special(delta)
	# A fatal hit must never turn into victory in the same physics tick.
	if target.hp <= 0.0:
		return
	_update_visual_trails(delta)
	match state:
		"intro":
			_lock_player(true)
			if finished:
				if anim == "TeleportIn":
					_play("Taunt")
				else:
					_rest(0.9)
					_lock_player(false)
		"false_victory":
			if state_time >= 0.45: hud.hide()
			if state_time >= FALSE_VICTORY_DURATION:
				_start_ritual()
		"ritual_entry":
			_ritual_entry_tick(delta)
		"ritual_eclipse":
			_ritual_eclipse_tick()
		"ritual":
			_ritual_tick()
		"phase_change":
			_phase_change_tick(delta)
		"spectral_dash":
			_dash_tick(delta)
		"exhausted":
			if state_time >= EXHAUSTION_DURATION and target.hp > 0.0:
				_die()
				return
		"rest":
			_face(target.global_position.x)
			if state_time >= intro_remaining:
				if enraged and not rage_announced:
					rage_announced = true
					state = "rage"
					_play("Taunt")
				elif hurt_pending:
					hurt_pending = false
					state = "hurt"
					_play("Hurt")
				elif combat_stage < 3 and reentry_combo and clock >= combo_cooldown and not _pillars_dangerous() and projectiles.size() <= 2 and not _phase_projectile_pending():
					reentry_combo = false
					combo_cooldown = clock + 4.5
					if absf(target.global_position.x - global_position.x) < 110.0:
						_prepare_attack("StaffSweep")
					else:
						_prepare_attack("Cast")
				elif combat_stage == 3 and not special.is_empty() and not _phase_projectile_pending() and not special_followup_used and state_time >= 0.65 and absf(target.global_position.x - global_position.x) < 95.0 and clock >= float(cooldowns.get("StaffSweep", 0.0)):
					special_followup_used = true
					_prepare_attack("StaffSweep")
				elif not _pillars_dangerous() and projectiles.size() <= 2 and special.is_empty() and not _phase_projectile_pending():
					_select_and_position()
			# During long-lasting effects or cooldowns, stay mobile at a modest speed.
			if state == "rest" and state_time >= recovery_hold:
				_recovery_glide(delta)
		"windup":
			if state_time >= sweep_warning:
				_begin_attack("StaffSweep")
		"move":
			_face(target.global_position.x)
			if pending == "StaffSweep":
				var side := signf(global_position.x - target.global_position.x)
				if side != 0.0:
					move_goal = _safe_x(_predict_x(0.12) + side * 96.0)
			_glide_to(move_goal, (pursuit_speed if pending == "StaffSweep" else move_speed) * (1.16 if enraged else 1.0), delta)
			if absf(global_position.x - move_goal) < 5.0 or state_time >= 0.84:
				# A close-range sweep is chosen only if the player remains within a plausible reach.
				if pending == "StaffSweep" and absf(target.global_position.x - global_position.x) > 142.0:
					_begin_attack("RuinSlash" if combat_stage == 3 else "Cast")
				else:
					_prepare_attack(pending)
		"attack":
			if anim == "StaffSweep" and current_pattern == "StaffSweep" and not sweep_hit:
				var boxes: Dictionary = DATA.ANIMS.StaffSweep.hitbox
				if boxes.has(str(frame_index + 1)):
					sweep_hit = _damage_rect(_world_box(boxes[str(frame_index + 1)]), sweep_damage)
					if sweep_hit: _sfx(&"staff_hit", target.global_position)
			if finished:
				if anim == "TeleportOut":
					teleport_bursts.append({"pos": global_position, "age": 0.0})
					global_position.x = teleport_x
					teleport_bursts.append({"pos": global_position, "age": 0.0})
					_face(target.global_position.x)
					_play("TeleportIn")
					_sfx(&"teleport_in", global_position)
				elif anim == "TeleportIn":
					reentry_combo = enraged and clock >= combo_cooldown
					_rest(0.25)
				elif combat_stage < 3 and anim == "Cast" and enraged and not combo_used and projectiles.size() <= 2 and not _phase_projectile_pending() and absf(target.global_position.x - global_position.x) < 115.0 and clock >= combo_cooldown and clock >= float(cooldowns.get("StaffSweep", 0.0)):
					combo_used = true
					combo_cooldown = clock + 4.5
					_prepare_attack("StaffSweep")
				else:
					_rest(rest_time * (0.86 if enraged else 1.0))
		"rage", "hurt":
			if finished:
				_rest(0.32)
	_update_pose(delta)
	_update_phase_visuals(delta)
	_apply_contact_damage()
	queue_redraw()

func _update_pose(delta: float) -> void:
	# Subtle root motion around the original feet pivot; the atlas frames and damage events remain intact.
	var lean := 0.0
	var stretch := Vector2.ONE
	var lift := 0.0
	if state == "spectral_dash":
		if not dash_launched:
			var f: float = smoothstep(0.0, 1.0, clampf(state_time / dash_wait, 0.0, 1.0))
			lean = -facing * 0.18 * f
			stretch = Vector2(1.0 + 0.065*f, 1.0 - 0.055*f)
		else:
			lean = facing * 0.16 * clampf(absf(glide_speed)/520.0,0,1)
			stretch = Vector2(1.05,0.97)
	elif state in ["move", "rest"]:
		lean = clampf(glide_speed / 1800.0,-0.09,0.09)
	elif state == "ritual_entry":
		var u := clampf((state_time-ENTRY_CHARGE-ENTRY_PUSH)/ENTRY_GLIDE,0,1)
		lean = facing * 0.10 * sin(u*PI)
		lift = -24.0 * sin(u*PI)
		stretch = Vector2(1.0+0.035*sin(u*PI),1.0-0.025*sin(u*PI))
	elif state == "exhausted":
		# A visible, irreversible loss of strength; no collision or combat changes.
		var fall: float = smoothstep(0.0, EXHAUSTION_DURATION - 0.4, state_time)
		var breath := sin(state_time*TAU/0.85) * (1.0-fall)
		lean = facing * (0.12 + 0.21*fall + 0.018*breath)
		lift = 9.0 + 12.0*fall + 1.3*breath
		stretch = Vector2(1.0+0.04*fall, 1.0-0.13*fall)
		_update_death_visual(state_time, false)
	elif state == "false_victory":
		# False defeat retains its original shorter, restrained posture.
		var fatigue: float = smoothstep(0.0,.32,state_time)
		var breath := sin(state_time*TAU/1.05)
		lean = facing * (.12+.018*breath)*fatigue
		lift = (9.0+1.6*breath)*fatigue
		stretch = Vector2(1.0+.018*breath*fatigue,1.0-.065*fatigue+.016*breath*fatigue)
	elif state == "ritual":
		lift = -5.0 * sin(state_time*2.2) * smoothstep(0,1,state_time)
	elif state == "attack" and anim == "StaffSweep":
		lean = facing * (0.07 if frame_index >= 5 and frame_index <= 8 else -0.035)
	var blend := 1.0-exp(-delta*15.0)
	pose_lean = lerpf(pose_lean,lean,blend)
	pose_stretch = pose_stretch.lerp(stretch,blend)
	pose_lift = lerpf(pose_lift,lift,blend)
	sprite.rotation = pose_lean
	sprite.scale = pose_stretch * visual_scale
	sprite.position.y = pose_lift

func _rest(seconds: float) -> void:
	_lock_player(false)
	state = "rest"
	state_time = 0.0
	intro_remaining = seconds
	glide_speed = 0.0
	recovery_goal = global_position.x
	if is_instance_valid(target):
		var direction := signf(global_position.x - target.global_position.x)
		if direction == 0.0:
			direction = -facing
		var distance := absf(global_position.x - target.global_position.x)
		# Retreat out of contact range, then pressure the player again.
		recovery_direction = direction if distance < 100.0 else -direction
		recovery_goal = _safe_x(global_position.x + recovery_direction * (85.0 if distance < 100.0 else 100.0))
	_play("Idle")

func _glide_to(goal: float, speed_value: float, delta: float) -> void:
	goal = _safe_x(goal)
	var dx := goal - global_position.x
	var desired := signf(dx) * minf(speed_value, absf(dx) * 12.0)
	glide_speed = move_toward(glide_speed, desired, 1350.0 * delta)
	global_position.x = clampf(move_toward(global_position.x, goal, absf(glide_speed) * delta), _dash_left(), _dash_right())

func _recovery_glide(delta: float) -> void:
	# No standing still while waiting for a spell or its cooldown to finish.
	if absf(global_position.x - recovery_goal) <= 8.0:
		var dx := target.global_position.x - global_position.x
		var direction := signf(dx) if absf(dx) > 115.0 else -signf(dx)
		if direction == 0.0:
			direction = recovery_direction
		var next := _safe_x(global_position.x + direction * 90.0)
		if absf(next - global_position.x) < 20.0:
			next = _safe_x(global_position.x - direction * 90.0)
		recovery_goal = next
	if anim != "Float":
		_play("Float")
	_glide_to(recovery_goal, recovery_speed * (1.15 if enraged else 1.0), delta)

func _pillars_dangerous() -> bool:
	for p in pillars:
		if p.age < pillar_warning + 0.55:
			return true
	return false

func _attack_motion(delta: float) -> void:
	# Target and facing are locked at startup; the lunge never homes after the tell.
	if anim == "StaffSweep" and frame_index < 4:
		_glide_to(attack_goal, sweep_lunge_speed * (1.1 if enraged else 1.0), delta)
	elif anim in ["Cast", "Summon"]:
		var event_frame := 6
		# Drift with the original spell pose, stop on the release frame.
		if frame_index < event_frame or frame_index >= event_frame + 2:
			_glide_to(attack_goal, magic_glide_speed * (1.15 if enraged else 1.0), delta)
	else:
		glide_speed = 0.0

func _update_visual_trails(delta: float) -> void:
	for entries in [afterimages, teleport_bursts, sweep_flashes]:
		for i in range(entries.size() - 1, -1, -1):
			entries[i].age += delta
			if entries[i].age > (0.22 if entries == afterimages else 0.55):
				entries.remove_at(i)
	trail_timer += delta
	if ((state in ["move", "rest", "attack", "spectral_dash"] and not _intangible()) or state == "ritual_entry") and absf(glide_speed) > 60.0 and trail_timer > 0.055:
		trail_timer = 0.0
		afterimages.append({"pos": global_position, "age": 0.0, "texture": sprite.texture, "region": sprite.region_rect, "offset": sprite.offset, "facing": facing, "rotation": sprite.rotation, "scale": pose_stretch})
		if afterimages.size() > 5:
			afterimages.pop_front()

func _observe(delta: float) -> void:
	var alpha := 1.0 - exp(-delta * 2.2)
	observed_velocity = observed_velocity.lerp(target.velocity, alpha)
	stationary = lerpf(stationary, 1.0 if absf(target.velocity.x) < 25.0 else 0.0, alpha)
	airborne = lerpf(airborne, 0.0 if target.is_on_floor() else 1.0, alpha)
	aggression = maxf(0.0, aggression - delta * 0.12)

func _predict_x(seconds: float) -> float:
	return clampf(target.global_position.x + clampf(observed_velocity.x * seconds, -48.0, 48.0), arena_left, arena_right)

func _safe_x(x: float) -> float:
	return clampf(x, arena_left, arena_right)

func _choose_attack() -> String:
	var dist := absf(target.global_position.x - global_position.x)
	var edge := minf(target.global_position.x - arena_left, arena_right - target.global_position.x) < 45.0
	var weights := {"StaffSweep": 1.6 + 4.2 * clampf(1.0 - dist / 150.0, 0.0, 1.0) + aggression, "Cast": 0.9 + 2.5 * clampf(dist / 250.0, 0.0, 1.0) + airborne, "Summon": 1.0 + stationary * 2.0 + (1.0 if edge else 0.0), "TeleportOut": 1.05 + aggression * 1.8 + (1.4 if edge else 0.0)}
	var patterns: Array[String] = FINAL_PATTERNS if combat_stage == 3 else PATTERNS
	if combat_stage == 3:
		weights = {"StaffSweep": 4.0 if dist < 115.0 else 0.35, "SwordRain": 1.4 + stationary, "Eclipse": 1.2 + aggression, "RuinSlash": 1.5 + airborne, "Legion": 1.2 + stationary, "SpectralDash": 2.3 + clampf(dist / 200.0, 0.0, 1.0), "CondemnedHand": 1.5 + stationary}
	var choices: Array[String] = []
	for name_value in patterns:
		if (combat_stage != 3 or name_value != "StaffSweep" or dist < 150.0) and name_value != last_pattern and clock >= float(cooldowns.get(name_value, 0.0)) and (name_value != "Summon" or pillars.is_empty()):
			choices.append(name_value)
	if choices.is_empty():
		return ""
	var total := 0.0
	for name_value in choices:
		var w: float = weights[name_value] * (1.45 if bag.has(name_value) else 0.65)
		if recent.count(name_value) >= 2:
			w *= 0.45
		weights[name_value] = w
		total += w
	var roll := randf() * total
	for name_value in choices:
		roll -= float(weights[name_value])
		if roll <= 0.0:
			return name_value
	return choices.back()

func _select_and_position() -> void:
	combo_used = false
	pending = _choose_attack()
	if pending.is_empty():
		return
	if pending != "StaffSweep" and pending != "Cast":
		_prepare_attack(pending)
		return
	var preferred := 96.0 if pending == "StaffSweep" else 142.0
	var x := _predict_x(0.12)
	var side := signf(global_position.x - x)
	if side == 0.0:
		side = -facing
	if absf(_safe_x(x + side * preferred) - x) < preferred * 0.65:
		side = -side
	move_goal = _safe_x(x + side * preferred)
	if absf(global_position.x - move_goal) < 12.0:
		_prepare_attack(pending)
	else:
		state = "move"
		glide_speed = 0.0
		state_time = 0.0
		_play("Float")

func _prepare_attack(name_value: String) -> void:
	if name_value == "StaffSweep":
		_face(_predict_x(0.10))
		state = "windup"
		state_time = 0.0
		_play("StaffSweep")
		_sfx(&"staff_charge", global_position, sweep_warning)
	else:
		_begin_attack(name_value)

func _begin_attack(name_value: String) -> void:
	state = "attack"
	state_time = 0.0
	current_pattern = name_value
	if NEW_ANIMS.has(name_value): special_followup_used = false
	sweep_hit = false
	# The sweep direction stays fixed after the warning.
	if name_value != "StaffSweep":
		_face(_predict_x(0.12))
	last_pattern = name_value
	recent.append(name_value)
	if recent.size() > 4:
		recent.pop_front()
	bag.erase(name_value)
	if bag.is_empty():
		bag.assign(FINAL_PATTERNS if combat_stage == 3 else PATTERNS)
	cooldowns[name_value] = clock + (4.2 if name_value == "Summon" else (3.1 if name_value == "TeleportOut" else 1.1))
	aim = Vector2(_predict_x(0.18), target.global_position.y - 29.0 + clampf(observed_velocity.y * 0.10, -22.0, 22.0))
	summon_positions.clear()
	glide_speed = 0.0
	attack_goal = global_position.x
	if name_value == "StaffSweep":
		var gap := (target.global_position.x - global_position.x) * facing
		attack_goal = _safe_x(global_position.x + facing * clampf(gap - 60.0, 0.0, 42.0))
	elif name_value in ["Cast", "Summon"]:
		var gap := absf(target.global_position.x - global_position.x)
		var direction := -facing if gap < 125.0 else facing
		attack_goal = _safe_x(global_position.x + direction * (55.0 if enraged else 42.0))
	if name_value == "Summon":
		# Snapshot height when the spell is cast; crossing 50% cannot change a telegraph already on the ground.
		summon_height = maxf(134.0, ground_y - arena_ceiling_y) if enraged else 134.0
		var x := _predict_x(0.18)
		summon_positions.append(x)
		if enraged:
			# A second column is separated from the first; gaps always remain.
			var side := -1.0 if x > (arena_left + arena_right) * 0.5 else 1.0
			summon_positions.append(_safe_x(x + side * 100.0))
	if name_value == "TeleportOut":
		var x := target.global_position.x
		var preferred := -signf(global_position.x - x)
		if preferred == 0.0:
			preferred = 1.0
		teleport_x = _safe_x(x + preferred * 125.0)
		if absf(teleport_x - x) < 100.0:
			teleport_x = _safe_x(x - preferred * 125.0)
	if name_value == "SpectralDash":
		state = "spectral_dash"
		dash_count = 0
		_setup_dash()
	else:
		if NEW_ANIMS.has(name_value):
			attack_goal = _safe_x(global_position.x - facing * 38.0)
		_play(NEW_ANIMS.get(name_value, name_value))
	if name_value == "Cast": _sfx(&"bolt_charge", global_position)
	if name_value == "TeleportOut": _sfx(&"teleport_out", global_position)
	attack_started.emit(StringName(name_value))

func _player_rect() -> Rect2:
	return Rect2(target.global_position + Vector2(-9, -56), Vector2(19, 56))

func _damage_rect(rect: Rect2, damage: float) -> bool:
	if is_instance_valid(target) and target.hp > 0.0 and rect.intersects(_player_rect()):
		return target.take_damage(damage, rect.get_center())
	return false

func _apply_contact_damage() -> bool:
	if not active or not is_instance_valid(target) or is_dead:
		return false
	# Shield protects the Lich, not the player. Initial repulsion stays damage-free.
	var dangerous_ritual := state == "ritual_eclipse" or (state == "ritual" and state_time < RITUAL_REPOSITION_START) or (state == "ritual_entry" and state_time >= ENTRY_CHARGE+ENTRY_PUSH)
	if _intangible() and not dangerous_ritual:
		return false
	# Only torso, not staff, cape or transparent pixels.
	var did_hit := _damage_rect(Rect2(global_position + Vector2(-24, -109) * visual_scale, Vector2(48, 101) * visual_scale), contact_attack_damage)
	if did_hit: _sfx(&"contact", target.global_position)
	return did_hit

func _phase_projectile_pending() -> bool:
	for p in projectiles:
		if p.get("phase_bolt", false): return true
	for h in special:
		if h.kind == "ruin" and h.has("ritual_path"): return true
	return false

func _fire_bolts() -> void:
	if combat_stage == 2:
		# Teach the simpler profiles, staggered instead of a simultaneous fan.
		var profiles := ["swoop", "rise", "surge"]
		for i in range(2):
			var profile: String = profiles[(phase_bolt_cycle + i) % profiles.size()]
			var before := projectiles.size()
			_spawn_ritual_bolt(false, false, profile)
			if projectiles.size() > before:
				projectiles.back().age -= i * 1.0
				projectiles.back()["phase_bolt"] = true
		phase_bolt_cycle = (phase_bolt_cycle + 1) % profiles.size()
		return
	var origin := global_position + Vector2(92.0 * facing, -89.0) * visual_scale
	var direction := (aim - origin).normalized()
	if direction.x * facing < 0.0 or direction.is_zero_approx():
		direction = Vector2(facing, 0.15).normalized()
	_sfx(&"bolt_fire", origin)
	var angles := [-0.17, 0.0, 0.17] if enraged else [0.0]
	for angle in angles:
		projectiles.append({"pos": origin, "vel": direction.rotated(angle) * bolt_speed, "age": 0.0})

func _update_effects(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var was_warning: bool = p.age < 0.0
		p.age += delta
		if p.age < 0.0:
			if p.get("ritual", false) and p.age >= -RITUAL_BOLT_WARN and not p.get("audio_warned", false):
				p["audio_warned"] = true
				_sfx(&"bolt_charge", p.pos, RITUAL_BOLT_WARN)
			continue
		if was_warning and p.get("ritual",false):
			if absf(target.global_position.x-float(p.pos.x)) < RITUAL_BOLT_CLEARANCE:
				projectiles.remove_at(i)
				continue
		if was_warning:
			if p.has("ritual_path"):
				_sfx(StringName("bolt_" + String(p.ritual_path)), p.pos)
			else:
				_sfx(&"bolt_fire", p.pos)
		if p.has("ritual_path"):
			# The entire trajectory is frozen at the tell. No homing after launch.
			var previous: Vector2 = p.pos
			p.pos = _ritual_bolt_position(p, float(p.age))
			p.vel = (Vector2(p.pos)-previous)/maxf(delta,0.0001)
		else:
			p.pos += p.vel * delta
		if _damage_rect(Rect2(p.pos - Vector2(11, 9), Vector2(22, 18)), bolt_damage) or p.pos.y >= ground_y:
			_sfx(&"bolt_impact", p.pos)
			impacts.append({"pos": p.pos, "age": 0.0})
			projectiles.remove_at(i)
		elif p.age > (3.4 if p.has("ritual_path") else 2.5) or p.pos.x < 10.0 or p.pos.x > 630.0 or p.pos.y < 4.0:
			projectiles.remove_at(i)
	for i in range(pillars.size() - 1, -1, -1):
		var p: Dictionary = pillars[i]
		p.age += delta
		var warning := float(p.get("warning", pillar_warning))
		var active_time := float(p.get("active", 0.55))
		if p.age >= warning and p.age - delta < warning:
			_sfx(&"column_eruption", p.pos, active_time)
			impact_occurred.emit(3.0)
		if p.age >= warning + active_time and p.age - delta < warning + active_time:
			_sfx(&"column_decay", p.pos)
		if p.age >= warning and p.age < warning + active_time and not p.hit:
			p.hit = _damage_rect(_pillar_rect(p), pillar_damage)
		if p.age >= warning + active_time + 0.20:
			pillars.remove_at(i)
	for i in range(impacts.size() - 1, -1, -1):
		impacts[i].age += delta
		if impacts[i].age >= 0.46:
			impacts.remove_at(i)

func _pillar_rect(p: Dictionary) -> Rect2:
	var height := float(p.get("height", 134.0))
	return Rect2(p.pos - Vector2(23, height), Vector2(46, height))

func _fx(name_value: String, point: Vector2, age: float, angle: float = 0.0) -> void:
	var info: Dictionary = DATA.FX[name_value]
	var total := 0.0
	for ms in info.ms:
		total += float(ms) / 1000.0
	var t := fposmod(age, total) if info.loop else minf(age, total - 0.001)
	var index := 0
	for ms in info.ms:
		if t < float(ms) / 1000.0:
			break
		t -= float(ms) / 1000.0
		index += 1
	index = mini(index, int(info.frames) - 1)
	var cell := Vector2(info.cell[0], info.cell[1])
	var pivot := Vector2(info.pivot[0], info.pivot[1])
	draw_set_transform(to_local(point), angle)
	draw_texture_rect_region(DATA.EFFECT[name_value], Rect2(-pivot, cell), Rect2(Vector2(index * cell.x, 0), cell))
	draw_set_transform(Vector2.ZERO)

func _glow(point: Vector2, radius: float, strength: float) -> void:
	for i in range(5, 0, -1):
		draw_circle(point, radius * float(i) / 5.0, Color(0.95, 0.025, 0.14, strength * 0.09), true, -1.0, true)

func _rune(at: Vector2, radius: float, t: float, alpha: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.32))
	for r in [radius, radius * 0.82, radius * 0.47]:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.16, 0.30, alpha * 0.35), 4.0, true)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.64, 0.48, alpha * 0.9), 1.0, true)
	for i in range(12):
		var a := float(i) * TAU / 12.0 + t * 0.6
		var v := Vector2.from_angle(a)
		draw_line(v * radius * 0.63, v * radius * 0.79, Color(1, 0.67, 0.52, alpha), 1.4, true)
		if i % 2 == 0:
			draw_line(v * radius * 0.47, Vector2.from_angle(a + TAU / 3.0) * radius * 0.47, Color(1, 0.28, 0.40, alpha * 0.7), 1.0, true)
	draw_set_transform(Vector2.ZERO)

func _embers(at: Vector2, t: float, height: float, spread: float, alpha: float, count: int = 18) -> void:
	for i in range(count):
		var f := fposmod(float(i) * 0.381966 + t * (0.7 + float(i % 4) * 0.12), 1.0)
		var x := sin(float(i) * 13.71 + t * 3.0) * spread * (0.4 + f * 0.6)
		var pos := at + Vector2(x, -height * f)
		var a := alpha * sin(f * PI)
		draw_line(pos, pos + Vector2(1.0, 3.0 + float(i % 3)), Color(1, 0.26, 0.32, a * 0.48), 3.0, true)
		draw_rect(Rect2(pos, Vector2(1.5, 2.5)), Color(1, 0.76, 0.53, a))

func _draw_extra_fx() -> void:
	for image in afterimages:
		# Flip the atlas region through the canvas transform; keep the original proportions.
		draw_set_transform(to_local(image.pos), float(image.get("rotation",0.0)), Vector2(image.facing, 1.0) * Vector2(image.get("scale",Vector2.ONE)) * visual_scale)
		var offset := Vector2(image.offset.x * image.facing, image.offset.y)
		draw_texture_rect_region(image.texture, Rect2(offset - image.region.size * 0.5, image.region.size), image.region, Color(1.0, 0.16, 0.35, 0.34 * (1.0 - image.age / 0.22)))
		draw_set_transform(Vector2.ZERO)
	for burst in teleport_bursts:
		var at := to_local(burst.pos)
		var f := clampf(burst.age / 0.55, 0.0, 1.0)
		_glow(at - Vector2(0, 52), 35.0 * (1.0 - f * 0.45), 0.9 * (1.0 - f))
		_rune(at, 24.0 + f * 18.0, clock, 1.0 - f)
		_embers(at, burst.age, 105.0, 27.0, 1.0 - f, 30)
	for flash in sweep_flashes:
		var f := clampf(flash.age / 0.45, 0.0, 1.0)
		var center := to_local(flash.pos) + Vector2(12 * flash.facing, -67)
		draw_set_transform(center, 0.0, Vector2(flash.facing, 1.0))
		var frame := mini(11, int(f * 12.0))
		_atlas(STAFF_ATLAS, Vector2(192,144), maxi(0,frame-2), Rect2(-100,-74,200,148),Color(0.75,0.10,0.24,0.30*(1.0-f)))
		_atlas(V14_STAFF, Vector2(128,80), mini(14,int(f*15)), Rect2(-60,-52,150,105))
		_atlas(V14_BLOOD, Vector2(128,128), mini(15,int(f*16)), Rect2(0,-50,92,92),Color(1,1,1,0.72))
		for k in range(28):
			var angle := lerpf(-1.1, 1.3, fposmod(k*0.618,1.0))
			var travel := f * (18.0 + float(k%7)*6.0)
			var v := Vector2.from_angle(angle)
			var pos := Vector2(v.x*78.0,v.y*48.0) + v*travel + Vector2(0,32*f*f)
			var fade := (1.0-f)*0.9
			if f > float(k%5)*0.04:
				draw_line(pos-v*(4.0+float(k%4)*2.0),pos,Color(0.68,0.015,0.10,fade),3.0,false)
				draw_rect(Rect2(pos,Vector2(2,2)),Color(1.0,0.35,0.40,fade))
		draw_set_transform(Vector2.ZERO)
	if active and not _intangible():
		_rune(Vector2(0, -3), 26.0, clock * 0.8, 0.29 if not enraged else (0.76 if combat_stage == 3 else 0.51))
		_embers(Vector2(0, -8), clock * 0.52, 87.0, 28.0, 0.55 if not enraged else 0.85, 24 if combat_stage == 3 else 12)

func _draw_ritual_shield(shield: Node2D) -> void:
	if state not in ["ritual", "ritual_eclipse"] or is_dead: return
	var strength: float = 1.0 if state == "ritual_eclipse" else smoothstep(0.0,0.5,RITUAL_DURATION-state_time)
	var center := Vector2(0,-61)
	var radius := 79.0 + 2.0*sin(clock*3.0)
	shield.draw_set_transform(center,clock*0.07)
	shield.draw_texture_rect(V14_SHIELD,Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2),false,Color(1,1,1,strength))
	shield.draw_set_transform(Vector2.ZERO)
	for i in range(4):
		shield.draw_arc(center,radius-i*1.6,0,TAU,80,Color(1,0.08+0.04*i,0.23,0.19*strength),2.0,true)
	for i in range(12):
		var ang := clock*0.7+i*TAU/12.0
		shield.draw_arc(center,radius-7.0,ang,ang+0.26,10,Color(1,0.35,0.32,0.65*strength),1.5,true)

func _draw() -> void:
	var shield := get_node_or_null("RitualShieldFX") as Node2D
	if shield != null: shield.queue_redraw()
	if is_dead:
		return
	var crimson := Color(1.0, 0.25, 0.35, 0.8)
	_draw_extra_fx()
	_draw_special()
	if (state == "ritual" and ritual_reposition_started) or state == "ritual_eclipse":
		_draw_shelters()
	if state == "attack" and anim == "Cast" and frame_index < 6:
		var origin := Vector2(92 * facing, -89) * visual_scale
		var power := float(frame_index + 1) / 6.0
		_glow(origin, 8.0 + power * 12.0, power)
		draw_arc(origin, 5.0 + power * 6.0, clock * 4.0, clock * 4.0 + PI * 1.6, 24, Color(1, 0.38, 0.36, 0.95), 1.6, true)
		draw_circle(origin, 2.0 + power * 2.5, Color(1, 0.85, 0.63, 0.95), true, -1.0, true)
	if state == "attack" and anim in ["TeleportOut","TeleportIn"]:
		var progress := clampf(float(frame_index)/8.0,0,1)
		var index := mini(23,int(progress*24.0))
		var opacity: float = 1.0-smoothstep(0.35,0.75,progress) if anim == "TeleportIn" else smoothstep(0.0,0.3,progress)
		_atlas(V14_RIFT,Vector2(64,128),index,Rect2(-34,-126,68,126),Color(1,1,1,opacity))
	if state == "attack" and anim == "Summon" and current_pattern == "Summon" and frame_index < 6:
		for x in summon_positions:
			var at := to_local(Vector2(x, ground_y))
			_rune(at, 23.0, clock, 0.45)
	for p in projectiles:
		var at := to_local(p.pos)
		if p.age < 0.0:
			if p.age < -RITUAL_BOLT_WARN: continue
			var charge: float = smoothstep(-RITUAL_BOLT_WARN,0.0,float(p.age))
			_glow(at,15.0+charge*12.0,0.55+charge*0.45)
			var tell_angle: float = p.vel.angle()
			if p.has("ritual_path"):
				var future := _ritual_bolt_position(p,0.36)
				tell_angle = (future-Vector2(p.pos)).angle()
			_fx("SoulBolt",p.pos,clock,tell_angle)
			draw_arc(at,11.0+charge*6.0,clock*5.0,clock*5.0+TAU,30,Color(1,0.62,0.42,0.8),1.3,true)
			continue
		var dir: Vector2 = p.vel.normalized()
		var normal := dir.orthogonal()
		_glow(at, 17.0, 0.85)
		for strand in range(3):
			var tail := PackedVector2Array()
			for j in range(13):
				var f := float(j) / 12.0
				tail.append(at - dir * minf(44.0, p.age * bolt_speed) * f + normal * sin(f * 7.0 + p.age * 24.0 + strand * 2.1) * 4.0 * f)
			draw_polyline(tail, Color(1, 0.13, 0.28, 0.38), 5.0, true)
			draw_polyline(tail, Color(1, 0.57, 0.44, 0.62), 1.3, true)
		_fx("SoulBolt", p.pos, p.age, p.vel.angle())
		draw_set_transform(at, p.vel.angle())
		_atlas(V14_BOLT,Vector2(128,128),int(p.age*16)%4,Rect2(-32,-17,48,34),Color(1,1,1,0.82))
		draw_set_transform(Vector2.ZERO)
	for p in impacts:
		var at := to_local(p.pos)
		var f := clampf(p.age / 0.46, 0.0, 1.0)
		_glow(at, 20.0, 1.0 - f)
		draw_arc(at, 3.0 + 22.0 * f, 0.0, TAU, 32, Color(1, 0.42, 0.32, 0.8 * (1.0 - f)), 2.0, true)
		for j in range(12):
			var v := Vector2.from_angle(j * TAU / 12.0 + 0.3)
			draw_line(at + v * (4.0 + f * 21.0), at + v * (8.0 + f * 26.0), Color(1, 0.79, 0.54, 1.0 - f), 1.4, true)
		_fx("SoulBolt_Impact", p.pos, p.age)
	for p in pillars:
		var at := to_local(p.pos)
		var height := float(p.get("height", 134.0))
		var warning := float(p.get("warning", pillar_warning))
		var active_time := float(p.get("active", 0.55))
		# Hold a readable rune while the warning is active and the column erupts.
		_atlas(V14_RUNE,Vector2(96,96),mini(11,int(p.age*14)),Rect2(at-Vector2(29,13),Vector2(58,26)))
		_rune(at, 25.0, p.age * 1.8, 0.95)
		_embers(at, p.age, 48.0 if p.age < warning else height, 22.0, 0.85, 20)
		draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
		draw_arc(Vector2.ZERO, 23.0, 0.0, TAU, 36, Color(1.0, 0.32, 0.37, 0.85), 1.5, false)
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 32, Color(0.95, 0.15, 0.24, 0.65), 1.0, false)
		draw_set_transform(Vector2.ZERO)
		if p.age < warning:
			draw_arc(at - Vector2(0, 3), 25.0, PI, PI + PI * clampf(p.age / warning, 0.0, 1.0), 32, crimson, 1.6, true)
		else:
			var fade := clampf((warning + active_time + 0.20 - p.age) / 0.20, 0.0, 1.0)
			# Animated pixel-art flame, with an erupting head and a fading wake.
			var active_age := float(p.age)-warning
			var rise: float = smoothstep(0.0,0.09,active_age)
			# Keep the full collision visibly marked from the first damaging frame.
			var alpha := fade * (0.75 + 0.25*rise)
			var frame := int(active_age*25.0)%12
			_atlas(V14_PILLAR,Vector2(64,128),clampi(5+int(active_age*16),5,15),Rect2(at-Vector2(26,height),Vector2(52,height)),Color(1,1,1,alpha))
			_glow(at-Vector2(0,15),27.0,fade*0.9)
			for j in range(int(20 * height / 134.0)):
				var y := fposmod(float(j*43)-active_age*190.0,height)
				var x := sin(float(j)*14.71+active_age*9.0)*18.0
				draw_line(at+Vector2(x,-y),at+Vector2(x*0.87,-minf(height,y+5.0)),Color(1,0.20,0.28,fade*0.65),1.0,false)

func _on_damage_taken(hit: AttackArea) -> void:
	if _intangible() or combat_stage > announced_stage or hit == null or not is_instance_valid(target) or target.hp <= 0.0 or SaveManager.is_loading or SceneManager.is_transitioning:
		return
	var id := hit.get_instance_id()
	if hit_sources.get(id, -1) == hit.activation_id:
		return
	hit_sources[id] = hit.activation_id
	active = true
	hud.show()
	aggression = minf(1.0, aggression + 0.24)
	var vulnerable := state in ["rest", "hurt", "move"]
	var multiplier := 1.0 if vulnerable else armor_multiplier
	var essence_old_hp := hp
	hp = maxf(0.0, hp - maxf(hit.damage, 0.0) * multiplier)
	# A very large hit cannot skip an entire phase. Normal hits keep their overflow.
	if announced_stage == 1 and hp <= max_hp * STAGE_3_THRESHOLD:
		hp = max_hp * STAGE_2_THRESHOLD
	elif announced_stage == 2 and hp <= 0.0:
		hp = max_hp * STAGE_3_THRESHOLD
	hit.confirm_enemy_damage(self, essence_old_hp - hp)
	health_bar.value = hp
	flash_time = 0.10
	# V51: sem efeito sonoro adicional ao receber dano.
	if hp <= 0.0:
		# Let the next physics tick begin the false victory before any attack updates.
		_update_hurtbox()

func _die() -> void:
	_lock_player(false)
	if is_dead:
		return
	state = "dead"
	if is_instance_valid(vigil_blast_fx): vigil_blast_fx.hide()
	if is_instance_valid(combat_audio): combat_audio.vigil_mix = false
	if is_instance_valid(combat_audio): combat_audio.stop_all()
	_sfx(&"death", global_position)
	if is_instance_valid(phase_fx): phase_fx.clear()
	if is_instance_valid(soul_fx): soul_fx.clear()
	special.clear()
	if is_instance_valid(ritual_overlay): ritual_overlay.color.a = 0.0
	projectiles.clear()
	pillars.clear()
	impacts.clear()
	summon_positions.clear()
	afterimages.clear()
	teleport_bursts.clear()
	sweep_flashes.clear()
	queue_redraw()
	super._die()

func _finish_death() -> void:
	# Keep the authored collapse atlas, followed by a gradual spectral disintegration.
	# Physics is disabled by BossBase; process-frame animation remains visual only.
	if not death_music_started and lich_music_enabled and is_instance_valid(battle_music):
		battle_music.begin_elegy()
		death_music_started = true
	# Ease from the final exhausted posture into the original collapse atlas.
	var exhausted_rotation := sprite.rotation
	var exhausted_lift := sprite.position.y
	var exhausted_scale := sprite.scale
	_play("Death")
	sprite.rotation = exhausted_rotation
	sprite.position.y = exhausted_lift
	sprite.scale = exhausted_scale
	var death_clock := 0.0
	while death_clock < DEATH_ANIMATION_DURATION and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree(): return
		var dt := get_process_delta_time()
		death_clock += dt
		if not finished: _advance_animation(dt * 0.52)
		var settle: float = smoothstep(0.0, 1.4, death_clock)
		sprite.rotation = lerpf(exhausted_rotation, 0.0, settle)
		sprite.position.y = lerpf(exhausted_lift, 0.0, settle)
		sprite.scale = exhausted_scale.lerp(Vector2.ONE * visual_scale, settle)
		_update_death_visual(death_clock, true)
	sprite.hide()
	shadow.hide()
	if is_instance_valid(death_fx): death_fx.clear()
	death_animation_finished.emit()
	# Keep this inert node so the elegy may finish during free player movement.

func _update_death_visual(t: float, dying: bool) -> void:
	if death_material == null: return
	if sprite.material != death_material: sprite.material = death_material
	death_material.set_shader_parameter("design", 9)
	death_material.set_shader_parameter("strength", 1.0)
	death_material.set_shader_parameter("phase_time", clock+t)
	death_material.set_shader_parameter("death_weakness", 1.0 if dying else smoothstep(0.0, EXHAUSTION_DURATION - 0.4, t))
	death_material.set_shader_parameter("dissolve", smoothstep(DEATH_DISSOLVE_START, DEATH_DISSOLVE_END, t) if dying else 0.0)
	if dying:
		shadow.modulate.a = 0.48*(1.0-smoothstep(DEATH_DISSOLVE_START,DEATH_DISSOLVE_END,t))
		if is_instance_valid(death_fx): death_fx.set_dissolve(t, facing, DEATH_DISSOLVE_START, DEATH_ANIMATION_DURATION)
	elif is_instance_valid(death_fx):
		death_fx.set_exhaustion(t, facing, EXHAUSTION_DURATION)


# V8: the final third has its own attack pool. All body poses use the original atlas.
func _clear_hazards(keep_final_blast: bool = false) -> void:
	if is_instance_valid(combat_audio): combat_audio.stop_all(keep_final_blast)
	projectiles.clear()
	pillars.clear()
	special.clear()
	summon_positions.clear()
	impacts.clear()
	reentry_combo = false
	pending = ""

func _enter_stage(next_stage: int) -> void:
	_lock_player(true)
	announced_stage = next_stage
	if lich_music_enabled and is_instance_valid(battle_music): battle_music.begin_transformation()
	rage_announced = next_stage >= 2
	_clear_hazards()
	bag.assign(FINAL_PATTERNS if next_stage == 3 else PATTERNS)
	cooldowns.clear()
	recent.clear()
	last_pattern = ""
	state = "phase_change"
	state_time = 0.0
	phase_visual_from = global_position
	phase_visual_time = 0.6
	phase_fx.origin = global_position
	phase_fx.load_group(3 if next_stage == 2 else 4,-1,INF,true)
	_play("Summon" if next_stage == 2 else "Cast")
	impact_occurred.emit(2.0)
	if next_stage == 2: _sfx(&"stage2_ritual", global_position)

func _phase_change_tick(delta: float) -> void:
	var t := state_time + .6
	if announced_stage == 2:
		if state_time >= 1.25 and state_time - delta < 1.25:
			_sfx(&"stage2_release", global_position)
			if lich_music_enabled and is_instance_valid(battle_music): battle_music.start_stage(2)
	else:
		if state_time >= 0.15 and state_time - delta < 0.15: _sfx(&"stage3_chains", global_position)
		if state_time >= 0.75 and state_time - delta < 0.75: _sfx(&"stage3_necro", global_position)
		if state_time >= 2.15 and state_time - delta < 2.15:
			_sfx(&"stage3_vortex", global_position)
			if lich_music_enabled and is_instance_valid(battle_music): battle_music.start_stage(3)
	phase_visual_time = t
	global_position.y = phase_visual_from.y - 9.0*smoothstep(.75,1.7,t)*(1.0-smoothstep(2.6,3.1,t))
	if t >= 2.65 and anim != "Idle": _play("Idle")
	if t >= 1.85:
		phase_fx.skin(4 if announced_stage == 2 else 6,smoothstep(1.85,2.8,t),clock)
	if announced_stage == 3 and t >= 3.0 and visual_phase < 3:
		visual_phase = 3
		souls_started_at = clock
		soul_fx.load_souls()
	if t >= 4.85:
		visual_phase = announced_stage
		global_position.y = phase_visual_from.y
		phase_fx.clear()
		_rest(.32)
		_lock_player(false)

func _update_phase_visuals(_delta: float) -> void:
	if not is_instance_valid(phase_fx): return
	if state == "phase_change":
		phase_fx.tick(phase_visual_time,global_position)
	elif state == "ritual_entry":
		phase_fx.tick(state_time,global_position)
	elif state == "ritual_eclipse":
		phase_fx.tick(ECLIPSE_FX_START+state_time,global_position)
	elif state == "ritual":
		if ritual_step > RITUAL_WAVES:
			phase_fx.tick(FINAL_FX_START+state_time-RITUAL_BLAST_START,global_position)
	else:
		phase_fx.skin(9 if ultimate_finished else (6 if visual_phase == 3 else 4),1.0 if visual_phase >= 2 else 0.0,clock)
	_update_vigil_tentacles()
	if visual_phase >= 3 and is_instance_valid(soul_fx):
		soul_fx.tick(maxf(0.0,clock-souls_started_at),global_position+Vector2(0,pose_lift))

func _spawn_swords() -> void:
	_sfx(&"sword_materialize", Vector2((arena_left + arena_right) * 0.5, arena_ceiling_y + 48.0))
	var order := [4, 0, 8, 2, 6, 1, 9, 3, 7, 5, 2, 7]
	for i in range(order.size()):
		var x := lerpf(arena_left + 8.0, arena_right - 8.0, float(order[i]) / 9.0)
		special.append({"kind":"sword", "pos":Vector2(x, arena_ceiling_y + 48.0), "age":0.0, "delay":0.75 + i * 0.21, "hit":false})

func _spawn_hand() -> void:
	var dir := facing
	var x := clampf(_predict_x(0.12) - dir * 108.0, combat_wall_left + 18.0, combat_wall_right - 18.0)
	_sfx(&"hand_portal", Vector2(x, ground_y - 48.0))
	special.append({"kind":"hand", "pos":Vector2(x, ground_y-48.0), "age":0.0, "dir":dir, "hit":false})

func _spawn_eclipse() -> void:
	var x := clampf(_predict_x(0.20), arena_left + 105.0, arena_right - 105.0)
	_sfx(&"eclipse_birth", Vector2(x, ground_y - 62.0))
	special.append({"kind":"eclipse", "pos":Vector2(x, ground_y - 62.0), "age":0.0, "hit":false})

func _spawn_ruin() -> void:
	# Reuse the V20 locked trajectories; retain the original two blades and art.
	var profiles := ["feint", "intercept", "arc"]
	for i in range(2):
		var profile: String = profiles[(phase_ruin_cycle + i) % profiles.size()]
		var before := projectiles.size()
		_spawn_ritual_bolt(false, false, profile)
		if projectiles.size() == before: continue
		var h: Dictionary = projectiles.pop_back()
		h.merge({"kind":"ruin", "age":0.0, "delay":RITUAL_BOLT_WARN + i * 1.0, "dir":h.side, "hit":false}, true)
		special.append(h)
	phase_ruin_cycle = (phase_ruin_cycle + 1) % profiles.size()

func _spawn_legion() -> void:
	_sfx(&"legion_portal_open", Vector2((arena_left + arena_right) * 0.5, ground_y))
	for i in range(4):
		var direction := -1.0 if i % 2 else 1.0
		var x := arena_left - 26.0 if direction > 0 else arena_right + 26.0
		special.append({"kind":"ghost", "pos":Vector2(x, ground_y), "age":0.0, "delay":0.8 + i * 0.6, "dir":direction, "hit":false})

func _dash_left() -> float:
	return combat_wall_left + DASH_WALL_MARGIN

func _dash_right() -> float:
	return combat_wall_right - DASH_WALL_MARGIN

func _setup_dash() -> void:
	state_time = 0.0
	dash_hit = false
	dash_launched = false
	dash_flight = 0.0
	dash_pause = 0.0
	dash_wait = 0.90 if dash_count == 0 else 0.78
	dash_origin = global_position.x
	# V57: each charge aims at the player's real side, never the arena midpoint.
	_aim_dash()
	glide_speed = 0.0
	_play("StaffSweep")
	_sfx(&"dash_charge" if dash_count == 0 else &"dash_charge_short", global_position)

# Update only during anticipation. Once launched, dash_goal and facing stay locked.
func _aim_dash() -> void:
	var direction := signf(target.global_position.x - global_position.x)
	if direction == 0.0:
		# Exact horizontal overlap has no preferred side. Keep the visible facing,
		# unless that side is blocked by a wall.
		direction = facing if facing != 0.0 else 1.0
		if (direction > 0.0 and global_position.x >= _dash_right()) or (direction < 0.0 and global_position.x <= _dash_left()):
			direction = -direction
	dash_goal = _dash_right() if direction > 0.0 else _dash_left()
	if direction != facing:
		facing = direction
		_sync_frame()

func _dash_tick(delta: float) -> void:
	if not dash_launched:
		_aim_dash()
		if state_time < dash_wait:
			# Preserve the visible recoil. Near a wall, make room behind the boss
			# rather than launching in the wrong direction or into a zero-length dash.
			var recoil: float = smoothstep(0.0, 0.55, clampf(state_time/dash_wait,0,1))
			var recoil_x := clampf(dash_origin - facing * 13.0 * recoil, _dash_left(), _dash_right())
			if (dash_goal - recoil_x) * facing < 64.0 * recoil:
				recoil_x = clampf(dash_goal - facing * 64.0 * recoil, _dash_left(), _dash_right())
			global_position.x = clampf(move_toward(global_position.x, recoil_x, 180.0 * delta), _dash_left(), _dash_right())
			return
		# If the player crosses at the very end of the tell next to a wall,
		# finish a short visible backstep before committing to the new side.
		if (dash_goal - global_position.x) * facing < 24.0:
			global_position.x = clampf(move_toward(global_position.x, dash_goal - facing * 24.0, 180.0 * delta), _dash_left(), _dash_right())
			return
		dash_launched = true
		dash_start = global_position.x
		dash_duration = clampf(absf(dash_goal-dash_start)/460.0 + 0.14,0.34,1.45)
		_play("Float")
		_sfx(&"dash_cross", global_position, dash_duration)
		impact_occurred.emit(1.4)
	if dash_flight < dash_duration:
		var old := global_position.x
		dash_flight = minf(dash_duration,dash_flight+delta)
		var t := dash_flight/dash_duration
		# Smoothstep produces a real acceleration and braking curve, not a teleport.
		global_position.x = lerpf(dash_start,dash_goal,smoothstep(0.0,1.0,t))
		glide_speed = (global_position.x-old)/maxf(delta,0.0001)
		if is_instance_valid(combat_audio): combat_audio.move_cue(&"dash_cross", global_position)
		if not dash_hit:
			dash_hit = _damage_rect(Rect2(Vector2(minf(old,global_position.x)-23.0,ground_y-104.0),Vector2(absf(global_position.x-old)+46.0,96.0)),3.0)
		return
	glide_speed = 0.0
	if dash_pause == 0.0:
		if is_instance_valid(combat_audio): combat_audio.stop_cue(&"dash_cross")
	dash_pause += delta
	if dash_pause >= 0.30:
		dash_count += 1
		if dash_count < 3: _setup_dash()
		else: _rest(0.70)

# One-shot cues are keyed by the state clock, never by rendering frames.
func _vigil_cue(key: StringName) -> void:
	if vigil_cues.has(key): return
	vigil_cues[key] = true
	_sfx(key, global_position)

# V53.1: restore the original organic tentacle atlas and its companion layers.
# Only adjust the copies loaded for this ritual, not the shared scenario data.
func _vigil_prepare_tentacles(crimson: bool) -> void:
	var bounds := _final_blast_rect(1.0)
	var blast_start := FINAL_FX_START + BLAST_CHARGE if crimson else ECLIPSE_FX_START + ECLIPSE_BLAST_TIME
	for item in phase_fx.items:
		var spec: Dictionary = item.spec
		if String(spec.n) not in ["pv_shadow_burst", "vigil_blast", "pv_void"] or float(spec.t) < 10.7:
			continue
		var copy: Dictionary = spec.duplicate(true)
		copy.t = blast_start
		var node: Sprite2D = item.sprite
		if String(copy.n) == "vigil_blast":
			copy.s = [bounds.size.x / 520.0, bounds.size.y / 304.0]
			copy.a = 0.96
			copy.d = 1.35
			var mat := ShaderMaterial.new()
			mat.shader = VIGIL_TENTACLE_SHADER
			mat.set_shader_parameter("crimson", crimson)
			node.material = mat
			node.scale = Vector2(float(copy.s[0]), float(copy.s[1]))
		else:
			# Restore the previous central burst and void layers, but keep them secondary.
			copy.a = float(copy.a) * 0.72
		item.spec = copy

func _update_vigil_tentacles() -> void:
	if not is_instance_valid(vigil_blast_fx): return
	var age := -1.0
	var crimson := false
	if state == "ritual_eclipse":
		age = state_time - ECLIPSE_BLAST_TIME
	elif state == "ritual":
		for hazard in special:
			if hazard.kind == "final_blast":
				age = float(hazard.age) - BLAST_CHARGE
				crimson = true
				break
	if age < 0.0 or age >= 1.50:
		vigil_blast_fx.hide()
		return
	var bounds := _final_blast_rect(1.0)
	var spread: float = smoothstep(0.0, BLAST_EXPAND, age)
	for item in phase_fx.items:
		if String(item.spec.n) != "vigil_blast": continue
		var node: Sprite2D = item.sprite
		# The original 24-frame texture remains the dominant silhouette.
		# Grow from the center in step with the existing damage rectangle.
		node.scale.x = bounds.size.x / 520.0 * maxf(0.001, spread)
		node.scale.y = bounds.size.y / 304.0
		if node.material is ShaderMaterial:
			node.material.set_shader_parameter("blast_age", age)
	vigil_blast_fx.present(bounds, age, BLAST_EXPAND, crimson)

func _begin_false_victory() -> void:
	# No defeated signal, reward or real death animation until the player survives.
	hp = 0.0
	health_bar.value = 0.0
	_clear_hazards()
	_lock_player(false)
	if is_instance_valid(phase_fx): phase_fx.clear()
	if is_instance_valid(soul_fx): soul_fx.clear()
	afterimages.clear()
	teleport_bursts.clear()
	sweep_flashes.clear()
	glide_speed = 0.0
	hurt_pending = false
	state = "false_victory"
	state_time = 0.0
	_play("Hurt")
	_tick_exhausted_pose()
	if lich_music_enabled and is_instance_valid(battle_music): battle_music.false_victory()
	false_victory_started.emit()

func _start_ritual() -> void:
	hp = 0.0
	health_bar.value = 0.0
	hud.hide()
	_lock_player(true)
	_clear_hazards()
	vigil_cues.clear()
	if is_instance_valid(combat_audio): combat_audio.vigil_mix = true
	_vigil_cue(&"ritual_charge")
	if lich_music_enabled and is_instance_valid(battle_music): battle_music.begin_vigil()
	ultimate_started = true
	visual_phase = 3
	phase_fx.skin(6,1.0,clock)
	phase_fx.origin = global_position
	phase_fx.load_group(5, -1, 2.0, true)
	if soul_fx.items.is_empty():
		souls_started_at = clock
		soul_fx.load_souls()
	eclipse_hit = false
	announced_stage = 3
	rage_announced = true
	bag.assign(FINAL_PATTERNS)
	state = "ritual_entry"
	state_time = 0.0
	ritual_reposition_started = false
	ritual_step = 0
	ritual_event = 0
	ritual_entry_from = global_position
	ritual_push_from = target.global_position.x
	var side := signf(ritual_push_from-global_position.x)
	if side == 0.0: side = -facing
	ritual_push_goal = combat_wall_left+26.0 if side < 0 else combat_wall_right-26.0
	glide_speed = 0.0
	_play("Taunt")
	attack_started.emit(&"LastVigil")

func _ritual_entry_tick(delta: float) -> void:
	var t := state_time
	if t < ENTRY_CHARGE:
		ritual_overlay.color.a = 0.16*smoothstep(0.0,ENTRY_CHARGE,t)
		return
	if t-delta < ENTRY_CHARGE:
		ritual_push_from = target.global_position.x
		var side := signf(ritual_push_from-ritual_entry_from.x)
		if side == 0.0: side = -facing
		ritual_push_goal = combat_wall_left+26.0 if side < 0 else combat_wall_right-26.0
		_vigil_cue(&"ritual_repulsion")
		impact_occurred.emit(4.0)
	if t < ENTRY_CHARGE+ENTRY_PUSH:
		var q := clampf((t-ENTRY_CHARGE)/ENTRY_PUSH,0,1)
		var wanted := lerpf(ritual_push_from,ritual_push_goal,1.0-pow(1.0-q,2.0))
		# No take_damage, stun or flask consumption. Actual player collision is respected.
		target.velocity.x = 0.0
		target.move_and_collide(Vector2(wanted-target.global_position.x,0.0))
		return
	if t-delta < ENTRY_CHARGE+ENTRY_PUSH:
		target.velocity.x = 0.0
		target.move_and_collide(Vector2(ritual_push_goal-target.global_position.x,0.0))
		_face((combat_wall_left+combat_wall_right)*0.5)
		_vigil_cue(&"ritual_glide")
		_play("Float")
	var u := clampf((t-ENTRY_CHARGE-ENTRY_PUSH)/ENTRY_GLIDE,0,1)
	var old := global_position.x
	global_position.x = lerpf(ritual_entry_from.x,(combat_wall_left+combat_wall_right)*0.5,smoothstep(0.0,1.0,u))
	glide_speed = (global_position.x-old)/maxf(delta,0.0001)
	if u >= 1.0 and anim != "Taunt":
		_play("Taunt")
		teleport_bursts.append({"pos":global_position,"age":0.0})
	if t >= ENTRY_DURATION:
		# Arrival is complete before the eclipse sprites are loaded.
		global_position.x = (combat_wall_left+combat_wall_right)*0.5
		phase_fx.origin = global_position
		phase_fx.load_group(5,ECLIPSE_FX_START,13.2,true)
		_vigil_prepare_tentacles(false)
		_vigil_cue(&"ritual_eclipse_small")
		_lock_player(false)
		state = "ritual_eclipse"
		state_time = 0.0
		glide_speed = 0.0
		_play("Taunt")
		phase_fx.skin(9,1.0,clock)
		impact_occurred.emit(2.0)

func _ritual_eclipse_tick() -> void:
	var t := state_time
	if t >= 0.62: _vigil_cue(&"shield_form")
	if t >= 2.50: _vigil_cue(&"ritual_eclipse_large")
	if t >= ECLIPSE_BLAST_TIME - 0.95: _vigil_cue(&"ritual_first_implosion")
	if t >= ECLIPSE_BLAST_TIME and not vigil_cues.has(&"ritual_first_blast"):
		_vigil_cue(&"ritual_first_blast")
		if lich_music_enabled and is_instance_valid(battle_music): battle_music.first_blast()
		impact_occurred.emit(6.5)
	ritual_overlay.color.a = .16+.16*smoothstep(2.5,ECLIPSE_BLAST_TIME-.1,t)*(1.0-smoothstep(ECLIPSE_BLAST_TIME+.45,ECLIPSE_BLAST_TIME+1.25,t))
	if t >= ECLIPSE_BLAST_TIME and anim != "Cast": _play("Cast")
	if t >= ECLIPSE_BLAST_TIME and t < ECLIPSE_BLAST_TIME+.75 and not eclipse_hit:
		eclipse_hit = _damage_rect(_final_blast_rect(smoothstep(0.0,1.0,(t-ECLIPSE_BLAST_TIME)/BLAST_EXPAND)),5.0)
	if t >= ECLIPSE_DURATION:
		phase_fx.clear()
		state = "ritual"
		state_time = 0.0
		_play("Taunt")
		impact_occurred.emit(2.0)

# Variable launch rhythms and curved, locked trajectories for Last Vigil only.
# Each profile uses the same original projectile art, damage and wall clearance.
func _ritual_bolt_position(p: Dictionary, age: float) -> Vector2:
	var t := maxf(age, 0.0)
	var ramp := minf(t, float(p.ramp))
	var distance := float(p.speed_start)*ramp + 0.5*(float(p.speed_end)-float(p.speed_start))*ramp*ramp/float(p.ramp)
	distance += maxf(t-float(p.ramp),0.0)*float(p.speed_end)
	var u := clampf(distance/float(p.travel),0.0,1.0)
	# Smooth the curve near its end; the final height remains stable at the wall.
	var f: float = smoothstep(0.0,1.0,u)
	var height := lerpf(float(p.height_start),float(p.height_end),f)+float(p.arc)*sin(PI*u)
	return Vector2(float(p.origin_x)+float(p.side)*distance,ground_y-height)

func _spawn_ritual_bolt(air_only: bool = false, high: bool = false, profile: String = "straight") -> void:
	var mid := (combat_wall_left+combat_wall_right)*0.5
	var side := 1.0 if target.global_position.x >= mid else -1.0
	var x := combat_wall_left+16.0 if side > 0 else combat_wall_right-16.0
	var height := 96.0 if air_only else (155.0 if high else 29.0)
	if absf(target.global_position.x-x) < RITUAL_BOLT_CLEARANCE: return
	var p := {"pos":Vector2(x,ground_y-height),"vel":Vector2(side*310.0,0.0),"age":-RITUAL_BOLT_WARN,"ritual":true}
	if profile != "straight":
		var start := height
		var finish := height
		var arc := 0.0
		var speed_start := 310.0
		var speed_end := 310.0
		var ramp := 0.55
		match profile:
			"swoop":
				# Start high, then descend towards the player's lane.
				start = 126.0
				finish = 29.0
				arc = 14.0
				speed_start = 245.0
				speed_end = 375.0
			"rise":
				start = 32.0
				finish = 108.0
				arc = -10.0
				speed_start = 300.0
				speed_end = 340.0
			"surge":
				start = 29.0
				finish = 29.0
				speed_start = 215.0
				speed_end = 430.0
				ramp = 0.85
			"feint":
				start = 88.0
				finish = 35.0
				arc = 36.0
				speed_start = 390.0
				speed_end = 265.0
			"intercept":
				# Snapshot height at the tell, never update it while flying.
				start = 118.0
				finish = clampf(ground_y-target.global_position.y+29.0,29.0,155.0)
				speed_start = 285.0
				speed_end = 350.0
			"arc":
				start = 140.0
				finish = 104.0
				arc = -28.0
				speed_start = 330.0
				speed_end = 300.0
		var locked_x := clampf(target.global_position.x + clampf(observed_velocity.x*0.15,-24.0,24.0),combat_wall_left+12.0,combat_wall_right-12.0)
		# Finish the height change slightly before the locked lane, so the tell
		# remains meaningful even when the player is moving laterally.
		p.merge({"ritual_path":profile,"origin_x":x,"side":side,"travel":maxf(120.0,absf(locked_x-x)-36.0),"height_start":start,"height_end":finish,"arc":arc,"speed_start":speed_start,"speed_end":speed_end,"ramp":ramp,"locked_x":locked_x})
		p.pos = _ritual_bolt_position(p,0.0)
		p.vel = (_ritual_bolt_position(p,0.035)-Vector2(p.pos))/0.035
	projectiles.append(p)

# Four short volleys per rain. Ten fixed lanes cover the arena and four
# additional swords lock onto the current player position at their own tell.
# No sword changes direction after materializing.
func _spawn_ritual_sword_group(group: int) -> void:
	_sfx(&"sword_materialize", Vector2((combat_wall_left + combat_wall_right) * 0.5, arena_ceiling_y + 48.0))
	var patterns := [[0, 4, 8], [2, 6, 9], [1, 5], [3, 7]]
	var positions: Array[float] = []
	for lane in patterns[group % 4]:
		var index: int = int(lane) if group < 4 else 9-int(lane)
		positions.append(lerpf(combat_wall_left+18.0, combat_wall_right-18.0, float(index)/9.0))
	var aimed := clampf(target.global_position.x, combat_wall_left+12.0, combat_wall_right-12.0)
	# If the fixed blade already threatens this point, offset the extra blade
	# toward the interior. Leave broad escape lanes on either side of the volley.
	for x in positions:
		if absf(x-aimed) < 14.0:
			var direction := 1.0 if aimed < (combat_wall_left+combat_wall_right)*0.5 else -1.0
			aimed = clampf(aimed+direction*38.0, combat_wall_left+12.0, combat_wall_right-12.0)
			break
	positions.append(aimed)
	for i in range(positions.size()):
		special.append({"kind":"sword","pos":Vector2(positions[i],arena_ceiling_y+48.0),"age":0.0,"delay":0.78+i*0.10,"hit":false,"ritual_group":group})

func _ritual_tick() -> void:
	var t := state_time
	var climax: float = smoothstep(0.0,1.0,t/RITUAL_BLAST_START)
	ritual_overlay.color.a = (0.16+climax*0.13)*smoothstep(0.0,1.0,t/0.8)*smoothstep(0.0,1.0,(RITUAL_DURATION-t)/0.6)
	if ritual_event < RITUAL_EVENTS.size() and t >= float(RITUAL_EVENTS[ritual_event][0]):
		var action: String = RITUAL_EVENTS[ritual_event][1]
		match action:
			"columns":
				_play("Summon")
				_sfx(&"column_warn", Vector2((combat_wall_left + combat_wall_right) * 0.5, ground_y), RITUAL_WARNING)
				for lane in range(ritual_step%2,10,2):
					var x := lerpf(combat_wall_left,combat_wall_right,(float(lane)+0.5)/10.0)
					pillars.append({"pos":Vector2(x,ground_y),"age":0.0,"height":ground_y-arena_ceiling_y,"hit":false,"warning":RITUAL_WARNING,"active":RITUAL_ACTIVE})
				ritual_step += 1
				impact_occurred.emit(1.4+ritual_step*0.12)
			"bolt", "high_bolt", "air_bolt", "ground_bolt":
				if action in ["bolt", "high_bolt"]: _play("Cast")
				var profile := "surge"
				if action == "ground_bolt":
					profile = "swoop" if ritual_step%2==0 else "surge"
				elif action == "air_bolt":
					profile = "rise"
				elif action == "high_bolt":
					profile = "arc"
				else:
					profile = ["feint","surge","intercept"][posmod(ritual_event,3)]
				_spawn_ritual_bolt(action == "air_bolt", action == "high_bolt", profile)
			"swords":
				_play("Summon")
				_spawn_ritual_sword_group(int(RITUAL_EVENTS[ritual_event][2]))
		ritual_event += 1
	# Finish the last volley, then allow a short, completely safe repositioning window.
	if not ritual_reposition_started and ritual_step == RITUAL_WAVES and ritual_event == RITUAL_EVENTS.size() and t >= RITUAL_REPOSITION_START:
		ritual_reposition_started = true
		_clear_hazards()
		_lock_player(false)
		_play("Idle")
		if lich_music_enabled and is_instance_valid(battle_music): battle_music.begin_reposition()
	if ritual_reposition_started and ritual_step == RITUAL_WAVES and t >= RITUAL_BLAST_START:
		_play("Cast")
		if lich_music_enabled and is_instance_valid(battle_music): battle_music.begin_final_eclipse()
		phase_fx.load_group(5,43.3,47.5,true)
		_vigil_prepare_tentacles(true)
		special.append({"kind":"final_blast","pos":Vector2((combat_wall_left+combat_wall_right)*0.5,ground_y-46.0),"age":0.0,"hit":false})
		ritual_step += 1
	if t >= RITUAL_DURATION:
		_clear_hazards(true)
		ultimate_finished = true
		if is_instance_valid(combat_audio): combat_audio.vigil_mix = false
		_vigil_cue(&"shield_drop")
		_vigil_cue(&"exhausted")
		if lich_music_enabled and is_instance_valid(battle_music):
			battle_music.begin_elegy()
			death_music_started = true
		if is_instance_valid(phase_fx): phase_fx.clear()
		if is_instance_valid(soul_fx):
			souls_started_at = clock
			soul_fx.load_souls(true)
		ritual_overlay.color.a = 0.0
		_lock_player(false)
		state = "exhausted"
		state_time = 0.0
		glide_speed = 0.0
		_play("Hurt")
		_tick_exhausted_pose()

func _tick_exhausted_pose() -> void:
	# Original staff/body frames, not idle and not repeated hit flashes.
	var next_frame := 1
	if state_time < .22: next_frame = 1 if state_time < .10 else 2
	elif state_time >= (EXHAUSTION_DURATION - 0.4 if state == "exhausted" else 2.65): next_frame = 2
	else: next_frame = 2 if sin(state_time*TAU/1.05) > -.2 else 1
	if frame_index != next_frame:
		frame_index = next_frame
		_sync_frame()

func _draw_shelters() -> void:
	var bounds := _final_blast_rect(1.0)
	var body := _player_rect()
	for x in [bounds.position.x-CORNER_SAFE,bounds.end.x]:
		var lane := Rect2(float(x),ground_y-84,CORNER_SAFE,84)
		var safe := body.position.x >= lane.position.x and body.end.x <= lane.end.x
		var tint := Color("91ffe0") if safe else Color("ffdc87")
		var base := to_local(lane.position + Vector2(0,84))
		for i in range(12):
			draw_rect(Rect2(base-Vector2(0,(i+1)*7),Vector2(CORNER_SAFE,7)),Color(tint,0.3*(1.0-i/12.0)))
		draw_line(base,base+Vector2(CORNER_SAFE,0),tint,3)
		var peak := base + Vector2(CORNER_SAFE*0.5,-70+sin(clock*6)*3)
		for y in [0,6]:
			var apex := peak + Vector2(0,y)
			draw_polyline(PackedVector2Array([apex+Vector2(-6,-5),apex,apex+Vector2(6,-5)]),tint,1.8)

func _final_blast_rect(progress: float) -> Rect2:
	var left := combat_wall_left + CORNER_SAFE
	var right := combat_wall_right - CORNER_SAFE
	var center := (left+right)*0.5
	var half := (right-left)*0.5*clampf(progress,0.0,1.0)
	return Rect2(Vector2(center-half,arena_ceiling_y),Vector2(half*2.0,ground_y-arena_ceiling_y))

func _update_special(delta: float) -> void:
	for i in range(special.size()-1, -1, -1):
		var h: Dictionary = special[i]
		h.age += delta
		var a: float = h.age
		var pos: Vector2 = h.pos
		var remove := false
		match h.kind:
			"hand":
				if a >= 0.85 and a - delta < 0.85: _sfx(&"hand_strike", pos)
				if a >= 1.18 and a - delta < 1.18: _sfx(&"hand_fade", pos)
				if a >= 0.85 and a < 1.18 and not h.hit:
					var x: float = pos.x if h.dir > 0 else pos.x - 138.0
					h.hit = _damage_rect(Rect2(x, pos.y-36.0,138.0,72.0), 4.0)
				remove = a >= 1.65
			"sword":
				if a >= h.delay and a - delta < h.delay: _sfx(&"sword_fall", pos)
				if a >= h.delay:
					var old_y := float(h.pos.y)
					var speed := minf(565.0, 125.0 + (a-float(h.delay))*1150.0)
					h.pos.y += speed * delta
					if not h.hit: h.hit = _damage_rect(Rect2(Vector2(h.pos.x-7,old_y-24), Vector2(14,48+h.pos.y-old_y)), 3.0)
					if h.pos.y + 28.0 >= ground_y:
						_sfx(&"sword_impact", Vector2(h.pos.x, ground_y))
						special.append({"kind":"sword_impact","pos":Vector2(h.pos.x,ground_y),"age":0.0})
						remove = true
			"sword_impact", "ruin_impact":
				remove = a >= 0.55
			"eclipse":
				if a >= 0.65 and a - delta < 0.65: _sfx(&"eclipse_pull", pos)
				if a >= 3.0 and a - delta < 3.0:
					if is_instance_valid(combat_audio): combat_audio.stop_cue(&"eclipse_pull")
					_sfx(&"eclipse_implosion", pos)
				if a >= 0.65 and a < 3.0 and not target.dash_invulnerable and target.hp > 0:
					var offset := pos.x - target.global_position.x
					if absf(offset) < 205.0:
						# Collision-aware lateral pull; no forced movement through walls.
						target.move_and_collide(Vector2(clampf(offset * 1.7, -92.0, 92.0) * delta, 0.0))
				if a >= 3.0 and a < 3.35 and not h.hit:
					h.hit = _damage_circle(pos, 88.0 * clampf((a-3.0)/0.22,0,1), 5.0)
				if a >= 3.6: remove = true
			"ruin", "ghost":
				if h.kind == "ruin" and a >= float(h.delay) - RITUAL_BOLT_WARN and not h.get("audio_warned", false):
					h["audio_warned"] = true
					_sfx(&"ruin_warn", pos)
				if a >= h.delay:
					if h.kind == "ruin" and h.has("ritual_path"):
						if a - delta < h.delay and absf(target.global_position.x-float(h.origin_x)) < RITUAL_BOLT_CLEARANCE:
							special.remove_at(i)
							continue
						if a - delta < h.delay:
							_sfx(&"ruin_slash", pos)
							_sfx(StringName("bolt_" + String(h.ritual_path)), pos)
						var previous: Vector2 = h.pos
						h.pos = _ritual_bolt_position(h, a-float(h.delay))
						h.vel = (Vector2(h.pos)-previous)/maxf(delta,0.0001)
					else:
						if h.kind == "ghost" and a - delta < h.delay:
							_sfx(&"legion_minion", pos)
							var later := false
							for other in special:
								if other.kind == "ghost" and other.dir == h.dir and float(other.delay) > float(h.delay): later = true
							if not later: _sfx(&"legion_portal_close", pos)
						h.pos.x += h.dir * (320.0 if h.kind == "ruin" else 210.0) * delta
					var rect := Rect2(h.pos - Vector2(12,19), Vector2(24,38)) if h.kind == "ruin" else Rect2(h.pos - Vector2(14,57),Vector2(28,57))
					if not h.hit:
						h.hit = _damage_rect(rect, 4.0 if h.kind == "ruin" else 2.0)
						if h.hit and h.kind == "ruin":
							_sfx(&"ruin_hit", h.pos)
							special.append({"kind":"ruin_impact","pos":h.pos,"age":0.0})
					remove = h.pos.x < (combat_wall_left if h.has("ritual_path") else arena_left - 65) or h.pos.x > (combat_wall_right if h.has("ritual_path") else arena_right + 65) or a > 5.5
			"final_blast":
				# The original charge peaks early: start it later, without stretching.
				if a >= 1.25: _vigil_cue(&"ritual_blast_charge")
				if a >= BLAST_CHARGE and not vigil_cues.has(&"ritual_blast"):
					_vigil_cue(&"ritual_blast")
					if lich_music_enabled and is_instance_valid(battle_music): battle_music.final_blast()
				if a >= BLAST_CHARGE and a < BLAST_CHARGE + 0.85 and not h.hit:
					h.hit = _fatal_vigil_blast(_final_blast_rect(smoothstep(0.0,1.0,(a-BLAST_CHARGE)/BLAST_EXPAND)))
				if a >= BLAST_CHARGE and a-delta < BLAST_CHARGE: impact_occurred.emit(9.0)
				remove = a > BLAST_CHARGE + 1.50
		if remove: special.remove_at(i)

# Final red tentacles are lethal only inside the existing expanding damage area.
# Bypass normal damage invulnerability; the normal Player.die() flow still runs.
func _fatal_vigil_blast(rect: Rect2) -> bool:
	if not is_instance_valid(target) or target.hp <= 0.0 or not rect.has_area():
		return false
	if not rect.intersects(_player_rect()):
		return false
	target.die()
	return true

func _damage_circle(center: Vector2, radius: float, damage: float) -> bool:
	var r := _player_rect()
	var near := Vector2(clampf(center.x,r.position.x,r.end.x),clampf(center.y,r.position.y,r.end.y))
	if center.distance_to(near) <= radius:
		return target.take_damage(damage, center)
	return false

func _draw_special() -> void:
	var hot := Color(1.0,0.61,0.40,0.95)
	var red := Color(0.96,0.10,0.24,0.82)
	if state == "ritual_entry":
		var t := state_time
		var at := to_local(ritual_entry_from+Vector2(0,-54))
		if t < ENTRY_CHARGE:
			var f: float = smoothstep(0.0,ENTRY_CHARGE,t)
			_glow(at,18.0+45.0*f,f)
			_rune(Vector2.ZERO,28+30*f,clock,0.8*f)
			_embers(Vector2.ZERO,clock*1.7,110,45,f,32)
		elif t < ENTRY_CHARGE+ENTRY_PUSH:
			var f := clampf((t-ENTRY_CHARGE)/ENTRY_PUSH,0,1)
			var radius := lerpf(18.0,absf(ritual_push_goal-ritual_entry_from.x)+30.0,1.0-pow(1.0-f,2.0))
			for k in range(3):
				var rr := maxf(1.0,radius-14.0*k)
				draw_set_transform(at,0,Vector2(1.0,0.47))
				draw_arc(Vector2.ZERO,rr,0,TAU,96,Color(1,0.24+0.2*k,0.37,(1.0-f)*0.72),4.0-k,true)
				draw_set_transform(Vector2.ZERO)
			_atlas(V14_WAVE,Vector2(128,64),mini(15,int(f*16)),Rect2(at-Vector2(radius,radius*0.38),Vector2(radius*2,radius*0.76)),Color(1,1,1,1.0-f))
		else:
			_embers(Vector2.ZERO,clock*1.9,135,35,0.9,30)
			_rune(Vector2.ZERO,32.0,clock,0.65)
			_glow(Vector2(0,-72),39,0.7)
	if state == "ritual":
		var c := Vector2(0,-115)
		var r: float = 68.0 + smoothstep(0.0,1.0,state_time/10.0)*46.0 + sin(clock * 2.0) * 3.0
		for k in range(3):
			draw_arc(c,r - k*10,clock*0.3,clock*0.3+TAU,80,Color(1,0.15,0.28,0.55),2.0,true)
		for k in range(12):
			var angle := clock*0.25+k*TAU/12.0
			var v := Vector2.from_angle(angle)
			draw_line(c+v*(r-8),c+v*(r+5),hot,2.0,true)
			if k%2==0: draw_line(c+v*(r-20),c+Vector2.from_angle(angle+TAU/3.0)*(r-20),red,1.5,true)
		_embers(Vector2.ZERO,clock,175,90,0.9,38)
		_rune(Vector2.ZERO, minf(110.0, r), -clock*0.8, 0.8)
		for k in range(18):
			var a := k*TAU/18.0 + clock*0.32
			var chain := PackedVector2Array()
			for j in range(13):
				var f := j/12.0
				chain.append(c+Vector2.from_angle(a+f*0.75)*lerpf(r+25.0, r-20.0,f))
			draw_polyline(chain,Color(1,0.12,0.22,0.20+0.3*clampf(state_time/10,0,1)),3.0,true)
			if k%3==0: draw_polyline(chain,Color(1,0.65,0.40,0.65),1.0,true)
	if state == "attack" and current_pattern in NEW_ANIMS and frame_index < 6:
		var origin := Vector2(55*facing,-90)
		if current_pattern == "SwordRain":
			for k in range(3): draw_line(origin+Vector2(k*7-7,-14),origin+Vector2(k*7-7,3),hot,2,true)
		elif current_pattern == "Legion":
			_rune(Vector2.ZERO,34,clock,0.8)
		elif current_pattern == "Eclipse":
			draw_circle(origin,8,Color("1a061d"))
			draw_arc(origin,10,0,TAU,24,red,2,true)
		elif current_pattern == "RuinSlash":
			draw_arc(origin,19,-1.1,1.1,20,hot,3,true)
	if state == "spectral_dash" and dash_launched and dash_flight < dash_duration:
		var speed_ratio := clampf(absf(glide_speed)/650.0,0.0,1.0)
		for strand in range(3):
			var ribbon := PackedVector2Array()
			for j in range(20):
				var f := float(j)/19.0
				ribbon.append(Vector2(-facing*f*92.0*speed_ratio,-48.0+float(strand-1)*18.0+sin(f*7.0-clock*24.0+strand)*8.0*f))
			draw_polyline(ribbon,Color(0.65,0.025,0.13,0.28*speed_ratio),4.0,true)
			draw_polyline(ribbon,Color(1.0,0.34,0.28,0.64*speed_ratio),1.0,true)
	if state == "spectral_dash" and not dash_launched:
		var charge := clampf(state_time/dash_wait,0,1)
		var core := Vector2(facing*29,-93)
		_glow(core,20+charge*16,0.4+charge*0.7)
		for k in range(15):
			var f := fposmod(k*0.173+state_time*1.8,1.0)
			var a := k*2.4+state_time*2.0
			var v := Vector2.from_angle(a)
			var pos := core+v*lerpf(60.0,5.0,f)
			draw_line(pos, pos-v*(3.0+f*9.0),Color(1,0.25,0.30,sin(f*PI)*charge),2.0,true)
		_embers(Vector2.ZERO,clock*2,110,25,charge,24)
	for h in special:
		var at := to_local(h.pos)
		var a: float = h.age
		match h.kind:
			"sword":
				var fall: bool = a >= h.delay
				var opacity: float = smoothstep(0.0,0.30,a)
				var frame := int(a*18.0)%8
				if fall:
					var speed := minf(565.0,125.0+(a-float(h.delay))*1150.0)
					for j in range(5,0,-1):
						var trail := at - Vector2(0,float(j)*speed*0.022)
						_atlas(SWORD_ATLAS,Vector2(36,72),frame,Rect2(trail-Vector2(13,32),Vector2(26,64)),Color(1,0.15,0.28,0.075*(6-j)))
					for j in range(9):
						var q := at+Vector2(sin(j*5.1+a*17.0)*7.0,-15.0-fposmod(j*13.0+a*speed,57.0))
						draw_line(q,q-Vector2(0,8.0+speed*0.02),Color(1,0.30,0.35,0.6),2,false)
				else:
					_embers(at+Vector2(0,20),a,50,11,0.8*opacity,12)
					var charge: float = smoothstep(0.0,0.28,a)
					draw_arc(at-Vector2(0,23),12.0*charge,clock*2.0,clock*2.0+TAU,24,Color(0.95,0.15,0.32,0.42*opacity),1.0,true)
				_glow(at,18,0.65*opacity)
				_atlas(SWORD_ATLAS,Vector2(36,72),frame,Rect2(at-Vector2(14,28),Vector2(28,56)),Color(1,0.36,0.44,opacity))
			"sword_impact", "ruin_impact":
				var f := clampf(a/0.55,0.0,0.999)
				var size_fx := Vector2(76,46) if h.kind == "sword_impact" else Vector2(64,64)
				var pivot := Vector2(size_fx.x*0.5,size_fx.y*(0.86 if h.kind=="sword_impact" else 0.5))
				_atlas(IMPACT_ATLAS,Vector2(128,80),int(f*12.0),Rect2(at-pivot,size_fx),Color(1,1,1,1.0-f*0.45))
			"final_blast":
				if not is_instance_valid(vigil_blast_fx) and (not is_instance_valid(phase_fx) or phase_fx.items.is_empty()): _draw_final_blast(at,a)
			"hand":
				var f := clampf(a/0.85,0,1)
				var fade: float = 1.0-smoothstep(1.18,1.65,a)
				draw_set_transform(at,0,Vector2(h.dir,1))
				_atlas(V14_RIFT,Vector2(64,128),int(a*18)%24,Rect2(-23,-54,46,108),Color(1,1,1,fade))
				_atlas(V14_HAND,Vector2(128,128),mini(9,int(f*10)),Rect2(0,-36,138,72),Color(1,1,1,fade))
				for j in range(12):
					var u := fposmod(a*2.1+j*0.618,1.0)
					var q := Vector2(u*138.0*f,sin(j*3.1+a*7.0)*28.0)
					draw_line(q,q-Vector2(9.0,0),Color(1,0.16,0.24,fade*sin(u*PI)*0.6),1.5,true)
				draw_set_transform(Vector2.ZERO)
			"eclipse":
				_draw_eclipse(at,a)
			"ruin":
				if a < h.delay:
					if h.has("ritual_path") and h.delay-a <= RITUAL_BOLT_WARN:
						var charge: float = smoothstep(0.0,RITUAL_BOLT_WARN,RITUAL_BOLT_WARN-(h.delay-a))
						_glow(at,15.0+charge*12.0,0.55+charge*0.45)
						draw_set_transform(at,0,Vector2(h.dir,1))
						_atlas(RUIN_ATLAS,Vector2(96,64),int(clock*24.0)%10,Rect2(-52,-25,76,50),Color(1,1,1,0.55+0.35*charge))
						draw_set_transform(Vector2.ZERO)
					continue
				var travel := a-float(h.delay)
				var frame := int(travel*24.0)%10
				var opacity: float = smoothstep(0.0,0.08,travel+0.01)
				for j in range(3,0,-1):
					var tail := at-Vector2(float(j)*10.0*h.dir,0)
					draw_set_transform(tail,0,Vector2(h.dir,1))
					_atlas(RUIN_ATLAS,Vector2(96,64),(frame+10-j)%10,Rect2(-52,-25,76,50),Color(1,0.2,0.34,0.10*(4-j)*opacity))
					draw_set_transform(Vector2.ZERO)
				_glow(at,23,0.65)
				draw_set_transform(at,0,Vector2(h.dir,1))
				_atlas(RUIN_ATLAS,Vector2(96,64),frame,Rect2(-52,-25,76,50),Color(1,1,1,opacity))
				_atlas(V14_SLASH,Vector2(128,64),3+int(travel*16)%6,Rect2(-46,-24,66,48),Color(1,1,1,0.65*opacity))
				for j in range(18):
					var drift := fposmod(j*11.0+travel*240.0,68.0)
					var q := Vector2(-drift,sin(j*4.3+travel*18.0)*(8.0+drift*0.18))
					var fade := (1.0-drift/68.0)*opacity
					draw_line(q,q-Vector2(6.0+float(j%4)*3.0,0),Color(0.9,0.12,0.25,0.55*fade),2,false)
					if j%3==0: draw_rect(Rect2(q,Vector2(1.5,1.5)),Color(1.0,0.72,0.48,fade))
				draw_set_transform(Vector2.ZERO)
			"ghost":
				if a < h.delay:
					if h.delay-a < 0.65:
						_atlas(V14_PORTAL,Vector2(96,96),clampi(int((a-h.delay+0.65)*30),0,19),Rect2(at-Vector2(23,83),Vector2(46,83)))
					continue
				_glow(at-Vector2(0,31),30,0.7)
				var phase := int(a*10.0)%6
				var region := Rect2(phase*192.0,0,192,168)
				var fade: float = smoothstep(0.0,0.25,a-h.delay) * smoothstep(0.0,35.0,minf(h.pos.x-arena_left+35,arena_right-h.pos.x+35))
				for j in range(3,0,-1):
					var offset := Vector2(-h.dir*j*7,-65)
					draw_set_transform(at+offset,0.0,Vector2(h.dir,1))
					draw_texture_rect_region(DATA.BODY.Float,Rect2(-43,-10,86,75),region,Color(1.0,0.22,0.35,0.12*fade*(4-j)))
					draw_set_transform(Vector2.ZERO)
				draw_set_transform(at,0.0,Vector2(h.dir,1))
				draw_texture_rect_region(DATA.BODY.Float,Rect2(-43,-74,86,75),region,Color(1.0,0.67,0.72,0.96*fade))
				draw_set_transform(Vector2.ZERO)
				_embers(at, a*1.5,56,16,0.6*fade,12)


func _atlas(tex: Texture2D, cell: Vector2, frame: int, dest: Rect2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect_region(tex,dest,Rect2(Vector2(cell.x*frame,0),cell),tint)

func _draw_final_blast(at: Vector2, a: float) -> void:
	if a < BLAST_CHARGE:
		var f := clampf(a/BLAST_CHARGE,0.0,1.0)
		var r: float = lerpf(24.0,94.0,smoothstep(0.0,1.0,f))
		_glow(at,r*1.2,1.0)
		for j in range(36):
			var angle := j*TAU/36.0+clock*0.5
			var v := Vector2.from_angle(angle)
			var source := at+v*(r+60.0+18.0*sin(j*7.1))
			var end := at+v*(r*(1.0-f)*0.5+5.0)
			var q := source.lerp(end,fposmod(a*1.7+j*0.618,1.0))
			draw_line(q,q+v*(12.0+f*22.0),Color(1,0.19,0.24,0.75*f),2,false)
		_rune(at+Vector2(0,46),r,-clock,0.85)
		draw_circle(at,9.0+f*18.0,Color(0.92,0.09,0.20,0.9))
		draw_circle(at,4.0+f*11.0,Color(1,0.77,0.55,0.9))
		return
	var elapsed_blast := a-BLAST_CHARGE
	var f: float = smoothstep(0.0,1.0,elapsed_blast/BLAST_EXPAND)
	var world := _final_blast_rect(f)
	var rect := Rect2(to_local(world.position),world.size)
	var fade: float = 1.0-smoothstep(0.70,1.50,elapsed_blast)
	if rect.size.x < 1.0: return
	# Turbulent streams travel outward from the source; no flat rectangular overlay.
	var crown_frame := mini(23,int(elapsed_blast*18.0))
	draw_texture_rect_region(V15_VIGIL,rect,Rect2(Vector2((crown_frame%12)*520,int(crown_frame/12.0)*304),Vector2(520,304)),Color(1,1,1,fade))
	var ring_center := Vector2(rect.get_center().x,rect.end.y-rect.size.y*0.44)
	var ring_radius := minf(rect.size.x*0.49,rect.size.y*0.48)
	for k in range(3):
		draw_arc(ring_center,ring_radius*(0.83+0.07*k),0,TAU,100,Color(0.94,0.07+0.05*k,0.17,fade*0.52),2.0,true)
	# Scattered streaks and hot fragments follow the same expanding front.
	for j in range(94):
		var side := -1.0 if j%2==0 else 1.0
		var u := fposmod(j*0.618+elapsed_blast*(1.1+float(j%5)*0.12),1.0)
		var y := rect.position.y + 3.0 + fposmod(j*0.371+elapsed_blast*0.18,1.0)*(rect.size.y-6.0)
		var x := rect.get_center().x + side*u*maxf(0.0,rect.size.x*0.5-2.0)
		var tail_x := clampf(x-side*(7.0+float(j%9)*3.0),rect.position.x,rect.end.x)
		var end_y := clampf(y+sin(j*3.7+elapsed_blast*13.0)*6.0,rect.position.y,rect.end.y)
		draw_line(Vector2(tail_x,end_y),Vector2(x,y),Color(0.98,0.24,0.22,0.48*fade),2.0,false)
		if j%3==0: draw_rect(Rect2(Vector2(x,y),Vector2(1.5,1.5)),Color(1,0.83,0.52,0.85*fade))
	# Paired shock fronts grow from the center, with irregular flame tips.
	for side in [-1.0,1.0]:
		var edge_x: float = rect.get_center().x + side*(rect.size.x*0.5-1.0)
		var front := PackedVector2Array()
		for k in range(61):
			var u := float(k)/60.0
			var inset := 1.0+absf(sin(u*31.0+elapsed_blast*27.0))*7.0+absf(sin(u*77.0-elapsed_blast*13.0))*3.0
			front.append(Vector2(clampf(edge_x-side*inset,rect.position.x,rect.end.x),rect.position.y+u*rect.size.y))
		draw_polyline(front,Color(0.95,0.045,0.17,0.58*fade),7.0,true)
		draw_polyline(front,Color(1,0.40,0.31,0.90*fade),3.0,true)
		draw_polyline(front,Color(1,0.77,0.53,0.78*fade),1.0,true)
	# A white-hot central burst, capped to the dangerous area.
	var burst_size := Vector2(minf(rect.size.x,196.0),minf(rect.size.y,184.0))
	var burst_at := Vector2(rect.get_center().x,clampf(at.y,rect.position.y+burst_size.y*0.5,rect.end.y-burst_size.y*0.5))
	_atlas(V14_BLAST,Vector2(128,128),mini(17,int(elapsed_blast*18.0)),Rect2(burst_at-burst_size*0.5,burst_size),Color(1,1,1,fade))

func _draw_eclipse(at: Vector2, a: float) -> void:
	# A rotating, textured accretion disk rather than flat circles and straight spokes.
	if a < 3.0:
		var born: float = smoothstep(0.0,0.5,a)
		var collapse: float = smoothstep(2.66,3.0,a)
		var size_fx: float = lerpf(64.0,168.0,smoothstep(0.0,2.5,a))*(1.0-0.54*collapse)
		var frame := int(a*21.0)%24
		_atlas(V14_GRAVITY,Vector2(128,128),frame,Rect2(at-Vector2.ONE*size_fx*0.63,Vector2.ONE*size_fx*1.26),Color(1,1,1,born*0.85))
		_atlas(ECLIPSE_ATLAS,Vector2(192,192),frame,Rect2(at-Vector2.ONE*size_fx*0.5,Vector2.ONE*size_fx),Color(1,1,1,born))
		for j in range(28):
			var f := fposmod(j*0.618+a*(0.62+0.6*collapse),1.0)
			var ang := j*2.399-a*2.7+f*2.1
			var r := lerpf(96.0,8.0,f)
			var q := at+Vector2.from_angle(ang)*r
			var q2 := at+Vector2.from_angle(ang-0.15)*(r+8.0)
			draw_line(q,q2,Color(1,0.29+0.26*f,0.28,sin(f*PI)*born*0.65),1.0,true)
		if collapse > 0.0:
			_glow(at,12.0+18.0*collapse,collapse)
	else:
		var t := a-3.0
		var u: float = smoothstep(0.0,0.22,t)
		var fade: float = 1.0-smoothstep(0.12,0.60,t)
		var size_fx := lerpf(25.0,176.0,u)
		_atlas(V14_IMPLOSION,Vector2(128,128),mini(20,int(t/0.6*21)),Rect2(at-Vector2.ONE*size_fx*0.5,Vector2.ONE*size_fx),Color(1,1,1,fade))
		for j in range(36):
			var angle := j*2.399
			var v := Vector2.from_angle(angle)
			var q := at+v*(88.0*u*(0.65+0.35*sin(j*4.1)*sin(j*4.1)))
			draw_line(q,q-v*(4.0+14.0*fade),Color(1,0.43,0.29,fade),2.0,true)
